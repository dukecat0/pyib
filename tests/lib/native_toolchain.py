"""Compiler argv for native test fixtures, independent of the invoking shell.

Homebrew LLVM can carry an obsolete default sysroot in its clang configuration.
SDKROOT alone does not override that configuration: Darwin builds must pass the
selected SDK explicitly. Compiler errors remain the responsibility of callers.
"""
import os
from pathlib import Path
import shlex
import subprocess
import sys


def runtime_include_flags(root):
    """Return `-I` flags covering `runtime/` and its header subdirectories."""
    runtime = Path(root) / "runtime"
    return [
        "-I", str(runtime),
        "-I", str(runtime / "core"),
        "-I", str(runtime / "numpy"),
        "-I", str(runtime / "capi"),
    ]


def runtime_c_sources(root, *, exclude=()):
    """Return every C translation unit under `runtime/` in deterministic order."""
    excluded = set(exclude)
    return sorted(p for p in (Path(root) / "runtime").rglob("*.c") if p.name not in excluded)


def numpy_runtime_sources(root):
    """Return the C sources implementing the standalone NumPy array runtime."""
    runtime = Path(root) / "runtime"
    return [
        runtime / "numpy/arrays.c",
        runtime / "numpy/array_ops.c",
        runtime / "numpy/array_linalg.c",
        runtime / "numpy/array_select.c",
        runtime / "numpy/numpy_blas.c",
        runtime / "numpy/array_format.c",
        runtime / "core/shortest_float.c",
        runtime / "core/sync.c",
        runtime / "core/pool.c",
    ]


def runtime_dependencies(root):
    """Return extra C flags and sources needed when compiling runtime/*.c.

    Keep runtime source selection with callers, including their custom exclusions.
    These flags force the same LibTomMath configuration into every C translation
    unit; they must not leak into CPython extensions or C++ dispatch builds.
    """
    ltm = Path(root) / "third_party/libtommath"
    return ["-I", str(ltm), "-include", str(ltm / "pyib_ltm_config.h")], sorted(ltm.glob("*.c"))


def compiler_command(compiler=None, *, default="clang", env=None):
    """Return CC (or explicit compiler argv), with a usable Darwin SDK.

    CC strings are shell-split, not executed by a shell, so wrappers and quoted
    arguments work. Explicit sysroot arguments are authoritative. Else prefer a
    valid SDKROOT directory, then the macOS SDK selected by xcrun. Non-Darwin
    commands are returned unchanged, with no SDK discovery or environment edits.
    """
    env = os.environ if env is None else env
    selected = env.get("CC", default) if compiler is None else compiler
    command = shlex.split(selected) if isinstance(selected, str) else list(selected)
    if not command:
        raise ValueError("native compiler command is empty")
    if sys.platform != "darwin":
        return command
    if any(arg in ("-isysroot", "--sysroot") or
           arg.startswith(("-isysroot", "--sysroot=")) for arg in command):
        return command
    sdk = env.get("SDKROOT", "")
    if not sdk or not Path(sdk).is_dir():
        sdk = subprocess.run(["xcrun", "--sdk", "macosx", "--show-sdk-path"],
                             env=env, check=True, capture_output=True, text=True).stdout.strip()
    if not sdk or not Path(sdk).is_dir():
        raise RuntimeError(f"native test compiler: no valid macOS SDK directory: {sdk!r}")
    return [*command, "-isysroot", sdk]
