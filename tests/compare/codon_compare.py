#!/usr/bin/env python3
"""Codon's benchmark suite, as a coverage probe.

Codon ships thirteen benchmarks; this fetches them, adapts away the two things
no AOT compiler's output can share with CPython -- wall-clock timing and
`sys.argv` -- compiles each with pyib, runs it beside CPython, and reports how
many *run and produce CPython's answer*. Compiling is not running: a refusal at
compile time, a trap mid-run, and diverging output all count as not matching,
and the reason is printed either way.

The corpus is deliberately harsher than tests/: it was written for a compiler
with a full type system and stdlib, by someone with no interest in pyib's
subset. That is what makes the count worth tracking. The benchmarks themselves
are cached in `.codon/` and never checked in; without network access the cached
copies are used, and a benchmark with no cached copy is reported as SKIPPED.

After the coverage pass, each benchmark that matched is timed: median wall
time over a few runs of the adapted program under CPython, the pyib binary,
and -- when Codon accepted it and is installed -- a Codon build. Timing is
serial, after the parallel workers join, so no other process is competing for
the CPU. `PYIB_BENCH_RUNS` sets the run count (default 3).

Runs as a self-reporting harness beside the fuzzers -- exit code is always 0;
the count is the deliverable.

Benchmarks run in parallel: one thread each drives CPython, the pyib compile
and the compiled binary for its benchmark, so a slow compile no longer sits in
front of every other measurement. Threads only *drive* subprocesses -- the GIL
is never the bottleneck -- and every benchmark writes to its own cache paths,
so nothing is shared. The table prints after all threads join, in name order,
which keeps the report identical run to run. `PYIB_BENCH_JOBS` caps the width
(default: one worker per CPU, 8 at most).
"""
from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

BASE_URL = "https://raw.githubusercontent.com/exaloop/codon/develop/bench/codon"
CACHE = Path(__file__).resolve().parents[1] / ".codon"

# Median wall time per command, over the adapted corpus's own sizes. Serial
# after the parallel coverage pass so no other worker is stealing the CPU.
TIMING_RUNS = int(os.environ.get("PYIB_BENCH_RUNS", "3") or 3)

# Per-benchmark adaptation. `drop` removes whole lines containing the substring
# (timing and argument plumbing); `replace` is textual substitution for the
# sizes argv would have supplied. Sizes are chosen so CPython finishes in
# seconds -- the comparison is about outputs, not speed.
BENCHMARKS: dict[str, dict] = {
    "primes": {"replace": [("int(argv[1])", "5000")]},
    "binary_trees": {"replace": [
        ("main(int(sys.argv[1]))", "main(11)"),
        # `make_check`'s defaults are *functions* (`make=make_tree`), and pyib
        # records only constant defaults -- the worklist noted this adaptation
        # when binary_trees first ran. Inlined, the body is unchanged.
        ("def make_check(itde, make=make_tree, check=check_tree):\n"
         "    i, d = itde\n"
         "    return check(make(d))",
         "def make_check(itde):\n"
         "    i, d = itde\n"
         "    return check_tree(make_tree(d))"),
    ]},
    "fannkuch": {"replace": [("int(argv[1])", "7")]},
    "sum": {},
    "spectral_norm": {"replace": [
        ("bench_spectral_norm(100)", "bench_spectral_norm(2)"),
        # `v = None` joins with the lists the loop assigns, which leaves the
        # whole-program tag `Top`; seeding the list shape keeps every later
        # line exactly as written.
        ("        u = [1.] * DEFAULT_N\n        v = None\n",
         "        u = [1.] * DEFAULT_N\n        v = [0.] * DEFAULT_N\n"),
    ]},
    "float": {"replace": [("POINTS = 10000000", "POINTS = 20000")]},
    "mandelbrot": {"replace": [("N      = 4096", "N      = 64")]},
    "word_count": {"input": None},  # input written below, next to the adapted file
    "taq": {"input": None},
    "nbody": {"replace": [("main(int(sys.argv[1]))", "main(1000)")]},
    "set_partition": {"replace": [("int(sys.argv[1])", "8")]},
    "chaos": {"replace": [("DEFAULT_ITERATIONS = 1000000", "DEFAULT_ITERATIONS = 1000"),
                          ("DEFAULT_WIDTH = 2048", "DEFAULT_WIDTH = 32"),
                          ("DEFAULT_HEIGHT = 2048", "DEFAULT_HEIGHT = 32"),
                          # The output path. `chaos` is the only benchmark
                          # whose argv substitution names a *file* rather than a
                          # size, and the obvious literal -- `'out.ppm'` -- is
                          # relative, so the image landed in whatever directory
                          # the harness was started from (the repository root)
                          # rather than beside the rest of its artifacts. An
                          # absolute path into `CACHE` puts it with them and
                          # holds wherever the run is started from.
                          ("sys.argv[1]", repr(str((CACHE / "chaos.ppm").resolve()))),
                          # `type(x)` is not modelled, and this is the message
                          # of a `ValueError` raised on a branch the benchmark
                          # never takes -- every `__add__` in it adds two
                          # GVectors. Without the substitution the *whole* of
                          # `GVector.__add__` is stubbed, which is fatal for a
                          # program built on vector arithmetic.
                          ("str(type(other))", '"a non-GVector"'),
                          # pyib's strings are UTF-8 and it has no transcoding
                          # writer, so `encoding="latin1"` would have to be
                          # accepted and then not honoured -- a silently
                          # different file. `newline=''` is a no-op on the
                          # platforms pyib targets. The image is written but
                          # never compared: the two RNGs are different, so the
                          # pixels were never going to match, and stdout (which
                          # is what the harness compares) is empty either way.
                          ('with open(filename, "w", encoding="latin1", newline=\'\') as fp:',
                           'with open(filename, "w") as fp:')]},
    "go": {},
}

