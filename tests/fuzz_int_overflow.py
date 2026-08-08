#!/usr/bin/env python3
"""Differential test for the 2**53 integer range check.

pyib has one number type, so a Python `int` is a double and stops being exact
past 2**53. The check traps there rather than returning a quietly wrong answer,
and it has two ways to be wrong -- so both directions are tested here:

  * *silent* -- integer arithmetic that leaves the exact range and is not
    reported. That is the bug the check exists to remove.
  * *false* -- a trap on arithmetic that was never in danger. Float arithmetic
    past 2**53 is correct, because there the double *is* the answer CPython
    computes, and killing such a program is strictly worse than the status quo.

The second is the reason this cannot be an ordinary `run_compare.py` case: the
trapping programs are ones CPython runs happily, and the harness there compares
exit status and stderr against CPython. Run directly.
"""
from __future__ import annotations

import itertools
import subprocess
import sys
from pathlib import Path

# Programs whose integer arithmetic leaves the exact range. CPython prints an
# exact answer for each; pyib must refuse rather than print a different one.
MUST_TRAP = {
    "successor of the largest exact integer": """
a = 9007199254740992
print(a + 1)
""",
    "accumulating past the range": """
total = 9007199254740000
i = 0
while i < 2000:
    total = total + 1
    i = i + 1
print(total)
""",
    "factorial": """
product = 1
for i in range(1, 25):
    product = product * i
print(product)
""",
    "repeated doubling": """
value = 1
for _ in range(60):
    value = value * 2
print(value)
""",
    "negative direction": """
a = -9007199254740992
print(a - 1)
""",
    "int() feeding the arithmetic": """
n = int("9007199254740992")
print(n + 1)
""",
}

# Programs that must run and agree with CPython. Anything here that traps is a
# correct program pyib has started rejecting.
MUST_RUN = {
    "float arithmetic past the range": """
x = 1e300
print(x * 2.0)
y = 1e15
print(y * 100.0)
""",
    "integral-valued floats doubling well past 2**53": """
z = 1.0
i = 0
while i < 60:
    z = z * 2.0
    i = i + 1
print(z)
""",
    # Results are compared against CPython, so these avoid printing a *whole*
    # float: pyib renders that without its `.0` (the documented single-number-
    # type divergence), which would fail here for a reason that has nothing to
    # do with the range check. Comparisons stand in where the value is whole.
    "int times float is float arithmetic": """
n = 1000000
print(n * 1e12)
print(n * 2.5 == 2500000.0)
""",
    "true division leaves the integers": """
a = 9007199254740992
print(a / 3)
print(7 / 2)
print(a / 0.5 > 10000000000000000.0)
""",
    "integer arithmetic just under the limit": """
a = 9007199254740990
print(a + 1)
print(a - 1)
print(-a + 1)
""",
    "ordinary loops and accumulators": """
total = 0
for i in range(1000):
    total = total + i * 3
print(total)

product = 1
for i in range(1, 15):
    product = product * i
print(product)
""",
    "len and int results": """
items = [1, 2, 3, 4, 5]
n = len(items)
print(n * 1000)
print(int("123") + 456)
print(len("hello") * len(items))
""",
    "floor division and modulo stay in range": """
a = 9007199254740990
print(a // 2)
print(a % 1000)
print((a // 2) + 1)
""",
    "function returns and parameters": """
def scale(value, factor):
    return value * factor

print(scale(1000, 1000))
print(scale(2, 3))
""",
    "mixed comparisons and bools": """
a = 100
print(a + True)
print(a * 2 == 200)
""",
}


def build(pyib: Path, work: Path, name: str, source: str) -> tuple[Path, str]:
    slug = "".join(ch if ch.isalnum() else "_" for ch in name)
    script = work / f"int_overflow_{slug}.py"
    binary = work / f"int_overflow_{slug}"
    script.write_text(source)
    compiled = subprocess.run(
        [str(pyib), str(script), str(binary)], capture_output=True, text=True
    )
    if compiled.returncode != 0:
        return script, f"pyib failed to compile it: {compiled.stderr.strip()}"
    return script, ""


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    pyib = root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    work = root / "tests" / ".pyib_artifacts"
    work.mkdir(exist_ok=True)

    failures = []

    for name, source in MUST_TRAP.items():
        script, error = build(pyib, work, name, source)
        if error:
            failures.append(f"  {name}: {error}")
            continue
        binary = script.with_suffix("")
        result = subprocess.run([str(binary)], capture_output=True, text=True)
        if result.returncode == 0:
            cpython = subprocess.run(
                [sys.executable, str(script)], capture_output=True, text=True
            ).stdout.strip()
            failures.append(
                f"  {name}: ran to completion instead of trapping\n"
                f"    pyib printed:    {result.stdout.strip()!r}\n"
                f"    cpython printed: {cpython!r}"
            )
        elif "2**53" not in result.stderr:
            failures.append(
                f"  {name}: trapped, but not with the range message\n"
                f"    stderr: {result.stderr.strip()!r}"
            )

    for name, source in MUST_RUN.items():
        script, error = build(pyib, work, name, source)
        if error:
            failures.append(f"  {name}: {error}")
            continue
        binary = script.with_suffix("")
        actual = subprocess.run([str(binary)], capture_output=True, text=True)
        expected = subprocess.run(
            [sys.executable, str(script)], capture_output=True, text=True
        )
        if actual.returncode != 0:
            failures.append(
                f"  {name}: trapped on arithmetic that was never in danger\n"
                f"    stderr: {actual.stderr.strip()!r}"
            )
        elif actual.stdout != expected.stdout:
            # Which line first, not just that the outputs differ: a program
            # here prints several values and only one of them is the one that
            # left the range.
            got_lines = actual.stdout.splitlines()
            want_lines = expected.stdout.splitlines()
            first = next(
                (
                    i
                    for i, (g, w) in enumerate(
                        itertools.zip_longest(got_lines, want_lines)
                    )
                    if g != w
                ),
                None,
            )
            failures.append(
                f"  {name}: disagrees with CPython, first at line {first}\n"
                f"    cpython: {expected.stdout.strip()!r}\n"
                f"    pyib:    {actual.stdout.strip()!r}"
            )

    total = len(MUST_TRAP) + len(MUST_RUN)
    if failures:
        print(f"{len(failures)} of {total} integer-range cases failed:\n")
        print("\n".join(failures))
        return 1

    print(
        f"all {total} integer-range cases behave: "
        f"{len(MUST_TRAP)} trap, {len(MUST_RUN)} match CPython"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
