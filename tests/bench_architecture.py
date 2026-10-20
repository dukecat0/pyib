#!/usr/bin/env python3
"""Interleave preserved/current compilers and verify output before timing.

Build and preserve a release binary before changing the compiler, then run:
    python3.12 tests/bench_architecture.py --before /path/to/pyib-before

Measures complete fresh-process JIT launches and AOT compilation separately;
AOT binary execution is checked but is not part of the compile-time sample.
No generated program or compilation result is reused between samples.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import random
import statistics
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUTPUT = ROOT / "tests/.bench_artifacts/architecture/results.json"


def workloads():
    return {
        "hello": "print(42)\n",
        "chain": "def f0(n):\n    return n + 1\n" + "".join(
            f"def f{i}(n):\n    return f{i-1}(n)\n" for i in range(1, 100)
        ) + "print(f99(2))\n",
        "nested_functions": (ROOT / "tests/nested_functions.py").read_text(encoding="utf-8"),
        "allocation_sites": "def work(n):\n    total = 0\n    for i in range(n):\n" + "".join(
            f"        xs{k} = [i]\n        xs{k}.append(i)\n        total += xs{k}[0]\n"
            for k in range(24)
        ) + "    return total\nprint(work(20))\n",
    }


def command(args, env):
    start = time.perf_counter()
    result = subprocess.run(args, env=env, cwd=ROOT, capture_output=True, timeout=120)
    elapsed = (time.perf_counter() - start) * 1000
    if result.returncode:
        raise RuntimeError(f"{args!r}: exit {result.returncode}\n{result.stderr.decode(errors='replace')}")
    return result, elapsed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--before", type=Path, required=True)
    parser.add_argument("--after", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--runs", type=int, default=7)
    parser.add_argument("--warmup", type=int, default=1)
    parser.add_argument("--frontends", default="source-only")
    parser.add_argument("--modes", default="jit,aot")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    options = parser.parse_args()
    modes = options.modes.split(",")
    frontends = options.frontends.split(",")
    if options.runs < 1 or options.warmup < 0:
        parser.error("runs must be positive and warmup nonnegative")
    if len(set(modes)) != len(modes) or any(m not in ("jit", "aot") for m in modes):
        parser.error("modes must be distinct members of jit,aot")
    if len(set(frontends)) != len(frontends) or any(f not in ("source-only", "bytecode") for f in frontends):
        parser.error("frontends must be distinct members of source-only,bytecode")
    binaries = {"before": options.before.resolve(), "after": options.after.resolve()}
    if any(not p.is_file() for p in binaries.values()):
        parser.error("build and preserve both compiler binaries first")
    options.output = options.output.resolve()
    options.output.parent.mkdir(parents=True, exist_ok=True)
    directory = options.output.parent
    env = dict(os.environ)
    for key in (
        "PYIB_FRONTEND", "PYIB_NO_OPT", "PYIB_JIT_BITCODE", "PYIB_NO_BITCODE",
        "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_MODULE_OPT", "PYIB_CLANG_OPT",
        "PYIB_CLANG", "PYIB_PGO", "PYIB_GC_STRESS", "PYIB_EMIT_IR", "PYIB_SANITIZE",
    ):
        env.pop(key, None)
    env.update(PYIB_TIMINGS="1", PYIB_PYTHON=sys.executable)
    sources = workloads()
    samples = []
    rng = random.Random(0)
    for case, text in sources.items():
        script = directory / (case + ".py")
        script.write_text(text, encoding="utf-8")
        expected, _ = command([sys.executable, str(script)], env)
        for frontend in frontends:
            selected = {**env, "PYIB_FRONTEND": frontend}
            for mode in modes:
                for repeat in range(options.warmup + options.runs):
                    order = list(binaries)
                    rng.shuffle(order)
                    for label in order:
                        output = directory / f"{case}-{frontend}-{mode}-{label}"
                        args = ([str(binaries[label]), "--jit", str(script)] if mode == "jit"
                                else [str(binaries[label]), str(script), str(output)])
                        result, elapsed = command(args, selected)
                        actual = result if mode == "jit" else command([str(output)], selected)[0]
                        if actual.stdout != expected.stdout or (mode == "aot" and actual.stderr != expected.stderr):
                            raise RuntimeError(f"output mismatch: {args!r}\n{actual.stdout!r}\n{actual.stderr!r}")
                        records = [json.loads(line.removeprefix(b"pyib-timing "))
                                   for line in result.stderr.splitlines() if line.startswith(b"pyib-timing ")]
                        if repeat >= options.warmup:
                            samples.append(dict(case=case, frontend=frontend, mode=mode,
                                                binary=label, milliseconds=elapsed, records=records))
    summary = {}
    for case in sources:
        for frontend in frontends:
            for mode in modes:
                key = f"{case}/{frontend}/{mode}"
                summary[key] = {label: statistics.median(
                    s["milliseconds"] for s in samples
                    if (s["case"], s["frontend"], s["mode"], s["binary"]) == (case, frontend, mode, label)
                ) for label in binaries}
    data = dict(
        platform=platform.platform(), machine=platform.machine(), python=sys.version,
        runs=options.runs, warmup=options.warmup,
        sources={k: hashlib.sha256(v.encode()).hexdigest() for k, v in sources.items()},
        binaries={k: dict(path=str(p), sha256=hashlib.sha256(p.read_bytes()).hexdigest()) for k, p in binaries.items()},
        environment={k: env.get(k) for k in ("PYIB_PYTHON", "PYIB_TIMINGS", "SDKROOT")},
        samples=samples, median_ms=summary,
    )
    options.output.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(summary, indent=2))
    print(f"Results: {options.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
