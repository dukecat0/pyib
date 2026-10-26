#!/usr/bin/env python3
"""Benchmark Rust versus Goose executor implementations with shared LLVM codegen.

Goose is AOT-compiled once into the executor library. Timed runs never compile
Goose or translate Python into Goose. Executor time covers argument/runtime
preparation, initialization/library loading, ORC setup, materialization, native
execution and JIT disposal. Execution time covers the same native main in both.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import random
import re
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parent.parent
WORKLOADS = {
    "tiny": "print(40 + 2)\n",
    "arithmetic_500k": '''
def run(n):
    total = 0
    i = 0
    while i < n:
        total = (total * 17 + i) % 1000003
        i += 1
    return total
print(run(500000))
''',
    "list_50k": '''
def run(n):
    values = []
    for i in range(n):
        values.append(i)
    print(len(values), sum(values))
run(50000)
''',
    "dict_20k": '''
def run(n):
    values = {}
    for i in range(n):
        values[i] = i * 3
    print(len(values), values[n - 1])
run(20000)
''',
    "fib20": '''
def fib(n):
    if n < 2:
        return n
    return fib(n - 1) + fib(n - 2)
print(fib(20))
''',
}
MARKERS = re.compile(rb"^_PYIB_(JIT_EXEC|EXECUTOR)_NS_ ([0-9]+)\n", re.M)

def sample(command, env, expected):
    start = time.perf_counter()
    result = subprocess.run(command, env=env, capture_output=True, timeout=90)
    wall = (time.perf_counter() - start) * 1000
    if result.returncode or result.stdout != expected:
        raise RuntimeError(f"incorrect result: {command}, {result.returncode}, {result.stdout!r}, {result.stderr!r}")
    matches = MARKERS.findall(result.stderr)
    if len(matches) != 2 or MARKERS.sub(b"", result.stderr):
        raise RuntimeError(f"missing or extra timing output: {result.stderr!r}")
    times = {k.decode(): int(v) / 1e6 for k, v in matches}
    return {"wall_ms": wall, "executor_ms": times["EXECUTOR"], "execution_ms": times["JIT_EXEC"]}

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    p.add_argument("--runs", type=int, default=15)
    p.add_argument("--warmup", type=int, default=2)
    p.add_argument("--filter", default="")
    p.add_argument("--output", type=Path, default=ROOT / "tests/.bench_artifacts/goose-executor.json")
    args = p.parse_args()
    if args.runs < 1 or args.warmup < 0: p.error("invalid sample counts")
    selected = {k:v for k,v in WORKLOADS.items() if args.filter in k}
    if not selected: p.error("filter selected no workloads")
    library = Path(os.environ["PYIB_GOOSE_EXECUTOR"])
    binary = args.pyib.resolve()
    env = {**os.environ, "PYIB_FRONTEND": "source-only", "PYIB_JIT_EXECUTOR": "rust",
           "PYIB_JIT_EXEC_TIMINGS": "1", "PYIB_EXECUTOR_TIMINGS": "1"}
    for key in ("PYIB_TIMINGS", "PYIB_JIT_OBJECT_CACHE", "PYIB_NO_OPT", "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_MODULE_OPT", "PYIB_DISABLE_NEW_OPTIMIZATIONS"):
        env.pop(key, None)
    report = {"platform": platform.platform(), "python": sys.version, "runs":args.runs, "warmup":args.warmup,
              "pyib_sha256":hashlib.sha256(binary.read_bytes()).hexdigest(),
              "executor_sha256":hashlib.sha256(library.read_bytes()).hexdigest(),
              "executor_implementation":"executor/jit_executor.goose", "methodology":__doc__, "programs":{}}
    rng = random.Random(0)
    print(f"{'workload / executor':30} {'wall ms':>12} {'executor ms':>14} {'execution ms':>14}")
    with tempfile.TemporaryDirectory(prefix="pyib-executor-bench-") as directory:
        for name, source in selected.items():
            path = Path(directory) / f"{name}.py"
            path.write_text(source)
            expected = subprocess.run([sys.executable,str(path)],capture_output=True,check=True)
            if expected.stderr: raise RuntimeError(expected.stderr)
            samples = {mode:[] for mode in ("rust","goose")}
            for repetition in range(args.warmup + args.runs):
                modes = list(samples); rng.shuffle(modes)
                for mode in modes:
                    result = sample([str(binary),"--jit=goose" if mode == "goose" else "--jit",str(path)],env,expected.stdout)
                    if repetition >= args.warmup: samples[mode].append(result)
            records = {}
            for mode, values in samples.items():
                median = {key:statistics.median(v[key] for v in values) for key in values[0]}
                records[mode] = {"median":median,"samples":values}
                print(f"{name + ' / ' + mode:30} {median['wall_ms']:12.3f} {median['executor_ms']:14.3f} {median['execution_ms']:14.3f}",flush=True)
            report['programs'][name] = {"source":source,"output":expected.stdout.decode(),"results":records}
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(report,indent=2)+"\n")
    print(f"Saved {args.output}")

if __name__ == "__main__": main()
