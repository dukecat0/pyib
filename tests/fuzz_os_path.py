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
import subprocess
import sys
from pathlib import Path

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
    root = Path(__file__).resolve().parent.parent
    pyib = root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    work = root / "tests" / ".pyib_artifacts"
    work.mkdir(exist_ok=True)
    source = work / "fuzz_os_path_generated.py"
    binary = work / "fuzz_os_path_generated"
    program = build_program()
    source.write_text(program, encoding="utf-8")

    compiled = subprocess.run(
        [str(pyib), str(source), str(binary)], capture_output=True, text=True
    )
    if compiled.returncode != 0:
        print("pyib failed to compile the generated program:", file=sys.stderr)
        print(compiled.stderr.strip(), file=sys.stderr)
        return 1

    expected = subprocess.run(
        [sys.executable, str(source)], capture_output=True, text=True
    ).stdout.splitlines()
    actual = subprocess.run([str(binary)], capture_output=True, text=True).stdout.splitlines()

    calls = [line[len("print(") : -1] for line in program.splitlines() if line.startswith("print(")]
    mismatches = []
    first_index = None
    for i, (call, want, got) in enumerate(itertools.zip_longest(calls, expected, actual)):
        if want != got:
            if first_index is None:
                first_index = i
            mismatches.append(
                f"  case {i}: {call}\n    cpython: {want!r}\n    pyib:    {got!r}"
            )

    total = len(calls)
    if mismatches:
        # The index of the first differing case, not just the count: a run
        # starting at a round number is a limit being hit, which looks nothing
        # like a path rule being wrong.
        print(f"{len(mismatches)} of {total} cases differ, first at case {first_index}:\n")
        print("\n".join(mismatches[:40]))
        if len(mismatches) > 40:
            print(f"  ... and {len(mismatches) - 40} more")
        return 1

    print(f"all {total} os.path cases match CPython")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
