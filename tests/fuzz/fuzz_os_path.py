#!/usr/bin/env python3
"""Differential test for pyib's `os.path` builtins.

Generates path-shaped inputs, emits a program that prints every result, then
compares pyib's native output against CPython's. Hand-written cases do not find
the failures that matter here: a wrong path function returns a plausible string
rather than crashing, so the only reliable check is agreeing with CPython over a
corpus that includes the awkward shapes -- absolute components mid-join, `..`
against the root, repeated and trailing separators, and the two-leading-slash
rule that POSIX leaves implementation-defined.

Run directly; `run_compare.py` does not pick it up (it takes no `main.py` form
and generates its own program).
"""
from __future__ import annotations

import itertools

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report

# Fragments chosen to hit the documented corner cases rather than to look
# realistic: empty strings, bare and doubled separators, `.`/`..`, and trailing
# separators all change the result in ways that are easy to get wrong.
ATOMS = [
    "",
    "a",
    "ab",
    ".",
    "..",
    "/",
    "//",
    "///",
    "/a",
    "a/",
    "a//b",
    "/a/b",
    "//a",
    "a/./b",
    "a/../b",
    "../a",
    "/..",
    "/../a",
    "a/b/",
    ".hidden",
]


def single_arg_cases() -> list[str]:
    cases = list(ATOMS)
    cases += [a + b for a, b in itertools.product(["", "/", "a/"], ["", "..", "x"])]
    return sorted(set(cases))


def join_cases() -> list[tuple[str, ...]]:
    small = ["", "a", "/b", "b/", ".", "..", "//c"]
    pairs = [(a, b) for a, b in itertools.product(small, small)]
    triples = [(a, b, c) for a, b, c in itertools.product(["a", "/a", ""], small, ["c", "/c"])]
    return pairs + triples


# Every `os.path` function taking one path and returning a value that prints.
# Adding a row here is how a new one earns its coverage; the corpus above
# already contains the shapes that break path code.
SINGLE_ARG_FUNCTIONS = ("basename", "dirname", "normpath", "split", "splitext", "isabs")


def build_program() -> str:
    lines = ["import os.path", ""]
    for case in single_arg_cases():
        for fn in SINGLE_ARG_FUNCTIONS:
            lines.append(f"print(os.path.{fn}({case!r}))")
    for args in join_cases():
        rendered = ", ".join(repr(a) for a in args)
        lines.append(f"print(os.path.join({rendered}))")
    return "\n".join(lines) + "\n"


def main() -> int:
    program = build_program()
    calls = [line[len("print(") : -1] for line in program.splitlines() if line.startswith("print(")]
    got, want = outputs("fuzz_os_path", program)
    return report(
        got, want, "os.path cases", limit=40,
        describe=lambda i: f"case {i} {calls[i] if i < len(calls) else '<extra line>'}",
    )

if __name__ == "__main__":
    raise SystemExit(main())
