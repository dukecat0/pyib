/* The P2 builtins: the calls the IR lowers to one runtime function each.
 *
 * Each of these is a loop or a format over values whose tags are runtime
 * loads -- exactly the shape that moved out of the emitter, where it was
 * LLVM builder calls, into C, where it can be tested directly and inlined
 * through the bitcode link.
 *
 * All of them agree with the same tables and helpers the emitter reaches
 * through `RUNTIME_API`, so a corner cannot be answered two ways. The rules
 * that live nowhere else are stated at each function, with the CPython
 * behaviour they match.
 */

#include "pyib_rt.h"

#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* -------------------------------------------------------------- truthiness */

/* Python truthiness for a tag only known at runtime, mirroring the emitter's
 * `emit_truthy` dispatch: None is false, a number is false at 0.0, a
 * string/path/list/tuple/dict is false when it is empty, and everything else
 * -- instances, exceptions, slices, classes -- is true. Defaulting to *true*
 * is what keeps an instance with object id 0 truthy.
 *
 * Backs `any`/`all` below; `if`/`while`/`not` keep their inline path, which
 * folds to one compare when the tag is known. */
static bool pyib_truthy(double value, int32_t tag) {
    switch (tag) {
    case PYIB_TAG_NONE:
        return false;
    case PYIB_TAG_NOTIMPLEMENTED:
        return true;
    case PYIB_TAG_BIGINT:
        return pyib_bigint_truthy(value);
    case PYIB_TAG_FLOAT:
    case PYIB_TAG_INT:
    case PYIB_TAG_BOOL:
        return value != 0.0;
    case PYIB_TAG_STRING:
    case PYIB_TAG_PATH:
        return pyib_str_length(value) != 0;
    case PYIB_TAG_LIST:
    case PYIB_TAG_BYTES:
    case PYIB_TAG_BYTEARRAY:
        return pyib_list_lengths[pyib_list_index(value)] != 0;
    case PYIB_TAG_MEMORYVIEW: {
        int32_t st = 0; double msg = 0;
        return pyib_mv_len(value, &st, &msg) != 0;
    }
    case PYIB_TAG_TUPLE:
        return pyib_tuple_truth_of(value) != 0;
    case PYIB_TAG_ARRAY:
        if (pyib_array_size(value) != 1) pyib_array_trap("numpy: ambiguous array truth value");
        return pyib_array_is_truthy(value);
    case PYIB_TAG_DICT:
        return pyib_dict_lengths[pyib_dict_index(value)] != 0;
    default:
        return true;
    }
}

/* `any(xs)` / `all(xs)`, as a bool payload. Short-circuiting: `any` stops at
 * the first truthy element, `all` at the first falsey one -- the walk is
 * element-tagged, so the per-element test is `pyib_truthy`. */
double pyib_any_all(double id, int32_t want_all) {
    int32_t list = pyib_list_index(id);
    for (int32_t i = 0; i < pyib_list_lengths[list]; i++) {
        bool truth = pyib_truthy(pyib_list_value_ptrs[list][i], pyib_list_tag_ptrs[list][i]);
        if (pyib_exception_pending()) return 0;
        if (truth != (want_all != 0)) {
            return want_all ? 0.0 : 1.0;
        }
    }
    return want_all ? 1.0 : 0.0;
}

/* ---------------------------------------------------------------- sorted */

/* `sorted(xs)`: a fresh sorted copy. A copy followed by `pyib_list_sort`,
 * which is the same in-place stable merge sort `xs.sort()` uses -- so sorted
 * inherits its stability, which CPython promises too. */
double pyib_sorted(double id) {
    double out = pyib_list_copy(id, false);
    pyib_list_sort(out);
    return out;
}

/* ------------------------------------------------------------------ round */

/* Half-to-even, the way CPython rounds. `floor` plus a half test beats
 * `llvm.round`, which rounds halves *away* from zero -- `round(2.5)` would
 * come back 3. A plain `floor(x + 0.5)` is equally wrong on the negative
 * half: `floor(-2.5 + 0.5)` is -2, where CPython says -2 too but `floor(-3.5
 * + 0.5)` is -3 and CPython says -4. So the exact-half case is decided by the
 * parity of the floored value. */
static double round_half_even(double value) {
    double floored = floor(value);
    double diff = value - floored;
    if (diff < 0.5) {
        return floored;
    }
    if (diff > 0.5) {
        return floored + 1.0;
    }
    return fmod(floored, 2.0) == 0.0 ? floored : floored + 1.0;
}

/* The decimal exponent of a finite non-zero double: the power of ten of its
 * leading digit, so `1234.5` gives 3 and `0.006` gives -3.
 *
 * Read back off a `%.17e`, which is where the answer already is. 17 significant
 * digits cannot carry into the next power of ten: a carry would mean the double
 * rounds to that power at 17 digits, and 17 digits identify a double uniquely,
 * so it would *be* that power. `%.1e` would have no such guarantee -- `9.99`
 * formats as `1.0e+01` and would report an exponent of 1 for a value below 10. */
static int32_t decimal_exponent(double value) {
    char buffer[40];
    snprintf(buffer, sizeof(buffer), "%.17e", value);
    const char *marker = strchr(buffer, 'e');
    return marker ? (int32_t)strtol(marker + 1, NULL, 10) : 0;
}

/* Integer shifts in the f64 payload domain. The emitter checks integer tags
 * and negative counts before calling. A large right shift saturates to 0/-1;
 * a large nonzero left shift returns the integer-domain boundary so the usual
 * range guard refuses it. Never convert an unbounded count to a machine int
 * or emit a C/LLVM shift whose count is outside the word size. */
double pyib_shift_value(double value, double count, bool right) {
    if (value == 0.0) return 0.0;
    if (count >= 64.0) {
        return right ? (value < 0.0 ? -1.0 : 0.0)
                     : copysign(9007199254740992.0, value);
    }
    uint32_t bits = (uint32_t)count; /* count is now in [0, 63]. */
    if (!right) {
        /* Scale in floating point, so left shifts cannot wrap before the
         * emitter's integer-domain guard sees the result. */
        return value * (double)(UINT64_C(1) << bits);
    }
    int64_t integer = (int64_t)value; /* integer payloads originate in i64. */
    if (integer >= 0) return (double)((uint64_t)integer >> bits);
    /* floor(-m / 2^bits) = -1 - ((m - 1) >> bits). The complement forms
     * m - 1 without negating INT64_MIN or relying on signed right shifts. */
    return -1.0 - (double)((~(uint64_t)integer) >> bits);
}

/* `round(x[, ndigits])`, as a payload; the caller tags the result. No ndigits
 * is an int; with ndigits it follows the argument, which is what lets the
 * emitter fold the tag rather than pass one back.
 *
 * With ndigits, round the *decimal* the double actually is, which is what
 * CPython does (its `_Py_dg_dtoa` at mode 3). Scaling by 10^n instead rounds
 * twice -- once into `x * 10^n`, once in the rounding -- and the first one can
 * land on the half the second then has to decide: `2.675` is really
 * 2.674999999999999822..., but `2.675 * 100` is *exactly* 267.5, so half-to-even
 * answered 2.68 where CPython says 2.67.
 *
 * `printf` is correctly rounded and rounds halves to even, so formatting to the
 * right number of digits and reading it back gives the same answer dtoa does,
 * without the intermediate. `%e` counts significant digits where `ndigits`
 * counts digits after the point, and `decimal_exponent` is what converts
 * between the two. */
