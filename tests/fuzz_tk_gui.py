#!/usr/bin/env python3
"""Opt-in real-window differential checks; never fake a display or its output.

Run with PYIB_TEST_TK_GUI=1 in a desktop GUI session. The fixture opens two
windows and closes them automatically. PYIB_TK_REFERENCE_PYTHON selects CPython.
"""
from __future__ import annotations

import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / 'tests/tk_support/gui_windows.py'
COMPILER = ROOT / 'target/release/pyib'


def run(command, env=None):
    try:
        return subprocess.run(list(map(str, command)), env=env, capture_output=True,
                              timeout=30)
    except subprocess.TimeoutExpired as error:
        raise RuntimeError(f'GUI test timed out: {command}\nstdout: {error.stdout!r}\n'
                           f'stderr: {error.stderr!r}') from error


def reference_python():
    override = os.environ.get('PYIB_TK_REFERENCE_PYTHON')
    candidates = [override] if override else [sys.executable,
        '/Library/Frameworks/Python.framework/Versions/3.10/bin/python3',
        '/Library/Frameworks/Python.framework/Versions/3.9/bin/python3',
        '/usr/bin/python3']
    probe = ('import tkinter as tk; r=tk.Tk(); r.update(); '
             'print(r.tk.call("info", "patchlevel"), r.winfo_ismapped()); r.destroy()')
    for candidate in dict.fromkeys(candidates):
        if not candidate or not Path(candidate).is_file():
            continue
        actual = run([candidate, '-c', probe])
        if actual.returncode == 0 and actual.stdout.strip().endswith(b' 1'):
            print('GUI reference Tk:', actual.stdout.decode().strip(), 'via', candidate, flush=True)
            return candidate
        print('unavailable GUI reference:', candidate, actual.returncode,
              actual.stderr.decode(errors='replace').strip(), flush=True)
    raise RuntimeError('No working CPython Tk GUI reference; set PYIB_TK_REFERENCE_PYTHON')


def main():
    if os.environ.get('PYIB_TEST_TK_GUI') != '1':
        print('SKIP real Tk windows: set PYIB_TEST_TK_GUI=1 in a desktop GUI session')
        return 0
    expected = run([reference_python(), FIXTURE])
    if expected.returncode or expected.stderr:
        raise RuntimeError(f'CPython GUI fixture failed: {expected}')
    assert b'mapped True True\ngeometry True True\n' in expected.stdout, expected.stdout
    assert expected.stdout.endswith(b'root destroyed\nmainloop returned\n'), expected.stdout
    artifacts = ROOT / 'tests/.pyib_artifacts/tk_gui'
    artifacts.mkdir(exist_ok=True, parents=True)
    base = {**os.environ, 'PYIB_FRONTEND': 'bytecode', 'PYIB_PYTHON': sys.executable}
    for key in ('PYIB_GC_STRESS', 'PYIB_NO_BITCODE', 'PYIB_JIT_BITCODE',
                'PYIB_TK_NO_BLOCK', 'PYIB_TCL_ECHO'):
        base.pop(key, None)
    checked = 0
    for archive in (False, True):
        env = dict(base)
        env['PYIB_NO_BITCODE' if archive else 'PYIB_JIT_BITCODE'] = '1'
        binary = artifacts / ('archive' if archive else 'bitcode')
        built = run([COMPILER, FIXTURE, binary], env)
        if built.returncode:
            raise RuntimeError(f'GUI compilation failed: {built.stderr.decode(errors="replace")}')
        for stress in (False, True):
            active = {**env, **({'PYIB_GC_STRESS': '1'} if stress else {})}
            for jit in (False, True):
                command = [COMPILER, '--jit', FIXTURE] if jit else [binary]
                actual = run(command, active)
                diagnostics = built.stderr + expected.stderr if jit else expected.stderr
                if (actual.returncode, actual.stdout, actual.stderr) != (0, expected.stdout, diagnostics):
                    raise RuntimeError(f'GUI mismatch: archive={archive}, stress={stress}, jit={jit}\n'
                                       f'expected: {expected.stdout!r}\nactual: {actual}')
                checked += 1
                print(f'PASS real windows: archive={archive}, stress={stress}, jit={jit}', flush=True)
    print(f'{checked} real-window AOT/JIT, archive/bitcode and GC-stress runs matched CPython')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
