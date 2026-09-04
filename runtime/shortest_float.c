/* The shortest decimal that reads back as a given double, by Ryu's method.
 *
 * WHAT THIS IS FOR. CPython's `repr` prints the shortest decimal that reads
 * back as the same double, and pyib has to print the same characters. The
 * obvious way to find that decimal -- the way `pyib_format_number` used to --
 * is to ask libc: format at some number of digits with `snprintf("%.*e")`,
 * read it back with `strtod`, and see whether the bits survived, bisecting on
 * the digit count. It is correct, it is eight lines, and it costs about five
 * `dtoa` and five `strtod` round trips per number. Measured on a loop printing
 * non-integral floats that was 751 ns a call against 26 ns for `str` of an int
 * -- a 29x gap, with ~90% of the program inside libc's number formatting.
 *
 * The gap is algorithmic rather than constant-factor: those round trips
 * compute the decimal digits five times over and throw four of them away.
 * Ryu computes the shortest digits once, directly, with three 128-bit
 * multiplies and a short loop.
 *
 * HOW IT WORKS. A double is an integer times a power of two, and the decimals
 * that read back as it are exactly those inside a half-ulp interval around it.
 * So the question "what is the shortest decimal that reads back as `value`" is
 * "what is the shortest decimal in [value - ulp/2, value + ulp/2]", and the
 * answer is found by scaling that whole interval into integers and then
 * dropping digits off the right for as long as the interval still holds one.
 *
 * Three things make that cheap:
 *
 *   * Working in *quarters* of an ulp keeps every bound an integer -- hence
 *     the `4 *` and the `- 2` on the exponent below. The half-ulp bounds are
 *     `4m +- 2`, and the one case where a bound is a quarter ulp away rather
 *     than a half (a power of two, whose predecessor is half as far below as
 *     its successor is above) is `4m - 1`.
 *
 *   * Scaling by 10**-k is a multiply by a power of five and a shift, and the
 *     powers of five are a table. `runtime/pow5_tables.h` holds them scaled to
 *     125 bits, which is the width at which the 192-bit product's top half is
 *     the exact quotient for every double -- so no bound is ever off by one,
 *     and nothing needs re-checking afterwards.
 *
 *   * The interval's ends are inclusive or exclusive depending on the
 *     mantissa's parity, because reading a decimal back rounds half to even.
 *     That is the whole of `accept_bounds`, and with the three "did this
 *     bound scale exactly" flags it is also what makes the answer agree with
 *     CPython character for character rather than merely round-trip.
 *
 * WHAT IS NOT HERE. Rendering. This returns digits and a decimal point
 * position; `pyib_format_number` in `runtime/strings.c` decides which of
 * CPython's two shapes they go into and writes the sign. `%g`-style formatting
 * at a fixed precision is a different question again and still goes to libc,
 * because there the digit count is given rather than searched for.
 */

#include "shortest_float.h"

#include "pow5_tables.h"

#include <stdbool.h>
#include <string.h>

#if !defined(__SIZEOF_INT128__)
#error "shortest_float.c needs a 128-bit integer type; every compiler that can build pyib has one"
#endif

/* floor(e * log10(2)), floor(e * log10(5)), and the number of bits in 5**e.
 *
 * Integer multiply-shifts rather than calls to `log10`: these are on the
 * critical path, and a floating-point log would have to be checked for landing
 * on the wrong side of an integer anyway. The constants are fitted, not exact,
 * so `runtime/gen_pow5_tables.py` re-derives each one against arbitrary
 * precision over every argument a double can produce -- which is what makes
 * them safe to read here as equalities. */
static inline uint32_t log10_pow2(int32_t e) {
    return ((uint32_t)e * 78913) >> 18;
}

static inline uint32_t log10_pow5(int32_t e) {
    return ((uint32_t)e * 732923) >> 20;
}

static inline int32_t pow5_bits(int32_t e) {
    return (int32_t)((((uint32_t)e * 1217359) >> 19) + 1);
}