double pyib_round_value(double value, double ndigits, int32_t ndigits_some) {
    if (!ndigits_some) {
        return round_half_even(value);
    }
    if (value == 0.0 || !isfinite(value)) {
        return value;
    }
    /* Tested on the double, before the narrowing cast: `round(x, 1e18)` would
     * otherwise convert out of `int32_t`'s range. */
    if (ndigits >= 308.0) {
        /* Past the last power of ten a double holds, and past any digit its
         * mantissa distinguishes, so rounding there cannot move it. */
        return value;
    }
    if (ndigits <= -309.0) {
        /* Every finite double is below half of 10^309, so all of them round to
         * zero. Decide here instead of overflowing pow(10, -n) below. */
        return copysign(0.0, value);
    }
    int32_t n = (int32_t)ndigits;

    /* Significant digits to keep: the leading digit sits at 10^exponent and the
     * rounding place at 10^-n, so the places between them, inclusive. */
    int32_t keep = decimal_exponent(value) + n + 1;
    if (keep >= 17) {
        /* Rounding below the last digit that distinguishes this double from its
         * neighbours: the rounded decimal reads back as the same double. */
        return value;
    }
    if (keep > 0) {
        char buffer[64];
        snprintf(buffer, sizeof(buffer), "%.*e", keep - 1, value);
        return strtod(buffer, NULL);
    }

    /* The rounding place is at or above the leading digit, so the only answers
     * are zero and one unit of that place -- `round(51, -2)` is 100, and
     * `round(0.006, 2)` is 0.01. Exactly one half rounds to even, and zero is
     * the even one. The comparison is against a `half` that is itself inexact
     * whenever 10^-n is, so a value within an ulp of the half can fall the
     * wrong side; that is a corner of a corner, and the digits-kept path above
     * -- which every ordinary call takes -- has no such gap. */
    double unit = pow(10.0, (double)-n);
    return fabs(value) > unit / 2.0 ? copysign(unit, value) : copysign(0.0, value);
}

/* ------------------------------------------------------------------- pow */

/* `pow(a, b)`. The result tag comes back through `out_tag`: both int-like
 * arguments with a non-negative exponent is an int or BigInt, anything else a float. */
double pyib_pow_value(double a, int32_t a_tag, double b, int32_t b_tag,
                      int32_t *out_tag) {
    if (a_tag == PYIB_TAG_BIGINT || b_tag == PYIB_TAG_BIGINT) {
        return pyib_bigint_pow(a, a_tag, b, b_tag, out_tag);
    }
    bool a_int = a_tag == PYIB_TAG_INT || a_tag == PYIB_TAG_BOOL;
    bool b_int = b_tag == PYIB_TAG_INT || b_tag == PYIB_TAG_BOOL;
    if (a_int && b_int && b >= 0.0) {
        /* Fast path for small integer powers that fit within 2^53-1;
         * promote seamlessly to arbitrary-precision BigInt on overflow. */
        if (b < 9007199254740992.0) {
            uint64_t e = (uint64_t)b;
            double result = 1.0;
            double base = a;
            bool overflow = false;
            while (e > 0) {
                if (e & 1) {
                    double prod = result * base;
                    if (prod >= 9007199254740992.0 || prod <= -9007199254740992.0) {
                        overflow = true;
                        break;
                    }
                    result = prod;
                }
                e >>= 1;
                if (e > 0) {
                    double sq = base * base;
                    if (sq >= 9007199254740992.0 || sq <= -9007199254740992.0) {
                        overflow = true;
                        break;
                    }
                    base = sq;
                }
            }
            if (!overflow) {
                *out_tag = PYIB_TAG_INT;
                return result;
            }
        }
        return pyib_bigint_pow(a, a_tag, b, b_tag, out_tag);
    }

    *out_tag = PYIB_TAG_FLOAT;
    if (a == 0.0 && b < 0.0) {
        pyib_trap_math("zero to a negative power");
    }
    /* A negative base with a *fractional* exponent is a complex number in
     * CPython; a negative base with an integral float exponent is a real one
     * (`pow(-2, 2.0)` is 4.0), which libm answers. */
    if (a < 0.0 && b != floor(b)) {
        pyib_trap_math("pow() of a negative base to a fractional exponent is "
                       "a complex number, which pyib does not have");
    }
    return pow(a, b);
}

/* ----------------------------------------------------------------- divmod */

/* `divmod(a, b)`: fresh quotient/remainder tuple. Integer results are computed
 * together without passing through floating arithmetic, and may have different
 * physical tags. Allocation accounting never collects inside this call. */
double pyib_divmod_value(double a, int32_t a_tag, double b, int32_t b_tag) {
    bool a_integer = a_tag == PYIB_TAG_INT || a_tag == PYIB_TAG_BOOL || a_tag == PYIB_TAG_BIGINT;
    bool b_integer = b_tag == PYIB_TAG_INT || b_tag == PYIB_TAG_BOOL || b_tag == PYIB_TAG_BIGINT;
    if (a_integer && b_integer) {
        int32_t quotient_tag, remainder_tag;
        double remainder;
        double quotient = pyib_int_divmod(a, a_tag, b, b_tag,
                                          &quotient_tag, &remainder, &remainder_tag);
        double pair = pyib_list_new();
        pyib_list_append(pair, quotient, quotient_tag);
        pyib_list_append(pair, remainder, remainder_tag);
        return pair;
    }
    if (a_tag == PYIB_TAG_BIGINT || b_tag == PYIB_TAG_BIGINT)
        pyib_trap_math("BigInt mixed-float divmod is not supported yet");
    if (!(a_integer || a_tag == PYIB_TAG_FLOAT) || !(b_integer || b_tag == PYIB_TAG_FLOAT))
        pyib_trap_math("divmod requires numeric operands");
    if (b == 0.0) {
        pyib_trap_math("division by zero");
    }
    double q = floor(a / b);
    double r = a - q * b;
    int32_t element_tag = PYIB_TAG_FLOAT;
    double pair = pyib_list_new();
    pyib_list_append(pair, q, element_tag);
    pyib_list_append(pair, r, element_tag);
    return pair;
}

/* ------------------------------------------------------- enumerate and zip */

/* Materialise an iterable whose tag the compiler could not settle into a fresh
 * list, so `enumerate(xs)` and friends can walk it with the list tables they
 * already read. Dispatches on the tag the value carries: sequences copy,
 * dicts give their keys, sets their members, strings their characters, ranges
 * their numbers. A generator cannot be drained here -- stepping one is emitted
 * code, not C -- and anything else was never iterable, which is a trap rather
 * than a silent empty list. */