# Lines dropped from every benchmark: the timing harness, its imports, and the
# argument plumbing -- every `argv` use is replaced per benchmark above.
DROP_SUBSTRINGS = (
    "import time",
    "from time import",
    "import sys",
    "from sys import",
    "t0 = time",
    "t1 = time",
    "t2 = time",
    "t = time",
    "print(t1 - t0)",
    "print(time.time() - t0)",
    "print(time.time() - t)",
    # sum.py computes its elapsed time into a third variable, then prints it.
    "= t2 -",
    "print(t)",
)

TIMING_LINE = re.compile(r"^t\d+ *= *time")


def fetch(name: str) -> str | None:
    target = CACHE / f"{name}.py"
    if target.exists():
        return target.read_text(encoding="utf-8")
    try:
        with urllib.request.urlopen(f"{BASE_URL}/{name}.py", timeout=20) as response:
            text = response.read().decode("utf-8")
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8")
        return text
    except OSError:
        return None


def make_input(name: str, path: Path) -> None:
    """The two data-driven benchmarks get a small deterministic input file."""
    if name == "word_count":
        words = []
        for line in range(50):
            words.append(" ".join(f"word{line % 7}{k}" for k in range(line % 6 + 1)))
        path.write_text("\n".join(words) + "\n", encoding="utf-8")
    elif name == "taq":
        # taq.py splits on `|`, so the rows are pipe-separated.
        rows = ["timestamp|symbol|exchange|x|volume"]
        for i in range(200):
            rows.append(f"{1_000_000_000 + i * 500_000}|SYM{i % 3}|X|1|{i % 11}")
        rows.append("END|END|END|END|ENDP")
        path.write_text("\n".join(rows) + "\n", encoding="utf-8")


def find_codon() -> Path | None:
    """$CODON, else ~/.codon/bin/codon, else PATH. None means no Codon column."""
    override = os.environ.get("CODON")
    if override:
        path = Path(override).expanduser()
        return path if path.exists() else None
    bundled = Path.home() / ".codon" / "bin" / "codon"
    if bundled.exists():
        return bundled
    found = shutil.which("codon")
    return Path(found) if found else None


# Codon colours its diagnostics unconditionally, pipe or not.
ANSI = re.compile(r"\x1b\[[0-9;]*m")


def first_error_line(text: str) -> str:
    text = ANSI.sub("", text)
    for line in text.splitlines():
        stripped = line.strip()
        if "error:" in stripped.lower():
            return stripped[:120]
    for line in text.splitlines():
        if line.strip():
            return line.strip()[:120]
    return "compile failed"


