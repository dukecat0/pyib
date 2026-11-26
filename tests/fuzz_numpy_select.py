#!/usr/bin/env python3
"""Differential test for np.maximum/np.minimum, np.argmax/np.argmin, np.where,
np.tril and np.var against NumPy.

Random arrays of float64, float32, int64 and bool -- with NaN, signed zeros
and ties among the floats -- in one to three dimensions, broadcast against
each other and against Python scalars, reduced along every axis with and
without keepdims. Elements are read by index: iterating an array that
arrives as an untyped parameter is a separate, known gap. var is printed with repr of each element, so its exact
rounding is compared, not just the first eight digits.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import random

from harness import outputs, report

DTYPES = ["np.float64", "np.float32", "np.int64", "np.bool_"]


def literal(rng: random.Random, dtype: str, shape: tuple) -> str:
    count = 1
    for n in shape:
        count *= n
    pool = {
        "np.float64": ["0.0", "-0.0", "1.5", "-2.25", "3.0", "3.0", "float('nan')", "1e30", "-7.125"],
        "np.float32": ["0.0", "-0.0", "1.5", "-2.25", "3.0", "3.0", "float('nan')", "0.1", "-7.125"],
        "np.int64": ["0", "1", "-1", "3", "3", "-9", "12"],
        "np.bool_": ["True", "False"],
    }[dtype]
    values = [rng.choice(pool) for _ in range(count)]
    return f"np.array([{', '.join(values)}], dtype={dtype}).reshape({shape!r})"


def program() -> str:
    rng = random.Random(20261127)
    lines = ["import numpy as np", "def show(x):", "    flat = x.reshape(-1)",
             "    print(x.dtype, x.shape, [repr(float(flat[i])) for i in range(flat.size)])", ""]
    for case in range(300):
        rank = rng.randrange(1, 4)
        shape = tuple(rng.randrange(1, 4) for _ in range(rank))
        da, db = rng.choice(DTYPES), rng.choice(DTYPES)
        a = literal(rng, da, shape)
        b_shape = shape[rng.randrange(rank):] if rng.random() < 0.5 else shape
        b = literal(rng, db, b_shape)
        axis = rng.randrange(-rank, rank)
        lines.append(f"a = {a}")
        lines.append(f"b = {b}")
        lines.append("show(np.maximum(a, b)); show(np.minimum(a, b))")
        lines.append(f"show(np.maximum(a, {rng.choice(['0', '2', '-1.5', 'True'])}))")
        lines.append(f"show(np.where(a > b, a, b)); show(np.where(b, a, {rng.choice(['0', '-1.5', '7'])}))")
        lines.append(f"print(int(np.argmax(a)), int(np.argmin(a)))")
        lines.append(f"show(np.argmax(a, axis={axis})); show(np.argmin(a, axis={axis}, keepdims=True))")
        if rank >= 2 or rng.random() < 0.3:
            lines.append(f"show(np.tril(a, {rng.randrange(-2, 3)}))")
        if da != "np.bool_":
            lines.append(f"show(np.var(a, axis={axis})); show(np.var(a, axis={axis}, keepdims=True))")
            lines.append("print(repr(float(np.var(a))))")
            if shape[axis % rank] > 1:
                lines.append(f"show(np.var(a, axis={axis}, ddof=1))")
    return "\n".join(lines) + "\n"


def main() -> int:
    got, want = outputs("fuzz_numpy_select", program())
    return report(got, want, "selection and variance observations", limit=5)


if __name__ == "__main__":
    raise SystemExit(main())
