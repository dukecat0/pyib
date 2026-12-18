/* Pure floating-point text layout, shared by native strings and the C API.
 * Keeping it independent of the string table permits standalone C embedding. */
#include "pyib_rt.h"
#include "shortest_float.h"
#include <float.h>
#include <math.h>
#include <string.h>

/* Lay out digits with the decimal point `decpt` places in from the left, in the
 * two shapes CPython chooses between. `digits` is significant digits only, no
 * point and no sign; `decpt` is where the point falls relative to their start,
 * so 0.25 is digits "25" and decpt 0. */

static int32_t emit_exponential(char *out, const char *digits, int32_t ndigits, int32_t decpt,
                                bool negative) {
    char *p = out;
    if (negative) {
        *p++ = '-';
    }
    *p++ = digits[0];
    /* CPython writes `1e+16`, not `1.0e+16`: no point when there is nothing
     * after it. The `.0` it adds to a whole float is added to the fixed form
     * only, which is the form pyib diverges on -- see pyib_format_number. */
    if (ndigits > 1) {
        *p++ = '.';
        memcpy(p, digits + 1, (size_t)(ndigits - 1));
        p += ndigits - 1;
    }
    *p++ = 'e';
    int32_t exponent = decpt - 1;
    if (exponent < 0) {
        *p++ = '-';
        exponent = -exponent;
    } else {
        *p++ = '+';
    }
    /* Always at least two digits, which is C's rule for %e and CPython's too:
     * `1e-05`, not `1e-5`. */
    if (exponent >= 100) {
        *p++ = (char)('0' + exponent / 100);
    }
    *p++ = (char)(exponent >= 10 ? '0' + (exponent / 10) % 10 : '0');
    *p++ = (char)('0' + exponent % 10);
    *p = '\0';
    return (int32_t)(p - out);
}

static int32_t emit_fixed(char *out, const char *digits, int32_t ndigits, int32_t decpt,
                          bool negative) {
    char *p = out;
    if (negative) {
        *p++ = '-';
    }
    if (decpt <= 0) {
        /* The point lands left of every digit: 0.00123. */
        *p++ = '0';
        *p++ = '.';
        for (int32_t i = 0; i < -decpt; i++) {
            *p++ = '0';
        }
        memcpy(p, digits, (size_t)ndigits);
        p += ndigits;
    } else if (decpt >= ndigits) {
        /* Right of every digit, so pad back out to the magnitude: 12300.
         *
         * The `.0` this ends with is what the `int`/`float` split bought. While
         * there was one number tag it could not be written: `42` and `42.0`
         * were the same value, and adding it here would have rendered every
         * integer in every program as a float. A PYIB_TAG_INT goes through
         * `pyib_format_int` instead. */
        memcpy(p, digits, (size_t)ndigits);
        p += ndigits;
        for (int32_t i = 0; i < decpt - ndigits; i++) {
            *p++ = '0';
        }
        *p++ = '.';
        *p++ = '0';
    } else {
        memcpy(p, digits, (size_t)decpt);
        p += decpt;
        *p++ = '.';
        memcpy(p, digits + decpt, (size_t)(ndigits - decpt));
        p += ndigits - decpt;
    }
    *p = '\0';
    return (int32_t)(p - out);
}

/* Render `value` the way CPython's `repr` does, into at least
 * PYIB_NUMBER_BUFFER bytes, and return the length written.
 *
 * CPython prints the *shortest* decimal that reads back as the same double.
 * The old `%.15g` printed a fixed fifteen significant digits, which is not the
 * same thing and is silently wrong in both directions: `0.1 + 0.2` came out as
 * `0.3` rather than `0.30000000000000004`, and a sixteen-digit whole number
 * came out in exponent form with digits dropped.
 *
 * Finding the shortest is `pyib_shortest_float_digits` in
 * `runtime/shortest_float.c`, which computes those digits directly. It used to
 * be done by asking libc -- format at a given number of digits, read it back
 * with `strtod`, see whether the bits survived, and bisect on the digit count
 * -- which cost about five `dtoa` and five `strtod` round trips a number: 751
 * ns a call against 26 ns for `str` of an int, with ~90% of the program inside
 * libc's number formatting.
 *
 * It was also not quite right, which is the part worth keeping in mind here.
 * That search asked libc for the decimal *nearest* the value at each length
 * and tested whether that one reads back. Those are the same question only
 * while the rounding interval is symmetric, and a power of two's is not -- the
 * values below it are spaced half as far as the values above -- so for 92 of
 * the 4094 powers of two the nearest decimal fell outside the narrow side
 * while the one past it fell inside the wide side, and pyib printed a digit
 * more than CPython. DESIGN.md#performance finding 18 has the worked example. Computing the
 * digits from the interval rather than searching for them is what fixes it,
 * and the asymmetry is a term in that computation rather than a special case.
 *
 * What is left here is the layout: which of CPython's two shapes the digits go
 * into, and where the sign and the point land. `digits` is significant digits
 * only, `decpt` is where the point falls relative to their start, and
 * everything -- digits, the fixed/exponent threshold, the exponent's shape --
 * matches CPython exactly, which `tests/fuzz_float_repr.py` checks over the
 * whole format.
 *
 * THE ONE DIVERGENCE THERE WAS. While pyib had a single number type this could
 * not tell `42` from `42.0` and printed both as `42`. The `Int`/`Float` split
 * fixed that; the `.0` below is what it bought. */
int32_t pyib_format_number(char *out, double value) {
    if (value != value) {
        /* CPython renders every NaN as `nan`, sign and payload included. */
        memcpy(out, "nan", 4);
        return 3;
    }
    if (value > DBL_MAX) {
        memcpy(out, "inf", 4);
        return 3;
    }
    if (value < -DBL_MAX) {
        memcpy(out, "-inf", 5);
        return 4;
    }

    /* Whole numbers used to be a fast path here, rendered with
     * `snprintf("%.0f.0")` to skip the bisection. They are no longer: that
     * `snprintf` is ~150 ns and the general path below is now ~25, so the
     * special case had become the slow one. Nothing is lost by dropping it,
     * because the shortest decimal for such a value pads back out to it --
     * `emit_fixed` takes its `decpt >= ndigits` arm and writes the zeros --
     * and the padded result could only differ from the exact integer if two
     * whole numbers rounded to the same double, which cannot happen: doubles
     * are spaced under 1 apart below 2^53, and above it they are spaced 2
     * apart and even, so neither neighbour ends in a zero to be shortened
     * into.
     *
     * `signbit` rather than `value < 0` below because negative zero used to be
     * one of the values that path took, and took its sign from `snprintf`
     * along with everything else. With it gone the sign has to come from the
     * bit: CPython prints `repr(-0.0)` as `-0.0`, and -0.0 is not less than
     * zero. */

    char digits[17];
    int32_t decpt;
    int32_t ndigits = pyib_shortest_float_digits(value, digits, &decpt);

    /* CPython's threshold for going exponential, and it is in terms of the
     * decimal point's position rather than the digit count: 1e16 is `1e+16`
     * but the sixteen-digit 1234567890123456.0 is written out in full. */
    if (decpt <= -4 || decpt > 16) {
        return emit_exponential(out, digits, ndigits, decpt, signbit(value));
    }
    return emit_fixed(out, digits, ndigits, decpt, signbit(value));
}

