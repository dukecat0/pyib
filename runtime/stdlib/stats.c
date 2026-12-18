/* pyib statistics -- runtime for the `statistics` module.
 *
 * Design: CPython's `statistics` computes every quantity on exact rationals
 * (`fractions.Fraction`) and rounds once, at the very end. Naive double
 * arithmetic rounds early, and the difference shows through in ordinary
 * cases -- `statistics.mean([0.1, 0.2, 0.3])` is exactly `0.2` in CPython,
 * while naive summation gives `0.20000000000000004`. So this file mirrors
 * the mathematics rather than approximating it:
 *
 * Every finite double is exactly `m * 2**e` with |m| < 2**53. All inputs are
 * aligned to the smallest exponent seen and accumulated into a fixed-
 * capacity bignum (`Big`, 16384 bits -- see the width note above
 * `stats_round_ratio`). Mean is `Sum * 2**Emin / n`; variance comes from
 * `n*Sum(x**2) - Sum(x)**2`, which is algebraically the sum of squared
 * deviations and costs one bigint square for the whole dataset rather than
 * one per element. The final conversion divides by a plain count (n, n**2,
 * or n*(n-1) -- all under 2**63 for any dataset this will ever see) with a
 * sticky bit and rounds to nearest-even: precisely what converting the
 * exact rational to double means.
 *
 * What CPython answers, this answers, including the *type*: `mean([1, 2,
 * 3])` is the int `2`, `variance([1, 2, 3])` is the int `1`, `stdev` is
 * always a float. Errors CPython raises as `StatisticsError` arrive here as
 * traps naming the function, since pyib has nothing catchable. One further
 * divergence past that: a result too large for a double comes back as
 * infinity, where CPython raises OverflowError. `stdev` is not one of them
 * when only the variance is that large: it is the root of the exact
 * variance, rounded once (`stats_sqrt_variance`).
 */

#include "pyib_rt.h"
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

/* ------------------------------------------------------------------ bignum
 *
 * Signed magnitude, 32-bit limbs, little-endian. Width budget: exponents of
 * doubles span [-1074-53, 971], so the alignment spread between the largest
 * and smallest input is at most ~2050 bits; the widest intermediates are
 * the aligned square sum (~4200 bits) and the squared total (about the
 * same). Folding `2**k` back in adds at most another ~2110. Everything
 * stays under 8300 bits; 512 limbs is 16384, and every op checks rather
 * than assumes. */

#define PYIB_STATS_LIMBS 512

typedef struct {
    int neg;
    int n; /* limbs in use; 0 means zero */
    uint32_t limb[PYIB_STATS_LIMBS];
} Big;

PYIB_COLD _Noreturn static void stats_internal(const char *what) {
    fprintf(stderr, "pyib: internal error in statistics runtime: %s\n", what);
    exit(1);
}

PYIB_COLD _Noreturn static void stats_trap(const char *who, const char *what) {
    fprintf(stderr, "pyib: %s %s\n", who, what);
    exit(1);
}

static void big_zero(Big *b) {
    b->neg = 0;
    b->n = 0;
}

static int big_is_zero(const Big *b) {
    return b->n == 0;
}

static void big_norm(Big *b) {
    while (b->n > 0 && b->limb[b->n - 1] == 0) b->n--;
    if (b->n == 0) b->neg = 0;
}

static void big_set_u64(Big *b, uint64_t v) {
    big_zero(b);
    if (v == 0) return;
    b->limb[0] = (uint32_t)v;
    b->limb[1] = (uint32_t)(v >> 32);
    b->n = (b->limb[1] != 0) ? 2 : 1;
}

static void big_set_i64(Big *b, int64_t v) {
    uint64_t m;
    big_zero(b);
    if (v < 0) {
        b->neg = 1;
        m = (uint64_t)(-(v + 1)) + 1;
    } else {
        m = (uint64_t)v;
    }
    if (v == 0) return;
    b->limb[0] = (uint32_t)m;
    b->limb[1] = (uint32_t)(m >> 32);
    b->n = (b->limb[1] != 0) ? 2 : 1;
}

