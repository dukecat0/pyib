#!/usr/bin/env python3
"""Compare compute time for identical float64 workloads on NumPy and native pyib.

Build pyib first. Optionally pass --baseline /path/to/old/pyib for interleaved
before/after measurements. Compilation, startup, imports and input setup are
excluded; allocation and loop overhead are included. Uses default BLAS threads.
Artifacts and all samples are saved under tests/.bench_artifacts/numpy_compare.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import platform
import statistics
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VECTOR = "a = np.linspace(0.25, 1.25, {size})"
PAIR = VECTOR + "\nb = np.linspace(1.0, 2.0, {size})"
CASES = [
    ("add_1k", PAIR.format(size=1000), "c = a + b", False),
    ("add_1m", PAIR.format(size=1000000), "c = a + b", False),
    ("multiply_1m", PAIR.format(size=1000000), "c = a * b", False),
    ("sqrt_1m", VECTOR.format(size=1000000), "c = np.sqrt(a)", False),
    ("exp_1m", VECTOR.format(size=1000000), "c = np.exp(a)", False),
    ("sum_1k", VECTOR.format(size=1000), "c = np.sum(a)", True),
    ("sum_1m", VECTOR.format(size=1000000), "c = np.sum(a)", True),
    ("expression_1m", PAIR.format(size=1000000), "c = a * 2.0 + b", False),
    ("strided_expression_500k", PAIR.format(size=1000000) + "\na = a[::2]\nb = b[::2]", "c = a * 2.0 + b", False),
    ("add_out_1m", PAIR.format(size=1000000) + "\nc = np.zeros(1000000)", "np.add(a, b, out=c)", False),
    ("strided_add_500k", PAIR.format(size=1000000) + "\na = a[::2]\nb = b[::2]", "c = a + b", False),
    ("broadcast_1m", VECTOR.format(size=1000000) + "\na = a.reshape(1000, 1000)\nb = np.linspace(1.0, 2.0, 1000)", "c = a + b", False),
    ("dot_1m", PAIR.format(size=1000000), "c = a @ b", True),
    ("matmul_256", PAIR.format(size=65536) + "\na = a.reshape(256, 256)\nb = b.reshape(256, 256)", "c = a @ b", False),
]


def workload_source():
    source = "import numpy as np\nimport time\nimport sys\ncase = sys.argv[1]\nreps = int(sys.argv[2])\n"
    for index, (name, setup, operation, scalar) in enumerate(CASES):
        body = setup + "\n" + operation + "\nstarted = time.time()\n"
        body += "for repeat in range(reps):\n    " + operation + "\n"
        body += "elapsed = time.time() - started\nprint(elapsed / reps)\n"
        body += ("print(float(c))\n" if scalar else
                 "print(float(c.sum()), float(c.reshape(-1)[0]), float(c.reshape(-1)[-1]))\n")
        source += ("if" if index == 0 else "elif") + f' case == "{name}":\n'
        source += "".join("    " + line + "\n" for line in body.splitlines())
    return source


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--runs", type=int, default=7)
    parser.add_argument("--filter", default="")
    parser.add_argument("--output", type=Path, default=ROOT / "tests/.bench_artifacts/numpy_compare/current")
    options = parser.parse_args()
    if options.runs < 1:
        parser.error("--runs must be positive")
    import numpy as np
    directory = options.output.resolve()
    directory.mkdir(parents=True, exist_ok=True)
    script = directory / "workloads.py"
    script.write_text(workload_source())
    env = dict(os.environ, PYIB_STRICT="1", PYIB_PYTHON=sys.executable)
    commands = {"numpy": [sys.executable, str(script)]}
    compilers = {"pyib": options.pyib}
    if options.baseline:
        compilers["before"] = options.baseline
    for mode, compiler in compilers.items():
        binary = directory / mode
        result = subprocess.run([str(compiler.resolve()), str(script), str(binary)],
                                env=env, capture_output=True, text=True, timeout=300)
        if result.returncode:
            raise RuntimeError(result.stderr or result.stdout)
        commands[mode] = [str(binary)]

    def measure(mode, case, reps):
        result = subprocess.run(commands[mode] + [case, str(reps)], capture_output=True,
                                text=True, check=True, timeout=120)
        lines = result.stdout.splitlines()
        return float(lines[0]), [float(x) for x in lines[1].split()]

    results = {}
    report = {"python": sys.version, "numpy": np.__version__, "platform": platform.platform(),
              "compilers": {k: str(v.resolve()) for k, v in compilers.items()},
              "thread_env": {k: os.environ[k] for k in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS",
                  "VECLIB_MAXIMUM_THREADS", "MKL_NUM_THREADS") if k in os.environ}, "results": results}
    for case, _, _, _ in CASES:
        if options.filter not in case:
            continue
        pilots = {mode: measure(mode, case, 1) for mode in commands}
        expected = pilots["numpy"][1]

        def check(actual):
            if len(actual) != len(expected) or not all(
                math.isclose(x, y, rel_tol=1e-10, abs_tol=1e-10) for x, y in zip(actual, expected)
            ):
                raise AssertionError((case, expected, actual))

        for _, checksum in pilots.values():
            check(checksum)
        # At least eight operations amortize cold allocations. Keep batches
        # bounded even when a baseline kernel takes a long time per operation.
        reps = {mode: max(8, min(100000, int(.08 / max(value[0], 1e-7))))
                for mode, value in pilots.items()}
        samples = {mode: [] for mode in commands}
        for iteration in range(options.runs):
            order = list(commands)
            order = order[iteration % len(order):] + order[:iteration % len(order)]
            for mode in order:
                elapsed, checksum = measure(mode, case, reps[mode])
                check(checksum)
                samples[mode].append(elapsed)
        medians = {mode: statistics.median(values) for mode, values in samples.items()}
        results[case] = {"reps": reps, "seconds_per_operation": samples,
                         "median_seconds": medians, "checksum": expected}
        (directory / "results.json").write_text(json.dumps(report, indent=2) + "\n")
        line = f"{case:22} NumPy {medians['numpy']*1e3:9.4f} ms  pyib {medians['pyib']*1e3:9.4f} ms"
        if "before" in medians:
            line += f"  before {medians['before']*1e3:9.4f} ms  speedup {medians['before']/medians['pyib']:6.2f}x"
        print(line, flush=True)


if __name__ == "__main__":
    main()
