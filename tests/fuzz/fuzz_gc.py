#!/usr/bin/env python3
"""Direct GC regression checks; PYIB_SANITIZE=1 enables ASan and UBSan.

Uses the C runtime directly, so LLVM/inkwell is not needed. Also run by the
differential suite alongside its other fuzz harnesses. CC defaults to clang.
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
    out = root / "tests/.pyib_artifacts/gc"
    out.mkdir(parents=True, exist_ok=True)
    flags = []
    if os.environ.get("PYIB_SANITIZE") == "1":
        flags = ["-DGC_TEST_ASAN", "-fsanitize=address,undefined,float-cast-overflow",
                 "-fno-sanitize-recover=all", "-fno-omit-frame-pointer"]
    binary = out / "check"
    subprocess.run([
        *compiler_command(), *dependency_flags, "-O2", "-g", *flags,
        "-ffunction-sections", "-fdata-sections",
        "-Wl,-dead_strip" if sys.platform == "darwin" else "-Wl,--gc-sections",
        *runtime_include_flags(root), str(root / "tests/gc/check.c"),
        *[str(p) for p in runtime_c_sources(root, exclude=("collect.c",))],
        *dependency_sources,
        *shlex.split(os.environ.get("LDFLAGS", "")),
        "-lm", "-o", str(binary),
    ], check=True)
    env = dict(os.environ)
    # Runtime tables and pools intentionally live until process exit.
    env.setdefault("ASAN_OPTIONS", "detect_leaks=0")
    subprocess.run([str(binary)], env=env, check=True)
    subprocess.run([str(binary)], env={**env, "PYIB_GC_STRESS": "1"}, check=True)
    stale = subprocess.run([str(binary), "stale-regex"], env=env, capture_output=True)
    assert stale.returncode == 1 and b"not a compiled pattern" in stale.stderr, stale


if __name__ == "__main__":
    main()
