#!/usr/bin/env python3
"""The specification for how `runtime/arrays.c` must print a float64 array.

Not a test of pyib: this is the *model* `runtime/array_format.c` was written
against, and the readable copy of it. `tests/fuzz_numpy_repr.py` checks the C
against numpy and imports `corpus` from here; running this file directly checks
the model itself, which is what it is for when the C and numpy disagree and the
question is which of the two rules is wrong.

It lives in `numpy_support/` rather than `tests/` so `run_compare.py` does not
collect it as a test -- a subdirectory is only collected through a `main.py`.

Why a model at all. numpy's printing is not "format each element": it is a pass
over the whole array that picks *one* notation, *one* precision and *one* column
width for every element, and those choices are visible in the first line of a
differential test. `np.array([1, 2.5])` prints `[1.  2.5]` -- the `1.` carries a
trailing space so its decimal point lines up. Guessing that is how a numpy
subset ends up plausibly wrong, which is the outcome DESIGN.md#standard-library's rule exists to
prevent.

Reading numpy's `_core/arrayprint.py` gives the rules; running them gives the
confidence. What the check below establishes is that the whole of numpy's
`FloatingFormat` collapses, for the contiguous float64 case, into:

  * two `snprintf` conversions, `%.8f` and `%.8e`
  * a trailing-zero trim that keeps the point (numpy's `trim='.'`)
  * one pass for the common width, and for `%e` the common precision and
    common exponent width
  * a greedy wrap at 75 columns

which is a page of C, not a port of a Python module. `precision=8` is numpy's
default and `unique=True` never needs more than 8 decimals once capped, so the
"shortest round-trip" search in `pyib_format_number` is not wanted here -- this
is the one place where pyib prints a double *differently* from CPython, on
purpose: `print(np.array([0.1 + 0.2]))` is `[0.3]`.

Run it with a numpy on the path:

    python3.12 tests/numpy_support/repr_model.py
"""

from __future__ import annotations

import random
import struct
import sys

INF = float("inf")
NAN = float("nan")

# numpy's defaults: `precision`, `linewidth`, and the threshold above which an
# array is summarised with `...` rather than printed whole.
PRECISION = 8
LINE_WIDTH = 75
SUMMARY_THRESHOLD = 1000


def is_finite(v: float) -> bool:
    return v == v and abs(v) != INF


def non_finite_text(v: float) -> str:
    if v != v:
        return "nan"
    return "inf" if v > 0 else "-inf"


def decimals_needed(v: float, conversion: str) -> int:
    """How many decimals this value keeps after the trim, capped at PRECISION.

    numpy asks dragon4 for the shortest digit string that reads back as `v`
    and then caps it at `precision`. Formatting at the cap and stripping the
    zeros the value did not need reaches the same answer, because a double
    never needs *fewer* digits than its shortest unique form and the strip is
    exactly what removes the surplus.
    """
    text = ("%." + str(PRECISION) + conversion) % v
    mantissa = text.split("e")[0] if conversion == "e" else text
    return len(mantissa.rstrip("0").partition(".")[2])


def use_exponent(values: list[float]) -> bool:
    """numpy's `FloatingFormat.fillFormat`, transcribed.

    Exponential notation when the largest magnitude is big, the smallest is
    small, or the two are far enough apart that one shared positional format
    cannot show both. Zeros and non-finites do not vote.
    """
    magnitudes = [abs(v) for v in values if is_finite(v) and v != 0]
    if not magnitudes:
        return False
    largest, smallest = max(magnitudes), min(magnitudes)
    return largest >= 1e8 or smallest < 1e-4 or largest / smallest > 1000.0


