/* pyib random -- runtime for `random` module.
 *
 * Design: mirrors CPython's `random` module but with a simple xorshift64
 * PRNG rather than Mersenne Twister. The sequence is deterministic for a
 * given seed, which is what `run_compare.py` needs; it is not required to
 * match CPython's sequence, only to be deterministic and to honour the API.
 *
 * Values are `{double,int32_t}` pairs like everywhere else. Module-level
 * functions (`random.random`, `random.seed` ...) operate on a single global
 * state, exactly as CPython's module does (it is a hidden `Random()` instance).
 */

#include "pyib_rt.h"
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <stdint.h>
#include <stdbool.h>

static uint64_t rng_state = 0x853c49e6748fea9bULL;
static bool rng_seeded = false;

static uint64_t xorshift64(void) {
    /* xorshift64* variant */
    rng_state ^= rng_state >> 12;
    rng_state ^= rng_state << 25;
    rng_state ^= rng_state >> 27;
    return rng_state * 0x2545F4914F6CDD1DULL;
}

/* A double to an int64, saturating rather than trapping.
 *
 * pyib's one number type is a double, so a bound a program writes as
 * `9223372036854775807` arrives here as 2^63 exactly -- one past what an
 * int64 holds -- and the plain cast is undefined behaviour that lands on
 * INT64_MIN in practice. `randrange(2**63 - 1)` then saw `0 >= INT64_MIN`
 * turned around and reported an *empty* range for the largest one there is.
 * Codon's `go` benchmark opens with exactly that call, once per board square.
 *
 * Saturating is the honest answer for a value the number type cannot name:
 * the bound was already inexact when it became a double, and every value the
 * clamped range yields is one the unclamped range holds too. */
static int64_t to_i64(double value) {
    /* NaN fails the first test and lands on INT64_MIN, which is as good an
     * answer as any for a bound that is not a number at all. */
    if (!(value >= -9223372036854775808.0)) return INT64_MIN;
    if (value >= 9223372036854775808.0) return INT64_MAX;
    return (int64_t)value;
}

static void ensure_seeded(void) {
    if (rng_seeded) return;
    /* No explicit seed: use time for non-determinism, but still
     * deterministic within a single run if seed() was never called. */
    uint64_t t = (uint64_t)time(NULL);
    if (t == 0) t = 0x853c49e6748fea9bULL;
    rng_state = t;
    /* Warm up */
    for (int i = 0; i < 5; i++) xorshift64();
    rng_seeded = true;
}

void pyib_random_seed(double value, int32_t tag, int32_t has_value) {
    if (!has_value || tag == PYIB_TAG_NONE) {
        rng_seeded = false;
        ensure_seeded();
        return;
    }
    if (tag == PYIB_TAG_INT) {
        int64_t v = (int64_t)value;
        rng_state = (uint64_t)v ^ 0x9e3779b97f4a7c15ULL;
        if (rng_state == 0) rng_state = 0x853c49e6748fea9bULL;
        rng_seeded = true;
        return;
    }
    if (tag == PYIB_TAG_FLOAT) {
        union { double f; uint64_t u; } conv; conv.f = value;
        rng_state = conv.u ^ 0x9e3779b97f4a7c15ULL;
        if (rng_state == 0) rng_state = 0x853c49e6748fea9bULL;
        rng_seeded = true;
        return;
    }
    if (tag == PYIB_TAG_STRING) {
        const char *s = pyib_str_buffer(value);
        int32_t len = pyib_str_length(value);
        uint64_t h = 1469598103934665603ULL;
        for (int32_t i = 0; i < len; i++) {
            h ^= (uint64_t)(unsigned char)s[i];
            h *= 1099511628211ULL;
        }
        rng_state = h;
        if (rng_state == 0) rng_state = 0x853c49e6748fea9bULL;
        rng_seeded = true;
        return;
    }
    /* Bool or other: treat as int */
    rng_state = (uint64_t)(int64_t)value ^ 0x9e3779b97f4a7c15ULL;
    if (rng_state == 0) rng_state = 0x853c49e6748fea9bULL;
    rng_seeded = true;
}

double pyib_random_random(void) {
    ensure_seeded();
    /* 53-bit precision */
    uint64_t r = xorshift64() >> 11;
    return (double)r / (double)(1ULL << 53);
}

double pyib_random_uniform(double a, double b) {
    ensure_seeded();
    double r = pyib_random_random();
    return a + r * (b - a);
}

double pyib_random_randint(double a, int32_t a_tag, double b, int32_t b_tag) {
    (void)a_tag; (void)b_tag;
    ensure_seeded();
    int64_t ai = to_i64(a);
    int64_t bi = to_i64(b);
    if (ai > bi) { int64_t tmp = ai; ai = bi; bi = tmp; }
    uint64_t range = (uint64_t)(bi - ai) + 1;
    if (range == 0) return (double)ai; /* overflow, return a */
    uint64_t r = xorshift64() % range;
    return (double)(ai + (int64_t)r);
}

