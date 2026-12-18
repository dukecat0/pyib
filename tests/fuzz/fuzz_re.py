#!/usr/bin/env python3
"""Differential test for `re` on Unicode subjects, against CPython's `sre`.

pyib's engine is a Pike VM over code points (runtime/regex.c). This checks the
parts that used to be byte-wise and silently wrong on non-ASCII text -- `.`,
`\\w`/`\\d`/`\\s` and their negations, classes and ranges with non-ASCII
members, `\\b`, IGNORECASE, `re.ASCII` -- and lookahead, which the engine
answers with an anchored sub-run. Every observation is a character position or
a slice, so a byte offset leaking out shows up as a mismatch.

Patterns come from a small grammar over atoms that both engines accept, so a
case never tests a refusal; subjects mix ASCII, accented Latin, CJK, digits
from other scripts, Unicode spaces and an astral character. GPT-2's
pretokenizer pattern is included verbatim, since that is the pattern the
tokenizer example depends on.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import random
import re

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report

ALPHABET = ['a', 'b', 'Z', '_', '0', '7', ' ', '\n', '\t', '-', "'", '.', 'é', 'ñ', 'Ä', 'ß',
            '中', '文', '٣', '５', ' ', ' ', '🙂', 'K', 'k', 'K', 'ſ', 's', 'S']
ATOMS = ['a', 'b', 'é', '中', '.', r'\w', r'\W', r'\d', r'\D', r'\s', r'\S', '[a-z]', '[^a-z]',
         '[à-ÿ]', '[^\\s\\w]', '[\\d_]', '[中文]', r'é', r'\x41', 'k', 's', '[k]', '[^\\W\\d_]']
GPT2 = r"""'s|'t|'re|'ve|'m|'ll|'d| ?[^\W\d_]+| ?\d+| ?(?:[^\s\w]|_)+|\s+(?!\S)|\s+"""


def pattern(rng: random.Random, depth: int = 0) -> str:
    parts = []
    for _ in range(rng.randrange(1, 4)):
        kind = rng.randrange(10 if depth < 2 else 6)
        if kind < 5:
            atom = rng.choice(ATOMS)
        elif kind == 5:
            atom = rng.choice([r'\b', r'\B', '^', '$'])
        elif kind in (6, 7):
            atom = '(?:' + pattern(rng, depth + 1) + '|' + pattern(rng, depth + 1) + ')'
        elif kind == 8:
            atom = '(' + pattern(rng, depth + 1) + ')'
        else:
            atom = rng.choice(['(?=', '(?!']) + pattern(rng, depth + 1).replace('(', '(?:').replace('(?:?', '(?') + ')'
        # A repeat over something that can match empty is where sre and the
        # NFA choose differently (runtime/regex.c's header); not generated.
        if kind != 5 and rng.random() < 0.4 and re.fullmatch(atom, '') is None:
            atom += rng.choice(['*', '+', '?', '*?', '+?', '{1,2}'])
        parts.append(atom)
    return ''.join(parts)


def program() -> str:
    rng = random.Random(20261126)
    cases = []
    subjects = [''.join(rng.choices(ALPHABET, k=rng.randrange(14))) for _ in range(60)]
    subjects += ["Hello, my dog is cute.  It's 42 años   ok\n", "naïve café 中文 ５٣ x_y   end"]
    for subject in subjects[-2:]:
        cases.append((GPT2, 0, subject))
    while len(cases) < 900:
        text = pattern(rng)
        flags = rng.choice([0, 0, re.IGNORECASE, re.ASCII, re.IGNORECASE | re.ASCII])
        try:
            re.compile(text, flags)
        except re.error:
            continue
        cases.append((text, flags, rng.choice(subjects)))
    lines = ['import re', 'cases = ['] + [f'    {case!r},' for case in cases] + [
        ']',
        'for text, flags, subject in cases:',
        '    p = re.compile(text, flags)',
        '    print(p.findall(subject))',
        '    m = p.search(subject)',
        '    if m is None:',
        '        print(None)',
        '    else:',
        '        print(repr(m.group(0)), m.start(), m.end(), m.span(), m.groups())',
        '    print(repr(p.sub("<\\\\g<0>>", subject)), p.split(subject))',
        '    print(p.match(subject) is None, p.fullmatch(subject) is None)',
    ]
    return '\n'.join(lines) + '\n'


def main() -> int:
    got, want = outputs("fuzz_re", program())
    return report(got, want, "re observations", limit=5)


if __name__ == '__main__':
    raise SystemExit(main())
