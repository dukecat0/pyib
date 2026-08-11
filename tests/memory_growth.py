#!/usr/bin/env python3
"""How much memory a compiled program keeps per allocation it drops.

Nothing is reclaimed yet (see MEMORY.md), so a loop that allocates and drops one
value per iteration grows linearly with the iteration count. That number is the
subject here: this measures the *slope* -- bytes of peak RSS per iteration --
rather than a peak, because the slope is what "grows forever" means and it is
what regions are meant to take to zero.

Measuring a slope rather than a peak also makes the number stable enough to
assert on. The base RSS of a compiled binary depends on the libc, the loader and
the kernel; the difference between two runs of the *same* binary at different
iteration counts cancels all of it, and what is left is driven by an exact
allocation count.

The ceilings below are today's behaviour plus headroom, so this is a ratchet: it
fails if a change makes the leak worse, and the ceilings come down as MEMORY.md's
layers land. `control` is the harness's own teeth -- a loop allocating nothing
must measure flat, and if it does not, the measurement is broken rather than the
compiler.

Run directly; `run_compare.py` runs it after the fuzz harnesses, once per
backend.
"""
from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

# Iteration counts to measure at. Three points rather than two so linearity can
# be checked: a leak per allocation is a straight line, and anything else (a
# table doubling, a one-off buffer) is not, and would make a two-point slope a
# fiction.
COUNTS = (100_000, 200_000, 400_000)

# name -> (loop body, ceiling in bytes per iteration)
#
# Each body allocates exactly one value per iteration and drops it. The
# accumulator is what stops the allocation being dead code: its result is
# printed, so the value has to be built.
SHAPES: dict[str, tuple[str, float]] = {
    # A loop that allocates nothing. Not a leak measurement -- a check that the
    # measurement itself reads zero when there is nothing to find.
    "control": ("    t = i * 2\n    total = total + t\n", 2.0),
    # Measured 49.8 / 152.3 / 443.5 B/iter with nothing reclaimed; ceilings are
    # those plus ~25%. DESIGN.md's table reports ~104 for a string and ~149 for
    # a list -- the list agrees, and the string differs because `str(i)` builds
    # a 1-6 byte buffer where that measurement built a longer one. A dict costs
    # the most by far because it allocates nine parallel columns, sized for
    # eight entries and sixteen hash slots, to hold one key.
    "string": ("    s = str(i)\n    total = total + len(s)\n", 65.0),
    "list": ("    xs = [i, i + 1, i + 2]\n    total = total + len(xs)\n", 190.0),
    "dict": ("    d = {\"k\": i}\n    total = total + len(d)\n", 550.0),
}

# The same list allocation, inside a function instead of at module level.
#
# Not a duplicate: the escape analysis (MEMORY.md stage 2) says these two are
# different problems. At module level every binding is a *global*, so `xs = [..]`
# stores into a slot that outlives the loop and no region can roll it back --
# reclaiming it needs the collector. In a function `xs` is a local, the value
# dies with the iteration, and rollback alone is enough. Both leak identically
# today; when regions land this one should go to zero and the module-level `list`
# above should not move, and a harness that could not tell them apart would
# report that as regions having done nothing.
FUNCTION_SCOPED = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        xs = [i, i + 1, i + 2]\n"
    "        total = total + len(xs)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
