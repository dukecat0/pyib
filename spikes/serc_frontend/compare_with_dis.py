"""Diff the spike's decoder against CPython's `dis` over the same file.

    python3.12 compare_with_dis.py target/release/serc_frontend_spike FILE.py [FILE.py ...]

Run it with **CPython 3.12.13 or newer**, not Ubuntu's 3.12.3. serc targets
3.12.14 and the 3.12 series changed the compiler mid-stream: against 3.12.3,
3874 of numpy's 14100 code objects differ in `co_linetable` and 5 in `co_code`
-- and CPython 3.12.3 differs from 3.12.13 in exactly the same places, so it is
a patch-release change rather than anything about serc.

The comparison mirrors the Rust side's rendering conventions field by field, so
a mismatch is a real disagreement about the instruction rather than a
formatting accident. Code-object reprs are normalized on both sides, since
CPython's embeds a heap address.
"""

import dis
import json
import re
import subprocess
import sys
from pathlib import Path

CODE_REPR = re.compile(r"<code object (\S+) at 0x[0-9a-f]+, file \"[^\"]*\", line \d+>")
FORMAT_CONVERTERS = ["", "str", "repr", "ascii"]


def normalize(text):
    return CODE_REPR.sub(lambda m: "<code object " + m.group(1) + ">", text)


def const_repr(value):
    if hasattr(value, "co_code"):
        return "<code object " + value.co_name + ">"
    return normalize(repr(value))


SET_REPR = re.compile(r"^(frozenset\(\{|\{)(.*)(\}\)|\})$")


def set_equivalent(left, right):
    """True when both render the same set with a different iteration order."""
    if not isinstance(left, str) or not isinstance(right, str):
        return False
    a, b = SET_REPR.match(left), SET_REPR.match(right)
    if not a or not b or a.group(1) != b.group(1):
        return False
    return sorted(a.group(2).split(", ")) == sorted(b.group(2).split(", "))


def collect(code, out):
    """Module body first, then depth-first through co_consts -- the order the
    Rust side's collect_code_objects uses."""
    out.append(code)
    for const in code.co_consts:
        if hasattr(const, "co_code"):
            collect(const, out)
    return out


def render(code, instruction):
    """Reproduce the Rust side's (argval, argrepr) strings for one instruction."""
    op = instruction.opcode
    name = instruction.opname
    arg = instruction.arg
    if arg is None:
        return ("", "")
    if op in dis.hasconst:
        rendered = const_repr(code.co_consts[arg])
        return (rendered, rendered)
    if op in dis.hasname or name in ("LOAD_GLOBAL", "LOAD_ATTR", "LOAD_SUPER_ATTR"):
        if name == "LOAD_GLOBAL":
            found, prefix = code.co_names[arg >> 1], "NULL + " if arg & 1 else ""
        elif name == "LOAD_ATTR":
            found, prefix = code.co_names[arg >> 1], "NULL|self + " if arg & 1 else ""
        elif name == "LOAD_SUPER_ATTR":
            found, prefix = code.co_names[arg >> 2], "NULL|self + " if arg & 1 else ""
        else:
            found, prefix = code.co_names[arg], ""
        return (found, (prefix + found) if (prefix and found) else found)
    if op in dis.hasjabs:
        target = arg * 2
        return (str(target), "to " + str(target))
    if op in dis.hasjrel:
        # dis has already computed the target, caches included.
        return (str(instruction.argval), "to " + str(instruction.argval))
    if op in dis.haslocal or op in dis.hasfree:
        found = code._varname_from_oparg(arg)
        return (found, found)
    if op in dis.hascompare:
        found = dis.cmp_op[arg >> 4]
        return (found, found)
    if name == "FORMAT_VALUE":
        converter = FORMAT_CONVERTERS[arg & 0x3]
        with_format = bool(arg & 0x4)
        repr_text = converter
        if with_format:
            repr_text = (converter + ", " if converter else "") + "with format"
        return ("(" + converter + ", " + str(with_format).lower() + ")", repr_text)
    if name == "MAKE_FUNCTION":
        flags = ["defaults", "kwdefaults", "annotations", "closure"]
        return (str(arg), ", ".join(f for i, f in enumerate(flags) if arg & (1 << i)))
    if name == "BINARY_OP":
        return (str(arg), dis._nb_ops[arg][1])
    if name == "CALL_INTRINSIC_1":
        return (str(arg), dis._intrinsic_1_descs[arg])
    if name == "CALL_INTRINSIC_2":
        return (str(arg), dis._intrinsic_2_descs[arg])
    return (str(arg), "")


