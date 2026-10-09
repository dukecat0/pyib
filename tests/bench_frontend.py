#!/usr/bin/env python3
"""Seven interleaved fresh-process launches of unchanged dictionary-literal source.

This compares native parsing with the existing bytecode fallback on the same
release binary. Output and hashes are recorded; it does not time a wrapper.
"""
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import sys

import bench_jit as bench


def main():
    script = Path(__file__).resolve().parent / "source_dict_literals.py"
    env = dict(os.environ)
    for key in ("PYIB_FRONTEND", "PYIB_NO_OPT", "PYIB_JIT_BITCODE", "PYIB_NO_BITCODE",
                "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_MODULE_OPT"):
        env.pop(key, None)
    env["PYIB_TIMINGS"] = "1"
    expected, _ = bench.command([sys.executable, str(script)], env)
    modes = ["source-only", "bytecode"]
    samples = {m: [] for m in modes}
    rng = random.Random(0)
    pyib = bench.ROOT / "target/release/pyib"
    for repeat in range(8):
        order = modes.copy()
        rng.shuffle(order)
        for frontend in order:
            actual, wall = bench.command([str(pyib), "--jit", str(script)],
                                         {**env, "PYIB_FRONTEND": frontend})
            if actual.stdout != expected.stdout:
                raise RuntimeError((frontend, actual.stdout, actual.stderr))
            records = [json.loads(line.removeprefix(b"pyib-timing "))
                       for line in actual.stderr.splitlines() if line.startswith(b"pyib-timing ")]
            if repeat:
                samples[frontend].append({"wall": wall, "compiler_records": records})
    data = {
        "pyib_sha256": hashlib.sha256(pyib.read_bytes()).hexdigest(),
        "compiler_source_sha256": bench.compiler_source_hash(),
        "source_sha256": hashlib.sha256(script.read_bytes()).hexdigest(),
        "expected_stdout": expected.stdout.decode(), "runs": 7, "warmup": 1,
        "environment": {k: env.get(k) for k in ("LLVM_SYS_221_PREFIX", "PYIB_RT_CLANG", "PYIB_TIMINGS")},
        "samples": samples,
        "median_wall_ms": {m: statistics.median(s["wall"] for s in samples[m]) * 1000 for m in modes},
    }
    target = bench.ROOT / "tests/.bench_artifacts/architecture-review/dictionary-startup.json"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(json.dumps(data, indent=2) + "\n")
    print(data["median_wall_ms"])


if __name__ == "__main__":
    main()
