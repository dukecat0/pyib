#!/usr/bin/env python3
"""Real, display-free Tcl differential tests; never substitute expected output.

PYIB_TK_REFERENCE_PYTHON can select a CPython with _tkinter installed. The
reference interpreter is separate from PYIB_PYTHON, which compiles bytecode.
"""
from __future__ import annotations
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
COMPILER = ROOT / 'target/release/pyib'
FIXTURE = ROOT / 'tests/tk_support/variables.py'


def run(command, env=None):
    return subprocess.run(list(map(str, command)), capture_output=True, env=env, timeout=120)


def reference_python():
    probe = "import tkinter as tk; r=tk.Tcl(); print(r.call('info', 'patchlevel'))"
    candidates = [os.environ.get('PYIB_TK_REFERENCE_PYTHON'), sys.executable, '/usr/bin/python3']
    seen = set()
    for candidate in candidates:
        if not candidate or candidate in seen or not Path(candidate).is_file():
            continue
        seen.add(candidate)
        result = run([candidate, '-c', probe])
        if result.returncode == 0:
            print('reference Tcl:', result.stdout.decode().strip(), 'via', candidate)
            return candidate
    return None


def main():
    reference = reference_python()
    if reference is None:
        print('SKIP: no CPython with a working display-free tkinter.Tcl() interpreter')
        return 0
    expected = run([reference, FIXTURE])
    if expected.returncode:
        print(expected.stderr.decode(), file=sys.stderr)
        return 1
    artifacts = ROOT / 'tests/.pyib_artifacts/tk_variables'
    artifacts.mkdir(exist_ok=True, parents=True)
    base = {**os.environ, 'PYIB_FRONTEND': 'bytecode', 'PYIB_PYTHON': sys.executable}
    for key in ('PYIB_GC_STRESS', 'PYIB_NO_BITCODE', 'PYIB_JIT_BITCODE'):
        base.pop(key, None)
    checked = 0
    for archive in (False, True):
        env = dict(base)
        if archive:
            env['PYIB_NO_BITCODE'] = '1'
        else:
            env['PYIB_JIT_BITCODE'] = '1'
        binary = artifacts / ('archive' if archive else 'bitcode')
        built = run([COMPILER, FIXTURE, binary], env)
        if built.returncode:
            print(built.stderr.decode(), file=sys.stderr)
            return 1
        for stress in (False, True):
            active = {**env, **({'PYIB_GC_STRESS': '1'} if stress else {})}
            for jit in (False, True):
                actual = run([COMPILER, '--jit', FIXTURE] if jit else [binary], active)
                if b'built without Tcl/Tk headers' in actual.stderr:
                    print('SKIP: pyib was built without Tcl/Tk headers')
                    return 0
                diagnostics = built.stderr + expected.stderr if jit else expected.stderr
                if (actual.returncode, actual.stdout, actual.stderr) != (0, expected.stdout, diagnostics):
                    print(f'Tcl mismatch: archive={archive}, stress={stress}, jit={jit}', file=sys.stderr)
                    print(actual.stderr.decode(), file=sys.stderr)
                    want = expected.stdout.splitlines()
                    got = actual.stdout.splitlines()
                    for index in range(max(len(want), len(got))):
                        a = got[index] if index < len(got) else None
                        b = want[index] if index < len(want) else None
                        if a != b:
                            print(f'line {index}: {a!r} != {b!r}', file=sys.stderr)
                            break
                    return 1
                checked += 1
        # A non-Tk program must retain its standalone link behavior.
        hello = artifacts / 'hello.py'
        hello.write_text('print(42)\n')
        plain = artifacts / ('hello_archive' if archive else 'hello_bitcode')
        built_plain = run([COMPILER, hello, plain], env)
        if built_plain.returncode:
            print(built_plain.stderr.decode(), file=sys.stderr)
            return 1
        inspect = shutil.which('otool' if sys.platform == 'darwin' else 'ldd')
        if inspect:
            dependencies = run([inspect, '-L', plain] if sys.platform == 'darwin' else [inspect, plain])
            libraries = dependencies.stdout.lower()
            assert b'libtcl' not in libraries and b'libtk' not in libraries, libraries
    refusals = [
        ('multiple', 'import tkinter as tk\na=tk.Tcl()\nb=tk.Tcl()\n', b'multiple Tcl/Tk interpreters'),
        ('no_master', 'import tkinter as tk\na=tk.Tcl()\nv=tk.StringVar()\n', b'needs a master'),
        ('widgets', 'import tkinter as tk\na=tk.Tcl()\nb=tk.Label(a)\n', b'Tk widgets require Tk'),
        ('callback_exception', 'import tkinter as tk\na=tk.Tcl()\nv=tk.StringVar(a)\ndef bad(n,i,o):\n    raise RuntimeError("trace error")\nv.trace_add("write",bad)\nv.set("x")\n', b'callback exception reporting is not supported'),
    ]
    for name, source, message in refusals:
        script = artifacts / (name + '.py')
        script.write_text(source)
        actual = run([COMPILER, '--jit', script], base)
        assert actual.returncode == 1 and message in actual.stderr, (name, actual.returncode, actual.stderr)
    native = run([sys.executable, ROOT / 'tests/tk_support/check_runtime.py'], base)
    if native.returncode:
        print(native.stderr.decode(), file=sys.stderr)
        return 1
    print(native.stdout.decode().strip())
    print(f'{checked} real-Tcl AOT/JIT, archive/bitcode and GC-stress runs matched CPython')
    print('native-link independence and 4 named Tk boundary refusals passed')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