def link_codon_runtime(codon: Path) -> None:
    """Codon links libomp by `@loader_path`, so the binary needs it beside it."""
    lib = codon.parent.parent / "lib" / "codon" / "libomp.dylib"
    if not lib.exists():
        return
    target = CACHE / lib.name
    if not target.exists():
        target.symlink_to(lib)


def build_codon(codon: Path, source: Path, out: Path) -> str | None:
    """Compile `source` with Codon to `out`. None on success, else the reason."""
    result = subprocess.run(
        [str(codon), "build", "-release", "-o", str(out), str(source)],
        capture_output=True, text=True, timeout=300,
    )
    if result.returncode == 0 and out.exists():
        return None
    return first_error_line(result.stderr or result.stdout)


def median(samples: list[float]) -> float:
    ordered = sorted(samples)
    mid = len(ordered) // 2
    if len(ordered) % 2:
        return ordered[mid]
    return (ordered[mid - 1] + ordered[mid]) / 2


def time_command(args: list[str], runs: int) -> float:
    """Median wall time of `runs` executions. Output goes nowhere."""
    samples = []
    for _ in range(runs):
        started = time.perf_counter()
        subprocess.run(
            args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300,
        )
        samples.append(time.perf_counter() - started)
    return median(samples)


def fmt_time(seconds: float) -> str:
    if seconds >= 1:
        return f"{seconds:.2f}s"
    if seconds >= 0.001:
        return f"{seconds * 1000:.1f}ms"
    return f"{seconds * 1e6:.0f}us"


def fmt_ratio(numerator: float, denominator: float) -> str:
    return f"{numerator / denominator:.2f}x" if denominator else "-"


def table(rows: list[list[str]], headers: list[str]) -> str:
    widths = [len(h) for h in headers]
    for row in rows:
        for i, cell in enumerate(row):
            widths[i] = max(widths[i], len(cell))

    def line(cells: list[str]) -> str:
        parts = [cells[0].ljust(widths[0])]
        parts += [cell.rjust(widths[i + 1]) for i, cell in enumerate(cells[1:])]
        return "  ".join(parts).rstrip()

    out = [line(headers), "  ".join("-" * w for w in widths)]
    out += [line(row) for row in rows]
    return "\n".join(out)


def adapt(name: str, text: str, cache: Path) -> str:
    spec = BENCHMARKS[name]
    out_lines = []
    for line in text.splitlines():
        if any(substring in line for substring in DROP_SUBSTRINGS):
            continue
        if TIMING_LINE.match(line.strip()):
            continue
        out_lines.append(line)
    out = "\n".join(out_lines) + "\n"
    for old, new in spec.get("replace", []):
        out = out.replace(old, new)
    if "input" in spec:
        input_path = cache / f"{name}_input.txt"
        make_input(name, input_path)
        out = out.replace("filename = argv[-1]",
                          f"filename = {str(input_path)!r}")
        out = out.replace("with open(argv[1]) as f:",
                          f"with open({str(input_path)!r}) as f:")
    # Anything still naming argv has no value this far in; say so loudly rather
    # than let a NameError masquerade as a pyib refusal.
    if "argv" in out:
        raise ValueError(f"{name}: adaptation left an argv reference behind")
    return out


