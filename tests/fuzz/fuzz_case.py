#!/usr/bin/env python3
"""Differential test for the six case methods over the whole of Unicode.

`.upper()`, `.lower()`, `.title()`, `.capitalize()`, `.swapcase()` and `.casefold()`.

The case tables in `runtime/case_tables.h` are generated from CPython's own
database by `runtime/gen_case_tables.py`, so the two agree by construction --
but only for the Python that generated them. This sweeps every code point with
a case mapping and compares, which is what turns "generated from CPython" from
a claim into a check: regenerating against a different Unicode version, or
mis-packing a range, shows up here rather than as a handful of wrong characters
in someone's output.

Covers the 102 expansions too, where one code point becomes several -- `ß`
uppercases to `SS`, `İ` lowercases to `i` plus a combining dot -- since those
take a different path through the runtime than the simple ranges.

`.title()` and `.capitalize()` read a *third* table: titlecase is not
uppercase, and U+01C4 is the difference -- it uppercases to itself and
titlecases to U+01C5. Built on `.upper()` they would answer a different
character rather than refuse, which is the failure this project cares about
most.

The `word_shapes` corpus below is the one that earns its place. A per-character
sweep of the sigma rule passed while `"A'\u03a3".lower()` was wrong: the
apostrophe is Case_Ignorable through `Word_Break`, not through a general
category, and the generator only had the categories. Nothing shorter than three
characters can show it.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness and does not
try to compile it as a test.
"""
from __future__ import annotations

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report



def cased_code_points() -> list[str]:
    """Every code point whose case mapping is not the identity.

    Surrogates are skipped: they cannot round-trip through UTF-8, so a program
    containing one is not something pyib should be asked to compile.
    """
    return [
        chr(cp)
        for cp in range(0x110000)
        if not (0xD800 <= cp <= 0xDFFF)
        and (
            chr(cp).upper() != chr(cp)
            or chr(cp).lower() != chr(cp)
            or chr(cp).casefold() != chr(cp)
        )
    ]


def sigma_contexts() -> list[str]:
    """Strings that exercise the one context-dependent mapping in Unicode.

    Greek capital sigma lowercases to final sigma at the end of a word and to
    ordinary sigma inside one. A per-character sweep cannot see that, so the
    corpus above would pass with the rule missing entirely -- which is exactly
    how it was missed the first time. Each side is drawn from the categories the
    rule turns on: cased letters, case-ignorable marks, and neither.
    """
    around = ["", "a", "Σ", "α", "́", "­", " ", ".", "1", "_"]
    return [
        before + "Σ" + after for before in around for after in around
    ] + [
        "ΣΊΣΥΦΟΣ",
        "ΟΔΥΣΣΕΥΣ",
        "ΣΣ",
        "Σ",
        "aΣ́b",
        "aΣ́",
    ]


def word_shapes() -> list[str]:
    """Multi-character strings, for the rules a per-character sweep cannot see.

    `.title()` decides per character whether the one before it was *cased*, and
    `.capitalize()` treats only the first specially, so both need words rather
    than characters. The pairs and triples below are drawn from the categories
    those rules turn on -- cased letters, titlecase letters, the case-ignorable
    marks and punctuation, expansions, and neither -- and the apostrophe and
    right single quote are in there because leaving them out is how the
    Case_Ignorable half of the sigma rule stayed missing.
    """
    atoms = [
        "A", "a", " ", "'", "\u2019", "-", "0", "ß", "\u0130", "\u0131",
        "\u01c4", "\u01c5", "\u01c6", "\u03a3", "\u03c2", "\u03c3",
        "\u0345", "\u03b1", "\u1f88", "\ufb00", "\ufb03", "\u05d0",
        "\u0300", "\u02d0", "\u1e9e", "\ua7b3", "\U00010400", "\U00010428",
    ]
    shapes = [a + b for a in atoms for b in atoms]
    shapes += [a + b + c for a in atoms for b in atoms for c in atoms[::4]]
    shapes += [
        "hello world", "o'brien the 3rd", "MiXeD cAsE", "  leading",
        "stra\u00dfe", "\u0130stanbul", "\u03a3o\u03c2", "A'\u03a3",
        "A\u2019\u03a3", "\u03b1\u03a3", "the quick brown fox",
    ]
    return shapes


def build_program(chars: list[str]) -> str:
    lines = ["parts = ["]
    lines += [f"    {ch!r}," for ch in chars]
    lines += [
        "]",
        "for p in parts:",
        "    print(p.upper(), p.lower(), p.title(), p.capitalize(), p.swapcase(), p.casefold())",
    ]
    return "\n".join(lines) + "\n"


def main() -> int:
    chars = cased_code_points() + sigma_contexts() + word_shapes()
    got, want = outputs("fuzz_case", build_program(chars))
    return report(got, want, "case mappings")

if __name__ == "__main__":
    raise SystemExit(main())
