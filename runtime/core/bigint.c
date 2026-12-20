/* BigInt rows own immutable LibTomMath integers. GC runs at safepoints only. */
#include "pyib_rt.h"
#include "bigint.h"
#include "tommath.h"
#include <limits.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>

#ifndef PYIB_TAG_BIGINT
#define PYIB_TAG_BIGINT 35
#endif
/* Central runtime hook supplied by collect.c integration, never a safepoint. */
extern void pyib_gc_note_allocation(size_t bytes);

typedef struct {
    mp_int value;
    uint32_t generation;
    int32_t next_free;
    bool live;
    bool marked;
} BigIntRow;
static BigIntRow *rows;
static int32_t count, capacity, live_count;
static int32_t free_head = -1;
static size_t limb_bytes;

static void check(mp_err error) {
    if (error != MP_OKAY) pyib_trap_math("BigInt backend allocation or size failure");
}
static bool packed_valid(double handle) {
    return isfinite(handle) && handle >= 0.0 && handle <= 9007199254740991.0 &&
           floor(handle) == handle;
}
static BigIntRow *lookup(double handle) {
    if (!packed_valid(handle)) pyib_trap_bad_id("bigint", -1, count);
    uint32_t index = pyib_id_index_of(handle);
    if (index >= (uint32_t)count || !rows[index].live ||
        rows[index].generation != pyib_id_gen_of(handle))
        pyib_trap_bad_id("bigint", (int32_t)index, count);
    return &rows[index];
}
static double store(mp_int *value) {
    int32_t index;
    if (free_head >= 0) {
        index = free_head;
        free_head = rows[index].next_free;
    } else {
        if (count == capacity) {
            if (capacity == INT32_MAX) pyib_trap_math("BigInt row limit exceeded");
            int32_t grown = capacity == 0 ? 16 :
                            (capacity > INT32_MAX / 2 ? INT32_MAX : capacity * 2);
            if ((size_t)grown > SIZE_MAX / sizeof(*rows))
                pyib_trap_math("BigInt table too large");
            BigIntRow *p = realloc(rows, (size_t)grown * sizeof(*rows));
            if (!p) pyib_trap_math("BigInt table allocation failure");
            memset(p + capacity, 0, (size_t)(grown - capacity) * sizeof(*rows));
            rows = p;
            pyib_gc_note_allocation((size_t)(grown - capacity) * sizeof(*rows));
            capacity = grown;
        }
        index = count++;
    }
    BigIntRow *row = &rows[index];
    row->value = *value; /* Transfer, not a second mutable alias. */
    row->live = true;
    row->marked = false;
    row->next_free = -1;
    live_count++;
    size_t bytes = (size_t)value->alloc * sizeof(mp_digit);
    limb_bytes += bytes;
    pyib_gc_note_allocation(bytes);
    return pyib_id_pack((uint32_t)index, row->generation);
}
void pyib_bigint_release(double handle) {
    /* A proven dead store/region can release an already-collected row. */
    if (!packed_valid(handle)) return;
    uint32_t index = pyib_id_index_of(handle);
    if (index >= (uint32_t)count) return;
    BigIntRow *row = &rows[index];
    if (!row->live || row->generation != pyib_id_gen_of(handle)) return;
    limb_bytes -= (size_t)row->value.alloc * sizeof(mp_digit);
    mp_clear(&row->value);
    row->live = row->marked = false;
    row->generation = (row->generation + 1) & (uint32_t)PYIB_ID_GEN_MASK;
    row->next_free = free_head;
    free_head = (int32_t)index;
    live_count--;
}
void pyib_bigint_gc_begin(void) {
    for (int32_t i = 0; i < count; i++) rows[i].marked = false;
}
void pyib_bigint_gc_mark(double handle) { lookup(handle)->marked = true; }
int32_t pyib_bigint_gc_sweep(void) {
    for (int32_t i = 0; i < count; i++) {
        if (rows[i].live && !rows[i].marked)
            pyib_bigint_release(pyib_id_pack((uint32_t)i, rows[i].generation));
        rows[i].marked = false;
    }
    return live_count;
}
void pyib_bigint_shutdown(void) {
    for (int32_t i = 0; i < count; i++) if (rows[i].live) mp_clear(&rows[i].value);
    free(rows);
    rows = NULL;
    count = capacity = live_count = 0;
    free_head = -1;
    limb_bytes = 0;
}
void pyib_bigint_init(void) { pyib_bigint_shutdown(); }
int32_t pyib_bigint_live_count(void) { return live_count; }
int32_t pyib_bigint_capacity(void) { return capacity; }
size_t pyib_bigint_limb_bytes(void) { return limb_bytes; }

