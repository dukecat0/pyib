/* Elementwise binary/unary NumPy kernels, broadcasting loops and ufunc entrypoints. */
#include "arrays_internal.h"

static int32_t array_binop_at(int32_t left, int32_t right, int32_t op);
static int32_t array_unary_at(int32_t id, int32_t op);

static bool op_is_comparison(int32_t op) { return op >= PYIB_OP_EQ && op <= PYIB_OP_GE; }

/* `np.maximum`/`np.minimum` on floats: NumPy's scalar rule, `(a >= b ||
 * isnan(a)) ? a : b`, so a NaN in either operand propagates. Two zeros of
 * either sign give the second: that is what NumPy's SIMD loops (`maxpd`-style)
 * answer on x86, where its scalar rule would give the first; the sign of a
 * zero result is the one place NumPy itself depends on the loop taken. No floating-point ordering compare
 * appears: LLVM assumes FP exceptions are unobservable and folded a masked
 * `>=` back onto the NaN lanes, where a vector compare signals FE_INVALID --
 * and NumPy warns about nothing here. The order is taken from the bits
 * instead (sign-magnitude mapped onto two's complement), with the two zeros
 * made equal by a quiet `==`. */
static inline int64_t order_bits_f64(double v) {
    int64_t i;
    memcpy(&i, &v, sizeof i);
    return i < 0 ? INT64_MIN - i : i;
}
static inline int32_t order_bits_f32(float v) {
    int32_t i;
    memcpy(&i, &v, sizeof i);
    return i < 0 ? INT32_MIN - i : i;
}
#define PYIB_MINMAX(TYPE, NAME, BITS, CMP) \
static inline TYPE NAME(TYPE a, TYPE b) { \
    if (isnan(a)) return a; \
    if (isnan(b)) return b; \
    if (a == 0 && b == 0) return b; \
    return BITS(a) CMP BITS(b) ? a : b; \
}
PYIB_MINMAX(double, fmax_numpy, order_bits_f64, >=)
PYIB_MINMAX(double, fmin_numpy, order_bits_f64, <=)
PYIB_MINMAX(float, fmaxf_numpy, order_bits_f32, >=)
PYIB_MINMAX(float, fminf_numpy, order_bits_f32, <=)
#undef PYIB_MINMAX

/* Bool arithmetic that stays bool: `+` and `maximum` are or, `*` and
 * `minimum` are and. */
static bool bool_binop(int32_t op, bool x, bool y) {
    if (op == PYIB_OP_XOR) return x != y;
    return op == PYIB_OP_ADD || op == PYIB_OP_MAXIMUM || op == PYIB_OP_OR ? (x || y) : (x && y);
}

static bool op_is_bitwise(int32_t op) { return op >= PYIB_OP_AND && op <= PYIB_OP_XOR; }

/* Python's floor division, which is numpy's: toward negative infinity, not
 * toward zero as C's `/` truncates. */
static int64_t floor_div_i64(int64_t a, int64_t b) {
    if (b == 0) {
        array_fail("integer division or modulo by zero");
    }
    if (a == INT64_MIN && b == -1) array_fail("numpy: integer division overflow warning is not supported");
    int64_t quotient = a / b;
    if ((a % b != 0) && ((a < 0) != (b < 0))) {
        quotient--;
    }
    return quotient;
}

/* Floating floor division follows the remainder, rather than flooring an
 * already-rounded quotient (1.0 // 0.1 is 9.0 in NumPy). */
#define DEFINE_REAL_FLOOR_DIV(NAME, TYPE, MOD, FLOOR, COPYSIGN) \
static TYPE NAME(TYPE a, TYPE b) { \
    if (b == 0) return a / b; \
    TYPE remainder = MOD(a, b); \
    TYPE divided = (a - remainder) / b; \
    if (remainder != 0 && ((b < 0) != (remainder < 0))) divided -= 1; \
    if (divided == 0) return COPYSIGN((TYPE)0, a / b); \
    TYPE result = FLOOR(divided); \
    if (divided - result > (TYPE)0.5) result += 1; \
    return result; \
}
DEFINE_REAL_FLOOR_DIV(floor_div_f64, double, fmod, floor, copysign)
DEFINE_REAL_FLOOR_DIV(floor_div_f16, float, fmodf, floorf, copysignf)
#undef DEFINE_REAL_FLOOR_DIV

/* NumPy's remainder (`npy_divmod`'s modulus), which is Python's: fmod, moved
 * onto the divisor's side when the signs differ, and a zero result carrying
 * the divisor's sign. A zero divisor gives fmod's NaN. */
#define DEFINE_REAL_MOD(NAME, TYPE, MOD, COPYSIGN) \
static TYPE NAME(TYPE a, TYPE b) { \
    TYPE remainder = MOD(a, b); \
    if (b == 0) return remainder; \
    if (remainder != 0) { \
        if ((b < 0) != (remainder < 0)) remainder += b; \
    } else { \
        remainder = COPYSIGN((TYPE)0, b); \
    } \
    return remainder; \
}
DEFINE_REAL_MOD(mod_f64, double, fmod, copysign)
DEFINE_REAL_MOD(mod_f16, float, fmodf, copysignf)
#undef DEFINE_REAL_MOD

static int64_t mod_i64(int64_t a, int64_t b) {
    if (b == 0) array_fail("integer division or modulo by zero");
    if (b == -1) return 0;
    int64_t remainder = a % b;
    if (remainder != 0 && ((remainder < 0) != (b < 0))) remainder += b;
    return remainder;
}

static double apply_f64(int32_t op, double a, double b) {
    switch (op) {
    case PYIB_OP_ADD:
        return a + b;
    case PYIB_OP_SUB:
        return a - b;
    case PYIB_OP_MUL:
        return a * b;
    case PYIB_OP_TRUEDIV:
        return a / b;
    case PYIB_OP_FLOORDIV:
        return floor_div_f64(a, b);
    case PYIB_OP_MOD:
        return mod_f64(a, b);
    case PYIB_OP_POW:
        return pow(a, b);
    case PYIB_OP_MAXIMUM:
        return fmax_numpy(a, b);
    case PYIB_OP_MINIMUM:
        return fmin_numpy(a, b);
    default:
        array_fail("array: unknown elementwise operator");
        return 0.0;
    }
}

static float apply_f16(int32_t op, float a, float b) {
    switch (op) {
    case PYIB_OP_ADD:
        return a + b;
    case PYIB_OP_SUB:
        return a - b;
    case PYIB_OP_MUL:
        return a * b;
    case PYIB_OP_TRUEDIV:
        return a / b;
    case PYIB_OP_FLOORDIV:
        return floor_div_f16(a, b);
    case PYIB_OP_MOD:
        return mod_f16(a, b);
    case PYIB_OP_POW:
        return powf(a, b);
    case PYIB_OP_MAXIMUM:
        return fmaxf_numpy(a, b);
    case PYIB_OP_MINIMUM:
        return fminf_numpy(a, b);
    default:
        array_fail("array: unknown elementwise operator");
        return 0.0;
    }
}

static int64_t apply_i64(int32_t op, int64_t a, int64_t b) {
    switch (op) {
    case PYIB_OP_ADD:
        return (int64_t)((uint64_t)a + (uint64_t)b); /* wraps, as numpy's int64 does */
    case PYIB_OP_SUB:
        return (int64_t)((uint64_t)a - (uint64_t)b);
    case PYIB_OP_MUL:
        return (int64_t)((uint64_t)a * (uint64_t)b);
    case PYIB_OP_FLOORDIV:
        return floor_div_i64(a, b);
    case PYIB_OP_MOD:
        return mod_i64(a, b);
    case PYIB_OP_AND:
        return a & b;
    case PYIB_OP_OR:
        return a | b;
    case PYIB_OP_XOR:
        return a ^ b;
    case PYIB_OP_POW: {
        if (b < 0) {
            /* numpy raises here rather than returning a float, because the
             * result dtype is fixed before the values are seen. */
            array_fail("Integers to negative integer powers are not allowed.");
        }
        uint64_t result = 1, base = (uint64_t)a, exponent = (uint64_t)b;
        while (exponent) {
            if (exponent & 1) result *= base;
            exponent >>= 1;
            if (exponent) base *= base;
        }
        return (int64_t)result;
    }
    case PYIB_OP_MAXIMUM:
        return a >= b ? a : b;
    case PYIB_OP_MINIMUM:
        return a <= b ? a : b;
    default:
        array_fail("array: unknown elementwise operator");
        return 0;
    }
}