double pyib_random_randrange(double start, double stop, double step, int32_t has_stop, int32_t has_step) {
    ensure_seeded();
    int64_t s, e, st;
    if (!has_stop) {
        /* one arg: range(stop) => 0..stop */
        s = 0;
        e = to_i64(start);
        st = 1;
    } else {
        s = to_i64(start);
        e = to_i64(stop);
        st = has_step ? to_i64(step) : 1;
        if (st == 0) {
            fprintf(stderr, "pyib: randrange() step must not be zero\n");
            exit(1);
        }
    }
    /* The span and the count are computed *unsigned* throughout, and that is
     * not tidiness. `randrange(2**63 - 1)` saturates `e` to INT64_MAX, so
     * `e - s + st - 1` overflowed a signed int64 one step before the division
     * would have brought it back -- undefined behaviour, which an ordinary
     * build quietly got away with and the sanitizer build caught on Codon's
     * `go`. Unsigned wraparound is defined, the span between any two int64
     * bounds fits a uint64 exactly, and the ceiling division is written
     * `q + (rem != 0)` so no intermediate can overflow either. */
    if (st > 0) {
        if (s >= e) {
            fprintf(stderr, "pyib: randrange() empty range\n");
            exit(1);
        }
        uint64_t span = (uint64_t)e - (uint64_t)s;
        uint64_t step = (uint64_t)st;
        uint64_t n = span / step + (span % step != 0);
        uint64_t r = xorshift64() % n;
        return (double)(int64_t)((uint64_t)s + r * step);
    } else {
        if (s <= e) {
            fprintf(stderr, "pyib: randrange() empty range\n");
            exit(1);
        }
        uint64_t span = (uint64_t)s - (uint64_t)e;
        /* Negating INT64_MIN overflows; negating it as a uint64 does not. */
        uint64_t step = 0u - (uint64_t)st;
        uint64_t n = span / step + (span % step != 0);
        uint64_t r = xorshift64() % n;
        return (double)(int64_t)((uint64_t)s - r * step);
    }
}

double pyib_random_choice(double seq, int32_t *out_tag) {
    ensure_seeded();
    int32_t id = pyib_list_index(seq);
    int32_t len = pyib_list_lengths[id];
    if (len == 0) {
        fprintf(stderr, "pyib: choice() on empty sequence\n");
        exit(1);
    }
    uint64_t idx = xorshift64() % (uint64_t)len;
    *out_tag = pyib_list_tag_ptrs[id][idx];
    return pyib_list_value_ptrs[id][idx];
}

void pyib_random_shuffle(double seq) {
    ensure_seeded();
    int32_t id = pyib_list_index(seq);
    int32_t len = pyib_list_lengths[id];
    if (len <= 1) return;
    double *vals = pyib_list_value_ptrs[id];
    int32_t *tags = pyib_list_tag_ptrs[id];
    for (int32_t i = len - 1; i > 0; i--) {
        uint64_t j = xorshift64() % (uint64_t)(i + 1);
        double tmp_v = vals[i]; vals[i] = vals[j]; vals[j] = tmp_v;
        int32_t tmp_t = tags[i]; tags[i] = tags[j]; tags[j] = tmp_t;
    }
}

double pyib_random_sample(double seq, int32_t k) {
    ensure_seeded();
    int32_t id = pyib_list_index(seq);
    int32_t len = pyib_list_lengths[id];
    if (k < 0 || k > len) {
        fprintf(stderr, "pyib: sample() k out of range\n");
        exit(1);
    }
    double out = pyib_list_new();
    /* copy indices, shuffle, take k */
    int32_t *indices = (int32_t *)malloc((size_t)len * sizeof(int32_t));
    if (indices == NULL) { fprintf(stderr, "pyib: out of memory in sample\n"); exit(1); }
    for (int32_t i = 0; i < len; i++) indices[i] = i;
    for (int32_t i = len - 1; i > 0; i--) {
        uint64_t j = xorshift64() % (uint64_t)(i + 1);
        int32_t tmp = indices[i]; indices[i] = indices[j]; indices[j] = tmp;
    }
    for (int32_t i = 0; i < k; i++) {
        int32_t idx = indices[i];
        pyib_list_append(out, pyib_list_value_ptrs[id][idx], pyib_list_tag_ptrs[id][idx]);
    }
    free(indices);
    return out;
}

double pyib_random_getrandbits(int32_t k) {
    ensure_seeded();
    if (k < 0 || k > 53) {
        fprintf(stderr, "pyib: getrandbits() k must be 0..53 (pyib limit)\n");
        exit(1);
    }
    if (k == 0) return 0;
    uint64_t r = xorshift64();
    if (k < 64) r &= ((1ULL << k) - 1);
    return (double)r;
}

double pyib_random_getstate(void) {
    ensure_seeded();
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, (double)(uint32_t)(rng_state & 0xffffffffu), PYIB_TAG_INT);
    pyib_list_append(tup, (double)(uint32_t)(rng_state >> 32), PYIB_TAG_INT);
    return tup;
}

void pyib_random_setstate(double lo_f, double hi_f) {
    uint64_t lo = (uint64_t)(uint32_t)(int64_t)lo_f;
    uint64_t hi = (uint64_t)(uint32_t)(int64_t)hi_f;
    rng_state = lo | (hi << 32);
    if (rng_state == 0) rng_state = 0x853c49e6748fea9bULL;
    rng_seeded = true;
}

