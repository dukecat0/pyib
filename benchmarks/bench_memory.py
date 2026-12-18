#!/usr/bin/env python3
"""Four-way memory comparison: CPython vs pyib vs Codon vs Nuitka.

Peak RSS of each program, read through the same `peak_rss_bytes` the
`memory_growth` harness uses (`/usr/bin/time`: GNU `-f %M` on Linux, BSD `-l`
on macOS). The axis pyib is designed to win: a standalone binary that starts at
~1.2MB, against CPython's ~13MB interpreter, Codon's ~7.4MB runtime (libomp),
and Nuitka's libpython-linked binary.

`memory_growth.py` is the rigorous form -- six points, a slope, a ceiling. This
is the one-number-per-program form, so it can put pyib beside the other
compilers rather than beside a ceiling.

    benchmarks/bench_memory.py                  # the benchmark_* corpus plus fib
    benchmarks/bench_memory.py --all            # every test program
    benchmarks/bench_memory.py --filter dict    # a substring of the name
    benchmarks/bench_memory.py --no-build       # measure the binary already on disk

The compiler is rebuilt first unless `--no-build` says otherwise.

Codon is found at $CODON, else ~/.codon/bin/codon, else PATH.
Nuitka is found at $NUITKA, else `<--python> -m nuitka`, else PATH.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

from _support import ROOT, TESTS_DIR, artifact_key, benchmark_programs, find_codon, find_nuitka, link_codon_runtime, table

from memory_growth import peak_rss_bytes

COMPILE_TIMEOUT = 300


def build_pyib(pyib: Path, source: Path, out: Path, root: Path) -> bool:
    try:
        result = subprocess.run(
            [str(pyib), str(source), str(out)],
            cwd=str(root), capture_output=True, text=True, timeout=COMPILE_TIMEOUT,
        )
    except subprocess.TimeoutExpired:
        return False
    return result.returncode == 0 and out.exists()


def build_codon(codon: Path, source: Path, out: Path, root: Path) -> bool:
    try:
        result = subprocess.run(
            [str(codon), "build", "-release", "-o", str(out), str(source)],
            cwd=str(root), capture_output=True, text=True, timeout=COMPILE_TIMEOUT,
        )
    except subprocess.TimeoutExpired:
        return False
    return result.returncode == 0 and out.exists()


def build_nuitka(nuitka: list[str], source: Path, out: Path) -> bool:
    if out.exists():
        out.unlink()
    try:
        result = subprocess.run(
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
            cwd=str(out.parent), capture_output=True, text=True, timeout=COMPILE_TIMEOUT,
        )
    except subprocess.TimeoutExpired:
        return False
    return result.returncode == 0 and out.exists()


def fmt_mb(peak: int | None) -> str:
    if peak is None:
        return "-"
    return f"{peak / (1024 * 1024):.1f}MB"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--all", action="store_true", help="measure every test program")
    parser.add_argument("--filter", help="only programs whose name contains this")
    parser.add_argument("--no-build", action="store_true",
                        help="skip `cargo build --release`")
    parser.add_argument("--python", default="python3.12")
    args = parser.parse_args()

    tests_dir = TESTS_DIR
    project_root = ROOT

    # Build first, like `bench_compare.py` and `run_compare.py` do. Measuring
    # whatever binary happens to be on disk is how this harness once reported
    # 49.4MB for `benchmark_alloc` -- 400000 x 124 B/iter, the pre-regions
    # figure -- against a tree where every layer of DESIGN.md#memory had landed. A
    # memory number is only about the compiler if it was taken from this source.
    if not args.no_build:
        print("Building pyib (release)...", file=sys.stderr)
        build = subprocess.run(
            ["cargo", "build", "--release"],
            cwd=str(project_root), capture_output=True, text=True,
        )
        if build.returncode != 0:
            print(build.stderr, file=sys.stderr)
            return 2

    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2
    codon = find_codon()
    nuitka = find_nuitka(args.python)

    programs = benchmark_programs(args.all, args.filter)

    if not programs:
        print("no programs to measure", file=sys.stderr)
        return 1

    work = project_root / "tests" / ".pyib_artifacts"
    work.mkdir(exist_ok=True)
    nuitka_work = work / "nuitka"
    nuitka_work.mkdir(exist_ok=True)
    if codon:
        link_codon_runtime(codon, work)

    rows = []
    skipped = []
    for program in programs:
        stem = artifact_key(program)
        pyib_bin = work / f"{stem}_mem"
        codon_bin = work / f"{stem}_mem_codon"
        nuitka_bin = nuitka_work / f"{stem}_mem_nuitka"

        pyib_ok = build_pyib(pyib, program, pyib_bin, project_root)
        codon_ok = codon is not None and build_codon(codon, program, codon_bin, project_root)
        nuitka_ok = nuitka is not None and build_nuitka(nuitka, program, nuitka_bin)

        cpython = peak_rss_bytes([args.python, str(program)], project_root)
        pyib_peak = peak_rss_bytes([str(pyib_bin)], project_root) if pyib_ok else None
        codon_peak = peak_rss_bytes([str(codon_bin)], project_root) if codon_ok else None
        nuitka_peak = peak_rss_bytes([str(nuitka_bin)], project_root) if nuitka_ok else None

        if not pyib_ok:
            skipped.append(f"{stem}: pyib did not compile")
        if codon and not codon_ok:
            skipped.append(f"{stem}: codon did not compile")
        if nuitka and not nuitka_ok:
            skipped.append(f"{stem}: nuitka did not compile")

        row = [
            stem,
            fmt_mb(cpython),
            fmt_mb(pyib_peak),
        ]
        if codon is not None:
            row.append(fmt_mb(codon_peak))
        if nuitka is not None:
            row.append(fmt_mb(nuitka_peak))
        rows.append(row)

    headers = ["program", "cpython", "pyib"]
    if codon is not None:
        headers.append("codon")
    if nuitka is not None:
        headers.append("nuitka")
    print(table(rows, headers))
    for note in skipped:
        print(f"  (skipped) {note}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
