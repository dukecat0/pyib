#!/usr/bin/env python3
"""Run array programs against `runtime/arrays.c` and against numpy, and diff.

The runtime half is checkable before any of the compiler is: `array_driver.c`
executes a program written in a one-command-per-line language, and the same
program is executed here with numpy. Every construction, view, operator and
reduction in the v0 subset is one command, so a disagreement lands on the
command that caused it rather than at the end of a compiled program.

`fixed_programs` is the hand-written surface -- the cases that are
interesting because of what they are (an empty array, a view written through, a
transpose, `[0.1] * 10` summed). `random_programs` builds programs by picking
operators and shapes, which is what finds the dtype-promotion and view-stride
corners nobody writes down. `ufunc_programs` checks each catalog operation's
supported dtypes, empty inputs, views and integer edge values.

    python3 -m venv /tmp/np && /tmp/np/bin/pip install numpy
    /tmp/np/bin/python tests/fuzz_numpy_arrays.py
"""

from __future__ import annotations

import os
import math
import random
import re
import subprocess
import sys
import tempfile
from pathlib import Path
from native_toolchain import compiler_command

ROOT = Path(__file__).resolve().parents[1]

F64, I64, BOOL, F16, I8, F32 = range(6)
ADD, SUB, MUL, TRUEDIV, FLOORDIV, POW, EQ, NE, LT, LE, GT, GE = range(12)
NEG, ABS, SQRT, EXP = range(4)

# Decode public operation metadata, then use real NumPy as the independent
# arithmetic/dtype oracle. No scalar kernel expression is copied into Python.
UNARY_CATALOG = [
    (int(code), name, policy)
    for code, name, policy in re.findall(
        r'^NUMPY_UNARY_OP\(\w+,\s*(\d+),\s*(\w+),\s*(\w+),',
        (ROOT / 'runtime/numpy_unary.def').read_text(), re.M)
]
UNARY_NAMES = {code: name for code, name, _ in UNARY_CATALOG}

ARITH = [ADD, SUB, MUL, TRUEDIV, FLOORDIV, POW]
COMPARE = [EQ, NE, LT, LE, GT, GE]


def numpy_uses_simd_math(np) -> bool:
    """Whether NumPy computes exp, log, log10, tan, tanh and pow with its own vector
    kernels here rather than the C library's functions, which pyib calls.

    On x86 with AVX2 or AVX-512, NumPy dispatches these to its SIMD loops (its
    own exp/log, and SVML for the rest); they differ from glibc's -- which are
    the correctly rounded ones in the cases seen -- by up to one ulp. On macOS
    arm64 NumPy uses the system functions and matches pyib bit for bit. Those
    results are compared exactly where they can be and within one ulp where
    NumPy's own kernels make bit identity unavailable."""
    import platform
    if platform.machine().lower() not in ("x86_64", "amd64"):
        return False
    try:
        from numpy._core._multiarray_umath import __cpu_features__ as features
    except ImportError:  # NumPy 1.x
        from numpy.core._multiarray_umath import __cpu_features__ as features
    return bool(features.get("AVX2") or features.get("AVX512F"))


def single_ulp_names(np) -> tuple:
    """float32 unary ufuncs compared within one ulp rather than exactly."""
    names = ("sin", "cos")
    if numpy_uses_simd_math(np):
        names += ("exp", "log", "log10", "tan", "tanh")
    return names