bool pyib_bigint_truthy(double handle) { return lookup(handle)->value.used != 0; }

/* Borrow heap operands. Inline operands include legacy sparse exact i64/f64
 * values, and are materialized as integers BEFORE arithmetic. */
static const mp_int *integer_operand(double payload, int32_t tag, mp_int *temporary) {
    if (tag == PYIB_TAG_BIGINT) return &lookup(payload)->value;
    if ((tag != PYIB_TAG_INT && tag != PYIB_TAG_BOOL) || !isfinite(payload) ||
        payload < -9223372036854775808.0 || payload >= 9223372036854775808.0 || floor(payload) != payload ||
        (tag == PYIB_TAG_BOOL && payload != 0.0 && payload != 1.0))
        pyib_trap_math("BigInt arithmetic requires exact integer operands");
    check(mp_init(temporary));
    mp_set_u64(temporary, (uint64_t)fabs(payload));
    if (payload < 0.0 && temporary->used) temporary->sign = MP_NEG;
    return temporary;
}
static int32_t integer_float_compare(const mp_int *integer, double real) {
    if (isnan(real)) return 2;
    if (isinf(real)) return real > 0 ? -1 : 1;
    mp_int truncated;
    check(mp_init(&truncated));
    /* Decode the finite IEEE significand/exponent into an integer exactly.
     * Never cast the BigInt to double: that loses odd integers above 2^53. */
    check(mp_set_double(&truncated, real));
    int32_t result = (int32_t)mp_cmp(integer, &truncated);
    mp_clear(&truncated);
    if (result == 0 && trunc(real) != real) result = real > 0 ? -1 : 1;
    return result;
}
int32_t pyib_bigint_compare(double lhs, int32_t lhs_tag,
                           double rhs, int32_t rhs_tag) {
    if (lhs_tag == PYIB_TAG_FLOAT && rhs_tag == PYIB_TAG_FLOAT)
        return isnan(lhs) || isnan(rhs) ? 2 : (lhs > rhs) - (lhs < rhs);
    mp_int left_tmp, right_tmp;
    if (lhs_tag == PYIB_TAG_FLOAT) {
        const mp_int *right = integer_operand(rhs, rhs_tag, &right_tmp);
        int32_t result = integer_float_compare(right, lhs);
        if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
        return result == 2 ? 2 : -result;
    }
    const mp_int *left = integer_operand(lhs, lhs_tag, &left_tmp);
    int32_t result;
    if (rhs_tag == PYIB_TAG_FLOAT) result = integer_float_compare(left, rhs);
    else {
        const mp_int *right = integer_operand(rhs, rhs_tag, &right_tmp);
        result = (int32_t)mp_cmp(left, right);
        if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
    }
    if (lhs_tag != PYIB_TAG_BIGINT) mp_clear(&left_tmp);
    return result;
}

int32_t pyib_bigint_hash(double handle) {
    const mp_int *value = &lookup(handle)->value;
    double real = mp_get_double(value);
    /* The existing runtime hashes floats by their bits. Reuse it only when
     * this integer is EXACTLY the same value as that finite float. */
    if (isfinite(real) && integer_float_compare(value, real) == 0)
        return (int32_t)pyib_hash_double(real);
    uint64_t hash = value->sign == MP_NEG ? UINT64_C(0x9e3779b97f4a7c15) : 0;
    for (int i = 0; i < value->used; i++) {
        hash ^= (uint64_t)value->dp[i];
        hash *= UINT64_C(0x100000001b3);
        hash ^= hash >> 29;
    }
    return (int32_t)pyib_hash_mix32(hash);
}

static double finish_integer(mp_int *value, int32_t *out_tag) {
    /* 2^53-1 is the canonical small-integer bound, not INT64_MAX. */
    if (mp_count_bits(value) <= 53) {
        double result = (double)mp_get_mag_u64(value);
        if (value->sign == MP_NEG) result = -result;
        mp_clear(value);
        *out_tag = PYIB_TAG_INT;
        return result;
    }
    *out_tag = PYIB_TAG_BIGINT;
    return store(value);
}
/* Compute and floor-adjust both temporaries before storing either output:
 * store() can move the row table containing borrowed operands. */