# A loop calling a helper that allocates. The shape *frame* regions reclaim:
# `xs` dies when `build` returns, so the region frees it once per call rather
# than once per program -- where `list_in_fn` above allocates inside a loop that
# never returns until the work is done, and so needs loop regions instead.
#
# It is also the ordinary shape of real code: platformdirs is 85% function-scoped
# allocations, and this is what they look like.
CALL_SCOPED = (
    "def build(i):\n"
    "    xs = [i, i + 1, i + 2]\n"
    "    return len(xs)\n"
    "\n"
    "total = 0\n"
    "for i in range({count}):\n"
    "    total = total + build(i)\n"
    "print(total)\n"
)
# The same, allocating strings: an f-string per iteration inside a function.
# Every `str()`, f-string and concatenation goes through the string table, so
# this is the shape most real code allocates in.
STRING_SCOPED = (
    "def label(i):\n"
    "    s = f\"item {i}\"\n"
    "    return len(s)\n"
    "\n"
    "total = 0\n"
    "for i in range({count}):\n"
    "    total = total + label(i)\n"
    "print(total)\n"
)
SHAPES_WHOLE_PROGRAM: dict[str, tuple[str, float]] = {
    "list_in_fn": (FUNCTION_SCOPED, 190.0),
    "list_in_call": (CALL_SCOPED, 190.0),
    "string_in_call": (STRING_SCOPED, 200.0),
    "dict_in_call": (
        "def tally(i):\n"
        "    d = {\"a\": i, \"b\": i + 1}\n"
        "    return len(d)\n"
        "\n"
        "total = 0\n"
        "for i in range({count}):\n"
        "    total = total + tally(i)\n"
        "print(total)\n",
        700.0,
    ),
}

# Ceilings that apply only with the IR path on, where regions run.
#
# Both shapes measure 152 B/iter without regions and 0.0 with them -- the frame
# region frees `list_in_call`'s list when the helper returns, and the loop region
# frees `list_in_fn`'s at the top of the next iteration. Asserting it separately
# is what stops the win being lost silently: the shared ceiling above has to
# accommodate the emitter, which still leaks the lot.
CEILINGS_WITH_REGIONS: dict[str, float] = {
    "list_in_call": 40.0,
    "list_in_fn": 40.0,
    # 129.9 without regions. Not zero with them because the string table's three
    # columns still grow -- 16 bytes per id, since this cut frees buffers and
    # does not reuse ids. The lists reach 0.0 instead because pairing the malloc
    # with a free lets LLVM delete the allocation outright, which it cannot do
    # for a buffer built by rendering a number into it.
    #
    # This ceiling was 20.0, set against a measured 6.6, and 6.6 was the
    # staircase talking. Measured at 50k..1.6M the marginal cost per iteration
    # runs 51, 64, 15, 22, 24: the early points sit on table doublings and the
    # slope only settles past ~800k. The settled figure is ~24, and the three
    # points this harness uses land wherever the doublings put them.
    #
    # That 24 is a floor, not a leak, and the shape of the evidence says so:
    #
    #   no string allocated      0.0 B/iter   -- regions reclaim everything
    #   one `str(i)`            26.3
    #   one f-string            24.2
    #   two f-strings           47.4          -- linear in string *sites*
    #
    # Nothing is retained per *byte*; something is retained per *id*, and ids are
    # a monotonic watermark by design (`pyib_next_string_id`), because
    # `pyib_id_index`'s bounds check is only sound while they never repeat. No
    # amount of buffer reclamation reaches it. Stage 4 -- id reuse with the
    # generation counter that makes a stale id detectable -- is what does, and
    # this number is the measurement it should be judged against.
    #
    # 40.0 leaves the same headroom over 24 that `dict_in_call` leaves over 212.
    "string_in_call": 40.0,
    # 596 without regions, 212 with: the six per-dict buffers are freed and the
    # nine table columns are not, since ids are not reused. The largest residue
    # of any shape, and the clearest argument for stage 4.
    "dict_in_call": 250.0,
}

# Below this the slope is noise rather than a leak, and the shape of the line
# says nothing worth checking.
FLAT_SLOPE = 4.0

# A leak per allocation is a straight line, but the id tables double, so the
# truth is a staircase and where the three measurement points land on it moves
# the middle one -- the string shape bends 19% for that reason alone. Only a
# bend far past that is evidence the slope describes something other than a
# per-allocation cost.
MAX_BEND = 0.5


def program(body: str, count: int) -> str:
    return f"total = 0\nfor i in range({count}):\n{body}print(total)\n"


def peak_rss_bytes(args: list[str], cwd: Path) -> int:
    """Peak RSS of one child process.

    `os.wait4` reports rusage for *that* child, where
    `getrusage(RUSAGE_CHILDREN)` reports a high-water mark across every child
    reaped so far -- which would make each measurement the maximum of itself and
    every larger run before it.
    """
    proc = subprocess.Popen(
        args, cwd=str(cwd), stdout=subprocess.DEVNULL, stderr=subprocess.PIPE
    )
    _, status, usage = os.wait4(proc.pid, 0)
    proc.stderr.close()
    if status != 0:
        raise RuntimeError(f"{args[0]} exited with status {status}")
    # ru_maxrss is kilobytes on Linux and bytes on macOS.
    return usage.ru_maxrss if sys.platform == "darwin" else usage.ru_maxrss * 1024


