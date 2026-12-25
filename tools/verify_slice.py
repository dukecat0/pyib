#!/usr/bin/env python3
"""Unified verification gate for pyib task-packet slices (run inside WSL).

Examples:
    python3 tools/verify_slice.py --quick
    python3 tools/verify_slice.py --case tests/cases/wave0_bigint_ops.py
    python3 tools/verify_slice.py --case tests/cases/wave0_bigint_ops.py --strict
    python3 tools/verify_slice.py --full
"""
from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PYIB = ROOT / "target/release/pyib"


def run(cmd: list[str], env: dict[str, str] | None = None, label: str = "") -> int:
    print(f"==> {label or ' '.join(cmd)}", flush=True)
    proc = subprocess.run(cmd, cwd=ROOT, env=env)
    if proc.returncode != 0:
        print(f"FAIL ({proc.returncode}): {label or ' '.join(cmd)}", file=sys.stderr)
    return proc.returncode


def build_env() -> dict[str, str]:
    env = os.environ.copy()
    env["RUSTFLAGS"] = "-D warnings"
    env["CFLAGS"] = "-Werror"
    return env


def check_tag_switches() -> int:
    return run(
        [
            sys.executable,
            "-c",
            (
                "import sys; sys.path.insert(0, 'tests/checks'); "
                "import architecture_checks; "
                "architecture_checks.check_tag_switches(); "
                "print('tag-switches: OK')"
            ),
        ],
        label="architecture_checks.check_tag_switches()",
    )


def run_case_matrix(case: str, strict: bool, python_exe: str) -> int:
    script = ROOT / case
    if not script.exists():
        print(f"FAIL: missing test case {script}", file=sys.stderr)
        return 2
    if not PYIB.exists():
        print(f"FAIL: compiler not built at {PYIB}; run with --quick first", file=sys.stderr)
        return 2
    ref = subprocess.run([python_exe, str(script)], capture_output=True, text=True)
    if ref.returncode != 0:
        print(f"FAIL: reference {python_exe} {case} exited {ref.returncode}\n{ref.stderr}", file=sys.stderr)
        return 1
    configs = [
        ("bytecode-aot", {}, False),
        ("bytecode-jit", {}, True),
        ("source-aot", {"PYIB_FRONTEND": "source-only"}, False),
        ("source-jit", {"PYIB_FRONTEND": "source-only"}, True),
    ]
    failures = 0
    for label, extra, is_jit in configs:
        env = os.environ.copy()
        env.update(extra)
        if strict:
            env["PYIB_STRICT"] = "1"
        if is_jit:
            res = subprocess.run([str(PYIB), "--jit", str(script)], cwd=ROOT, env=env, capture_output=True, text=True)
        else:
            with tempfile.TemporaryDirectory() as td:
                out_bin = Path(td) / "prog"
                comp = subprocess.run([str(PYIB), str(script), str(out_bin)], cwd=ROOT, env=env, capture_output=True, text=True)
                if comp.returncode != 0:
                    print(f"FAIL compile {case} [{label}]:\n{comp.stderr}", file=sys.stderr)
                    failures += 1
                    continue
                res = subprocess.run([str(out_bin)], cwd=ROOT, env=env, capture_output=True, text=True)
        if res.returncode != 0 or res.stdout != ref.stdout:
            print(f"FAIL run {case} [{label}]: rc={res.returncode}", file=sys.stderr)
            print(f"  expected: {ref.stdout[:300]!r}", file=sys.stderr)
            print(f"  actual:   {res.stdout[:300]!r}", file=sys.stderr)
            if res.stderr:
                print(f"  stderr:   {res.stderr[:400]}", file=sys.stderr)
            failures += 1
        else:
            print(f"PASS {case} [{label}]")
    return 1 if failures else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--quick", action="store_true", help="release build (-Werror/-D warnings), cargo test, tag-switch ratchet")
    parser.add_argument("--full", action="store_true", help="quick checks plus ir_entry_allocas, architecture_checks, and fuzz_bigint")
    parser.add_argument("--case", action="append", default=[], help="run 4-config differential matrix against CPython for a test file")
    parser.add_argument("--strict", action="store_true", help="set PYIB_STRICT=1 for --case runs")
    parser.add_argument("--python", default="python3.12", help="CPython executable for --case runs (default: python3.12)")
    args = parser.parse_args()

    if not (args.quick or args.full or args.case):
        parser.print_help()
        return 2

    if args.quick or args.full:
        env = build_env()
        if run(["cargo", "build", "--release"], env=env, label="cargo build --release (-D warnings / -Werror)"):
            return 1
        if run(["cargo", "test", "--", "--test-threads=1"], env=env, label="cargo test -- --test-threads=1"):
            return 1
        if check_tag_switches():
            return 1

    if args.full:
        if run([sys.executable, "tests/checks/ir_entry_allocas.py"], label="ir_entry_allocas.py"):
            return 1
        if run([sys.executable, "tests/checks/architecture_checks.py"], label="architecture_checks.py"):
            return 1
        if run([sys.executable, "tests/fuzz/fuzz_bigint.py"], label="fuzz_bigint.py"):
            return 1

    for case in args.case:
        if run_case_matrix(case, args.strict, args.python):
            return 1

    print("verify_slice: ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