static int big_cmp_mag(const Big *a, const Big *b) {
    if (a->n != b->n) return a->n < b->n ? -1 : 1;
    for (int i = a->n - 1; i >= 0; i--) {
        if (a->limb[i] != b->limb[i]) return a->limb[i] < b->limb[i] ? -1 : 1;
    }
    return 0;
}

/* |acc| += |t|. */
static void big_add_mag_in(Big *acc, const Big *t) {
    int maxn = acc->n > t->n ? acc->n : t->n;
    uint64_t carry = 0;
    if (maxn + 1 > PYIB_STATS_LIMBS) stats_internal("addition overflow");
    for (int i = 0; i < maxn; i++) {
        uint64_t s = carry;
        if (i < acc->n) s += acc->limb[i];
        if (i < t->n) s += t->limb[i];
        acc->limb[i] = (uint32_t)s;
        carry = s >> 32;
    }
    acc->n = maxn;
    if (carry) {
        acc->limb[maxn] = (uint32_t)carry;
        acc->n = maxn + 1;
    }
}

/* |acc| -= |t|; the caller guarantees |acc| >= |t|. */
static void big_sub_mag_in(Big *acc, const Big *t) {
    int64_t borrow = 0;
    for (int i = 0; i < acc->n; i++) {
        int64_t cur = (int64_t)acc->limb[i] - borrow - (i < t->n ? (int64_t)t->limb[i] : 0);
        if (cur < 0) {
            cur += ((int64_t)1 << 32);
            borrow = 1;
        } else {
            borrow = 0;
        }
        acc->limb[i] = (uint32_t)cur;
    }
    big_norm(acc);
}

/* acc += t, signs handled. */
static void big_add_in(Big *acc, const Big *t) {
    if (big_is_zero(t)) return;
    if (big_is_zero(acc)) {
        *acc = *t;
        return;
    }
    if (acc->neg == t->neg) {
        big_add_mag_in(acc, t);
        return;
    }
    int c = big_cmp_mag(acc, t);
    if (c == 0) {
        big_zero(acc);
    } else if (c > 0) {
        big_sub_mag_in(acc, t);
    } else {
        Big tmp = *t;
        big_sub_mag_in(&tmp, acc);
        *acc = tmp;
    }
}

/* r = |a| << bits. r must not alias a. */
static void big_shl(Big *r, const Big *a, int32_t bits) {
    int32_t words, rem;
    if (bits < 0) stats_internal("negative shift");
    words = bits / 32;
    rem = bits % 32;
    if (big_is_zero(a)) {
        big_zero(r);
        return;
    }
    if (a->n + words + 1 > PYIB_STATS_LIMBS) stats_internal("shift overflow");
    big_zero(r);
    /* `|=` accumulates into r, so the touched window must be cleared, not
     * merely declared empty -- stale limbs past `n` are not zeroes. */
    for (int i = 0; i < a->n + words + 1; i++) r->limb[i] = 0;
    r->neg = a->neg;
    for (int i = a->n - 1; i >= 0; i--) {
        uint64_t cur = (uint64_t)a->limb[i] << rem;
        r->limb[i + words] |= (uint32_t)cur;
        if (rem) r->limb[i + words + 1] |= (uint32_t)(cur >> 32);
    }
    r->n = a->n + words + 1;
    big_norm(r);
}

/* b >>= bits, in place. Dropped low bits are the caller's business: the
 * division loop drops them below the sticky window, and the stdev root reads
 * them with big_low_bits_nonzero first. */
static void big_shr_in(Big *b, int32_t bits) {
    int32_t words = bits / 32;
    int32_t rem = bits % 32;
    if (words >= b->n) {
        big_zero(b);
        return;
    }
    for (int i = 0; i + words < b->n; i++) {
        uint64_t cur = b->limb[i + words] >> rem;
        if (rem && i + words + 1 < b->n) {
            cur |= (uint64_t)b->limb[i + words + 1] << (32 - rem);
        }
        b->limb[i] = (uint32_t)cur;
    }
    b->n -= words;
    big_norm(b);
}