static bool compare_i64(int32_t op, int64_t a, int64_t b) {
    switch (op) {
    case PYIB_OP_EQ: return a == b;
    case PYIB_OP_NE: return a != b;
    case PYIB_OP_LT: return a < b;
    case PYIB_OP_LE: return a <= b;
    case PYIB_OP_GT: return a > b;
    default: return a >= b;
    }
}

static bool apply_compare(int32_t op, double a, double b) {
    switch (op) {
    case PYIB_OP_EQ:
        return a == b;
    case PYIB_OP_NE:
        return a != b;
    case PYIB_OP_LT:
        return a < b;
    case PYIB_OP_LE:
        return a <= b;
    case PYIB_OP_GT:
        return a > b;
    default:
        return a >= b;
    }
}


/* Copy `count` elements of `id` into `buffer` in flat order, converting each
 * with `CONVERT`, which names the source element `v`.
 *
 * Only usable inside the two `operand_*` functions below, whose locals it names:
 * `id`, `count` and `buffer`. What it is for is the operand the fast path
 * cannot use where it lies -- a transpose, a strided slice, an int64 array
 * meeting a float64 one -- which used to be gathered through `array_get_at`,
 * one call carrying a dtype switch and, for a 2-D array, an integer division
 * and a modulo *per element* to turn the flat index back into a row and a
 * column.
 *
 * None of that is per element. The dtype picks the expansion, so it is settled
 * before the loop; and the division is not arithmetic to make cheaper but
 * bookkeeping to delete, because walking rows and columns as two nested loops
 * is what the flat index was being decoded back into. The strides then reduce
 * to a pointer step per row and a stride per column.
 *
 * Both the 1-D step and the 2-D column step are versioned on being 1, which is
 * not redundant with `array_is_dense`: a transpose's *rows* are strided while
 * its columns are contiguous, and a `reshape` of a slice can be the other way
 * round. The unit-stride arm is the one that vectorises, and this is what puts
 * each half of a mixed case into it.
 *
 * Rows times columns is exactly `count` -- the caller only takes this path when
 * `count` is the array's own size -- so `k + column` stays inside the buffer. */
/* ARRAY_GATHER is shared in arrays_internal.h for operand_f64 and operand_f32. */

/* One operand of the loop below, as a unit-stride buffer of the type the
 * operator computes in.
 *
 * The point is what it leaves *out* of the loop: every dtype test and every
 * stride multiply is settled here, once, before a single element is touched.
 * An operand already dense and already the right dtype is used where it lies,
 * so the common `a + b` copies nothing. Anything else is gathered in one pass,
 * and `*owned` comes back non-NULL for the caller to free.
 *
 * `count` is the operand's own element count: `size` for an ordinary operand
 * and 1 for one that broadcasts. It is the array's own size in every shape
 * except one -- a size-1 operand against an empty one, where broadcasting gives
 * a result of size 1 and an operand with nothing in it -- and there the general
 * accessor is kept, so that case reads exactly what it read before rather than
 * running off the end of a gather written to trust the shape. */
const double *operand_f64(int32_t id, int64_t count, void **owned) {
    if (array_dtypes[id] == PYIB_DTYPE_F64 && array_is_dense(id)) {
        return (const double *)array_data[id] + array_offsets[id];
    }
    double *buffer = array_alloc((size_t)(count > 0 ? count : 1) * sizeof(double));
    if (buffer == NULL) {
        array_fail("array: out of memory");
    }
    /* Every stored dtype has a typed gather: a float32 operand widened through
     * `array_get_at`, one dtype switch per element, made a float32 comparison
     * against a scalar some 20x slower than the same one in float64. */
    if (count == array_size_at(id) && array_ndims[id] > 0 && array_ndims[id] <= 2) {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_F64:
            ARRAY_GATHER(double, v);
            break;
        case PYIB_DTYPE_I64:
            ARRAY_GATHER(int64_t, (double)v);
            break;
        case PYIB_DTYPE_F32:
            ARRAY_GATHER(float, (double)v);
            break;
        case PYIB_DTYPE_F16:
            ARRAY_GATHER(_Float16, (double)v);
            break;
        case PYIB_DTYPE_I8:
            ARRAY_GATHER(int8_t, (double)v);
            break;
        default:
            ARRAY_GATHER(uint8_t, v ? 1.0 : 0.0);
            break;
        }
    } else {
        for (int64_t i = 0; i < count; i++) {
            buffer[i] = array_get_at(id, i);
        }
    }
    *owned = buffer;
    return buffer;
}

/* `operand_f64` for an integer operator. Promotion has already ruled out a
 * float64 operand (`promote` would have made the result float64), so that arm
 * exists only to keep the truncating cast `array_get_i64_at` would have done. */
static const int64_t *operand_i64(int32_t id, int64_t count, void **owned) {
    if (array_dtypes[id] == PYIB_DTYPE_I64 && array_is_dense(id)) {
        return (const int64_t *)array_data[id] + array_offsets[id];
    }
    int64_t *buffer = array_alloc((size_t)(count > 0 ? count : 1) * sizeof(int64_t));
    if (buffer == NULL) {
        array_fail("array: out of memory");
    }
    if (count == array_size_at(id) && array_dtypes[id] <= PYIB_DTYPE_BOOL && array_ndims[id] > 0 && array_ndims[id] <= 2) {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_I64:
            ARRAY_GATHER(int64_t, v);
            break;
        case PYIB_DTYPE_F64:
            ARRAY_GATHER(double, (int64_t)v);
            break;
        default:
            ARRAY_GATHER(uint8_t, v ? 1 : 0);
            break;
        }
    } else {
        for (int64_t i = 0; i < count; i++) {
            buffer[i] = array_get_i64_at(id, i);
        }
    }
    *owned = buffer;
    return buffer;
}

/* The loop itself, once per operator rather than once per element.
 *
 * Only usable inside the three kernels below, whose parameters it names: `out`,
 * `a`, `b`, `n`, and the two broadcast flags. Broadcasting is a *shape* of loop
 * rather than a test inside one -- a size-1 operand is lifted into a local
 * before the loop starts, which is what stops the vectoriser from having to
 * prove the same load is invariant.
 *
 * `EXPR` names the two elements `x` and `y` and is written as a call to the
 * `apply_*` function above with a literal operator, so those keep their single
 * definition of what an operator *means*: the switch inside them folds away
 * once the operator is a constant, which it is at every use here. */
#define ARRAY_MAP(TYPE, EXPR)                                                      \
    do {                                                                           \
        if (a_scalar && b_scalar) {                                                \
            TYPE x = a[0], y = b[0];                                               \
            for (int64_t i = 0; i < n; i++) out[i] = EXPR;                         \
        } else if (!a_scalar && !b_scalar) {                                       \
            for (int64_t i = 0; i < n; i++) {                                      \
                TYPE x = a[i];                                                     \
                TYPE y = b[i];                                                     \
                out[i] = EXPR;                                                     \
            }                                                                      \
        } else if (b_scalar) {                                                     \
            TYPE y = b[0];                                                         \
            for (int64_t i = 0; i < n; i++) {                                      \
                TYPE x = a[i];                                                     \
                out[i] = EXPR;                                                     \
            }                                                                      \
        } else {                                                                   \
            TYPE x = a[0];                                                         \
            for (int64_t i = 0; i < n; i++) {                                      \
                TYPE y = b[i];                                                     \
                out[i] = EXPR;                                                     \
            }                                                                      \
        }                                                                          \
    } while (0)

