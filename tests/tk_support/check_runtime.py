#!/usr/bin/env python3
"""Native Tcl callback lifetime checks; PYIB_SANITIZE=1 adds ASan and UBSan."""
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys

# This file is also invoked directly, from outside the repository.
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags


def main():
    if not shutil.which('pkg-config'):
        print('SKIP native Tcl lifetime checks: pkg-config unavailable')
        return 0
    package = subprocess.run(['pkg-config', '--cflags', '--libs', 'tcl', 'tk'], capture_output=True, text=True)
    if package.returncode:
        print('SKIP native Tcl lifetime checks: Tcl/Tk development packages unavailable')
        return 0
    root = Path(__file__).resolve().parents[2]
    dependency_flags, dependency_sources = runtime_dependencies(root)
    artifacts = root / 'tests/.pyib_artifacts/tk_variables'
    artifacts.mkdir(exist_ok=True, parents=True)
    sanitize = os.environ.get('PYIB_SANITIZE') == '1' or os.environ.get('PYIB_TK_SANITIZE') == '1'
    binary = artifacts / ('runtime_sanitized' if sanitize else 'runtime')
    command = compiler_command(default='cc') + dependency_flags + ['-O1', '-g', '-DHAVE_TCL=1', '-ffunction-sections', '-fdata-sections']
    if sanitize:
        command += ['-fsanitize=address,undefined', '-fno-sanitize-recover=all']
    command += [*runtime_include_flags(root), str(root / 'tests/tk_support/trace_runtime.c')]
    command += [str(p) for p in runtime_c_sources(root, exclude=('collect.c', 'sqlite3_rt.c', 'zlib_rt.c', 'ssl_rt.c'))]
    command += list(map(str, dependency_sources))
    command += shlex.split(package.stdout) + shlex.split(os.environ.get('LDFLAGS', ''))
    command += ['-Wl,-dead_strip' if sys.platform == 'darwin' else '-Wl,--gc-sections', '-lm', '-o', str(binary)]
    subprocess.run(command, check=True)
    env = dict(os.environ)
    env.setdefault('ASAN_OPTIONS', 'detect_leaks=0')  # Interpreter and pools live until process exit.
    subprocess.run([str(binary)], env=env, check=True)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
