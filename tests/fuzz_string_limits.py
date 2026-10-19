#!/usr/bin/env python3
"""Deterministic differential coverage of split/rsplit/replace limits."""
from __future__ import annotations
import itertools
import random
import subprocess
import sys
from pathlib import Path


def program() -> str:
    rng = random.Random(73291)
    alphabet = ['a', 'b', ' ', '\t', '\r', '\n', '\0', '\x1c', '\x1f', 'é', '🙂', 'e\u0301', '\u00a0', '\u2000', '\u2028', '\u2029', '\u200b']
    limits = [-2**60, -3, -1, 0, 1, 2, 3, 9, 2**60, False, True]
    cases = []
    for _ in range(1600):
        subject = ''.join(rng.choices(alphabet, k=rng.randrange(90)))
        old = ''.join(rng.choices(alphabet, k=rng.randrange(4)))
        new = ''.join(rng.choices(alphabet, k=rng.randrange(5)))
        cases.append((subject, old, new, rng.choice(limits)))
    # Every whitespace code point in the pinned CPython Unicode database.
    spaces = [chr(cp) for cp in range(0x110000) if chr(cp).isspace()]
    for left in spaces:
        for right in spaces:
            cases.append((left + 'é' + right + '🙂' + left, right, 'ß', rng.choice(limits)))
    lines = ['cases = ['] + [f'    {case!r},' for case in cases] + [
        ']', 'for subject, old, new, limit in cases:',
        '    print(repr(subject.replace(old, new, limit)))',
        '    print(subject.split(None, limit), subject.rsplit(None, limit))',
        '    try:',
        '        print(subject.split(old, limit), subject.rsplit(old, limit))',
        '    except ValueError as error:',
        '        print(error)',
    ]
    return '\n'.join(lines) + '\n'


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    artifacts = root / 'tests/.pyib_artifacts'
    artifacts.mkdir(exist_ok=True)
    source = artifacts / 'fuzz_string_limits_generated.py'
    binary = artifacts / 'fuzz_string_limits_generated'
    source.write_text(program(), encoding='utf-8')
    built = subprocess.run([str(root / 'target/release/pyib'), str(source), str(binary)], capture_output=True, text=True)
    if built.returncode:
        print(built.stderr, file=sys.stderr)
        return 1
    actual = subprocess.run([str(binary)], capture_output=True)
    expected = subprocess.run([sys.executable, str(source)], capture_output=True)
    if actual.returncode or expected.returncode:
        print('execution failed:', actual.stderr, expected.stderr, file=sys.stderr)
        return 1
    if actual.stdout != expected.stdout:
        for index, (got, want) in enumerate(itertools.zip_longest(actual.stdout.splitlines(), expected.stdout.splitlines())):
            if got != want:
                print(f'first mismatch on line {index}: {got!r} != {want!r}')
                break
        return 1
    print(f'all {len(expected.stdout.splitlines())} string-limit observations match CPython')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
