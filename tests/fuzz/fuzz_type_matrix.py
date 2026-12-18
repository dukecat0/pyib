#!/usr/bin/env python3
"""The type matrix: every builtin operation on every kind of value, typed and
untyped, against CPython.

pyib specialises an operation when the compiler knows a value's type and
dispatches on the runtime tag when it does not. The bugs that hurt most were
in the second half, and they were silent: an ndarray read as a list row by
`len` or a loop, a str matched byte by byte by `re`, `sum` adding table ids,
`except 42` matching nothing. Each was found by accident. This harness looks
for them on purpose: an operation on a value whose tag is unknown at compile
time goes through runtime/protocol.c, whose entries are total over every tag,
and this is the check that they are.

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
  CRASH     the executable died on a signal or tripped a table-id check: a
            payload read as the wrong kind, which is a WRONG that happened to
            be caught

Every program runs in each mode: the bytecode and source frontends, JIT and
AOT. Operations run one after another in one program per value; when pyib
refuses or stops at one, the program is regenerated from the next operation
on, so one stop never hides the rest. The run fails if any cell is WRONG,
raise or CRASH and is not listed in KNOWN, the record of gaps found and not
yet closed.

    python3.12 tests/fuzz_type_matrix.py              # summary and failures
    python3.12 tests/fuzz_type_matrix.py --table      # every cell
    python3.12 tests/fuzz_type_matrix.py --modes bytecode-aot --values list,array

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import require_pyib

# name -> (setup lines, expression building the value)
VALUES = {
    "int": ([], "3"),
    "float": ([], "2.5"),
    "bool": ([], "True"),
    "none": ([], "None"),
    "complex": ([], "complex(1, 2)"),
    "bigint": ([], "2 ** 70"),
    "str": ([], '"ab"'),
    "str_unicode": ([], '"añ中"'),
    "list": ([], "[3, 1, 2]"),
    "nested": ([], "[[3, 1], [2]]"),
    "tuple": ([], "(3, 1, 2)"),
    "dict": ([], '{"k": 1, "j": 2}'),
    "set": ([], "{3, 1, 2}"),
    "frozenset": ([], "frozenset({3, 1, 2})"),
    "bytes": ([], '"ab".encode()'),
    "range": ([], "range(1, 4)"),
    "generator": ([], "(n for n in [3, 1, 2])"),
    "array": (["import numpy as np"], "np.array([3.0, 1.0, 2.0])"),
    "array_2d": (["import numpy as np"], "np.array([[3, 1], [2, 4]])"),
    "np_scalar": (["import numpy as np"], "np.float64(1.5)"),
    "object": (["class Thing:", "    pass"], "Thing()"),
    "class": (["class Thing:", "    pass"], "Thing"),
    "function": (["def fn():", "    return 1"], "fn"),
    "exc_class": ([], "KeyError"),
    "exc_other": ([], "ValueError"),
    "exc_tuple": ([], "(ValueError, KeyError)"),
    "exception": ([], 'KeyError("k")'),
    "path": (["from pathlib import Path"], 'Path("/a/b")'),
    "enum": (["import enum", "class Color(enum.Enum):", "    RED = 1", "    GREEN = 2"], "Color.RED"),
    "counter": (["from collections import Counter"], 'Counter("abca")'),
    "defaultdict": (["from collections import defaultdict"], 'defaultdict(list, {"k": [1]})'),
    "ordereddict": (["from collections import OrderedDict"], 'OrderedDict([("b", 1), ("a", 2)])'),
}

# name -> expression over `v`, or (helper lines, expression) where `CTX` in
# either names the context's global (`typed` or `untyped`): a helper that
# reads the global directly sees its type as the context has it, where one
# that takes `v` as a parameter merges the two callers' types. Each result is
# printed with repr, after normalising what CPython itself leaves unspecified
# (an address).
OPERATIONS: dict[str, str | tuple[list[str], str]] = {
    "len": "len(v)",
    "list": "list(v)",
    "comprehension": "[x for x in v]",
    "for": "loop(v)",
    "for_global": ([
        "def loop_CTX():",
        "    out = []",
        "    for x in CTX:",
        "        out.append(x)",
        "    return out",
    ], "loop_CTX()"),
    "for_enumerate": ([
        "def enumerate_CTX():",
        "    out = []",
        "    for i, x in enumerate(CTX):",
        "        out.append((i, x))",
        "    return out",
    ], "enumerate_CTX()"),
    "for_zip": ([
        "def zip_CTX():",
        "    out = []",
        "    for x, y in zip(CTX, [7, 8, 9]):",
        "        out.append((x, y))",
        "    return out",
    ], "zip_CTX()"),
    "enumerate": "list(enumerate(v))",
    "zip": "list(zip([7, 8, 9], v))",
    "next_iter": "next(iter(v))",
    "unpack": ([
        "def unpack_CTX():",
        "    first, *rest = CTX",
        "    return (first, rest)",
    ], "unpack_CTX()"),
    "tuple": "tuple(v)",
    "sum": "sum(v)",
    "sum_pair": "sum([v, v])",
    "sorted": "sorted(v)",
    "min": "min(v)",
    "max": "max(v)",
    "str": "str(v)",
    "repr": "repr(v)",
    "fstring": 'f"<{v}>"',
    "str_in_list": "str([v])",
    "repr_in_tuple": "repr((v, 1))",
    "bool": "bool(v)",
    "index0": "v[0]",
    "index_last": "v[-1]",
    "slice": "v[0:2]",
    "contains_1": "1 in v",
    "contains_str": '"a" in v',
    "equal_self": "v == v",
    "add_self": "v + v",
    "mul_2": "v * 2",
    "div_2": "v / 2",
    "neg": "-v",
    "join": '"-".join(v)',
    "except": ([
        "def catch_CTX():",
        "    try:",
        "        raise KeyError('k')",
        "    except CTX:",
        "        return 'caught'",
    ], "catch_CTX()"),
    "except_tuple": ([
        "def catch_tuple_CTX():",
        "    try:",
        "        raise KeyError('k')",
        "    except (ValueError, CTX):",
        "        return 'caught'",
    ], "catch_tuple_CTX()"),
}

EXCEPTIONS = ["TypeError", "ValueError", "KeyError", "IndexError", "AttributeError",
              "ZeroDivisionError", "OverflowError", "StopIteration", "Exception"]

MODES = {
    "bytecode-aot": ("bytecode", False),
    "bytecode-jit": ("bytecode", True),
    "source-aot": ("source-only", False),
    "source-jit": ("source-only", True),
}

# Cells whose pyib result is known to differ, so the matrix gates on new
# regressions while the record of open gaps lives here. Key: (value, op,
# context) with context "typed" or "untyped"; it covers every mode.
KNOWN: dict[tuple[str, str, str], str] = {
    **{
        ("defaultdict", "slice", context): "d[0:2] stores a default under the slice key; "
        "pyib has no slice values to use as keys, so it raises KeyError"
        for context in ("typed", "untyped")
    },
    # The bytecode frontend lowers UNPACK_SEQUENCE/UNPACK_EX to subscripts
    # (src/ir/lower.rs), so unpacking an iterable that is not a sequence gets
    # the subscript's error: KeyError for a mapping, TypeError for the rest.
    # The source frontend unpacks by iterating and matches CPython.
    **{
        (value, "unpack", context): "bytecode unpacking is subscripting, not iteration"
        for value in ("dict", "set", "frozenset", "generator", "counter", "defaultdict", "ordereddict",
                      "np_scalar")
        for context in ("typed", "untyped")
    },
}

# Values a walk consumes: rebuilt before every op.
ONE_SHOT = {"generator"}

ADDRESS = re.compile(r" (object )?at 0x[0-9a-fA-F]+>")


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
        "        print(name + ' = ' + repr(thunk()))",
    ]
    for exception in EXCEPTIONS:
        lines += [f"    except {exception}:", f"        print(name + ' ! {exception}')"]
    build = [f"typed = {expression}", f"mixed = [{expression}, 0]", "untyped = mixed[0]"]
    lines += build
    for op in ops:
        # A one-shot iterator is spent by the first op that walks it, so each
        # op gets a fresh one, as CPython would see it.
        if value in ONE_SHOT:
            lines += build
        for context in ("typed", "untyped"):
            spec = OPERATIONS[op]
            helper, body = ([], spec) if isinstance(spec, str) else spec
            lines += [line.replace("CTX", context) for line in helper]
            body = re.sub(r"\bv\b", context, body).replace("CTX", context)
            lines.append(f"show('{op} {context}', lambda: {body})")
    return "\n".join(lines) + "\n"


def parse(stdout: str) -> dict[str, str]:
    out = {}
    for line in stdout.splitlines():
        parts = line.split(" ", 2)
        if len(parts) == 3:
            out[parts[0] + " " + parts[1]] = ADDRESS.sub(">", parts[2])
    return out


# A table read with an id from the wrong table trips the id check; that is a
# wrong-tag read the runtime happened to notice, not a refusal.
WRONG_TAG_READ = re.compile(r"id -?\d+ is out of range|stale .* id|generation mismatch")


def run_pyib(pyib: Path, source: Path, binary: Path, mode: str) -> tuple[dict[str, str], str | None]:
    """The cells pyib printed, and why it stopped early (None if it did not)."""
    frontend, jit = MODES[mode]
    env = {**os.environ, "PYIB_FRONTEND": frontend}
    try:
        if jit:
            run = subprocess.run([str(pyib), "--jit", str(source)], capture_output=True, text=True,
                                 env=env, timeout=120)
        else:
            build = subprocess.run([str(pyib), str(source), str(binary)], capture_output=True, text=True,
                                   env=env, timeout=300)
            if build.returncode != 0:
                return {}, "compile: " + reason_of(build.stderr)
            run = subprocess.run([str(binary)], capture_output=True, text=True, timeout=60)
    except subprocess.TimeoutExpired:
        return {}, "crash: timed out"
    cells = parse(run.stdout)
    if run.returncode == 0:
        return cells, None
    if run.returncode < 0 or WRONG_TAG_READ.search(run.stderr):
        return cells, "crash: " + (reason_of(run.stderr) or f"signal {-run.returncode}")
    # A JIT run that printed nothing may not have compiled; the compile
    # route retries each operation on its own, which is right either way.
    if jit and not cells:
        return {}, "compile: " + reason_of(run.stderr)
    return cells, "stopped: " + (reason_of(run.stderr) or f"exit {run.returncode}")


def reason_of(stderr: str) -> str:
    lines = [line for line in stderr.strip().splitlines() if line.strip()]
    if not lines:
        return ""
    picked = next((line for line in lines if "error" in line.lower()), lines[-1])
    return picked.strip()[-200:]


def run_value(pyib: Path, work: Path, value: str, mode: str, ops: list[str],
              want: dict[str, str]) -> list[tuple]:
    got: dict[str, str] = {}
    stops: dict[str, str] = {}
    remaining = ops
    stem = f"{value}_{mode}"
    while remaining:
        source = work / f"{stem}.py"
        source.write_text(program(value, remaining))
        cells, stop = run_pyib(pyib, source, work / stem, mode)
        got.update(cells)
        if stop is None:
            break
        if stop.startswith("compile: "):
            # Which operation the compiler refused is not in its message, so
            # each remaining one is compiled on its own.
            for op in remaining:
                single_source = work / f"{stem}_{op}.py"
                single_source.write_text(program(value, [op]))
                cells, single = run_pyib(pyib, single_source, work / f"{stem}_{op}", mode)
                got.update(cells)
                if single is not None:
                    for context in ("typed", "untyped"):
                        if f"{op} {context}" not in cells:
                            stops[f"{op} {context}"] = single
            break
        # The first operation with a context missing is where it stopped.
        done = [op for op in remaining if f"{op} typed" in cells and f"{op} untyped" in cells]
        stopped_at = next((op for op in remaining if op not in done), None)
        if stopped_at is None:
            break
        for context in ("typed", "untyped"):
            key = f"{stopped_at} {context}"
            if key not in cells:
                stops[key] = stop
        remaining = remaining[remaining.index(stopped_at) + 1:]
    rows = []
    for op in ops:
        for context in ("typed", "untyped"):
            key = f"{op} {context}"
            expected = want.get(key)
            if key in stops and stops[key].startswith("crash: "):
                status, detail = "CRASH", stops[key]
            elif key in stops:
                status, detail = "refused", stops[key]
            elif key not in got:
                status, detail = "refused", "not reached"
            elif got[key] == expected:
                status, detail = "match", expected
            elif got[key].startswith("! ") and (expected or "").startswith("! "):
                status, detail = "raise", f"pyib {got[key]} / CPython {expected}"
            else:
                status, detail = "WRONG", f"pyib {got[key]!r} / CPython {expected!r}"
            rows.append((value, op, context, mode, status, detail))
    return rows


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--table", action="store_true", help="print every cell")
    parser.add_argument("--values", help="comma-separated subset of value kinds")
    parser.add_argument("--ops", help="comma-separated subset of operations")
    parser.add_argument("--modes", default=",".join(MODES), help="comma-separated subset of " + ", ".join(MODES))
    parser.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) // 2))
    args = parser.parse_args()
    pyib = require_pyib()
    values = args.values.split(",") if args.values else list(VALUES)
    ops = args.ops.split(",") if args.ops else list(OPERATIONS)
    modes = args.modes.split(",")
    for name, table in (("value", VALUES), ("operation", OPERATIONS), ("mode", MODES)):
        chosen = {"value": values, "operation": ops, "mode": modes}[name]
        unknown = [item for item in chosen if item not in table]
        if unknown:
            parser.error(f"unknown {name}: {', '.join(unknown)}")
    rows = []
    with tempfile.TemporaryDirectory(prefix="pyib-type-matrix-") as directory:
        work = Path(directory)
        wants = {}
        for value in values:
            reference_source = work / f"{value}_ref.py"
            reference_source.write_text(program(value, ops))
            wants[value] = parse(subprocess.run([sys.executable, str(reference_source)],
                                                capture_output=True, text=True).stdout)
        jobs = [(value, mode) for value in values for mode in modes]
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            for result in pool.map(lambda job: run_value(pyib, work, job[0], job[1], ops, wants[job[0]]), jobs):
                rows.extend(result)

    counts: dict[str, int] = {}
    for row in rows:
        counts[row[4]] = counts.get(row[4], 0) + 1
    print("type matrix: " + ", ".join(f"{counts.get(s, 0)} {s}" for s in ("match", "refused", "raise", "WRONG", "CRASH"))
          + f" of {len(rows)} cells ({len(values)} values x {len(ops)} operations x 2 contexts x {len(modes)} modes)")
    failures = [row for row in rows if row[4] in ("WRONG", "raise", "CRASH") and row[:3] not in KNOWN]
    shown = rows if args.table else failures
    for value, op, context, mode, status, detail in shown:
        print(f"  {status:7} {value:12} {op:14} {context:7} {mode:12} {detail}")
    if failures:
        print(f"{len(failures)} cells differ from CPython and are not in KNOWN")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
