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
import os
import re
import subprocess
import sys
from pathlib import Path

# Both frontends, because the check is a property of the compiler and not of
# one path through it. It was a property of one path: `integer_ops` came from
# an abstract interpretation over bytecode, so a unit lowered from source got
# an empty set and its arithmetic wrapped silently instead of trapping. This
# harness existed and did not catch it, because it never set `PYIB_FRONTEND`.
FRONTENDS = (
    ("bytecode", {}),
    ("source", {"PYIB_FRONTEND": "source-only"}),
)

# A source-frontend refusal, which is a skip rather than a failure: the subset
# is small on purpose and a program outside it falls back to bytecode in
# ordinary use. Asserted to be a *placed* diagnostic so a crash cannot pass as
# a refusal.
REFUSAL = re.compile(r"^error: [^\n]+:\d+:\d+: ")

# Programs whose integer arithmetic leaves the exact range. CPython prints an
# exact answer for each; pyib must promote rather than round or refuse.
MUST_PROMOTE = {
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
}

# General nonexact int(str) conversion is a later stage; exact legacy inputs
# remain accepted and participate in the checked promotion path.
MUST_TRAP = {"nonexact int string conversion remains deferred": '''
n = int("9007199254740993")
print(n + 1)
'''}
MUST_PROMOTE["exact wide int() feeding arithmetic"] = '''
n = int("9007199254740992")
print(n + 1)
'''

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


# What `build` returns instead of an error when the source frontend refuses a
# program: not a failure, and not a case that ran either.
MUST_RUN.update(MUST_PROMOTE)
SKIPPED = "skipped"


def build(
    pyib: Path, work: Path, name: str, source: str, frontend: str, env: dict[str, str]
) -> tuple[Path, Path, str]:
    slug = "".join(ch if ch.isalnum() else "_" for ch in name)
    script = work / f"int_overflow_{slug}.py"
    binary = work / f"int_overflow_{slug}_{frontend}"
    script.write_text(source)
    compiled = subprocess.run(
        [str(pyib), str(script), str(binary)],
        capture_output=True,
        text=True,
        env={**os.environ, **env},
    )
    if compiled.returncode != 0:
        stderr = compiled.stderr.strip()
        if frontend == "source" and REFUSAL.search(stderr):
            return script, binary, SKIPPED
        return script, binary, f"pyib failed to compile it: {stderr}"
    return script, binary, ""


def check(pyib: Path, work: Path, frontend: str, env: dict[str, str]) -> tuple[list[str], int]:
    """Every case through one frontend: the failures, and how many it reached."""
    failures: list[str] = []
    reached = 0

    for name, source in MUST_TRAP.items():
        label = f"{name} [{frontend}]"
        script, binary, error = build(pyib, work, name, source, frontend, env)
        if error == SKIPPED:
            continue
        if error:
            failures.append(f"  {label}: {error}")
            continue
        reached += 1
        result = subprocess.run([str(binary)], capture_output=True, text=True)
        if result.returncode == 0:
            cpython = subprocess.run(
                [sys.executable, str(script)], capture_output=True, text=True
            ).stdout.strip()
            failures.append(
                f"  {label}: ran to completion instead of trapping\n"
                f"    pyib printed:    {result.stdout.strip()!r}\n"
                f"    cpython printed: {cpython!r}"
            )
        elif not any(word in result.stderr for word in ("2**53", "small-integer", "integer")):
            failures.append(
                f"  {label}: trapped, but not with the range message\n"
                f"    stderr: {result.stderr.strip()!r}"
            )

    for name, source in MUST_RUN.items():
        label = f"{name} [{frontend}]"
        script, binary, error = build(pyib, work, name, source, frontend, env)
        if error == SKIPPED:
            continue
        if error:
            failures.append(f"  {label}: {error}")
            continue
        reached += 1
        actual = subprocess.run([str(binary)], capture_output=True, text=True)
        expected = subprocess.run(
            [sys.executable, str(script)], capture_output=True, text=True
        )
        if actual.returncode != 0:
            failures.append(
                f"  {label}: trapped on arithmetic that was never in danger\n"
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
                f"  {label}: disagrees with CPython, first at line {first}\n"
                f"    cpython: {expected.stdout.strip()!r}\n"
                f"    pyib:    {actual.stdout.strip()!r}"
            )

    return failures, reached


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    pyib = root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    work = root / "tests" / ".pyib_artifacts"
    work.mkdir(exist_ok=True)

    failures: list[str] = []
    reached: dict[str, int] = {}
    for frontend, env in FRONTENDS:
        found, count = check(pyib, work, frontend, env)
        failures += found
        reached[frontend] = count

    total = len(MUST_TRAP) + len(MUST_RUN)
    if failures:
        print(f"{len(failures)} integer-range cases failed:\n")
        print("\n".join(failures))
        return 1

    print(
        f"all {total} integer-range cases behave: "
        f"{len(MUST_TRAP)} trap, {len(MUST_RUN)} match CPython"
    )
    # Per frontend, because a frontend that refuses every case would otherwise
    # pass this harness in silence.
    for frontend, count in reached.items():
        print(f"  {frontend}: {count}/{total} reached")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
