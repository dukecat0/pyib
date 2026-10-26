#!/usr/bin/env python3
"""Compare Goose CFG analysis and object caching with equivalent Rust controls.

Builds the release test harness before timing. Measurements run on one thread
in one process, after two warmups, in seeded randomized order. CFG totals include CSR
packing and Goose FFI; kernel-only rows reuse packed input. Executor rows
recompile the same already-loaded source on each sample. compile_and_execute
includes IR/LLVM generation, optimization, execution and teardown; it excludes
frontend loading and process startup. Cache rows are warm, not fresh launches.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
TEST = "goose::experiments::correctness_and_benchmarks"
PREFIX = "pyib-goose-experiment "

def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=int, default=15)
    parser.add_argument("--output", type=Path, default=ROOT / "tests/.bench_artifacts/goose-experiments.json")
    args = parser.parse_args()
    if args.runs < 3:
        parser.error("--runs must be at least 3")
    library = os.environ.get("PYIB_GOOSE_EXECUTOR")
    if not library:
        parser.error("build tools/setup_goose_jit.sh and source its activate.sh")
    build = subprocess.run(["cargo", "test", "--locked", "--release", "--no-run", "--message-format=json"],
                           cwd=ROOT, capture_output=True, text=True)
    if build.returncode:
        sys.stderr.write(build.stdout + build.stderr)
        return build.returncode
    binaries = [row["executable"] for line in build.stdout.splitlines()
                if (row := json.loads(line)).get("reason") == "compiler-artifact"
                and row.get("executable") and row.get("profile", {}).get("test")]
    if len(binaries) != 1:
        raise RuntimeError(f"expected one test harness: {binaries}")
    env = {**os.environ, "PYIB_GOOSE_EXPERIMENT_RUNS":str(args.runs)}
    for key in ("PYIB_TIMINGS", "PYIB_JIT_EXEC_TIMINGS", "PYIB_EXECUTOR_TIMINGS", "PYIB_NO_OPT",
                "PYIB_MODULE_OPT", "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_JIT_OBJECT_CACHE"):
        env.pop(key, None)
    print("Running correctness checks and interleaved benchmarks…", flush=True)
    result = subprocess.run([binaries[0], TEST, "--exact", "--ignored", "--nocapture", "--test-threads=1"],
                            cwd=ROOT, env=env, capture_output=True, text=True, timeout=1800)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.with_suffix(".log").write_text(result.stdout + result.stderr)
    if result.returncode:
        sys.stderr.write(result.stdout + result.stderr)
        return result.returncode
    records = [json.loads(line.split(PREFIX, 1)[1]) for line in result.stdout.splitlines() if PREFIX in line]
    if len(records) != 13:
        raise RuntimeError(f"expected 3 CFG and 10 executor records, got {len(records)}")
    sources = ["executor/jit_executor.goose", "executor/llvm_bridge.c", "src/goose.rs", "src/goose_experiments.rs", "src/jit.rs", "src/jit_cache.rs", "src/ir/verify.rs", "tools/setup_goose_jit.sh"]
    cpu = next((line.split(":", 1)[1].strip() for line in Path("/proc/cpuinfo").read_text().splitlines()
                if line.startswith("model name")), "unknown")
    report = {"methodology":__doc__, "cpu":cpu,
              "rustc":subprocess.check_output(["rustc", "--version"], text=True).strip(), "platform":platform.platform(), "python":sys.version,
              "runs":args.runs, "warmup":2, "test_harness_sha256":sha(binaries[0]),
              "executor_sha256":sha(library), "source_sha256":{p:sha(ROOT/p) for p in sources},
              "correctness":"passed (cache invalidation, globals isolation, failure recovery, CFG parity, CPython assertions)",
              "records":records}
    args.output.write_text(json.dumps(report, indent=2) + "\n")
    for row in records:
        if row["kind"] == "cfg":
            print(f"CFG {row['workload']} ({row['functions']} functions, {row['blocks']} blocks), ms:")
            for mode, values in row["results"].items():
                print(f"  {mode:25} {values['median_ms']:.6f}")
        else:
            print(f"Executor {row['workload']} / {row['runtime']}, executor / compile+execute ms:")
            for mode, values in row["results"].items():
                print(f"  {mode:25} {values['executor']['median_ms']:.3f} / {values['compile_and_execute']['median_ms']:.3f}")
    print(f"Saved {args.output}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
