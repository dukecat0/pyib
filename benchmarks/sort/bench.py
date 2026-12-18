#!/usr/bin/env python3
"""Build and compare unmodified pyib sort against pinned native candidates.

WSL/Linux x86-64 with AVX2 + AVX-512F/DQ; Clang 22, C++17 and git required.
Examples (from repo root):
  python3.12 benchmarks/sort/bench.py --deps /path/to/deps --check-only
  python3.12 benchmarks/sort/bench.py --deps /path/to/deps --runs 7
  python3.12 benchmarks/sort/bench.py --deps /path/to/deps --sanitize --check-only

--fetch clones pinned dependencies into --deps if missing. No production sources
are patched. Results, exact build commands, compiler logs, hashes and samples are
stored in a private ignored tests/.bench_artifacts/sort/run-* directory.
"""
from __future__ import annotations
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import math
import os
from pathlib import Path
import random
import shutil
import statistics
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
PINS = {
    "x86-simd-sort": ("https://github.com/numpy/x86-simd-sort.git", "6e059b14975df2e3c74260ec905167a1be5a34ca"),
    "highway": ("https://github.com/google/highway.git", "59a0d2707f82c45fac7920d3d8a27fcd159a0581"),
    "powersort": ("https://github.com/sebawild/powersort.git", "1d078b6be9023e134c4f8f6de88e2406dc681e89"),
}
DISTRIBUTIONS = ("random_int", "random_float", "sorted", "reversed", "nearly_sorted",
                 "duplicates32", "all_equal", "organ_pipe", "skewed_runs")
EXPECTED_METHODS = ("pyib", "std_sort", "std_stable_sort", "powersort2", "powersort4_stages",
                    "xss_avx2", "xss_avx512", "vqsort", "hybrid_xss512",
                    "powersort4_numeric", "powersort2_half", "hybrid_vq_conservative")
EXPECTED_CHECKS = 15 * 30 * len(EXPECTED_METHODS)

def run(cmd, **kw):
    p = subprocess.run(list(map(str, cmd)), capture_output=True, text=True, timeout=240, **kw)
    if p.returncode:
        raise RuntimeError(f"command failed ({p.returncode}): {cmd}\n{p.stdout}\n{p.stderr}")
    return p

def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def snapshot():
    paths = sorted((ROOT / "runtime").rglob("*.c")) + sorted((ROOT / "runtime").rglob("*.h"))
    paths += [p for p in HERE.iterdir() if p.suffix in (".c", ".cpp", ".h", ".py")]
    return {str(p.relative_to(ROOT)): digest(p) for p in paths}

def dependencies(path, fetch):
    found = {}
    for name, (url, commit) in PINS.items():
        p = path / name
        if not p.is_dir():
            if not fetch:
                raise ValueError(f"missing {p}; use --fetch or clone the pinned dependencies")
            run(["git", "clone", "--depth", "1", url, p])
        head = run(["git", "-C", p, "rev-parse", "HEAD"]).stdout.strip()
        if commit and head != commit:
            if not fetch:
                raise ValueError(f"{name}: expected {commit}, found {head}")
            run(["git", "-C", p, "fetch", "--depth", "1", "origin", commit])
            run(["git", "-C", p, "checkout", "--detach", commit])
            head = run(["git", "-C", p, "rev-parse", "HEAD"]).stdout.strip()
        if run(["git", "-C", p, "status", "--porcelain"]).stdout.strip():
            raise ValueError(f"dependency has local modifications: {p}")
        found[name] = {"url": url, "commit": head}
    return found