/* `out` is `restrict` and the operands are not: the result buffer is always
 * freshly allocated by `array_new_at`, so it aliases neither operand, while the
 * operands may well be the same array (`a + a`). That one qualifier is what
 * tells the vectoriser the stores cannot feed the loads. */
static void binop_f64(double *restrict out, const double *a, const double *b, int64_t n,
                      bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_ADD:
        ARRAY_MAP(double, apply_f64(PYIB_OP_ADD, x, y));
        break;
    case PYIB_OP_SUB:
        ARRAY_MAP(double, apply_f64(PYIB_OP_SUB, x, y));
        break;
    case PYIB_OP_MUL:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MUL, x, y));
        break;
    case PYIB_OP_TRUEDIV:
        ARRAY_MAP(double, apply_f64(PYIB_OP_TRUEDIV, x, y));
        break;
    case PYIB_OP_FLOORDIV:
        ARRAY_MAP(double, apply_f64(PYIB_OP_FLOORDIV, x, y));
        break;
    case PYIB_OP_MOD:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MOD, x, y));
        break;
    case PYIB_OP_POW:
        ARRAY_MAP(double, apply_f64(PYIB_OP_POW, x, y));
        break;
    case PYIB_OP_MAXIMUM:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MAXIMUM, x, y));
        break;
    case PYIB_OP_MINIMUM:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MINIMUM, x, y));
        break;
    default:
        array_fail("array: unknown elementwise operator");
        break;
    }
}

/* A one-dimensional view needs only its signed stride. Reading it directly
 * avoids two full-size gather buffers for e.g. a[::2] + b[::2]. A zero stride
 * broadcasts a scalar; out remains disjoint even when the inputs overlap. */
static void binop_strided_f64(double *restrict out, const double *a, const double *b,
                              int64_t n, int64_t astep, int64_t bstep, int32_t op) {
#define STRIDED_MAP(OP) \
    for (int64_t i = 0; i < n; i++) \
        out[i] = apply_f64(OP, a[i * astep], b[i * bstep]);
    switch (op) {
    case PYIB_OP_ADD: STRIDED_MAP(PYIB_OP_ADD); break;
    case PYIB_OP_SUB: STRIDED_MAP(PYIB_OP_SUB); break;
    case PYIB_OP_MUL: STRIDED_MAP(PYIB_OP_MUL); break;
    case PYIB_OP_TRUEDIV: STRIDED_MAP(PYIB_OP_TRUEDIV); break;
    case PYIB_OP_FLOORDIV: STRIDED_MAP(PYIB_OP_FLOORDIV); break;
    case PYIB_OP_MOD: STRIDED_MAP(PYIB_OP_MOD); break;
    case PYIB_OP_POW: STRIDED_MAP(PYIB_OP_POW); break;
    case PYIB_OP_MAXIMUM: STRIDED_MAP(PYIB_OP_MAXIMUM); break;
    case PYIB_OP_MINIMUM: STRIDED_MAP(PYIB_OP_MINIMUM); break;
    default: array_fail("array: unknown elementwise operator");
    }
#undef STRIDED_MAP
}

static void binary_vector_f64(double *out, int32_t a, int32_t b, int64_t size, int32_t op) {
    if (!size) return;
    binop_strided_f64(out,
        (const double *)array_data[a] + array_offsets[a],
        (const double *)array_data[b] + array_offsets[b], size,
        array_size_at(a) == 1 ? 0 : array_strides[a][0],
        array_size_at(b) == 1 ? 0 : array_strides[b][0], op);
}

/* True division and the comparisons never arrive here -- both fix the result
 * dtype at the call site, to float64 and bool. */
static void binop_i64(int64_t *restrict out, const int64_t *a, const int64_t *b, int64_t n,
                      bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_ADD:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_ADD, x, y));
        break;
    case PYIB_OP_SUB:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_SUB, x, y));
        break;
    case PYIB_OP_MUL:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MUL, x, y));
        break;
    case PYIB_OP_FLOORDIV:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_FLOORDIV, x, y));
        break;
    case PYIB_OP_MOD:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MOD, x, y));
        break;
    case PYIB_OP_AND:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_AND, x, y));
        break;
    case PYIB_OP_OR:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_OR, x, y));
        break;
    case PYIB_OP_XOR:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_XOR, x, y));
        break;
    case PYIB_OP_POW:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_POW, x, y));
        break;
    case PYIB_OP_MAXIMUM:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MAXIMUM, x, y));
        break;
    case PYIB_OP_MINIMUM:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MINIMUM, x, y));
        break;
    default:
        array_fail("array: unknown elementwise operator");
        break;
    }
}

/* A comparison reads both operands as float64 whatever their dtypes -- the same
 * widening `apply_compare` has always been handed -- and writes the one byte per
 * element a bool array stores. */
static void binop_bool(uint8_t *restrict out, const double *a, const double *b, int64_t n,
                       bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_EQ:
        ARRAY_MAP(double, apply_compare(PYIB_OP_EQ, x, y) ? 1 : 0);
        break;
    case PYIB_OP_NE:
        ARRAY_MAP(double, apply_compare(PYIB_OP_NE, x, y) ? 1 : 0);
        break;
    case PYIB_OP_LT:
        ARRAY_MAP(double, apply_compare(PYIB_OP_LT, x, y) ? 1 : 0);
        break;
    case PYIB_OP_LE:
        ARRAY_MAP(double, apply_compare(PYIB_OP_LE, x, y) ? 1 : 0);
        break;
    case PYIB_OP_GT:
        ARRAY_MAP(double, apply_compare(PYIB_OP_GT, x, y) ? 1 : 0);
        break;
    case PYIB_OP_GE:
        ARRAY_MAP(double, apply_compare(PYIB_OP_GE, x, y) ? 1 : 0);
        break;
    default:
        array_fail("array: unknown elementwise operator");
        break;
    }
}

/* Dense operands only need broadcast bookkeeping once per inner row. Equal
 * shapes and scalar operands collapse to one call over the entire buffer.
 * The destination must be disjoint from both inputs (binop_f64 uses restrict). */
static void binary_dense_f64(double *out, int32_t a, int32_t b, int32_t rank,
                             const int64_t *shape, int64_t size, int32_t op) {
    if (!size) return;
    const double *x = (const double *)array_data[a] + array_offsets[a];
    const double *y = (const double *)array_data[b] + array_offsets[b];
    int64_t as = array_size_at(a), bs = array_size_at(b);
    if ((as == size || as == 1) && (bs == size || bs == 1)) {
        binop_f64(out, x, y, size, as == 1, bs == 1, op);
        return;
    }
    int64_t inner = rank ? shape[rank - 1] : 1;
    bool ax = !array_ndims[a] || array_shapes[a][array_ndims[a] - 1] == 1;
    bool bx = !array_ndims[b] || array_shapes[b][array_ndims[b] - 1] == 1;
    int64_t astep[PYIB_ARRAY_MAX_NDIM] = {0}, bstep[PYIB_ARRAY_MAX_NDIM] = {0};
    int64_t coordinates[PYIB_ARRAY_MAX_NDIM] = {0}, ai = 0, bi = 0;
    for (int32_t axis = 0; axis < rank - 1; axis++) {
        int32_t aa = axis - (rank - array_ndims[a]), ba = axis - (rank - array_ndims[b]);
        if (aa >= 0 && array_shapes[a][aa] != 1) astep[axis] = array_strides[a][aa];
        if (ba >= 0 && array_shapes[b][ba] != 1) bstep[axis] = array_strides[b][ba];
    }
    for (int64_t start = 0; start < size; start += inner) {
        binop_f64(out + start, x + ai, y + bi, inner, ax, bx, op);
        /* Advance outer coordinates once per row, with no integer division. */
        for (int32_t axis = rank - 2; axis >= 0; axis--) {
            ai += astep[axis]; bi += bstep[axis];
            if (++coordinates[axis] < shape[axis]) break;
            ai -= coordinates[axis] * astep[axis];
            bi -= coordinates[axis] * bstep[axis];
            coordinates[axis] = 0;
        }
    }
}

