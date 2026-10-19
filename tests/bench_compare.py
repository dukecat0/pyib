#!/usr/bin/env python3
"""Three-way benchmark: CPython vs pyib vs Codon.

`make bench` answers "is pyib faster than CPython", which it always is and so
stops being informative. The question that decides the project is a different
one: on a program all three accept, is pyib faster than Codon -- the other
ahead-of-time Python compiler with an LLVM back end -- and where is it not.

For each program this compiles it with both compilers, checks both binaries
against CPython's output, times all three with hyperfine, and reports four
things per program:

  * wall time, and the pyib/Codon ratio, which is the headline
  * compile time, since Codon monomorphises the whole program and pyib does not
  * binary size, which is the axis pyib is designed to win
  * whether Codon accepted the program at all -- the compared subsets differ,
    and a program only one compiler takes is a result about coverage

Programs whose compiled form runs in under `STARTUP_BOUND` are reported apart:
their timing is process startup, not the code, and averaging the two kinds of
measurement into one table hides both.

    tests/bench_compare.py                 # the benchmark_* corpus plus fib
    tests/bench_compare.py --all           # every test program
    tests/bench_compare.py --filter dict   # a substring of the name
    tests/bench_compare.py --json out/     # keep hyperfine's exports

Codon is found at $CODON, else ~/.codon/bin/codon, else PATH. Without it the
run still works and reports two columns instead of three.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass, field
from pathlib import Path

# Below this, a run measures exec + dyld + exit rather than the program.
STARTUP_BOUND = 0.005

# A compile that takes longer than this is a bug worth seeing, not a slow build.
COMPILE_TIMEOUT = 300
RUN_TIMEOUT = 120

# The default corpus: the programs written to be timed, plus fib, which is the
# smallest program that is all call overhead and arithmetic.
DEFAULT_GLOBS = ("benchmark_*.py", "fib.py")

# Never candidates: they compile their own programs or report themselves.
HARNESSES = {
    "run_compare.py",
    "run_jit.py",
    "bench_jit.py",
    "bench_numpy_matmul.py",
    "test_numpy_blas_backend.py",
    "bench_summary.py",
    "bench_compare.py",
    "bench_pgo.py",
    "bench_memory.py",
    "memory_growth.py",
}


@dataclass
class Build:
    """One compiler's attempt at one program."""

    ok: bool
    seconds: float = 0.0
    size: int = 0
    binary: Path | None = None
    error: str = ""


@dataclass
class Entry:
    name: str
    source: Path
    pyib: Build
    codon: Build
    # Filled in by the timing pass; None where that command was not run.
    times: dict[str, float] = field(default_factory=dict)
    # Compilers that produced a binary disagreeing with CPython.
    diverged: list[str] = field(default_factory=list)
    # Compilers whose binary exited non-zero. Timing one of those measures how
    # fast it gives up, so they are built and checked but not timed.
    failed: list[str] = field(default_factory=list)
    # Why, keyed by compiler, for whatever appears in `failed`.
    notes: dict[str, str] = field(default_factory=dict)

    @property
    def compute_bound(self) -> bool:
        fastest = [t for t in self.times.values() if t > 0]
        return bool(fastest) and min(fastest) >= STARTUP_BOUND


def find_codon() -> Path | None:
    override = os.environ.get("CODON")
    if override:
        path = Path(override).expanduser()
        return path if path.exists() else None
    bundled = Path.home() / ".codon" / "bin" / "codon"
    if bundled.exists():
        return bundled
    found = shutil.which("codon")
    return Path(found) if found else None


# Codon colours its diagnostics unconditionally, pipe or not, so the escapes
# arrive in the captured text and would be printed into the middle of a table.
ANSI = re.compile(r"\x1b\[[0-9;]*m")


def first_error_line(text: str) -> str:
    """Codon reports errors over several lines with a caret diagram.

    The first line carrying "error:" is the one that names the construct, which
    is the only part worth carrying into a table cell.
    """
    text = ANSI.sub("", text)
    for line in text.splitlines():
        stripped = line.strip()
        if "error:" in stripped.lower():
            return stripped[:120]
    for line in text.splitlines():
        if line.strip():
            return line.strip()[:120]
    return "compile failed"


def run(args: list[str], cwd: Path, timeout: int) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        args,
        cwd=str(cwd),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=timeout,
    )