def slope(points: list[tuple[int, int]]) -> float:
    """Bytes per iteration, from the first and last points."""
    (low_n, low_rss), (high_n, high_rss) = points[0], points[-1]
    return (high_rss - low_rss) / (high_n - low_n)


def linearity(points: list[tuple[int, int]]) -> float:
    """How far the middle point sits from the line through the outer two.

    Reported as a fraction of the total rise. A per-allocation leak is a
    straight line; a large deviation means the slope above is describing
    something else, and the number should not be trusted.
    """
    (low_n, low_rss), (mid_n, mid_rss), (high_n, high_rss) = points
    rise = high_rss - low_rss
    if rise <= 0:
        return 0.0
    expected = low_rss + rise * (mid_n - low_n) / (high_n - low_n)
    return abs(mid_rss - expected) / rise


def main() -> int:
    tests_dir = Path(__file__).resolve().parent
    project_root = tests_dir.parent
    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)

    failures: list[str] = []
    rows: list[str] = []

    def source_for(shape: str, count: int) -> str:
        if shape in SHAPES:
            return program(SHAPES[shape][0], count)
        # A plain substitution, not `str.format`: these templates are Python
        # source full of braces -- an f-string, a dict literal -- and every one
        # of them would have to be doubled to survive a format call.
        return SHAPES_WHOLE_PROGRAM[shape][0].replace("{count}", str(count))

    ceilings = {
        name: ceiling
        for name, (_, ceiling) in (*SHAPES.items(), *SHAPES_WHOLE_PROGRAM.items())
    }
    # `run_compare.py` runs this once per backend by setting the same variable
    # the compiler reads, so the harness can tell which one it is measuring.
    if os.environ.get("PYIB_USE_IR"):
        ceilings.update(CEILINGS_WITH_REGIONS)

    for name, ceiling in ceilings.items():
        points: list[tuple[int, int]] = []
        for count in COUNTS:
            source = artifacts / f"memory_{name}_{count}.py"
            binary = artifacts / f"memory_{name}_{count}"
            source.write_text(source_for(name, count), encoding="utf-8")
            compiled = subprocess.run(
                [str(pyib), str(source), str(binary)],
                capture_output=True,
                text=True,
                cwd=str(project_root),
            )
            if compiled.returncode != 0:
                failures.append(f"  {name}: pyib failed to compile it: {compiled.stderr.strip()}")
                break
            points.append((count, peak_rss_bytes([str(binary)], project_root)))
        if len(points) != len(COUNTS):
            continue

        per_iteration = slope(points)
        bend = linearity(points)
        peaks = ", ".join(f"{rss / 1024:.0f}K@{n // 1000}k" for n, rss in points)
        rows.append(
            f"  {name:<8} {per_iteration:7.1f} B/iter"
            f"   (ceiling {ceiling:5.1f}, bend {bend:.0%})   {peaks}"
        )

        if per_iteration > ceiling:
            failures.append(
                f"  {name}: {per_iteration:.1f} bytes per iteration, ceiling {ceiling:.1f}\n"
                f"    peaks: {peaks}"
            )
        elif per_iteration > FLAT_SLOPE and bend > MAX_BEND:
            # Only worth saying when the slope passed and is large enough to
            # mean anything: a number that is not a line is not the number this
            # harness claims to report.
            failures.append(
                f"  {name}: growth is not linear (middle point off by {bend:.0%} of the rise),\n"
                f"    so the slope is not a per-allocation cost\n"
                f"    peaks: {peaks}"
            )

    print("\n".join(rows))
    if failures:
        print(f"\n{len(failures)} of {len(ceilings)} allocation shapes regressed:\n")
        print("\n".join(failures))
        return 1

    print(f"\nall {len(ceilings)} allocation shapes within their ceilings")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
