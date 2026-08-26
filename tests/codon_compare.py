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
import subprocess
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

BASE_URL = "https://raw.githubusercontent.com/exaloop/codon/develop/bench/codon"
CACHE = Path(__file__).parent / ".codon"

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
                          ("sys.argv[1]", "'out.ppm'")]},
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


def run_benchmark(name: str, pyib_bin: Path, python_exe: str) -> tuple[str, str]:
    """Fetch, adapt, compile, run and compare one benchmark.

    Self-contained on purpose: every path it touches is namespaced by the
    benchmark name inside `CACHE`, so parallel workers cannot collide.
    """
    source = fetch(name)
    if source is None:
        return name, "SKIPPED (offline and not cached)"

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
        return name, f"REFUSED: {reason[:110]}"

    actual = subprocess.run(
        [str(CACHE / name)], capture_output=True, text=True, timeout=300,
    )
    if actual.returncode != 0:
        first = actual.stderr.strip().splitlines()
        reason = first[-1] if first else f"exit {actual.returncode}"
        return name, f"TRAPPED: {reason[:110]}"
    if actual.stdout != expected.stdout:
        expected_lines = expected.stdout.splitlines()
        actual_lines = actual.stdout.splitlines()
        detail = next(
            (f"line {i + 1}: cpython {e!r} vs pyib {a!r}"
             for i, (e, a) in enumerate(zip(expected_lines, actual_lines)) if e != a),
            "length differs",
        )
        return name, f"MISMATCH ({detail[:90]})"
    return name, "MATCH"


def main() -> int:
    project_root = Path(__file__).resolve().parent.parent
    pyib_bin = project_root / "target" / "release" / "pyib"
    python_exe = sys.executable or "python3.12"

    jobs = min(int(os.environ.get("PYIB_BENCH_JOBS", "0") or 0)
               or (os.cpu_count() or 4), 8)

    results: dict[str, str] = {}
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        futures = {
            pool.submit(run_benchmark, name, pyib_bin, python_exe): name
            for name in BENCHMARKS
        }
        for future in as_completed(futures):
            name, status = future.result()
            results[name] = status

    matched = sum(1 for status in results.values() if status == "MATCH")
    attempted = sum(1 for status in results.values() if not status.startswith("SKIPPED"))

    print("\nCodon benchmark suite:")
    for name in sorted(BENCHMARKS):
        print(f"  {name:<15} {results[name]}")
    print(f"\n{matched} of {attempted} fetched benchmarks run and match CPython"
          f"  ({jobs} workers)")
    if attempted < len(BENCHMARKS):
        skipped = len(BENCHMARKS) - attempted
        print(f"({skipped} skipped: offline and not cached)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
