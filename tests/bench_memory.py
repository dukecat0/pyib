#!/usr/bin/env python3
"""Three-way memory comparison: CPython vs pyib vs Codon.

Peak RSS of each program, read through the same `peak_rss_bytes` the
`memory_growth` harness uses (`/usr/bin/time`: GNU `-f %M` on Linux, BSD `-l`
on macOS). The axis pyib is designed to win: a standalone binary that starts at
~1.2MB, against CPython's ~13MB interpreter and Codon's ~7.4MB runtime (libomp).

`memory_growth.py` is the rigorous form -- six points, a slope, a ceiling. This
is the one-number-per-program form, so it can put pyib beside the other two
compilers rather than beside a ceiling.

    tests/bench_memory.py                  # the benchmark_* corpus plus fib
    tests/bench_memory.py --all            # every test program
    tests/bench_memory.py --filter dict    # a substring of the name
    tests/bench_memory.py --no-build       # measure the binary already on disk

The compiler is rebuilt first unless `--no-build` says otherwise.

Codon is found at $CODON, else ~/.codon/bin/codon, else PATH.
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

from memory_growth import peak_rss_bytes

COMPILE_TIMEOUT = 300

# The default corpus: the programs written to be timed, plus fib.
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
    "bench_memory.py",
    "memory_growth.py",
}


def find_codon() -> Path | None:
    override = os.environ.get("CODON")
    if override:
        return Path(override)
    bundled = Path.home() / ".codon" / "bin" / "codon"
    if bundled.exists():
        return bundled
    found = shutil.which("codon")
    return Path(found) if found else None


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


def link_codon_runtime(codon: Path, directory: Path) -> None:
    """Codon links libomp with an `@loader_path` reference, so the binary has to
    sit beside it -- see `bench_compare.py` for the full note."""
    lib = codon.parent.parent / "lib" / "codon" / "libomp.dylib"
    if not lib.exists():
        return
    target = directory / lib.name
    if not target.exists():
        target.symlink_to(lib)


def fmt_mb(peak: int | None) -> str:
    if peak is None:
        return "-"
    return f"{peak / (1024 * 1024):.1f}MB"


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


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--all", action="store_true", help="measure every test program")
    parser.add_argument("--filter", help="only programs whose name contains this")
    parser.add_argument("--no-build", action="store_true",
                        help="skip `cargo build --release`")
    args = parser.parse_args()

    script = Path(__file__).resolve()
    tests_dir = script.parent
    project_root = tests_dir.parent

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

    if args.all:
        programs = sorted(
            p for p in tests_dir.glob("*.py")
            if p.name not in HARNESSES and not p.name.startswith("fuzz_")
        )
        programs += sorted(tests_dir.glob("*/main.py"))
    else:
        programs = sorted(
            p for pattern in DEFAULT_GLOBS for p in tests_dir.glob(pattern)
        )
    if args.filter:
        programs = [p for p in programs if args.filter in p.name]

    if not programs:
        print("no programs to measure", file=sys.stderr)
        return 1

    work = project_root / "tests" / ".pyib_artifacts"
    work.mkdir(exist_ok=True)
    if codon:
        link_codon_runtime(codon, work)

    rows = []
    skipped = []
    for program in programs:
        stem = program.stem if program.parent == tests_dir else program.parent.name
        pyib_bin = work / f"{stem}_mem"
        codon_bin = work / f"{stem}_mem_codon"

        pyib_ok = build_pyib(pyib, program, pyib_bin, project_root)
        codon_ok = codon is not None and build_codon(codon, program, codon_bin, project_root)

        cpython = peak_rss_bytes(["python3.12", str(program)], project_root)
        pyib_peak = peak_rss_bytes([str(pyib_bin)], project_root) if pyib_ok else None
        codon_peak = peak_rss_bytes([str(codon_bin)], project_root) if codon_ok else None

        if not pyib_ok:
            skipped.append(f"{stem}: pyib did not compile")
        if codon and not codon_ok:
            skipped.append(f"{stem}: codon did not compile")

        rows.append([
            stem,
            fmt_mb(cpython),
            fmt_mb(pyib_peak),
            fmt_mb(codon_peak),
        ])

    headers = ["program", "cpython", "pyib", "codon"]
    if codon is None:
        headers = ["program", "cpython", "pyib"]
        rows = [row[:3] for row in rows]
    print(table(rows, headers))
    for note in skipped:
        print(f"  (skipped) {note}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
