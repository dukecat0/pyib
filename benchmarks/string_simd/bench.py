#!/usr/bin/env python3
"""Paired C-runtime string kernels, without rebuilding pyib (stdlib only).

Preserve runtime/strings.c BEFORE production edits, then on macOS, for example:
  python3 benchmarks/string_simd/bench.py --before-source /path/strings-before.c \
      --cc /opt/homebrew/opt/llvm@22/bin/clang-22 --arch x86_64 --runs 3

--list-cases lists the compact workload set; --cases accepts comma-separated
case IDs/globs. --build-only compiles private benchmark executables and reads
--info without running kernels. --validate-only additionally checks full outputs
against CPython, still without measuring anything. All artifacts go into a new,
ignored directory under tests/.bench_artifacts/string_simd; no shared builds.

Normal runs validate all inputs, calibrate each binary to ~40 ms batches, then
interleave seeded warmups and raw fresh-process samples. Startup/setup/validation
are excluded; mapping allocation, observation and release are INCLUDED. Medians
are ns/call (not process wall times). Runtime calls are indirect and volatile,
inputs vary, and LTO is disabled. x86 builds explicitly target SSE2, not AVX2.
Rosetta results are NOT native Intel/AMD evidence. No performance assertions.
"""
from __future__ import annotations

import argparse
import fnmatch
import hashlib
import json
import math
import os
from pathlib import Path
import platform
import random
import shlex
import shutil
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
ARTIFACTS = ROOT / "tests/.bench_artifacts/string_simd"
HARNESS = ROOT / "benchmarks/string_simd/bench.c"
OPERATIONS = ("isascii", "isalpha", "isdigit", "isspace", "isprintable",
              "islower", "isupper", "istitle", "upper", "lower")
PATTERNS = {
    "isascii": "aZ09 _bY!xQ", "isalpha": "aZbYxQ", "isdigit": "0192837465",
    "isspace": "\t\n\v\f\r \x1c\x1d\x1e\x1f", "isprintable": "aZ09 _bY!xQ",
    "upper": "aZ09 _bY!xQ", "lower": "aZ09 _bY!xQ",
    "islower": "az09 _by!xq", "isupper": "AZ09 _BY!XQ", "istitle": "Abc Def ",
}
SUFFIXES = {
    "isascii": "é", "isalpha": "é", "isdigit": "٩", "isspace": "\u3000",
    "isprintable": "é", "upper": "ß", "lower": "Σ",
    "islower": "é", "isupper": "É", "istitle": "é",
}
INPUTS = 8
MAX_BATCH = 1_000_000_000


def cases():
    # Full scans at useful working-set sizes, plus a small boundary/control set.
    # Do not multiply every size by every distribution/Unicode position.
    result = [(op, n, "ascii") for op in OPERATIONS for n in (64, 1024, 65536)]
    result += [(op, n, "ascii") for op in ("upper", "lower") for n in (8, 15, 16, 17)]
    result += [(op, n, "ascii") for op in ("islower", "isupper", "istitle")
               for n in (8, 15, 16, 17, 31, 32, 33)]
    result += [("isascii", 8, "ascii"), ("isalpha", 15, "ascii"),
               ("isdigit", 16, "ascii"), ("isspace", 17, "ascii"),
               ("isprintable", 16, "ascii")]
    result += [(op, 1024, "late-unicode") for op in OPERATIONS]
    return result


def case_id(case):
    return "/".join(map(str, case))


def select_cases(patterns):
    available = cases()
    if not patterns:
        return available
    selected = []
    for pattern in patterns.split(","):
        matches = [case for case in available if fnmatch.fnmatchcase(case_id(case), pattern)]
        if not matches:
            raise ValueError(f"case pattern matched nothing: {pattern!r}; use --list-cases")
        selected.extend(matches)
    return list(dict.fromkeys(selected))


