#!/usr/bin/env python3
"""The type matrix: every builtin operation on every kind of value, typed and
untyped, against CPython.

pyib specialises an operation when the compiler knows a value's type and
dispatches on the runtime tag when it does not. The bugs that hurt most were
in the second half, and they were silent: an ndarray read as a list row by
`len` or a loop, a str matched byte by byte by `re`. Each was found by
accident. This harness looks for them on purpose.

For each value kind and each operation it compiles a program that applies the
operation twice -- to the value held in a plain variable (the compiler knows
its type) and to the same value taken out of a list that also holds an int
(it does not) -- and classifies the outcome against CPython:

  match     the same printed result or the same exception type
  refused   pyib refused to compile it, or stopped with a message naming why;
            an honest gap, not an error
  raise     both raised, but different exception types
  WRONG     pyib printed a different result; this is the failure mode the
            matrix exists to find

Operations run one after another in one program per value; when pyib refuses
or stops at one, the program is regenerated from the next operation on, so
one stop never hides the rest. The run fails if any cell is WRONG or raise
and is not listed in KNOWN, the record of gaps found and not yet closed.

    python3.12 tests/fuzz_type_matrix.py            # summary and failures
    python3.12 tests/fuzz_type_matrix.py --table    # every cell

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from harness import require_pyib

# name -> (setup lines, expression building the value)
VALUES = {
    "int": ([], "3"),
    "float": ([], "2.5"),
    "bool": ([], "True"),
    "none": ([], "None"),
    "str": ([], '"ab"'),
    "str_unicode": ([], '"añ中"'),
    "list": ([], "[3, 1, 2]"),
    "tuple": ([], "(3, 1, 2)"),
    "dict": ([], '{"k": 1, "j": 2}'),
    "set": ([], "{3, 1, 2}"),
    "bytes": ([], '"ab".encode()'),
    "range": ([], "range(1, 4)"),
    "array": (["import numpy as np"], "np.array([3.0, 1.0, 2.0])"),
    "array_2d": (["import numpy as np"], "np.array([[3, 1], [2, 4]])"),
    "np_scalar": (["import numpy as np"], "np.float64(1.5)"),
    "object": (["class Thing:", "    pass"], "Thing()"),
    "counter": (["from collections import Counter"], 'Counter("abca")'),
    "defaultdict": (["from collections import defaultdict"], 'defaultdict(list, {"k": [1]})'),
    "ordereddict": (["from collections import OrderedDict"], 'OrderedDict([("b", 1), ("a", 2)])'),
}

# name -> expression over `v`. Each result is printed with repr, after
# normalising what CPython itself leaves unspecified (an object's address).
OPERATIONS = {
    "len": "len(v)",
    "list": "list(v)",
    "comprehension": "[x for x in v]",
    "for": "loop(v)",
    "tuple": "tuple(v)",
    "sum": "sum(v)",
    "sorted": "sorted(v)",
    "min": "min(v)",
    "max": "max(v)",
    "str": "str(v)",
    "repr": "repr(v)",
    "bool": "bool(v)",
    "index0": "v[0]",
    "index_last": "v[-1]",
    "slice": "v[0:2]",
    "contains_1": "1 in v",
    "contains_str": '"a" in v',
    "equal_self": "v == v",
    "add_self": "v + v",
    "mul_2": "v * 2",
    "join": '"-".join(v)',
}

EXCEPTIONS = ["TypeError", "ValueError", "KeyError", "IndexError", "AttributeError",
              "ZeroDivisionError", "OverflowError", "Exception"]

# Cells whose pyib result is known to differ, so the matrix gates on new
# regressions while the record of open gaps lives here. Key: (value, op,
# context) with context "typed" or "untyped".
KNOWN: dict[tuple[str, str, str], str] = {
    ("defaultdict", "slice", context): "d[0:2] stores a default under the slice key; "
    "pyib has no slice values to use as keys, so it raises KeyError"
    for context in ("typed", "untyped")
}


def program(value: str, ops: list[str]) -> str:
    setup, expression = VALUES[value]
    lines = list(setup) + [
        "def loop(v):",
        "    out = []",
        "    for x in v:",
        "        out.append(x)",
        "    return out",
        "def show(name, thunk):",
        "    try:",
        "        result = thunk()",
        "        text = repr(result)",
        "        if ' object at 0x' in text:",
        "            text = text.split(' object at 0x')[0] + '>'",
        "        print(name + ' = ' + text)",
    ]
    for exception in EXCEPTIONS:
        lines += [f"    except {exception}:", f"        print(name + ' ! {exception}')"]
    lines.append(f"typed = {expression}")
    lines.append(f"mixed = [{expression}, 0]")
    lines.append("untyped = mixed[0]")
    for op in ops:
        for context in ("typed", "untyped"):
            body = re.sub(r"\bv\b", context, OPERATIONS[op])
            lines.append(f"show('{op} {context}', lambda: {body})")
    return "\n".join(lines) + "\n"


def parse(stdout: str) -> dict[str, str]:
    out = {}
    for line in stdout.splitlines():
        parts = line.split(" ", 2)
        if len(parts) == 3:
            out[parts[0] + " " + parts[1]] = parts[2]
    return out


def run_pyib(pyib: Path, source: Path, binary: Path) -> tuple[dict[str, str], str | None]:
    """The cells pyib printed, and why it stopped early (None if it did not)."""
    build = subprocess.run([str(pyib), str(source), str(binary)], capture_output=True, text=True)
    if build.returncode != 0:
        reason = next((line for line in build.stderr.splitlines() if "error" in line.lower()),
                      build.stderr.strip()[-200:])
        return {}, "compile: " + reason.strip()
    run = subprocess.run([str(binary)], capture_output=True, text=True, timeout=60)
    cells = parse(run.stdout)
    if run.returncode != 0:
        reason = run.stderr.strip().splitlines()[-1] if run.stderr.strip() else f"exit {run.returncode}"
        return cells, "stopped: " + reason
    return cells, None


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--table", action="store_true", help="print every cell")
    parser.add_argument("--values", help="comma-separated subset of value kinds")
    args = parser.parse_args()
    pyib = require_pyib()
    values = args.values.split(",") if args.values else list(VALUES)
    ops = list(OPERATIONS)
    rows = []  # (value, op, context, status, detail)
    with tempfile.TemporaryDirectory(prefix="pyib-type-matrix-") as directory:
        work = Path(directory)
        for value in values:
            reference_source = work / f"{value}_ref.py"
            reference_source.write_text(program(value, ops))
            want = parse(subprocess.run([sys.executable, str(reference_source)],
                                        capture_output=True, text=True).stdout)
            got: dict[str, str] = {}
            stops: dict[str, str] = {}
            remaining = ops
            while remaining:
                source = work / f"{value}.py"
                source.write_text(program(value, remaining))
                cells, stop = run_pyib(pyib, source, work / value)
                got.update(cells)
                if stop is None:
                    break
                if stop.startswith("compile: "):
                    # Which operation the compiler refused is not in its
                    # message, so each remaining one is compiled on its own.
                    for op in remaining:
                        source.write_text(program(value, [op]))
                        cells, single = run_pyib(pyib, source, work / value)
                        got.update(cells)
                        if single is not None:
                            for context in ("typed", "untyped"):
                                if f"{op} {context}" not in cells:
                                    stops[f"{op} {context}"] = single
                    break
                # The first operation with a context missing is where it stopped.
                done = [op for op in remaining
                        if f"{op} typed" in cells and f"{op} untyped" in cells]
                stopped_at = next((op for op in remaining if op not in done), None)
                if stopped_at is None:
                    break
                for context in ("typed", "untyped"):
                    key = f"{stopped_at} {context}"
                    if key not in cells:
                        stops[key] = stop
                remaining = remaining[remaining.index(stopped_at) + 1:]
            for op in ops:
                for context in ("typed", "untyped"):
                    key = f"{op} {context}"
                    expected = want.get(key)
                    if key in stops:
                        status, detail = "refused", stops[key]
                    elif key not in got:
                        status, detail = "refused", "not reached"
                    elif got[key] == expected:
                        status, detail = "match", expected
                    elif got[key].startswith("! ") and (expected or "").startswith("! "):
                        status, detail = "raise", f"pyib {got[key]} / CPython {expected}"
                    else:
                        status, detail = "WRONG", f"pyib {got[key]!r} / CPython {expected!r}"
                    rows.append((value, op, context, status, detail))

    counts: dict[str, int] = {}
    for row in rows:
        counts[row[3]] = counts.get(row[3], 0) + 1
    print("type matrix: " + ", ".join(f"{counts.get(s, 0)} {s}" for s in ("match", "refused", "raise", "WRONG"))
          + f" of {len(rows)} cells")
    failures = [row for row in rows if row[3] in ("WRONG", "raise") and row[:3] not in KNOWN]
    shown = rows if args.table else failures
    for value, op, context, status, detail in shown:
        print(f"  {status:7} {value:12} {op:14} {context:7} {detail}")
    if failures:
        print(f"{len(failures)} cells differ from CPython and are not in KNOWN")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
