"""Shared plumbing for the harnesses that generate a program, compile it with
pyib and compare what it prints with CPython's run of the same source.

Each `fuzz_*` script used to carry its own copy of this: find the compiler,
write under `.pyib_artifacts/`, build, run both, then diff line by line. The
copies had drifted -- some checked exit status and some did not, some
compared with `zip` and so reported output that stopped early as no
mismatches at all -- so they live here once.

A failure that leaves nothing to compare (no compiler, a compile error, a
crashed run) prints why and exits; the harness's `main` only sees outputs.
"""

from __future__ import annotations

import itertools
import subprocess
import sys
from pathlib import Path
from typing import Callable, Sequence

ROOT = Path(__file__).resolve().parent.parent
PYIB = ROOT / "target" / "release" / "pyib"
ARTIFACTS = ROOT / "tests" / ".pyib_artifacts"


def require_pyib() -> Path:
    """The release compiler, or exit 2 when it has not been built."""
    if not PYIB.exists():
        print(f"compiler not built: {PYIB}", file=sys.stderr)
        raise SystemExit(2)
    return PYIB


def artifacts() -> Path:
    """`tests/.pyib_artifacts`, created on first use. Each harness writes only
    under its own name there, which is what lets run_compare run them at once."""
    ARTIFACTS.mkdir(exist_ok=True)
    return ARTIFACTS


def outputs(name: str, program: str, *, raw: bool = False) -> tuple[list, list]:
    """Compile `program` as `<name>_generated` and run it under pyib and CPython.

    Returns (pyib lines, CPython lines): `str` lines decoded as UTF-8, or
    `bytes` lines with `raw`, for output that is not valid UTF-8. Exits 1,
    having printed why, if pyib cannot compile the program or either run
    exits non-zero -- a crash is never a set of lines to compare.
    """
    pyib = require_pyib()
    source = artifacts() / f"{name}_generated.py"
    binary = artifacts() / f"{name}_generated"
    source.write_text(program, encoding="utf-8")
    build = subprocess.run([str(pyib), str(source), str(binary)], capture_output=True, text=True)
    if build.returncode != 0:
        print(build.stdout, build.stderr, file=sys.stderr)
        print(f"pyib failed to compile {source.name}")
        raise SystemExit(1)
    text = {} if raw else {"text": True, "encoding": "utf-8"}
    native = subprocess.run([str(binary)], capture_output=True, **text)
    expected = subprocess.run([sys.executable, str(source)], capture_output=True, **text)
    if native.returncode != 0 or expected.returncode != 0:
        print(f"execution failed: pyib exited {native.returncode}, CPython {expected.returncode}",
              file=sys.stderr)
        print(native.stderr, expected.stderr, file=sys.stderr)
        raise SystemExit(1)
    return native.stdout.splitlines(), expected.stdout.splitlines()


def mismatches(got: Sequence, want: Sequence) -> list[tuple[int, object, object]]:
    """(index, pyib line, CPython line) for every line that differs.

    zip_longest, not zip: output that simply stops early is a difference too,
    and the shorter side reads as None."""
    return [
        (i, g, w) for i, (g, w) in enumerate(itertools.zip_longest(got, want)) if g != w
    ]


def report(
    got: Sequence,
    want: Sequence,
    noun: str,
    *,
    describe: Callable[[int], str] = lambda i: f"line {i}",
    limit: int = 10,
) -> int:
    """Compare the two runs' lines; print the verdict and return the exit code.

    On a difference it prints how many of the CPython lines differ, where the
    first one is -- a run of mismatches starting at a round index is a bound
    being hit, which reads nothing like a wrong value -- and the first `limit`
    of them, each labelled by `describe(index)`."""
    found = mismatches(got, want)
    if not found:
        print(f"all {len(want)} {noun} match CPython")
        return 0
    print(
        f"{len(found)} of {len(want)} {noun} differ from CPython"
        f" (pyib printed {len(got)} lines, CPython {len(want)}),"
        f" first at {describe(found[0][0])}"
    )
    for i, g, w in found[:limit]:
        print(f"  {describe(i)}: pyib {g!r} != cpython {w!r}")
    if len(found) > limit:
        print(f"  ... and {len(found) - limit} more")
    return 1
