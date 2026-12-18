#!/usr/bin/env python3
"""Every runtime primitive, against CPython's, one operation per row.

    python3.12 benchmarks/bench_runtime.py
    python3.12 benchmarks/bench_runtime.py --filter str    # a substring of the label
    python3.12 benchmarks/bench_runtime.py --runs 7        # samples per row

WHAT THIS ASKS. `bench_compare.py` asks whether a whole *program* is faster
than CPython's, which it always is, and whose answer is mostly the interpreter
loop. This asks a narrower question with a sharper answer: **is this one
operation faster than CPython's version of it, and by how much?** pyib should
win everything -- it has unboxed doubles and no interpreter -- so any row where
it does not is a defect, and the size of the win is a rough map of where the
runtime's attention has and has not gone.

That question found finding 19. A profile had named `pyib_list_sort` as half of
its driver and left it there as a comparator to specialise; this said pyib was
21x slower than `list.sort()` on an already sorted list, which is a different
problem with a different fix. A profile ranks a program's own parts against each
other and cannot tell you the whole thing is in the wrong shape.

HOW TO READ IT. The rows are in three groups because three different things are
being measured and they are not comparable to each other:

  * READS touch existing structures and allocate nothing. This is where pyib
    should be furthest ahead, and is -- two to fifteen times. Both sides reach
    their key through an array index, because the CPython side cannot avoid one
    and generating the key inline here instead would flatter pyib by the
    difference.

  * TEMPORARIES produce a value and release it before the next iteration, which
    is the shape a loop body has. Both sides are in a steady state: the string
    is freed and its row comes back round.

  * ACCUMULATING keeps everything it builds, on both sides. A program reading a
    file into a list of lines pays exactly this, and it is a different cost from
    the same operation in a loop that throws its result away.

  * SORT is per element, so it lands in the same column as the rest.

WHY IT IS BUILT AND RUN THE WAY IT IS. Four ways of measuring this wrongly were
each tried first and each gave a plausible, actionable, wrong answer. They are
easy to fall back into, so the reasons are here rather than in a commit message.

  1. **Link-time optimisation is not optional.** A compiled program has the
     runtime's bitcode merged into its module before optimisation, so calls into
     it inline. A harness that links object files does not, and every runtime
     call is a real call: `dict store` read 142.7 ns that way against 48.8 with
     `-flto`. The build below uses `-flto` for that reason and not for speed.

  2. **A temporary has to be released.** A loop that builds 400k strings and
     keeps them measures a string table growing through 400k cold rows, not what
     it costs to make a string: 174.5 ns accumulating against 44.9 releasing.
     CPython frees a discarded string at once, so a comparison against it that
     does not release is not a comparison. Hence the two separate groups.

  3. **One workload per process.** Anything measured after 800k live
     allocations is measuring those: building a 400k-entry int dict read 225.7
     ns an element in a process that had already built two 400k string
     collections, and 55.2 in one that had not. `list append` read 78.1 ns after
     the string rows and 7.6 on its own. Every row below is its own process, on
     both sides.

  4. **One sample is not a measurement.** Reversed-order sorting read 51 ms and
     11.5 ms on consecutive attempts. Each row is the minimum of `--runs`
     separate processes, which is the statistic that survives a noisy machine.

The C side is `benchmarks/bench_runtime.c`; the labels have to match, and the
accumulating sizes are `SCALE` there and `SCALE` here.
"""

from __future__ import annotations

import argparse
import random
import subprocess
import sys
import time
from pathlib import Path

READS = 2_000_000
TEMPS = 400_000
SCALE = 400_000
SORTED_LENGTH = 200_000