static void floor_pair(const mp_int *left, const mp_int *right,
                       mp_int *quotient, mp_int *remainder) {
    if (right->used == 0) pyib_trap_math("division by zero");
    check(mp_init_multi(quotient, remainder, NULL));
    check(mp_div(left, right, quotient, remainder));
    if (remainder->used && remainder->sign != right->sign) {
        check(mp_sub_d(quotient, 1, quotient));
        check(mp_add(remainder, right, remainder));
    }
}

/* Two's-complement infinite sign-extended bitwise op (7=&, 8=|, 9=^). */
static void bigint_bitwise(const mp_int *left, const mp_int *right, int32_t op, mp_int *out) {
    int n = left->used > right->used ? left->used : right->used;
    check(mp_init_size(out, n + 1));
    int left_neg = left->sign == MP_NEG && left->used > 0;
    int right_neg = right->sign == MP_NEG && right->used > 0;
    mp_digit left_ext = left_neg ? MP_MASK : 0;
    mp_digit right_ext = right_neg ? MP_MASK : 0;
    mp_digit res_ext = (op == 7) ? (left_ext & right_ext)
                     : (op == 8) ? (left_ext | right_ext)
                                 : (left_ext ^ right_ext);
    /* Track borrow for (|x| - 1) on negative operands, and carry for (~r + 1)
     * when the result itself is negative. */
    mp_digit borrow_l = left_neg ? 1 : 0;
    mp_digit borrow_r = right_neg ? 1 : 0;
    mp_digit carry_out = res_ext ? 1 : 0;
    for (int i = 0; i < n; i++) {
        mp_digit dl = i < left->used ? left->dp[i] : 0;
        if (left_neg) {
            if (dl >= borrow_l) {
                dl = (dl - borrow_l) & MP_MASK;
                borrow_l = 0;
            } else {
                dl = MP_MASK;
                borrow_l = 1;
            }
            dl = (~dl) & MP_MASK;
        }
        mp_digit dr = i < right->used ? right->dp[i] : 0;
        if (right_neg) {
            if (dr >= borrow_r) {
                dr = (dr - borrow_r) & MP_MASK;
                borrow_r = 0;
            } else {
                dr = MP_MASK;
                borrow_r = 1;
            }
            dr = (~dr) & MP_MASK;
        }
        mp_digit tc = (op == 7) ? (dl & dr) : (op == 8) ? (dl | dr) : (dl ^ dr);
        if (res_ext) {
            mp_digit inv = (~tc) & MP_MASK;
            mp_digit sum = inv + carry_out;
            out->dp[i] = sum & MP_MASK;
            carry_out = sum >> MP_DIGIT_BIT;
        } else {
            out->dp[i] = tc;
        }
    }
    out->used = n;
    if (res_ext) {
        if (carry_out) {
            out->dp[out->used++] = carry_out;
        }
        out->sign = MP_NEG;
    } else {
        out->sign = MP_ZPOS;
    }
    mp_clamp(out);
}

double pyib_int_binary(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag,
                       int32_t op, int32_t *out_tag) {
    if (!out_tag || op < 0 || op > 9) pyib_trap_math("unsupported BigInt operation");
    mp_int left_tmp, right_tmp, result;
    const mp_int *left = integer_operand(lhs, lhs_tag, &left_tmp);
    const mp_int *right = integer_operand(rhs, rhs_tag, &right_tmp);
    if (op >= 7) {
        bigint_bitwise(left, right, op, &result);
    } else if (op == 5 || op == 6) {
        if (right->sign == MP_NEG && right->used > 0)
            pyib_trap_math("negative shift count");
        check(mp_init(&result));
        if (op == 5) {
            if (left->used != 0) {
                if (mp_count_bits(right) > 27)
                    pyib_trap_math("shift count too large");
                uint64_t shift = mp_get_mag_u64(right);
                if (shift > 100000000ULL) pyib_trap_math("shift count too large");
                check(mp_mul_2d(left, (int)shift, &result));
            }
        } else {
            int bits = mp_count_bits(left);
            if (mp_count_bits(right) > 30 || mp_get_mag_u64(right) >= (uint64_t)bits) {
                if (left->sign == MP_NEG && left->used > 0) {
                    mp_set_u64(&result, 1);
                    result.sign = MP_NEG;
                }
            } else {
                int shift = (int)mp_get_mag_u64(right);
                mp_int rem;
                check(mp_init(&rem));
                check(mp_div_2d(left, shift, &result, &rem));
                if (left->sign == MP_NEG && rem.used > 0) {
                    check(mp_sub_d(&result, 1, &result));
                }
                mp_clear(&rem);
            }
        }
    } else if (op >= 3) {
        mp_int unused;
        floor_pair(left, right, op == 3 ? &result : &unused,
                   op == 3 ? &unused : &result);
        mp_clear(&unused); /* Never allocate a row for the unused result. */
    } else {
        check(mp_init(&result));
        check(op == 0 ? mp_add(left, right, &result) :
              op == 1 ? mp_sub(left, right, &result) : mp_mul(left, right, &result));
    }
    if (lhs_tag != PYIB_TAG_BIGINT) mp_clear(&left_tmp);
    if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
    return finish_integer(&result, out_tag);
}