double pyib_iterable_to_list(double value, int32_t tag) {
    /* A dict subclass instance iterates its base dict's keys. */
    if (tag == PYIB_TAG_OBJECT && !isnan(pyib_dict_base(value, tag))) {
        value = pyib_dict_base(value, tag);
        tag = PYIB_TAG_DICT;
    }
    /* A list subclass instance iterates its base list. */
    if (tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        double base = pyib_builtin_base(value, tag, &base_tag);
        if (!isnan(base)) { value = base; tag = base_tag; }
    }
    switch (tag) {
    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
    case PYIB_TAG_BYTES:
    case PYIB_TAG_BYTEARRAY:
        return pyib_list_copy(value, false);
    case PYIB_TAG_MEMORYVIEW: {
        int32_t st = 0; double msg = 0;
        return pyib_mv_copy_list(value, &st, &msg);
    }
    case PYIB_TAG_SET:
        return pyib_set_to_list(value);
    case PYIB_TAG_ENUM:
        return pyib_enum_members_of(value);
    case PYIB_TAG_CLASS: {
        double members = pyib_enum_class_members(value);
        if (members >= 0) return members;
        pyib_trap_math("cannot iterate a value of this type");
        return pyib_list_new();
    }
    case PYIB_TAG_RANGE: {
        int32_t id = pyib_range_index(value);
        double start = pyib_range_starts[id];
        double end = pyib_range_ends[id];
        double step = pyib_range_steps[id];
        double out = pyib_list_new();
        /* The same walk `for k in nums` emits, and the reason the elements are
         * ints: iteration tags a range's items `TAG_INT` too. A range whose
         * step is zero cannot exist -- the compiler refuses the construct --
         * so both loops terminate. */
        if (step > 0) {
            for (double v = start; v < end; v += step) {
                pyib_list_append(out, v, PYIB_TAG_INT);
            }
        } else {
            for (double v = start; v > end; v += step) {
                pyib_list_append(out, v, PYIB_TAG_INT);
            }
        }
        return out;
    }
    case PYIB_TAG_DICT: {
        int32_t dict = pyib_dict_index(value);
        int32_t length = pyib_dict_lengths[dict];
        const double *keys = pyib_dict_key_values[dict];
        const int32_t *key_tags = pyib_dict_key_tags[dict];
        double out = pyib_list_new();
        for (int32_t i = 0; i < length; i++) {
            pyib_list_append(out, keys[i], key_tags[i]);
        }
        return out;
    }
    /* An array walks its leading axis, as `for v in a` does on a settled
     * array: NumPy scalars from a 1-D array, row views from a deeper one. */
    case PYIB_TAG_ARRAY: {
        int32_t ndim = pyib_array_ndim(value);
        if (ndim == 0) pyib_array_trap("iteration over a 0-d array");
        int64_t count = (int64_t)pyib_array_shape_at(value, 0);
        double out = pyib_list_new();
        for (int64_t i = 0; i < count; i++) {
            double item = ndim == 1 ? pyib_array_scalar_element(value, (double)i)
                                    : pyib_array_row(value, (double)i);
            pyib_list_append(out, item, PYIB_TAG_ARRAY);
        }
        return out;
    }
    case PYIB_TAG_STRING: {
        int32_t length = pyib_str_char_count(value);
        double out = pyib_list_new();
        for (int32_t i = 0; i < length; i++) {
            pyib_list_append(out, pyib_str_char_at(value, i), PYIB_TAG_STRING);
        }
        return out;
    }
    default:
        pyib_trap_math("cannot iterate a value of this type");
        return pyib_list_new();
    }
}

/* `s.encode()` / `s.encode("utf-8")`: the str's own UTF-8 bytes, as a
 * `bytes` value (a list row of small ints, `PYIB_TAG_BYTES`). */
double pyib_str_encode_utf8(double text) {
    const unsigned char *data = (const unsigned char *)pyib_str_buffer(text);
    int32_t length = pyib_str_length(text);
    double out = pyib_list_new_reserved(length);
    for (int32_t i = 0; i < length; i++) pyib_list_append(out, (double)data[i], PYIB_TAG_INT);
    return out;
}

/* `dict(x)`: a copy of a dict, or a dict built from an iterable of pairs.
 * Each element must be a two-item sequence -- a tuple, a list or a two-
 * character str, as CPython accepts. Otherwise `*status` is -1 (ValueError,
 * wrong length) or -2 (TypeError, not a sequence) and `*message` holds the
 * text, CPython's word for word. Later pairs replace earlier keys. */
double pyib_dict_from(double value, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_OBJECT && !isnan(pyib_dict_base(value, tag))) {
        value = pyib_dict_base(value, tag);
        tag = PYIB_TAG_DICT;
    }
    double out = pyib_dict_new();
    if (tag == PYIB_TAG_DICT) {
        pyib_dict_update(out, value);
        return out;
    }
    double items = pyib_iterable_borrow(value, tag);
    int32_t list = pyib_list_index(items);
    int32_t length = pyib_list_lengths[list];
    for (int32_t i = 0; i < length; i++) {
        double item = pyib_list_value_ptrs[list][i];
        int32_t item_tag = pyib_list_tag_ptrs[list][i];
        char text[160];
        double key, val;
        int32_t key_tag, val_tag;
        if (item_tag == PYIB_TAG_LIST || item_tag == PYIB_TAG_TUPLE) {
            int32_t pair = pyib_list_index(item);
            int32_t count = pyib_list_lengths[pair];
            if (count != 2) {
                snprintf(text, sizeof text,
                         "dictionary update sequence element #%d has length %d; 2 is required", i, count);
                *status = -1;
                *message = pyib_str_new(text, (int32_t)strlen(text));
                return out;
            }
            key = pyib_list_value_ptrs[pair][0];
            key_tag = pyib_list_tag_ptrs[pair][0];
            val = pyib_list_value_ptrs[pair][1];
            val_tag = pyib_list_tag_ptrs[pair][1];
        } else if (item_tag == PYIB_TAG_STRING) {
            int32_t count = pyib_str_char_count(item);
            if (count != 2) {
                snprintf(text, sizeof text,
                         "dictionary update sequence element #%d has length %d; 2 is required", i, count);
                *status = -1;
                *message = pyib_str_new(text, (int32_t)strlen(text));
                return out;
            }
            key = pyib_str_char_at(item, 0);
            val = pyib_str_char_at(item, 1);
            key_tag = val_tag = PYIB_TAG_STRING;
        } else {
            /* 3.14 and later report the element's failed iteration. */
            snprintf(text, sizeof text, "object is not iterable");
            *status = -2;
            *message = pyib_str_new(text, (int32_t)strlen(text));
            return out;
        }
        pyib_dict_store(out, key, key_tag, val, val_tag);
    }
    return out;
}

/* The same materialisation, minus the copy when the value already *is* a list.
 *
 * Every builtin that reaches here only reads what it walks: `sorted` and
 * `sorted(key=)` copy before they sort, `list`/`tuple`/`reversed` copy on the
 * way out, and the rest -- `sum`, `any`, `all`, `min`, `max`, `set`,
 * `frozenset`, `enumerate`, `zip` -- never write to the source at all. So a
 * list handed to one of them is walked where it lies, and the copy this saves
 * is the whole cost of `for i, x in enumerate(xs)` when the tag did not
 * settle: one full duplicate of the list per call.
 *
 * Only `PYIB_TAG_LIST` passes through. A tuple's payload indexes its own
 * table, so it still copies into the list every caller here reads. And the two
 * builtins that run *user code* while the walk is live -- `map`, and `sorted`
 * with a `key` -- keep the copy: a callback that appends to the source must
 * not be able to move the block being walked. */