def build(tmp: Path) -> Path:
    binary = tmp / "array_check"
    compiler = compiler_command(default="cc")
    result = subprocess.run(
        [
            *compiler,
            "-std=c11",
            "-O1",
            "-Wall",
            "-Wextra",
            "-Werror",
            *os.environ.get("CFLAGS", "").split(),
            f"-I{ROOT / 'runtime'}",
            str(ROOT / "runtime" / "arrays.c"),
            str(ROOT / "runtime" / "numpy_blas.c"),
            str(ROOT / "runtime" / "array_format.c"),
            str(ROOT / "runtime" / "shortest_float.c"),
            str(Path(__file__).parent / "numpy_support" / "array_driver.c"),
            "-lm",
            *(["-ldl"] if sys.platform.startswith("linux") else []),
            "-o",
            str(binary),
        ],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        print(result.stderr.rstrip(), file=sys.stderr)
        raise SystemExit("arrays.c did not compile")
    return binary


class Program:
    """A command list, and the numpy values the same commands produce."""

    def __init__(self, np):
        self.np = np
        self.commands: list[str] = []
        self.values: list = []
        self.expected: list[str] = []

    # -- construction ---------------------------------------------------------

    def zeros(self, n: int) -> int:
        self.commands.append(f"zeros {n}")
        self.values.append(self.np.zeros(n))
        return len(self.values) - 1

    def ones(self, n: int) -> int:
        self.commands.append(f"ones {n}")
        self.values.append(self.np.ones(n))
        return len(self.values) - 1

    def arange(self, start, stop, step, dtype) -> int:
        self.commands.append(f"arange {start!r} {stop!r} {step!r} {dtype}")
        kind = {F64: self.np.float64, I64: self.np.int64, BOOL: self.np.bool_, F16: self.np.float16, I8: self.np.int8, F32: self.np.float32}[dtype]
        self.values.append(self.np.arange(start, stop, step, dtype=kind))
        return len(self.values) - 1

    def linspace(self, a, b, n) -> int:
        self.commands.append(f"linspace {a!r} {b!r} {n}")
        self.values.append(self.np.linspace(a, b, n))
        return len(self.values) - 1

    def fromlist(self, values, dtype) -> int:
        body = " ".join(repr(float(v)) for v in values)
        self.commands.append(f"fromlist {dtype} {len(values)} {body}")
        kind = {F64: self.np.float64, I64: self.np.int64, BOOL: self.np.bool_, F16: self.np.float16, I8: self.np.int8, F32: self.np.float32}[dtype]
        self.values.append(self.np.array(values, dtype=kind))
        return len(self.values) - 1

    # -- operations -----------------------------------------------------------

    def binop(self, a: int, b: int, op: int) -> int:
        self.commands.append(f"binop {a} {b} {op}")
        left, right = self.values[a], self.values[b]
        table = {
            ADD: lambda x, y: x + y,
            SUB: lambda x, y: x - y,
            MUL: lambda x, y: x * y,
            TRUEDIV: lambda x, y: x / y,
            FLOORDIV: lambda x, y: x // y,
            POW: lambda x, y: x**y,
            EQ: lambda x, y: x == y,
            NE: lambda x, y: x != y,
            LT: lambda x, y: x < y,
            LE: lambda x, y: x <= y,
            GT: lambda x, y: x > y,
            GE: lambda x, y: x >= y,
        }
        self.values.append(table[op](left, right))
        return len(self.values) - 1

    def unary(self, a: int, op: int) -> int:
        self.commands.append(f"unary {a} {op}")
        value = self.values[a]
        self.values.append(getattr(self.np, UNARY_NAMES[op])(value))
        return len(self.values) - 1

    def unary_into(self, a, op, out, mask):
        self.commands.append(f"unary_into {a} {op} {out} {mask}")
        destination = self.values[out] if out >= 0 else None
        where = self.values[mask] if mask >= 0 else True
        value = getattr(self.np, UNARY_NAMES[op])(self.values[a], out=destination, where=where)
        self.values.append(value)
        return len(self.values) - 1

    def zero_dim(self, a):
        self.commands.append(f"reshape {a} 0 1 0")
        self.values.append(self.values[a].reshape(()))
        return len(self.values) - 1

    def reshape_nd(self, a, shape):
        self.commands.append(f"reshape_nd {a} {len(shape)} " + " ".join(map(str, shape)))
        self.values.append(self.values[a].reshape(shape))
        return len(self.values) - 1

    def binary_into(self, a, b, op, out=-1, mask=-1):
        self.commands.append(f"binary_into {a} {b} {op} {out} {mask}")
        names = ['add', 'subtract', 'multiply', 'divide', 'floor_divide', 'power',
                 'equal', 'not_equal', 'less', 'less_equal', 'greater', 'greater_equal']
        self.values.append(getattr(self.np, names[op])(self.values[a], self.values[b],
            out=self.values[out] if out >= 0 else None,
            where=self.values[mask] if mask >= 0 else True))
        return len(self.values) - 1

    def reduce(self, a, op, axis=None, keep=False, dtype=None, out=-1):
        axes = () if axis is None else (axis,) if isinstance(axis, int) else axis
        count = -1 if axis is None else len(axes)
        kind = {F64: self.np.float64, I64: self.np.int64, BOOL: self.np.bool_, F16: self.np.float16, I8: self.np.int8, F32: self.np.float32}
        kwargs = dict(axis=axis, keepdims=keep, out=self.values[out] if out >= 0 else None)
        if dtype is not None:
            kwargs['dtype'] = kind[dtype]
        names = ['sum', 'mean', 'min', 'max', 'any', 'all']
        value = getattr(self.np, names[op])(self.values[a], **kwargs)
        selected = dtype if dtype is not None else {self.np.dtype(v): k for k, v in kind.items()}[value.dtype]
        if out >= 0 and dtype is None and op == 0:
            selected = {self.np.dtype(v): k for k, v in kind.items()}[self.np.promote_types(self.values[a].dtype, self.values[out].dtype)]
        if out >= 0 and dtype is None and op != 0:
            natural = getattr(self.np, names[op])(self.values[a], axis=axis, keepdims=keep)
            selected = {self.np.dtype(v): k for k, v in kind.items()}[natural.dtype]
            # array_bridge.c: a float32 mean into `out` accumulates in the
            # promotion with out's dtype, as NumPy's add.reduce(out=) does.
            if op == 1 and self.values[a].dtype == self.np.float32:
                selected = {self.np.dtype(v): k for k, v in kind.items()}[
                    self.np.promote_types(self.np.float32, self.values[out].dtype)]
        native_op = 6 if op == 1 and dtype == F16 else op
        self.commands.append(f"reduce {a} {native_op} {int(keep)} {selected} {out} {count} " + " ".join(map(str, axes)))
        self.values.append(value)
        return len(self.values) - 1

    def join(self, inputs, axis=0, stack=False, dtype=None, out=-1, casting='same_kind'):
        kinds = {F64: self.np.float64, I64: self.np.int64, BOOL: self.np.bool_, F16: self.np.float16, I8: self.np.int8, F32: self.np.float32}
        self.commands.append(f"join {len(inputs)} {64 if axis is None else axis} {int(stack)} "
            f"{-1 if dtype is None else dtype} {out} {['no','equiv','safe','same_kind','unsafe'].index(casting)} "
            + " ".join(map(str, inputs)))
        kwargs = dict(axis=axis, casting=casting)
        if dtype is not None: kwargs['dtype'] = kinds[dtype]
        if out >= 0: kwargs['out'] = self.values[out]
        result = (self.np.stack if stack else self.np.concatenate)([self.values[i] for i in inputs], **kwargs)
        self.values.append(result)
        return len(self.values) - 1

    def matmul(self, a, b, dtype=None, out=-1, casting='same_kind'):
        kinds = [self.np.float64, self.np.int64, self.np.bool_, self.np.float16, self.np.int8, self.np.float32]
        self.commands.append(f"matmul {a} {b} {-1 if dtype is None else dtype} {out} "
                             f"{['no','equiv','safe','same_kind','unsafe'].index(casting)}")
        kwargs = dict(casting=casting)
        if dtype is not None: kwargs['dtype'] = kinds[dtype]
        if out >= 0: kwargs['out'] = self.values[out]
        self.values.append(self.np.matmul(self.values[a], self.values[b], **kwargs))
        return len(self.values) - 1

    def approximate_elements(self, a):
        # BLAS reductions may use a different addition order. Restrict this
        # tolerance to float64 contraction checks; all other checks stay exact.
        self.commands.append(f"values {a}")
        self.expected.append("matmul-values: " + " ".join(repr(float(x)) for x in self.values[a].flat))

    # -- views ----------------------------------------------------------------

    def slice(self, a: int, start: int, stop: int, step: int) -> int:
        self.commands.append(f"slice {a} {start} {stop} {step}")
        self.values.append(self.values[a][start:stop:step])
        return len(self.values) - 1

    def reshape(self, a: int, rows: int, columns: int) -> int:
        ndim = 1 if columns == 0 else 2
        self.commands.append(f"reshape {a} {ndim} {rows} {columns}")
        shape = (rows,) if ndim == 1 else (rows, columns)
        self.values.append(self.values[a].reshape(shape))
        return len(self.values) - 1

    def transpose(self, a: int) -> int:
        self.commands.append(f"transpose {a}")
        self.values.append(self.values[a].T)
        return len(self.values) - 1

    def row(self, a: int, index: int) -> int:
        self.commands.append(f"row {a} {index}")
        self.values.append(self.values[a][index])
        return len(self.values) - 1

    def copy(self, a: int) -> int:
        self.commands.append(f"copy {a}")
        self.values.append(self.values[a].copy())
        return len(self.values) - 1

    def setitem(self, a: int, index: int, value: float) -> None:
        # `pyib_array_set` takes a *flat* index over the logical shape, so the
        # mirror is `.flat`, not `[index]`: numpy's `grid[0] = v` on a 2-D array
        # assigns a whole row, which is a different operation.
        self.commands.append(f"setitem {a} {index} {value!r}")
        self.values[a].flat[index] = value

    # -- observations ---------------------------------------------------------

    def show(self, a: int) -> None:
        self.commands.append(f"print {a}")
        self.expected.append(str(self.values[a]))

    def elements(self, a):
        self.commands.append(f"values {a}")
        self.expected.append("values: " + " ".join(repr(float(x)) for x in self.values[a].flat))

    def ulp_elements(self, a):
        # float64 exp/pow where NumPy uses its own SIMD kernels; see
        # numpy_uses_simd_math. Every other float64 result stays exact.
        self.commands.append(f"values {a}")
        self.expected.append("ulp-values: " + " ".join(repr(float(x)) for x in self.values[a].flat))

    def total(self, a: int) -> None:
        self.commands.append(f"sum {a}")
        self.expected.append(repr(float(self.values[a].sum())))

    def average(self, a: int) -> None:
        self.commands.append(f"mean {a}")
        self.expected.append(repr(float(self.values[a].mean())))

    def extreme(self, a: int, want_max: bool) -> None:
        self.commands.append(f"extreme {a} {1 if want_max else 0}")
        value = self.values[a].max() if want_max else self.values[a].min()
        self.expected.append(repr(float(value)))

    def shape(self, a: int) -> None:
        self.commands.append(f"shape {a}")
        self.expected.append(str(self.values[a].shape))

    def dtype(self, a: int) -> None:
        self.commands.append(f"dtype {a}")
        self.expected.append(str(self.values[a].dtype))

    def strides(self, a):
        self.commands.append(f"strides {a}")
        self.expected.append(str(self.values[a].strides))

    def size(self, a: int) -> None:
        self.commands.append(f"size {a}")
        self.expected.append(f"{self.values[a].size} {self.values[a].ndim}")


def fixed_programs(np) -> list[Program]:
    programs = []

    # Construction, and the dtype each infers.
    p = Program(np)
    for a in [
        p.zeros(3),
        p.ones(4),
        p.arange(0, 5, 1, I64),
        p.arange(0.0, 5.0, 1.0, F64),
        p.arange(2, 8, 1, I64),
        p.arange(0, 10, 3, I64),
        p.linspace(0.0, 1.0, 5),
        p.linspace(0.0, 1.0, 1),
        p.fromlist([], F64),
        p.fromlist([1, 22, 333], I64),
        p.fromlist([-1, 22], I64),
    ]:
        p.show(a)
        p.dtype(a)
        p.shape(a)
        p.size(a)
    programs.append(p)

    # The formatting cases that decide notation, precision and width.
    p = Program(np)
    for values in [
        [1.0, 22.5, 333.0],
        [-1.0, 2.0, -3.5],
        [100000.0],
        [1 / 3, 2 / 3],
        [0.1 + 0.2],
        [0.0001],
        [0.00001],
        [123456789.0],
        [0.001, 2.0],
        [123.456, 100000000.0],
        [float(i) for i in range(30)],
    ]:
        p.show(p.fromlist(values, F64))
    programs.append(p)

    # Arithmetic, including the dtype each operator gives back.
    p = Program(np)
    left = p.fromlist([1.0, 2.0, 3.0], F64)
    right = p.fromlist([10.0, 20.0, 30.0], F64)
    ints = p.fromlist([1, 2, 3], I64)
    more_ints = p.fromlist([4, 5, 6], I64)
    scalar = p.fromlist([2.0], F64)
    int_scalar = p.fromlist([2], I64)
    for op in ARITH:
        for a, b in [(left, right), (ints, more_ints), (left, scalar), (ints, int_scalar)]:
            result = p.binop(a, b, op)
            p.show(result)
            p.dtype(result)
    for op in COMPARE:
        result = p.binop(left, right, op)
        p.show(result)
        p.dtype(result)
        result = p.binop(ints, int_scalar, op)
        p.show(result)
        p.dtype(result)
    for op in [NEG, ABS, SQRT, EXP]:
        for a in [left, ints]:
            result = p.unary(a, op)
            p.show(result)
            p.dtype(result)
    programs.append(p)

    # Reductions. `[0.1] * 10` is the pairwise case: 1.0 exactly, where a
    # left-to-right loop gives 0.9999999999999999.
    p = Program(np)
    tenth = p.fromlist([0.1] * 10, F64)
    p.total(tenth)
    for count in [1, 7, 8, 9, 127, 128, 129, 500, 1000]:
        a = p.fromlist([0.1] * count, F64)
        p.total(a)
        p.average(a)
    values = p.fromlist([3.0, 1.0, 4.0, 1.0, 5.0, 9.0, 2.0, 6.0], F64)
    p.total(values)
    p.average(values)
    p.extreme(values, True)
    p.extreme(values, False)
    counted = p.arange(0, 5, 1, I64)
    p.total(counted)
    p.extreme(counted, True)
    programs.append(p)

    # Views alias. Every `show` after a `setitem` is the check.
    p = Program(np)
    base = p.fromlist([1.0, 2.0, 3.0, 4.0], F64)
    view = p.slice(base, 1, 4, 1)
    p.setitem(view, 0, 99.0)
    p.show(base)
    p.show(view)

    strided = p.slice(base, 0, 4, 2)
    p.show(strided)
    p.setitem(strided, 1, -5.0)
    p.show(base)
    p.total(strided)

    grid_source = p.arange(0.0, 6.0, 1.0, F64)
    grid = p.reshape(grid_source, 2, 3)
    p.show(grid)
    p.shape(grid)
    p.size(grid)
    transposed = p.transpose(grid)
    p.show(transposed)
    p.shape(transposed)
    p.total(transposed)
    first_row = p.row(grid, 1)
    p.setitem(first_row, 0, 7.0)
    p.show(grid)
    p.show(grid_source)
    p.show(first_row)
    copied = p.copy(transposed)
    p.setitem(copied, 0, -1.0)
    p.show(copied)
    p.show(grid)
    programs.append(p)

    # 2-D printing, including a row wide enough to wrap.
    p = Program(np)
    wide = p.reshape(p.arange(0.0, 40.0, 1.0, F64), 2, 20)
    p.show(wide)
    p.show(p.transpose(p.reshape(p.arange(0, 6, 1, I64), 2, 3)))
    p.show(p.reshape(p.fromlist([1, 22, 333, 4, 5, 6], I64), 2, 3))
    programs.append(p)

    return programs


def random_programs(np, count: int, seed: int) -> list[Program]:
    rng = random.Random(seed)
    programs = []
    for _ in range(count):
        p = Program(np)
        pool = []
        for _ in range(rng.randint(2, 4)):
            n = rng.randint(1, 12)
            if rng.random() < 0.5:
                values = [rng.uniform(-50, 50) for _ in range(n)]
                pool.append(p.fromlist(values, F64))
            else:
                values = [rng.randint(-20, 20) for _ in range(n)]
                pool.append(p.fromlist(values, I64))

        for _ in range(rng.randint(2, 8)):
            choice = rng.random()
            if choice < 0.45:
                a, b = rng.choice(pool), rng.choice(pool)
                if p.values[a].shape != p.values[b].shape:
                    continue
                # Two bools under an arithmetic operator is four special cases
                # in numpy and a named refusal here -- see `promote` in
                # arrays.c. Comparisons between them are ordinary.
                both_bool = p.values[a].dtype == np.bool_ and p.values[b].dtype == np.bool_
                op = rng.choice(COMPARE if both_bool else ARITH + COMPARE)
                # Division and `**` reach zero, negative bases and negative
                # integer exponents, each of which numpy answers with a warning
                # on stderr or an exception. Those are their own cases, checked
                # in the fixed suite, not something to hit at random.
                if op in (TRUEDIV, FLOORDIV, POW):
                    continue
                pool.append(p.binop(a, b, op))
            elif choice < 0.6:
                a = rng.choice(pool)
                if p.values[a].dtype == np.bool_:
                    continue
                op = rng.choice([NEG, ABS])
                pool.append(p.unary(a, op))
            elif choice < 0.8:
                a = rng.choice(pool)
                if p.values[a].ndim != 1 or p.values[a].size == 0:
                    continue
                length = p.values[a].shape[0]
                start = rng.randint(0, length)
                stop = rng.randint(start, length)
                step = rng.choice([1, 1, 2, 3])
                pool.append(p.slice(a, start, stop, step))
            else:
                a = rng.choice(pool)
                size = p.values[a].size
                if p.values[a].ndim != 1 or size < 2:
                    continue
                factors = [d for d in range(2, size) if size % d == 0]
                if not factors:
                    continue
                rows = rng.choice(factors)
                pool.append(p.reshape(a, rows, size // rows))

        for a in pool:
            p.show(a)
            p.dtype(a)
            p.shape(a)
            if p.values[a].size > 0 and p.values[a].dtype != np.bool_:
                p.total(a)
                p.extreme(a, True)
        programs.append(p)
    return programs


def ufunc_programs(np) -> list[Program]:
    rng = random.Random(37)
    programs = []
    for op, name, policy in UNARY_CATALOG:
        for dtype in (F64, I64, BOOL, F16, I8, F32):
            if dtype == BOOL and policy == 'NUMERIC':
                continue
            # NumPy's float32 sin/cos -- and on x86, exp/log/log10/tan -- are its
            # own SIMD kernels, within one ulp of libm's; `single_ulp_check`
            # compares those with that bound.
            if dtype == F32 and name in single_ulp_names(np):
                continue
            for count in (0, 1, 6, 24):
                p = Program(np)
                if name in ('sqrt', 'log', 'log10'):
                    values = [rng.randint(1, 20) for _ in range(count)]
                else:
                    values = [rng.uniform(-3, 3) if dtype in (F64, F16, F32) else rng.randint(-3, 3)
                              for _ in range(count)]
                source = p.fromlist(values, dtype)
                operands = [source]
                if count >= 6:
                    operands.append(p.slice(source, 1, count, 2))
                    operands.append(p.transpose(p.reshape(source, count // 3, 3)))
                for operand in operands:
                    result = p.unary(operand, op)
                    p.show(result)
                    p.dtype(result)
                    p.shape(result)
                programs.append(p)
    # Signed overflow and predicates must stay exact for stored int64 values.
    p = Program(np)
    wide = p.fromlist([-9223372036854775808, 4611686018427387904], I64)
    for op, _, policy in UNARY_CATALOG:
        if policy != 'REAL':
            result = p.unary(wide, op)
            p.show(result)
            p.dtype(result)
    programs.append(p)
    p = Program(np)
    special = p.fromlist([float('nan'), float('inf'), -float('inf'), -0.0], F64)
    for op, _, policy in UNARY_CATALOG:
        if policy == 'PREDICATE':
            result = p.unary(special, op)
            p.show(result)
            p.dtype(result)
    programs.append(p)
    return programs


def masked_programs(np):
    programs = []
    for op, name, policy in UNARY_CATALOG:
        for dtype in (F64, I64, BOOL, F16, I8, F32):
            if dtype == BOOL and policy == 'NUMERIC':
                continue
            if dtype == F32 and name in single_ulp_names(np):
                continue
            p = Program(np)
            source = p.fromlist([1, 2, 3, 4, 5, 6], dtype)
            mask = p.fromlist([True, False, True, False, True, False], BOOL)
            destination = p.fromlist([9] * 6, F64)
            result = p.unary_into(source, op, destination, mask)
            p.show(result)
            p.show(destination)
            # One scalar broadcasts to a 2-D output through a column mask.
            scalar = p.zero_dim(p.fromlist([1], dtype))
            grid = p.reshape(p.fromlist([7] * 6, F64), 2, 3)
            column = p.reshape(p.fromlist([True, False], BOOL), 2, 1)
            result = p.unary_into(scalar, op, grid, column)
            p.show(result)
            p.shape(result)
            # Overlapping views must not change a future kernel input.
            base = p.fromlist([1, 2, 3, 4, 5, 6], F64)
            left = p.slice(base, 0, 5, 1)
            right = p.slice(base, 1, 6, 1)
            result = p.unary_into(left, op, right, -1)
            p.show(base)
            programs.append(p)
    return programs


def half_repr_programs(np):
    # Every half bit pattern, including signs, subnormals, infinities and NaNs.
    # Individual cells prove shortest printing; short vectors prove padding.
    programs = []
    halves = np.arange(65536, dtype=np.uint16).view(np.float16)
    for start in range(0, len(halves), 512):
        p = Program(np)
        for value in halves[start:start + 512]:
            original = p.fromlist([float(value)], F16)
            p.show(original)
            scalar = p.zero_dim(original)
            p.show(scalar)
        programs.append(p)
    return programs


def single_repr_programs(np, count=24000, seed=61):
    # float32 printing: random bit patterns across every exponent, plus the
    # boundaries -- subnormals, the largest finite, the 1e-4 and 1e6 notation
    # cutoffs, powers of two. Cells prove shortest float32 digits; scalars prove
    # the scalar rules; short vectors prove shared padding.
    rng = random.Random(seed)
    bits = [rng.getrandbits(32) for _ in range(count)]
    specials = [0x00000001, 0x007fffff, 0x00800000, 0x7f7fffff, 0x3f800000, 0x4b800000,
                0x7f800000, 0xff800000, 0x7fc00000, 0x80000000]
    singles = np.array(specials + bits, dtype=np.uint32).view(np.float32)
    edges = np.array([1e-4, 9.99e-5, 999999.0, 999999.9, 1e6, 0.015625, 16777216.0, 0.1, 1 / 3],
                     dtype=np.float32)
    singles = np.concatenate([edges, singles])
    programs = []
    for start in range(0, len(singles), 500):
        p = Program(np)
        for value in singles[start:start + 500]:
            original = p.fromlist([float(value)], F32)
            p.show(original)
            p.show(p.zero_dim(original))
        chunk = [float(v) for v in singles[start:start + 6] if np.isfinite(v)]
        if chunk:
            p.show(p.fromlist(chunk, F32))
        programs.append(p)
    return programs


def single_ulp_check(np, binary):
    # The one place float32 is allowed to differ from numpy: the unary ufuncs
    # in single_ulp_names. Returns failure strings; run by main beside the
    # programs.
    #
    # The reference is the float64 result rounded to float32, not NumPy's own
    # float32 kernel: those SIMD kernels are themselves up to 2 ulp (exp, log,
    # log10) and 3 ulp (tan) from it on x86, so a bound against them would
    # measure NumPy's error rather than pyib's. pyib must be within one ulp of
    # the rounded float64 value -- two for log10, because pyib calls the C
    # library's log10f and glibc's is not correctly rounded (measured up to 2
    # ulp from the reference here).
    bounds = {"log10": 2}
    import struct
    rng = random.Random(83)
    xs = [rng.uniform(-50, 50) for _ in range(4000)] + [rng.uniform(-1e5, 1e5) for _ in range(500)]
    signed = np.array(xs, dtype=np.float32)
    # log and log10 need a positive domain; exp one that stays finite.
    positive = np.abs(signed) + np.float32(1e-3)
    bounded = np.array([rng.uniform(-80, 80) for _ in range(4500)], dtype=np.float32)
    failures = []
    for op, name, _ in UNARY_CATALOG:
        if name not in single_ulp_names(np):
            continue
        values = positive if name in ('log', 'log10') else bounded if name == 'exp' else signed
        p = Program(np)
        source = p.fromlist([float(v) for v in values], F32)
        p.elements(p.unary(source, op))
        produced = run(binary, p)
        got = [float(v) for v in produced[0].split()[1:]]
        want = [float(v) for v in getattr(np, name)(values.astype(np.float64)).astype(np.float32)]
        def ulps(a, b):
            ia = struct.unpack('<i', struct.pack('<f', a))[0]; ib = struct.unpack('<i', struct.pack('<f', b))[0]
            return abs(ia - ib)
        worst = max(ulps(a, b) for a, b in zip(got, want)) if got else 99
        if len(got) != len(want) or worst > bounds.get(name, 1):
            failures.append(f"float32 {name}: worst {worst} ulp over {len(got)}/{len(want)} values")
    return failures


def ndim_programs(np, count=500, seed=29):
    rng = random.Random(seed)
    programs = []
    for trial in range(count):
        p = Program(np)
        rank = rng.randint(3, 6)
        shape = tuple(rng.randint(1, 4) for _ in range(rank))
        size = int(np.prod(shape))
        dtype = rng.choice([F64, I64, BOOL, F16, I8, F32])
        values = [rng.choice([-1.5, -0.1, 0.1, 1.5, 3.0]) if dtype in (F64, F16, F32)
                  else rng.randint(-3, 3) for _ in range(size)]
        a = p.reshape_nd(p.fromlist(values, dtype), shape)
        if rng.choice([False, True]):
            a = p.transpose(a)
            shape = p.values[a].shape
        p.show(a); p.shape(a); p.size(a); p.strides(a)
        axis = rng.choice([None, (), rng.randrange(-rank, rank),
                           tuple(rng.sample(range(rank), rng.randrange(1, rank + 1)))])
        for op in range(6):
            result = p.reduce(a, op, axis, rng.choice([False, True]))
            p.show(result); p.dtype(result); p.shape(result); p.elements(result)
        small_shape = tuple(rng.choice([1, extent]) for extent in shape)
        b = p.reshape_nd(p.fromlist([1] * int(np.prod(small_shape)), dtype), small_shape)
        op = rng.choice([ADD, MUL, EQ, NE, LT, LE, GT, GE])
        p.show(p.binop(a, b, op))
        result = p.binary_into(a, b, op)
        p.show(result); p.dtype(result)
        mask = p.reshape_nd(p.fromlist([rng.choice([True, False]) for _ in range(shape[-1])], BOOL), (shape[-1],))
        out = p.copy(result)
        p.show(p.binary_into(a, b, op, out, mask))
        p.show(p.unary_into(a, ABS, a, mask)); p.show(a)
        programs.append(p)
    # Large summarized arrays, narrow/wide rows, and high ranks exercise layout.
    for shape in [(3, 4, 100), (10, 11, 12), (2, 3, 4, 5), (1,) * 64, (2, 0, 3, 4)]:
        p = Program(np)
        a = p.reshape_nd(p.arange(0, int(np.prod(shape)), 1, F64), shape)
        p.show(a); p.shape(a); p.show(p.transpose(a))
        programs.append(p)
    return programs


def reshape_alias_programs(np):
    programs = []
    for shape in [(24,), (2, 3, 4), (1, 2, 3, 4), (2, 1, 3, 4), (1, 1, 1)]:
        for transposed in [False, True]:
            for step in [1, 2, 3]:
                size = int(np.prod(shape))
                for target in [(size,), (1, size, 1), shape, tuple(reversed(shape))]:
                    p = Program(np)
                    base = p.arange(0, size * step, 1, I64)
                    view = p.reshape_nd(p.slice(base, 0, size * step, step), shape)
                    if transposed:
                        view = p.transpose(view)
                    result = p.reshape_nd(view, target)
                    p.setitem(result, 0, 99)
                    p.show(base); p.show(view); p.show(result); p.strides(result)
                    programs.append(p)
    for original in [(0,), (2, 0, 4), (2, 3, 0)]:
        for target in [(0,), (2, 0, 4), (0, 8)]:
            p = Program(np)
            view = p.reshape_nd(p.zeros(0), original)
            result = p.reshape_nd(view, target)
            p.show(result); p.strides(result)
            programs.append(p)
    return programs


def binary_edge_programs(np):
    programs = []
    for dtype in [F64, F16, F32]:
        for divisor in [.1, -.1, .3, -.3, 1., -1.]:
            p = Program(np)
            a = p.fromlist([1., -1., 0., -0., .3, -.3, 10., -10.], dtype)
            b = p.fromlist([divisor], dtype)
            for result in [p.binop(a, b, FLOORDIV), p.binary_into(a, b, FLOORDIV)]:
                p.show(result); p.elements(result)
            programs.append(p)
    for dtype in [I8, I64]:
        p = Program(np)
        a = p.fromlist([-2, -1, 0, 1, 2], dtype)
        b = p.fromlist([1000000], I64)
        p.show(p.binary_into(a, b, POW))
        programs.append(p)
    return programs


def typed_reduction_programs(np):
    rng = random.Random(78)
    programs = []
    for dtype in [F64, F16, F32]:
        for shape in [(2, 130, 4), (2, 2, 10000), (3, 4, 257)]:
            p = Program(np)
            values = [rng.choice([.1, .2, .3, -.5, 2, 3]) for _ in range(int(np.prod(shape)))]
            a = p.reshape_nd(p.fromlist(values, dtype), shape)
            for source in [a, p.transpose(a)]:
                for axis in [None, (), 0, 1, 2, (0, 2), (0, 1)]:
                    for op in [0, 1]:
                        for chosen in [None, F16, F64, F32]:
                            p.elements(p.reduce(source, op, axis, dtype=chosen))
            programs.append(p)
    for dtype in [F64, F16, I64, I8, BOOL, F32]:
        p = Program(np)
        a = p.reshape_nd(p.fromlist([.1, .2, .3, .4, 1.7, 2.7] if dtype in (F64, F16, F32) else [1, 2, 3, 4, 5, 6], dtype), (2, 1, 3))
        for axis in [None, 0, -1, ()]:
            for op in [0, 1]:
                for chosen in [BOOL, I8, I64, F16, F64, F32]:
                    result = p.reduce(a, op, axis, dtype=chosen)
                    p.show(result); p.elements(result)
            for op in range(6):
                for chosen in [F16, F64, I64, F32]:
                    natural = getattr(np, ['sum', 'mean', 'min', 'max', 'any', 'all'][op])(p.values[a], axis=axis)
                    dest = p.reshape_nd(p.fromlist([0] * natural.size, chosen), natural.shape)
                    result = p.reduce(a, op, axis, out=dest)
                    p.show(result); p.elements(result)
        programs.append(p)
    return programs


def join_programs(np, count=500, seed=103):
    rng = random.Random(seed)
    programs = []
    for trial in range(count):
        p = Program(np)
        rank = rng.randint(1, 5)
        shape = tuple(rng.randint(0, 4) for _ in range(rank))
        stack = bool(rng.randrange(2))
        axis = rng.randrange(rank + int(stack))
        selected_axis = axis if rng.randrange(2) else axis - rank - int(stack)
        inputs = []
        for k in range(rng.randint(1, 4)):
            current = list(shape)
            if not stack: current[axis] = rng.randint(0, 4)
            dtype = rng.choice([F64, I64, BOOL, F16, I8, F32])
            values = [rng.randint(-5, 5) for _ in range(int(np.prod(current)))]
            a = p.reshape_nd(p.fromlist(values, dtype), tuple(current))
            inputs.append(a)
        # Same layouts and mixed layouts, including transposed empty axes.
        if rng.randrange(2):
            inputs = [p.transpose(a) for a in inputs]
            if stack: selected_axis = rank - axis
            else: selected_axis = rank - axis - 1
        if not stack and rng.randrange(5) == 0: selected_axis = None
        result = p.join(inputs, selected_axis, stack)
        p.show(result); p.dtype(result); p.shape(result); p.strides(result); p.elements(result)
        out = p.copy(result)
        result = p.join(inputs, selected_axis, stack, out=out)
        p.show(result); p.strides(result)
        # Explicit unsafe conversions exercise every stored destination dtype.
        result = p.join(inputs, selected_axis, stack, dtype=rng.choice([F64,I64,BOOL,F16,I8,F32]), casting='unsafe')
        p.show(result); p.dtype(result); p.elements(result)
        programs.append(p)
    # Sequential operand writes through out, and within-operand transpose alias.
    p = Program(np)
    a = p.arange(0, 6, 1, I64)
    p.show(p.join([p.slice(a, 3, 6, 1), p.slice(a, 0, 3, 1)], out=a)); p.show(a)
    a = p.reshape_nd(p.arange(0, 6, 1, F64), (2, 3))
    p.show(p.join([p.row(a, 1), p.row(a, 0)], stack=True, out=a)); p.show(a)
    a = p.reshape_nd(p.arange(0, 9, 1, I64), (3, 3))
    p.show(p.join([p.transpose(a)], out=a)); p.show(a)
    programs.append(p)
    return programs


def matmul_programs(np, count=600, seed=137):
    rng = random.Random(seed)
    programs = []
    for trial in range(count):
        p = Program(np)
        batches = tuple(rng.randint(0, 3) for _ in range(rng.randint(0, 4)))
        rows, contraction, columns = [rng.randint(0, 4) for _ in range(3)]
        operands = []
        for side in range(2):
            vector = bool(rng.randrange(3) == 0)
            batch = tuple(1 if rng.randrange(3) == 0 else size for size in batches)
            if rng.randrange(2): batch = batch[rng.randrange(len(batch) + 1):]
            shape = (contraction,) if vector else batch + ((rows, contraction) if side == 0 else (contraction, columns))
            dtype = rng.randrange(5)
            values = [rng.randint(-5, 5) / (4 if dtype in (F16, F64, F32) else 1) for _ in range(int(np.prod(shape)))]
            transpose = rng.randrange(2) and len(shape) > 1
            operand = p.reshape_nd(p.fromlist(values, dtype), shape[::-1] if transpose else shape)
            operands.append(p.transpose(operand) if transpose else operand)
        a, b = operands
        # Disagreement between non-unit batch extents is covered by refusals.
        result = p.matmul(a, b)
        p.show(result); p.shape(result); p.dtype(result); p.strides(result); p.elements(result)
        out = p.copy(result) if np.ndim(p.values[result]) else p.reshape_nd(p.fromlist([0], F64), ())
        result = p.matmul(a, b, out=out)
        p.show(result); p.dtype(result)
        dtype = rng.randrange(5)
        result = p.matmul(a, b, dtype=dtype, casting='unsafe')
        p.show(result); p.dtype(result); p.elements(result)
        programs.append(p)
    for dtype in range(5):
        p = Program(np)
        a = p.reshape_nd(p.fromlist(range(9), dtype), (3, 3))
        b = p.transpose(a)
        p.show(p.matmul(a, b, out=b)); p.show(a)
        vector = p.fromlist([1, 2, 3], dtype)
        out = p.reshape_nd(p.fromlist([0] * 24, dtype), (2, 3, 4))
        p.show(p.matmul(vector, vector, out=out)); p.elements(out)
        programs.append(p)
    p = Program(np)
    a = p.reshape_nd(p.fromlist([1], I64), (1,) * 64)
    result = p.matmul(a, a); p.shape(result); p.elements(p.reshape_nd(result, (1,))); programs.append(p)
    # Non-dyadic double inputs compare numerically, rather than asserting a
    # particular BLAS library's reduction ordering or printed final decimal.
    for trial in range(80):
        p = Program(np)
        rows, k, columns = rng.randint(1, 6), rng.randint(1, 50), rng.randint(1, 6)
        a = p.reshape_nd(p.fromlist([rng.uniform(-1, 1) for _ in range(rows * k)], F64), (rows, k))
        b = p.reshape_nd(p.fromlist([rng.uniform(-1, 1) for _ in range(k * columns)], F64), (k, columns))
        p.approximate_elements(p.matmul(a, b)); programs.append(p)
    # Half's float32 accumulator must round only after the contraction.
    for trial in range(100):
        p = Program(np)
        k = rng.randint(1, 300)
        a = p.fromlist([rng.uniform(-8, 8) for _ in range(k)], F16)
        b = p.fromlist([rng.uniform(-8, 8) for _ in range(k)], F16)
        result = p.matmul(a, b)
        p.show(result); p.elements(result)
        programs.append(p)
    return programs


def dense_kernel_programs(np):
    """Fast loops must retain offsets, pairwise boundaries and alias snapshots."""
    programs = []
    for size in [0, 1, 7, 8, 127, 128, 129, 8193]:
        p = Program(np)
        # Explicit dyadic inputs isolate kernels from linspace's rounding.
        a = p.slice(p.fromlist([.25 + (i % 17) / 16 for i in range(size + 2)], F64), 1, size + 1, 1)
        out = p.slice(p.zeros(size + 2), 1, size + 1, 1)
        for op in [NEG, SQRT, EXP]:
            p.elements(p.unary(a, op))
            p.elements(p.unary_into(a, op, out, -1))
        for op in [ADD, SUB, MUL, TRUEDIV, FLOORDIV, POW]:
            p.elements(p.binary_into(a, a, op, out=out))
        for op in [0, 1] if size else [0]:
            p.elements(p.reduce(a, op))
        programs.append(p)
    # Both inputs can be scalar along the inner axis while out broadcasts it.
    for ashape, bshape, oshape in [((3, 1), (3, 1), (3, 7)),
                                 ((2, 1, 5), (1, 3, 1), (2, 3, 5)),
                                 ((), (), (4, 9))]:
        p = Program(np)
        a = p.reshape_nd(p.fromlist([.25 + i / 8 for i in range(int(np.prod(ashape)))], F64), ashape)
        b = p.reshape_nd(p.fromlist([1. + i / 8 for i in range(int(np.prod(bshape)))], F64), bshape)
        out = p.reshape_nd(p.zeros(int(np.prod(oshape))), oshape)
        p.elements(p.binary_into(a, b, ADD, out=out))
        mask = p.reshape_nd(p.fromlist([1], BOOL), (1,) * len(oshape))
        p.elements(p.binary_into(a, b, ADD, out=out, mask=mask))
        p.elements(p.binop(a, b, MUL))
        programs.append(p)
    for shift in [-1, 0, 1]:
        p = Program(np)
        base = p.fromlist([.25 + i / 64 for i in range(35)], F64)
        a = p.slice(base, 1, 34, 1)
        out = p.slice(base, 1 + shift, 34 + shift, 1)
        p.elements(p.unary_into(a, SQRT, out, -1)); p.elements(base)
        p.elements(p.binary_into(a, a, ADD, out=out)); p.elements(base)
        programs.append(p)
    rng = random.Random(701)
    for rows, k, columns in [(4, 5, 4), (5, 7, 9), (9, 17, 7), (5, 65, 17)]:
        for transpose in [False, True]:
            p = Program(np)
            a = p.reshape_nd(p.fromlist([rng.randint(-8, 8) / 4 for _ in range(rows*k)], F64), (rows, k))
            b = p.reshape_nd(p.fromlist([rng.randint(-8, 8) / 4 for _ in range(k*columns)], F64),
                             (columns, k) if transpose else (k, columns))
            if transpose: b = p.transpose(b)
            p.elements(p.matmul(a, b))
            programs.append(p)
    p = Program(np)
    a = p.reshape_nd(p.linspace(.25, 1.25, 81), (9, 9))
    out = p.transpose(a)
    p.approximate_elements(p.matmul(a, out, out=out))
    programs.append(p)
    # Cross the BLAS dispatch threshold, including non-square dimensions,
    # gathered transposes, offsets, broadcast batches and overlapping out.
    for rows, k, columns in [(31, 32, 33), (32, 32, 32), (33, 35, 37)]:
        for transpose in [False, True]:
            p = Program(np)
            a = p.slice(p.linspace(-.75, 1.25, rows * k + 2), 1, rows * k + 1, 1)
            a = p.reshape_nd(a, (rows, k))
            b = p.reshape_nd(p.linspace(-1., .5, k * columns),
                             (columns, k) if transpose else (k, columns))
            if transpose: b = p.transpose(b)
            result = p.matmul(a, b)
            p.shape(result); p.strides(result); p.approximate_elements(result)
            out = p.transpose(p.reshape_nd(p.zeros(rows * columns), (columns, rows)))
            p.approximate_elements(p.matmul(a, b, out=out))
            programs.append(p)
    p = Program(np)
    a = p.reshape_nd(p.linspace(-.75, 1.25, 2 * 33 * 33), (2, 33, 33))
    b = p.reshape_nd(p.linspace(-1., .5, 33 * 33), (1, 33, 33))
    p.approximate_elements(p.matmul(a, b, out=a)); p.approximate_elements(a)
    programs.append(p)
    p = Program(np)
    a = p.linspace(-.75, 1.25, 32768)
    b = p.linspace(-1., .5, 32768)
    p.approximate_elements(p.matmul(a, b))
    programs.append(p)
    # Direct strided ufuncs must preserve masks and snapshot an aliased out.
    simd = numpy_uses_simd_math(np)
    for step in [2, 3, 7]:
        p = Program(np)
        base = p.linspace(.25, 1.25, 8193)
        a = p.slice(base, 1, 8192, step)
        out = p.copy(a)
        for op in [ADD, SUB, MUL, TRUEDIV, FLOORDIV, POW]:
            check = p.ulp_elements if simd and op == POW else p.elements
            check(p.binop(a, a, op))
            check(p.binary_into(a, a, op, out=out))
        for op in [NEG, SQRT, EXP]:
            check = p.ulp_elements if simd and op == EXP else p.elements
            check(p.unary_into(a, op, out, -1))
        p.elements(p.binary_into(a, a, ADD, out=a)); p.elements(base)
        programs.append(p)
    # Fused loops retain separate multiplication rounding and dtype/layout
    # fallback. Compare against two eager NumPy operations, never np.fma.
    for dtype in range(5):
        for layout in ["dense", "strided", "transpose", "broadcast"]:
            p = Program(np)
            a = p.reshape_nd(p.fromlist(range(1, 17), dtype), (4, 4))
            b = p.copy(a)
            if layout == "strided":
                a = p.slice(a, 0, 4, 2); b = p.slice(b, 0, 4, 2)
            elif layout == "transpose": a = p.transpose(a)
            elif layout == "broadcast": b = p.row(b, 0)
            p.commands.append(f"scale_add {a} 2.0 {b}")
            p.values.append(p.values[a] * 2.0 + p.values[b])
            result = len(p.values) - 1
            p.elements(result); p.dtype(result); p.shape(result)
            programs.append(p)
    p = Program(np)
    a = p.fromlist([0.9999999925494194], F64)
    b = p.fromlist([-1.0], F64)
    p.commands.append(f"scale_add {a} 1.0000000074505806 {b}")
    p.values.append(p.values[a] * 1.0000000074505806 + p.values[b])
    p.elements(len(p.values) - 1)
    programs.append(p)
    for k in [0, 1, 7, 8, 15, 16, 17, 31, 32, 33, 127, 128, 129, 32769]:
        p = Program(np)
        a = p.fromlist([rng.uniform(-1, 1) for _ in range(k)], F64)
        b = p.fromlist([rng.uniform(-1, 1) for _ in range(k)], F64)
        p.approximate_elements(p.matmul(a, b))
        programs.append(p)
    for step in [2, 3, 7]:
        p = Program(np)
        a = p.slice(p.linspace(.25, 1.25, 8193), 1, 8192, step)
        b = p.slice(p.linspace(1., 2., 8193), 1, 8192, step)
        p.commands.append(f"scale_add {a} 2.0 {b}")
        p.values.append(p.values[a] * 2.0 + p.values[b])
        p.elements(len(p.values) - 1)
        programs.append(p)
    return programs


def blas_programs(np, count=80, seed=811):
    """Larger contractions cover direct, transposed and packed BLAS layouts.

    Dyadic inputs permit exact comparisons of stored cells even when BLAS
    changes the reduction order. Non-dyadic inputs use the existing tolerance.
    """
    rng = random.Random(seed)
    programs = []
    for trial in range(count):
        p = Program(np)
        rows, k, columns = rng.randint(8, 16), rng.randint(8, 32), rng.randint(8, 16)
        operands = []
        for shape in [(rows, k), (k, columns)]:
            layout = trial % 5
            storage = (shape[1], shape[0]) if layout == 1 else shape
            if layout == 2: storage = (shape[1], shape[0] * 2)
            if layout == 3: storage = (shape[0] + 1, shape[1])
            a = p.reshape_nd(p.fromlist([rng.randint(-8, 8) / 8 for _ in range(math.prod(storage))], F64), storage)
            if layout in (1, 2): a = p.transpose(a)
            if layout == 2: a = p.slice(a, 0, shape[0] * 2, 2)
            if layout == 3: a = p.slice(a, shape[0], 0, -1)
            operands.append(a)
        result = p.matmul(*operands)
        p.elements(result); p.strides(result)
        out = p.transpose(p.reshape_nd(p.fromlist([0] * rows * columns, F64), (columns, rows)))
        p.elements(p.matmul(*operands, out=out))
        programs.append(p)
    for shape in [(2, 1, 8, 16), (2, 3, 8, 16)]:
        p = Program(np)
        a = p.reshape_nd(p.fromlist(range(math.prod(shape)), F64), shape[::-1])
        a = p.transpose(a)
        b = p.reshape_nd(p.fromlist(range(16 * 8), F64), (1, 1, 16, 8))
        result = p.matmul(a, b)
        p.elements(result); p.strides(result)
        programs.append(p)
    for transpose in (False, True):
        p = Program(np)
        a = p.reshape_nd(p.fromlist(range(256), F64), (16, 16))
        b = p.transpose(a) if transpose else a
        result = p.matmul(a, b, out=b)
        p.elements(result); p.elements(a)
        programs.append(p)
    return programs


def matmul_cast_programs(np):
    kinds = [np.float64, np.int64, np.bool_, np.float16, np.int8, np.float32]
    programs, refusals = [], []
    for source, kind in enumerate(kinds):
        for target, wanted in enumerate(kinds):
            for mode, casting in enumerate(['no', 'equiv', 'safe', 'same_kind', 'unsafe']):
                for output in [False, True]:
                    p = Program(np)
                    a = p.fromlist([1, 2, 3], source)
                    out = p.reshape_nd(p.fromlist([0], target), ()) if output else -1
                    if np.can_cast(kind, wanted, casting=casting):
                        result = p.matmul(a, a, dtype=None if output else target, out=out, casting=casting)
                        p.show(result); p.dtype(result); p.elements(result)
                        programs.append(p)
                    else:
                        refusals.append(("\n".join(p.commands) + f"\nmatmul 0 0 {-1 if output else target} {out} {mode}\n", 'casting rule'))
    return programs, refusals


def join_cast_programs(np):
    kinds = [np.float64, np.int64, np.bool_, np.float16, np.int8, np.float32]
    programs, refusals = [], []
    for source, kind in enumerate(kinds):
        for target, wanted in enumerate(kinds):
            for mode, casting in enumerate(['no', 'equiv', 'safe', 'same_kind', 'unsafe']):
                for stack in [False, True]:
                    p = Program(np)
                    a = p.fromlist([0, 1, 2], source)
                    if np.can_cast(kind, wanted, casting=casting):
                        result = p.join([a, a], stack=stack, dtype=target, casting=casting)
                        p.show(result); p.dtype(result); p.elements(result)
                        programs.append(p)
                    else:
                        refusals.append(("\n".join(p.commands) + f"\njoin 2 0 {int(stack)} {target} -1 {mode} 0 0\n", 'casting rule'))
    return programs, refusals


def run(binary: Path, program: Program) -> list[str]:
    result = subprocess.run(
        [str(binary)],
        input="\n".join(program.commands) + "\n",
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        print(result.stderr.rstrip(), file=sys.stderr)
        raise SystemExit(f"driver failed on: {program.commands}")
    return result.stdout.split("\n")


def compare(program: Program, produced: list[str]) -> list[str]:
    """Line up the observations. A `print` of a 2-D array spans lines, so the
    comparison walks the expected texts and consumes as many produced lines as
    each one has."""
    failures = []
    cursor = 0
    for expected in program.expected:
        span = expected.count("\n") + 1
        actual = "\n".join(produced[cursor : cursor + span])
        cursor += span
        if expected.startswith("ulp-values:"):
            a, b = expected.split()[1:], actual.split()[1:]
            same = len(a) == len(b) and all(_within_one_ulp(x, y) for x, y in zip(a, b))
        elif expected.startswith("matmul-values:"):
            a, b = expected.split()[1:], actual.split()[1:]
            same = len(a) == len(b) and all(math.isclose(float(x), float(y), rel_tol=5e-13, abs_tol=5e-13) for x, y in zip(a, b))
        elif expected.startswith("values:"):
            a, b = expected.split()[1:], actual.split()[1:]
            same = len(a) == len(b) and all(_same_number(x, y) for x, y in zip(a, b))
        elif expected.startswith("(") or not _numeric(expected):
            same = expected == actual
        else:
            same = _same_number(expected, actual)
        if not same:
            failures.append(f"   numpy {expected!r}\n   pyib  {actual!r}")
    return failures


def _within_one_ulp(expected: str, actual: str) -> bool:
    """float64 values at most one ulp apart, both NaN, or the same infinity."""
    import struct
    left, right = float(expected), float(actual)
    if left != left or right != right:
        return left != left and right != right
    if left == right:
        return True
    if math.isinf(left) or math.isinf(right) or (left < 0) != (right < 0):
        return False
    bits = lambda value: struct.unpack('<q', struct.pack('<d', abs(value)))[0]
    return abs(bits(left) - bits(right)) <= 1


def _numeric(text: str) -> bool:
    try:
        float(text)
        return True
    except ValueError:
        return False


def _same_number(expected: str, actual: str) -> bool:
    try:
        left, right = float(expected), float(actual)
    except ValueError:
        return False
    if left != left and right != right:  # both NaN
        return True
    return left == right


def main() -> int:
    try:
        import numpy as np
    except ImportError:
        print("fuzz_numpy_arrays: numpy not importable; skipped")
        return 0

    cast_programs, cast_refusals = join_cast_programs(np)
    matrix_casts, matrix_refusals = matmul_cast_programs(np)
    cast_refusals += matrix_refusals
    programs = blas_programs(np) + dense_kernel_programs(np) + matrix_casts + cast_programs + matmul_programs(np) + fixed_programs(np) + random_programs(np, 3000, seed=11) + ufunc_programs(np) + masked_programs(np) + half_repr_programs(np) + single_repr_programs(np) + ndim_programs(np) + typed_reduction_programs(np) + reshape_alias_programs(np) + binary_edge_programs(np) + join_programs(np)

    with tempfile.TemporaryDirectory() as tmpdir:
        binary = build(Path(tmpdir))
        # Validate policy/opcode before a zero-trip loop, not inside its body.
        for command, expected in [
            ('fromlist 0 0\nunary 0 999\n', 'unknown unary operator'),
            ('fromlist 2 0\nunary 0 0\n', 'not supported on a bool array'),
            ('fromlist 0 1 0\nunary 0 7\n', 'floating-point warnings'),
            ('fromlist 0 1 -1\nunary 0 2\n', 'floating-point warnings'),
            ('fromlist 0 1 1000\nunary 0 3\n', 'floating-point warnings'),
            ('fromlist 5 1 100\nunary 0 3\n', 'floating-point warnings'),
            ('linspace inf inf 16\nzeros 16\nmatmul 0 1 -1 -1 3\n', 'floating-point warnings'),
            ('linspace 1e300 1e300 16\nmatmul 0 0 -1 -1 3\n', 'floating-point warnings'),
        ] + cast_refusals:
            refused = subprocess.run([str(binary)], input=command, capture_output=True, text=True)
            if refused.returncode == 0 or expected not in refused.stderr:
                raise AssertionError((command, refused.returncode, refused.stderr))
        failures = 0
        checks = 0
        for failure in single_ulp_check(np, binary):
            failures += 1
            print("MISMATCH")
            print(failure)
        for program in programs:
            produced = run(binary, program)
            checks += len(program.expected)
            for failure in compare(program, produced):
                failures += 1
                if failures <= 10:
                    print("MISMATCH")
                    print(failure)

    print(
        f"fuzz_numpy_arrays: {checks - failures}/{checks} observations match "
        f"numpy {np.__version__} over {len(programs)} programs"
    )
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