double pyib_bigint_invert(double value, int32_t tag, int32_t *out_tag) {
    if (!out_tag) pyib_trap_math("invalid BigInt invert output");
    mp_int tmp, result;
    const mp_int *operand = integer_operand(value, tag, &tmp);
    check(mp_init_copy(&result, operand));
    if (tag != PYIB_TAG_BIGINT) mp_clear(&tmp);
    if (result.used > 0) result.sign = (result.sign == MP_NEG) ? MP_ZPOS : MP_NEG;
    check(mp_sub_d(&result, 1, &result));
    return finish_integer(&result, out_tag);
}

double pyib_bigint_abs(double value, int32_t tag, int32_t *out_tag) {
    if (!out_tag) pyib_trap_math("invalid BigInt abs output");
    mp_int tmp, result;
    const mp_int *operand = integer_operand(value, tag, &tmp);
    check(mp_init_copy(&result, operand));
    if (tag != PYIB_TAG_BIGINT) mp_clear(&tmp);
    result.sign = MP_ZPOS;
    return finish_integer(&result, out_tag);
}

double pyib_bigint_to_double(double value, int32_t tag) {
    if (tag != PYIB_TAG_BIGINT) return value;
    double d = mp_get_double(&lookup(value)->value);
    if (!isfinite(d)) pyib_trap_math("int too large to convert to float");
    return d;
}

double pyib_bigint_from_double(double value, int32_t *out_tag) {
    if (!out_tag || !isfinite(value))
        pyib_trap_math("cannot convert non-finite float to integer");
    mp_int result;
    check(mp_init(&result));
    check(mp_set_double(&result, trunc(value)));
    return finish_integer(&result, out_tag);
}

double pyib_int_truediv(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag) {
    if (lhs_tag != PYIB_TAG_BIGINT && rhs_tag != PYIB_TAG_BIGINT) {
        return lhs / rhs;
    }
    if (lhs_tag == PYIB_TAG_FLOAT || rhs_tag == PYIB_TAG_FLOAT) {
        double a = pyib_bigint_to_double(lhs, lhs_tag);
        double b = pyib_bigint_to_double(rhs, rhs_tag);
        if (b == 0.0) pyib_trap_math("float division by zero");
        return a / b;
    }
    mp_int left_tmp, right_tmp;
    const mp_int *left = integer_operand(lhs, lhs_tag, &left_tmp);
    const mp_int *right = integer_operand(rhs, rhs_tag, &right_tmp);
    if (right->used == 0) {
        if (lhs_tag != PYIB_TAG_BIGINT) mp_clear(&left_tmp);
        if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
        pyib_trap_math("division by zero");
    }
    if (left->used == 0) {
        bool neg = right->sign == MP_NEG;
        if (lhs_tag != PYIB_TAG_BIGINT) mp_clear(&left_tmp);
        if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
        return neg ? -0.0 : 0.0;
    }
    bool neg = (left->sign != right->sign);
    int a_bits = mp_count_bits(left);
    int b_bits = mp_count_bits(right);
    if (a_bits <= 53 && b_bits <= 53) {
        double a = (double)mp_get_mag_u64(left);
        double b = (double)mp_get_mag_u64(right);
        if (lhs_tag != PYIB_TAG_BIGINT) mp_clear(&left_tmp);
        if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
        double r = a / b;
        return neg ? -r : r;
    }
    /* Scale so quotient has 55-56 bits, divide, round half-to-even, ldexp. */
    int shift = (a_bits - b_bits) - 55;
    mp_int num, den, q, rem;
    check(mp_init_multi(&num, &den, &q, &rem, NULL));
    check(mp_copy(left, &num));
    check(mp_copy(right, &den));
    num.sign = MP_ZPOS;
    den.sign = MP_ZPOS;
    if (lhs_tag != PYIB_TAG_BIGINT) mp_clear(&left_tmp);
    if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
    if (shift < 0) {
        check(mp_mul_2d(&num, -shift, &num));
    } else if (shift > 0) {
        check(mp_mul_2d(&den, shift, &den));
    }
    check(mp_div(&num, &den, &q, &rem));
    uint64_t qv = mp_get_mag_u64(&q);
    /* Sticky bit: if remainder is nonzero, set LSB if quotient has > 54 bits
     * or do exact half-to-even rounding via 2*rem vs den. */
    int qbits = mp_count_bits(&q);
    int extra = qbits > 53 ? qbits - 53 : 0;
    if (extra > 0) {
        uint64_t mask = (UINT64_C(1) << extra) - 1;
        uint64_t low = qv & mask;
        uint64_t half = UINT64_C(1) << (extra - 1);
        qv >>= extra;
        shift += extra;
        if (low > half || (low == half && (rem.used > 0 || (qv & 1)))) {
            qv++;
        }
    } else if (rem.used > 0) {
        mp_int twice_rem;
        check(mp_init(&twice_rem));
        check(mp_mul_2(&rem, &twice_rem));
        mp_ord c = mp_cmp(&twice_rem, &den);
        mp_clear(&twice_rem);
        if (c == MP_GT || (c == MP_EQ && (qv & 1))) qv++;
    }
    mp_clear_multi(&num, &den, &q, &rem, NULL);
    double result = ldexp((double)qv, shift);
    if (!isfinite(result)) pyib_trap_math("integer division result too large for a float");
    return neg ? -result : result;
}

