#!/usr/bin/env python3
"""Does profile-guided optimization pay, on this corpus and this machine?

`PYIB_PGO=1` compiles a program twice: an instrumented copy is linked and run
once to collect counters, and the real binary links with
`-fprofile-instr-use`. The training workload is the program itself, which makes
this the *best case* for PGO -- a production user would train on representative
inputs and see somewhat less. Read the numbers as the ceiling of the technique,
not its promise.

For each program this builds both binaries, checks them against CPython's
output (a build that changes behaviour is a bug, not a speedup), times both
with hyperfine, and reports wall time, compile time (PGO's cost: one extra
link plus a training run), and the ratio. The geometric mean over
compute-bound programs is the headline; programs under `STARTUP_BOUND`
(borrowed from bench_compare.py) measure process startup and are reported
apart.

    tests/bench_pgo.py                     # benchmark_* corpus + fib
    tests/bench_pgo.py --filter sort       # substring of the name
    tests/bench_pgo.py --no-build          # skip cargo build

Requires hyperfine. Requires clang's profile runtime for the PGO side --
on Ubuntu, `libclang-rt-18-dev`; without it pyib degrades to an unprofiled
build and every row reports that.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass, field
from pathlib import Path

STARTUP_BOUND = 0.005
COMPILE_TIMEOUT = 600  # the PGO build adds a link and a training run
RUN_TIMEOUT = 120
DEFAULT_GLOBS = ("benchmark_*.py", "fib.py")


@dataclass
class Entry:
    name: str
    source: Path
    plain_ok: bool = False
    pgo_ok: bool = False
    plain_build_s: float = 0.0
    pgo_build_s: float = 0.0
    # Mean wall seconds per command, from hyperfine.
    times: dict[str, float] = field(default_factory=dict)
    note: str = ""

    @property
    def compute_bound(self) -> bool:
        fastest = [t for t in self.times.values() if t > 0]
        return bool(fastest) and min(fastest) >= STARTUP_BOUND


def run(args, cwd, timeout, env=None):
    return subprocess.run(
        [str(a) for a in args],
        cwd=str(cwd),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=timeout,
        env=env,
    )


def build(pyib: Path, source: Path, out: Path, root: Path, pgo: bool):
    env = dict(os.environ)
    if pgo:
        env["PYIB_PGO"] = "1"
    started = time.perf_counter()
    try:
        result = run([pyib, source, out], root, COMPILE_TIMEOUT, env=env)
    except subprocess.TimeoutExpired:
        return None, f"compile timed out after {COMPILE_TIMEOUT}s"
    elapsed = time.perf_counter() - started
    if result.returncode != 0 or not out.exists():
        tail = (result.stderr or result.stdout).strip().splitlines()
        return None, tail[-1][:120] if tail else "compile failed"
    return elapsed, ""


def capture(binary: Path, cwd: Path):
    try:
        result = run([binary], cwd, RUN_TIMEOUT)
    except subprocess.TimeoutExpired:
        return None
    return result.returncode, result.stdout


def time_all(commands: list[tuple[str, str]], runs: int, warmup: int) -> dict[str, float]:
    with tempfile.TemporaryDirectory() as scratch:
        export = Path(scratch) / "export.json"
        args = ["hyperfine", "--warmup", str(warmup), "--runs", str(runs),
                "--export-json", str(export), "--style", "none"]
        for name, command in commands:
            args += ["--command-name", name, command]
        try:
            subprocess.run(args, capture_output=True, text=True,
                           timeout=RUN_TIMEOUT * len(commands) * 4)
        except (subprocess.TimeoutExpired, FileNotFoundError):
            return {}
        if not export.exists():
            return {}
        data = json.loads(export.read_text(encoding="utf-8"))
        return {r["command"]: r["mean"] for r in data.get("results", [])}


def fmt(seconds):
    if seconds is None:
        return "-"
    if seconds >= 1:
        return f"{seconds:.2f}s"
    if seconds >= 0.001:
        return f"{seconds * 1000:.1f}ms"
    return f"{seconds * 1e6:.0f}us"


def geomean(values):
    if not values:
        return 0.0
    product = 1.0
    for value in values:
        product *= value
    return product ** (1 / len(values))


def table(rows, headers):
    widths = [len(h) for h in headers]
    for row in rows:
        for i, cell in enumerate(row):
            widths[i] = max(widths[i], len(cell))

    def line(cells):
        parts = [cells[0].ljust(widths[0])]
        parts += [c.rjust(widths[i + 1]) for i, c in enumerate(cells[1:])]
        return "  ".join(parts).rstrip()

    out = [line(headers), "  ".join("-" * w for w in widths)]
    out += [line(r) for r in rows]
    return "\n".join(out)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--filter", help="substring of the program name")
    parser.add_argument("--runs", type=int, default=10)
    parser.add_argument("--warmup", type=int, default=3)
    parser.add_argument("--no-build", action="store_true")
    parser.add_argument("--python", default="python3.12")
    args = parser.parse_args()

    tests_dir = Path(__file__).resolve().parent
    root = tests_dir.parent

    if not shutil.which("hyperfine"):
        print("hyperfine not found in PATH", file=sys.stderr)
        return 2
    if not shutil.which("llvm-profdata"):
        print("note: llvm-profdata not in PATH; PGO builds will degrade "
              "to unprofiled ones", file=sys.stderr)

    if not args.no_build:
        print("Building pyib (release)...")
        build_result = run(["cargo", "build", "--release"], root, COMPILE_TIMEOUT)
        if build_result.returncode != 0:
            print(build_result.stderr, file=sys.stderr)
            return 2

    pyib = root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not found: {pyib}", file=sys.stderr)
        return 2

    sources = []
    for glob in DEFAULT_GLOBS:
        sources += sorted(tests_dir.glob(glob))
    if args.filter:
        sources = [p for p in sources if args.filter in p.name]
    seen = set()
    sources = [p for p in sources if not (p in seen or seen.add(p))]
    if not sources:
        print("No programs matched.")
        return 0

    artifacts = tests_dir / ".bench_artifacts" / "pgo"
    plain_dir, pgo_dir = artifacts / "plain", artifacts / "pgo"
    for directory in (plain_dir, pgo_dir):
        directory.mkdir(parents=True, exist_ok=True)

    entries: list[Entry] = []
    for index, source in enumerate(sources, 1):
        name = source.stem
        print(f"[{index}/{len(sources)}] {name}", flush=True)

        entry = Entry(name, source)

        reference = run([args.python, str(source)], source.parent, RUN_TIMEOUT)

        plain_bin = plain_dir / name
        entry.plain_build_s, err = build(pyib, source, plain_bin, root, pgo=False)
        if err:
            entry.note = f"plain build failed: {err}"
            entries.append(entry)
            continue
        entry.pgo_build_s, err = build(pyib, source, pgo_dir / name, root, pgo=True)
        if err:
            entry.note = f"pgo build degraded: {err}"

        # Both binaries must agree with CPython; a faster wrong answer is a
        # bug, and timing it would be worse than reporting it.
        pgo_bin = pgo_dir / name
        for label, binary in (("plain", plain_bin), ("pgo", pgo_bin)):
            if not binary.exists():
                continue
            actual = capture(binary, binary.parent)
            if actual is None or actual != (reference.returncode, reference.stdout):
                if label == "pgo":
                    entry.note = "pgo binary diverged from CPython; excluded"
                    try:
                        binary.unlink()
                    except OSError:
                        pass
                else:
                    entry.note = "plain binary diverged from CPython"
        entry.plain_ok = plain_bin.exists()
        entry.pgo_ok = pgo_bin.exists()

        commands = [("cpython", f"{args.python} {source}")]
        if entry.plain_ok:
            commands.append(("pyib", str(plain_bin)))
        if entry.pgo_ok:
            commands.append(("pyib-pgo", str(pgo_bin)))
        entry.times = time_all(commands, args.runs, args.warmup)
        entries.append(entry)

    compute = [e for e in entries if e.compute_bound and e.times.get("pyib-pgo")]
    startup = [
        e for e in entries
        if e.times.get("pyib-pgo") and not e.compute_bound
    ]

    def rows_for(subset):
        rows = []
        for e in sorted(subset, key=lambda e: e.times.get("pyib", 0), reverse=True):
            plain = e.times.get("pyib")
            pgo = e.times.get("pyib-pgo")
            speedup = f"{plain / pgo:.3f}x" if plain and pgo else "-"
            rows.append([
                e.name,
                fmt(plain), fmt(pgo), speedup,
                fmt(e.plain_build_s), fmt(e.pgo_build_s),
            ])
        return rows

    headers = ["program", "pyib", "pyib-pgo", "speedup",
               "build (plain)", "build (pgo)"]
    if compute:
        print("\nWall time (compute-bound)\n")
        print(table(rows_for(compute), headers))
    if startup:
        print(f"\nWall time (startup-bound, under {fmt(STARTUP_BOUND)})\n")
        print(table(rows_for(startup), headers))

    ratios = [
        e.times["pyib"] / e.times["pyib-pgo"]
        for e in compute
        if e.times.get("pyib") and e.times.get("pyib-pgo")
    ]
    if ratios:
        mean = geomean(ratios)
        verdict = "pgo ahead" if mean > 1 else "no pgo win"
        extra = sum(e.pgo_build_s - e.plain_build_s for e in compute)
        print(f"\nGeometric mean over {len(ratios)} compute-bound programs: "
              f"{mean:.3f}x ({verdict}); total compile-time overhead "
              f"{fmt(extra)}")

    problems = [e for e in entries if e.note]
    if problems:
        print("\nNotes\n")
        for e in sorted(problems, key=lambda e: e.name):
            print(f"  {e.name}: {e.note}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
