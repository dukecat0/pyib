#!/usr/bin/env python3
"""Measure JIT launch overhead separately from program execution.

Each sample is a fresh process. A timer around the Python program measures
execution; wall time also includes loading, compilation and shutdown. Runtime
bitcode/archive caches are warmed, but no generated program code is cached.
Commands are shuffled within each repetition and their output is checked
against CPython before a timing is accepted.

The optional codon mode times a release executable, excluding its build time
just as aot does. Build times are saved separately. With Codon selected, the
floating-point workload prints exact integer chunks of its final value to
avoid comparing different default float formatting conventions.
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

from bench_compare import find_codon, link_codon_runtime

ROOT = Path(__file__).resolve().parent.parent
WORKLOADS = (
    "function", "benchmark_float", "benchmark_dict", "benchmark_alloc",
    "benchmark_strings", "benchmark_objects", "benchmark_generators",
    "benchmark_dataset",
    "benchmark_numpy_matmul",
)
MODES = {
    "cpython": {},
    "aot": {},
    "aot-no-blas": {"PYIB_NUMPY_BACKEND": "native"},
    "codon": {},
    "jit": {},
    "jit-no-blas": {"PYIB_NUMPY_BACKEND": "native"},
    "jit-bitcode-no-blas": {"PYIB_JIT_BITCODE": "1", "PYIB_NUMPY_BACKEND": "native"},
    "jit-generic": {"PYIB_DISABLE_NEW_OPTIMIZATIONS": "1"},
    "jit-archive": {"PYIB_NO_BITCODE": "1"},
    "jit-bitcode": {"PYIB_JIT_BITCODE": "1"},
    "jit-o2": {"PYIB_MODULE_OPT": "2"},
    "jit-bitcode-o2": {"PYIB_JIT_BITCODE": "1", "PYIB_MODULE_OPT": "2"},
}
MARKER = b"_PYIB_BENCH_SECONDS_ "


def compiler_source_hash():
    """Include unstaged and new source files, since HEAD alone is insufficient."""
    digest = hashlib.sha256()
    paths = [ROOT / name for name in ("Cargo.toml", "Cargo.lock", "build.rs")]
    paths += [p for folder in ("src", "runtime") for p in (ROOT / folder).rglob("*") if p.is_file()]
    for path in sorted(paths):
        digest.update(str(path.relative_to(ROOT)).replace("\\", "/").encode())
        digest.update(b"\0")
        digest.update(path.read_bytes())
        digest.update(b"\0")
    return digest.hexdigest()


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
    measured = {"wall": wall, "execution": execution, "overhead": wall - execution}
    records = [json.loads(line.removeprefix(b"pyib-timing ")) for line in result.stderr.splitlines() if line.startswith(b"pyib-timing ")]
    if records:
        measured["compiler_records"] = records
    return output, measured


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--compare-pyib", type=Path, help="interleave JIT samples from a preserved baseline binary")
    parser.add_argument("--runs", type=int, default=7)
    parser.add_argument("--warmup", type=int, default=1)
    parser.add_argument("--filter", default="")
    parser.add_argument("--all-benchmarks", action="store_true", help="include every benchmark_*.py and fib")
    parser.add_argument("--unmodified", action="store_true", help="measure complete launch of unchanged sources; no execution timer wrapper")
    parser.add_argument("--compiler-timings", action="store_true", help="save opt-in compiler phase records from stderr alongside each sample")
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
    codon = find_codon() if "codon" in modes else None
    if "codon" in modes and codon is None:
        parser.error("Codon not found ($CODON, ~/.codon/bin/codon, PATH)")
    directory = ROOT / "tests/.bench_artifacts/jit"
    directory.mkdir(parents=True, exist_ok=True)
    if codon is not None:
        link_codon_runtime(codon, directory)
    env = dict(os.environ)
    for name in (
        "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_MODULE_OPT", "PYIB_NO_OPT",
        "PYIB_PGO", "PYIB_GC_STRESS", "PYIB_EMIT_IR", "PYIB_FRONTEND", "PYIB_CLANG_OPT",
        "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_TIMINGS",
    ):
        env.pop(name, None)
    rng = random.Random(0)
    if options.compiler_timings:
        env["PYIB_TIMINGS"] = "1"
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
        "compiler_source_sha256": compiler_source_hash(),
        "modes": modes, "environment_overrides": mode_envs,
        "compiler_environment": {k: env.get(k) for k in ("LLVM_SYS_221_PREFIX", "PYIB_RT_CLANG", "PYIB_MODULE_OPT", "PYIB_CLANG_OPT", "PYIB_NO_OPT", "PYIB_TIMINGS", "PYIB_NUMPY_BACKEND", "PYIB_BLAS_LIBRARY", "OPENBLAS_NUM_THREADS", "OPENBLAS_DEFAULT_NUM_THREADS", "OMP_NUM_THREADS")},
        "git_commit": command(["git", "rev-parse", "HEAD"], env)[0].stdout.decode().strip(),
        "measured_at_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }
    if codon is not None:
        results["codon"] = str(codon)
        results["codon_version"] = command([str(codon), "--version"], env)[0].stdout.decode().strip()
    if baseline is not None:
        results["compare_pyib"] = str(baseline)
        results["compare_pyib_sha256"] = hashlib.sha256(baseline.read_bytes()).hexdigest()
    print("program / mode                  wall ms     execution ms    overhead ms", flush=True)
    workloads = WORKLOADS if not options.all_benchmarks else (
        "function", "fib", *(p.stem for p in sorted((ROOT / "tests").glob("benchmark_*.py")))
    )
    workloads = [name for name in workloads if options.filter in name]
    if not workloads:
        parser.error("filter selected zero workloads")
    results["unmodified_source"] = options.unmodified
    for name in workloads:
        if options.filter not in name:
            continue
        original = (ROOT / "tests" / f"{name}.py").read_text(encoding="utf-8")
        source_sha256 = hashlib.sha256(original.encode()).hexdigest()
        # Codon's default float repr has fewer digits. Keep the numerical loop
        # identical and check integer chunks, each within pyib's int() range.
        # At this result's magnitude double precision resolves 1/64, so the
        # fractional chunk scaled by 128 preserves every significant bit.
        integer_checksum = codon is not None and name == "benchmark_float"
        if integer_checksum:
            original = original.replace("print(total)", "print(int(-total // 1000000000), int(-total % 1000000000), int((-total % 1) * 128))")
        script = ROOT / "tests" / f"{name}.py" if options.unmodified else directory / f"{name}_timed.py"
        if options.unmodified and integer_checksum:
            parser.error("unmodified sources cannot use the Codon float checksum rewrite")
        if not options.unmodified:
            script.write_text(
                "import time as _pyib_bench_clock\n_pyib_bench_started = _pyib_bench_clock.time()\n"
                + original + '\nprint("_PYIB_BENCH_SECONDS_", _pyib_bench_clock.time() - _pyib_bench_started)\n',
                encoding="utf-8",
            )
        def measure(args, mode_env, expected):
            if not options.unmodified:
                return sample(args, mode_env, expected)
            result, wall = command(args, mode_env)
            if expected is not None and result.stdout != expected:
                raise RuntimeError(f"incorrect output from {args!r}: {result.stdout!r}")
            measured = {"wall": wall}
            records = [json.loads(line.removeprefix(b"pyib-timing ")) for line in result.stderr.splitlines() if line.startswith(b"pyib-timing ")]
            if records:
                measured["compiler_records"] = records
            return result.stdout, measured
        expected, _ = measure([sys.executable, str(script)], env, None)
        binary = directory / f"{name}_aot"
        builds = {}
        if any(mode.startswith("aot") for mode in modes):
            _, builds["aot"] = command([str(pyib), str(script), str(binary)], env)
        codon_binary = directory / f"{name}_codon"
        if codon is not None:
            _, builds["codon"] = command([str(codon), "build", "-release", "-o", str(codon_binary), str(script)], env)
        commands = {
            mode: ([sys.executable, str(script)] if mode == "cpython" else
                   [str(binary)] if mode.startswith("aot") else
                   [str(codon_binary)] if mode == "codon" else
                   [str(baseline if mode.startswith("before-") else pyib), "--jit", str(script)])
            for mode in modes
        }
        samples = {mode: [] for mode in modes}
        for repetition in range(options.warmup + options.runs):
            order = modes.copy()
            rng.shuffle(order)
            for mode in order:
                _, measured = measure(commands[mode], {**env, **mode_envs[mode]}, expected)
                if repetition >= options.warmup:
                    samples[mode].append(measured)
        summary = {}
        for mode in modes:
            medians = {key: statistics.median(s[key] for s in samples[mode])
                       for key, value in samples[mode][0].items() if isinstance(value, (int, float))}
            summary[mode] = {"median": medians, "samples": samples[mode]}
            if options.unmodified:
                print(f"{name + ' / ' + mode:<31} {medians['wall'] * 1000:9.3f}              n/a            n/a", flush=True)
            else:
                print(f"{name + ' / ' + mode:<31} {medians['wall'] * 1000:9.3f} {medians['execution'] * 1000:16.3f} {medians['overhead'] * 1000:14.3f}", flush=True)
        results["programs"][name] = summary
        results.setdefault("workloads", {})[name] = {
            "source_sha256": source_sha256, "integer_checksum": integer_checksum,
            "expected_stdout": expected.decode(), "build_seconds": builds,
        }
        options.output.parent.mkdir(parents=True, exist_ok=True)
        options.output.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    print(f"Saved {options.output}")


if __name__ == "__main__":
    main()