/* r = |a| * |b|. r must not alias either input. */
static void big_mul_mag(Big *r, const Big *a, const Big *b) {
    if (a->n + b->n > PYIB_STATS_LIMBS) stats_internal("multiply overflow");
    /* Schoolbook accumulation reads `r->limb[i+j]`, so the product window
     * has to be genuinely zeroed -- `big_zero` only resets the size. */
    int rn = a->n + b->n;
    for (int i = 0; i < rn; i++) r->limb[i] = 0;
    r->neg = 0; /* a magnitude, however the caller's memory was left */
    for (int i = 0; i < a->n; i++) {
        uint64_t carry = 0;
        for (int j = 0; j < b->n; j++) {
            uint64_t cur = (uint64_t)r->limb[i + j] +
                           (uint64_t)a->limb[i] * (uint64_t)b->limb[j] + carry;
            r->limb[i + j] = (uint32_t)cur;
            carry = cur >> 32;
        }
        int idx = i + b->n;
        while (carry) {
            uint64_t cur = (uint64_t)r->limb[idx] + carry;
            r->limb[idx] = (uint32_t)cur;
            carry = cur >> 32;
            idx++;
        }
    }
    r->n = a->n + b->n;
    big_norm(r);
}

/* Index of the most significant set bit, or -1 for zero. */
static int big_msb(const Big *b) {
    for (int i = b->n - 1; i >= 0; i--) {
        if (b->limb[i]) {
            uint32_t w = b->limb[i];
            int bit = 31;
            while (!(w & (1u << bit))) bit--;
            return i * 32 + bit;
        }
    }
    return -1;
}

/* --------------------------------------------------- exact double decode */

/* Every finite double is exactly m * 2**e; the sign rides in m's. */
static void decompose_double(double v, int64_t *out_m, int32_t *out_e) {
    union {
        double f;
        uint64_t u;
    } bits;
    bits.f = v;
    int neg = (int)(bits.u >> 63);
    int32_t biased = (int32_t)((bits.u >> 52) & 0x7FF);
    int64_t frac = (int64_t)(bits.u & 0xFFFFFFFFFFFFFULL);
    if (biased == 0) {
        /* Zero or subnormal: normalize so the implicit bit is in place. */
        int32_t lz = 0;
        int64_t probe = frac;
        while (lz < 60 && !(probe >> 53)) {
            probe <<= 1;
            lz++;
        }
        int64_t m = frac << lz;
        *out_m = neg ? -m : m;
        *out_e = -1074 - lz;
        return;
    }
    int64_t m = frac | ((int64_t)1 << 52);
    *out_m = neg ? -m : m;
    *out_e = biased - 1075;
}

/* ------------------------------------------------------------ the scanner */

typedef struct {
    Big total;    /* Sum of the aligned values */
    Big squares;  /* Sum of the aligned squares (never negative) */
    int32_t emin; /* smallest exponent seen */
    int32_t count;
    bool all_int; /* every element wore TAG_INT or TAG_BOOL */
} Scan;

static void stats_check_element(const char *who, double v, int32_t tag) {
    if (tag != PYIB_TAG_INT && tag != PYIB_TAG_FLOAT && tag != PYIB_TAG_BOOL) {
        stats_trap(who, "requires numeric data");
    }
    if (!(v == v) || v == INFINITY || v == -INFINITY) {
        stats_trap(who, "requires finite values");
    }
}

static void stats_scan(double seq, const char *who, Scan *s) {
    int32_t id = pyib_list_index(seq);
    int32_t length = pyib_list_lengths[id];
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];

    if (length == 0) {
        stats_trap(who, "requires at least one data point");
    }

    big_zero(&s->total);
    big_zero(&s->squares);
    s->count = length;
    s->all_int = true;

    /* Pass 1: validate and find the smallest exponent, so every alignment
     * shift in pass 2 is non-negative. */
    int32_t emin = 0;
    for (int32_t i = 0; i < length; i++) {
        int64_t m;
        int32_t e;
        stats_check_element(who, values[i], tags[i]);
        decompose_double(values[i], &m, &e);
        if (i == 0 || e < emin) emin = e;
        if (tags[i] != PYIB_TAG_INT && tags[i] != PYIB_TAG_BOOL) s->all_int = false;
    }
    s->emin = emin;

    /* Pass 2: accumulate both sums at the common exponent. Each term is a
     * <= 54-bit mantissa shifted into place, so accumulation needs no
     * bigint multiply; squaring each mantissa multiplies two 2-limb
     * operands, which is nothing. */
    for (int32_t i = 0; i < length; i++) {
        int64_t m;
        int32_t e;
        decompose_double(values[i], &m, &e);

        Big term;
        big_set_i64(&term, m);
        if (e > emin) {
            Big shifted;
            big_shl(&shifted, &term, e - emin);
            big_add_in(&s->total, &shifted);
        } else {
            big_add_in(&s->total, &term);
        }

        Big mm, mm2;
        big_set_i64(&mm, m < 0 ? -m : m);
        big_mul_mag(&mm2, &mm, &mm);
        if (e > emin) {
            Big shifted;
            big_shl(&shifted, &mm2, 2 * (e - emin));
            big_add_mag_in(&s->squares, &shifted);
        } else {
            big_add_mag_in(&s->squares, &mm2);
        }
    }
}