#: (group, index, label, CPython setup, CPython statement, iterations).
#:
#: The statement is timed with an empty loop of the same length subtracted, so
#: what is left is the operation and the one or two loads that reach it. Both
#: sides do the same amount of indexing where indexing is unavoidable.
ROWS: list[tuple[str, int, str, str, str, int]] = [
    # ------------------------------------------------------------- reads
    ("read", 0, "dict lookup hit, int key",
     f"d={{i:i for i in range({SCALE})}}\n"
     f"import random\nr=random.Random(1)\nks=[r.randrange({SCALE}) for _ in range(1<<16)]",
     "d[ks[_i & 0xffff]]", READS),
    ("read", 1, "dict lookup miss, int key",
     f"d={{i:i for i in range({SCALE})}}\nks=[{SCALE}+i for i in range(1<<16)]",
     "ks[_i & 0xffff] in d", READS),
    ("read", 2, "dict lookup hit, str key",
     f"ks=['key%08d'%i for i in range({SCALE})]\nd=dict(zip(ks,range({SCALE})))\n"
     f"import random\nr=random.Random(1)\nqs=[ks[r.randrange({SCALE})] for _ in range(1<<16)]",
     "d[qs[_i & 0xffff]]", READS),
    ("read", 3, "set contains hit, int",
     f"s=set(range({SCALE}))\nimport random\nr=random.Random(1)\n"
     f"ks=[r.randrange({SCALE}) for _ in range(1<<16)]",
     "ks[_i & 0xffff] in s", READS),
    ("read", 4, "set contains miss, int",
     f"s=set(range({SCALE}))\nks=[{SCALE}+i for i in range(1<<16)]",
     "ks[_i & 0xffff] in s", READS),
    ("read", 5, "str find, hit", "a='the quick brown fox jumps over'\nn='jumps'",
     "a.find(n)", READS),
    ("read", 6, "str find, miss", "a='the quick brown fox jumps over'\nn='zebra'",
     "a.find(n)", READS),
    ("read", 7, "str startswith", "a='the quick brown fox jumps over'\nn='jumps'",
     "a.startswith(n)", READS),
    ("read", 8, "str compare",
     "a='the quick brown fox jumps over'\nb='the lazy dog and then some more'",
     "a<b", READS),
    ("read", 9, "str equal, differ",
     "a='the quick brown fox jumps over'\nb='the lazy dog and then some more'",
     "a==b", READS),
    # -------------------------------------------------------- temporaries
    ("temp", 0, "str new (10 bytes)", "", "'n%09d'%_i", TEMPS),
    ("temp", 1, "str concat (30+31)",
     "a='the quick brown fox jumps over'\nb='zebra'", "a+b", TEMPS),
    ("temp", 2, "str slice [4:15]", "a='the quick brown fox jumps over'", "a[4:15]", TEMPS),
    ("temp", 3, "str upper (12)", "up='Hello, World'", "up.upper()", TEMPS),
    ("temp", 4, "str replace",
     "a='the quick brown fox jumps over'\nn='jumps'\nm='zebra'", "a.replace(n,m)", TEMPS),
    ("temp", 5, "str split, 6 parts",
     "a='the quick brown fox jumps over'\nsp=' '", "a.split(sp)", TEMPS),
    ("temp", 6, "str join, 6 parts",
     "a='the quick brown fox jumps over'\nsp=' '\nparts=a.split(sp)", "sp.join(parts)", TEMPS),
    # ------------------------------------------------------- accumulating
    ("accum", 0, "build a list of 400k ints", "xs=[]", "xs.append(_i)", SCALE),
    ("accum", 1, "build a list of 400k strings", "xs=[]", "xs.append('item%08d'%_i)", SCALE),
    ("accum", 2, "build a 400k int set", "s=set()", "s.add(_i)", SCALE),
    ("accum", 3, "build a 400k int->int dict", "d={}", "d[_i]=_i", SCALE),
    ("accum", 4, "build a 400k str->int dict", "d={}", "d['item%08d'%_i]=_i", SCALE),
]

#: The sort rows are timed whole rather than per iteration, so they build their
#: list outside the clock and divide by its length afterwards.
SORTS: list[tuple[int, str, str]] = [
    (0, "sort: shuffled ints", f"[r.randrange(1000000) for _ in range({SORTED_LENGTH})]"),
    (1, "sort: already sorted", f"list(range({SORTED_LENGTH}))"),
    (2, "sort: reversed", f"list(range({SORTED_LENGTH},0,-1))"),
    (3, "sort: nearly sorted",
     f"[i+(r.randrange(1000) if r.randrange(100)==0 else 0) for i in range({SORTED_LENGTH})]"),
    (4, "sort: 32 distinct", f"[r.randrange(32) for _ in range({SORTED_LENGTH})]"),
    (5, "sort: random strings", f"['k%09d'%r.randrange(10**9) for _ in range({SORTED_LENGTH})]"),
]

GROUP_TITLES = {
    "read": "reads -- existing structures, nothing allocated",
    "temp": "temporaries -- produced and released, as a loop body does",
    "accum": "accumulating -- everything kept, on both sides",
    "sort": "sort -- nanoseconds per element",
}


