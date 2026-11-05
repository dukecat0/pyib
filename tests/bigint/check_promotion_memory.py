#!/usr/bin/env python3
"""Discarded BigInt promotions in nested calls must have bounded peak RSS.

Two fresh AOT processes run identical loops at 20k and 500k iterations. Region
rollback must reclaim each unused promotion, not wait for outer-function GC.
The 24 MiB growth allowance rejects the old per-iteration retained BigInts.
"""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--operation", choices=("mul", "floordiv", "modulo", "divmod"), default="mul")
    options = parser.parse_args()
    compiler = Path(os.environ.get("PYIB_TEST_COMPILER", ROOT / "target/release/pyib"))
    out = ROOT / "tests/.pyib_artifacts/bigint/promotion-memory"
    out.mkdir(parents=True, exist_ok=True)
    measurements = []
    env = {**os.environ, "PYIB_FRONTEND": "bytecode", "PYIB_NO_BITCODE": "1", "PYIB_PYTHON": sys.executable}
    divisor, factor = 2**53 + 3, 2**53 + 1
    a, b, expression = {
        "mul": (2**53 - 1, 2, "a*b"),
        "floordiv": (2**60, 1, "a//b"),
        "modulo": (2**60 - 1, 2**60, "a%b"),
        "divmod": (divisor * factor + divisor - 1, divisor, "divmod(a,b)"),
    }[options.operation]
    for key in ("PYIB_JIT_BITCODE", "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_GC_STRESS"):
        env.pop(key, None)
    for iterations in (20_000, 500_000):
        source = out / f"discard-{options.operation}-{iterations}.py"
        source.write_text(f"def work(a,b,n):\n    for i in range(n):\n        {expression}\n"
                          f"def outer():\n    work({a},{b},{iterations})\nouter()\nprint('done')\n")
        binary = out / f"discard-{options.operation}-{iterations}"
        subprocess.run([str(compiler), str(source), str(binary)], env=env, capture_output=True, check=True, timeout=90)
        rss_file = out / f"rss-{options.operation}-{iterations}.txt"
        actual = subprocess.run(["/usr/bin/time", "-f", "%M", "-o", str(rss_file), str(binary)],
                                env=env, capture_output=True, check=True, timeout=60)
        expected = subprocess.run([sys.executable, str(source)], capture_output=True, check=True)
        assert actual.stdout == expected.stdout, (actual.stdout, expected.stdout, actual.stderr)
        measurements.append({"iterations": iterations, "peak_rss_kib": int(rss_file.read_text())})
    growth = measurements[1]["peak_rss_kib"] - measurements[0]["peak_rss_kib"]
    report = {"compiler": str(compiler), "operation": options.operation, "measurements": measurements, "growth_kib": growth,
              "limit_kib": 24 * 1024, "passed": growth < 24 * 1024}
    if options.report:
        options.report.parent.mkdir(parents=True, exist_ok=True)
        options.report.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report))
    return not report["passed"]


if __name__ == "__main__":
    raise SystemExit(main())