/* -------------------------------------------------- one-rounding convert
 *
 * Correctly rounded `num * 2**k / den`, num a signed bignum, den a plain
 * count. Negative k folds into the denominator, positive k into the
 * numerator, so the division never sees a fraction.
 *
 * The numerator is scaled so the quotient's first significant bit sits at
 * position 63 or 64; 54 bits then come out by shift-and-subtract against
 * the shifted denominator, entirely in non-negative positions. Whatever
 * remains below is the sticky bit. Guard-bit round-to-nearest-even
 * finishes -- exactly what one conversion of the exact rational means.
 *
 * Width audit: num at most ~4300 bits; positive k folds in ~2110 more; the
 * denominator (< 2**63) shifts left by at most ~2110. All far under the
 * 16384-bit table. */

static double stats_round_ratio(const Big *num, uint64_t den, int32_t k) {
    if (den == 0) stats_internal("zero denominator");
    if (big_is_zero(num)) return 0.0;

    bool neg = num->neg;
    Big a = *num;
    a.neg = 0;

    Big dbig;
    big_set_u64(&dbig, den);

    if (k >= 0) {
        if (a.n + (int)(k / 32) + 2 > PYIB_STATS_LIMBS) {
            /* Past double range; CPython raises OverflowError here. */
            return neg ? -INFINITY : INFINITY;
        }
        Big shifted;
        big_shl(&shifted, &a, k);
        a = shifted;
    } else {
        int32_t shift = -k;
        if ((int)dbig.n + (int)(shift / 32) + 2 > PYIB_STATS_LIMBS) {
            stats_internal("denominator shift overflow");
        }
        Big shifted;
        big_shl(&shifted, &dbig, shift);
        dbig = shifted;
    }

    int msb_a = big_msb(&a);
    int msb_b = big_msb(&dbig);

    /* The ratio lies in [2**(msb_a-msb_b-1), 2**(msb_a-msb_b+1)); scaling
     * by 2**(64-(msb_a-msb_b)) pins its first set bit to position 63 or
     * 64. Positive scales move the numerator, negative ones the
     * denominator -- both exact -- and `scale` is divided back out at the
     * end, so the frame stays honest either way. */
    int32_t scale = 64 - (msb_a - msb_b);
    if (scale > 0) {
        if (a.n + (scale / 32) + 2 > PYIB_STATS_LIMBS) {
            return neg ? -INFINITY : INFINITY;
        }
        Big shifted;
        big_shl(&shifted, &a, scale);
        a = shifted;
    } else if (scale < 0) {
        int32_t grow = (-scale) / 32 + 2;
        if ((int)dbig.n + grow > PYIB_STATS_LIMBS) {
            stats_internal("denominator scale overflow");
        }
        Big shifted;
        big_shl(&shifted, &dbig, -scale);
        dbig = shifted;
    }

    Big dsh;
    big_shl(&dsh, &dbig, 64);
    int first_bit = 64;
    if (big_cmp_mag(&a, &dsh) < 0) {
        big_shr_in(&dsh, 1);
        first_bit = 63;
    }

    uint64_t hi = 0;
    for (int i = 0; i < 54; i++) {
        hi <<= 1;
        if (big_cmp_mag(&a, &dsh) >= 0) {
            big_sub_mag_in(&a, &dsh);
            hi |= 1;
        }
        big_shr_in(&dsh, 1);
    }
    bool sticky = !big_is_zero(&a);

    /* Round to nearest-even. `hi` holds 54 significant bits, its top one
     * weighing 2**lead; everything the loop left in `a` is the sticky. A
     * normal result keeps 53 bits, so bit 0 of `hi` is the guard. A
     * subnormal one keeps fewer -- its last bit weighs 2**-1074 -- and the
     * rounding has to happen at that bit, here: rounding to 53 bits and
     * letting ldexp round again to the subnormal's width is two roundings,
     * which is how `mean` of values near 2**-1022 came out one ulp off. */
    int32_t lead = first_bit - scale;
    int32_t drop = 1;
    if (lead < -1022) drop += -1022 - lead;
    uint64_t mant, guard;
    if (drop >= 64) {
        mant = 0;
        guard = 0;
        sticky = sticky || hi != 0;
    } else {
        mant = hi >> drop;
        guard = (hi >> (drop - 1)) & 1;
        sticky = sticky || (hi & ((UINT64_C(1) << (drop - 1)) - 1)) != 0;
    }
    if (guard && (sticky || (mant & 1))) mant++;
    if (mant == 0) return neg ? -0.0 : 0.0;
    /* mant * 2**(lead - 53 + drop) is exact: a carry out to 2**53 is a
     * power of two, and a subnormal's last bit is 2**-1074 by construction.
     * Past 2**1024 it is infinity, where CPython raises OverflowError. */
    double r = ldexp((double)mant, lead - 53 + drop);
    return neg ? -r : r;
}

