#!/usr/bin/env python3
"""Differential test for `statistics` against CPython's exact arithmetic.

`runtime/stats.c` claims to match CPython's `statistics` to the last digit by
computing on rationals and rounding once, the way the Fraction-based module
does. That is a claim about corners, not about the average case: alignment
spreads of two thousand bits, sums that carry through a dozen limbs, means
that land exactly on a power of two. Hand-picked cases cover the famous
divergences (`mean([0.1, 0.2, 0.3])` is `0.2`, where naive summation gives
`0.20000000000000004`) and the shape boundaries; random datasets -- mixed
magnitudes, all-int, all-float, negatives -- do the sweeping.

NO ALLOWED DIVERGENCE. A mismatch names the dataset and the function, so a
failure can be replayed directly.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness and does not
try to compile it as a test.
"""
from __future__ import annotations

import random
import statistics

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report


def datasets() -> list[tuple[str, list]]:
    """Named corpora: hand-picked corners plus randomized shapes."""
    rng = random.Random(20260826)
    out: list[tuple[str, list]] = [
        ("tenths", [0.1, 0.2, 0.3]),
        ("small_ints", [1, 2, 3]),
        ("even_ints", [4, 1, 3, 2]),
        ("negatives", [-3, -2, -1, 0, 1]),
        ("textbook", [2, 4, 4, 4, 5, 5, 7, 9]),
        # Whole floats: mean must stay float even when exact.
        ("whole_floats", [1.0, 2.0, 3.0]),
        # Two-value even median, and its odd twin.
        ("pair", [1, 3]),
        ("single", [7]),
        # Wide exponent spread: forces multi-limb alignment.
        ("wide", [1e300, 1e-300, 1.0, -1.0, 5e-324, 1e308 / 1e308 * 2]),
        ("bools", [True, True, False]),
        ("float_quartet", [0.1, 0.2, 0.3, 0.4]),
    ]
    shapes = 40
    for k in range(shapes):
        size = rng.choice([2, 3, 5, 8, 17, 50, 121])
        kind = rng.choice(["int", "float", "mixed", "wide", "tiny"])
        if kind == "int":
            data = [rng.randint(-(10**15), 10**15) for _ in range(size)]
        elif kind == "float":
            data = [rng.uniform(-1e6, 1e6) for _ in range(size)]
        elif kind == "mixed":
            data = [rng.choice([rng.randint(-1000, 1000), rng.uniform(-100, 100)])
                    for _ in range(size)]
        elif kind == "wide":
            data = [rng.uniform(-1, 1) * 10.0 ** rng.randint(-300, 300)
                    for _ in range(size)]
        else:
            data = [rng.uniform(-1, 1) * 10.0 ** rng.randint(-320, -300)
                    for _ in range(size)]
        out.append((f"gen_{kind}_{size}_{k}", data))
    return out


FUNCS = ["mean", "fmean", "median", "median_low", "median_high",
         "pvariance", "variance", "pstdev", "stdev"]


def applicable(data: list) -> list[str]:
    """The calls CPython completes on `data`; the ones it raises on are left out.

    A raise ends the program -- pyib's statistics errors are traps, which
    `except` cannot catch -- and it used to end both runs on the first one,
    `variance` of "single". The comparison of what had printed so far passed,
    so no dataset after it was ever checked."""
    kept = []
    for fn in FUNCS:
        try:
            getattr(statistics, fn)(data)
        except (statistics.StatisticsError, OverflowError, ZeroDivisionError):
            continue
        kept.append(fn)
    return kept


def build_program(corpora: list[tuple[str, list]]) -> str:
    lines = ["import statistics"]
    for name, data in corpora:
        literal = "[" + ", ".join(repr(v) for v in data) + "]"
        lines.append(f"# {name}")
        lines.append(f"xs = {literal}")
        for fn in applicable(data):
            lines.append(f"print(statistics.{fn}(xs))")
    return "\n".join(lines) + "\n"


def main() -> int:
    corpora = datasets()
    labels = [f"{name}.{fn}" for name, data in corpora for fn in applicable(data)]
    skipped = len(corpora) * len(FUNCS) - len(labels)
    print(f"{skipped} calls that raise in CPython left out")
    got, want = outputs("fuzz_statistics", build_program(corpora))
    return report(
        got, want, "statistics results",
        describe=lambda i: labels[i] if i < len(labels) else f"line {i}",
    )

if __name__ == "__main__":
    raise SystemExit(main())