double pyib_bigint_pow(double a, int32_t a_tag, double b, int32_t b_tag,
                       int32_t *out_tag) {
    if (!out_tag) pyib_trap_math("invalid pow output");
    bool a_int = a_tag == PYIB_TAG_INT || a_tag == PYIB_TAG_BOOL || a_tag == PYIB_TAG_BIGINT;
    bool b_int = b_tag == PYIB_TAG_INT || b_tag == PYIB_TAG_BOOL || b_tag == PYIB_TAG_BIGINT;
    if (a_int && b_int) {
        mp_int a_tmp, b_tmp;
        const mp_int *base = integer_operand(a, a_tag, &a_tmp);
        const mp_int *exp = integer_operand(b, b_tag, &b_tmp);
        if (exp->sign == MP_ZPOS || exp->used == 0) {
            mp_int result;
            check(mp_init(&result));
            if (exp->used == 0) {
                mp_set_u64(&result, 1);
            } else if (base->used == 0) {
                mp_zero(&result);
            } else if (base->used == 1 && base->dp[0] == 1) {
                mp_set_u64(&result, 1);
                if (base->sign == MP_NEG && (exp->dp[0] & 1)) result.sign = MP_NEG;
            } else {
                if (mp_count_bits(exp) > 30) {
                    if (a_tag != PYIB_TAG_BIGINT) mp_clear(&a_tmp);
                    if (b_tag != PYIB_TAG_BIGINT) mp_clear(&b_tmp);
                    mp_clear(&result);
                    pyib_trap_math("exponent too large");
                }
                uint64_t e = mp_get_mag_u64(exp);
                mp_int cur;
                check(mp_init_copy(&cur, base));
                mp_set_u64(&result, 1);
                while (e > 0) {
                    if (e & 1) check(mp_mul(&result, &cur, &result));
                    e >>= 1;
                    if (e > 0) check(mp_mul(&cur, &cur, &cur));
                }
                mp_clear(&cur);
            }
            if (a_tag != PYIB_TAG_BIGINT) mp_clear(&a_tmp);
            if (b_tag != PYIB_TAG_BIGINT) mp_clear(&b_tmp);
            return finish_integer(&result, out_tag);
        }
        if (a_tag != PYIB_TAG_BIGINT) mp_clear(&a_tmp);
        if (b_tag != PYIB_TAG_BIGINT) mp_clear(&b_tmp);
    }
    double da = pyib_bigint_to_double(a, a_tag);
    double db = pyib_bigint_to_double(b, b_tag);
    *out_tag = PYIB_TAG_FLOAT;
    if (da == 0.0 && db < 0.0) pyib_trap_math("zero to a negative power");
    if (da < 0.0 && db != floor(db))
        pyib_trap_math("pow() of a negative base to a fractional exponent is a complex number, which pyib does not have");
    return pow(da, db);
}