def build_pyib(pyib: Path, source: Path, out: Path, root: Path) -> Build:
    started = time.perf_counter()
    try:
        result = run([str(pyib), str(source), str(out)], root, COMPILE_TIMEOUT)
    except subprocess.TimeoutExpired:
        return Build(False, error=f"timed out after {COMPILE_TIMEOUT}s")
    elapsed = time.perf_counter() - started

    if result.returncode != 0 or not out.exists():
        return Build(False, elapsed, error=first_error_line(result.stderr or result.stdout))
    # pyib writes the module next to the binary; it is not part of the output.
    ll = out.with_suffix(out.suffix + ".ll")
    if ll.exists():
        ll.unlink()
    return Build(True, elapsed, out.stat().st_size, out)


def build_codon(codon: Path, source: Path, out: Path, root: Path) -> Build:
    started = time.perf_counter()
    try:
        result = run(
            [str(codon), "build", "-release", "-o", str(out), str(source)],
            root,
            COMPILE_TIMEOUT,
        )
    except subprocess.TimeoutExpired:
        return Build(False, error=f"timed out after {COMPILE_TIMEOUT}s")
    elapsed = time.perf_counter() - started

    if result.returncode != 0 or not out.exists():
        return Build(False, elapsed, error=first_error_line(result.stderr or result.stdout))
    return Build(True, elapsed, out.stat().st_size, out)


def link_codon_runtime(codon: Path, directory: Path) -> None:
    """Codon links libomp with an `@loader_path` reference.

    So a binary moved out of the toolchain's own bin/ cannot start unless the
    library sits beside it. Symlinking once per directory is cheaper than
    rewriting each binary's load commands, and leaves the binary as Codon
    produced it -- which matters, because its size is one of the numbers here.
    """
    lib = codon.parent.parent / "lib" / "codon" / "libomp.dylib"
    if not lib.exists():
        return
    target = directory / lib.name
    if not target.exists():
        target.symlink_to(lib)


def capture(args: list[str], cwd: Path) -> tuple[int, str, str] | None:
    """Exit status, stdout and stderr, or None if the program hung.

    Only the first two decide agreement with CPython -- pyib prints link
    warnings to stderr that CPython has no counterpart for -- but the third is
    what a failure is reported with, so it is carried alongside.
    """
    try:
        result = run(args, cwd, RUN_TIMEOUT)
    except subprocess.TimeoutExpired:
        return None
    return result.returncode, result.stdout, result.stderr


def time_program(
    entry: Entry, python: str, runs: int, warmup: int, export: Path | None
) -> None:
    """One hyperfine invocation over every command that built for this program.

    Commands are matched back to their owner by an explicit `--command-name`,
    rather than by position, so that adding or dropping a compiler cannot
    silently shift a column.
    """
    commands: list[tuple[str, str]] = [("cpython", f"{python} {entry.source}")]
    if entry.pyib.ok and entry.pyib.binary and "pyib" not in entry.failed:
        commands.append(("pyib", str(entry.pyib.binary)))
    if entry.codon.ok and entry.codon.binary and "codon" not in entry.failed:
        commands.append(("codon", str(entry.codon.binary)))

    with tempfile.TemporaryDirectory() as scratch:
        export_path = Path(scratch) / "export.json"
        args = ["hyperfine", "--warmup", str(warmup), "--runs", str(runs),
                "--export-json", str(export_path), "--style", "none"]
        for name, command in commands:
            args += ["--command-name", name, command]

        try:
            subprocess.run(args, capture_output=True, text=True, timeout=RUN_TIMEOUT * 4)
        except subprocess.TimeoutExpired:
            return
        if not export_path.exists():
            return

        data = json.loads(export_path.read_text(encoding="utf-8"))
        for result in data.get("results", []):
            entry.times[result["command"]] = result["mean"]
        if export:
            export.mkdir(parents=True, exist_ok=True)
            shutil.copy(export_path, export / f"{entry.name}.json")


def fmt_time(seconds: float | None) -> str:
    if seconds is None:
        return "-"
    if seconds >= 1:
        return f"{seconds:.2f}s"
    if seconds >= 0.001:
        return f"{seconds * 1000:.1f}ms"
    return f"{seconds * 1e6:.0f}us"


def fmt_size(size: int) -> str:
    if not size:
        return "-"
    if size >= 1024 * 1024:
        return f"{size / (1024 * 1024):.1f}MB"
    return f"{size / 1024:.0f}KB"


def fmt_ratio(numerator: float | None, denominator: float | None) -> str:
    if not numerator or not denominator:
        return "-"
    return f"{numerator / denominator:.2f}x"