def build(options, work, metadata):
    cc, cxx = options.cc, options.cxx
    flags = ["-O2", "-DNDEBUG", "-march=native", "-fno-lto", "-ffunction-sections", "-fdata-sections", "-pthread"]
    if options.sanitize:
        flags += ["-fsanitize=address,undefined", "-fno-sanitize-recover=all", "-fno-omit-frame-pointer", "-g"]
    includes = ["-I", ROOT / "runtime", "-I", ROOT / "runtime/core", "-I", ROOT / "runtime/numpy",
                "-I", ROOT / "runtime/capi", "-I", HERE, "-I", options.deps / "x86-simd-sort/src",
                "-I", options.deps / "highway", "-I", options.deps / "powersort/src"]
    sources = [(p, [], cc) for p in sorted((ROOT / "runtime").rglob("*.c"))]
    sources += [(HERE / "bridge.c", [], cc)]
    sources += [(HERE / "bench.cpp", [], cxx), (HERE / "powersort.cpp", [], cxx), (HERE / "vq.cpp", [], cxx)]
    sources += [(HERE / "simd.cpp", ["-DSORT_XSS_NAME=sort_xss_avx2", "-march=x86-64-v3", "-mtune=znver5"], cxx),
                (HERE / "simd.cpp", ["-DSORT_XSS_NAME=sort_xss_avx512"], cxx),
                (options.deps / "highway/hwy/abort.cc", [], cxx)]
    jobs = []
    for i, (source, extra, compiler) in enumerate(sources):
        obj = work / f"{i:02d}-{source.stem}.o"
        cmd = [compiler, *flags, *includes, *extra]
        if compiler == cxx:
            cmd += ["-std=c++17", "-Wno-deprecated-declarations"]
        cmd += ["-c", source, "-o", obj]
        jobs.append((cmd, obj))
    def compile_job(job):
        cmd, obj = job
        p = run(cmd)
        obj.with_suffix(".log").write_text(p.stdout + p.stderr)
    metadata["compile_commands"] = [[str(x) for x in cmd] for cmd, _ in jobs]
    with ThreadPoolExecutor(max_workers=options.jobs) as pool:
        list(pool.map(compile_job, jobs))
    binary = work / "bench"
    cmd = [cxx, *flags, *[obj for _, obj in jobs], "-Wl,--gc-sections", "-lm", "-ldl", "-o", binary]
    p = run(cmd)
    (work / "link.log").write_text(p.stdout + p.stderr)
    metadata["link_command"] = list(map(str, cmd))
    return binary