/* The float32 twins of `binop_f64` and `binary_dense_f64`: the same loops
 * over `float` buffers, each operation rounded to single precision as
 * NumPy's float32 loops are (`apply_f16` is single-precision arithmetic). */
static void binop_f32(float *restrict out, const float *a, const float *b, int64_t n,
                      bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_ADD: ARRAY_MAP(float, apply_f16(PYIB_OP_ADD, x, y)); break;
    case PYIB_OP_SUB: ARRAY_MAP(float, apply_f16(PYIB_OP_SUB, x, y)); break;
    case PYIB_OP_MUL: ARRAY_MAP(float, apply_f16(PYIB_OP_MUL, x, y)); break;
    case PYIB_OP_TRUEDIV: ARRAY_MAP(float, apply_f16(PYIB_OP_TRUEDIV, x, y)); break;
    case PYIB_OP_FLOORDIV: ARRAY_MAP(float, apply_f16(PYIB_OP_FLOORDIV, x, y)); break;
    case PYIB_OP_MOD: ARRAY_MAP(float, apply_f16(PYIB_OP_MOD, x, y)); break;
    case PYIB_OP_POW: ARRAY_MAP(float, apply_f16(PYIB_OP_POW, x, y)); break;
    case PYIB_OP_MAXIMUM: ARRAY_MAP(float, apply_f16(PYIB_OP_MAXIMUM, x, y)); break;
    case PYIB_OP_MINIMUM: ARRAY_MAP(float, apply_f16(PYIB_OP_MINIMUM, x, y)); break;
    default: array_fail("array: unknown elementwise operator"); break;
    }
}

static void binary_dense_f32(float *out, int32_t a, int32_t b, int32_t rank,
                             const int64_t *shape, int64_t size, int32_t op) {
    if (!size) return;
    const float *x = (const float *)array_data[a] + array_offsets[a];
    const float *y = (const float *)array_data[b] + array_offsets[b];
    int64_t as = array_size_at(a), bs = array_size_at(b);
    if ((as == size || as == 1) && (bs == size || bs == 1)) {
        binop_f32(out, x, y, size, as == 1, bs == 1, op);
        return;
    }
    int64_t inner = rank ? shape[rank - 1] : 1;
    bool ax = !array_ndims[a] || array_shapes[a][array_ndims[a] - 1] == 1;
    bool bx = !array_ndims[b] || array_shapes[b][array_ndims[b] - 1] == 1;
    int64_t astep[PYIB_ARRAY_MAX_NDIM] = {0}, bstep[PYIB_ARRAY_MAX_NDIM] = {0};
    int64_t coordinates[PYIB_ARRAY_MAX_NDIM] = {0}, ai = 0, bi = 0;
    for (int32_t axis = 0; axis < rank - 1; axis++) {
        int32_t aa = axis - (rank - array_ndims[a]), ba = axis - (rank - array_ndims[b]);
        if (aa >= 0 && array_shapes[a][aa] != 1) astep[axis] = array_strides[a][aa];
        if (ba >= 0 && array_shapes[b][ba] != 1) bstep[axis] = array_strides[b][ba];
    }
    for (int64_t start = 0; start < size; start += inner) {
        binop_f32(out + start, x + ai, y + bi, inner, ax, bx, op);
        for (int32_t axis = rank - 2; axis >= 0; axis--) {
            ai += astep[axis]; bi += bstep[axis];
            if (++coordinates[axis] < shape[axis]) break;
            ai -= coordinates[axis] * astep[axis];
            bi -= coordinates[axis] * bstep[axis];
            coordinates[axis] = 0;
        }
    }
}

/* `left op right`.
 *
 * What this used to be was a loop over the flat index with three tests in it --
 * the result dtype, then inside `array_get_at` and `array_set_at` the *operand*
 * dtypes, and inside `array_element_offset` a division per element for a 2-D
 * array -- around one `apply_*` call whose own switch ran per element too. None
 * of that varies across the loop, and all of it stopped the loop from being
 * vectorised: an indexed call through two switches is not a shape any
 * autovectoriser can take.
 *
 * So every one of those decisions is made here instead, before the loop: the
 * result dtype picks the kernel, each operand is turned into a unit-stride
 * buffer of the computed type, and the operator is a literal inside the kernel.
 * What is left is `out[i] = x + y` over three contiguous buffers, which clang
 * vectorises on its own. The `apply_*` functions are still the only statement
 * of what an operator means; they are now inlined with a constant operator
 * rather than called with a variable one. */
static int32_t binary_dtype(int32_t left, int32_t right, int32_t op) {
    if (op < PYIB_OP_ADD || op > PYIB_OP_XOR) array_fail("array: unknown binary operator");
    int32_t dtype;
    if (op_is_comparison(op)) {
        dtype = PYIB_DTYPE_BOOL;
    } else if (op == PYIB_OP_TRUEDIV) {
        dtype = promote(left, right);
        if (!dtype_float(dtype)) dtype = PYIB_DTYPE_F64;
    } else {
        dtype = promote(left, right);
    }

    if (op_is_bitwise(op) && dtype_float(dtype)) {
        array_fail(op == PYIB_OP_AND ? "numpy: ufunc 'bitwise_and' not supported for the input types"
                   : op == PYIB_OP_OR ? "numpy: ufunc 'bitwise_or' not supported for the input types"
                   : "numpy: ufunc 'bitwise_xor' not supported for the input types");
    }
    if (dtype == PYIB_DTYPE_BOOL && !op_is_comparison(op)) {
        if (op == PYIB_OP_SUB) array_fail("array: boolean subtraction is not supported");
        if (op == PYIB_OP_FLOORDIV || op == PYIB_OP_POW || op == PYIB_OP_MOD) dtype = PYIB_DTYPE_I8;
    }

    return dtype;
}