def build(project_root: Path) -> Path:
    """The C driver, with the runtime linked the way a compiled program has it."""
    artifacts = project_root / "tests" / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)
    binary = artifacts / "bench_runtime"
    sources = [str(project_root / "benchmarks" / "bench_runtime.c")]
    sources += sorted(str(p) for p in (project_root / "runtime").rglob("*.c"))
    command = ["clang", "-O2", "-flto",
               f"-I{project_root / 'runtime'}", f"-I{project_root / 'runtime/core'}",
               f"-I{project_root / 'runtime/numpy'}", f"-I{project_root / 'runtime/capi'}",
               *sources, "-o", str(binary), "-lm"]
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        raise SystemExit(f"could not build {binary}")
    return binary


def time_pyib(binary: Path, group: str, index: int, runs: int) -> tuple[str, float]:
    """One row, `runs` separate processes, the fastest of them."""
    label = ""
    best = float("inf")
    for _ in range(runs):
        out = subprocess.run([str(binary), group, str(index)],
                             capture_output=True, text=True, check=True).stdout
        label, ns = out.strip().split("\t")
        best = min(best, float(ns))
    return label, best


def time_cpython_here(group: str, index: int) -> float:
    """The CPython side of one row, in this process, which is a fresh one."""
    if group == "sort":
        _, _, build_expr = SORTS[index]
        namespace: dict = {}
        exec("import random\nr=random.Random(1)\nvs=" + build_expr, namespace)
        values = namespace["vs"]
        start = time.perf_counter()
        values.sort()
        return (time.perf_counter() - start) * 1e9 / SORTED_LENGTH

    _, _, _, setup, statement, count = next(
        row for row in ROWS if row[0] == group and row[1] == index)
    namespace = {}
    exec(setup, namespace)
    body = compile(f"for _i in range({count}):\n    {statement}", "<bench>", "exec")
    empty = compile(f"for _i in range({count}):\n    pass", "<bench>", "exec")
    start = time.perf_counter()
    exec(body, namespace)
    middle = time.perf_counter()
    exec(empty, namespace)
    end = time.perf_counter()
    return ((middle - start) - (end - middle)) * 1e9 / count


def time_cpython(group: str, index: int, runs: int) -> float:
    """The same, but each sample in its own interpreter -- rule 3 applies to
    CPython as much as to pyib, and its own garbage is what would otherwise be
    left lying about between rows."""
    best = float("inf")
    for _ in range(runs):
        out = subprocess.run(
            [sys.executable, str(Path(__file__).resolve()), "--one", group, str(index)],
            capture_output=True, text=True, check=True).stdout
        best = min(best, float(out.strip()))
    return best


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--filter", default="", help="substring of the row label")
    parser.add_argument("--runs", type=int, default=5, help="samples per row")
    parser.add_argument("--one", nargs=2, metavar=("GROUP", "INDEX"),
                        help=argparse.SUPPRESS)
    args = parser.parse_args()

    if args.one:
        print(f"{time_cpython_here(args.one[0], int(args.one[1])):.4f}")
        return 0

    project_root = Path(__file__).resolve().parent.parent
    binary = build(project_root)

    plan = [(group, index, label) for group, index, label, *_ in ROWS]
    plan += [("sort", index, label) for index, label, *_ in SORTS]
    plan = [row for row in plan if args.filter in row[2]]
    if not plan:
        raise SystemExit(f"no row's label contains {args.filter!r}")

    behind: list[str] = []
    current_group = None
    print(f"{'':40}{'pyib':>10}{'CPython':>10}{'':>10}")
    for group, index, expected in plan:
        label, pyib_ns = time_pyib(binary, group, index, args.runs)
        if label != expected:
            raise SystemExit(
                f"bench_runtime.c calls {group} {index} {label!r}, this file calls it "
                f"{expected!r} -- the two tables have drifted apart")
        if group != current_group:
            print(f"\n{GROUP_TITLES[group]}")
            current_group = group
        cpython_ns = time_cpython(group, index, args.runs)
        ratio = cpython_ns / pyib_ns if pyib_ns else float("inf")
        flag = "" if ratio >= 1.0 else "   <-- behind"
        if ratio < 1.0:
            behind.append(f"{label} ({1 / ratio:.2f}x slower)")
        print(f"  {label:38}{pyib_ns:9.2f}{cpython_ns:10.2f}   {ratio:5.2f}x{flag}")

    print()
    if behind:
        print("pyib is behind CPython on:")
        for line in behind:
            print(f"  - {line}")
        print("\nEach of those is a defect rather than a tuning opportunity: this")
        print("is a compiler with unboxed values against an interpreter.")
    else:
        print("pyib is ahead of CPython on every operation measured.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
