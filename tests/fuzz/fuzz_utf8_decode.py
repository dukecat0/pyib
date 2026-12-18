#!/usr/bin/env python3
"""Differential test for `bytes.decode("utf-8", errors)` against CPython.

`pyib_bytes_decode_utf8` (runtime/builtins.c) reimplements CPython's UTF-8
decoder: which sequences are well-formed (no overlongs, surrogates or values
past U+10FFFF), how far one invalid run extends -- the run one U+FFFD replaces
under `errors="replace"` -- and the exact UnicodeDecodeError text, positions
included, under `errors="strict"`. Random byte strings weighted toward lead
and continuation bytes reach every branch; GPT-2 decodes generated tokens
with `errors="replace"`, which is why the rule has to be exact.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import random

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report

INTERESTING = [0x00, 0x41, 0x7F, 0x80, 0x8F, 0x90, 0x9F, 0xA0, 0xBF, 0xC0, 0xC1, 0xC2, 0xDF,
               0xE0, 0xE1, 0xEC, 0xED, 0xEE, 0xEF, 0xF0, 0xF1, 0xF3, 0xF4, 0xF5, 0xFF]


def program() -> str:
    rng = random.Random(20261126)
    cases = [list("héllo 中文🙂".encode())]
    for _ in range(1500):
        cases.append([rng.choice(INTERESTING) if rng.random() < 0.8 else rng.randrange(256)
                      for _ in range(rng.randrange(7))])
    # Tuples, so each case is one constant: 800 nested list literals before a
    # `try` hit an unrelated AOT lowering bug ("exception handler target is
    # not a block leader").
    lines = ['cases = ['] + [f'    {tuple(case)!r},' for case in cases] + [
        ']',
        'for raw in cases:',
        '    data = bytes(raw)',
        '    print(repr(data.decode("utf-8", errors="replace")), repr(data.decode("utf-8", "ignore")))',
        '    try:',
        '        print(repr(data.decode()))',
        '    except ValueError as error:',
        '        print("ValueError:", error)',
    ]
    return '\n'.join(lines) + '\n'


def main() -> int:
    got, want = outputs("fuzz_utf8_decode", program())
    return report(got, want, "UTF-8 decode observations", limit=5)


if __name__ == '__main__':
    raise SystemExit(main())