def table(rows: list[list[str]], headers: list[str]) -> str:
    widths = [len(h) for h in headers]
    for row in rows:
        for i, cell in enumerate(row):
            widths[i] = max(widths[i], len(cell))

    def line(cells: list[str]) -> str:
        # First column left, numbers right: the eye compares digits by their
        # last place, not their first.
        parts = [cells[0].ljust(widths[0])]
        parts += [cell.rjust(widths[i + 1]) for i, cell in enumerate(cells[1:])]
        return "  ".join(parts).rstrip()

    out = [line(headers), "  ".join("-" * w for w in widths)]
    out += [line(row) for row in rows]
    return "\n".join(out)


def geomean(values: list[float]) -> float:
    if not values:
        return 0.0
    product = 1.0
    for value in values:
        product *= value
    return product ** (1 / len(values))


def report(entries: list[Entry], have_codon: bool) -> None:
    def timing_table(subset: list[Entry], title: str) -> None:
        if not subset:
            return
        headers = ["program", "cpython", "pyib", "codon", "vs cpython", "vs codon"]
        rows = []
        for entry in sorted(subset, key=lambda e: e.times.get("pyib", 0), reverse=True):
            cpython = entry.times.get("cpython")
            pyib = entry.times.get("pyib")
            codon = entry.times.get("codon")
            rows.append([
                entry.name + ("!" if entry.diverged else ""),
                fmt_time(cpython),
                fmt_time(pyib),
                fmt_time(codon),
                fmt_ratio(cpython, pyib),
                fmt_ratio(codon, pyib),
            ])
        print(f"\n{title}\n")
        print(table(rows, headers))

    compute = [e for e in entries if e.compute_bound and e.times]
    startup = [e for e in entries if not e.compute_bound and e.times]

    timing_table(compute, "Wall time (compute-bound)")
    timing_table(startup, f"Wall time (startup-bound, under {fmt_time(STARTUP_BOUND)})")

    # `vs codon` is codon/pyib, so above 1 means pyib is ahead. Reported as a
    # geometric mean because these are ratios: an arithmetic mean of speedups
    # weights a 10x win against a 10x loss as a 5x average win.
    ratios = [
        e.times["codon"] / e.times["pyib"]
        for e in compute
        if e.times.get("codon") and e.times.get("pyib")
    ]
    if ratios:
        mean = geomean(ratios)
        verdict = "pyib ahead" if mean > 1 else "codon ahead"
        print(f"\nGeometric mean over {len(ratios)} compute-bound programs both compiled: "
              f"{mean:.2f}x ({verdict})")

    built = [e for e in entries if e.pyib.ok or e.codon.ok]
    if built:
        headers = ["program", "pyib build", "codon build", "pyib size", "codon size"]
        rows = []
        for entry in sorted(built, key=lambda e: e.name):
            rows.append([
                entry.name,
                fmt_time(entry.pyib.seconds) if entry.pyib.ok else "-",
                fmt_time(entry.codon.seconds) if entry.codon.ok else "-",
                fmt_size(entry.pyib.size),
                fmt_size(entry.codon.size),
            ])
        print("\nBuild time and binary size\n")
        print(table(rows, headers))
        if have_codon:
            print("\nCodon's binary excludes libomp.dylib, which it loads at startup;"
                  "\npyib's is standalone. Sizes are not like for like in pyib's favour.")

    refused_codon = [e for e in entries if not e.codon.ok and e.pyib.ok]
    refused_pyib = [e for e in entries if not e.pyib.ok and e.codon.ok]
    refused_both = [e for e in entries if not e.pyib.ok and not e.codon.ok]

    def refusals(subset: list[Entry], title: str, which: str) -> None:
        if not subset:
            return
        print(f"\n{title}\n")
        for entry in sorted(subset, key=lambda e: e.name):
            error = getattr(entry, which).error or "compile failed"
            print(f"  {entry.name}: {error}")

    if have_codon:
        refusals(refused_codon, "Compiled by pyib, refused by Codon", "codon")
    refusals(refused_pyib, "Compiled by Codon, refused by pyib", "pyib")
    refusals(refused_both, "Refused by both", "pyib")

    failed = [e for e in entries if e.failed]
    if failed:
        print("\nCompiled, but the binary did not run (excluded from timings)\n")
        for entry in sorted(failed, key=lambda e: e.name):
            for label in entry.failed:
                print(f"  {entry.name} [{label}]: {entry.notes.get(label, 'failed')}")

    # A binary that exited non-zero also differs from CPython, and is already
    # reported above with its reason; repeating it here says nothing new.
    diverged = [
        e for e in entries if [d for d in e.diverged if d not in e.failed]
    ]
    if diverged:
        print("\nOutput differs from CPython (marked ! above)\n")
        for entry in sorted(diverged, key=lambda e: e.name):
            labels = [d for d in entry.diverged if d not in entry.failed]
            print(f"  {entry.name}: {', '.join(labels)}")

    print()
    print(f"{len(entries)} programs: "
          f"pyib compiled {sum(1 for e in entries if e.pyib.ok)}, "
          f"codon compiled {sum(1 for e in entries if e.codon.ok)}")