/* Extended Euclidean modular inverse: returns true if inv = a^-1 mod m (m > 0). */
static bool mp_mod_inverse(const mp_int *a, const mp_int *m, mp_int *out) {
    mp_int r0, r1, t0, t1, q, r, prod, next_t;
    check(mp_init_multi(&r0, &r1, &t0, &t1, &q, &r, &prod, &next_t, NULL));
    check(mp_copy(m, &r0));
    floor_pair(a, m, &q, &r1);
    mp_zero(&t0);
    mp_set_u64(&t1, 1);
    while (r1.used > 0) {
        check(mp_div(&r0, &r1, &q, &r));
        check(mp_copy(&r1, &r0));
        check(mp_copy(&r, &r1));
        check(mp_mul(&q, &t1, &prod));
        check(mp_sub(&t0, &prod, &next_t));
        check(mp_copy(&t1, &t0));
        check(mp_copy(&next_t, &t1));
    }
    bool ok = (r0.sign == MP_ZPOS && r0.used == 1 && r0.dp[0] == 1);
    if (ok) {
        if (t0.sign == MP_NEG && t0.used > 0) check(mp_add(&t0, m, &t0));
        check(mp_copy(&t0, out));
    }
    mp_clear_multi(&r0, &r1, &t0, &t1, &q, &r, &prod, &next_t, NULL);
    return ok;
}

double pyib_bigint_powmod(double a, int32_t a_tag, double b, int32_t b_tag,
                          double m, int32_t m_tag, int32_t *out_tag,
                          int32_t *status, double *message) {
    *status = 0;
    *out_tag = PYIB_TAG_INT;
    bool a_int = a_tag == PYIB_TAG_INT || a_tag == PYIB_TAG_BOOL || a_tag == PYIB_TAG_BIGINT;
    bool b_int = b_tag == PYIB_TAG_INT || b_tag == PYIB_TAG_BOOL || b_tag == PYIB_TAG_BIGINT;
    bool m_int = m_tag == PYIB_TAG_INT || m_tag == PYIB_TAG_BOOL || m_tag == PYIB_TAG_BIGINT;
    if (!a_int || !b_int || !m_int) {
        const char *msg = "pow() 3rd argument not allowed unless all arguments are integers";
        *status = -2;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return 0.0;
    }
    mp_int a_tmp, b_tmp, m_tmp;
    const mp_int *base_in = integer_operand(a, a_tag, &a_tmp);
    const mp_int *exp_in = integer_operand(b, b_tag, &b_tmp);
    const mp_int *mod_in = integer_operand(m, m_tag, &m_tmp);
    if (mod_in->used == 0) {
        if (a_tag != PYIB_TAG_BIGINT) mp_clear(&a_tmp);
        if (b_tag != PYIB_TAG_BIGINT) mp_clear(&b_tmp);
        if (m_tag != PYIB_TAG_BIGINT) mp_clear(&m_tmp);
        const char *msg = "pow() 3rd argument cannot be 0";
        *status = -1;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return 0.0;
    }
    bool neg_mod = mod_in->sign == MP_NEG;
    mp_int mod, cur, exp, result, q, tmp;
    check(mp_init_multi(&mod, &cur, &exp, &result, &q, &tmp, NULL));
    check(mp_copy(mod_in, &mod));
    mod.sign = MP_ZPOS;
    check(mp_copy(exp_in, &exp));
    bool neg_exp = exp.sign == MP_NEG && exp.used > 0;
    if (neg_exp) {
        exp.sign = MP_ZPOS;
        if (!mp_mod_inverse(base_in, &mod, &cur)) {
            mp_clear_multi(&mod, &cur, &exp, &result, &q, &tmp, NULL);
            if (a_tag != PYIB_TAG_BIGINT) mp_clear(&a_tmp);
            if (b_tag != PYIB_TAG_BIGINT) mp_clear(&b_tmp);
            if (m_tag != PYIB_TAG_BIGINT) mp_clear(&m_tmp);
            const char *msg = "base is not invertible for the given modulus";
            *status = -1;
            *message = pyib_str_new(msg, (int32_t)strlen(msg));
            return 0.0;
        }
    } else {
        floor_pair(base_in, &mod, &q, &cur);
    }
    if (a_tag != PYIB_TAG_BIGINT) mp_clear(&a_tmp);
    if (b_tag != PYIB_TAG_BIGINT) mp_clear(&b_tmp);
    if (m_tag != PYIB_TAG_BIGINT) mp_clear(&m_tmp);
    if (mod.used == 1 && mod.dp[0] == 1) {
        mp_zero(&result);
    } else {
        mp_set_u64(&result, 1);
        int bits = mp_count_bits(&exp);
        for (int i = 0; i < bits; i++) {
            int limb = i / MP_DIGIT_BIT;
            int bit = i % MP_DIGIT_BIT;
            if ((exp.dp[limb] >> bit) & 1) {
                check(mp_mul(&result, &cur, &tmp));
                check(mp_div(&tmp, &mod, &q, &result));
            }
            if (i + 1 < bits) {
                check(mp_mul(&cur, &cur, &tmp));
                check(mp_div(&tmp, &mod, &q, &cur));
            }
        }
        if (neg_mod && result.used > 0) {
            check(mp_sub(&result, &mod, &result));
        }
    }
    mp_clear_multi(&mod, &cur, &exp, &q, &tmp, NULL);
    return finish_integer(&result, out_tag);
}

