#!/usr/bin/env python3
"""Real OS-thread checks for native local storage; no LLVM or Python runtime needed.

PYIB_SANITIZE=1 enables ASan/UBSan. Generated local subclasses are tested in
native_packages; Python's threading.Thread remains unsupported.
"""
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
    # Its own directory: tests/cases/thread_local.py compiles to an artifact of the
    # same name, and one path cannot be both a file and a directory.
    output = root / "tests/.pyib_artifacts/thread_local_runtime"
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
        *runtime_include_flags(root), str(root / "tests/thread_local/check.c"),
        *[str(path) for path in runtime_c_sources(root)],
        *dependency_sources,
        *shlex.split(os.environ.get("LDFLAGS", "")), "-lm", "-o", str(binary),
    ], check=True, timeout=120)
    env = dict(os.environ)
    env.setdefault("ASAN_OPTIONS", "detect_leaks=0")
    for stress in (False, True):
        subprocess.run([str(binary)], env={**env, **({"PYIB_GC_STRESS": "1"} if stress else {})},
                       check=True, timeout=30)


if __name__ == "__main__":
    main()