static int32_t array_binop_at(int32_t left, int32_t right, int32_t op) {
    int32_t ndim = 0;
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {1};
    broadcast_merge(left, &ndim, shape);
    broadcast_merge(right, &ndim, shape);

    int32_t dtype = binary_dtype(array_dtypes[left], array_dtypes[right], op);

    /* Nothing may hold a column pointer across this: a fresh row grows the
     * table, and `array_data` among the rest is realloc'd out from under it. */
    int32_t out = array_new_shape_at(dtype, ndim, shape);
    array_scalars[out] = ndim == 0;
    int64_t size = array_size_at(out);
    if (dtype == PYIB_DTYPE_F64 && array_dtypes[left] == PYIB_DTYPE_F64 &&
        array_dtypes[right] == PYIB_DTYPE_F64 && array_is_dense(left) && array_is_dense(right)) {
        binary_dense_f64(array_data[out], left, right, ndim, shape, size, op);
        return out;
    }
    if (dtype == PYIB_DTYPE_F64 && array_dtypes[left] == PYIB_DTYPE_F64 &&
        array_dtypes[right] == PYIB_DTYPE_F64 && ndim == 1) {
        binary_vector_f64(array_data[out], left, right, size, op);
        return out;
    }
    if (dtype == PYIB_DTYPE_F32 && array_dtypes[left] == PYIB_DTYPE_F32 &&
        array_dtypes[right] == PYIB_DTYPE_F32 && array_is_dense(left) && array_is_dense(right)) {
        binary_dense_f32(array_data[out], left, right, ndim, shape, size, op);
        return out;
    }
    /* Exactly the old `left_size == 1 ? 0 : i`, decided once. */
    bool a_scalar = array_size_at(left) == 1;
    bool b_scalar = array_size_at(right) == 1;

    bool simple = (a_scalar || (array_ndims[left] == ndim && !memcmp(array_shapes[left], shape, (size_t)ndim * sizeof(int64_t)))) &&
                  (b_scalar || (array_ndims[right] == ndim && !memcmp(array_shapes[right], shape, (size_t)ndim * sizeof(int64_t))));
    if (op_is_comparison(op) && !dtype_float(array_dtypes[left]) && !dtype_float(array_dtypes[right])) {
        for (int64_t i = 0; i < size; i++) array_set_at(out, i, compare_i64(op,
            array_get_i64_at(left, broadcast_index(left, ndim, shape, i)),
            array_get_i64_at(right, broadcast_index(right, ndim, shape, i))));
        return out;
    }
    if (!simple || dtype_single(dtype) || dtype == PYIB_DTYPE_I8 ||
        (dtype == PYIB_DTYPE_BOOL && !op_is_comparison(op))) {
        for (int64_t i = 0; i < size; i++) {
            int64_t a = broadcast_index(left, ndim, shape, i);
            int64_t b = broadcast_index(right, ndim, shape, i);
            if (dtype == PYIB_DTYPE_I8 || dtype == PYIB_DTYPE_I64) {
                array_set_i64_at(out, i, apply_i64(op, array_get_i64_at(left, a), array_get_i64_at(right, b)));
            } else if (dtype == PYIB_DTYPE_BOOL) {
                double x = array_get_at(left, a), y = array_get_at(right, b);
                array_set_at(out, i, op_is_comparison(op) ? apply_compare(op, x, y) :
                             bool_binop(op, x != 0, y != 0));
            } else {
                double x = array_get_at(left, a), y = array_get_at(right, b);
                array_set_at(out, i, dtype_single(dtype) ? apply_f16(op, (float)x, (float)y) : apply_f64(op, x, y));
            }
        }
        return out;
    }
    void *a_owned = NULL;
    void *b_owned = NULL;
    /* `array_new_at` gives a contiguous buffer at offset 0, so the result needs
     * none of the preparation the operands do. */
    if (dtype == PYIB_DTYPE_I64) {
        const int64_t *a = operand_i64(left, a_scalar ? 1 : size, &a_owned);
        const int64_t *b = operand_i64(right, b_scalar ? 1 : size, &b_owned);
        binop_i64((int64_t *)array_data[out], a, b, size, a_scalar, b_scalar, op);
    } else {
        const double *a = operand_f64(left, a_scalar ? 1 : size, &a_owned);
        const double *b = operand_f64(right, b_scalar ? 1 : size, &b_owned);
        if (dtype == PYIB_DTYPE_BOOL) {
            binop_bool((uint8_t *)array_data[out], a, b, size, a_scalar, b_scalar, op);
        } else {
            binop_f64((double *)array_data[out], a, b, size, a_scalar, b_scalar, op);
        }
    }
    /* NULL unless the operand had to be converted, and free takes that. */
    array_free(a_owned);
    array_free(b_owned);
    return out;
}

/* One scalar kernel per catalog row; shape/strides/allocation and dtype
 * dispatch belong to this shared implementation, never to a public name. */
enum UnaryPolicy { UNARY_SAME, UNARY_NUMERIC, UNARY_REAL, UNARY_PREDICATE, UNARY_SQUARE };
static const enum UnaryPolicy unary_policies[PYIB_UNARY_COUNT] = {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) [code] = UNARY_##policy,
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
};

static double unary_real(double value, int32_t op) {
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) case code: return (real);
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator"); return 0.0;
    }
}

static int64_t unary_integral(int64_t value, int32_t op) {
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) case code: return (integral);
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator"); return 0;
    }
}

/* Half-precision loops evaluate in float32, then round once into the buffer. */
static float unary_half(float value, int32_t op) {
#define fabs fabsf
#define sqrt sqrtf
#define exp expf
#define sin sinf
#define cos cosf
#define tan tanf
#define log logf
#define log10 log10f
#define floor floorf
#define ceil ceilf
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) case code: return (real);
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator"); return 0;
    }
#undef fabs
#undef sqrt
#undef exp
#undef sin
#undef cos
#undef tan
#undef log
#undef log10
#undef floor
#undef ceil
}

static int32_t unary_dtype(int32_t input, int32_t op) {
    if (op < 0 || op >= PYIB_UNARY_COUNT) array_fail("array: unknown unary operator");
    enum UnaryPolicy policy = unary_policies[op];
    if (policy == UNARY_PREDICATE) return PYIB_DTYPE_BOOL;
    if (input == PYIB_DTYPE_BOOL) {
        if (policy == UNARY_NUMERIC) array_fail("array: this unary ufunc is not supported on a bool array");
        if (policy == UNARY_REAL) return PYIB_DTYPE_F16;
        if (policy == UNARY_SQUARE) return PYIB_DTYPE_I8;
    }
    if (policy == UNARY_REAL && input == PYIB_DTYPE_I8) return PYIB_DTYPE_F16;
    if (policy == UNARY_REAL && !dtype_float(input)) return PYIB_DTYPE_F64;
    return input;
}


/* Expand the shared catalog with the opcode outside the loop so contiguous
 * real-valued ufuncs can vectorize without per-element dtype/shape dispatch. */
/* The catalog's code for exp, read from the same table every unary kernel
 * expands, so a renumbering cannot leave the fast path on the wrong op. */
enum {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) UNARY_##symbol##_CODE = code,
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
};

static void unary_strided_f64(double *restrict out, const double *source, int64_t size,
                              int64_t step, int32_t op) {
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) \
    case code: \
        for (int64_t i = 0; i < size; i++) { double value = source[i * step]; out[i] = (real); } \
        return;
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator");
    }
}

/* Set once, before the program runs, by code the compiler emits when the
 * program was compiled with PYIB_FAST_MATH=1. Off, every ufunc stays
 * bit-identical to libm and so to NumPy on the same platform. */
static bool numpy_fast_math;
void pyib_numpy_set_fast_math(bool enabled) { numpy_fast_math = enabled; }

/* Dense float64 exp through the platform's vector exp, when fast math is on.
 *
 * Only inputs for which libm's exp raises none of the flags pyib refuses --
 * invalid, divide-by-zero, overflow -- take this path: every value at most
 * 709 and none NaN (the comparison is false for NaN and +inf; -inf is fine
 * and gives 0). Then no warning can be lost, and whatever flags the vector
 * library raises internally are cleared, so the caller's refusal check sees
 * exactly what the libm loop would have left. Returns false, having written
 * nothing, when the path does not apply. */
static bool fast_exp_f64(double *out, const double *in, int64_t size) {
    if (!numpy_fast_math || size < 1) return false;
    /* `in[i] <= 709.0` written as a float comparison is an ordered compare,
     * which may raise FE_INVALID on a NaN: the vectorized loop the JIT's
     * runtime build makes of it does (cmplepd), and the caller then refused a
     * NaN that NumPy passes through. The same test on the bit pattern raises
     * nothing: not NaN (magnitude bits at most +inf's), and either negative
     * or no larger than 709.0's bits -- for non-negative doubles the integer
     * order is the float order. */
    const uint64_t limit = 0x4086280000000000ull; /* the bits of 709.0 */
    bool quiet = true;
    for (int64_t i = 0; i < size; i++) {
        uint64_t bits;
        memcpy(&bits, &in[i], sizeof bits);
        uint64_t magnitude = bits & 0x7fffffffffffffffull;
        quiet &= magnitude <= 0x7ff0000000000000ull && ((bits >> 63) != 0 || bits <= limit);
    }
    if (!quiet) return false;
    if (!pyib_numpy_vector_exp(out, in, size)) return false;
    feclearexcept(FE_ALL_EXCEPT);
    return true;
}