double pyib_bigint_hex(double handle) {
    const mp_int *value = &lookup(handle)->value;
    int bits = mp_count_bits(value);
    size_t size = (size_t)(bits / 4) + 8;
    char *buffer = malloc(size);
    if (!buffer) pyib_trap_math("BigInt hex allocation failure");
    size_t written = 0;
    check(mp_to_radix(value, buffer, size, &written, 16));
    /* written includes trailing NUL. Lowercase and insert "0x" after optional '-'. */
    size_t len = written > 0 ? written - 1 : 0;
    char *out = malloc(len + 3);
    if (!out) { free(buffer); pyib_trap_math("BigInt hex allocation failure"); }
    size_t pos = 0, src = 0;
    if (len > 0 && buffer[0] == '-') { out[pos++] = '-'; src = 1; }
    out[pos++] = '0';
    out[pos++] = 'x';
    for (; src < len; src++) {
        char c = buffer[src];
        if (c >= 'A' && c <= 'F') c = (char)(c - 'A' + 'a');
        out[pos++] = c;
    }
    double result = pyib_str_new(out, (int32_t)pos);
    free(out);
    free(buffer);
    return result;
}

double pyib_bigint_parse_int(double str_id, int32_t base, int32_t *out_tag,
                             int32_t *out_ok) {
    *out_tag = PYIB_TAG_INT;
    *out_ok = 0;
    if (base != 0 && (base < 2 || base > 36)) {
        *out_ok = -1;
        return 0.0;
    }
    const char *raw = pyib_str_buffer(str_id);
    int32_t n = pyib_str_length(str_id);
    int32_t lo = 0, hi = n;
    while (lo < hi && (raw[lo] == ' ' || raw[lo] == '\t' || raw[lo] == '\n' ||
                       raw[lo] == '\r' || raw[lo] == '\v' || raw[lo] == '\f')) lo++;
    while (hi > lo && (raw[hi - 1] == ' ' || raw[hi - 1] == '\t' || raw[hi - 1] == '\n' ||
                       raw[hi - 1] == '\r' || raw[hi - 1] == '\v' || raw[hi - 1] == '\f')) hi--;
    if (lo == hi) return 0.0;
    bool neg = false;
    if (raw[lo] == '+' || raw[lo] == '-') {
        neg = (raw[lo] == '-');
        lo++;
    }
    if (lo == hi) return 0.0;
    int32_t radix = base;
    if (radix == 0) {
        if (raw[lo] == '0' && lo + 1 < hi && (raw[lo + 1] == 'x' || raw[lo + 1] == 'X')) {
            radix = 16; lo += 2;
        } else if (raw[lo] == '0' && lo + 1 < hi && (raw[lo + 1] == 'o' || raw[lo + 1] == 'O')) {
            radix = 8; lo += 2;
        } else if (raw[lo] == '0' && lo + 1 < hi && (raw[lo + 1] == 'b' || raw[lo + 1] == 'B')) {
            radix = 2; lo += 2;
        } else {
            radix = 10;
            /* Base 0 forbids leading zeros on nonzero decimal literals (e.g. "010"). */
            if (raw[lo] == '0') {
                for (int32_t k = lo; k < hi; k++) {
                    if (raw[k] != '0' && raw[k] != '_') return 0.0;
                }
            }
        }
    } else if ((radix == 16 && lo + 1 < hi && raw[lo] == '0' && (raw[lo + 1] == 'x' || raw[lo + 1] == 'X')) ||
               (radix == 8 && lo + 1 < hi && raw[lo] == '0' && (raw[lo + 1] == 'o' || raw[lo + 1] == 'O')) ||
               (radix == 2 && lo + 1 < hi && raw[lo] == '0' && (raw[lo + 1] == 'b' || raw[lo + 1] == 'B'))) {
        lo += 2;
    }
    /* Optional single underscore after prefix is allowed in Python (0x_ff). */
    if (lo < hi && raw[lo] == '_' && radix != 10 && lo >= 2 &&
        (raw[lo - 1] == 'x' || raw[lo - 1] == 'X' || raw[lo - 1] == 'o' ||
         raw[lo - 1] == 'O' || raw[lo - 1] == 'b' || raw[lo - 1] == 'B')) {
        lo++;
    }
    if (lo == hi) return 0.0;
    char *digits = malloc((size_t)(hi - lo) + 2);
    if (!digits) pyib_trap_math("BigInt parse allocation failure");
    int32_t out_len = 0;
    bool prev_underscore = false;
    for (int32_t i = lo; i < hi; i++) {
        char c = raw[i];
        if (c == '_') {
            if (out_len == 0 || prev_underscore || i + 1 == hi) {
                free(digits);
                return 0.0;
            }
            prev_underscore = true;
            continue;
        }
        prev_underscore = false;
        int d = -1;
        if (c >= '0' && c <= '9') d = c - '0';
        else if (c >= 'a' && c <= 'z') d = 10 + (c - 'a');
        else if (c >= 'A' && c <= 'Z') d = 10 + (c - 'A');
        if (d < 0 || d >= radix) {
            free(digits);
            return 0.0;
        }
        digits[out_len++] = c;
    }
    if (out_len == 0) { free(digits); return 0.0; }
    digits[out_len] = '\0';
    mp_int value;
    check(mp_init(&value));
    mp_err err = mp_read_radix(&value, digits, (int)radix);
    free(digits);
    if (err != MP_OKAY) {
        mp_clear(&value);
        return 0.0;
    }
    if (neg && value.used > 0) value.sign = MP_NEG;
    *out_ok = 1;
    return finish_integer(&value, out_tag);
}

