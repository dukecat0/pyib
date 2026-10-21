#!/usr/bin/env python3
"""Paired release-compiler benchmark for block-local virtual list updates.

Preserve a release binary before changing scalarize.rs, then run:
    python3.12 tests/scalarize_support/bench.py --before /path/to/pyib-before

Times the kernel inside each native process (not compiler/startup time), keeps
wall times too, checks every checksum against CPython, and interleaves binaries
with a deterministic shuffle. A modular recurrence keeps the loop from reducing
to a closed-form sum. Resizing and arithmetic are negative controls.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import platform
import random
import statistics
import subprocess
import sys
import textwrap
import time

ROOT = Path(__file__).resolve().parents[2]
WORKLOADS = {
    "fixed_update": """
        xs = [i, i + 1]
        before = xs[0]
        xs[0] = before + 3
        xs[-1] = xs[0] + xs[-1]
        total = (total * 3 + xs[0] + xs[-1] + len(xs)) % 1000003
    """,
    "aliased_swap": """
        xs = [i, i + 1]
        alias = xs
        before = alias[0]
        xs[0] = alias[1]
        alias[-1] = before
        total = (total * 3 + xs[0] * 2 - xs[1] + len(alias)) % 1000003
    """,
    "resizing_control": """
        xs = [i]
        xs.append(i + 1)
        xs[0] = xs[1] + 3
        total = (total * 3 + xs[0] + xs[-1] + len(xs)) % 1000003
    """,
    "numeric_control": """
        total = (total * 3 + i + (i + 1) + 2) % 1000003
    """,
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--before", type=Path, required=True)
    parser.add_argument("--after", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--runs", type=int, default=9)
    parser.add_argument("--warmup", type=int, default=2)
    parser.add_argument("--iterations", type=int, default=1_000_000)
    parser.add_argument("--frontends", default="source-only,bytecode")
    parser.add_argument("--output", type=Path,
                        default=ROOT / "tests/.bench_artifacts/scalarize/results.json")
    options = parser.parse_args()
    frontends = options.frontends.split(",")
    if options.runs < 1 or options.warmup < 0 or options.iterations < 1:
        parser.error("runs/iterations must be positive and warmup nonnegative")
    if len(set(frontends)) != len(frontends) or any(
        f not in ("source-only", "bytecode") for f in frontends
    ):
        parser.error("frontends must be distinct members of source-only,bytecode")
    binaries = {"before": options.before.resolve(), "after": options.after.resolve()}
    if any(not p.is_file() for p in binaries.values()):
        parser.error("build and preserve both compiler binaries first")
    binary_metadata = {k: dict(path=str(p), sha256=hashlib.sha256(p.read_bytes()).hexdigest())
                       for k, p in binaries.items()}
    if binary_metadata["before"]["sha256"] == binary_metadata["after"]["sha256"]:
        print("warning: before and after compiler binaries are identical", file=sys.stderr)
    output = options.output.resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    env = {k: v for k, v in os.environ.items() if not k.startswith("PYIB_")}
    env["PYIB_PYTHON"] = sys.executable
    rng = random.Random(0)
    samples, builds, sources, summary = [], [], {}, {}

    def command(args, selected):
        start = time.perf_counter()
        result = subprocess.run(args, cwd=ROOT, env=selected,
                                capture_output=True, text=True, timeout=180)
        elapsed = (time.perf_counter() - start) * 1000
        if result.returncode:
            raise RuntimeError(f"{args!r}: exit {result.returncode}\n{result.stderr}")
        return result, elapsed

    def measured(args, selected, expected=None):
        result, wall = command(args, selected)
        lines = result.stdout.splitlines()
        if len(lines) != 2 or result.stderr:
            raise RuntimeError(f"unexpected output: {args!r}\n{result.stdout}\n{result.stderr}")
        if expected is not None and lines[0] != expected:
            raise RuntimeError(f"checksum mismatch: {args!r}: {lines[0]} != {expected}")
        kernel_ms = float(lines[1]) * 1000
        if not math.isfinite(kernel_ms) or kernel_ms <= 0:
            raise RuntimeError(f"invalid kernel time: {lines[1]!r}")
        return lines[0], kernel_ms, wall

    for case, body in WORKLOADS.items():
        source = ("import time\n\ndef work(n):\n    total = 0\n    for i in range(n):\n"
                  + textwrap.indent(textwrap.dedent(body).strip() + "\n", "        ")
                  + "    return total\n\nstart = time.perf_counter()\n"
                  + f"checksum = work({options.iterations})\n"
                  + "elapsed = time.perf_counter() - start\nprint(checksum)\nprint(elapsed)\n")
        script = output.parent / (case + ".py")
        script.write_text(source, encoding="utf-8")
        sources[case] = dict(path=str(script), sha256=hashlib.sha256(source.encode()).hexdigest())
        expected, _, _ = measured([sys.executable, str(script)], env)
        for frontend in frontends:
            selected = {**env, "PYIB_FRONTEND": frontend}
            native = {}
            for label, binary in binaries.items():
                executable = output.parent / f"{case}-{frontend}-{label}"
                result, compile_ms = command([str(binary), str(script), str(executable)],
                                             {**selected, "PYIB_EMIT_IR": "1"})
                report = executable.with_suffix(".compile.txt")
                report.write_text(result.stdout + result.stderr, encoding="utf-8")
                builds.append(dict(case=case, frontend=frontend, binary=label,
                                   compile_ms=compile_ms, bytes=executable.stat().st_size,
                                   report=str(report), checksum=expected))
                native[label] = executable
                # Correctness under collection is outside the timed samples.
                measured([str(executable)], {**selected, "PYIB_GC_STRESS": "1"}, expected)
            for repeat in range(options.warmup + options.runs):
                order = list(binaries)
                rng.shuffle(order)
                for label in order:
                    _, kernel_ms, wall_ms = measured([str(native[label])], selected, expected)
                    if repeat >= options.warmup:
                        samples.append(dict(case=case, frontend=frontend, binary=label,
                                            repeat=repeat - options.warmup,
                                            kernel_ms=kernel_ms, wall_ms=wall_ms))
            key = f"{case}/{frontend}"
            summary[key] = {}
            for label in binaries:
                values = [s["kernel_ms"] for s in samples
                          if (s["case"], s["frontend"], s["binary"]) == (case, frontend, label)]
                summary[key][label] = dict(median_ms=statistics.median(values),
                                           min_ms=min(values), max_ms=max(values))
            summary[key]["speedup"] = (summary[key]["before"]["median_ms"]
                                       / summary[key]["after"]["median_ms"])
            print(f"{key}: {summary[key]['before']['median_ms']:.3f} -> "
                  f"{summary[key]['after']['median_ms']:.3f} ms "
                  f"({summary[key]['speedup']:.3f}x)", flush=True)
    expected_samples = len(WORKLOADS) * len(frontends) * len(binaries) * options.runs
    assert len(samples) == expected_samples
    for label, binary in binaries.items():
        if hashlib.sha256(binary.read_bytes()).hexdigest() != binary_metadata[label]["sha256"]:
            raise RuntimeError(f"compiler changed during benchmark: {binary}")
    data = dict(platform=platform.platform(), machine=platform.machine(), python=sys.version,
                iterations=options.iterations, runs=options.runs, warmup=options.warmup,
                timer="time.perf_counter inside the program; compilation and startup excluded",
                environment={k: v for k, v in env.items() if k.startswith("PYIB_")},
                binaries=binary_metadata,
                sources=sources, builds=builds, samples=samples, summary=summary)
    output.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    print(f"Results: {output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