def oracle(case):
    """Actual CPython str methods, not a reimplementation of their semantics."""
    op, length, profile = case
    prefix = length - (profile == "late-unicode")
    pattern = PATTERNS[op]
    results = []
    for variant in range(INPUTS):
        # Title-case inputs must begin at a word boundary. All eight variants
        # remain distinct by changing the initial uppercase letter instead.
        offset = 0 if op == "istitle" else variant
        text = (pattern * ((prefix + offset) // len(pattern) + 1))[offset:offset + prefix]
        if op == "istitle":
            text = chr(ord("A") + variant) + text[1:]
        if profile == "late-unicode":
            text += SUFFIXES[op]
        output = getattr(text, op)()
        if isinstance(output, str):
            value = output.encode("utf-8")
            token = len(value) * 131 + value[0] * 17 + value[len(value) // 2] * 5 + value[-1]
            result: dict[str, object] = {"index": variant, "output_hex": value.hex(), "token": token}
        else:
            result = {"index": variant, "result": int(output), "token": int(output)}
        result["input_sha256"] = hashlib.sha256(text.encode("utf-8")).hexdigest()
        result["input_bytes"] = len(text.encode("utf-8"))
        results.append(result)
    return results


def expected_checksum(expected, batch, seed):
    # Low three LCG bits have period eight. Compute exact checksums in O(8),
    # even for huge batches; C still performs every indirect kernel call.
    state = seed
    cycle = []
    for _ in range(INPUTS):
        state = (state * 1664525 + 1013904223) & 0xFFFFFFFF
        index = state & (INPUTS - 1)
        cycle.append(expected[index]["token"] + index)
    cycles, remainder = divmod(batch, INPUTS)
    return (sum(cycle) * cycles + sum(cycle[:remainder])) & 0xFFFFFFFFFFFFFFFF


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def snapshot(paths):
    return {str(path): sha256(path) for path in sorted(set(paths))}


def unchanged(before, after, what):
    if before != after:
        changed = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        raise RuntimeError(f"{what} changed during benchmark: {changed}")


def command(argv, *, input_text=None):
    start = time.perf_counter()
    result = subprocess.run(list(map(str, argv)), input=input_text, cwd=ROOT,
                            capture_output=True, text=True, timeout=180)
    wall = time.perf_counter() - start
    if result.returncode:
        raise RuntimeError(f"command failed ({result.returncode}): {shlex.join(list(map(str, argv)))}"
                           f"\n{result.stdout}\n{result.stderr}")
    return result, wall


def read_json(argv):
    result, wall = command(argv)
    if result.stderr:
        raise RuntimeError(f"unexpected stderr: {argv!r}\n{result.stderr}")
    try:
        return json.loads(result.stdout), wall
    except (ValueError, TypeError) as exc:
        raise RuntimeError(f"invalid JSON from {argv!r}: {result.stdout!r}") from exc


def compiler_config(options):
    cc = shlex.split(options.cc)
    if not cc:
        raise ValueError("--cc cannot be empty")
    executable = shutil.which(cc[0])
    if executable is None:
        raise ValueError(f"compiler not found: {cc[0]}")
    cc[0] = str(Path(executable).resolve())
    flags = ["-O2", "-fno-lto", "-ffunction-sections", "-fdata-sections"]
    sdk = None
    if sys.platform == "darwin":
        sdk_result, _ = command(["xcrun", "--sdk", "macosx", "--show-sdk-path"])
        sdk = sdk_result.stdout.strip()
        flags += ["-isysroot", sdk]
        if options.arch:
            flags += ["-arch", options.arch]
    elif options.arch:
        raise ValueError("--arch is macOS-only; elsewhere the compiler chooses the host target")
    macros, _ = command([*cc, *flags, "-dM", "-E", "-x", "c", "-"], input_text="")
    if "#define __x86_64__ " in macros.stdout:
        flags += ["-march=x86-64", "-mtune=generic", "-msse2", "-mno-avx", "-mno-avx2"]
        macros, _ = command([*cc, *flags, "-dM", "-E", "-x", "c", "-"], input_text="")
    link_flags = ["-Wl,-dead_strip" if sys.platform == "darwin" else "-Wl,--gc-sections", "-lm"]
    version, _ = command([*cc, "--version"])
    return cc, flags, link_flags, {
        "command": cc, "version": version.stdout + version.stderr,
        "compile_flags": flags, "link_flags": link_flags, "macos_sdk": sdk,
        "target_predefines": macros.stdout,
        "environment_note": "CC honored; CFLAGS/CPPFLAGS/LDFLAGS deliberately not consumed",
        "lto": False,
    }


def execution_label(info):
    target = info["preprocessor_target"]
    if info["apple"] and info["proc_translated"] == 1:
        return f"{target} / Rosetta translation; NOT native Intel/AMD measurements"
    if info["apple"] and info["proc_translated"] is None:
        return f"{target}; sysctl.proc_translated unavailable; native CPU vendor NOT inferred"
    if not info["apple"]:
        return f"{target}; translation status unavailable on this OS; native CPU vendor NOT inferred"
    return f"{target}; native process, CPU vendor NOT inferred"


def invocation(binary, case, batch, seed, validate=False):
    op, length, profile = case
    return [str(binary), op, str(length), profile, str(batch), str(seed), "v1",
            *(["--validate"] if validate else [])]


def validate(binary, case, expected):
    result, _ = read_json(invocation(binary, case, 1, 0, validate=True))
    wanted = [{k: v for k, v in row.items() if k not in ("input_sha256", "input_bytes")}
              for row in expected]
    if result != {"mode": "validate", "variants": wanted}:
        raise RuntimeError(f"CPython full-output pilot mismatch: {binary}: {case_id(case)}")
    # Keep compact cryptographic output evidence, not megabytes of hex strings.
    checked = []
    for row in expected:
        entry = {k: v for k, v in row.items() if k != "output_hex"}
        if "output_hex" in row:
            output = bytes.fromhex(row["output_hex"])
            entry.update(output_bytes=len(output), output_sha256=hashlib.sha256(output).hexdigest())
        checked.append(entry)
    return {"case": case_id(case), "binary": str(binary), "cp_python_match": True,
            "full_outputs_compared": True, "variants": checked}


def measured(binary, case, expected, batch, seed):
    result, wall = read_json(invocation(binary, case, batch, seed))
    if (result.get("mode"), result.get("batch"), result.get("seed")) != ("sample", batch, seed):
        raise RuntimeError(f"sample protocol mismatch: {result!r}")
    seconds = result.get("seconds")
    if (not isinstance(seconds, (int, float)) or isinstance(seconds, bool)
            or not math.isfinite(seconds) or seconds <= 0):
        raise RuntimeError(f"zero/nonfinite kernel time: {result!r}")
    wanted = expected_checksum(expected, batch, seed)
    if result.get("checksum") != wanted:
        raise RuntimeError(f"CPython checksum mismatch: {case_id(case)}: {result!r} != {wanted}")
    return {**result, "case": case_id(case), "wall_seconds": wall,
            "ns_per_call": seconds * 1e9 / batch, "expected_checksum": wanted}


def calibrate(binaries, case, expected, options, rng, records):
    batches = {label: 128 for label in binaries}
    pending = set(binaries)
    target = options.target_ms / 1000
    for attempt in range(12):
        order = [label for label in binaries if label in pending]
        rng.shuffle(order)
        for label in order:
            sample = measured(binaries[label], case, expected, batches[label], rng.getrandbits(32))
            records.append({**sample, "binary": label, "attempt": attempt})
            if target / 2 <= sample["seconds"] <= target * 3:
                pending.remove(label)
                continue
            factor = max(0.125, min(64.0, target / sample["seconds"]))
            candidate = max(1, min(MAX_BATCH, math.ceil(batches[label] * factor)))
            if candidate == batches[label]:
                raise RuntimeError(f"cannot calibrate {case_id(case)} / {label} within batch bounds")
            batches[label] = candidate
        if not pending:
            return batches
    raise RuntimeError(f"calibration did not converge: {case_id(case)} / {sorted(pending)}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before-source", type=Path, help="preserved pre-edit runtime/strings.c")
    parser.add_argument("--arch", choices=("arm64", "x86_64"), help="macOS target; default compiler target")
    parser.add_argument("--cc", default=os.environ.get("CC", "clang"), help="compiler command (or CC)")
    parser.add_argument("--runs", type=int, default=7, help="fresh-process measured samples per binary/case")
    parser.add_argument("--warmups", type=int, default=1, help="fresh-process warmup samples per binary/case")
    parser.add_argument("--target-ms", type=float, default=40.0, help="calibrated batch target, 10..200 ms")
    parser.add_argument("--seed", type=int, default=0, help="deterministic scheduling/input seed")
    parser.add_argument("--cases", help="comma-separated IDs/globs, e.g. 'upper/16/*,isascii/65536/*'")
    parser.add_argument("--list-cases", action="store_true", help="list selected cases without compiling")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--build-only", action="store_true", help="compile/read target info; run no kernels/timers")
    mode.add_argument("--validate-only", action="store_true", help="build/check CPython outputs; run no timers")
    options = parser.parse_args(argv)
    try:
        selected = select_cases(options.cases)
        if options.list_cases:
            print("\n".join(map(case_id, selected)))
            return 0
        if options.runs < 1 or options.warmups < 0:
            raise ValueError("--runs must be positive and --warmups nonnegative")
        if not math.isfinite(options.target_ms) or not 10 <= options.target_ms <= 200:
            raise ValueError("--target-ms must be finite and between 10 and 200")
        if options.before_source is None or not options.before_source.is_file():
            raise ValueError("--before-source must name a preserved pre-edit strings.c")
        if sys.implementation.name != "cpython":
            raise ValueError("run this driver with CPython to obtain the semantic oracle")
        before = options.before_source.resolve()
        if before == (ROOT / "runtime/core/strings.c").resolve():
            raise ValueError("--before-source must be a preserved copy, not runtime/core/strings.c itself")
        cc, flags, link_flags, compiler = compiler_config(options)
    except ValueError as exc:
        parser.error(str(exc))

    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix=f"bench-{options.arch or 'host'}-", dir=ARTIFACTS))
    output = work / "results.json"
    source_paths = [p for p in (ROOT / "runtime").rglob("*") if p.is_file()]
    source_paths += [HARNESS, Path(__file__).resolve(), before]
    data = {
        "schema": 1, "status": "in_progress", "mode": "build-only" if options.build_only else
        "validate-only" if options.validate_only else "benchmark",
        "driver": {"machine": platform.machine(), "platform": platform.platform(),
                   "python": sys.version, "executable": sys.executable,
                   "implementation": sys.implementation.name},
        "options": {**vars(options), "before_source": str(before)},
        "compiler": compiler, "cases": list(map(case_id, selected)),
        "timer": "CLOCK_MONOTONIC in C; setup/startup/validation excluded; mapping allocation/release included",
        "interpretation": "C-runtime calls, not compiled-program end-to-end performance. Rosetta is NOT native Intel/AMD evidence.",
        "builds": {}, "binary_execution": {}, "validation": [],
        "calibration": [], "warmups": [], "samples": [], "summary": {},
        "hashes": {"sources_before_build": snapshot(source_paths)},
    }
    binaries = {label: work / label for label in ("before", "current")}
    try:
        sources = sorted((ROOT / "runtime").rglob("*.c"))
        for label, binary in binaries.items():
            inputs = [before if label == "before" and path.name == "strings.c" else path for path in sources]
            cmd = [*cc, *flags, "-I", str(ROOT / "runtime"), "-I", str(ROOT / "runtime/core"),
                   "-I", str(ROOT / "runtime/numpy"), "-I", str(ROOT / "runtime/capi"), str(HARNESS),
                   *map(str, inputs), *link_flags, "-o", str(binary)]
            result, wall = command(cmd)
            (work / f"{label}-build.log").write_text(result.stdout + result.stderr, encoding="utf-8")
            data["builds"][label] = {"command": cmd, "seconds": wall, "binary": str(binary),
                                      "strings_source": str(before if label == "before" else ROOT / "runtime/core/strings.c")}
        data["hashes"]["sources_before_sampling"] = snapshot(source_paths)
        unchanged(data["hashes"]["sources_before_build"], data["hashes"]["sources_before_sampling"], "sources")
        data["hashes"]["binaries_before_sampling"] = snapshot(binaries.values())
        for label, binary in binaries.items():
            info, _ = read_json([binary, "--info"])
            if options.arch and info["preprocessor_target"] != options.arch:
                raise RuntimeError(f"wrong executed target: {info!r}")
            if info["preprocessor_target"] == "x86_64" and (not info["sse2"] or info["avx2"]):
                raise RuntimeError(f"expected SSE2 without AVX2: {info!r}")
            info["label"] = execution_label(info)
            data["binary_execution"][label] = info
            print(f"{label}: {info['label']}", flush=True)
        if data["binary_execution"]["before"] != data["binary_execution"]["current"]:
            raise RuntimeError("before/current executed under different targets or translation modes")
        rng = random.Random(options.seed)
        schedule = selected[:]
        rng.shuffle(schedule)
        for case in ([] if options.build_only else schedule):
            expected = oracle(case)
            labels = list(binaries)
            rng.shuffle(labels)
            for label in labels:
                data["validation"].append({**validate(binaries[label], case, expected), "version": label})
            if options.validate_only:
                continue
            batches = calibrate(binaries, case, expected, options, rng, data["calibration"])
            for repeat in range(options.warmups + options.runs):
                labels = list(binaries)
                rng.shuffle(labels)
                # Paired versions use the same seed (possibly different calibrated batches).
                seed = rng.getrandbits(32)
                for label in labels:
                    sample = measured(binaries[label], case, expected, batches[label], seed)
                    warmup = repeat < options.warmups
                    record = {**sample, "binary": label, "repeat": repeat if warmup else repeat - options.warmups}
                    data["warmups" if warmup else "samples"].append(record)
            summary = {}
            for label in binaries:
                values = [s["ns_per_call"] for s in data["samples"]
                          if s["case"] == case_id(case) and s["binary"] == label]
                if len(values) != options.runs:
                    raise RuntimeError("wrong per-case sample count")
                summary[label] = {"median_ns_per_call": statistics.median(values),
                                  "min_ns_per_call": min(values), "max_ns_per_call": max(values),
                                  "batch": batches[label]}
            speedup = summary["before"]["median_ns_per_call"] / summary["current"]["median_ns_per_call"]
            summary["before_over_current"] = speedup
            data["summary"][case_id(case)] = summary
            print(f"{case_id(case):34} {summary['before']['median_ns_per_call']:10.2f} -> "
                  f"{summary['current']['median_ns_per_call']:10.2f} ns/call ({speedup:.3f}x)", flush=True)
        expected_pilots = 0 if options.build_only else len(selected) * len(binaries)
        expected_samples = 0 if options.build_only or options.validate_only else len(selected) * len(binaries) * options.runs
        expected_warmups = 0 if options.build_only or options.validate_only else len(selected) * len(binaries) * options.warmups
        if (len(data["validation"]), len(data["samples"]), len(data["warmups"])) != (expected_pilots, expected_samples, expected_warmups):
            raise RuntimeError("incomplete pilot/sample/warmup counts")
        data["status"] = "complete"
    except Exception as exc:
        data.update(status="failed", error=str(exc))
    finally:
        try:
            data["hashes"]["sources_after_sampling"] = snapshot(source_paths)
            unchanged(data["hashes"]["sources_before_build"], data["hashes"]["sources_after_sampling"], "sources")
            if "binaries_before_sampling" in data["hashes"]:
                data["hashes"]["binaries_after_sampling"] = snapshot(binaries.values())
                unchanged(data["hashes"]["binaries_before_sampling"], data["hashes"]["binaries_after_sampling"], "binaries")
            data["hashes"]["verified_unchanged"] = True
        except Exception as exc:
            data.update(status="failed", hash_error=str(exc))
            data["hashes"]["verified_unchanged"] = False
        output.write_text(json.dumps(data, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    print(f"Artifacts: {output}", flush=True)
    if data["status"] != "complete":
        print(data.get("error", data.get("hash_error", "benchmark failed")), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