double pyib_int_divmod(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag,
                       int32_t *out_q_tag, double *out_remainder, int32_t *out_r_tag) {
    if (!out_q_tag || !out_remainder || !out_r_tag)
        pyib_trap_math("invalid integer divmod outputs");
    mp_int left_tmp, right_tmp, quotient, remainder;
    const mp_int *left = integer_operand(lhs, lhs_tag, &left_tmp);
    const mp_int *right = integer_operand(rhs, rhs_tag, &right_tmp);
    floor_pair(left, right, &quotient, &remainder);
    if (lhs_tag != PYIB_TAG_BIGINT) mp_clear(&left_tmp);
    if (rhs_tag != PYIB_TAG_BIGINT) mp_clear(&right_tmp);
    /* No borrowed operand dereferences after the first finish/store. */
    double result = finish_integer(&quotient, out_q_tag);
    *out_remainder = finish_integer(&remainder, out_r_tag);
    return result;
}

double pyib_bigint_from_decimal(const char *text, int32_t length) {
    if (!text || length <= 0 || length == INT32_MAX)
        pyib_trap_math("invalid BigInt decimal");
    int32_t start = text[0] == '-' || text[0] == '+' ? 1 : 0;
    if (start == length) pyib_trap_math("invalid BigInt decimal");
    for (int32_t i = start; i < length; i++)
        if (text[i] < '0' || text[i] > '9') pyib_trap_math("invalid BigInt decimal");
    /* Upstream parser is NUL-terminated; never read beyond the supplied span. */
    char *buffer = malloc((size_t)length + 1);
    if (!buffer) pyib_trap_math("BigInt decimal allocation failure");
    memcpy(buffer, text, (size_t)length);
    buffer[length] = 0;
    mp_int value;
    check(mp_init(&value));
    check(mp_read_radix(&value, buffer + (text[0] == '+'), 10));
    free(buffer);
    return store(&value);
}

double pyib_bigint_to_string(double handle) {
    const mp_int *value = &lookup(handle)->value;
    /* Decimal digits <= binary digits; two extra for sign/NUL, one for zero. */
    int bits = mp_count_bits(value);
    if (bits > INT32_MAX - 3) pyib_trap_math("BigInt decimal too large");
    size_t size = (size_t)bits + 3;
    char *buffer = malloc(size);
    if (!buffer) pyib_trap_math("BigInt formatting allocation failure");
    size_t written;
    check(mp_to_radix(value, buffer, size, &written, 10));
    double result = pyib_str_new(buffer, (int32_t)(written - 1));
    free(buffer);
    return result;
}
