#!/usr/bin/env python3
"""Differential coverage for the source frontend.

DESIGN.md stage 6 is "add the AST lowerer alongside the bytecode one; delete
the bytecode path when it passes the full suite". This is the measurement of
that sentence: it compiles every test program with `PYIB_FRONTEND=source-only`
and reports how many the subset reaches, then checks that each of those still
matches CPython.

Two failure modes, treated very differently:

* **A refusal is not a failure.** The subset is small on purpose, and a program
  outside it falls back to the bytecode frontend in ordinary use. What the
  refusal has to be is *named and placed*, which is asserted below.
* **A wrong answer is a failure.** A program the source frontend claimed it
  could compile must produce exactly what CPython produces, because the whole
  argument for a second frontend is that the two are interchangeable.

Run by `run_compare.py` alongside the fuzz harnesses; it reports itself.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

# `path:line:column: message`, which is what every refusal has to look like --
# a frontend whose diagnostics do not point at source has given up the one
# advantage it has over `dis`.
REFUSAL = re.compile(r"^[^\n]+:\d+:\d+: .+$")

# Harnesses and helpers: ordinary Python that imports whatever it likes, so
# compiling them measures nothing. Kept in step with run_compare.py's list.
HARNESSES = {
    "run_compare.py",
    "run_jit.py",
    "bench_jit.py",
    "bench_numpy_matmul.py",
    "test_numpy_blas_backend.py",
    "bench_frontend.py",
    "architecture_checks.py",
    "source_frontend.py",
    "bench_summary.py",
    "bench_compare.py",
    "bench_memory.py",
    "memory_growth.py",
    "unguarded_errors.py",
    "ir_entry_allocas.py",
}


def run(args: list[str], cwd: Path, env: dict[str, str] | None = None):
    return subprocess.run(
        args,
        cwd=str(cwd),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        env=env,
    )


def pick_python() -> str:
    return sys.executable or "python3"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", type=Path, help="write per-program coverage and refusals")
    args = parser.parse_args()
    tests_dir = Path(__file__).resolve().parent
    project_root = tests_dir.parent
    pyib_bin = project_root / "target" / "release" / "pyib"
    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)
    python_exe = pick_python()

    if not pyib_bin.exists():
        print(f"compiler not built: {pyib_bin}", file=sys.stderr)
        return 2

    tests = sorted(
        p
        for p in tests_dir.glob("*.py")
        if p.name not in HARNESSES and not p.name.startswith("fuzz_")
    )

    env = {**os.environ, "PYIB_FRONTEND": "source-only"}
    compiled: list[str] = []
    refused: list[tuple[str, str]] = []
    failures: list[str] = []

    for test in tests:
        binary = artifacts / (test.stem + "_source")
        result = run([str(pyib_bin), str(test), str(binary)], project_root, env=env)
        if result.returncode != 0:
            reason = result.stderr.strip().splitlines()
            message = reason[-1] if reason else "(no message)"
            message = message.removeprefix("error: ")
            if not REFUSAL.match(message):
                failures.append(
                    f"[FAIL] {test.name}: refusal is not a placed diagnostic: {message}"
                )
            refused.append((test.name, message))
            continue

        compiled.append(test.name)
        expected = run([python_exe, str(test)], test.parent)
        actual = run([str(binary)], project_root)
        if (actual.returncode, actual.stdout, actual.stderr) != (
            expected.returncode,
            expected.stdout,
            expected.stderr,
        ):
            failures.append(
                "\n".join(
                    [
                        f"[FAIL] {test.name}: source frontend disagrees with CPython",
                        f"cpython exit {expected.returncode}: {expected.stdout!r}",
                        f"pyib    exit {actual.returncode}: {actual.stdout!r}",
                        f"pyib stderr: {actual.stderr.rstrip()!r}",
                    ]
                )
            )

    total = len(tests)
    print(
        f"source frontend: {len(compiled)}/{total} programs compiled, "
        f"{len(refused)} refused"
    )
    for name in compiled:
        print(f"  compiled  {name}")

    # The refusals are the worklist for the next slice of the subset, so they
    # are grouped by what was refused rather than listed per program.
    reasons: dict[str, int] = {}
    for _, message in refused:
        reason = message.split(": ", 1)[-1]
        reasons[reason] = reasons.get(reason, 0) + 1
    print("\n  refusals, most common first:")
    for reason, count in sorted(reasons.items(), key=lambda item: -item[1]):
        print(f"  {count:4}  {reason}")

    if args.json:
        args.json.write_text(json.dumps({
            "total": total, "compiled": compiled,
            "refused": [{"program": name, "reason": reason} for name, reason in refused],
            "failures": failures,
        }, indent=2) + "\n")

    if failures:
        print()
        print("\n\n".join(failures))
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
