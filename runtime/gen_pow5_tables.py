#!/usr/bin/env python3
"""Generate `runtime/pow5_tables.h`, the scaled powers of five Ryu multiplies by.

    python3 runtime/gen_pow5_tables.py > runtime/pow5_tables.h

`pyib_shortest_float_digits` turns a double into its shortest decimal by one
128-bit multiply per bound, and the multiplier is a power of five scaled to a
fixed width. There are two directions because the exponent has two signs: a
value at or above 1 is divided by a power of five (multiply by the reciprocal),
one below 1 is multiplied by one.

Generated rather than transcribed because every entry is an exact
arbitrary-precision quantity -- 5**325 is 755 bits -- and a single mistyped
limb is a wrong number printed for one narrow band of exponents, which is
exactly the kind of thing a spot check misses. Python's integers compute them;
the checks at the bottom of this file then re-derive the bounds the C code
relies on rather than restating them.

Regenerating is only needed if the widths below change; the numbers themselves
are fixed.
"""

import sys

# The width, in bits, of each stored multiplier. 125 is what makes the products
# below exact: the multiplicand is at most 2**55, so a 125-bit multiplier keeps
# the 192-bit product inside the range where the truncation `mulShift` performs
# is the same truncation the exact quotient would have. Ryu's paper is where
# that bound comes from; `tests/fuzz_float_repr.py` and the differential sweep
# against the previous bisection are what check it holds here.
POW5_BITCOUNT = 125
POW5_INV_BITCOUNT = 125

# How far each table has to reach, from the extremes of the format.
#
# The forward table is indexed by `i = -e2 - q` and the reciprocal table by `q`,
# where e2 is the binary exponent biased so the value is `m * 2**e2` with m an
# integer, less a further 2 for the quarter-ulp bounds. The widest e2 is 969
# (the largest finite double) and the narrowest -1076 (the smallest subnormal),
# and `checks()` below re-derives both counts from those rather than trusting
# these numbers.
POW5_TABLE_SIZE = 326
POW5_INV_TABLE_SIZE = 291


def pow5bits(e: int) -> int:
    """Bits in 5**e, which is what each entry is scaled against."""
    return (5**e).bit_length()


def forward(i: int) -> int:
    """5**i, truncated to POW5_BITCOUNT bits.

    Truncation rather than rounding: the multiply that consumes this is a
    floor, and an entry that rounded up could carry into the digit above.
    Below 5**54 the shift is a left shift and the entry is exact.
    """
    shift = pow5bits(i) - POW5_BITCOUNT
    if shift >= 0:
        return 5**i >> shift
    return 5**i << -shift


def reciprocal(i: int) -> int:
    """ceil(2**(pow5bits(i) - 1 + POW5_INV_BITCOUNT) / 5**i).

    The other direction, so the rounding goes the other way: this stands in for
    a division, and an entry that truncated would put the quotient one below
    the true floor. Only 5**0 divides its numerator exactly, so `+ 1` is the
    ceiling everywhere else and one too many there -- harmless, because a
    reciprocal of 1 is never the multiplier for a value that needs the bit.
    """
    return (1 << (pow5bits(i) - 1 + POW5_INV_BITCOUNT)) // 5**i + 1


# The rungs the trailing-zero strip in shortest_float.c descends, largest
# first. Four of them reach fifteen zeros; a sixteenth is possible and is left
# to the interval ladder that follows, being one value in a great many.
DROP_RUNGS = (8, 4, 2, 1)


def inverse_of_5(k: int) -> int:
    """5**k's inverse modulo 2**64.

    What it is for: 10**k divides n iff 2**k does and 5**k divides n >> k, and
    multiplying by this inverse answers the second question and performs the
    division at once. It maps the multiples of 5**k onto 0..(2**64-1)//5**k in
    order and everything else above that, so one multiply and one comparison
    replace a division and a remainder.
    """
    return pow(5**k, -1, 1 << 64)


def largest_multiple(k: int) -> int:
    """Where the multiples of 5**k stop under that map."""
    return ((1 << 64) - 1) // 5**k


