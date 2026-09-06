#!/usr/bin/env python3
"""Generate `runtime/case_tables.h` from CPython's own Unicode database.

    python3 runtime/gen_case_tables.py > runtime/case_tables.h

The point of generating rather than transcribing is that the tables come from
the same source pyib is checked against. `tests/strings_utf8.py` compares
`.upper()`/`.lower()` output against CPython for every code point, so a table
built from a *different* Unicode version would show up as a test failure rather
than as a handful of wrong characters.

Two tables per direction (upper, lower, title, fold):

  * ranges of consecutive code points sharing one delta, which is how most of
    Unicode maps (Latin-1 and Greek are +/-32, Cyrillic +/-32 and +/-80), stored
    as three parallel arrays so there is no struct padding;
  * expansions, where one code point becomes several -- `ß` uppercases to `SS`,
    and `İ` lowercases to `i` plus a combining dot. There are 102 of these for
    upper and exactly one for lower.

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

    `fold` is Unicode's *full* case folding, which is what `str.casefold()`
    performs and which is not `lower()` with a different table: `\u00df` folds to
    `ss` where it lowercases to itself, and `\u1e9e` folds to `ss` where it
    lowercases to `\u00df`. Asking CPython for it rather than reading CaseFolding.txt
    keeps the same guarantee the other three have -- the table and the thing it
    is checked against come from one source.
    """
    simple = []
    expansions = []
    for cp in range(MAX):
        ch = chr(cp)
        mapped = (
            ch.upper() if kind == "upper"
            else ch.title() if kind == "title"
            else ch.casefold() if kind == "fold"
            else ch.lower()
        )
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
    ranges, expansions = mappings(kind)

    out.append(f"/* {kind}: {len(ranges)} ranges, {len(expansions)} expansions. */")
    for name, values, ctype in (
        ("start", [r[0] for r in ranges], "uint32_t"),
        ("count", [r[1] for r in ranges], "uint16_t"),
        ("delta", [r[2] for r in ranges], "int32_t"),
    ):
        out.append(f"static const {ctype} pyib_{kind}_{name}[] = {{")
        for i in range(0, len(values), 12):
            out.append("    " + " ".join(f"{v}," for v in values[i : i + 12]))
        out.append("};")
    out.append(f"#define PYIB_{kind.upper()}_RANGES {len(ranges)}")
    out.append("")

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


def property_ranges(name, pred, out):
    """A boolean Unicode property, as start/end range pairs."""
    ranges = []
    for cp in range(MAX):
        if not pred(cp):
            continue
        if ranges and ranges[-1][1] + 1 == cp:
            ranges[-1][1] = cp
        else:
            ranges.append([cp, cp])

    out.append(f"/* {name}: {len(ranges)} ranges. */")
    for field, index in (("start", 0), ("end", 1)):
        out.append(f"static const uint32_t pyib_{name}_{field}[] = {{")
        for i in range(0, len(ranges), 12):
            out.append("    " + " ".join(f"{r[index]}," for r in ranges[i : i + 12]))
        out.append("};")
    out.append(f"#define PYIB_{name.upper()}_RANGES {len(ranges)}")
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
        why `tests/strings_utf8.py` passed for every one of them.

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
    emit_direction("fold", out)
    # Only U+03A3 lowercases differently depending on its neighbours, but
    # deciding that needs two whole-Unicode properties. See `final_sigma`.
    property_ranges("cased", cased, out)
    property_ranges("ignorable", case_ignorable, out)
    # `str.swapcase()` asks which of the two a character *is*, and the answer is
    # not "cased" split in half: a titlecase letter such as U+01C5 is cased and
    # is neither upper nor lower, and swapcase leaves it alone. These are
    # CPython's own `Py_UNICODE_ISUPPER`/`ISLOWER`, asked the same way.
    property_ranges("uppercase", lambda cp: chr(cp).isupper(), out)
    property_ranges("lowercase", lambda cp: chr(cp).islower(), out)
    # The `str.is*()` predicates. Each is the whole-string rule applied to one
    # character, so the tables are exactly what CPython answers for a
    # one-character string -- the same trick the case directions use, and the
    # same reason: a transcribed list is a list that can fall a character
    # behind the interpreter the tests compare against.
    property_ranges("alpha", lambda cp: chr(cp).isalpha(), out)
    property_ranges("decimal", lambda cp: chr(cp).isdecimal(), out)
    property_ranges("digit", lambda cp: chr(cp).isdigit(), out)
    property_ranges("numeric", lambda cp: chr(cp).isnumeric(), out)
    property_ranges("space", lambda cp: chr(cp).isspace(), out)
    property_ranges("printable", lambda cp: chr(cp).isprintable(), out)

    # `isidentifier` is a grammar rather than a character class: a first
    # character from XID_Start (or the underscore) and the rest from
    # XID_Continue. `unicodedata` exposes neither property, so both are asked
    # of CPython the way `Word_Break` above is -- and here the probe is exactly
    # the method being implemented, which is as direct as this gets:
    #
    #   * a one-character string is an identifier iff that character can start
    #     one, which folds the underscore into the table rather than leaving it
    #     as a special case in the runtime;
    #   * `a<c>` is an identifier iff `<c>` can continue one, `a` being a start
    #     character that contributes nothing else.
    #
    # Checked while writing: no code point is a start without also being a
    # continue, so the runtime may test the first character against `xid_start`
    # alone rather than against both.
    property_ranges("xid_start", lambda cp: chr(cp).isidentifier(), out)
    property_ranges("xid_continue", lambda cp: ("a" + chr(cp)).isidentifier(), out)
    out.append("#endif /* PYIB_CASE_TABLES_H */")
    print("\n".join(out))


if __name__ == "__main__":
    main()
