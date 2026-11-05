/* BigInt rows own immutable LibTomMath integers. GC runs at safepoints only. */
#include "pyib_rt.h"
#include "bigint.h"
#include "tommath.h"
#include <limits.h>
#include <math.h>
#include <stdlib.h>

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
    if (right->used == 0) pyib_trap_math("integer division or modulo by zero");
    check(mp_init_multi(quotient, remainder, NULL));
    check(mp_div(left, right, quotient, remainder));
    if (remainder->used && remainder->sign != right->sign) {
        check(mp_sub_d(quotient, 1, quotient));
        check(mp_add(remainder, right, remainder));
    }
}

double pyib_int_binary(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag,
                       int32_t op, int32_t *out_tag) {
    if (!out_tag || op < 0 || op > 4) pyib_trap_math("unsupported BigInt operation");
    mp_int left_tmp, right_tmp, result;
    const mp_int *left = integer_operand(lhs, lhs_tag, &left_tmp);
    const mp_int *right = integer_operand(rhs, rhs_tag, &right_tmp);
    if (op >= 3) {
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