/* `unary_strided_f64` over float32 buffers, with the float libm functions
 * `unary_half` uses -- which is what NumPy's float32 loops call (exp, log,
 * tan, sqrt, log10 match it bit for bit; sin/cos are within one ulp). */
static void unary_strided_f32(float *restrict out, const float *source, int64_t size,
                              int64_t step, int32_t op) {
#define fabs fabsf
#define sqrt sqrtf
#define exp expf
#define sin sinf
#define cos cosf
#define tan tanf
#define log logf
#define log10 log10f
#define floor floorf
#define ceil ceilf
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) \
    case code: \
        for (int64_t i = 0; i < size; i++) { float value = source[i * step]; out[i] = (real); } \
        return;
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator");
    }
#undef fabs
#undef sqrt
#undef exp
#undef sin
#undef cos
#undef tan
#undef log
#undef log10
#undef floor
#undef ceil
}

/* Dense float32 exp, bit-identical to glibc's expf and vectorizable.
 *
 * glibc (2.27 on) computes expf in double: x*32/ln2 splits into an integer k
 * and a remainder r, 2^(k/32) comes from a 32-entry table, and a cubic in r
 * does the rest. The same steps with the same constants give the same float,
 * and a loop with no call in it vectorizes -- several times faster than one
 * expf call per element. x86-64 glibc carries two builds of that routine, one
 * whose compiler fused the multiply-adds (chosen on CPUs with FMA and AVX2)
 * and one with plain operations; they round differently on a few inputs, so
 * both are written out here, and the one this process's expf agrees with is
 * picked on first use. Both were compared with glibc 2.39's two builds over
 * all 2^32 floats, with no difference.
 *
 * The table holds 2^(i/32) as double bits, minus i << 47 -- the exponent
 * bits `ki << 47` adds back. Lanes the table does not cover are steered:
 * |x| >= 88 or NaN to the libm call afterwards (overflow, infinities, NaN
 * and the subnormal band glibc treats apart), and x below glibc's underflow
 * bound to the +0 glibc returns there. Inside |x| < 88 the arithmetic raises
 * no flag but inexact and underflow, which ufunc callers do not refuse. */
static const uint64_t expf_table[32] = {
    0x3ff0000000000000, 0x3fefd9b0d3158574, 0x3fefb5586cf9890f, 0x3fef9301d0125b51,
    0x3fef72b83c7d517b, 0x3fef54873168b9aa, 0x3fef387a6e756238, 0x3fef1e9df51fdee1,
    0x3fef06fe0a31b715, 0x3feef1a7373aa9cb, 0x3feedea64c123422, 0x3feece086061892d,
    0x3feebfdad5362a27, 0x3feeb42b569d4f82, 0x3feeab07dd485429, 0x3feea47eb03a5585,
    0x3feea09e667f3bcd, 0x3fee9f75e8ec5f74, 0x3feea11473eb0187, 0x3feea589994cce13,
    0x3feeace5422aa0db, 0x3feeb737b0cdc5e5, 0x3feec49182a3f090, 0x3feed503b23e255d,
    0x3feee89f995ad3ad, 0x3feeff76f2fb5e47, 0x3fef199bdd85529c, 0x3fef3720dcef9069,
    0x3fef5818dcfba487, 0x3fef7c97337b9b5f, 0x3fefa4afa2a490da, 0x3fefd0765b6e4540,
};
#define EXPF_SHIFT 0x1.8p+52
#define EXPF_INVLN2N 0x1.71547652b82fep+5
#define EXPF_C0 0x1.c6af84b912394p-20
#define EXPF_C1 0x1.ebfce50fac4f3p-13
#define EXPF_C2 0x1.62e42ff0c52d6p-6
#define EXPF_ZERO_BELOW -0x1.9fe368p6f

static inline uint64_t expf_bits(double value) { uint64_t u; memcpy(&u, &value, sizeof u); return u; }
static inline double expf_double(uint64_t u) { double value; memcpy(&value, &u, sizeof value); return value; }

#define EXPF_LOOP(FUSED)                                                          \
    int64_t outside = 0;                                                          \
    for (int64_t i = 0; i < n; i++) {                                             \
        float x = in[i];                                                          \
        bool inside = fabsf(x) < 88.0f;                                           \
        outside += !inside & !(x < EXPF_ZERO_BELOW);                              \
        double xd = inside ? (double)x : 0.0;                                     \
        double kd, r, y;                                                          \
        uint64_t ki;                                                              \
        if (FUSED) {                                                              \
            kd = __builtin_fma(EXPF_INVLN2N, xd, EXPF_SHIFT);                     \
            ki = expf_bits(kd);                                                   \
            kd -= EXPF_SHIFT;                                                     \
            r = __builtin_fma(EXPF_INVLN2N, xd, -kd);                             \
        } else {                                                                  \
            double z = EXPF_INVLN2N * xd;                                         \
            kd = z + EXPF_SHIFT;                                                  \
            ki = expf_bits(kd);                                                   \
            kd -= EXPF_SHIFT;                                                     \
            r = z - kd;                                                           \
        }                                                                         \
        double s = expf_double(expf_table[ki & 31] + (ki << 47));                 \
        if (FUSED) {                                                              \
            double z = __builtin_fma(EXPF_C0, r, EXPF_C1);                        \
            y = __builtin_fma(z, r * r, __builtin_fma(r, EXPF_C2, 1.0));          \
        } else {                                                                  \
            double z = EXPF_C0 * r + EXPF_C1;                                     \
            y = z * (r * r) + (EXPF_C2 * r + 1.0);                                \
        }                                                                         \
        out[i] = x < EXPF_ZERO_BELOW ? 0.0f : (float)(y * s);                     \
    }                                                                             \
    for (int64_t i = 0; outside > 0 && i < n; i++)                                \
        if (!(fabsf(in[i]) < 88.0f) && !(in[i] < EXPF_ZERO_BELOW)) out[i] = expf(in[i]);

static void expf_dense_fused(float *restrict out, const float *restrict in, int64_t n) {
    EXPF_LOOP(1)
}

static void expf_dense_plain(float *restrict out, const float *restrict in, int64_t n) {
#ifdef __clang__
#pragma clang fp contract(off)
#endif
    EXPF_LOOP(0)
}
#undef EXPF_LOOP

/* The two inputs on which glibc's fused and plain builds disagree, then a
 * spread over the table's range, which no other libm is likely to match. */
static bool expf_variant_matches(void (*kernel)(float *restrict, const float *restrict, int64_t)) {
    enum { SAMPLES = 258 };
    float in[SAMPLES], out[SAMPLES];
    in[0] = 0x1.04845ep+5f;
    in[1] = -0x1.f8cbb2p+5f;
    uint32_t state = 12345;
    for (int i = 2; i < SAMPLES; i++) {
        state = state * 1664525u + 1013904223u;
        in[i] = ((float)(state >> 8) / 16777216.0f - 0.5f) * 210.0f;
    }
    kernel(out, in, SAMPLES);
    for (int i = 0; i < SAMPLES; i++) {
        float expected = expf(in[i]);
        if (memcmp(&expected, &out[i], sizeof expected) != 0) return false;
    }
    return true;
}

/* Returns false, having written nothing, when neither variant reproduces this
 * process's expf -- a libm other than glibc's -- so the caller's libm loop runs. */