double pyib_iterable_borrow(double value, int32_t tag) {
    if (tag == PYIB_TAG_LIST) {
        return value;
    }
    return pyib_iterable_to_list(value, tag);
}

/* `enumerate(xs)`: a fresh list of `(index, element)` tuples, indices as
 * ints. The same shape `pyib_dict_items` builds for `.items()`: a fresh pair
 * list per element, appended under the tuple tag. */
double pyib_enumerate(double id) {
    int32_t list = pyib_list_index(id);
    int32_t length = pyib_list_lengths[list];
    double out = pyib_list_new();
    for (int32_t i = 0; i < length; i++) {
        /* Re-read the source columns each pass: appending to `out` grows the
         * outer table, and `pyib_list_new` inside the loop does too -- the
         * same re-read `pyib_list_extend` makes. */
        double element = pyib_list_value_ptrs[list][i];
        int32_t element_tag = pyib_list_tag_ptrs[list][i];
        double pair = pyib_list_new();
        pyib_list_append(pair, (double)i, PYIB_TAG_INT);
        pyib_list_append(pair, element, element_tag);
        pyib_list_append(out, pair, PYIB_TAG_TUPLE);
    }
    return out;
}

/* `zip(xs, ys)`: a fresh list of `(x, y)` tuples, truncated to the shorter
 * argument -- which is `min` of the two lengths, so the longer one's tail is
 * simply never visited. */
double pyib_zip2(double lhs, double rhs) {
    int32_t a = pyib_list_index(lhs);
    int32_t b = pyib_list_index(rhs);
    int32_t alen = pyib_list_lengths[a];
    int32_t blen = pyib_list_lengths[b];
    int32_t length = alen < blen ? alen : blen;
    double out = pyib_list_new();
    for (int32_t i = 0; i < length; i++) {
        double pair = pyib_list_new();
        pyib_list_append(pair, pyib_list_value_ptrs[a][i], pyib_list_tag_ptrs[a][i]);
        pyib_list_append(pair, pyib_list_value_ptrs[b][i], pyib_list_tag_ptrs[b][i]);
        pyib_list_append(out, pair, PYIB_TAG_TUPLE);
    }
    return out;
}

/* -------------------------------------------------------------------- hex */

/* `hex(i)`: the lowercase `0x`-prefixed rendering, as a fresh string id, with
 * CPython's sign spelling: `hex(-42)` is `-0x2a`, the sign outside the
 * prefix. The value is an int payload, exact within 2^53, so the int64
 * conversion cannot lose anything. */
double pyib_hex_value(double value) {
    int64_t n = (int64_t)value;
    char buffer[3 + 14 + 1];
    int32_t written;
    if (n < 0) {
        buffer[0] = '-';
        buffer[1] = '0';
        buffer[2] = 'x';
        written = 3 +
                  snprintf(buffer + 3, sizeof(buffer) - 3, "%llx",
                           (unsigned long long)(-(n)));
    } else {
        written = snprintf(buffer, sizeof(buffer), "0x%llx", (unsigned long long)n);
    }
    return pyib_str_new(buffer, written);
}

/* ---------------------------------------------------------------- isinstance */

/* `isinstance(x, cls)`, as a bool payload. `cls` is a class *value*, whose
 * payload is the compile-time class index; `x` is any value, and anything
 * that is not a live instance is simply false -- CPython's answer for
 * `isinstance(5, cls)` is False, not an error.
 *
 * The hierarchy is the generated module's table: `pyib_user_class_bases` holds
 * each class's *direct* bases, so a grandchild's check walks the chain
 * transitively, exactly as CPython walks the MRO. */
static bool class_has_base(int32_t class_index, int32_t want) {
    if (class_index < 0 || class_index >= pyib_user_class_count) {
        return false;
    }
    int32_t at = pyib_user_class_bases_offsets[class_index];
    for (;;) {
        int32_t base = pyib_user_class_bases[at++];
        if (base == -1) {
            return false;
        }
        if (base == want || class_has_base(base, want)) {
            return true;
        }
    }
}

static int32_t *abc_reg_abcs = NULL;
static int32_t *abc_reg_subs = NULL;
static int32_t abc_reg_count = 0;
static int32_t abc_reg_cap = 0;

static bool builtin_matches_base(int32_t actual, int32_t sub) {
    if (actual == sub) return true;
    if (actual == PYIB_TYPE_BOOL && sub == PYIB_TYPE_INT) return true;
    if ((actual == PYIB_TYPE_DEFAULTDICT || actual == PYIB_TYPE_COUNTER ||
         actual == PYIB_TYPE_ORDEREDDICT) && sub == PYIB_TYPE_DICT) {
        return true;
    }
    return false;
}

static bool abc_is_virtual_subclass(int32_t actual, int32_t want) {
    for (int32_t i = 0; i < abc_reg_count; i++) {
        int32_t abc = abc_reg_abcs[i];
        int32_t sub = abc_reg_subs[i];
        if ((abc == want || class_has_base(abc, want))
            && (builtin_matches_base(actual, sub) || class_has_base(actual, sub))) {
            return true;
        }
    }
    return false;
}

double pyib_abc_register(double abc, int32_t abc_tag, double sub, int32_t sub_tag) {
    if (abc_tag != PYIB_TAG_CLASS || sub_tag != PYIB_TAG_CLASS) {
        return sub;
    }
    int32_t abc_id = (int32_t)abc;
    int32_t sub_id = (int32_t)sub;
    for (int32_t i = 0; i < abc_reg_count; i++) {
        if (abc_reg_abcs[i] == abc_id && abc_reg_subs[i] == sub_id) {
            return sub;
        }
    }
    if (abc_reg_count >= abc_reg_cap) {
        int32_t cap = abc_reg_cap ? abc_reg_cap * 2 : 16;
        abc_reg_abcs = realloc(abc_reg_abcs, (size_t)cap * sizeof(int32_t));
        abc_reg_subs = realloc(abc_reg_subs, (size_t)cap * sizeof(int32_t));
        abc_reg_cap = cap;
    }
    abc_reg_abcs[abc_reg_count] = abc_id;
    abc_reg_subs[abc_reg_count] = sub_id;
    abc_reg_count++;
    return sub;
}

