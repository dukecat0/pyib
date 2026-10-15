#!/usr/bin/env python3
"""Compare XID start/continue for every Unicode scalar against CPython.

Each output word is a lossless 32-code-point bitmap, so no classification can
hide behind a matching count or checksum. Surrogates are outside pyib's UTF-8
domain. Run with Python 3.12, matching runtime/case_tables.h's Unicode 15.0.
"""
from __future__ import annotations

import itertools
import subprocess
import sys
from pathlib import Path

PROGRAM = '''for base in range(0, 1114112, 32):
    starts = 0
    continues = 0
    bit = 1
    for offset in range(32):
        cp = base + offset
        if cp < 55296 or cp > 57343:
            ch = chr(cp)
            if ch.isidentifier():
                starts += bit
            if ("A" + ch).isidentifier():
                continues += bit
        bit *= 2
    print(starts, continues)
'''


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    artifacts = root / 'tests' / '.pyib_artifacts'
    artifacts.mkdir(exist_ok=True)
    source = artifacts / 'fuzz_identifiers_generated.py'
    binary = artifacts / 'fuzz_identifiers_generated'
    source.write_text(PROGRAM, encoding='utf-8')
    build = subprocess.run([str(root / 'target/release/pyib'), str(source), str(binary)], capture_output=True, text=True)
    if build.returncode:
        print(build.stdout, build.stderr, file=sys.stderr)
        return 1
    native = subprocess.run([str(binary)], capture_output=True, text=True)
    expected = subprocess.run([sys.executable, str(source)], capture_output=True, text=True)
    if native.returncode or expected.returncode:
        print('execution failed:', native.stderr, expected.stderr, file=sys.stderr)
        return 1
    if native.stdout != expected.stdout:
        for block, (got, want) in enumerate(itertools.zip_longest(native.stdout.splitlines(), expected.stdout.splitlines())):
            if got != want:
                print(f'identifier mismatch at U+{block * 32:04X}..U+{block * 32 + 31:04X}: {got!r} != {want!r}')
                break
        return 1
    print('all 1112064 Unicode scalars match CPython for XID start and continue')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
