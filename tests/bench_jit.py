#!/usr/bin/env python3
"""Measure JIT launch overhead separately from program execution.

Each sample is a fresh process. A timer around the Python program measures
execution; wall time also includes loading, compilation and shutdown. Runtime
bitcode/archive caches are warmed, but no generated program code is cached.
Commands are shuffled within each repetition and their output is checked
against CPython before a timing is accepted.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import random
import statistics
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORKLOADS = (
    "function", "benchmark_float", "benchmark_dict", "benchmark_alloc",
    "benchmark_strings", "benchmark_objects", "benchmark_generators",
    "benchmark_dataset",
)
MODES = {
    "cpython": {},
    "aot": {},
    "jit": {},
    "jit-archive": {"PYIB_NO_BITCODE": "1"},
    "jit-bitcode": {"PYIB_JIT_BITCODE": "1"},
    "jit-o2": {"PYIB_MODULE_OPT": "2"},
}
MARKER = b"_PYIB_BENCH_SECONDS_ "


def command(args, env):
    started = time.perf_counter()
    result = subprocess.run(args, cwd=ROOT, env=env, capture_output=True, timeout=120)
    wall = time.perf_counter() - started
    if result.returncode:
        raise RuntimeError(f"{args!r} exited {result.returncode}:\n{result.stderr.decode(errors='replace')}")
    return result, wall


def sample(args, env, expected):
    result, wall = command(args, env)
    output, separator, seconds = result.stdout.rpartition(MARKER)
    if not separator or (expected is not None and output != expected):
        raise RuntimeError(f"incorrect output from {args!r}: {result.stdout!r}")
    execution = float(seconds.strip())
    return output, {"wall": wall, "execution": execution, "overhead": wall - execution}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--compare-pyib", type=Path, help="interleave JIT samples from a preserved baseline binary")
    parser.add_argument("--runs", type=int, default=7)
    parser.add_argument("--warmup", type=int, default=1)
    parser.add_argument("--filter", default="")
    parser.add_argument("--modes", default="cpython,aot,jit")
    parser.add_argument("--output", type=Path, default=ROOT / "tests/.bench_artifacts/jit/results.json")
    options = parser.parse_args()
    modes = options.modes.split(",")
    if options.runs < 1 or options.warmup < 0 or any(mode not in MODES for mode in modes):
        parser.error("runs must be positive, warmup nonnegative, and modes chosen from " + ",".join(MODES))
    pyib = options.pyib.resolve()
    if not pyib.exists():
        parser.error("build pyib first with cargo build --release")
    baseline = options.compare_pyib.resolve() if options.compare_pyib else None
    if baseline is not None and not baseline.exists():
        parser.error("baseline binary does not exist")
    if os.environ.get("PYIB_SANITIZE") == "1":
        parser.error("benchmark an unsanitized release build")
    directory = ROOT / "tests/.bench_artifacts/jit"
    directory.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    for name in (
        "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_MODULE_OPT", "PYIB_NO_OPT",
        "PYIB_PGO", "PYIB_GC_STRESS", "PYIB_EMIT_IR", "PYIB_FRONTEND",
    ):
        env.pop(name, None)
    rng = random.Random(0)
    mode_envs = {mode: MODES[mode] for mode in modes}
    if baseline is not None:
        for mode in modes.copy():
            if mode.startswith("jit"):
                modes.append("before-" + mode)
                mode_envs["before-" + mode] = MODES[mode]
    results = {
        "platform": platform.platform(), "machine": platform.machine(),
        "python": sys.version, "pyib": str(pyib), "runs": options.runs,
        "warmup": options.warmup, "programs": {},
        "pyib_sha256": hashlib.sha256(pyib.read_bytes()).hexdigest(),
    }
    if baseline is not None:
        results["compare_pyib"] = str(baseline)
        results["compare_pyib_sha256"] = hashlib.sha256(baseline.read_bytes()).hexdigest()
    print("program / mode                  wall ms     execution ms    overhead ms", flush=True)
    for name in WORKLOADS:
        if options.filter not in name:
            continue
        original = (ROOT / "tests" / f"{name}.py").read_text(encoding="utf-8")
        script = directory / f"{name}_timed.py"
        script.write_text(
            "import time as _pyib_bench_clock\n_pyib_bench_started = _pyib_bench_clock.time()\n"
            + original + '\nprint("_PYIB_BENCH_SECONDS_", _pyib_bench_clock.time() - _pyib_bench_started)\n',
            encoding="utf-8",
        )
        expected, _ = sample([sys.executable, str(script)], env, None)
        binary = directory / f"{name}_aot"
        if "aot" in modes:
            command([str(pyib), str(script), str(binary)], env)
        commands = {
            mode: ([sys.executable, str(script)] if mode == "cpython" else
                   [str(binary)] if mode == "aot" else
                   [str(baseline if mode.startswith("before-") else pyib), "--jit", str(script)])
            for mode in modes
        }
        samples = {mode: [] for mode in modes}
        for repetition in range(options.warmup + options.runs):
            order = modes.copy()
            rng.shuffle(order)
            for mode in order:
                _, measured = sample(commands[mode], {**env, **mode_envs[mode]}, expected)
                if repetition >= options.warmup:
                    samples[mode].append(measured)
        summary = {}
        for mode in modes:
            medians = {key: statistics.median(s[key] for s in samples[mode]) for key in samples[mode][0]}
            summary[mode] = {"median": medians, "samples": samples[mode]}
            print(f"{name + ' / ' + mode:<31} {medians['wall'] * 1000:9.3f} {medians['execution'] * 1000:16.3f} {medians['overhead'] * 1000:14.3f}", flush=True)
        results["programs"][name] = summary
        options.output.parent.mkdir(parents=True, exist_ok=True)
        options.output.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    print(f"Saved {options.output}")


if __name__ == "__main__":
    main()