double pyib_class_is(double value, int32_t tag, double class_payload) {
    int32_t enum_kind = tag == PYIB_TAG_ENUM ? pyib_enum_kind_of(value) : -1;
    switch ((int32_t)class_payload) {
    case PYIB_TYPE_STR: return tag == PYIB_TAG_STRING || enum_kind == 2;
    case PYIB_TYPE_INT:
        return tag == PYIB_TAG_INT || tag == PYIB_TAG_BIGINT || tag == PYIB_TAG_BOOL || enum_kind == 1 || enum_kind == 4;
    case PYIB_TYPE_FLOAT:
        return tag == PYIB_TAG_FLOAT ||
               (tag == PYIB_TAG_ARRAY && pyib_array_is_scalar(value) &&
                pyib_array_dtype(value) == PYIB_DTYPE_F64);
    case PYIB_TYPE_BOOL: return tag == PYIB_TAG_BOOL;
    case PYIB_TYPE_TUPLE: return tag == PYIB_TAG_TUPLE;
    case PYIB_TYPE_LIST: {
        int32_t base_tag = 0;
        return tag == PYIB_TAG_LIST || (!isnan(pyib_builtin_base(value, tag, &base_tag)) && base_tag == PYIB_TAG_LIST);
    }
    case PYIB_TYPE_DICT: return tag == PYIB_TAG_DICT || !isnan(pyib_dict_base(value, tag));
    case PYIB_TYPE_DEFAULTDICT: case PYIB_TYPE_COUNTER: case PYIB_TYPE_ORDEREDDICT: {
        /* An OrderedDict subclass instance's base row carries the kind. */
        double base = tag == PYIB_TAG_OBJECT ? pyib_dict_base(value, tag) : NAN;
        if (!isnan(base)) return pyib_dict_class(base) == class_payload;
        return tag == PYIB_TAG_DICT && pyib_dict_class(value) == class_payload;
    }
    case PYIB_TYPE_SET: return tag == PYIB_TAG_SET && !pyib_set_is_frozen(value);
    case PYIB_TYPE_FROZENSET: return tag == PYIB_TAG_SET && pyib_set_is_frozen(value);
    case PYIB_TYPE_BYTES: return tag == PYIB_TAG_BYTES;
    case PYIB_TYPE_BYTEARRAY: return tag == PYIB_TAG_BYTEARRAY;
    case PYIB_TYPE_MEMORYVIEW: return tag == PYIB_TAG_MEMORYVIEW;
    case PYIB_TYPE_RANGE: return tag == PYIB_TAG_RANGE;
    case PYIB_TYPE_SLICE: return tag == PYIB_TAG_SLICE;
    case PYIB_TYPE_OBJECT: return 1.0;
    case PYIB_TYPE_COMPLEX: return tag == PYIB_TAG_COMPLEX;
    case PYIB_TYPE_NONE: return tag == PYIB_TAG_NONE;
    case PYIB_TYPE_NOTIMPLEMENTED: return tag == PYIB_TAG_NOTIMPLEMENTED;
    case PYIB_TYPE_NDARRAY: return tag == PYIB_TAG_ARRAY && !pyib_array_is_scalar(value);
    case PYIB_TYPE_FUNCTION: return tag == PYIB_TAG_FUNCTION || tag == PYIB_TAG_CLOSURE;
    }
    if (tag == PYIB_TAG_STRING) {
        int32_t actual = pyib_str_type_id(value);
        int32_t want = (int32_t)class_payload;
        return actual == want || class_has_base(actual, want)
               || abc_is_virtual_subclass(actual, want)
               || abc_is_virtual_subclass(PYIB_TYPE_STR, want);
    }
    if (tag == PYIB_TAG_TUPLE) {
        int32_t actual = pyib_tuple_type_id(value);
        int32_t want = (int32_t)class_payload;
        if (actual >= 0 && (actual == want || class_has_base(actual, want)
                            || abc_is_virtual_subclass(actual, want))) {
            return 1.0;
        }
        return abc_is_virtual_subclass(PYIB_TYPE_TUPLE, want) ? 1.0 : 0.0;
    }
    if (tag == PYIB_TAG_ENUM) {
        int32_t actual = (int32_t)((uint32_t)(int64_t)value >> 16);
        int32_t want = (int32_t)class_payload;
        return actual == want || class_has_base(actual, want)
               || abc_is_virtual_subclass(actual, want);
    }
    if (tag != PYIB_TAG_OBJECT) {
        if (abc_reg_count == 0) return 0.0;
        int32_t bid = -1;
        switch (tag) {
        case PYIB_TAG_LIST: bid = PYIB_TYPE_LIST; break;
        case PYIB_TAG_DICT: {
            double cls = pyib_dict_class(value);
            bid = cls >= PYIB_BUILTIN_TYPE_BASE ? (int32_t)cls : PYIB_TYPE_DICT;
            break;
        }
        case PYIB_TAG_BYTES: bid = PYIB_TYPE_BYTES; break;
        case PYIB_TAG_BYTEARRAY: bid = PYIB_TYPE_BYTEARRAY; break;
        case PYIB_TAG_MEMORYVIEW: bid = PYIB_TYPE_MEMORYVIEW; break;
        case PYIB_TAG_RANGE: bid = PYIB_TYPE_RANGE; break;
        case PYIB_TAG_SET: bid = pyib_set_is_frozen(value) ? PYIB_TYPE_FROZENSET : PYIB_TYPE_SET; break;
        case PYIB_TAG_INT:
        case PYIB_TAG_BIGINT: bid = PYIB_TYPE_INT; break;
        case PYIB_TAG_BOOL: bid = PYIB_TYPE_BOOL; break;
        case PYIB_TAG_FLOAT: bid = PYIB_TYPE_FLOAT; break;
        case PYIB_TAG_COMPLEX: bid = PYIB_TYPE_COMPLEX; break;
        case PYIB_TAG_NONE: bid = PYIB_TYPE_NONE; break;
        case PYIB_TAG_SLICE: bid = PYIB_TYPE_SLICE; break;
        case PYIB_TAG_FUNCTION:
        case PYIB_TAG_CLOSURE: bid = PYIB_TYPE_FUNCTION; break;
        case PYIB_TAG_ARRAY: bid = pyib_array_is_scalar(value) ? PYIB_TYPE_FLOAT : PYIB_TYPE_NDARRAY; break;
        default: break;
        }
        return (bid >= 0 && abc_is_virtual_subclass(bid, (int32_t)class_payload)) ? 1.0 : 0.0;
    }
    /* A dead instance: the row is on the object free list, so its class is
     * negative -- "no such instance", and not this class. */
    int32_t id = pyib_id_index_checked(value, "object", pyib_next_object_id,
                                       pyib_object_gens);
    if (pyib_object_class[id] < 0) {
        return 0.0;
    }
    int32_t want = (int32_t)class_payload;
    if (pyib_object_class[id] == want || class_has_base(pyib_object_class[id], want)) {
        return 1.0;
    }
    return abc_is_virtual_subclass(pyib_object_class[id], want) ? 1.0 : 0.0;
}

const char *pyib_builtin_type_name(double class_payload) {
    switch ((int32_t)class_payload) {
    case PYIB_TYPE_STR: return "str";
    case PYIB_TYPE_INT: return "int";
    case PYIB_TYPE_FLOAT: return "float";
    case PYIB_TYPE_BOOL: return "bool";
    case PYIB_TYPE_TUPLE: return "tuple";
    case PYIB_TYPE_LIST: return "list";
    case PYIB_TYPE_DICT: return "dict";
    case PYIB_TYPE_SET: return "set";
    case PYIB_TYPE_FROZENSET: return "frozenset";
    case PYIB_TYPE_BYTES: return "bytes";
    case PYIB_TYPE_BYTEARRAY: return "bytearray";
    case PYIB_TYPE_MEMORYVIEW: return "memoryview";
    case PYIB_TYPE_MODULE: return "module";
    case PYIB_TYPE_RANGE: return "range";
    case PYIB_TYPE_SLICE: return "slice";
    case PYIB_TYPE_OBJECT: return "object";
    case PYIB_TYPE_COMPLEX: return "complex";
    case PYIB_TYPE_NONE: return "NoneType";
    case PYIB_TYPE_NOTIMPLEMENTED: return "NotImplementedType";
    case PYIB_TYPE_NDARRAY: return "ndarray";
    case PYIB_TYPE_FUNCTION: return "function";
    case PYIB_TYPE_DEFAULTDICT: return "defaultdict";
    case PYIB_TYPE_COUNTER: return "Counter";
    case PYIB_TYPE_ORDEREDDICT: return "OrderedDict";
    default: return NULL;
    }
}

