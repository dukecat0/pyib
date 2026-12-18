#!/usr/bin/env python3
"""Build/run the guarded SIMD sort and stable fallback on Linux x86-64.

    python3 tests/fuzz_sort_simd.py
    PYIB_SANITIZE=1 python3 tests/fuzz_sort_simd.py
    python3 tests/fuzz_sort_simd.py --archive /absolute/path/libpyib_rt.a

Uses baseline x86-64 C/C++17 objects and links with the C driver (no libstdc++).
Artifacts, exact commands, source hashes, and per-process counts stay beneath
 tests/.pyib_artifacts/sort_simd/{normal,sanitized}. CC/CXX default to LLVM 22.
Archive mode is a quick linkage/regression check, NOT an instrumented-runtime
sanitizer check: use the standalone default for ASan/UBSan coverage.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
import platform
from pathlib import Path
import shlex
import subprocess
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path)
    parser.add_argument("--cc", default=os.environ.get("CC", "clang-22"))
    parser.add_argument("--cxx", default=os.environ.get("CXX", "clang++-22"))
    parser.add_argument("--jobs", type=int, default=2)
    args = parser.parse_args()
    if args.jobs < 1:
        parser.error("--jobs must be positive")
    sanitized = os.environ.get("PYIB_SANITIZE") == "1"
    if sanitized and args.archive:
        parser.error("sanitizer mode requires the standalone fully instrumented runtime build")
    if not sys.platform.startswith("linux") or platform.machine().lower() not in ("x86_64", "amd64"):
        print("SKIP sort SIMD guard/thread harness: requires Linux x86-64 "
              "(ELF linkage and pthread barriers); portable sort semantics remain in the differential suite")
        return
    root = Path(__file__).resolve().parents[2]
    out = root / "tests/.pyib_artifacts/sort_simd" / ("sanitized" if sanitized else "normal")
    out.mkdir(parents=True, exist_ok=True)
    os.environ["TMPDIR"] = str(out)  # No implicit /tmp compiler artifacts.
    log = out / "commands.log"
    log.write_text("", encoding="utf-8")
    manifest_path = out / "results.json"
    manifest = {"status": "building", "sanitized": sanitized, "archive": None,
                "root": str(root), "results": {}}

    def save_manifest():
        manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    def run(command, **kwargs):
        # Build command logging is serialized before workers launch below.
        try:
            return subprocess.run(command, check=True, cwd=root, **kwargs)
        except subprocess.CalledProcessError as error:
            if error.stdout:
                print(error.stdout, file=sys.stderr)
            if error.stderr:
                print(error.stderr, file=sys.stderr)
            raise

    cc, cxx = compiler_command(args.cc), compiler_command(args.cxx)
    manifest["compiler"] = run([*cc, "--version"], capture_output=True, text=True).stdout
    manifest["cxx_compiler"] = run([*cxx, "--version"], capture_output=True, text=True).stdout
    common = ["-O2", "-g", "-march=x86-64", "-DNDEBUG", "-ffunction-sections", "-fdata-sections",
              *runtime_include_flags(root), "-I" + str(root / "third_party/highway")]
    instrument = (["-fsanitize=address,undefined,float-cast-overflow", "-fno-sanitize-recover=all",
                   "-fno-omit-frame-pointer"] if sanitized else [])
    common += instrument
    driver = root / "tests/sort_simd/check.c"
    dependency_flags, dependency_sources = runtime_dependencies(root)
    c_sources = [*runtime_c_sources(root), *dependency_sources]
    cpp_sources = [root / "runtime/core/sort_simd.cpp", root / "third_party/highway/hwy/os_rng.cc"]
    inputs = [driver, Path(__file__).resolve(), *c_sources, *cpp_sources,
              *sorted((root / "runtime").rglob("*.h")),
              *sorted((root / "third_party/libtommath").glob("*.h")),
              *sorted((root / "third_party/highway/hwy").rglob("*.h"))]
    source_hashes = {str(p.relative_to(root)): sha256(p) for p in inputs}
    manifest["source_sha256"] = source_hashes
    archive = None
    if args.archive:
        archive = args.archive.resolve(strict=True)
        manifest["archive"] = {"path": str(archive), "sha256": sha256(archive)}
    save_manifest()
    commands, objects = [], []
    for source in [driver, *([] if args.archive else c_sources)]:
        obj = out / ("driver.o" if source == driver else source.stem + ".o")
        commands.append([*cc, *common, *dependency_flags, "-std=gnu11", "-DPYIB_HAVE_SIMD_SORT=1",
                         "-c", str(source), "-o", str(obj)])
        objects.append(obj)
    if not args.archive:
        for source in cpp_sources:
            obj = out / (source.stem + ".o")
            # ASan enables Highway's debug assertions even with -DNDEBUG.
            # The pinned subset has no out-of-line Abort implementation;
            # upstream header-only diagnostics keep those assertions active.
            diagnostics = ["-DHWY_HEADER_ONLY=1"] if sanitized else []
            commands.append([*cxx, *common, "-std=c++17", "-fno-exceptions", "-fno-rtti",
                             *diagnostics,
                             "-c", str(source), "-o", str(obj)])
            objects.append(obj)
    with log.open("a", encoding="utf-8") as stream:
        for command in commands:
            stream.write(shlex.join(command) + "\n")
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        list(pool.map(run, commands))
    binary = out / "check"
    link = [*cc, *instrument, "-march=x86-64", "-Wl,--gc-sections", *map(str, objects),
            *([str(archive)] if archive is not None else []),
            *shlex.split(os.environ.get("LDFLAGS", "")), "-lm", "-pthread", "-o", str(binary)]
    with log.open("a", encoding="utf-8") as stream:
        stream.write(shlex.join(link) + "\n")
    run(link)
    # Verify the binary really has no dynamic C++ runtime dependency.
    dynamic = run(["readelf", "-d", str(binary)], capture_output=True, text=True).stdout
    (out / "dynamic.txt").write_text(dynamic, encoding="utf-8")
    if "libstdc++" in dynamic or "libc++" in dynamic:
        raise AssertionError("C-driver link unexpectedly depends on a C++ runtime")
    manifest["binary_sha256"] = sha256(binary)
    manifest["status"] = "running"
    save_manifest()
    env = dict(os.environ)
    env.setdefault("ASAN_OPTIONS", "detect_leaks=0")  # Runtime global tables persist until exit.
    env.setdefault("UBSAN_OPTIONS", "halt_on_error=1:print_stacktrace=1")
    baseline = None
    for mode in ("off", "auto", "avx2", "invalid", "unset"):
        case_env = dict(env)
        if mode == "unset":
            case_env.pop("PYIB_SORT_SIMD", None)
        else:
            case_env["PYIB_SORT_SIMD"] = mode
        nan_file = out / (mode + ".nan.bin")
        command = [str(binary), str(nan_file)]
        with log.open("a", encoding="utf-8") as stream:
            prefix = "env -u PYIB_SORT_SIMD" if mode == "unset" else "PYIB_SORT_SIMD=" + mode
            stream.write(prefix + " " + shlex.join(command) + "\n")
        result = run(command, env=case_env, capture_output=True, text=True)
        (out / (mode + ".stdout")).write_text(result.stdout, encoding="utf-8")
        (out / (mode + ".stderr")).write_text(result.stderr, encoding="utf-8")
        if result.stderr:
            raise AssertionError(f"unexpected diagnostics in {mode}: {result.stderr}")
        counts = json.loads(result.stdout)
        assert counts["helper_cases"] == counts["accepted"] + counts["rejected"]
        assert counts["thread_cases"] == counts["thread_accepted"] + counts["thread_rejected"]
        assert counts["list_cases"] > 0 and counts["nan_cases"] > 0
        if counts["target"]:
            assert counts["accepted"] > 0 and counts["thread_accepted"] > 0
        else:
            assert counts["accepted"] == counts["thread_accepted"] == 0
        if mode in ("off", "invalid"):
            assert counts["target"] == 0
        if mode == "avx2":
            assert counts["target"] in (0, 1)
        nan_bytes = nan_file.read_bytes()
        if baseline is None:
            baseline = nan_bytes
        else:
            assert nan_bytes == baseline, f"NaN fallback changed versus off in {mode}"
        counts["nan_output_sha256"] = sha256(nan_file)
        counts["nan_output_bytes"] = len(nan_bytes)
        manifest["results"][mode] = counts
        save_manifest()
        print(f"{mode}: {result.stdout.strip()}", flush=True)
    results = manifest["results"]
    assert results["unset"] == results["auto"], "unset must select auto"
    for field in ("helper_cases", "list_cases", "nan_cases", "thread_cases"):
        assert len({r[field] for r in results.values()}) == 1, (field, results)
    if not any(r["target"] for r in results.values()):
        print("SKIP: CPU/OS exposes no supported SIMD target; only rejection/fallback tested")
    after = {str(p.relative_to(root)): sha256(p) for p in inputs}
    assert after == source_hashes, "sources changed during this run; rerun against a consistent snapshot"
    if archive is not None:
        assert sha256(archive) == manifest["archive"]["sha256"], "archive changed during run"
    manifest["status"] = "complete"
    manifest["nan_off_differential"] = "byte-identical in all five processes"
    save_manifest()
    print(f"Sort SIMD: PASS ({'ASan/UBSan' if sanitized else 'normal'}; C-driver link; "
          f"NaN fallback byte-identical). Results: {manifest_path}")


if __name__ == "__main__":
    main()
