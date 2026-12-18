#!/usr/bin/env python3
"""Differential test for `json.loads` against CPython's decoder.

Two corpora. Well-formed documents come from `json.dumps` of random nested
values -- every scalar kind, ints either side of 2**53, floats that need all
17 digits, strings with escapes, non-ASCII and astral characters -- printed
back with random whitespace and with `ensure_ascii` both ways, so the decoder
sees `\\u` escapes and surrogate pairs as well as raw UTF-8. Malformed ones are
those documents with one character deleted, duplicated or replaced, which is
what reaches every error path and checks the line, column and char offset each
message reports.

Three shapes are left out because pyib cannot or should not match them: a
document that decodes to a lone surrogate (a pyib str is UTF-8 and the
program stops instead), and a trailing comma or a document ending part way
through a `\\u` escape, whose messages changed in Python 3.13 (runtime/json.c
follows 3.12).

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import json
import random
import re

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report

ALPHABET = ['a', 'Z', ' ', '"', '\\', '/', '\n', '\t', '\x01', '\x1f', 'é', 'ß', '中', '🙂', ' ', '\x7f']
REPLACEMENTS = list('{}[]:,"\\ 0123456789-+.eEtfnulINa') + ['\n', '\t', 'é']


def value(rng: random.Random, depth: int) -> object:
    kind = rng.randrange(10 if depth < 4 else 7)
    if kind == 0:
        return None
    if kind == 1:
        return rng.random() < 0.5
    if kind == 2:
        return rng.choice([0, 1, -1, 2**53 - 1, -(2**53 - 1), 2**53, -(2**53), 10**30, rng.randrange(-10**6, 10**6)])
    if kind == 3:
        return rng.choice([0.0, -0.0, 0.1, 1e-05, 1e300, 5e-324, 1.7976931348623157e308, rng.uniform(-1e6, 1e6), rng.random()])
    if kind in (4, 5, 6):
        return ''.join(rng.choices(ALPHABET, k=rng.randrange(8)))
    if kind in (7, 8):
        return [value(rng, depth + 1) for _ in range(rng.randrange(5))]
    return {''.join(rng.choices(ALPHABET, k=rng.randrange(5))): value(rng, depth + 1) for _ in range(rng.randrange(5))}


def document(rng: random.Random) -> str:
    text = json.dumps(value(rng, 0), ensure_ascii=rng.random() < 0.5,
                      indent=rng.choice([None, None, 0, 2, '\t']),
                      separators=rng.choice([None, (',', ':'), (' , ', ' : ')]))
    if rng.random() < 0.3:
        text = rng.choice([' ', '\n', '\r\n', '\t']) + text + rng.choice(['', ' ', '\n'])
    return text


def mutate(rng: random.Random, text: str) -> str:
    if not text:
        return rng.choice(REPLACEMENTS)
    at = rng.randrange(len(text))
    action = rng.randrange(3)
    if action == 0:
        return text[:at] + text[at + 1:]
    if action == 1:
        return text[:at] + text[at] + text[at:]
    return text[:at] + rng.choice(REPLACEMENTS) + text[at + 1:]


def has_surrogate(decoded: object) -> bool:
    if isinstance(decoded, str):
        return any(0xD800 <= ord(c) <= 0xDFFF for c in decoded)
    if isinstance(decoded, list):
        return any(has_surrogate(v) for v in decoded)
    if isinstance(decoded, dict):
        return any(has_surrogate(k) or has_surrogate(v) for k, v in decoded.items())
    return False


def usable(text: str) -> bool:
    # Messages that changed in Python 3.13: a trailing comma, and a document
    # that ends inside a `\\u` escape.
    if re.search(r',[ \t\n\r]*[\]}]', text) or re.search(r'\\u[0-9a-fA-F]{0,4}$', text):
        return False
    try:
        return not has_surrogate(json.loads(text))
    except ValueError:
        return True


def program() -> str:
    rng = random.Random(20261126)
    cases = ['', ' ', '-', '-0', '-01', '1.', '1.e5', '1e', '1e+', '1E-2', '.5', '+1', '0x1',
             'NaN', '-NaN', 'Infinity', '-Infinity', 'infinity', 'nul', 'true false',
             '"\\ud83d\\ude00"', '"\\uD834\\uDD1E"', '"\\u00e9\\u0041"', '"\\u12"', '"\\u123',
             '"\\u1234', '"\\u1234"', '"\\', '"\\"', '[', '{', '{"a"', '{"a":', '{"a":1',
             '[1', '[1,', '﻿[]', '[] x', '{"a":1,"a":2}', '1' * 4300, '1' * 4301,
             '-' + '9' * 4301, '9007199254740991', '9007199254740992', '-9007199254740993',
             '123456789012345678', '1.0000000000000002', '2.2250738585072014e-308',
             '[[[[[[[[[[[[[[[[[[[[[]]]]]]]]]]]]]]]]]]]]]', '"tab\there"', '"\x00"']
    while len(cases) < 1500:
        text = document(rng)
        cases.append(text)
        for _ in range(3):
            text = mutate(rng, text)
            cases.append(text)
    cases = [case for case in cases if usable(case)]
    lines = ['import json', 'cases = ['] + [f'    {case!r},' for case in cases] + [
        ']',
        'for text in cases:',
        '    try:',
        '        print(repr(json.loads(text)))',
        '    except ValueError as error:',
        '        print("ValueError:", error)',
    ]
    return '\n'.join(lines) + '\n'


def main() -> int:
    got, want = outputs("fuzz_json", program())
    return report(got, want, "json.loads observations", limit=5)


if __name__ == '__main__':
    raise SystemExit(main())