def checks() -> None:
    """Re-derive what the C file assumes, from the format rather than from here.

    Every one of these is a bound `pyib_shortest_float_digits` depends on and
    cannot check at runtime without giving back the speed it was written for.
    """
    # The log approximations the C code uses instead of floating point, over
    # every argument a double can produce. A shift that is right for the range
    # it was fitted to and wrong one past the end is the classic way this goes.
    for e in range(0, 1 << 15):
        assert (e * 78913) >> 18 == (e * 78913) // 262144
    for e in range(0, 1600):
        assert (e * 78913) >> 18 == len(str(2**e)) - 1, f"log10Pow2({e})"
        assert (e * 732923) >> 20 == len(str(5**e)) - 1, f"log10Pow5({e})"
        assert ((e * 1217359) >> 19) + 1 == pow5bits(e), f"pow5bits({e})"

    # Every entry fits the 128 bits it is stored in, and fills enough of them.
    for i in range(POW5_TABLE_SIZE):
        assert forward(i).bit_length() <= 128, i
    for i in range(POW5_INV_TABLE_SIZE):
        assert reciprocal(i).bit_length() <= 128, i

    # The two tables are indexed exactly as far as the format reaches, and the
    # shift each multiply ends with stays in the 64..127 the 192-bit product
    # can serve. e2 spans the whole exponent range, subnormals included.
    max_i = max_q = -1
    for exponent in range(0, 2047):
        e2 = (1 if exponent == 0 else exponent) - 1075 - 2
        if e2 >= 0:
            q = ((e2 * 78913) >> 18) - (e2 > 3)
            k = POW5_INV_BITCOUNT + pow5bits(q) - 1
            shift = -e2 + q + k
            max_q = max(max_q, q)
        else:
            q = ((-e2 * 732923) >> 20) - (-e2 > 1)
            i = -e2 - q
            shift = q - (pow5bits(i) - POW5_BITCOUNT)
            max_i = max(max_i, i)
        assert 64 <= shift <= 127, (exponent, shift)
    assert max_i + 1 == POW5_TABLE_SIZE, max_i
    assert max_q + 1 == POW5_INV_TABLE_SIZE, max_q

    # The inverse map is a bijection onto exactly the multiples, which is the
    # whole of the trailing-zero test. Checked over a sample rather than all
    # 2**64 values: every multiple of 5**k up to a bound, and every value in a
    # band around each one, which is where a false positive would have to be.
    for k in DROP_RUNGS:
        inverse, bound = inverse_of_5(k), largest_multiple(k)
        for n in list(range(0, 200000)) + [
            5**k * m + d for m in range(1, 20000) for d in (-1, 0, 1)
        ]:
            if not 0 <= n < 1 << 64:
                continue
            mapped = n * inverse % (1 << 64)
            assert (mapped <= bound) == (n % 5**k == 0), (k, n)
            if n % 5**k == 0:
                assert mapped == n // 5**k, (k, n)


def emit_table(name: str, size: int, entry, out: list[str]) -> None:
    """One table, as {low 64 bits, high 64 bits} pairs.

    Low limb first because that is the order `mulShift` reads them in: the low
    limb's product is the one whose top half is added to the high limb's.
    """
    out.append(f"static const uint64_t {name}[{size}][2] = {{")
    for i in range(size):
        value = entry(i)
        out.append(f"    {{ UINT64_C({value & ((1 << 64) - 1)}), UINT64_C({value >> 64}) }},")
    out.append("};")
    out.append("")


def main() -> int:
    checks()
    out = [
        "/* Generated by runtime/gen_pow5_tables.py -- do not edit.",
        " *",
        " * Scaled powers of five for the shortest-decimal conversion in",
        " * runtime/shortest_float.c. Both tables are 128-bit values stored as",
        " * {low, high} limb pairs, each holding "
        f"{POW5_BITCOUNT} significant bits.",
        " *",
        " * Regenerate with:",
        " *     python3 runtime/gen_pow5_tables.py > runtime/pow5_tables.h",
        " */",
        "",
        "#ifndef PYIB_POW5_TABLES_H",
        "#define PYIB_POW5_TABLES_H",
        "",
        "#include <stdint.h>",
        "",
        f"#define PYIB_POW5_BITCOUNT {POW5_BITCOUNT}",
        f"#define PYIB_POW5_INV_BITCOUNT {POW5_INV_BITCOUNT}",
        "",
        "/* 5**i truncated to PYIB_POW5_BITCOUNT bits, for the values below 1",
        " * that are multiplied by a power of five. */",
    ]
    emit_table("PYIB_POW5_SPLIT", POW5_TABLE_SIZE, forward, out)
    out += [
        "/* ceil(2**(pow5bits(i) - 1 + PYIB_POW5_INV_BITCOUNT) / 5**i), for the",
        " * values at or above 1, which are divided by one instead. */",
    ]
    emit_table("PYIB_POW5_INV_SPLIT", POW5_INV_TABLE_SIZE, reciprocal, out)
    out += [
        "/* For dropping k trailing decimal zeros at a stroke: 5**k's inverse",
        " * modulo 2**64, and the largest value a multiple of 5**k maps to under",
        " * it. Named rather than tabulated because the divisor has to stay a",
        " * compile-time constant on the other side. */",
    ]
    for k in DROP_RUNGS:
        out.append(f"#define PYIB_TEN_{k} UINT64_C({10 ** k})")
        out.append(f"#define PYIB_INV5_{k} UINT64_C({inverse_of_5(k)})")
        out.append(f"#define PYIB_MAX5_{k} UINT64_C({largest_multiple(k)})")
    out += ["", "#endif /* PYIB_POW5_TABLES_H */", ""]
    sys.stdout.write("\n".join(out))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
