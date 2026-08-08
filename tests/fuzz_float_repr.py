#!/usr/bin/env python3
"""Differential test for number rendering against CPython's `repr`.

CPython prints the shortest decimal that reads back as the same double.
`pyib_format_number` in `runtime/strings.c` finds that decimal by bisecting on
the digit count and asking libc to round-trip each candidate, which is a claim
about two things at once: that the search finds the true shortest form, and
that the fixed/exponent layout wrapped around it is the one CPython picks. Both
are cheap to get subtly wrong and invisible until someone prints the wrong
number, so this sweeps the format rather than a handful of examples.

The corpus is mostly random bit patterns, which is the only way to reach the
digit counts and exponents real programs never produce -- subnormals,
seventeen-digit values, exponents past 300. Hand-picked cases cover the
thresholds where the rendering changes shape, and where the classic examples
land.

THE ONE ALLOWED DIVERGENCE. pyib has a single number type, so it cannot tell
`42` from `42.0` and prints both as `42`. The oracle below strips CPython's
trailing `.0` for exactly that reason and for no other; every remaining
character must match. When a distinct integer tag lands, that strip is what
should be deleted to hold the compiler to the stricter rule.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness and does not
try to compile it as a test.
"""
from __future__ import annotations

import random
import struct
import subprocess
import sys
from pathlib import Path


def hand_picked() -> list[float]:
    """The values where the rendering changes shape, and the famous ones."""
    return [
        0.0, -0.0, 1.0, -1.0, 0.1, 0.2, 0.1 + 0.2, 1 / 3, 2 / 3,
        # Either side of the fixed/exponent thresholds, both ends.
        1e15, 1e16, 1e17, 9.999999999999999e15, 1234567890123456.0,
        0.001, 0.0001, 0.00001, 1e-4, 1e-5,
        # Where doubles stop being spaced under 1 apart, which is what the
        # whole-number fast path in pyib_format_number leans on.
        2.0 ** 53 - 1, 2.0 ** 53, 2.0 ** 53 + 2, -(2.0 ** 53),
        # The extremes of the format: subnormal, largest, smallest normal.
        5e-324, 1e-306, 2.2250738585072014e-308, 1.7976931348623157e308, 1e308,
        # Values whose shortest form is famously not their obvious one.
        1e22, 1e23, 9.109383632e-31, 6.02214076e23,
        3.141592653589793, 2.718281828459045,
    ]


def random_values(count: int) -> list[float]:
    rng = random.Random(20260801)
    values: list[float] = []
    # Random bit patterns: the widest reach into the format there is.
    while len(values) < count // 2:
        bits = rng.getrandbits(64)
        v = struct.unpack("<d", struct.pack("<Q", bits))[0]
        if v != v or v in (float("inf"), float("-inf")):
            continue
        values.append(v)
    # And the shapes programs actually hold: human-scale decimals, whole
    # numbers either side of the fast path's 1e16 bound, and a full sweep of
    # exponents.
    while len(values) < count:
        values.append(rng.uniform(-1e6, 1e6))
        values.append(float(rng.randint(-10 ** 17, 10 ** 17)))
        values.append(rng.uniform(-1, 1) * 10.0 ** rng.randint(-320, 300))
    return values


"""Literals per generated function.

One list of twenty thousand literals is a single basic block of twenty thousand
appends, and `clang -O2` is superlinear in the size of a function: measured on
this corpus, 2,000 values took 5s and 8,000 took 115s. Splitting the same values
across functions makes it linear -- 8,000 values drop from 129s to 18s -- and
anything from 50 to 500 per function measures the same, so this is picked for
few enough functions to keep the program readable.

The values are still literals in the bytecode, which is the point of the test:
`repr` round-trips exactly, so the constants the compiler reads are bit-for-bit
the ones the corpus chose. Reading them from a file at runtime would be faster
still and would test `float(s)` instead.
"""
CHUNK = 250


def build_program(values: list[float]) -> str:
    """Chunks of literals, each in its own function, called in order.

    The non-finite three have no literal spelling and are printed on their own.
    """
    lines: list[str] = []
    chunks = range(0, len(values), CHUNK)
    for index, start in enumerate(chunks):
        lines.append(f"def chunk_{index}():")
        lines.append("    values = [")
        lines += [f"        {v!r}," for v in values[start : start + CHUNK]]
        lines += ["    ]", "    for v in values:", "        print(v)"]
    lines += [f"chunk_{index}()" for index in range(len(chunks))]
    lines += [
        'print(float("inf"))',
        'print(float("-inf"))',
        'print(float("nan"))',
    ]
    return "\n".join(lines) + "\n"


def oracle(line: str) -> str:
    """CPython's line, less the one divergence the single number type forces."""
    return line[:-2] if line.endswith(".0") else line


def main() -> int:
    tests_dir = Path(__file__).resolve().parent
    project_root = tests_dir.parent
    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)
    source = artifacts / "fuzz_float_repr_generated.py"
    binary = artifacts / "fuzz_float_repr_generated"

    values = hand_picked() + random_values(20000)
    source.write_text(build_program(values), encoding="utf-8")

    build = subprocess.run(
        [str(pyib), str(source), str(binary)], capture_output=True, text=True
    )
    if build.returncode != 0:
        print(build.stdout, build.stderr, file=sys.stderr)
        print(f"pyib failed to compile the {len(values)} numbers")
        return 1

    native = subprocess.run([str(binary)], capture_output=True, text=True, encoding="utf-8")
    expected = subprocess.run(
        [sys.executable, str(source)], capture_output=True, text=True, encoding="utf-8"
    )

    got_lines = native.stdout.splitlines()
    want_lines = [oracle(line) for line in expected.stdout.splitlines()]
    if len(got_lines) != len(want_lines):
        print(f"pyib printed {len(got_lines)} lines, CPython {len(want_lines)}")
        return 1

    mismatches = [
        (i, g, w) for i, (g, w) in enumerate(zip(got_lines, want_lines)) if g != w
    ]
    if mismatches:
        print(f"{len(mismatches)} of {len(want_lines)} numbers differ from CPython")
        # Where the first one is, not only how many: consecutive mismatches
        # starting at a round index mean a bound was reached rather than a
        # value being rendered wrong.
        print(f"first mismatch at line {mismatches[0][0]}")
        for i, got, want in mismatches[:10]:
            print(f"  line {i}: pyib {got!r} != cpython {want!r}")
        return 1

    print(f"all {len(want_lines)} numbers match CPython")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
