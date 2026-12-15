#!/usr/bin/env python3
"""Generate `runtime/case_tables.h` from CPython's own Unicode database.

    python3 runtime/gen_case_tables.py > runtime/case_tables.h

The point of generating rather than transcribing is that the tables come from
the same source pyib is checked against. `tests/cases/strings_utf8.py` compares
`.upper()`/`.lower()` output against CPython for every code point, so a table
built from a *different* Unicode version would show up as a test failure rather
than as a handful of wrong characters.

Two kinds of table:

  * one record per code point, through a two-level index (see
    `emit_records`): its `str.is*()` and case properties as bits, and its
    simple case mapping in each direction (upper, lower, title, casefold) as a
    delta;
  * per direction, the expansions, where one code point becomes several --
    `ß` uppercases to `SS`, and `İ` lowercases to `i` plus a combining dot.
    There are 102 of these for upper and exactly one for lower. A record bit
    says a code point has one, so only those few are searched for.

Regenerate after a Python upgrade; the header records which version built it.
"""

import sys

MAX = 0x110000


def mappings(kind):
    """(ranges, expansions) for one direction.

    `title` is asked of a one-character string, which is exactly what
    CPython's `_PyUnicode_ToTitleFull` answers: a lone character is the start of
    its word, so `.title()` on it *is* the titlecase mapping. It differs from
    uppercase for the handful of code points that have a distinct title form --
    `\u01c4` uppercases to itself but titlecases to `\u01c5` -- which is
    exactly the difference `str.title()` and `str.capitalize()` need and
    `str.upper()` would get wrong.
    """
    simple = []
    expansions = []
    for cp in range(MAX):
        ch = chr(cp)
        mapped = getattr(ch, kind)()
        if mapped == ch:
            continue
        if len(mapped) == 1:
            simple.append((cp, ord(mapped) - cp))
        else:
            expansions.append((cp, mapped))

    ranges = []
    for cp, delta in simple:
        if ranges and ranges[-1][0] + ranges[-1][1] == cp and ranges[-1][2] == delta:
            ranges[-1][1] += 1
        else:
            ranges.append([cp, 1, delta])
    return ranges, expansions


def emit_direction(kind, out):
    """The expansions of one direction; its simple mappings are record deltas."""
    _, expansions = mappings(kind)

    out.append(f"/* {kind}: {len(expansions)} expansions. */")
    # Expansions: the code points, and their replacements as one UTF-8 blob
    # with an offset per entry, so the whole thing is three flat arrays.
    blob = bytearray()
    offsets = []
    lengths = []
    for cp, text in expansions:
        encoded = text.encode("utf-8")
        offsets.append(len(blob))
        lengths.append(len(encoded))
        blob.extend(encoded)

    out.append(f"static const uint32_t pyib_{kind}_exp_cp[] = {{")
    for i in range(0, len(expansions), 12):
        out.append("    " + " ".join(f"{cp}," for cp, _ in expansions[i : i + 12]))
    out.append("};")
    out.append(f"static const uint16_t pyib_{kind}_exp_offset[] = {{")
    for i in range(0, len(offsets), 12):
        out.append("    " + " ".join(f"{v}," for v in offsets[i : i + 12]))
    out.append("};")
    out.append(f"static const uint8_t pyib_{kind}_exp_len[] = {{")
    for i in range(0, len(lengths), 12):
        out.append("    " + " ".join(f"{v}," for v in lengths[i : i + 12]))
    out.append("};")
    out.append(f"static const uint8_t pyib_{kind}_exp_bytes[] = {{")
    for i in range(0, len(blob), 16):
        out.append("    " + " ".join(f"{b}," for b in blob[i : i + 16]))
    out.append("};")
    out.append(f"#define PYIB_{kind.upper()}_EXPANSIONS {len(expansions)}")
    out.append("")


FLAGS = (
    "cased", "ignorable", "uppercase", "lowercase", "alpha", "decimal", "digit",
    "numeric", "space", "printable", "xid_start", "xid_continue",
)
DIRECTIONS = ("upper", "lower", "title", "casefold")