/* An exact whole number over all-int inputs is an int -- `mean([1, 2, 3])`
 * is `2`, `variance([1, 2, 3])` is `1` -- anything else a float. */
static int32_t stats_pick_tag(double r, bool all_int) {
    if (all_int && r == floor(r) && fabs(r) <= 9007199254740992.0) {
        return PYIB_TAG_INT;
    }
    return PYIB_TAG_FLOAT;
}

/* --------------------------------------------------------------- exports */

double pyib_stats_mean(double seq, int32_t *out_tag) {
    Scan s;
    stats_scan(seq, "mean", &s);
    double r = stats_round_ratio(&s.total, (uint64_t)s.count, s.emin);
    *out_tag = stats_pick_tag(r, s.all_int);
    return r;
}

double pyib_stats_fmean(double seq) {
    Scan s;
    stats_scan(seq, "fmean", &s);
    /* CPython's fmean is `fsum(data) / n`: the sum is correctly rounded
     * first and the divide rounds again -- two roundings, unlike mean's
     * one, which is why they can disagree in the last digit. */
    double sum = stats_round_ratio(&s.total, 1, s.emin);
    return sum / (double)s.count;
}

/* The exact variance, as `num * 2**(2*emin) / den`. */
typedef struct {
    Big num;
    uint64_t den;
    int32_t emin;
    bool all_int;
} Variance;

static void stats_variance_exact(double seq, bool sample, const char *who, Variance *v) {
    Scan s;
    stats_scan(seq, who, &s);
    if (sample && s.count < 2) {
        stats_trap(who, "requires at least two data points");
    }
    /* Sum((x - mean)**2) == Sum(x**2) - Sum(x)**2/n, so multiplied through
     * by n: variance = (n*Squares - Total**2) * 2**(2*Emin) / (n*(n-1))
     * sampled, / n**2 population. Cauchy-Schwarz makes the numerator
     * non-negative. */
    Big nn, lhs, totsq;
    big_set_i64(&nn, s.count);
    big_mul_mag(&lhs, &s.squares, &nn);
    big_mul_mag(&totsq, &s.total, &s.total);
    if (big_cmp_mag(&lhs, &totsq) >= 0) {
        big_sub_mag_in(&lhs, &totsq);
    } else {
        big_zero(&lhs); /* unreachable; refuse to fabricate a sign flip */
    }
    v->num = lhs;
    v->den = sample ? (uint64_t)s.count * (uint64_t)(s.count - 1)
                    : (uint64_t)s.count * (uint64_t)s.count;
    v->emin = s.emin;
    v->all_int = s.all_int;
}

