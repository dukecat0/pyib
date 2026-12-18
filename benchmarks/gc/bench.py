#!/usr/bin/env python3
"""Collector-only timings, median microseconds per full collection.

    python3.12 benchmarks/gc/bench.py --build baseline
    # edit the collector
    python3.12 benchmarks/gc/bench.py --build optimized --compare baseline

Setup and process startup are outside the timer. LTO matches compiled programs.
The churn row includes allocating and collecting 4,096 garbage lists per pass.
No timing assertions: use fuzz_gc.py for correctness. CC and LDFLAGS are honored.
"""
import argparse
import os
from pathlib import Path
import shlex
import statistics
import subprocess

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "tests" / ".bench" / "gc"
SHAPES = ("small heap", "float list", "integer list", "sparse references",
          "dense references", "None list", "integer list + churn")


def build(name, collector=None):
    OUT.mkdir(parents=True, exist_ok=True)
    binary = OUT / name
    subprocess.run([
        os.environ.get("CC", "clang"), "-O2", "-flto",
        "-I", str(ROOT / "runtime"), "-I", str(ROOT / "runtime/core"),
        "-I", str(ROOT / "runtime/numpy"), "-I", str(ROOT / "runtime/capi"),
        str(ROOT / "benchmarks/gc/bench.c"),
        *[str(collector) if collector and p.name == "collect.c" else str(p)
          for p in sorted((ROOT / "runtime").rglob("*.c"))],
        *shlex.split(os.environ.get("LDFLAGS", "")), "-lm", "-o", str(binary),
    ], check=True)
    return binary


def sample(binary, shape):
    return float(subprocess.check_output([str(binary), str(shape)], text=True))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="current")
    parser.add_argument("--compare")
    parser.add_argument("--collector", type=Path, help="alternate collect.c for baseline builds")
    parser.add_argument("--runs", type=int, default=7)
    args = parser.parse_args()
    binary = build(args.build, args.collector)
    for shape, label in enumerate(SHAPES):
        current, previous = [], []
        for run in range(args.runs):
            # Alternate order to reduce systematic drift between binaries.
            order = [(binary, current)]
            if args.compare:
                order.append((OUT / args.compare, previous))
            for exe, samples in order[::1 if run % 2 == 0 else -1]:
                samples.append(sample(exe, shape))
        now = statistics.median(current)
        result = f"{label:20} {now:10.3f} us"
        if previous:
            before = statistics.median(previous)
            result += f"  (before {before:10.3f} us, {before / now:.2f}x)"
        print(result, flush=True)


if __name__ == "__main__":
    main()