def format_exponential(values: list[float]) -> list[str]:
    precision = max(
        (decimals_needed(v, "e") for v in values if is_finite(v)), default=0
    )
    # The exponent is padded to the widest one present, never below two digits,
    # so `[1e-5, 1e-200]` prints `1.e-005` beside `1.e-200`.
    exponent_width = 2
    mantissas: list[tuple[str, int] | None] = []
    for v in values:
        if not is_finite(v):
            mantissas.append(None)
            continue
        mantissa, _, exponent = (("%." + str(precision) + "e") % v).partition("e")
        if precision == 0:
            mantissa += "."  # trim='.' keeps the point with no decimals behind it
        exponent_width = max(exponent_width, len(str(abs(int(exponent)))))
        mantissas.append((mantissa, int(exponent)))

    cells = []
    for v, formatted in zip(values, mantissas):
        if formatted is None:
            cells.append(non_finite_text(v))
        else:
            mantissa, exponent = formatted
            sign = "+" if exponent >= 0 else "-"
            cells.append(f"{mantissa}e{sign}{abs(exponent):0{exponent_width}d}")
    width = max(len(c) for c in cells)
    return [c.rjust(width) for c in cells]


def format_positional(values: list[float]) -> list[str]:
    # Split each number at its point so the columns can be sized separately:
    # the head carries the sign, so a negative anywhere widens every element.
    heads: list[str] = []
    tails: list[str] = []
    split: list[tuple[str, str] | None] = []
    for v in values:
        if not is_finite(v):
            split.append(None)
            continue
        head, _, tail = ("%.*f" % (PRECISION, v)).rstrip("0").partition(".")
        heads.append(head)
        tails.append(tail)
        split.append((head, tail))

    head_width = max((len(h) for h in heads), default=0)
    tail_width = max((len(t) for t in tails), default=0)
    width = head_width + 1 + tail_width
    for v in values:
        if not is_finite(v):
            width = max(width, len(non_finite_text(v)))

    cells = []
    for v, parts in zip(values, split):
        if parts is None:
            cells.append(non_finite_text(v).rjust(width))
        else:
            head, tail = parts
            cells.append((head.rjust(head_width) + "." + tail.ljust(tail_width)).rjust(width))
    return cells


def wrap(cells: list[str]) -> str:
    """numpy's `_formatArray`: greedy fill, continuation indented under the
    bracket, and the column padding dropped from a line that ends in it."""
    line = "["
    lines: list[str] = []
    for index, cell in enumerate(cells):
        piece = cell if index == 0 else " " + cell
        # `- 1` reserves the column the closing bracket will take: numpy breaks
        # a line that would land exactly on `LINE_WIDTH`, not one past it.
        if index and len(line) + len(piece) > LINE_WIDTH - 1:
            lines.append(line.rstrip())
            line = " " + cell
        else:
            line += piece
    lines.append(line + "]")
    return "\n".join(lines)


# How many elements from each end a summary keeps.
EDGE_ITEMS = 3


def format_array(values: list[float]) -> str:
    """`str(np.array(values, dtype=np.float64))` for a 1-D array."""
    if not values:
        return "[]"
    # Above the threshold numpy prints the corners and an ellipsis -- and picks
    # its notation, precision and width from *those* elements rather than from
    # the whole array. So the summary is taken first and everything downstream
    # sees only what will be printed: `np.arange(1200)` is four columns wide
    # because 1199 is, not six because some hidden element might have been.
    #
    # The ellipsis is a cell like any other for the wrap, and unlike any other
    # in that it is not padded to the common width.
    ellipsis_at = None
    if len(values) > SUMMARY_THRESHOLD:
        ellipsis_at = EDGE_ITEMS
        values = values[:EDGE_ITEMS] + values[-EDGE_ITEMS:]
    cells = (
        format_exponential(values) if use_exponent(values) else format_positional(values)
    )
    if ellipsis_at is not None:
        cells = cells[:ellipsis_at] + ["..."] + cells[ellipsis_at:]
    return wrap(cells)