def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--deps", type=Path, required=True)
    parser.add_argument("--fetch", action="store_true")
    parser.add_argument("--cc", default="clang-22")
    parser.add_argument("--cxx", default="clang++-22")
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--runs", type=int, default=7)
    parser.add_argument("--target-ms", type=float, default=15)
    parser.add_argument("--sizes", default="32,256,4096,100000,1000000")
    parser.add_argument("--distributions", default=",".join(DISTRIBUTIONS))
    parser.add_argument("--cpu", type=int, default=2)
    parser.add_argument("--check-only", action="store_true")
    parser.add_argument("--sanitize", action="store_true")
    parser.add_argument("--binary", type=Path, help="reuse an existing benchmark executable")
    options = parser.parse_args()
    options.deps = options.deps.resolve()
    if not (1 <= options.runs <= 30 and 1 <= options.target_ms <= 200):
        parser.error("invalid runs or target-ms")
    if options.sanitize and not options.check_only:
        parser.error("sanitized binaries are correctness-only, never timed")
    try:
        sizes = list(dict.fromkeys(map(int, options.sizes.split(","))))
    except ValueError:
        parser.error("--sizes must be comma-separated integers")
    distributions = list(dict.fromkeys(options.distributions.split(",")))
    if any(n < 1 or n > 10000000 for n in sizes):
        parser.error("timed sizes must be between 1 and 10000000")
    if any(d not in (*DISTRIBUTIONS, "strings", "mixed_numeric") for d in distributions):
        parser.error("unknown distribution")
    if options.jobs < 1:
        parser.error("--jobs must be positive")
    work_root = ROOT / "tests/.bench_artifacts/sort"
    work_root.mkdir(parents=True, exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix="run-", dir=work_root))
    output = work / "results.json"
    data = {"schema": 1, "status": "in_progress", "options": {k: str(v) if isinstance(v, Path) else v for k, v in vars(options).items()},
            "source_hashes_before": snapshot(), "cases": [],
            "measurement": "Single thread, full list-sort adapter. Eligibility/adaptivity scans and allocations included; input reset, generation and exact validation excluded. No LTO. One warmup and randomized algorithm order each round. Affinity pinned in WSL; clocks not locked.",
            "limitations": "Numeric specializations only; strings/mixed tags/NaNs/negative zero fall back to pyib. No key= or custom-object replacement is implemented. NaN fallback is compared bitwise to existing pyib, not claimed to match CPython's unordered choices."}
    try:
        data["dependencies"] = dependencies(options.deps, options.fetch)
        data["cc_version"] = run([options.cc, "--version"]).stdout
        data["cxx_version"] = run([options.cxx, "--version"]).stdout
        data["machine"] = run(["lscpu"]).stdout
        data["repository"] = {
            "head": run(["git", "-C", ROOT, "rev-parse", "HEAD"]).stdout.strip(),
            "status_before": run(["git", "-C", ROOT, "status", "--porcelain"]).stdout,
        }
        affinity = getattr(os, "sched_getaffinity", None)
        if affinity is None:
            raise ValueError("run this benchmark in Linux/WSL, not native Windows")
        if options.cpu not in affinity(0):
            raise ValueError("requested CPU is outside current affinity mask")
        if options.binary:
            binary = options.binary.resolve()
            build_manifest = binary.parent / "results.json"
            original = json.loads(build_manifest.read_text())
            if original["status"] != "complete" or original["binary_hash_before"] != digest(binary):
                raise ValueError("reused binary does not match a completed build manifest")
            if original["options"]["sanitize"] and not options.check_only:
                raise ValueError("refusing to time a sanitized binary")
            for name, checksum in data["source_hashes_before"].items():
                if Path(name).suffix in (".c", ".cpp", ".h") and original["source_hashes_before"].get(name) != checksum:
                    raise ValueError(f"reused binary has stale compiled input: {name}")
            if original["dependencies"] != data["dependencies"]:
                raise ValueError("reused binary dependencies differ from the current pins")
            data["reused_build_manifest"] = str(build_manifest)
            for key in ("compile_commands", "link_command"):
                if key in original:
                    data[key] = original[key]
        else:
            binary = build(options, work, data)
        data["binary"] = str(binary)
        data["binary_hash_before"] = digest(binary)
        command = ["taskset", "-c", str(options.cpu), binary]
        env = dict(os.environ, ASAN_OPTIONS="detect_leaks=0")
        data["info"] = json.loads(run([*command, "--info"], env=env).stdout)
        data["correctness"] = json.loads(run([*command, "--check"], env=env).stdout)
        if set(data["info"]["methods"]) != set(EXPECTED_METHODS) or len(data["info"]["methods"]) != len(EXPECTED_METHODS):
            raise RuntimeError("executable does not expose the full expected method set")
        if data["correctness"] != {"status": "pass", "exact_sort_checks": EXPECTED_CHECKS,
                                   "powersort_record_stability": True}:
            raise RuntimeError("executable failed the full expected correctness protocol")
        print("Correctness:", data["correctness"], "target:", data["info"], flush=True)
        if not options.check_only:
            plan = [(n, dist) for n in sizes for dist in distributions]
            # Fallback controls are needed to price guarded-adapter overhead.
            plan += [(n, dist) for n in sizes if 256 <= n <= 100000 for dist in ("strings", "mixed_numeric")
                     if dist not in distributions]
            random.Random(0x50a7).shuffle(plan)
            data["planned_cases"] = len(plan)
            for n, dist in plan:
                p = run([*command, str(n), dist, str(options.runs), str(options.target_ms)], env=env)
                if p.stderr:
                    raise RuntimeError(f"unexpected benchmark stderr: {p.stderr}")
                row = json.loads(p.stdout)
                if (row["n"], row["distribution"]) != (n, dist) or not row["exact_validation"]:
                    raise RuntimeError("case protocol mismatch")
                if set(row["samples"]) != set(data["info"]["methods"]):
                    raise RuntimeError("method coverage mismatch")
                for name, samples in row["samples"].items():
                    if len(samples) != options.runs or not all(math.isfinite(v) and v > 0 for v in samples):
                        raise RuntimeError(f"invalid samples: {name}")
                row["median_ns"] = {name: statistics.median(samples) for name, samples in row["samples"].items()}
                base = row["median_ns"]["pyib"]
                row["speedup"] = {name: base / value for name, value in row["median_ns"].items()}
                data["cases"].append(row)
                output.write_text(json.dumps(data, indent=2) + "\n")
                winner = min(row["median_ns"], key=row["median_ns"].get)
                print(f"{n:>8} {dist:>15}: pyib={base/1000:10.3f} us; best={winner:>22} {row['speedup'][winner]:6.2f}x; conservative={row['speedup']['hybrid_vq_conservative']:6.2f}x", flush=True)
            if len(data["cases"]) != data["planned_cases"]:
                raise RuntimeError("incomplete case coverage")
        data["source_hashes_after"] = snapshot()
        data["binary_hash_after"] = digest(binary)
        data["dependencies_after"] = dependencies(options.deps, False)
        if data["dependencies_after"] != data["dependencies"]:
            raise RuntimeError("dependencies changed during the benchmark")
        data["repository"]["status_after"] = run(["git", "-C", ROOT, "status", "--porcelain"]).stdout
        if data["source_hashes_before"] != data["source_hashes_after"] or data["binary_hash_before"] != data["binary_hash_after"]:
            raise RuntimeError("sources or binary changed during the benchmark")
        data["status"] = "complete"
    except Exception as exc:
        data.update(status="failed", error=str(exc))
        print(str(exc), flush=True)
    finally:
        output.write_text(json.dumps(data, indent=2) + "\n")
    print("Artifacts:", output, flush=True)
    return 0 if data["status"] == "complete" else 1

if __name__ == "__main__":
    raise SystemExit(main())