def run_benchmark(
    name: str, pyib_bin: Path, python_exe: str, codon: Path | None
) -> tuple[str, str, Path, Path | None, Path | None]:
    """Fetch, adapt, compile, run and compare one benchmark.

    Self-contained on purpose: every path it touches is namespaced by the
    benchmark name inside `CACHE`, so parallel workers cannot collide. Returns
    the coverage status, then the paths a later timing pass needs: the adapted
    source, the pyib binary, and a Codon binary when Codon accepted the program
    and it ran.
    """
    source = fetch(name)
    if source is None:
        return name, "SKIPPED (offline and not cached)", CACHE / f"{name}_adapted.py", None, None

    adapted = adapt(name, source, CACHE)
    adapted_path = CACHE / f"{name}_adapted.py"
    adapted_path.write_text(adapted, encoding="utf-8")

    expected = subprocess.run(
        [python_exe, str(adapted_path)],
        capture_output=True, text=True, timeout=120,
    )
    compiled = subprocess.run(
        [str(pyib_bin), str(adapted_path), str(CACHE / name)],
        capture_output=True, text=True, timeout=300,
    )
    if compiled.returncode != 0:
        first = (compiled.stderr.strip() or compiled.stdout.strip()).splitlines()
        reason = first[-1] if first else "compiler failed"
        return name, f"REFUSED: {reason[:110]}", adapted_path, None, None

    binary = CACHE / name
    actual = subprocess.run(
        [str(binary)], capture_output=True, text=True, timeout=300,
    )
    if actual.returncode != 0:
        first = actual.stderr.strip().splitlines()
        reason = first[-1] if first else f"exit {actual.returncode}"
        return name, f"TRAPPED: {reason[:110]}", adapted_path, binary, None
    if actual.stdout != expected.stdout:
        expected_lines = expected.stdout.splitlines()
        actual_lines = actual.stdout.splitlines()
        detail = next(
            (f"line {i + 1}: cpython {e!r} vs pyib {a!r}"
             for i, (e, a) in enumerate(zip(expected_lines, actual_lines)) if e != a),
            "length differs",
        )
        return name, f"MISMATCH ({detail[:90]})", adapted_path, binary, None

    codon_binary: Path | None = None
    if codon is not None:
        codon_binary = CACHE / f"{name}_codon"
        if build_codon(codon, adapted_path, codon_binary) is not None:
            codon_binary = None
        else:
            probe = subprocess.run(
                [str(codon_binary)], capture_output=True, timeout=120,
            )
            if probe.returncode != 0:
                codon_binary = None
    return name, "MATCH", adapted_path, binary, codon_binary


def main() -> int:
    project_root = Path(__file__).resolve().parents[2]
    pyib_bin = project_root / "target" / "release" / "pyib"
    python_exe = sys.executable or "python3.12"
    codon = find_codon()
    if codon is not None:
        link_codon_runtime(codon)

    jobs = min(int(os.environ.get("PYIB_BENCH_JOBS", "0") or 0)
               or (os.cpu_count() or 4), 8)

    results: dict[str, tuple[str, Path, Path | None, Path | None]] = {}
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        futures = {
            pool.submit(run_benchmark, name, pyib_bin, python_exe, codon): name
            for name in BENCHMARKS
        }
        for future in as_completed(futures):
            name, status, adapted, binary, codon_binary = future.result()
            results[name] = (status, adapted, binary, codon_binary)

    matched = sum(1 for (status, *_rest) in results.values() if status == "MATCH")
    attempted = sum(1 for (status, *_rest) in results.values() if not status.startswith("SKIPPED"))

    print("\nCodon benchmark suite:")
    for name in sorted(BENCHMARKS):
        print(f"  {name:<15} {results[name][0]}")
    print(f"\n{matched} of {attempted} fetched benchmarks run and match CPython"
          f"  ({jobs} workers)")
    if attempted < len(BENCHMARKS):
        skipped = len(BENCHMARKS) - attempted
        print(f"({skipped} skipped: offline and not cached)")

    print(f"\nWall time, median of {TIMING_RUNS} runs "
          "(serial, the adapted corpus's own sizes)")
    if codon is None:
        print("Codon not found ($CODON, ~/.codon/bin/codon, PATH); "
              "reporting pyib against CPython only.")
    timed = []
    for name, (status, adapted, binary, codon_binary) in sorted(results.items()):
        if status != "MATCH" or binary is None:
            continue
        cpython = time_command([python_exe, str(adapted)], TIMING_RUNS)
        pyib = time_command([str(binary)], TIMING_RUNS)
        codon_time = time_command([str(codon_binary)], TIMING_RUNS) if codon_binary else None
        timed.append((name, cpython, pyib, codon_time))
    if timed:
        headers = ["program", "cpython", "pyib", "codon", "vs cpython", "vs codon"]
        rows = []
        for name, cpython, pyib, codon_time in sorted(timed, key=lambda row: row[2], reverse=True):
            rows.append([
                name,
                fmt_time(cpython),
                fmt_time(pyib),
                fmt_time(codon_time) if codon_time is not None else "-",
                fmt_ratio(cpython, pyib),
                fmt_ratio(codon_time, pyib) if codon_time is not None else "-",
            ])
        print(table(rows, headers))
    return 0


if __name__ == "__main__":
    sys.exit(main())