def cpython_units(path):
    source = path.read_text(encoding="utf-8")
    root = compile(source, str(path), "exec")
    units = []
    for code in collect(root, []):
        instructions = []
        for instruction in dis.get_instructions(code):
            argval, argrepr = render(code, instruction)
            instructions.append(
                {
                    "offset": instruction.offset,
                    "opname": instruction.opname,
                    "arg": instruction.arg,
                    "argval": argval,
                    "argrepr": argrepr,
                }
            )
        units.append({"name": code.co_name, "instructions": instructions})
    return units


def main():
    binary = sys.argv[1]
    files = [Path(p) for p in sys.argv[2:]]
    grand = {"units": 0, "unit_mismatch": 0, "instructions": 0, "matched": 0, "set_order": 0}
    fields = {"opname": 0, "arg": 0, "argval": 0, "argrepr": 0, "offset": 0}
    examples = []

    for path in files:
        result = subprocess.run([binary, str(path)], capture_output=True, text=True)
        if result.returncode != 0:
            print(path.name + ": spike failed -- " + result.stderr.strip()[:200])
            continue
        spike = json.loads(result.stdout)["units"]
        reference = cpython_units(path)

        if len(spike) != len(reference):
            print(
                path.name
                + ": unit count differs (spike "
                + str(len(spike))
                + ", cpython "
                + str(len(reference))
                + ")"
            )
            grand["unit_mismatch"] += 1
            continue

        file_ok = file_total = 0
        for got, want in zip(spike, reference):
            grand["units"] += 1
            a, b = got["instructions"], want["instructions"]
            if len(a) != len(b):
                grand["unit_mismatch"] += 1
                if len(examples) < 8:
                    examples.append(
                        path.name
                        + "/"
                        + want["name"]
                        + ": "
                        + str(len(a))
                        + " instructions vs "
                        + str(len(b))
                    )
                continue
            for x, y in zip(a, b):
                file_total += 1
                grand["instructions"] += 1
                bad = [k for k in fields if x.get(k) != y.get(k)]
                # A set's repr order comes from live hash iteration, which a
                # marshal round trip cannot recover: marshal stores elements,
                # not the bucket order CPython will rebuild. Same elements in a
                # different order is a rendering artifact, not a disagreement
                # about the program, so it is counted separately rather than
                # either failed or hidden.
                if bad and all(set_equivalent(x.get(k), y.get(k)) for k in bad):
                    grand["set_order"] += 1
                    bad = []
                if not bad:
                    grand["matched"] += 1
                    file_ok += 1
                else:
                    for k in bad:
                        fields[k] += 1
                    if len(examples) < 400:
                        examples.append(
                            path.name
                            + "/"
                            + want["name"]
                            + " @"
                            + str(y["offset"])
                            + " "
                            + y["opname"]
                            + ": "
                            + ", ".join(
                                k + " spike=" + repr(x.get(k)) + " cpython=" + repr(y.get(k))
                                for k in bad
                            )
                        )
        if file_total:
            print(
                path.name.ljust(22)
                + str(file_ok)
                + "/"
                + str(file_total)
                + " instructions identical"
                + ("" if file_ok == file_total else "   <-- mismatches")
            )

    print()
    print("python           : " + sys.version.split()[0])
    print("code objects     : " + str(grand["units"]))
    print("units skipped    : " + str(grand["unit_mismatch"]) + " (instruction count differed)")
    print("instructions     : " + str(grand["instructions"]))
    print("identical        : " + str(grand["matched"]))
    print("set-order only   : " + str(grand["set_order"]) + " (same elements, hash order unrecoverable)")
    if grand["instructions"]:
        share = 100.0 * grand["matched"] / grand["instructions"]
        print("match rate       : " + format(share, ".3f") + "%")
    for name, count in fields.items():
        if count:
            print("  " + name.ljust(10) + " differed " + str(count) + " times")
    if examples:
        print()
        kinds = {}
        for line in examples:
            opname = line.split(": ", 1)[0].split()[-1]
            kinds[opname] = kinds.get(opname, 0) + 1
        print("mismatches by opcode:")
        for opname, count in sorted(kinds.items(), key=lambda kv: -kv[1]):
            print("  " + opname.ljust(16) + str(count))
        print()
        print("first few:")
        for line in examples[:3]:
            print("  " + line[:220])
    return 0 if grand["matched"] == grand["instructions"] and not grand["unit_mismatch"] else 1


sys.exit(main())
