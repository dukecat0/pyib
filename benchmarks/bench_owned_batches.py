#!/usr/bin/env python3
"""Compiled Python immediate joins: ordinary lists vs owned C/Goose byte batches.

All variants use the same release compiler and source-only frontend. Builds and
CPython byte-for-byte oracles finish before seeded interleaved fresh processes.
Operation time covers comprehension construction and joining; process wall/RSS
also cover startup, Goose initialization, full-result printing and teardown.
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

ROOT = Path(__file__).resolve().parent.parent
MARKER = b"PYIB_RSS_RESULT "


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def stats(values):
    return {"median": statistics.median(values), "min": min(values), "max": max(values)}


def write_json(path, value):
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(value, indent=2) + "\n")
    temporary.replace(path)


def program(elements, repeats, unicode):
    body = "f'é🙂item{i:012d}'" if unicode else "f'item{i:012d}'"
    return f"""import time
def make():
    total = 0
    start = time.perf_counter()
    for repeat in range({repeats}):
        result = '|'.join([{body} for i in range({elements})])
        total += len(result)
    elapsed = time.perf_counter() - start
    print(elapsed)
    print(total)
    print(result)
make()
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=int, default=11)
    parser.add_argument("--warmup", type=int, default=2)
    parser.add_argument("--elements", type=int, default=200000)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument(
        "--output",
        type=Path,
        default=ROOT / "tests/.bench_artifacts/owned-batches.json",
    )
    args = parser.parse_args()
    if args.runs < 3 or args.warmup < 0 or not 1 <= args.elements <= 2000000:
        parser.error("require runs >= 3, warmup >= 0 and 1..2000000 elements")
    library = Path(os.environ["PYIB_GOOSE_BATCH_LIBRARY"]).resolve()
    args.pyib = args.pyib.resolve()
    args.output = args.output.resolve()
    build = args.output.parent / "owned-batches-build"
    build.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    # Keep the same optimization/GC policy in every variant.
    for key in (
        "PYIB_TIMINGS",
        "PYIB_EMIT_IR",
        "PYIB_NO_OPT",
        "PYIB_DISABLE_NEW_OPTIMIZATIONS",
        "PYIB_GC_STRESS",
        "PYIB_NO_BITCODE",
        "PYIB_JIT_BITCODE",
        "PYIB_SANITIZE",
    ):
        env.pop(key, None)
    env["PYIB_FRONTEND"] = "source-only"
    commands = []

    def run(command, *, backend="off", timeout=120):
        command = list(map(str, command))
        commands.append({"argv": command, "PYIB_OWNED_BATCHES": backend})
        result = subprocess.run(
            command,
            env={**env, "PYIB_OWNED_BATCHES": backend},
            capture_output=True,
            timeout=timeout,
        )
        if result.returncode:
            raise RuntimeError(
                f"{command}: {result.returncode}\n{result.stderr.decode(errors='replace')}"
            )
        return result

    sources = [
        ROOT / "benchmarks/bench_owned_batches.py",
        ROOT / "build.rs",
        ROOT / "Cargo.lock",
    ]
    sources += sorted((ROOT / "runtime").glob("*.c"))
    sources += sorted((ROOT / "runtime").glob("*.h"))
    sources += sorted((ROOT / "runtime/goose").glob("*"))
    sources += sorted((ROOT / "src").rglob("*.rs"))
    sources += [ROOT / "benchmarks/goose_memory/rss_limit.c"]
    inputs = {str(p): sha(p) for p in sources}
    frozen = {str(args.pyib): sha(args.pyib), str(library): sha(library)}
    monitor = build / "rss_limit"
    run(["clang", "-O2", "-Wall", "-Wextra", "-Werror", sources[-1], "-o", monitor])
    frozen[str(monitor)] = sha(monitor)
    cases = {
        "ascii": (args.elements, 1, False),
        "unicode": (max(1, args.elements // 2), 1, True),
        "small_repeated": (16, 10000, False),
    }
    expected, binaries, programs = {}, {}, {}
    for name, config in cases.items():
        path = build / f"{name}.py"
        path.write_text(program(*config))
        programs[name] = path.read_text()
        inputs[str(path)] = sha(path)
        oracle = run([sys.executable, path]).stdout.split(b"\n", 1)[1]
        expected[name] = oracle
        for backend in ("off", "c", "goose"):
            binary = build / f"{name}-{backend}"
            run([args.pyib, path, binary], backend=backend)
            result = run([binary])
            if result.stderr or result.stdout.split(b"\n", 1)[1] != oracle:
                raise RuntimeError(
                    f"CPython output mismatch: {name}/{backend}: {result.stderr!r}"
                )
            binaries[name, backend] = binary
            frozen[str(binary)] = sha(binary)
    print("All builds and full-output CPython checks complete; measuring.", flush=True)
    samples = []
    rng = random.Random(27027)
    for iteration in range(args.warmup + args.runs):
        order = list(binaries)
        rng.shuffle(order)
        for name, backend in order:
            result = run([monitor, 1048576, 60, binaries[name, backend]], timeout=70)
            if not result.stderr.startswith(MARKER):
                raise RuntimeError(result.stderr.decode(errors="replace"))
            metrics = json.loads(result.stderr[len(MARKER) :])
            elapsed, output = result.stdout.split(b"\n", 1)
            if metrics["status"] != "ok" or metrics["exit_code"] or metrics["signal"]:
                raise RuntimeError(metrics)
            if output != expected[name]:
                raise RuntimeError(
                    f"Output mismatch during measurement: {name}/{backend}"
                )
            samples.append(
                {
                    "case": name,
                    "backend": backend,
                    "iteration": iteration,
                    "warmup": iteration < args.warmup,
                    "operation_ms": float(elapsed) * 1000,
                    **metrics,
                }
            )
        write_json(args.output.with_suffix(".samples.json"), samples)
        print(f"Completed round {iteration + 1}/{args.warmup + args.runs}", flush=True)
    if any(sha(Path(p)) != digest for p, digest in {**inputs, **frozen}.items()):
        raise RuntimeError(
            "A source, compiler, plugin or executable changed during the experiment"
        )
    results = {}
    for name in cases:
        results[name] = {}
        for backend in ("off", "c", "goose"):
            rows = [
                s
                for s in samples
                if s["case"] == name and s["backend"] == backend and not s["warmup"]
            ]
            results[name][backend] = {
                "operation_ms": stats([r["operation_ms"] for r in rows]),
                "wall_ms": stats([r["wall_ms"] for r in rows]),
                "peak_rss_mib": stats([r["peak_rss_kib"] / 1024 for r in rows]),
            }
            medians = results[name][backend]
            print(
                f"{name:16} {backend:5} join {medians['operation_ms']['median']:8.3f} ms, "
                f"wall {medians['wall_ms']['median']:8.3f} ms, RSS {medians['peak_rss_mib']['median']:6.2f} MiB"
            )
    cpu = next(
        (
            line.split(":", 1)[1].strip()
            for line in Path("/proc/cpuinfo").read_text().splitlines()
            if line.startswith("model name")
        ),
        None,
    )
    report = {
        "methodology": __doc__,
        "platform": platform.platform(),
        "cpu": cpu,
        "python": platform.python_version(),
        "clang": run(["clang", "--version"]).stdout.decode(),
        "goose_revision": run(
            ["git", "-C", library.parent.parent / "goose", "rev-parse", "HEAD"]
        )
        .stdout.decode()
        .strip(),
        "git_head": run(["git", "rev-parse", "HEAD"]).stdout.decode().strip(),
        "source_sha256": inputs,
        "binary_sha256": frozen,
        "programs": programs,
        "commands": commands,
        "config": {**vars(args), "output": str(args.output), "pyib": str(args.pyib)},
        "expected_output_sha256": {
            k: hashlib.sha256(v).hexdigest() for k, v in expected.items()
        },
        "results": results,
        "samples": samples,
    }
    write_json(args.output, report)
    print(f"Report: {args.output}", flush=True)


if __name__ == "__main__":
    main()