/* Class identity for native scalars and user instances. Unsupported native
 * layouts must never be read as rows in the object or string tables. */
double pyib_instance_class(double value, int32_t tag) {
    switch (tag) {
    case PYIB_TAG_STRING: return pyib_str_type_id(value);
    case PYIB_TAG_TUPLE: {
        int32_t actual = pyib_tuple_type_id(value);
        if (actual >= 0) return actual;
        return PYIB_TYPE_TUPLE;
    }
    case PYIB_TAG_INT:
    case PYIB_TAG_BIGINT: return PYIB_TYPE_INT;
    case PYIB_TAG_FLOAT: return PYIB_TYPE_FLOAT;
    case PYIB_TAG_BOOL: return PYIB_TYPE_BOOL;
    case PYIB_TAG_ENUM: return (uint32_t)(int64_t)value >> 16;
    case PYIB_TAG_OBJECT: {
        int32_t row = pyib_id_index_checked(value, "object", pyib_next_object_id, pyib_object_gens);
        return pyib_object_class[row];
    }
    case PYIB_TAG_LIST: return PYIB_TYPE_LIST;
    case PYIB_TAG_DICT: return pyib_dict_class(value);
    case PYIB_TAG_SET: return pyib_set_is_frozen(value) ? PYIB_TYPE_FROZENSET : PYIB_TYPE_SET;
    case PYIB_TAG_BYTES: return PYIB_TYPE_BYTES;
    case PYIB_TAG_BYTEARRAY: return PYIB_TYPE_BYTEARRAY;
    case PYIB_TAG_MEMORYVIEW: return PYIB_TYPE_MEMORYVIEW;
    case PYIB_TAG_MODULE: return PYIB_TYPE_MODULE;
    case PYIB_TAG_RANGE: return PYIB_TYPE_RANGE;
    case PYIB_TAG_SLICE: return PYIB_TYPE_SLICE;
    case PYIB_TAG_COMPLEX: return PYIB_TYPE_COMPLEX;
    case PYIB_TAG_NONE: return PYIB_TYPE_NONE;
    case PYIB_TAG_NOTIMPLEMENTED: return PYIB_TYPE_NOTIMPLEMENTED;
    case PYIB_TAG_FUNCTION: case PYIB_TAG_CLOSURE: return PYIB_TYPE_FUNCTION;
    case PYIB_TAG_ARRAY:
        /* A NumPy scalar's class is its dtype's (`float64`), which has no
         * identity here yet. */
        if (!pyib_array_is_scalar(value)) return PYIB_TYPE_NDARRAY;
        fputs("pyib: the class of a NumPy scalar is not supported\n", stderr);
        exit(1);
    default:
        fputs("pyib: __class__ of this native value is not supported\n", stderr);
        exit(1);
    }
}

double pyib_builtin_type_attr(double class_payload, int32_t attribute) {
    const char *name = pyib_builtin_type_name(class_payload);
    if (!name) { fputs("pyib: invalid built-in type identity\n", stderr); exit(1); }
    int32_t which = (int32_t)class_payload;
    const char *module = which == PYIB_TYPE_NDARRAY ? "numpy"
        : (which == PYIB_TYPE_DEFAULTDICT || which == PYIB_TYPE_COUNTER || which == PYIB_TYPE_ORDEREDDICT)
            ? "collections" : "builtins";
    const char *text = attribute == 2 ? module : name;
    return pyib_str_new(text, (int32_t)strlen(text));
}

double pyib_builtin_str(double value, int32_t tag) {
    switch (tag) {
    case PYIB_TAG_FLOAT: case PYIB_TAG_INT: case PYIB_TAG_BIGINT: case PYIB_TAG_BOOL:
    case PYIB_TAG_STRING: case PYIB_TAG_PATH: case PYIB_TAG_NONE: case PYIB_TAG_NOTIMPLEMENTED:
    case PYIB_TAG_EXCEPTION: case PYIB_TAG_ENUM: case PYIB_TAG_OBJECT:
    case PYIB_TAG_LIST: case PYIB_TAG_TUPLE: case PYIB_TAG_DICT:
    case PYIB_TAG_SET: case PYIB_TAG_RANGE:
        return pyib_str_of(value, tag);
    case PYIB_TAG_CLASS:
        return pyib_str_of(value, tag);
    }
    fputs("pyib: str() of this native value is not supported\n", stderr);
    exit(1);
}

double pyib_isinstance(double value, int32_t tag, double cls, int32_t cls_tag) {
    if (cls_tag == PYIB_TAG_CLASS) return pyib_class_is(value, tag, cls);
    if (cls_tag == PYIB_TAG_EXC_CLASS) {
        if (tag != PYIB_TAG_EXCEPTION) return 0.0;
        int32_t code = pyib_exc_codes[pyib_exc_index(value)];
        int32_t want = (int32_t)cls;
        while (code > 0 && code < pyib_exc_class_count) {
            if (code == want) return 1.0;
            code = pyib_exc_parents[code];
        }
        return 0.0;
    }
    if (cls_tag == PYIB_TAG_TUPLE) {
        int32_t row = pyib_id_index_checked(cls, "list", pyib_next_list_id, pyib_list_gens);
        for (int32_t i = 0; i < pyib_list_lengths[row]; ++i) {
            double matches = pyib_isinstance(value, tag, pyib_list_value_ptrs[row][i], pyib_list_tag_ptrs[row][i]);
            if (matches != 0.0) return matches; /* Including an invalid member. */
        }
        return 0.0;
    }
    return -1.0;
}

/* What CPython's uncaught error ends with, for a program that has no exception
 * handling to raise into: `kind` -1 prints `value_error` (the ValueError, or
 * the subclass CPython would name), -2 prints TypeError. */
void pyib_fail_status(int32_t kind, const char *value_error, int32_t value_error_length,
                      double message) {
    fflush(stdout);
    if (kind == -2) {
        fputs("TypeError", stderr);
    } else if (kind == -3) {
        fputs("IndexError", stderr);
    } else if (kind == -4) {
        fputs("KeyError", stderr);
    } else if (kind == -5) {
        fputs("AttributeError", stderr);
    } else {
        fwrite(value_error, 1, (size_t)value_error_length, stderr);
    }
    fprintf(stderr, ": %.*s\n", (int)pyib_str_length(message), pyib_str_buffer(message));
    exit(1);
}

/* `bytes()`, `bytes(n)`, `bytes(iterable of ints)` -- a `PYIB_TAG_BYTES` row,
 * which is a list of small ints. `tag` NONE is the no-argument form. Errors
 * set `*status` to -1 (ValueError) or -2 (TypeError) with CPython's text. */