def emit_records(properties, out):
    """Every code point's properties and simple case deltas, in two levels.

    A code point's *record* is its property bits (one per `FLAGS` entry, then
    one per direction saying the mapping is an expansion and lives in that
    direction's expansion table) and its delta in each direction. There are a
    few hundred distinct records, so each code point stores a record number;
    and long runs of code points share whole blocks of record numbers, so the
    table is `index1[cp >> SHIFT]` naming a block and `index2` holding the
    distinct blocks -- CPython's own `unicodedata` layout. A lookup is two
    loads, where a binary search over a range table was ten dependent ones.
    """
    deltas = {}
    expanding = {}
    for kind in DIRECTIONS:
        ranges, expansions = mappings(kind)
        deltas[kind] = {}
        for start, count, delta in ranges:
            for cp in range(start, start + count):
                deltas[kind][cp] = delta
        expanding[kind] = {cp for cp, _ in expansions}

    empty = (0,) + (0,) * len(DIRECTIONS)
    records = {empty: 0}
    per_cp = []
    for cp in range(MAX):
        flags = 0
        for bit, name in enumerate(FLAGS):
            if properties[name](cp):
                flags |= 1 << bit
        for bit, kind in enumerate(DIRECTIONS):
            if cp in expanding[kind]:
                flags |= 1 << (len(FLAGS) + bit)
        record = (flags,) + tuple(deltas[kind].get(cp, 0) for kind in DIRECTIONS)
        per_cp.append(records.setdefault(record, len(records)))

    def ctype(count):
        return "uint8_t" if count <= 0x100 else "uint16_t"

    def split(shift):
        size = 1 << shift
        blocks = {}
        index1 = []
        for start in range(0, MAX, size):
            block = tuple(per_cp[start : start + size])
            index1.append(blocks.setdefault(block, len(blocks)))
        index2 = [entry for block in blocks for entry in block]
        width = lambda t: 1 if t == "uint8_t" else 2
        bytes_used = len(index1) * width(ctype(len(blocks))) + len(index2) * width(
            ctype(len(records))
        )
        return bytes_used, shift, index1, index2, len(blocks)

    _, shift, index1, index2, block_count = min(split(shift) for shift in range(4, 11))

    out.append(f"/* {len(records)} records, {block_count} blocks of {1 << shift}. */")
    for bit, name in enumerate(FLAGS):
        out.append(f"#define PYIB_UF_{name.upper()} (1u << {bit})")
    for bit, kind in enumerate(DIRECTIONS):
        out.append(f"#define PYIB_UF_EXPANDS_{kind.upper()} (1u << {len(FLAGS) + bit})")
    ordered = sorted(records, key=records.get)
    out.append("static const uint16_t pyib_record_flags[] = {")
    for i in range(0, len(ordered), 12):
        out.append("    " + " ".join(f"{r[0]}," for r in ordered[i : i + 12]))
    out.append("};")
    for column, kind in enumerate(DIRECTIONS, start=1):
        out.append(f"static const int32_t pyib_record_{kind}[] = {{")
        for i in range(0, len(ordered), 12):
            out.append("    " + " ".join(f"{r[column]}," for r in ordered[i : i + 12]))
        out.append("};")
    out.append(f"#define PYIB_UNICODE_SHIFT {shift}")
    out.append(f"static const {ctype(block_count)} pyib_unicode_index1[] = {{")
    for i in range(0, len(index1), 16):
        out.append("    " + " ".join(f"{v}," for v in index1[i : i + 16]))
    out.append("};")
    out.append(f"static const {ctype(len(records))} pyib_unicode_index2[] = {{")
    for i in range(0, len(index2), 16):
        out.append("    " + " ".join(f"{v}," for v in index2[i : i + 16]))
    out.append("};")
    out.append("")
    out.append("/* The record number of `cp`; 0, no properties and no mapping, past")
    out.append(" * the last code point. */")
    out.append("static inline uint32_t pyib_unicode_record(uint32_t cp) {")
    out.append(f"    if (cp >= {MAX:#x}) return 0;")
    out.append("    return pyib_unicode_index2[((uint32_t)pyib_unicode_index1[cp >> PYIB_UNICODE_SHIFT]")
    out.append("        << PYIB_UNICODE_SHIFT) | (cp & ((1u << PYIB_UNICODE_SHIFT) - 1))];")
    out.append("}")
    out.append("")
    out.append("static inline uint32_t pyib_unicode_flags(uint32_t cp) {")
    out.append("    return pyib_record_flags[pyib_unicode_record(cp)];")
    out.append("}")
    out.append("")