static bool expf_dense(float *out, const float *in, int64_t n) {
    static int variant; /* 0 unknown, 1 fused, 2 plain, -1 neither */
    if (variant == 0) {
        fenv_t environment;
        feholdexcept(&environment);
        variant = expf_variant_matches(expf_dense_fused) ? 1
            : expf_variant_matches(expf_dense_plain) ? 2 : -1;
        fesetenv(&environment);
    }
    if (variant == 1) expf_dense_fused(out, in, n);
    else if (variant == 2) expf_dense_plain(out, in, n);
    return variant > 0;
}

/* A contiguous float32 or float64 copy of a dense array, for an operand whose
 * dtype differs from a ufunc's result dtype. NumPy converts such an operand to
 * the result dtype before the operation, so computing on the copy is the same
 * arithmetic: `bool * float32` is float32(bool) * float32. Conversions to
 * float32 go through double where `array_get_at` did, so an int64 rounds as it
 * always has here. */
static int32_t dense_cast_at(int32_t id, int32_t dtype) {
    int32_t result = array_new_shape_at(dtype, array_ndims[id], array_shapes[id]);
    int64_t n = array_size_at(id);
    const char *base = (const char *)array_data[id] + (size_t)array_offsets[id] * array_item_size(array_dtypes[id]);
#define DENSE_CAST(DST, SRC, CONVERT)                                              \
    do {                                                                           \
        DST *out = (DST *)array_data[result];                                      \
        const SRC *in = (const SRC *)base;                                         \
        for (int64_t i = 0; i < n; i++) { SRC v = in[i]; out[i] = (CONVERT); }      \
    } while (0)
    if (dtype == PYIB_DTYPE_F64) {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_F32: DENSE_CAST(double, float, (double)v); break;
        case PYIB_DTYPE_F16: DENSE_CAST(double, _Float16, (double)v); break;
        case PYIB_DTYPE_I64: DENSE_CAST(double, int64_t, (double)v); break;
        case PYIB_DTYPE_I8: DENSE_CAST(double, int8_t, (double)v); break;
        case PYIB_DTYPE_BOOL: DENSE_CAST(double, uint8_t, v ? 1.0 : 0.0); break;
        default: DENSE_CAST(double, double, v); break;
        }
    } else {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_F64: DENSE_CAST(float, double, (float)v); break;
        case PYIB_DTYPE_F16: DENSE_CAST(float, _Float16, (float)v); break;
        case PYIB_DTYPE_I64: DENSE_CAST(float, int64_t, (float)(double)v); break;
        case PYIB_DTYPE_I8: DENSE_CAST(float, int8_t, (float)v); break;
        case PYIB_DTYPE_BOOL: DENSE_CAST(float, uint8_t, v ? 1.0f : 0.0f); break;
        default: DENSE_CAST(float, float, v); break;
        }
    }
#undef DENSE_CAST
    array_scalars[result] = array_scalars[id];
    return result;
}

static int32_t ufunc_into_at(int32_t id, int32_t right, int32_t op, int32_t destination, int32_t mask) {
    int32_t dtype = right < 0 ? unary_dtype(array_dtypes[id], op) : binary_dtype(array_dtypes[id], array_dtypes[right], op);
    int32_t ndim = 0;
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {1, 1};
    broadcast_merge(id, &ndim, shape);
    if (right >= 0) broadcast_merge(right, &ndim, shape);
    if (mask >= 0) {
        if (array_dtypes[mask] != PYIB_DTYPE_BOOL) array_fail("numpy: where array must have bool dtype (safe casting)");
        broadcast_merge(mask, &ndim, shape);
    }
    if (destination >= 0) {
        if (array_scalars[destination]) array_fail("numpy: out must be an ndarray, not a NumPy scalar");
        if (!same_kind_cast(dtype, array_dtypes[destination])) array_fail("numpy: out dtype cannot receive this ufunc result with same_kind casting");
        broadcast_merge(destination, &ndim, shape);
        if (array_ndims[destination] != ndim) array_fail("numpy: out shape does not match the broadcast shape");
        for (int32_t axis = 0; axis < ndim; axis++) {
            if (array_shapes[destination][axis] != shape[axis]) array_fail("numpy: out shape does not match the broadcast shape");
        }
    }
    validate_shape_capacity(dtype, ndim, shape);
    int64_t size = 1;
    for (int32_t axis = 0; axis < ndim; axis++) size *= shape[axis];
    /* The Python bridge represents default where=True as a bool scalar. Its
     * shape has already participated in broadcasting, so it is safe to lift
     * the one mask value out of the loop as well. */
    bool unmasked = mask < 0 || (array_size_at(mask) == 1 && array_get_at(mask, 0) != 0);
    /* Arithmetic whose result is float32 or float64 on dense operands of
     * another dtype -- `np.multiply(z >= 0, two)`, a bool mask times floats --
     * took the element-at-a-time loop below, two dtype switches and a
     * broadcast index per element: 100x NumPy's time. Convert those operands
     * to the result dtype and take the dense kernels instead. */
    if (right >= 0 && unmasked && destination < 0 && !op_is_comparison(op) &&
        (dtype == PYIB_DTYPE_F32 || dtype == PYIB_DTYPE_F64) &&
        (array_dtypes[id] != dtype || array_dtypes[right] != dtype) &&
        array_is_dense(id) && array_is_dense(right)) {
        int32_t a = array_dtypes[id] == dtype ? id : dense_cast_at(id, dtype);
        int32_t b = array_dtypes[right] == dtype ? right : dense_cast_at(right, dtype);
        int32_t result = ufunc_into_at(a, b, op, -1, -1);
        if (a != id) pyib_array_release(array_id_of(a));
        if (b != right) pyib_array_release(array_id_of(b));
        return result;
    }
    /* Comparisons between float operands, each the full broadcast shape or a
     * single value: widened to float64 (exact) and compared by the same kernel
     * `array_binop_at` uses. Like that path, and like NumPy, a NaN compares
     * false without a warning. */
    if (right >= 0 && unmasked && destination < 0 && op_is_comparison(op) &&
        dtype_float(array_dtypes[id]) && dtype_float(array_dtypes[right])) {
        int64_t left_size = array_size_at(id), right_size = array_size_at(right);
        if ((left_size == size || left_size == 1) && (right_size == size || right_size == 1)) {
            int32_t result = array_new_shape_at(PYIB_DTYPE_BOOL, ndim, shape);
            void *a_owned = NULL, *b_owned = NULL;
            const double *a = operand_f64(id, left_size == size ? size : 1, &a_owned);
            const double *b = operand_f64(right, right_size == size ? size : 1, &b_owned);
            binop_bool((uint8_t *)array_data[result], a, b, size, left_size != size, right_size != size, op);
            array_free(a_owned);
            array_free(b_owned);
            array_scalars[result] = ndim == 0;
            return result;
        }
    }
    bool dense = unmasked && dtype == PYIB_DTYPE_F64 &&
        array_dtypes[id] == PYIB_DTYPE_F64 && (array_is_dense(id) || ndim == 1) &&
        (right >= 0 ? array_dtypes[right] == PYIB_DTYPE_F64 && (array_is_dense(right) || ndim == 1)
                    : array_size_at(id) == size) &&
        (destination < 0 || (array_dtypes[destination] == PYIB_DTYPE_F64 && array_is_dense(destination)));
    if (dense) {
        /* Views of one buffer conservatively retain snapshot semantics. Only
         * independently owned storage may bypass the temporary allocation. */
        bool direct = destination >= 0 && array_data[destination] != array_data[id] &&
            (right < 0 || array_data[destination] != array_data[right]);
        int32_t result = direct ? destination : array_new_shape_at(dtype, ndim, shape);
        double *target = (double *)array_data[result] + array_offsets[result];
        fenv_t environment;
        if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
        if (right >= 0) {
            if (array_is_dense(id) && array_is_dense(right))
                binary_dense_f64(target, id, right, ndim, shape, size, op);
            else binary_vector_f64(target, id, right, size, op);
        } else if (!(op == UNARY_EXP_CODE && array_is_dense(id) &&
                     fast_exp_f64(target, (const double *)array_data[id] + array_offsets[id], size)))
            unary_strided_f64(target, (const double *)array_data[id] + array_offsets[id],
                              size, array_is_dense(id) ? 1 : array_strides[id][0], op);
        int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
        (void)fesetenv(&environment);
        if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
        if (destination < 0) { array_scalars[result] = ndim == 0; return result; }
        if (!direct) {
            memcpy((double *)array_data[destination] + array_offsets[destination], target, (size_t)size * sizeof(double));
            pyib_array_release(array_id_of(result));
        }
        return destination;
    }
    /* The same dense route for float32 without `out`: both operands float32
     * and dense (or a unary op on a dense float32 array). */
    bool dense32 = unmasked && destination < 0 && dtype == PYIB_DTYPE_F32 &&
        array_dtypes[id] == PYIB_DTYPE_F32 && array_is_dense(id) &&
        (right >= 0 ? array_dtypes[right] == PYIB_DTYPE_F32 && array_is_dense(right)
                    : array_size_at(id) == size);
    if (dense32) {
        int32_t result = array_new_shape_at(dtype, ndim, shape);
        float *target = (float *)array_data[result];
        fenv_t environment;
        if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
        if (right >= 0) binary_dense_f32(target, id, right, ndim, shape, size, op);
        else if (!(op == UNARY_EXP_CODE &&
                   expf_dense(target, (const float *)array_data[id] + array_offsets[id], size)))
            unary_strided_f32(target, (const float *)array_data[id] + array_offsets[id], size, 1, op);
        int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
        (void)fesetenv(&environment);
        if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
        array_scalars[result] = ndim == 0;
        return result;
    }
    /* Compute a temporary before touching out: overlapping input/output/mask
     * views cannot change a later read. Masked-off kernels never execute. */
    int32_t result = array_new_shape_at(dtype, ndim, shape);
    size = array_size_at(result);
    memset(array_data[result], 0, (size_t)size * array_item_size(dtype));
    uint8_t *selected = array_alloc((size_t)(size ? size : 1));
    if (selected == NULL) array_fail("array: out of memory");
    fenv_t environment;
    if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
    for (int64_t i = 0; i < size; i++) {
        selected[i] = mask < 0 || array_get_at(mask, broadcast_index(mask, ndim, shape, i)) != 0;
        if (!selected[i]) continue;
        int64_t source = broadcast_index(id, ndim, shape, i);
        if (right >= 0) {
            int64_t second = broadcast_index(right, ndim, shape, i);
            if (op_is_comparison(op)) {
                bool compared = !dtype_float(array_dtypes[id]) && !dtype_float(array_dtypes[right])
                    ? compare_i64(op, array_get_i64_at(id, source), array_get_i64_at(right, second))
                    : apply_compare(op, array_get_at(id, source), array_get_at(right, second));
                array_set_at(result, i, compared);
            } else if (dtype == PYIB_DTYPE_BOOL) {
                bool x = array_get_at(id, source) != 0, y = array_get_at(right, second) != 0;
                array_set_at(result, i, bool_binop(op, x, y));
            } else if (!dtype_float(dtype)) {
                array_set_i64_at(result, i, apply_i64(op, array_get_i64_at(id, source), array_get_i64_at(right, second)));
            } else {
                double x = array_get_at(id, source), y = array_get_at(right, second);
                array_set_at(result, i, dtype_single(dtype) ? apply_f16(op, (float)x, (float)y) : apply_f64(op, x, y));
            }
        } else if (!dtype_float(dtype) && !dtype_float(array_dtypes[id])) {
            array_set_i64_at(result, i, unary_integral(array_get_i64_at(id, source), op));
        } else if (array_dtypes[id] == PYIB_DTYPE_F16 || dtype_single(dtype)) {
            array_set_at(result, i, unary_half((float)array_get_at(id, source), op));
        } else {
            array_set_at(result, i, unary_real(array_get_at(id, source), op));
        }
    }
    int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
    (void)fesetenv(&environment);
    if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
    if (destination < 0) {
        array_scalars[result] = ndim == 0;
        array_free(selected);
        return result;
    }
    if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
    for (int64_t i = 0; i < size; i++) {
        if (!selected[i]) continue;
        if (dtype_float(dtype)) array_set_at(destination, i, array_get_at(result, i));
        else array_set_i64_at(destination, i, array_get_i64_at(result, i));
    }
    raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
    (void)fesetenv(&environment);
    if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
    pyib_array_release(array_id_of(result));
    array_free(selected);
    return destination;
}