double pyib_bytes_from(double value, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    const char *error = NULL;
    int32_t kind = -2;
    if (tag == PYIB_TAG_NONE) return pyib_list_new();
    if (tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL) {
        if (value < 0) {
            error = "negative count";
            kind = -1;
        } else if (value > 2147483647.0) {
            pyib_trap_math("bytes(n): a count this large is not supported");
        } else {
            int32_t count = (int32_t)value;
            double out = pyib_list_new_reserved(count);
            for (int32_t i = 0; i < count; i++) pyib_list_append(out, 0.0, PYIB_TAG_INT);
            return out;
        }
    } else if (tag == PYIB_TAG_STRING) {
        error = "string argument without an encoding";
    } else if (tag == PYIB_TAG_FLOAT) {
        error = "cannot convert 'float' object to bytes";
    }
    if (!error) {
        double items = pyib_iterable_borrow(value, tag);
        int32_t list = pyib_list_index(items);
        int32_t length = pyib_list_lengths[list];
        double out = pyib_list_new_reserved(length);
        for (int32_t i = 0; i < length; i++) {
            double item = pyib_list_value_ptrs[list][i];
            int32_t item_tag = pyib_list_tag_ptrs[list][i];
            if (item_tag != PYIB_TAG_INT && item_tag != PYIB_TAG_BOOL) {
                error = item_tag == PYIB_TAG_STRING ? "'str' object cannot be interpreted as an integer"
                      : item_tag == PYIB_TAG_FLOAT ? "'float' object cannot be interpreted as an integer"
                      : "an element cannot be interpreted as an integer";
                kind = -2;
                break;
            }
            if (item < 0 || item > 255) {
                error = "bytes must be in range(0, 256)";
                kind = -1;
                break;
            }
            pyib_list_append(out, item, PYIB_TAG_INT);
        }
        if (!error) return out;
    }
    *status = kind;
    *message = pyib_str_new(error, (int32_t)strlen(error));
    return pyib_list_new();
}

/* `b.decode("utf-8", errors)`: `mode` 0 strict, 1 replace, 2 ignore. Follows
 * CPython's UTF-8 decoder byte for byte: the same well-formedness table
 * (no overlongs, no surrogates, nothing past U+10FFFF), the same maximal
 * invalid run replaced by one U+FFFD, and, when strict, the same
 * UnicodeDecodeError text in `*message` with `*status` -1. */
double pyib_bytes_decode_utf8(double bytes, int32_t mode, int32_t *status, double *message) {
    *status = 0;
    int32_t list = pyib_list_index(bytes);
    int32_t length = pyib_list_lengths[list];
    const double *values = pyib_list_value_ptrs[list];
    char *out = malloc((size_t)length * 3 + 1);
    if (!out) pyib_trap_math("bytes.decode: out of memory");
    int32_t written = 0;
    for (int32_t i = 0; i < length;) {
        uint32_t b = (uint32_t)values[i];
        if (b < 0x80) {
            out[written++] = (char)b;
            i++;
            continue;
        }
        int32_t need = 0;
        uint32_t low = 0x80, high = 0xBF;
        if (b >= 0xC2 && b <= 0xDF) need = 1;
        else if (b == 0xE0) { need = 2; low = 0xA0; }
        else if ((b >= 0xE1 && b <= 0xEC) || b == 0xEE || b == 0xEF) need = 2;
        else if (b == 0xED) { need = 2; high = 0x9F; }
        else if (b == 0xF0) { need = 3; low = 0x90; }
        else if (b >= 0xF1 && b <= 0xF3) need = 3;
        else if (b == 0xF4) { need = 3; high = 0x8F; }
        const char *reason = NULL;
        int32_t bad_end = i + 1;
        if (!need) {
            reason = "invalid start byte";
        } else {
            int32_t k = 1;
            for (; k <= need; k++) {
                if (i + k >= length) { reason = "unexpected end of data"; bad_end = length; break; }
                uint32_t c = (uint32_t)values[i + k];
                uint32_t lo = k == 1 ? low : 0x80, hi = k == 1 ? high : 0xBF;
                if (c < lo || c > hi) { reason = "invalid continuation byte"; bad_end = i + k; break; }
            }
            if (!reason) {
                for (int32_t m = 0; m <= need; m++) out[written++] = (char)values[i + m];
                i += need + 1;
                continue;
            }
        }
        if (mode == 0) {
            char text[160];
            if (bad_end - i == 1) {
                snprintf(text, sizeof text, "'utf-8' codec can't decode byte 0x%02x in position %d: %s",
                         b, i, reason);
            } else {
                snprintf(text, sizeof text, "'utf-8' codec can't decode bytes in position %d-%d: %s",
                         i, bad_end - 1, reason);
            }
            free(out);
            *status = -1;
            *message = pyib_str_new(text, (int32_t)strlen(text));
            return pyib_str_new("", 0);
        }
        if (mode == 1) {
            out[written++] = (char)0xEF;
            out[written++] = (char)0xBF;
            out[written++] = (char)0xBD;
        }
        i = bad_end;
    }
    double result = pyib_str_new(out, written);
    free(out);
    return result;
}

/* `issubclass(cls, base)`: `base` a class value or a tuple of them. Builtin
 * identities compare by identity, with bool a subclass of int; user classes
 * walk the bases table. An exception class -- a builtin one, a user subclass,
 * or `type(e)` of a caught exception -- is a TAG_EXC_CLASS value holding its
 * class code, and walks the exception hierarchy `isinstance` walks; it is
 * never a subclass of an ordinary class, nor an ordinary class of it. */
static bool subclass_of(double cls, double base) {
    int32_t have = (int32_t)cls, want = (int32_t)base;
    if (have == want) return true;
    if (want == PYIB_TYPE_OBJECT) return true;
    if (have == PYIB_TYPE_BOOL && want == PYIB_TYPE_INT) return true;
    if (have >= PYIB_BUILTIN_TYPE_BASE) return abc_is_virtual_subclass(have, want);
    return class_has_base(have, want) || abc_is_virtual_subclass(have, want);
}

static bool exception_subclass_of(double cls, double base) {
    int32_t code = (int32_t)cls, want = (int32_t)base;
    while (code > 0 && code < pyib_exc_class_count) {
        if (code == want) return true;
        code = pyib_exc_parents[code];
    }
    return false;
}

static bool subclass_matches(double cls, int32_t tag, double base, int32_t base_tag) {
    if (base_tag == PYIB_TAG_CLASS && (int32_t)base == PYIB_TYPE_OBJECT) return true;
    if (base_tag != tag) return false;
    return tag == PYIB_TAG_EXC_CLASS ? exception_subclass_of(cls, base) : subclass_of(cls, base);
}