double pyib_stats_variance(double seq, int32_t *out_tag, bool sample) {
    Variance v;
    stats_variance_exact(seq, sample, sample ? "variance" : "pvariance", &v);
    double r = stats_round_ratio(&v.num, v.den, 2 * v.emin);
    *out_tag = stats_pick_tag(r, v.all_int);
    return r;
}

/* b /= d in place; returns whether the remainder was non-zero. */
static bool big_div_u64_in(Big *b, uint64_t d) {
    unsigned __int128 rem = 0;
    for (int i = b->n - 1; i >= 0; i--) {
        unsigned __int128 cur = (rem << 32) | b->limb[i];
        b->limb[i] = (uint32_t)(cur / d);
        rem = cur % d;
    }
    big_norm(b);
    return rem != 0;
}

/* Whether any of b's lowest `bits` bits is set. */
static bool big_low_bits_nonzero(const Big *b, int32_t bits) {
    for (int i = 0; i < b->n && bits > 0; i++, bits -= 32) {
        uint32_t mask = bits >= 32 ? UINT32_MAX : ((UINT32_C(1) << bits) - 1);
        if (b->limb[i] & mask) return true;
    }
    return false;
}

/* root = floor(sqrt(x)), x non-negative, a bit at a time from the top. The
 * operands here are ~120 bits, so the ~60 small squarings cost nothing. */
static void big_isqrt(Big *root, const Big *x) {
    big_zero(root);
    if (big_is_zero(x)) return;
    for (int bit = big_msb(x) / 2; bit >= 0; bit--) {
        Big candidate = *root, square;
        /* big_zero resets only the size, so limbs the candidate grows into
         * are cleared here before a bit is set in one. */
        while (candidate.n < bit / 32 + 1) candidate.limb[candidate.n++] = 0;
        candidate.limb[bit / 32] |= UINT32_C(1) << (bit % 32);
        big_mul_mag(&square, &candidate, &candidate);
        if (big_cmp_mag(&square, x) <= 0) *root = candidate;
    }
}

/* CPython's stdev is `_float_sqrt_of_frac`: the square root of the exact
 * variance, rounded once. Taking `sqrt` of the already-rounded variance
 * rounds twice -- the last digit came out wrong -- and goes through a double
 * that overflows to infinity or underflows to zero where the root itself is
 * an ordinary number (`pstdev` of values near 1e300 is about 1e299).
 *
 * The variance is num * 2**(2*emin) / den, so its root is
 * sqrt(num / den) * 2**emin. Scale num / den by an even power 2**(2t) so its
 * integer part has about 120 bits, take the integer root S of that, and make
 * it round-to-odd -- S | 1 when anything was discarded, the division's
 * remainder, bits shifted out, or S*S short of the quotient. A round-to-odd
 * value with this many bits more than the 53 kept rounds to nearest exactly
 * as the true root would, so one more rounding finishes it. */
static double stats_sqrt_variance(const Variance *v) {
    if (big_is_zero(&v->num)) return 0.0;
    Big den;
    big_set_u64(&den, v->den);
    int32_t diff = (big_msb(&v->num) + 1) - (big_msb(&den) + 1);
    int32_t want = 120 - diff;
    int32_t t = want >= 0 ? (want + 1) / 2 : -((-want) / 2);
    Big q;
    bool inexact = false;
    if (t >= 0) {
        if (v->num.n + (2 * t) / 32 + 2 > PYIB_STATS_LIMBS) stats_internal("stdev scale overflow");
        big_shl(&q, &v->num, 2 * t);
    } else {
        q = v->num;
        inexact = big_low_bits_nonzero(&q, -2 * t);
        big_shr_in(&q, -2 * t);
    }
    q.neg = 0;
    inexact |= big_div_u64_in(&q, v->den);
    Big root, square;
    big_isqrt(&root, &q);
    big_mul_mag(&square, &root, &root);
    if (inexact || big_cmp_mag(&square, &q) != 0) root.limb[0] |= 1;
    if (root.n == 0) root.n = 1;
    return stats_round_ratio(&root, 1, v->emin - t);
}

double pyib_stats_stdev(double seq, bool sample) {
    Variance v;
    stats_variance_exact(seq, sample, sample ? "stdev" : "pstdev", &v);
    return stats_sqrt_variance(&v);
}

