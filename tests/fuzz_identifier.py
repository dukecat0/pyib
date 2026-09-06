#!/usr/bin/env python3
"""Differential test for `.isidentifier()` over the whole of Unicode.

`isidentifier` is the one `str.is*()` method that is a *grammar* rather than a
character class: a first character from XID_Start, and every later one from
XID_Continue. So a per-character sweep is not enough on its own -- it has to
sweep each code point in *both positions*, because the two tables differ and a
version that read the wrong one would pass a first-position-only test on every
character where they agree, which is most of them.

That is what this does. For each code point it asks two questions:

    chr(cp).isidentifier()          -- may it start an identifier?
    ("a" + chr(cp)).isidentifier()  -- may it continue one?

which are also exactly the probes `runtime/gen_case_tables.py` builds the two
tables from. That is deliberate and it is not circular: the generator asks the
*build machine's* CPython at table-generation time, and this asks the *test
machine's* CPython at test time, through the compiled binary. A table generated
against a different Unicode version than the one being compared to shows up
here, which is the whole reason the case tables are checked the same way.

The corpus below adds the shapes a per-character sweep cannot reach: position
mattering (`a1` against `1a`), the underscore, an empty string, and strings
whose characters are individually fine but whose order is not.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness and does not
try to compile it as a test.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path


def code_points() -> list[str]:
    """Every code point that can start or continue an identifier, plus a
    sample of those that can do neither.

    Surrogates are skipped: they cannot round-trip through UTF-8, so a program
    containing one is not something pyib should be asked to compile.

    The negatives are sampled rather than swept because there are a million of
    them and they are all the same answer; the positives are swept in full,
    because they are the ones a mis-packed range would move.
    """
    chars = []
    for cp in range(0x110000):
        if 0xD800 <= cp <= 0xDFFF:
            continue
        ch = chr(cp)
        if ch.isidentifier() or ("a" + ch).isidentifier():
            chars.append(ch)
        elif cp % 997 == 0:
            chars.append(ch)
    return chars


def shapes() -> list[str]:
    """Multi-character strings, for the part of the rule that is about order.

    Every one of these is built from characters that are individually
    unremarkable; what is being checked is which position they are in.
    """
    return [
        "", "_", "__", "a", "A", "z", "_1", "a1", "1a", "1", "12",
        "ab", "a_b", "_a_", "a b", " a", "a ", "a-b", "a.b", "a+b",
        "if", "class", "None", "True", "print", "self",
        "café", "naïve", "Ünicode", "中文", "変数", "переменная",
        "é", "́e", "à", "éx", "xé",
        "Ⅰ", "Ⅰa", "aⅠ",
        "\U00010400", "\U00010400a", "a\U00010400",
        "²", "a²", "٠", "a٠",
        "·", "a·", "l·l",
        "﻿", "a﻿", "a‌", "a‍",
        "\t", "a\tb", "\n", "a\n",
    ]


def build_program(chars: list[str]) -> str:
    lines = ["parts = ["]
    lines += [f"    {ch!r}," for ch in chars]
    lines += [
        "]",
        "for p in parts:",
        # Both positions, from one list: the character alone answers "may it
        # start one", and prefixed with a plain start character it answers "may
        # it continue one".
        "    print(p.isidentifier(), ('a' + p).isidentifier())",
    ]
    return "\n".join(lines) + "\n"


def main() -> int:
    tests_dir = Path(__file__).resolve().parent
    project_root = tests_dir.parent
    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)
    source = artifacts / "fuzz_identifier_generated.py"
    binary = artifacts / "fuzz_identifier_generated"

    chars = code_points() + shapes()
    source.write_text(build_program(chars), encoding="utf-8")

    build = subprocess.run(
        [str(pyib), str(source), str(binary)], capture_output=True, text=True
    )
    if build.returncode != 0:
        print(build.stdout, build.stderr, file=sys.stderr)
        print(f"pyib failed to compile the {len(chars)} identifier cases")
        return 1

    native = subprocess.run(
        [str(binary)], capture_output=True, text=True, encoding="utf-8"
    )
    expected = subprocess.run(
        [sys.executable, str(source)], capture_output=True, text=True, encoding="utf-8"
    )

    if native.stdout == expected.stdout:
        print(f"all {len(chars)} identifier cases match CPython")
        return 0

    mine = native.stdout.splitlines()
    theirs = expected.stdout.splitlines()
    shown = 0
    for index, (got, want) in enumerate(zip(mine, theirs)):
        if got != want:
            subject = chars[index] if index < len(chars) else "?"
            print(f"{subject!r}: pyib {got!r}, CPython {want!r}")
            shown += 1
            if shown == 20:
                break
    if len(mine) != len(theirs):
        print(f"line count differs: pyib {len(mine)}, CPython {len(theirs)}")
    print(f"{sum(a != b for a, b in zip(mine, theirs))} identifier cases differ")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