double pyib_issubclass(double cls, int32_t tag, double base, int32_t base_tag,
                       int32_t *status, double *message) {
    *status = 0;
    if (tag != PYIB_TAG_CLASS && tag != PYIB_TAG_EXC_CLASS) {
        const char *text = "issubclass() arg 1 must be a class";
        *status = -2;
        *message = pyib_str_new(text, (int32_t)strlen(text));
        return 0;
    }
    if (base_tag == PYIB_TAG_TUPLE) {
        int32_t list = pyib_list_index(base);
        for (int32_t i = 0; i < pyib_list_lengths[list]; i++) {
            if (subclass_matches(cls, tag, pyib_list_value_ptrs[list][i], pyib_list_tag_ptrs[list][i])) return 1;
        }
        return 0;
    }
    if (base_tag != PYIB_TAG_CLASS && base_tag != PYIB_TAG_EXC_CLASS) {
        const char *text = "issubclass() arg 2 must be a class, a tuple of classes, or a union";
        *status = -2;
        *message = pyib_str_new(text, (int32_t)strlen(text));
        return 0;
    }
    return subclass_matches(cls, tag, base, base_tag) ? 1 : 0;
}

/* `math.isclose(a, b, rel_tol=, abs_tol=)`, CPython's algorithm (including
 * its ValueError for a negative tolerance, reported here as a trap). */
double pyib_math_isclose(double a, double b, double rel_tol, double abs_tol) {
    if (rel_tol < 0.0 || abs_tol < 0.0) pyib_trap_math("tolerances must be non-negative");
    if (a == b) return 1.0;
    if (isinf(a) || isinf(b)) return 0.0;
    double diff = fabs(b - a);
    return (diff <= fabs(rel_tol * b) || diff <= fabs(rel_tol * a) || diff <= abs_tol) ? 1.0 : 0.0;
}

extern double pyib_array_scalar_value(double value);

double pyib_hex_tagged(double value, int32_t tag) {
    if (tag == PYIB_TAG_BIGINT) return pyib_bigint_hex(value);
    return pyib_hex_value(value);
}

double pyib_abs_tagged(double value, int32_t tag, int32_t *out_tag) {
    if (tag == PYIB_TAG_BIGINT) return pyib_bigint_abs(value, tag, out_tag);
    if (tag == PYIB_TAG_COMPLEX) {
        *out_tag = PYIB_TAG_FLOAT;
        return pyib_complex_abs(value);
    }
    if (tag == PYIB_TAG_FLOAT) {
        *out_tag = PYIB_TAG_FLOAT;
        return fabs(value);
    }
    *out_tag = PYIB_TAG_INT;
    return fabs(value);
}

static double int_invalid_literal_msg(double str_id, int32_t base) {
    double quoted = pyib_repr_of(str_id, PYIB_TAG_STRING);
    const char *qbuf = pyib_str_buffer(quoted);
    int32_t qlen = pyib_str_length(quoted);
    char prefix[64];
    int plen = snprintf(prefix, sizeof prefix, "invalid literal for int() with base %d: ", base);
    size_t total = (size_t)plen + (size_t)qlen;
    char *buf = malloc(total + 1);
    if (!buf) pyib_trap_math("out of memory");
    memcpy(buf, prefix, (size_t)plen);
    memcpy(buf + plen, qbuf, (size_t)qlen);
    buf[total] = '\0';
    double msg = pyib_str_new(buf, (int32_t)total);
    free(buf);
    return msg;
}

double pyib_int_convert(double value, int32_t tag, int32_t has_base,
                        double base_val, int32_t base_tag,
                        int32_t *out_tag, int32_t *out_status,
                        double *out_message) {
    *out_tag = PYIB_TAG_INT;
    *out_status = 0;
    *out_message = 0.0;
    if (has_base) {
        if (tag != PYIB_TAG_STRING) {
            const char *m = "int() can't convert non-string with explicit base";
            *out_status = -2;
            *out_message = pyib_str_new(m, (int32_t)strlen(m));
            return 0.0;
        }
        if (base_tag != PYIB_TAG_INT && base_tag != PYIB_TAG_BOOL) {
            pyib_trap_math("int() base must be an integer");
        }
        int32_t base = (int32_t)base_val;
        int32_t ok = 0;
        double res = pyib_bigint_parse_int(pyib_str_buffer(value), pyib_str_length(value), base, out_tag, &ok);
        if (ok < 0) {
            const char *m = "int() base must be >= 2 and <= 36, or 0";
            *out_status = -1;
            *out_message = pyib_str_new(m, (int32_t)strlen(m));
            return 0.0;
        }
        if (ok == 0) {
            *out_status = -1;
            *out_message = int_invalid_literal_msg(value, base);
            return 0.0;
        }
        return res;
    }
    switch (tag) {
    case PYIB_TAG_BIGINT:
        *out_tag = PYIB_TAG_BIGINT;
        return value;
    case PYIB_TAG_INT:
    case PYIB_TAG_BOOL:
        *out_tag = PYIB_TAG_INT;
        return value;
    case PYIB_TAG_FLOAT:
        return pyib_bigint_from_double(value, out_tag);
    case PYIB_TAG_STRING: {
        int32_t ok = 0;
        double res = pyib_bigint_parse_int(pyib_str_buffer(value), pyib_str_length(value), 10, out_tag, &ok);
        if (ok == 0) {
            *out_status = -1;
            *out_message = int_invalid_literal_msg(value, 10);
            return 0.0;
        }
        return res;
    }
    case PYIB_TAG_ARRAY: {
        double scalar = pyib_array_scalar_value(value);
        return pyib_bigint_from_double(scalar, out_tag);
    }
    default:
        pyib_trap_math("int(): unsupported operand type or conversion hook");
    }
}

double pyib_int_bitwise_checked(double lhs, int32_t lhs_tag,
                                double rhs, int32_t rhs_tag,
                                int32_t op, int32_t *out_tag,
                                int32_t *out_status) {
    *out_tag = PYIB_TAG_INT;
    *out_status = 0;
    bool lhs_int = lhs_tag == PYIB_TAG_INT || lhs_tag == PYIB_TAG_BOOL || lhs_tag == PYIB_TAG_BIGINT;
    bool rhs_int = rhs_tag == PYIB_TAG_INT || rhs_tag == PYIB_TAG_BOOL || rhs_tag == PYIB_TAG_BIGINT;
    if (!lhs_int || !rhs_int) {
        *out_status = 1;
        return 0.0;
    }
    if (op == 5 || op == 6) {
        bool neg = (rhs_tag == PYIB_TAG_BIGINT)
            ? (pyib_bigint_compare(rhs, rhs_tag, 0.0, PYIB_TAG_INT) < 0)
            : (rhs < 0.0);
        if (neg) {
            *out_status = 2;
            return 0.0;
        }
    }
    if (lhs_tag != PYIB_TAG_BIGINT && rhs_tag != PYIB_TAG_BIGINT) {
        if (op == 7) return (double)((int64_t)lhs & (int64_t)rhs);
        if (op == 8) return (double)((int64_t)lhs | (int64_t)rhs);
        if (op == 9) return (double)((int64_t)lhs ^ (int64_t)rhs);
        if (op == 6) return pyib_shift_value(lhs, rhs, true);
        if (op == 5 && rhs < 53.0) {
            double shifted = pyib_shift_value(lhs, rhs, false);
            if (fabs(shifted) <= 9007199254740991.0) return shifted;
        }
    }
    return pyib_int_binary(lhs, lhs_tag, rhs, rhs_tag, op, out_tag);
}
