#!/usr/bin/env python3
"""Direct actual-runtime debt/sum checks; no Cargo or policy stubs.

CC=clang-22 python3.12 tests/bigint/check_runtime.py [--sanitize] [debt|sum|all]
"""
import argparse
import os
from pathlib import Path
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", nargs="?", choices=("debt", "sum", "all"), default="all")
    parser.add_argument("--sanitize", action="store_true")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    out = root / "tests/.pyib_artifacts/bigint"
    out.mkdir(parents=True, exist_ok=True)
    binary = out / ("check-runtime-" + ("asan" if args.sanitize else "normal"))
    command = [os.environ.get("CC", "clang-22"), "-std=gnu11", "-O1" if args.sanitize else "-O2",
               "-g", "-ffunction-sections", "-fdata-sections", "-Wl,--gc-sections",
               "-I" + str(root / "runtime"), "-I" + str(root / "runtime/core"),
               "-I" + str(root / "runtime/numpy"), "-I" + str(root / "runtime/capi"),
               "-I" + str(root / "third_party/libtommath"),
               "-include", str(root / "third_party/libtommath/pyib_ltm_config.h")]
    if args.sanitize:
        command += ["-fsanitize=address,undefined,float-cast-overflow", "-fno-sanitize-recover=all",
                    "-fno-omit-frame-pointer"]
    sources = [root / "tests/bigint/check_runtime.c", *sorted((root / "runtime").rglob("*.c")),
               *sorted((root / "third_party/libtommath").glob("*.c"))]
    subprocess.run([*command, *map(str, sources), "-lm", "-o", str(binary)], check=True)
    env = dict(os.environ)
    env.setdefault("ASAN_OPTIONS", "detect_leaks=0")  # Runtime pools live until process exit.
    for mode in (("debt", "sum") if args.mode == "all" else (args.mode,)):
        subprocess.run([str(binary), mode], env=env, check=True)


if __name__ == "__main__":
    main()
