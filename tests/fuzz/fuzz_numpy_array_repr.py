#!/usr/bin/env python3
"""Differential test for `repr` of ndarrays against NumPy.

`repr(a)`, and an array inside a list, tuple or dict, prints as
`array([...])` with `, ` between elements, rows hanging under the first one,
and a `dtype=` suffix for float32, float16 and int8 or an empty array
(`pyib_array_format_repr` in runtime/array_format.c ports NumPy's
`_formatArray` for this). The corpus mixes every stored dtype, one to four
dimensions, values wide enough to force wrapping at 75 columns, summarised
arrays of more than 1000 elements and empty shapes.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import random

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report

DTYPES = ["np.float64", "np.float32", "np.float16", "np.int64", "np.int8", "np.bool_"]


def values(rng: random.Random, dtype: str, count: int) -> str:
    if dtype == "np.bool_":
        pool = ["True", "False"]
    elif dtype in ("np.int64", "np.int8"):
        pool = ["0", "1", "-7", "12", "100", "-128"] if dtype == "np.int8" else ["0", "1", "-7", "123456789", "-42"]
    else:
        pool = ["0.0", "1.5", "-2.25", "1e-05", "123456.789", "-0.1", "3.0", "1e10"]
    return "[" + ", ".join(rng.choice(pool) for _ in range(count)) + "]"


def program() -> str:
    rng = random.Random(20261128)
    lines = ["import numpy as np"]
    for _ in range(250):
        rank = rng.randrange(1, 5)
        shape = tuple(rng.randrange(1, 7 if rank > 2 else 12) for _ in range(rank))
        count = 1
        for n in shape:
            count *= n
        dtype = rng.choice(DTYPES)
        lines.append(f"a = np.array({values(rng, dtype, count)}, dtype={dtype}).reshape({shape!r})")
        lines.append("print(repr(a))")
        lines.append("print([a], (a,))")
    for dtype in DTYPES:
        lines.append(f"print(repr(np.zeros((0,), dtype={dtype})), repr(np.zeros((2, 0), dtype={dtype})))")
        lines.append(f"print(repr(np.arange(1200).astype({dtype})))")
        lines.append(f"print(repr(np.arange(2400).astype({dtype}).reshape((40, 60))))")
        lines.append(f"print(repr(np.arange(1500).astype({dtype}).reshape((5, 10, 30))))")
    return "\n".join(lines) + "\n"


def main() -> int:
    got, want = outputs("fuzz_numpy_array_repr", program())
    return report(got, want, "array repr lines", limit=5)


if __name__ == "__main__":
    raise SystemExit(main())