def main():
    import unicodedata as ud

    def cased(cp):
        ch = chr(cp)
        return ch.islower() or ch.isupper() or ud.category(ch) == "Lt"

    def case_ignorable(cp):
        """Unicode's Case_Ignorable, both halves of it.

        The general categories are the half everyone remembers. The other half
        is `Word_Break` in {MidLetter, MidNumLet, Single_Quote} -- the
        apostrophe and its friends -- and leaving it out is not academic:
        `"A'\u03a3".lower()` is `a'\u03c2` in CPython and was `a'\u03c3` here,
        because the apostrophe was taken to break the run of cased characters
        that makes a sigma final. A single code point cannot show it, which is
        why `tests/cases/strings_utf8.py` passed for every one of them.

        `unicodedata` does not expose `Word_Break`, so the second half is asked
        of CPython rather than transcribed from a list that could be a
        character out of date:

          * `A<c>\u03a3` lowercases to a final sigma when `<c>` is skipped
            looking backwards -- true for an ignorable `<c>`, and also for a
            cased one, which becomes the preceding cased character itself;
          * `<c>\u03a3` separates them: with nothing before it, only a *cased*
            `<c>` makes the sigma final.

        A code point that is both cased and ignorable (`\u02b0` and the other
        modifier letters) fails that second probe, which is why this is a union
        with the categories rather than a replacement for them.
        """
        ch = chr(cp)
        if ud.category(ch) in ("Mn", "Me", "Cf", "Lm", "Sk"):
            return True
        return ("A" + ch + "\u03a3").lower().endswith("\u03c2") and not (
            ch + "\u03a3"
        ).lower().endswith("\u03c2")

    out = [
        "/* Generated by runtime/gen_case_tables.py -- do not edit.",
        " *",
        f" * Unicode data from Python {sys.version.split()[0]}"
        f" (unicodedata {__import__('unicodedata').unidata_version}).",
        " *",
        " * Regenerate with:",
        " *     python3 runtime/gen_case_tables.py > runtime/case_tables.h",
        " */",
        "",
        "#ifndef PYIB_CASE_TABLES_H",
        "#define PYIB_CASE_TABLES_H",
        "",
        "#include <stdint.h>",
        "",
    ]
    emit_direction("upper", out)
    emit_direction("lower", out)
    emit_direction("title", out)
    emit_direction("casefold", out)
    # Only U+03A3 lowercases differently depending on its neighbours, but
    # deciding that needs two whole-Unicode properties (`cased`, `ignorable`).
    # See `final_sigma`.
    #
    # `str.swapcase()` asks which of the two a character *is*, and the answer is
    # not "cased" split in half: a titlecase letter such as U+01C5 is cased and
    # is neither upper nor lower, and swapcase leaves it alone. These are
    # CPython's own `Py_UNICODE_ISUPPER`/`ISLOWER`, asked the same way.
    #
    # The `str.is*()` predicates are each the whole-string rule applied to one
    # character, so the bits are exactly what CPython answers for a
    # one-character string -- the same trick the case directions use, and the
    # same reason: a transcribed list is a list that can fall a character
    # behind the interpreter the tests compare against.
    #
    # Python identifiers include underscore and use normalized XID properties.
    emit_records(
        {
            "cased": cased,
            "ignorable": case_ignorable,
            "uppercase": lambda cp: chr(cp).isupper(),
            "lowercase": lambda cp: chr(cp).islower(),
            "alpha": lambda cp: chr(cp).isalpha(),
            "decimal": lambda cp: chr(cp).isdecimal(),
            "digit": lambda cp: chr(cp).isdigit(),
            "numeric": lambda cp: chr(cp).isnumeric(),
            "space": lambda cp: chr(cp).isspace(),
            "printable": lambda cp: chr(cp).isprintable(),
            "xid_start": lambda cp: chr(cp).isidentifier(),
            "xid_continue": lambda cp: ("A" + chr(cp)).isidentifier(),
        },
        out,
    )
    out.append("#endif /* PYIB_CASE_TABLES_H */")
    print("\n".join(out))


if __name__ == "__main__":
    main()