static int32_t array_unary_at(int32_t id, int32_t op) {
    return ufunc_into_at(id, -1, op, -1, -1);
}


double pyib_array_binop(double left, double right, int32_t op) {
    return array_value(array_binop_at(array_index(left), array_index(right), op));
}

/* The compiler proves the multiply's result is unobserved and no side effects
 * intervene. Runtime dtype/layout checks retain the eager path when precision
 * changes between operations (notably float16 with weak Python scalars). */
#if defined(__GNUC__) && !defined(__clang__)
__attribute__((optimize("fp-contract=off")))
#endif
double pyib_array_scale_add(double source, double scale, double addend) {
#if defined(__clang__)
#pragma clang fp contract(off)
#endif
    int32_t a = array_index(source), b = array_index(addend);
    int32_t rank = array_ndims[a];
    if (array_dtypes[a] == PYIB_DTYPE_F64 && array_dtypes[b] == PYIB_DTYPE_F64 &&
        array_ndims[b] == rank && !memcmp(array_shapes[a], array_shapes[b], (size_t)rank * sizeof(int64_t)) &&
        ((array_is_dense(a) && array_is_dense(b)) || rank == 1)) {
        int32_t result = array_new_shape_at(PYIB_DTYPE_F64, rank, array_shapes[a]);
        const double *x = (const double *)array_data[a] + array_offsets[a];
        const double *y = (const double *)array_data[b] + array_offsets[b];
        double *restrict out = array_data[result];
        int64_t size = array_size_at(result);
        int64_t astep = array_is_dense(a) ? 1 : array_strides[a][0];
        int64_t bstep = array_is_dense(b) ? 1 : array_strides[b][0];
        /* Separate rounding is part of NumPy's eager multiply/add semantics. */
        for (int64_t i = 0; i < size; i++) {
            double product = x[i * astep] * scale;
            out[i] = product + y[i * bstep];
        }
        array_scalars[result] = rank == 0;
        return array_id_of(result);
    }
    int32_t dtype = dtype_single(array_dtypes[a]) ? array_dtypes[a] : PYIB_DTYPE_F64;
    int32_t scalar = array_new_at(dtype, 0, 1, 0);
    array_set_at(scalar, 0, scale);
    int32_t product = array_binop_at(a, scalar, PYIB_OP_MUL);
    int32_t result = array_binop_at(product, b, PYIB_OP_ADD);
    pyib_array_release(array_id_of(product));
    pyib_array_release(array_id_of(scalar));
    return array_id_of(result);
}

double pyib_array_unary(double id, int32_t op) {
    return array_value(array_unary_at(array_index(id), op));
}


double pyib_array_unary_into(double id, int32_t op, double out, double where) {
    return array_id_of(ufunc_into_at(array_index(id), -1, op, out < 0 ? -1 : array_index(out),
                                    where < 0 ? -1 : array_index(where)));
}


double pyib_array_binary_into(double left, double right, int32_t op, double out, double mask) {
    return array_id_of(ufunc_into_at(array_index(left), array_index(right), op,
        out < 0 ? -1 : array_index(out), mask < 0 ? -1 : array_index(mask)));
}