def collect(tests_dir: Path, use_all: bool, pattern: str | None) -> list[Path]:
    if use_all:
        candidates = [
            p for p in sorted(tests_dir.glob("*.py"))
            if p.name not in HARNESSES and not p.name.startswith("fuzz_")
        ]
    else:
        candidates = []
        for glob in DEFAULT_GLOBS:
            candidates += sorted(tests_dir.glob(glob))
    if pattern:
        candidates = [p for p in candidates if pattern in p.name]
    # A glob can name the same file twice; order is the table's, so keep first.
    seen: set[Path] = set()
    return [p for p in candidates if not (p in seen or seen.add(p))]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--all", action="store_true",
                        help="every test program, not just the benchmark corpus")
    parser.add_argument("--filter", help="substring of the program name")
    parser.add_argument("--runs", type=int, default=10)
    parser.add_argument("--warmup", type=int, default=3)
    parser.add_argument("--json", type=Path, help="directory to keep hyperfine exports in")
    parser.add_argument("--no-build", action="store_true",
                        help="skip `cargo build --release`")
    parser.add_argument("--python", default="python3.12")
    args = parser.parse_args()

    tests_dir = Path(__file__).resolve().parent
    root = tests_dir.parent

    if not shutil.which("hyperfine"):
        print("hyperfine not found in PATH", file=sys.stderr)
        return 2
    if not shutil.which(args.python):
        print(f"{args.python} not found in PATH", file=sys.stderr)
        return 2

    if not args.no_build:
        print("Building pyib (release)...")
        build = run(["cargo", "build", "--release"], root, COMPILE_TIMEOUT)
        if build.returncode != 0:
            print(build.stderr, file=sys.stderr)
            return 2

    pyib = root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not found: {pyib}", file=sys.stderr)
        return 2

    codon = find_codon()
    if codon:
        print(f"Codon: {codon}")
    else:
        print("Codon not found ($CODON, ~/.codon/bin/codon, PATH); "
              "reporting pyib against CPython only.")

    sources = collect(tests_dir, args.all, args.filter)
    if not sources:
        print("No programs matched.")
        return 0

    artifacts = tests_dir / ".bench_artifacts"
    pyib_dir, codon_dir = artifacts / "pyib", artifacts / "codon"
    for directory in (pyib_dir, codon_dir):
        directory.mkdir(parents=True, exist_ok=True)
    if codon:
        link_codon_runtime(codon, codon_dir)

    entries: list[Entry] = []
    for index, source in enumerate(sources, 1):
        name = source.stem
        print(f"[{index}/{len(sources)}] {name}", flush=True)

        pyib_build = build_pyib(pyib, source, pyib_dir / name, root)
        codon_build = (
            build_codon(codon, source, codon_dir / name, root)
            if codon else Build(False, error="codon not installed")
        )
        entry = Entry(name, source, pyib_build, codon_build)

        expected = capture([args.python, str(source)], source.parent)
        for label, build in (("pyib", pyib_build), ("codon", codon_build)):
            if not build.ok or not build.binary:
                continue
            actual = capture([str(build.binary)], build.binary.parent)
            if actual is None:
                entry.failed.append(label)
                entry.notes[label] = f"timed out after {RUN_TIMEOUT}s"
            elif actual[0] != 0:
                entry.failed.append(label)
                message = (actual[2] or actual[1]).strip().splitlines()
                entry.notes[label] = (
                    f"exit {actual[0]}: {message[-1][:100]}" if message
                    else f"exit {actual[0]}"
                )
            if expected is None or actual is None or actual[:2] != expected[:2]:
                entry.diverged.append(label)

        time_program(entry, args.python, args.runs, args.warmup, args.json)
        entries.append(entry)

    report(entries, have_codon=codon is not None)
    return 0


if __name__ == "__main__":
    sys.exit(main())
