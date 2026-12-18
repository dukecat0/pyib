#!/usr/bin/env python3
"""Benchmark native matmul before/after BLAS against NumPy, one thread each.

Inputs and two warmup products are outside the monotonic timer; result
allocation/release is inside. Samples are shuffled, run in fresh processes,
and checked against NumPy. The BLAS backend is the runtime's optional
loader: `PYIB_NUMPY_BACKEND=auto` uses it when a library is available and
`native` keeps the scalar kernel. `PYIB_BLAS_LIBRARY` names the library.
The accelerated run is verified by the shared object the process mapped.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import platform
import random
import shutil
import statistics
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CASES = [(n, "contiguous") for n in (8, 32, 64, 128, 256, 512)] + [
    (128, "transpose"), (128, "packed"), (32, "batch")]


def numpy_worker(n, layout, iterations):
    import numpy as np
    batch = 16 if layout == "batch" else 1
    width = n * 2 if layout == "packed" else n
    a = ((np.arange(batch * n * width) % 17 - 8) / 32).reshape(
        (batch, n, width) if batch > 1 else (n, width))
    b = ((np.arange(n * n) % 13 - 6) / 16).reshape(n, n)
    if layout in ("transpose", "packed"): a = a.T
    if layout == "packed": a = a[::2]
    for _ in range(2): result = a @ b
    started = time.perf_counter()
    for _ in range(iterations): result = a @ b
    elapsed = time.perf_counter() - started
    print(json.dumps(dict(seconds=elapsed / iterations, checksum=float(result.sum()))))


def checked_run(args, env):
    result = subprocess.run(args, env=env, cwd=ROOT, text=True,
                            capture_output=True, timeout=180)
    if result.returncode:
        raise RuntimeError(f"{args!r}: {result.stderr}")
    return result


def baseline_source():
    """The arrays.c from before the runtime grew its BLAS loader."""
    added = subprocess.run(["git", "log", "--diff-filter=A", "--format=%H", "--",
                            "runtime/numpy_blas.c"], cwd=ROOT, text=True,
                           capture_output=True, check=True).stdout.split()
    if not added:
        raise RuntimeError("no commit added runtime/numpy_blas.c")
    parent = subprocess.run(["git", "rev-parse", f"{added[-1]}^"], cwd=ROOT, text=True,
                             capture_output=True, check=True).stdout.strip()
    return subprocess.run(["git", "show", f"{parent}:runtime/arrays.c"], cwd=ROOT, text=True,
                          capture_output=True, check=True).stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--baseline-source", type=Path)
    parser.add_argument("--blas-library", help="shared library the loader should open")
    parser.add_argument("--cc", default=shutil.which("clang-22") or "clang")
    parser.add_argument("--linker", default="gold" if sys.platform.startswith("linux") and shutil.which("ld.gold") else "lld")
    parser.add_argument("--json", type=Path, default=ROOT / "tests/.bench/numpy_matmul.json")
    parser.add_argument("--numpy-worker", nargs=3, metavar=("N", "LAYOUT", "ITERATIONS"), help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.numpy_worker:
        n, layout, iterations = args.numpy_worker
        numpy_worker(int(n), layout, int(iterations))
        return
    if args.runs < 3: parser.error("use at least three repeated samples")
    env = dict(os.environ, OPENBLAS_NUM_THREADS="1", OPENBLAS_DEFAULT_NUM_THREADS="1",
               OMP_NUM_THREADS="1", MKL_NUM_THREADS="1", VECLIB_MAXIMUM_THREADS="1")
    env.pop("PYIB_NUMPY_BACKEND", None)
    library = args.blas_library or os.environ.get("PYIB_BLAS_LIBRARY")
    if library: env["PYIB_BLAS_LIBRARY"] = library
    folder = ROOT / "tests/.bench_artifacts/matmul"
    folder.mkdir(parents=True, exist_ok=True)
    binaries = {}
    baseline = args.baseline_source
    if baseline is None:
        baseline = folder / "arrays_before.c"
        baseline.write_text(baseline_source(), encoding="utf-8")
    sources = {"before": [baseline], "blas": [
        ROOT / "runtime/numpy/arrays.c", ROOT / "runtime/numpy/array_ops.c",
        ROOT / "runtime/numpy/array_linalg.c", ROOT / "runtime/numpy/array_select.c",
    ]}
    for mode, mode_sources in sources.items():
        binary = folder / mode
        extra = [str(ROOT / "runtime/numpy/numpy_blas.c")] if mode == "blas" else []
        checked_run([args.cc, "-std=c11", "-O2", "-flto", f"-fuse-ld={args.linker}", "-Wall", "-Wextra", "-Werror",
                     f"-I{ROOT / 'runtime'}", f"-I{ROOT / 'runtime/core'}", f"-I{ROOT / 'runtime/numpy'}",
                     *map(str, mode_sources), *extra, str(ROOT / "runtime/numpy/array_format.c"),
                     str(ROOT / "runtime/core/shortest_float.c"), str(ROOT / "benchmarks/bench_numpy_matmul.c"),
                     "-lm", *(["-ldl"] if sys.platform.startswith("linux") else []),
                     "-o", str(binary)], env)
        binaries[mode] = binary

    def sample(mode, n, layout, iterations):
        mode_env = dict(env, PYIB_NUMPY_BACKEND="auto" if mode == "blas" else "native")
        command = ([sys.executable, str(Path(__file__).resolve()), "--numpy-worker", str(n), layout, str(iterations)]
                   if mode == "numpy" else [str(binaries[mode]), str(n), layout, str(iterations)])
        result = checked_run(command, mode_env)
        return json.loads(result.stdout), result.stderr.strip()

    import numpy as np
    probe, backend = sample("blas", 64, "contiguous", 1)
    if "pyib-bench: mapped" not in backend:
        raise RuntimeError("no BLAS library was mapped; set PYIB_BLAS_LIBRARY to an LP64 OpenBLAS")
    report = dict(date=time.strftime("%Y-%m-%d"), platform=platform.platform(),
                  cpu=platform.processor(), numpy=np.__version__, threads=1, runs=args.runs,
                  backend=backend, compiler=checked_run([args.cc, "--version"], env).stdout.splitlines()[0],
                  source_sha256={m: hashlib.sha256(s.read_bytes()).hexdigest() for m, s in sources.items()},
                  methodology="Median of shuffled fresh-process samples; two untimed warmups; allocation/release included; setup/loading excluded", cases=[])
    print(backend, flush=True)
    print("case                 before ms      BLAS ms     NumPy ms    speedup", flush=True)
    rng = random.Random(921)
    for n, layout in CASES:
        expected, _ = sample("numpy", n, layout, 1)
        modes = ("before", "blas", "numpy")
        iterations, samples = {}, {m: [] for m in modes}
        first_samples = {m: [] for m in ("before", "blas")}
        for mode in modes:
            pilot, _ = sample(mode, n, layout, 1)
            if not math.isclose(pilot["checksum"], expected["checksum"], rel_tol=1e-12, abs_tol=1e-12):
                raise AssertionError((mode, n, layout, pilot, expected))
            iterations[mode] = min(10000, max(1, math.ceil(0.05 / pilot["seconds"])))
        for _ in range(args.runs):
            order = list(modes); rng.shuffle(order)
            for mode in order:
                measured, _ = sample(mode, n, layout, iterations[mode])
                if not math.isclose(measured["checksum"], expected["checksum"], rel_tol=1e-12, abs_tol=1e-12):
                    raise AssertionError((mode, n, layout, measured, expected))
                samples[mode].append(measured["seconds"])
                if "first_seconds" in measured: first_samples[mode].append(measured["first_seconds"])
        medians = {m: statistics.median(v) for m, v in samples.items()}
        speedup = medians["before"] / medians["blas"]
        report["cases"].append(dict(n=n, layout=layout, iterations=iterations, samples_seconds=samples,
                                    median_seconds=medians, first_product_seconds=first_samples,
                                    speedup=speedup, checksum=expected["checksum"]))
        print(f"{n:>3} {layout:<15} {medians['before']*1e3:10.4f} {medians['blas']*1e3:12.4f} "
              f"{medians['numpy']*1e3:12.4f} {speedup:9.1f}x", flush=True)
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(report, indent=2) + "\n")
    print(f"Saved {args.json}")


if __name__ == "__main__":
    main()
