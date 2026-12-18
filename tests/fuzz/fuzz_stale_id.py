#!/usr/bin/env python3
"""Differential test of correct behaviour *under* row reuse.

The IR path reclaims a dropped container's row -- generation bumped, index
pushed onto the free list -- and hands it out again at the next allocation. A
program that builds a container inside a function and drops it therefore cycles
a handful of rows thousands of times, and the compiled output still has to read
the *new* occupant of each row. That is the property this harness checks, by
generating a program that allocates and drops every recycling table (lists,
dicts, strings, and a list of dicts) and diffing its output against CPython.

It is a differential test, not a trap test. Generated code indexes a table
through `emit_id_table_slot`, which masks off the generation and does not check
it -- so a stale id used *inline by emitted code* would slip through this
harness. What it does cover is the runtime's checked entry points (every
runtime function that takes an id goes through `pyib_id_index_checked`) and the
differential behaviour of the whole program under reuse; a recycle that handed
out a live row, or freed a returned one, would change the output and fail here.

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness and does not
try to compile it as a test.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

# A program that cycles rows through every recycling table. The three `*_work`
# helpers drop their container each iteration (reclaimed, row reused); the
# list-of-dicts recycles three rows at once; the returned-list helper must
# *escape* its frame region rather than be reclaimed; and `kept` is a container
# retained across all of the reclaiming, whose row must never be handed out
# again while it is reachable.
PROGRAM = """\
def list_work(n):
    total = 0
    for i in range(n):
        xs = [i, i + 1, i + 2]
        total = total + len(xs)
    return total


def dict_work(n):
    total = 0
    for i in range(n):
        d = {"k": i, "v": i * 2}
        total = total + d["k"] + d["v"]
    return total


def string_work(n):
    total = 0
    for i in range(n):
        s = f"item {i}"
        total = total + len(s)
    return total


def nested_work(n):
    total = 0
    for i in range(n):
        row = [{"i": i}, {"i": i + 1}]
        total = total + row[0]["i"] + row[1]["i"]
    return total


def make_and_return(i):
    return [i, i + 1]


total = 0
for i in range(40):
    xs = make_and_return(i)
    total = total + len(xs)

kept = [1, 2, 3, 4]

print(list_work(60))
print(dict_work(60))
print(string_work(60))
print(nested_work(60))
print(total)
print(kept)
print(len(kept), sum(kept))
"""


def main() -> int:
    tests_dir = Path(__file__).resolve().parents[1]
    project_root = tests_dir.parent
    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)
    source = artifacts / "fuzz_stale_id_generated.py"
    binary = artifacts / "fuzz_stale_id_generated"

    source.write_text(PROGRAM, encoding="utf-8")

    build = subprocess.run(
        [str(pyib), str(source), str(binary)], capture_output=True, text=True
    )
    if build.returncode != 0:
        print(build.stdout, build.stderr, file=sys.stderr)
        print("pyib failed to compile the stale-id program")
        return 1

    native = subprocess.run([str(binary)], capture_output=True, text=True, encoding="utf-8")
    expected = subprocess.run(
        [sys.executable, str(source)], capture_output=True, text=True, encoding="utf-8"
    )
    if native.stdout != expected.stdout:
        print("the stale-id program diverged from CPython under row reuse")
        print(f"  pyib   : {native.stdout!r}")
        print(f"  cpython: {expected.stdout!r}")
        return 1

    print("the stale-id program matches CPython under row reuse")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