/* floor(m * mul / 2**shift), where `mul` is a 128-bit table entry given as
 * {low, high} limbs and `shift` is between 64 and 127.
 *
 * The product is 192 bits wide and everything below bit 64 is shifted away, so
 * the low limb contributes only the top half of its own product. Two multiplies
 * and an add, rather than a 192-bit product assembled and then discarded. */
static inline uint64_t mul_shift(uint64_t m, const uint64_t mul[2], int32_t shift) {
    const unsigned __int128 low = (unsigned __int128)m * mul[0];
    const unsigned __int128 high = (unsigned __int128)m * mul[1];
    return (uint64_t)(((low >> 64) + high) >> (shift - 64));
}

/* How many times 5 divides `value`, which must not be zero.
 *
 * Multiplying by 5's inverse modulo 2**64 turns divisibility into a magnitude
 * test: it maps the multiples of 5 onto 0..2**64/5 and everything else above
 * that, so each step is one multiply and one compare instead of a division. */
static inline uint32_t pow5_factor(uint64_t value) {
    uint32_t count = 0;
    for (;;) {
        value *= PYIB_INV5_1;
        if (value > PYIB_MAX5_1) {
            return count;
        }
        count++;
    }
}

/* Drop k trailing decimal zeros from `vr`, and the same k digits from the two
 * bounds, if `vr` has them; say whether it did.
 *
 * The three constants for that k come from `pow5_tables.h` and are passed
 * rather than indexed, so that the two divisions stay divisions by a constant
 * -- which is a multiply, where a division by a variable would be a division.
 *
 * 10**k is even, so having k trailing zeros is two questions: the low k bits
 * must be clear, and what is left must be a multiple of 5**k. The second is
 * answered by a multiply, and the same multiply performs the division. */
static inline bool drop_zeros(uint32_t k, uint64_t power, uint64_t inverse, uint64_t bound,
                              uint64_t *vr, uint64_t *vp, uint64_t *vm, bool *vm_exact) {
    if ((*vr & ((UINT64_C(1) << k) - 1)) != 0) {
        return false;
    }
    const uint64_t divided = (*vr >> k) * inverse;
    if (divided > bound) {
        return false;
    }
    *vr = divided;
    *vm_exact &= *vm % power == 0;
    *vm /= power;
    *vp /= power;
    return true;
}

/* Digits of the output, two at a time. One table lookup per pair halves the
 * divisions, which matters because there can be seventeen of them and the
 * whole conversion is budgeted at a few tens of nanoseconds. */
static const char DIGIT_PAIRS[201] =
    "00010203040506070809101112131415161718192021222324252627282930313233343536"
    "37383940414243444546474849505152535455565758596061626364656667686970717273"
    "7475767778798081828384858687888990919293949596979899";

static inline int32_t decimal_length(uint64_t value) {
    /* A comparison chain rather than a loop: the answer is at most seventeen,
     * and the branch predictor sees the same few lengths over and over. */
    if (value >= UINT64_C(10000000000000000)) return 17;
    if (value >= UINT64_C(1000000000000000)) return 16;
    if (value >= UINT64_C(100000000000000)) return 15;
    if (value >= UINT64_C(10000000000000)) return 14;
    if (value >= UINT64_C(1000000000000)) return 13;
    if (value >= UINT64_C(100000000000)) return 12;
    if (value >= UINT64_C(10000000000)) return 11;
    if (value >= UINT64_C(1000000000)) return 10;
    if (value >= UINT64_C(100000000)) return 9;
    if (value >= UINT64_C(10000000)) return 8;
    if (value >= UINT64_C(1000000)) return 7;
    if (value >= UINT64_C(100000)) return 6;
    if (value >= UINT64_C(10000)) return 5;
    if (value >= UINT64_C(1000)) return 4;
    if (value >= UINT64_C(100)) return 3;
    if (value >= UINT64_C(10)) return 2;
    return 1;
}

static inline void write_digits(char *out, uint64_t value, int32_t ndigits) {
    int32_t at = ndigits;
    while (value >= 100) {
        const uint32_t pair = (uint32_t)(value % 100) * 2;
        value /= 100;
        at -= 2;
        memcpy(out + at, DIGIT_PAIRS + pair, 2);
    }
    if (value >= 10) {
        memcpy(out, DIGIT_PAIRS + value * 2, 2);
    } else {
        out[0] = (char)('0' + value);
    }
}