/* Even-count median: the exact mean of the two middle elements, forced to
 * float -- CPython computes `(a + b) / 2`, and `/` is true division, so
 * `median([1, 3])` is `2.0`, never `2`. */
static double stats_exact_average_of_two(int32_t ea, int32_t eb,
                                         int64_t ma, int64_t mb) {
    int32_t emin = ea < eb ? ea : eb;
    Big total, term;
    big_zero(&total);
    big_set_i64(&term, ma);
    if (ea > emin) {
        Big shifted;
        big_shl(&shifted, &term, ea - emin);
        big_add_in(&total, &shifted);
    } else {
        big_add_in(&total, &term);
    }
    big_set_i64(&term, mb);
    if (eb > emin) {
        Big shifted;
        big_shl(&shifted, &term, eb - emin);
        big_add_in(&total, &shifted);
    } else {
        big_add_in(&total, &term);
    }
    return stats_round_ratio(&total, 2, emin);
}

/* `variant`: 0 = median, 1 = median_low, 2 = median_high. */
double pyib_stats_median(double seq, int32_t *out_tag, int32_t variant) {
    const char *who = variant == 1   ? "median_low"
                      : variant == 2 ? "median_high"
                                     : "median";
    int32_t id = pyib_list_index(seq);
    int32_t length = pyib_list_lengths[id];
    if (length == 0) {
        stats_trap(who, "requires at least one data point");
    }

    /* Median is defined by ordering, but CPython refuses non-numbers with
     * a TypeError rather than sorting them, and pyib's sort would happily
     * order strings -- so the refusal happens here, by name. */
    for (int32_t i = 0; i < length; i++) {
        stats_check_element(who, pyib_list_value_ptrs[id][i],
                            pyib_list_tag_ptrs[id][i]);
    }

    double copy = pyib_list_copy(seq, false);
    pyib_list_sort(copy);
    int32_t cid = pyib_list_index(copy);
    const double *values = pyib_list_value_ptrs[cid];
    const int32_t *tags = pyib_list_tag_ptrs[cid];

    if (length % 2 == 1 || variant == 1 || variant == 2) {
        int32_t idx;
        if (variant == 1) {
            idx = (length - 1) / 2;
        } else if (variant == 2) {
            idx = length / 2;
        } else {
            idx = (length - 1) / 2;
        }
        *out_tag = tags[idx];
        return values[idx];
    }

    int32_t lo = length / 2 - 1;
    int32_t hi = length / 2;
    int64_t ma, mb;
    int32_t ea, eb;
    decompose_double(values[lo], &ma, &ea);
    decompose_double(values[hi], &mb, &eb);
    *out_tag = PYIB_TAG_FLOAT;
    (void)values;
    return stats_exact_average_of_two(ea, eb, ma, mb);
}

/* Most common element; ties go to the first seen, which is CPython 3.8+'s
 * rule. Equality is `pyib_deep_equal`, the same `==` everything else uses.
 * Elements must be hashable: CPython's mode counts through a Counter, so
 * `mode([[1], [2]])` raises TypeError rather than answering, and this
 * refuses the same data by name instead of quietly accepting it. The scan
 * is quadratic because counting needs equality only; real mode callers
 * pass short data. */
double pyib_stats_mode(double seq, int32_t *out_tag) {
    int32_t id = pyib_list_index(seq);
    int32_t length = pyib_list_lengths[id];
    if (length == 0) {
        stats_trap("mode", "requires at least one data point");
    }
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];

    for (int32_t i = 0; i < length; i++) {
        switch (tags[i]) {
        case PYIB_TAG_INT:
        case PYIB_TAG_FLOAT:
        case PYIB_TAG_BOOL:
        case PYIB_TAG_STRING:
            break;
        default:
            stats_trap("mode", "requires hashable values");
        }
    }

    int32_t best = 0;
    int32_t best_count = 0;
    for (int32_t i = 0; i < length; i++) {
        int32_t count = 0;
        for (int32_t j = 0; j < length; j++) {
            if (pyib_deep_equal(values[i], tags[i], values[j], tags[j])) count++;
        }
        if (count > best_count) {
            best_count = count;
            best = i;
        }
    }
    *out_tag = tags[best];
    return values[best];
}
