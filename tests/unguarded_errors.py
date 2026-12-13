#!/usr/bin/env python3
"""A runtime check that fails must stop the program, not read past the end.

A program with no `try`/`except` anywhere compiles out the
whole exception machinery -- the tables, the landing pads, the class hierarchy
-- and until that task, it also compiled out the *checks* that would have
raised. `print(xs.pop())` on an empty list read uninitialised memory and printed
it; `d["zz"]` on a missing key read the not-found sentinel's row; `"ab"[5]`
indexed past the string; `1 // 0` produced `inf`. All four answered wrongly with
nothing said.

Each shape is now a trap: a line on stderr naming the failure, then exit(1).
This harness cannot be a differential test -- CPython raises where pyib exits,
and the two are never going to print the same thing -- so it compiles each shape
on its own, runs it, and asserts on the *exit code and stderr* instead.

Run directly; `run_compare.py` skips it as a normal test and runs it as a
harness, the same way it does `memory_growth.py`.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

# Each shape is its own program because a program has no `try`/`except` only if
# *no* file in it does, and a program with one would raise instead of trapping.
# The expected substring is the CPython wording of the exception it would have
# raised, which is what lets a user map a trap to the failure it stands for.
SHAPES = [
    (
        "dict_iteration_growth",
        "d = {1: 10}\nfor key in d:\n    d[2] = 20\nprint('unreachable')\n",
        "dictionary changed size during iteration",
    ),
    (
        "dict_iteration_shrink",
        "d = {1: 10}\nfor key in d:\n    d.pop(key)\nprint('unreachable')\n",
        "dictionary changed size during iteration",
    ),
    (
        "dynamic_sequence_scalar_add",
        "def f(x):\n    return x + 1\nfor x in [[1, 2], 3]:\n    print(f(x))\n",
        'TypeError: can only concatenate list (not "int") to list',
    ),
    (
        "dynamic_scalar_sequence_add",
        "def f(x):\n    return 1 + x\nfor x in [[1, 2], 3]:\n    print(f(x))\n",
        "TypeError: unsupported operand type(s) for +: 'int' and 'list'",
    ),
    # `re` matches str only. A bytes operand whose tag is settled is refused at
    # compile time; one that is only known at run time stops here instead of
    # being read as a string id. The bytes come from `read_bytes()`, pyib's one
    # source of a real bytes value -- a `b"..."` literal is lowered as a str.
    # `{source}` is the program's own path, filled in below.
    (
        "re_bytes_pattern_untyped",
        "import re\nfrom pathlib import Path\n"
        "for p in [Path('{source}').read_bytes(), 'a']:\n    print(re.match(p, 'a'))\n",
        "re: a bytes pattern is not supported",
    ),
    (
        "re_bytes_subject_untyped",
        "import re\nfrom pathlib import Path\n"
        "for s in [Path('{source}').read_bytes(), 'a']:\n    print(re.search('a', s))\n",
        "re: a bytes subject is not supported",
    ),
    (
        "reraise_without_handler",
        "raise\n",
        "RuntimeError: No active exception to reraise",
    ),
    (
        "removeprefix_non_string",
        'print("abc".removeprefix(42))\n',
        "pyib: str.removeprefix() argument must be str",
    ),
    (
        "removesuffix_non_string",
        'print("abc".removesuffix(None))\n',
        "pyib: str.removesuffix() argument must be str",
    ),
    (
        "pop_empty_list",
        "xs = []\nprint(xs.pop())\n",
        "pyib: pop from empty list",
    ),
    (
        "missing_key",
        'd = {"a": 1}\nprint(d["zz"])\n',
        "pyib: key not found",
    ),
    (
        "string_index",
        'print("ab"[5])\n',
        "pyib: string index out of range",
    ),
    (
        "division_by_zero",
        "print(1 // 0)\n",
        "pyib: integer division or modulo by zero",
    ),
    (
        "negative_shift",
        "def f(n):\n    return 1 >> n\nprint(f(-1))\n",
        "negative shift count",
    ),
    (
        "left_shift_range",
        "def f(n):\n    return 1 << n\nprint(f(64))\n",
        "integer arithmetic exceeded 2**53",
    ),
    (
        "left_shift_wraparound",
        "def f(x):\n    return x << 63\nprint(f(2))\n",
        "integer arithmetic exceeded 2**53",
    ),
    (
        "shift_non_integer",
        "def f(x):\n    return x >> 1\nprint(f(1.0))\n",
        "shift operands must be integers",
    ),
    (
        "round_overflow",
        "print(round(1.6e308, -308))\n",
        "rounded value too large to represent",
    ),
    (
        "round_integer_domain",
        "def f(x):\n    return round(x)\nprint(f(1e100))\n",
        "integer arithmetic exceeded 2**53",
    ),
    # Former arithmetic-range refusals now have exact success coverage in
    # cases/bigint_arithmetic.py, including loop exits through `break`.
    # An array of more than one element has no truth value. In a program that
    # models exceptions this raises `ValueError` with numpy's words; here there
    # is no `try` anywhere, so it traps with the same words -- which is the half
    # `tests/cases/numpy_arrays.py` cannot check, since a program that can catch it is
    # a program that never traps.
    (
        "array_truth_value",
        "import numpy as np\n"
        "a = np.array([1.0, 2.0])\n"
        "if a == a:\n"
        "    print(\"unreachable\")\n",
        "pyib: The truth value of an array with more than one element is ambiguous.",
    ),
    # `statistics` errors are StatisticsError in CPython; pyib has nothing
    # catchable, so each is a trap carrying the same wording. The empty-data
    # and non-numeric refusals live here rather than in the differential
    # suite because CPython answers with a traceback, which stderr can never
    # match.
    (
        "statistics_mean_empty",
        "import statistics\nprint(statistics.mean([]))\n",
        "pyib: mean requires at least one data point",
    ),
    (
        "statistics_variance_short",
        "import statistics\nprint(statistics.variance([5]))\n",
        "pyib: variance requires at least two data points",
    ),
    (
        "statistics_mode_unhashable",
        "import statistics\nprint(statistics.mode([[1], [2]]))\n",
        "pyib: mode requires hashable values",
    ),
    (
        "statistics_median_non_numeric",
        "import statistics\nprint(statistics.median([\"a\", \"b\"]))\n",
        "pyib: median requires numeric data",
    ),
    # An instance reaching an operator no class overloads. Arithmetic on an
    # unsettled value applies the machine operation to the *payload*, so this
    # used to print a number computed from the instance's row id -- `2 * v` gave
    # `0.0` for a class with `__mul__` and no `__rmul__`, silently. CPython
    # raises `TypeError: unsupported operand type(s)`; the trap says the same
    # and names the method it looked for, which is the difference between "the
    # answer was 0.0" and "define __rmul__".
    (
        "operand_without_dunder",
        "class V:\n"
        "    def __init__(self, x):\n"
        "        self.x = x\n"
        "    def __mul__(self, k):\n"
        "        return V(self.x * k)\n"
        "print(2 * V(3))\n",
        "TypeError: unsupported operand type(s) for *: 'int' and 'V'",
    ),
    # A local read on a path that never assigned it (CPython's LOAD_FAST_CHECK),
    # including after a loop whose body did not run.
    (
        "unbound_local",
        "def last(n):\n"
        "    for i in range(n):\n"
        "        value = i\n"
        "    return value\n"
        "print(last(3))\n"
        "print(last(0))\n",
        "UnboundLocalError: cannot access local variable 'value' where it is not associated with a value",
    ),
    # Arguments that cannot bind are CPython's TypeError when the call runs.
    (
        "call_missing_argument",
        "def f(a, b):\n    return a + b\nprint(f(1, 2))\nprint(f(1))\n",
        "TypeError: f() missing 1 required positional argument: 'b'",
    ),
]


def main() -> int:
    tests_dir = Path(__file__).resolve().parent
    project_root = tests_dir.parent
    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)

    failed = False
    for name, program, expected in SHAPES:
        source = artifacts / f"unguarded_{name}.py"
        binary = artifacts / f"unguarded_{name}"
        source.write_text(program.replace("{source}", source.as_posix()), encoding="utf-8")

        build = subprocess.run(
            [str(pyib), str(source), str(binary)], capture_output=True, text=True
        )
        if build.returncode != 0:
            print(f"[FAIL] {name}: pyib failed to compile it")
            print(build.stdout, build.stderr, file=sys.stderr)
            failed = True
            continue

        run = subprocess.run(
            [str(binary)], capture_output=True, text=True, encoding="utf-8"
        )
        if run.returncode == 0:
            print(f"[FAIL] {name}: exited 0, expected a trap")
            print(f"  stdout: {run.stdout!r}")
            failed = True
        elif expected not in run.stderr:
            print(f"[FAIL] {name}: trap did not name the failure")
            print(f"  wanted: {expected!r}")
            print(f"  stderr: {run.stderr!r}")
            failed = True
        else:
            print(f"[PASS] {name}: trapped as expected")

    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
