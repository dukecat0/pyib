#!/usr/bin/env python3
"""Native tuple metadata/GC lifecycle checks; PYIB_SANITIZE=1 enables sanitizers."""
import os
from pathlib import Path
import shlex
import subprocess
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags


def main():
    root = Path(__file__).resolve().parents[2]
    dependency_flags, dependency_sources = runtime_dependencies(root)
    output = root / "tests/.pyib_artifacts/namedtuples"
    output.mkdir(parents=True, exist_ok=True)
    flags = []
    if os.environ.get("PYIB_SANITIZE") == "1":
        flags = ["-fsanitize=address,undefined,float-cast-overflow",
                 "-fno-sanitize-recover=all", "-fno-omit-frame-pointer"]
    binary = output / "check"
    subprocess.run([
        *compiler_command(), *dependency_flags, "-std=gnu11", "-O2", "-g", "-pthread", *flags,
        "-ffunction-sections", "-fdata-sections",
        "-Wl,-dead_strip" if sys.platform == "darwin" else "-Wl,--gc-sections",
        *runtime_include_flags(root), str(root / "tests/namedtuples/check.c"),
        *[str(path) for path in runtime_c_sources(root)],
        *dependency_sources,
        *shlex.split(os.environ.get("LDFLAGS", "")), "-lm", "-o", str(binary),
    ], check=True, timeout=120)
    env = dict(os.environ)
    env.setdefault("ASAN_OPTIONS", "detect_leaks=0")
    for stress in (False, True):
        subprocess.run([str(binary)], env={**env, **({"PYIB_GC_STRESS": "1"} if stress else {})}, check=True, timeout=30)


if __name__ == "__main__":
    main()