int32_t pyib_shortest_float_digits(double value, char *digits, int32_t *decpt) {
    uint64_t bits;
    memcpy(&bits, &value, sizeof bits);
    /* The sign is the caller's to write, and dropping it here is what lets
     * everything below assume a positive value. */
    bits &= ~(UINT64_C(1) << 63);

    const uint32_t exponent = (uint32_t)(bits >> 52);
    const uint64_t mantissa = bits & ((UINT64_C(1) << 52) - 1);

    /* `value` as an integer times a power of two, with the exponent carrying a
     * further -2 so that quarter-ulp bounds are integers too. Subnormals have
     * no implicit leading bit and share the smallest normal's exponent. */
    int32_t e2;
    uint64_t m2;
    if (exponent == 0) {
        e2 = 1 - 1075 - 2;
        m2 = mantissa;
    } else {
        e2 = (int32_t)exponent - 1075 - 2;
        m2 = mantissa | (UINT64_C(1) << 52);
    }
    if (m2 == 0) {
        /* Zero has no interval to search and would index the tables from the
         * wrong end. `emit_fixed` turns this into `0.0`, which is what CPython
         * prints, and into `-0.0` when the caller saw the sign bit. */
        digits[0] = '0';
        *decpt = 1;
        return 1;
    }

    /* Reading a decimal back rounds half to even, so a decimal sitting exactly
     * on an end of the interval reads back as `value` only when `value`'s
     * mantissa is the even one. That is the difference between a closed and an
     * open interval, and it is decided here once. */
    const bool accept_bounds = (m2 & 1) == 0;

    /* The interval, in quarter ulps. The lower end is a quarter ulp away
     * rather than a half exactly when `value` is a power of two with a normal
     * predecessor, because then the values below it are spaced half as far. */
    const uint32_t mm_shift = (mantissa != 0 || exponent <= 1) ? 1 : 0;
    const uint64_t mv = 4 * m2;
    const uint64_t mp = mv + 2;
    const uint64_t mm = mv - 1 - mm_shift;

    /* Scale all three into integers: `v* = m* * 10**-e10`, computed as a
     * multiply by a table entry and a shift. `*_exact` records whether that
     * scaling was a division that came out even, which is what decides later
     * whether a bound is reachable and whether a half is a true tie. */
    uint64_t vr, vp, vm;
    int32_t e10;
    bool vr_exact = false;
    bool vp_exact = false;
    bool vm_exact = false;
    if (e2 >= 0) {
        /* At or above 2**54, where scaling down means dividing by 10**q --
         * done as a multiply by the reciprocal. */
        const uint32_t q = log10_pow2(e2) - (e2 > 3);
        const int32_t shift =
            -e2 + (int32_t)q + PYIB_POW5_INV_BITCOUNT + pow5_bits((int32_t)q) - 1;
        const uint64_t *mul = PYIB_POW5_INV_SPLIT[q];
        e10 = (int32_t)q;
        vr = mul_shift(mv, mul, shift);
        vp = mul_shift(mp, mul, shift);
        vm = mul_shift(mm, mul, shift);
        /* Dividing by 10**q is even iff 5**q divides the bound: the 2**q of it
         * always divides, because q is under a third of e2 and there are that
         * many factors of two to spare. Past 5**23 no 55-bit number can be a
         * multiple, so there is nothing to test. */
        if (q <= 23) {
            vr_exact = pow5_factor(mv) >= q;
            vp_exact = pow5_factor(mp) >= q;
            vm_exact = pow5_factor(mm) >= q;
        }
    } else {
        /* Below 2**54, where scaling means multiplying by 5**i and shifting
         * right by q -- so the scaling is even iff 2**q divides the bound. */
        const uint32_t q = log10_pow5(-e2) - (-e2 > 1);
        const int32_t i = -e2 - (int32_t)q;
        const int32_t shift = (int32_t)q - (pow5_bits(i) - PYIB_POW5_BITCOUNT);
        const uint64_t *mul = PYIB_POW5_SPLIT[i];
        e10 = (int32_t)q + e2;
        vr = mul_shift(mv, mul, shift);
        vp = mul_shift(mp, mul, shift);
        vm = mul_shift(mm, mul, shift);
        if (q < 64) {
            const uint64_t mask = (UINT64_C(1) << q) - 1;
            vr_exact = (mv & mask) == 0;
            vp_exact = (mp & mask) == 0;
            vm_exact = (mm & mask) == 0;
        }
    }

    /* Which ends of the scaled interval are legal answers.
     *
     * An end that scaled *inexactly* was rounded towards zero, so `vp` already
     * sits below the true upper bound and is legal whatever the parity, while
     * `vm` sits below the true lower bound and is not. An end that scaled
     * exactly is legal only if the interval is closed. */
    if (!accept_bounds && vp_exact) {
        vp--;
    }
    bool vm_legal = accept_bounds && vm_exact;

    /* Drop digits off the right for as long as the interval still holds a
     * value ending in the digit dropped, then round what is left.
     *
     * Two branches for one job, because the bookkeeping the awkward case needs
     * is most of the cost and applies to a minority of doubles -- but not a
     * minority worth skimping on. A bound scales exactly when the value is a
     * small multiple of a power of two or five: 1.5, 0.25, every integer. That
     * is under 1% of the doubles a program can hold and most of the ones
     * anybody writes down, so neither branch can be the only one.
     *
     * Each drops four digits at a time while four will go, then at most one
     * pair and at most one single -- at most, because once four more will not
     * go there are three left at the outside, which is what lets the last two
     * rungs be `if`s rather than loops. */
    int32_t removed = 0;
    uint64_t output;
    if (vr_exact || vm_legal) {
        /* Exact bounds, so `vm` may be an answer in its own right and a
         * dropped half may be a true tie rather than a rounding.
         * `last_removed` is the digit dropped most recently, and `vr_exact`
         * narrows to "every digit dropped before it was a zero", which
         * together say whether what was dropped is exactly one half.
         *
         * The values that land here are the ones whose shortest form is
         * furthest from the seventeen digits this starts at -- their decimal
         * terminates, so what stands between the two is a run of zeros -- and
         * the strip below is why the ladder after it has almost nothing left
         * to do. `str(i + 0.5)` ran 11.3 single-digit steps a call when this
         * branch had only the single-digit rung; it now runs none. */
        uint32_t last_removed = 0;

        /* Trailing zeros first, without asking the interval anything.
         *
         * `vr` scaled exactly, so `vr` *is* the value: a candidate that
         * differs from it only by dropped zeros is the value too, and reads
         * back as it whatever the interval turns out to be. There is nothing
         * to test, so nothing here tests it -- and nothing here has to track
         * what was dropped either, because a dropped zero is what leaves
         * `vr_exact` true and `last_removed` zero.
         *
         * This is not a corner: measured over `str(i + 0.5)` and
         * `str(i * 0.1)`, the digits the ladder dropped and the trailing zeros
         * `vr` arrived with were the same count to two decimal places, 11.30
         * and 12.91. Four rungs reach fifteen zeros; a sixteenth is possible
         * and the ladder below takes it, being one value in a great many. */
        if (vr_exact) {
            int32_t zeros = 0;
            if (drop_zeros(8, PYIB_TEN_8, PYIB_INV5_8, PYIB_MAX5_8, &vr, &vp, &vm, &vm_exact)) {
                zeros += 8;
            }
            if (drop_zeros(4, PYIB_TEN_4, PYIB_INV5_4, PYIB_MAX5_4, &vr, &vp, &vm, &vm_exact)) {
                zeros += 4;
            }
            if (drop_zeros(2, PYIB_TEN_2, PYIB_INV5_2, PYIB_MAX5_2, &vr, &vp, &vm, &vm_exact)) {
                zeros += 2;
            }
            if (drop_zeros(1, PYIB_TEN_1, PYIB_INV5_1, PYIB_MAX5_1, &vr, &vp, &vm, &vm_exact)) {
                zeros += 1;
            }
            removed += zeros;
            vm_legal = accept_bounds && vm_exact;
        }

        for (;;) {
            const uint64_t vp_next = vp / 10000;
            const uint64_t vm_next = vm / 10000;
            /* `vp / 10**k > vm / 10**k` says there is a multiple of 10**k in
             * `(vm, vp]`; the second clause adds `vm` itself, which is a
             * candidate only while the interval is closed at that end and `vm`
             * ends in that many zeros. */
            if (vp_next <= vm_next && !(vm_legal && vm % 10000 == 0)) {
                break;
            }
            const uint64_t vr_next = vr / 10000;
            const uint32_t dropped = (uint32_t)(vr - vr_next * 10000);
            vm_exact &= vm % 10000 == 0;
            vm_legal = accept_bounds && vm_exact;
            /* The four go in order, units first: what `vr_exact` has to
             * survive is the three below the top one, and what `last_removed`
             * ends up holding is the top one. */
            vr_exact &= last_removed == 0 && dropped % 1000 == 0;
            last_removed = dropped / 1000;
            vr = vr_next;
            vp = vp_next;
            vm = vm_next;
            removed += 4;
        }
        if (vp / 100 > vm / 100 || (vm_legal && vm % 100 == 0)) {
            const uint64_t vr_next = vr / 100;
            const uint32_t dropped = (uint32_t)(vr - vr_next * 100);
            vm_exact &= vm % 100 == 0;
            vm_legal = accept_bounds && vm_exact;
            vr_exact &= last_removed == 0 && dropped % 10 == 0;
            last_removed = dropped / 10;
            vr = vr_next;
            vp /= 100;
            vm /= 100;
            removed += 2;
        }
        if (vp / 10 > vm / 10 || (vm_legal && vm % 10 == 0)) {
            const uint64_t vr_next = vr / 10;
            vm_exact &= vm % 10 == 0;
            vm_legal = accept_bounds && vm_exact;
            vr_exact &= last_removed == 0;
            last_removed = (uint32_t)(vr - vr_next * 10);
            vr = vr_next;
            vm /= 10;
            removed++;
        }
        /* Round to nearest, except that an exact half goes to even -- which is
         * what `strtod` does reading it back, and so is what CPython prints. */
        if (vr_exact && last_removed == 5 && vr % 2 == 0) {
            last_removed = 4;
        }
        /* The `vr == vm` clause is the lower end being out of reach: `vr` has
         * been truncated onto a bound that is not itself an answer, so the
         * answer is the next value up. It cannot also need the rounding
         * increment, because one step already puts it inside the interval. */
        output = vr + ((vr == vm && !vm_legal) || last_removed >= 5);
    } else {
        /* No bound is exact, so every one of them was truncated inwards: `vp`
         * is already below the true upper bound and `vm` already below the
         * lower, which makes `vm` unreachable and leaves nothing to track.
         * Only the most significant digit dropped decides the rounding, since
         * the rest cannot reach a half on its own -- a remainder of
         * `d * 10**k + r` with `r < 10**k` is at least half of `10**(k+1)`
         * exactly when `d` is at least 5.
         *
         * A double whose bounds are all inexact needs most of its seventeen
         * digits, so this ladder usually stops at the first rung. It is here
         * for the same reason as the other one rather than for its own. */
        bool round_up = false;
        for (;;) {
            const uint64_t vp_next = vp / 10000;
            const uint64_t vm_next = vm / 10000;
            if (vp_next <= vm_next) {
                break;
            }
            round_up = vr % 10000 >= 5000;
            vr /= 10000;
            vp = vp_next;
            vm = vm_next;
            removed += 4;
        }
        if (vp / 100 > vm / 100) {
            round_up = vr % 100 >= 50;
            vr /= 100;
            vp /= 100;
            vm /= 100;
            removed += 2;
        }
        if (vp / 10 > vm / 10) {
            round_up = vr % 10 >= 5;
            vr /= 10;
            vm /= 10;
            removed++;
        }
        output = vr + (vr == vm || round_up);
    }

    const int32_t ndigits = decimal_length(output);
    write_digits(digits, output, ndigits);
    *decpt = e10 + removed + ndigits;
    return ndigits;
}
