#!/usr/bin/env python3
"""Differential sweep of constant f-string number format specs."""
from __future__ import annotations

import random
import subprocess
import sys
from pathlib import Path


SPECS = [
    ".0f", ".1f", ".2f", ".6f", "8.2f", ">10.2f", "^12.1f",
    ",", ",.1f", ",.2f", ".0%", ".1%", "+.2f", "-10.2f",
]


def build_program() -> str:
    rng = random.Random(20260817)
    values = [0.0, -0.0, 0.005, -0.005, 2.675, -2.675, 1e6, -1e6]
    values += [rng.uniform(-1e7, 1e7) for _ in range(300)]
    lines = [f'print(f"{{{value!r}:{spec}}}")' for value in values for spec in SPECS]
    return "\n".join(lines) + "\n"


def main() -> int:
    tests_dir = Path(__file__).resolve().parent
    project_root = tests_dir.parent
    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2
    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)
    source = artifacts / "fuzz_format_specs_generated.py"
    binary = artifacts / "fuzz_format_specs_generated"
    source.write_text(build_program(), encoding="utf-8")
    build = subprocess.run([str(pyib), str(source), str(binary)], capture_output=True, text=True)
    if build.returncode != 0:
        print(build.stdout, build.stderr, file=sys.stderr)
        return 1
    native = subprocess.run([str(binary)], capture_output=True, text=True, encoding="utf-8")
    expected = subprocess.run([sys.executable, str(source)], capture_output=True, text=True, encoding="utf-8")
    if native.stdout != expected.stdout:
        got = native.stdout.splitlines()
        want = expected.stdout.splitlines()
        mismatch = next((i for i, pair in enumerate(zip(got, want)) if pair[0] != pair[1]), min(len(got), len(want)))
        print(f"format mismatch at line {mismatch}: pyib={got[mismatch:mismatch + 1]!r} cpython={want[mismatch:mismatch + 1]!r}")
        return 1
    print(f"all {len(expected.stdout.splitlines())} formatted values match CPython")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
