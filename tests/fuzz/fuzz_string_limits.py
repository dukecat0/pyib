#!/usr/bin/env python3
"""Deterministic differential coverage of split/rsplit/replace limits."""
from __future__ import annotations
import random

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report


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
    got, want = outputs("fuzz_string_limits", program(), raw=True)
    return report(got, want, "string-limit observations", limit=1)

if __name__ == '__main__':
    raise SystemExit(main())
