#!/usr/bin/env python3
"""Compare bulk list operations against a saved pre-change containers.c.

python3 benchmarks/list_bulk/bench.py --baseline target/list-bulk/containers-before.c
Add --no-lto to measure calls without cross-module inlining, as archive JIT does.
One warmup and five shuffled fresh-process repetitions by default; setup and
process startup are excluded. Temporary results are released after each operation.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import shlex
import statistics
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--no-lto", action="store_true")
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs must be positive")
    baseline = args.baseline.resolve()
    root = Path(__file__).resolve().parents[2]
    artifacts = root / "tests/.bench_artifacts/list_bulk"
    artifacts.mkdir(parents=True, exist_ok=True)
    mode = "archive" if args.no_lto else "lto"
    cc = os.environ.get("CC", "clang")
    flags = ["-O2", "-ffunction-sections", "-fdata-sections"]
    if not args.no_lto:
        flags.append("-flto")
    flags += ["-Wl,-dead_strip" if os.sys.platform == "darwin" else "-Wl,--gc-sections"]
    flags += shlex.split(os.environ.get("LDFLAGS", ""))
    binaries = {}
    for version in ("before", "after"):
        binary = artifacts / f"{version}-{mode}"
        sources = [baseline if version == "before" and p.name == "containers.c" else p
                   for p in sorted((root / "runtime").rglob("*.c"))]
        subprocess.run([cc, *flags, "-I", str(root / "runtime"), "-I", str(root / "runtime/core"),
                        "-I", str(root / "runtime/numpy"), "-I", str(root / "runtime/capi"),
                        str(root / "benchmarks/list_bulk/bench.c"), *map(str, sources),
                        "-lm", "-o", str(binary)], check=True)
        binaries[version] = binary
    cases = [(kind, n, version) for kind in ("copy", "reverse", "extend", "concat", "self-extend")
             for n in (0, 1, 8, 32, 100000) for version in binaries]
    samples = {case: [] for case in cases}
    rng = random.Random(101)
    for repeat in range(args.runs + 1):
        order = cases[:]
        rng.shuffle(order)
        for kind, n, version in order:
            output = subprocess.check_output([str(binaries[version]), kind, str(n)], text=True)
            if repeat:
                samples[(kind, n, version)].append(float(output))
        print(f"{mode}: repetition {repeat}/{args.runs} complete", flush=True)
    rows = []
    for kind, n, version in cases:
        rows.append({"operation": kind, "length": n, "version": version,
                     "median_us": statistics.median(samples[(kind, n, version)]),
                     "samples_us": samples[(kind, n, version)]})
    result = {"compiler": subprocess.check_output([cc, "--version"], text=True).splitlines()[0],
              "flags": flags, "runs": args.runs,
              "baseline_sha256": hashlib.sha256(baseline.read_bytes()).hexdigest(),
              "current_sha256": hashlib.sha256((root / "runtime/core/containers.c").read_bytes()).hexdigest(),
              "rows": rows}
    output_path = artifacts / f"{mode}.json"
    output_path.write_text(json.dumps(result, indent=2) + "\n")
    for kind, n, version in cases:
        if version == "before":
            before = statistics.median(samples[(kind, n, "before")])
            after = statistics.median(samples[(kind, n, "after")])
            print(f"{kind:12} {n:7} {before:10.3f} -> {after:10.3f} us {before/after:6.2f}x")
    print(f"Raw samples: {output_path}")


if __name__ == "__main__":
    main()