def corpus(count: int, seed: int) -> list[list[float]]:
    """Hand-picked shapes first, then generated ones.

    The generated third that is random *bit patterns* is the part that matters:
    it reaches the exponents and the digit counts no hand-written case thinks
    of, which is where the common-width rules break. Same reasoning as
    `tests/fuzz_float_repr.py`.
    """
    cases: list[list[float]] = [
        [1.0, 2.0, 3.0],
        [1.0, 2.5],                       # the pad that aligns the point
        [0.0, 0.0],
        [-0.0],
        [100000.0],                       # positional, keeps a bare point
        [1e8],                            # the largest-magnitude switch
        [99999999.0],
        [0.0001],                         # positional; 1e-5 is not
        [1e-5],
        [0.001, 2.0],                     # the ratio switch, not the magnitude
        [1e20, 1.0],
        [1e-20, 1.0],
        [1e100],
        [123456789.0],
        [1 / 3, 2 / 3],
        [0.1 + 0.2],                      # `[0.3]`: precision 8, not shortest-repr
        [1.0000000049],                   # rounds away at the cap
        [1.00000001],                     # exactly the cap
        [3.14159265358979],
        [-1.0, 2.0, -3.5],                # sign widens the head column
        [NAN, INF, -INF, 1.0],
        [NAN, 1.0],
        [INF, 2.5],
        [123.456, 1e8],                   # common precision, not per element
        [1e-5, 1e-200],                   # common exponent width
        [0.5, 0.25, 0.125],
        list(range(30)),                  # wraps
        [float(i) for i in range(200)],   # wraps a lot
        # The summary threshold, from both sides. 1000 prints whole; 1001 is the
        # first that does not, and the width comes from the elements that
        # survive rather than from the array.
        [float(i) for i in range(1000)],
        [float(i) for i in range(1001)],
        [float(i) for i in range(1200)],
        [i / 1199 for i in range(1200)],  # summarised *and* exponential
        [1e300] + [float(i) for i in range(1200)],  # the hidden giant is not measured
    ]
    rng = random.Random(seed)
    choices = [0.0, 1.0, -1.0, 0.5, 1e-4, 1e-5, 1e8, 1e-8, 123.456, -0.0, NAN, INF, -INF]
    for _ in range(count):
        # Long arrays are where the wrap is exercised; short ones are where the
        # column widths are. Weighted so both happen often.
        # Long arrays are where the wrap is exercised, and past 1000 is where
        # the *summary* is -- which changes which elements are measured, so it
        # gets its own slice of the corpus rather than being left to chance.
        if rng.random() < 0.05:
            n = rng.randint(SUMMARY_THRESHOLD + 1, SUMMARY_THRESHOLD + 400)
        elif rng.random() < 0.75:
            n = rng.randint(1, 24)
        else:
            n = rng.randint(25, 300)
        kind = rng.random()
        if kind < 0.35:
            cases.append([rng.uniform(-1000, 1000) for _ in range(n)])
        elif kind < 0.6:
            cases.append([rng.choice(choices) for _ in range(n)])
        else:
            cases.append(
                [
                    struct.unpack("<d", struct.pack("<Q", rng.getrandbits(64)))[0]
                    for _ in range(n)
                ]
            )
    return cases


def main() -> int:
    try:
        import numpy as np
    except ImportError:
        print("repr_model: numpy not importable; nothing to check against")
        return 0

    cases = corpus(30000, seed=7)
    mismatches = 0
    for values in cases:
        array = np.array(values, dtype=np.float64)
        expected = str(array)
        actual = format_array(list(array))
        if expected != actual:
            mismatches += 1
            if mismatches <= 8:
                print(f"MISMATCH {values!r}")
                print(f"   numpy {expected!r}")
                print(f"   model {actual!r}")

    print(f"repr_model: {len(cases) - mismatches}/{len(cases)} arrays match numpy {np.__version__}")
    return 1 if mismatches else 0


if __name__ == "__main__":
    sys.exit(main())
