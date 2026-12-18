#!/usr/bin/env python3
"""Direct bulk-list regressions; PYIB_SANITIZE=1 enables ASan and UBSan.

Uses the current C runtime without requiring LLVM/inkwell. The differential
suite runs this alongside its other fuzz harnesses. CC defaults to clang.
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
    out = root / "tests/.pyib_artifacts/list_bulk"
    out.mkdir(parents=True, exist_ok=True)
    flags = []
    if os.environ.get("PYIB_SANITIZE") == "1":
        flags = ["-fsanitize=address,undefined,float-cast-overflow",
                 "-fno-sanitize-recover=all", "-fno-omit-frame-pointer"]
    binary = out / "check"
    subprocess.run([
        *compiler_command(), *dependency_flags, "-O2", "-g", *flags,
        "-ffunction-sections", "-fdata-sections",
        "-Wl,-dead_strip" if sys.platform == "darwin" else "-Wl,--gc-sections",
        *runtime_include_flags(root), str(root / "tests/list_bulk/check.c"),
        *[str(p) for p in runtime_c_sources(root)],
        *dependency_sources,
        *shlex.split(os.environ.get("LDFLAGS", "")),
        "-lm", "-o", str(binary),
    ], check=True)
    env = dict(os.environ)
    env.setdefault("ASAN_OPTIONS", "detect_leaks=0")
    for stress in ("0", "1"):
        case_env = {**env, "PYIB_GC_STRESS": stress}
        subprocess.run([str(binary)], env=case_env, check=True)
        for case in ("overflow-extend", "overflow-concat", "overflow-reserve", "stale-copy", "stale-extend", "stale-concat"):
            result = subprocess.run([str(binary), case], env=case_env, capture_output=True, text=True)
            expected = "list is too large" if case.startswith("overflow") else "list id"
            assert result.returncode == 1 and expected in result.stderr, (case, result.returncode, result.stderr)
    print("List bulk: overflow and stale-handle traps passed normally and under GC stress")


if __name__ == "__main__":
    main()
