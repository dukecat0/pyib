#!/usr/bin/env python3
"""Four-way benchmark: CPython vs pyib vs Codon vs Nuitka.

`make bench` answers "is pyib faster than CPython", which it always is and so
stops being informative. The question that decides the project is a different
one: on a program these compilers accept, how does pyib compare against Codon
and Nuitka, and where is it ahead or behind.

For each program this compiles it with the available compilers, checks every
binary against CPython's output, times them together with hyperfine, and
reports four things per program:

  * wall time, and ratios against CPython, Codon and Nuitka
  * compile time, since Codon monomorphises and Nuitka compiles generated C
  * binary size, which is the axis pyib is designed to win
  * whether each compiler accepted the program at all -- the compared subsets
    differ, and a program only one compiler takes is a result about coverage

Programs whose compiled form runs in under `STARTUP_BOUND` are reported apart:
their timing is process startup, not the code, and averaging the two kinds of
measurement into one table hides both.

    benchmarks/bench_compare.py                 # the benchmark_* corpus plus fib
    benchmarks/bench_compare.py --all           # every test program
    benchmarks/bench_compare.py --filter dict   # a substring of the name
    benchmarks/bench_compare.py --json out/     # keep hyperfine's exports

Codon is found at $CODON, else ~/.codon/bin/codon, else PATH.
Nuitka is found at $NUITKA, else `<--python> -m nuitka`, else PATH.
Without either, the run still works and omits the unavailable columns.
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

from _support import ROOT, TESTS_DIR, artifact_key, benchmark_programs, find_codon, find_nuitka, fmt_time, geomean, link_codon_runtime, table

# Below this, a run measures exec + dyld + exit rather than the program.
STARTUP_BOUND = 0.005

# A compile that takes longer than this is a bug worth seeing, not a slow build.
COMPILE_TIMEOUT = 300
RUN_TIMEOUT = 120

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
    nuitka: Build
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
        if any(token in stripped.lower() for token in ("error:", "fatal:")):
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


def build_nuitka(nuitka: list[str], source: Path, out: Path) -> Build:
    if out.exists():
        out.unlink()
    started = time.perf_counter()
    try:
        result = run(
            [
                *nuitka,
                "--assume-yes-for-downloads",
                "--remove-output",
                "--quiet",
                "--no-progressbar",
                f"--output-dir={out.parent}",
                f"--output-filename={out.name}",
                str(source.resolve()),
            ],
            out.parent,
            COMPILE_TIMEOUT,
        )
    except subprocess.TimeoutExpired:
        return Build(False, error=f"timed out after {COMPILE_TIMEOUT}s")
    elapsed = time.perf_counter() - started

    if result.returncode != 0 or not out.exists():
        return Build(False, elapsed, error=first_error_line(result.stderr or result.stdout))
    return Build(True, elapsed, out.stat().st_size, out)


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
    if entry.nuitka.ok and entry.nuitka.binary and "nuitka" not in entry.failed:
        commands.append(("nuitka", str(entry.nuitka.binary)))

    with tempfile.TemporaryDirectory() as scratch:
        export_path = Path(scratch) / "export.json"
        args = ["hyperfine", "--warmup", str(warmup), "--runs", str(runs),
                "--export-json", str(export_path), "--style", "none"]
        for name, command in commands:
            args += ["--command-name", name, command]

        try:
            subprocess.run(args, capture_output=True, text=True, timeout=RUN_TIMEOUT * max(4, len(commands) + 1))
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


def report(entries: list[Entry], have_codon: bool, have_nuitka: bool) -> None:
    def timing_table(subset: list[Entry], title: str) -> None:
        if not subset:
            return
        headers = ["program", "cpython", "pyib"]
        if have_codon:
            headers.append("codon")
        if have_nuitka:
            headers.append("nuitka")
        headers.append("vs cpython")
        if have_codon:
            headers.append("vs codon")
        if have_nuitka:
            headers.append("vs nuitka")
        rows = []
        for entry in sorted(subset, key=lambda e: e.times.get("pyib", 0), reverse=True):
            cpython = entry.times.get("cpython")
            pyib = entry.times.get("pyib")
            codon = entry.times.get("codon")
            nuitka = entry.times.get("nuitka")
            row = [
                entry.name + ("!" if entry.diverged else ""),
                fmt_time(cpython),
                fmt_time(pyib),
            ]
            if have_codon:
                row.append(fmt_time(codon))
            if have_nuitka:
                row.append(fmt_time(nuitka))
            row.append(fmt_ratio(cpython, pyib))
            if have_codon:
                row.append(fmt_ratio(codon, pyib))
            if have_nuitka:
                row.append(fmt_ratio(nuitka, pyib))
            rows.append(row)
        print(f"\n{title}\n")
        print(table(rows, headers))

    compute = [e for e in entries if e.compute_bound and e.times]
    startup = [e for e in entries if not e.compute_bound and e.times]

    timing_table(compute, "Wall time (compute-bound)")
    timing_table(startup, f"Wall time (startup-bound, under {fmt_time(STARTUP_BOUND)})")

    # `vs <other>` is other/pyib, so above 1 means pyib is ahead. Reported as a
    # geometric mean because these are ratios: an arithmetic mean of speedups
    # weights a 10x win against a 10x loss as a 5x average win.
    for label, key, enabled in (
        ("Codon", "codon", have_codon),
        ("Nuitka", "nuitka", have_nuitka),
    ):
        if not enabled:
            continue
        ratios = [
            e.times[key] / e.times["pyib"]
            for e in compute
            if e.times.get(key) and e.times.get("pyib")
        ]
        if ratios:
            mean = geomean(ratios)
            verdict = "pyib ahead" if mean > 1 else f"{label.lower()} ahead"
            print(f"\nGeometric mean vs {label} over {len(ratios)} compute-bound programs both compiled: "
                  f"{mean:.2f}x ({verdict})")

    built = [e for e in entries if e.pyib.ok or e.codon.ok or e.nuitka.ok]
    if built:
        headers = ["program", "pyib build"]
        if have_codon:
            headers.append("codon build")
        if have_nuitka:
            headers.append("nuitka build")
        headers.append("pyib size")
        if have_codon:
            headers.append("codon size")
        if have_nuitka:
            headers.append("nuitka size")
        rows = []
        for entry in sorted(built, key=lambda e: e.name):
            row = [
                entry.name,
                fmt_time(entry.pyib.seconds) if entry.pyib.ok else "-",
            ]
            if have_codon:
                row.append(fmt_time(entry.codon.seconds) if entry.codon.ok else "-")
            if have_nuitka:
                row.append(fmt_time(entry.nuitka.seconds) if entry.nuitka.ok else "-")
            row.append(fmt_size(entry.pyib.size))
            if have_codon:
                row.append(fmt_size(entry.codon.size))
            if have_nuitka:
                row.append(fmt_size(entry.nuitka.size))
            rows.append(row)
        print("\nBuild time and binary size\n")
        print(table(rows, headers))
        notes = []
        if have_codon:
            notes.append("Codon's binary excludes libomp.dylib, which it loads at startup;")
        if have_nuitka:
            notes.append("Nuitka's binary is built in accelerated mode and links dynamically against libpython;")
        if notes:
            notes.append("pyib's is standalone. Sizes are not like for like in pyib's favour.")
            print("\n" + "\n".join(notes))

    refused_codon = [e for e in entries if not e.codon.ok and e.pyib.ok]
    refused_nuitka = [e for e in entries if not e.nuitka.ok and e.pyib.ok]
    refused_pyib = [e for e in entries if not e.pyib.ok and (e.codon.ok or e.nuitka.ok)]
    refused_all = [e for e in entries if not e.pyib.ok and not e.codon.ok and not e.nuitka.ok]

    def refusals(subset: list[Entry], title: str, which: str) -> None:
        if not subset:
            return
        print(f"\n{title}\n")
        for entry in sorted(subset, key=lambda e: e.name):
            error = getattr(entry, which).error or "compile failed"
            print(f"  {entry.name}: {error}")

    if have_codon:
        refusals(refused_codon, "Compiled by pyib, refused by Codon", "codon")
    if have_nuitka:
        refusals(refused_nuitka, "Compiled by pyib, refused by Nuitka", "nuitka")
    refusals(refused_pyib, "Compiled by another compiler, refused by pyib", "pyib")
    refusals(refused_all, "Refused by all", "pyib")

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
    counts = [f"pyib compiled {sum(1 for e in entries if e.pyib.ok)}"]
    if have_codon:
        counts.append(f"codon compiled {sum(1 for e in entries if e.codon.ok)}")
    if have_nuitka:
        counts.append(f"nuitka compiled {sum(1 for e in entries if e.nuitka.ok)}")
    print(f"{len(entries)} programs: " + ", ".join(counts))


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

    tests_dir = TESTS_DIR
    root = ROOT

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
        print("Codon not found ($CODON, ~/.codon/bin/codon, PATH); skipping Codon.")

    nuitka = find_nuitka(args.python)
    if nuitka:
        print(f"Nuitka: {' '.join(nuitka)}")
    else:
        print(f"Nuitka not found ($NUITKA, `{args.python} -m nuitka`, PATH); skipping Nuitka.")

    sources = benchmark_programs(args.all, args.filter)
    if not sources:
        print("No programs matched.")
        return 0

    artifacts = tests_dir / ".bench_artifacts"
    pyib_dir, codon_dir, nuitka_dir = artifacts / "pyib", artifacts / "codon", artifacts / "nuitka"
    for directory in (pyib_dir, codon_dir, nuitka_dir):
        directory.mkdir(parents=True, exist_ok=True)
    if codon:
        link_codon_runtime(codon, codon_dir)

    entries: list[Entry] = []
    for index, source in enumerate(sources, 1):
        name = artifact_key(source)
        print(f"[{index}/{len(sources)}] {name}", flush=True)

        pyib_build = build_pyib(pyib, source, pyib_dir / name, root)
        codon_build = (
            build_codon(codon, source, codon_dir / name, root)
            if codon else Build(False, error="codon not installed")
        )
        nuitka_build = (
            build_nuitka(nuitka, source, nuitka_dir / name)
            if nuitka else Build(False, error="nuitka not installed")
        )
        entry = Entry(name, source, pyib_build, codon_build, nuitka_build)

        expected = capture([args.python, str(source)], source.parent)
        for label, build in (("pyib", pyib_build), ("codon", codon_build), ("nuitka", nuitka_build)):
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

    report(entries, have_codon=codon is not None, have_nuitka=nuitka is not None)
    return 0


if __name__ == "__main__":
    sys.exit(main())
