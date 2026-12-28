/* Structural equality.
 *
 * This was `src/compiler/equality.rs`'s `emit_deep_equal_function`. Like the
 * printer next door it has to recurse at *runtime*, because an element's tag is
 * only known then -- emitting the nested dispatch inline would not terminate.
 *
 * The rule order below is load-bearing and matches `emit_runtime_equal`'s
 * compile-time cases exactly, so a comparison settled while emitting and the
 * same comparison settled here cannot disagree.
 */

#include "pyib_rt.h"
#include "sync.h"

#include <math.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
static const int32_t *exception_state;
void pyib_register_exception_state(const int32_t *state) { exception_state = state; }
bool pyib_exception_pending(void) {
    if (__builtin_expect(pyib_exec_uses_tls, 0)) {
        return pyib_exec_state_inline()->exc_type != 0;
    }
    return exception_state && *exception_state != 0;
}

/* Floats, ints and bools compare across tags, so `True == 1` and `1 == 1.0`
 * as in Python. All three keep their value in the payload as a double, so the
 * comparison is the payload compare it always was -- the split is of type, not
 * of storage.
 *
 * In pyib_rt.h, because a probe testing the same thing inline must be testing
 * the same predicate. This is the local spelling of it. */
#define is_numeric_tag pyib_is_numeric_tag

/* Two lists, or two tuples: same length, then element-wise. Elements recurse,
 * which is what makes nesting work.
 *
 * The emitted version ran the scan to completion even after a mismatch, because
 * its counted loop had no early exit -- it just stopped recursing. Returning
 * here is the same answer sooner: comparison has no side effects to preserve. */
static bool sequence_equal(double lhs, double rhs) {
    int32_t left = pyib_list_index(lhs);
    int32_t right = pyib_list_index(rhs);
    int32_t length = pyib_list_lengths[left];
    if (length != pyib_list_lengths[right]) {
        return false;
    }

    const double *left_values = pyib_list_value_ptrs[left];
    const int32_t *left_tags = pyib_list_tag_ptrs[left];
    const double *right_values = pyib_list_value_ptrs[right];
    const int32_t *right_tags = pyib_list_tag_ptrs[right];
    for (int32_t i = 0; i < length; i++) {
        if (!pyib_deep_equal(left_values[i], left_tags[i], right_values[i], right_tags[i])) {
            return false;
        }
    }
    return true;
}

/* Two dicts: same length, then every key of the left must appear in the right
 * with an equal value. Order does not matter, matching Python -- and equal
 * lengths plus unique keys are what make the one-way check enough. */
static bool dict_equal(double lhs, double rhs) {
    int32_t left = pyib_dict_index(lhs);
    int32_t right = pyib_dict_index(rhs);
    int32_t length = pyib_dict_lengths[left];
    if (length != pyib_dict_lengths[right]) {
        return false;
    }

    const double *keys = pyib_dict_key_values[left];
    const int32_t *key_tags = pyib_dict_key_tags[left];
    const double *left_values = pyib_dict_values[left];
    const int32_t *left_value_tags = pyib_dict_value_tags[left];
    const double *right_values = pyib_dict_values[right];
    const int32_t *right_value_tags = pyib_dict_value_tags[right];
    for (int32_t i = 0; i < length; i++) {
        int32_t found = pyib_dict_find(rhs, keys[i], key_tags[i]);
        if (found < 0) {
            return false;
        }
        if (!pyib_deep_equal(left_values[i], left_value_tags[i], right_values[found],
                             right_value_tags[found])) {
            return false;
        }
    }
    return true;
}

/* How two instances compare, when the program defines `__eq__`. Returns 1 for
 * True, 0 for False, or -1 when the receiver has no `__eq__` or returned
 * `NotImplemented` so the other operand gets its turn. */
static int32_t (*pyib_object_eq)(double, double, int32_t) = NULL;
/* Whether an instance is hashable, when the program says so explicitly. */
static void (*pyib_object_hash_check)(double) = NULL;

void pyib_register_object_eq(int32_t (*fn)(double, double, int32_t)) {
    pyib_object_eq = fn;
}

void pyib_register_object_hash_check(void (*fn)(double)) {
    pyib_object_hash_check = fn;
}

/* A class's `__hash__`: the emitted dispatch answers the method's int, or
 * NaN for a class without one (identity hashing). */
static double (*pyib_object_hash_fn)(double) = NULL;

void pyib_register_object_hash(double (*fn)(double)) {
    pyib_object_hash_fn = fn;
}

bool pyib_deep_equal(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag) {
    if (pyib_exception_pending()) return false;
    if (lhs_tag == PYIB_TAG_NUMPY_DTYPE || rhs_tag == PYIB_TAG_NUMPY_DTYPE)
        return pyib_numpy_dtype_equal(lhs, lhs_tag, rhs, rhs_tag);
    if (is_numeric_tag(lhs_tag) && is_numeric_tag(rhs_tag)) {
        return lhs == rhs;
    }
    if ((lhs_tag == PYIB_TAG_BIGINT || rhs_tag == PYIB_TAG_BIGINT) &&
        (lhs_tag == PYIB_TAG_BIGINT || is_numeric_tag(lhs_tag)) &&
        (rhs_tag == PYIB_TAG_BIGINT || is_numeric_tag(rhs_tag)))
        return pyib_bigint_compare(lhs, lhs_tag, rhs, rhs_tag) == 0;

    /* Container searches use identity before rich equality. The callback also
     * receives the other operand's tag: an instance may compare to an int,
     * string or any other Python value. */
    if (lhs_tag == rhs_tag && lhs == rhs) return true;
    if (pyib_object_eq != NULL) {
        if (lhs_tag == PYIB_TAG_OBJECT) {
            int32_t eq = pyib_object_eq(lhs, rhs, rhs_tag);
            if (eq >= 0) return eq != 0;
        }
        if (rhs_tag == PYIB_TAG_OBJECT) {
            int32_t eq = pyib_object_eq(rhs, lhs, lhs_tag);
            if (eq >= 0) return eq != 0;
        }
    }
    /* A dict or list subclass instance compares as its base (`dict.__eq__`,
     * `list.__eq__`), after the class's own `__eq__` had its say. */
    if (lhs_tag == PYIB_TAG_OBJECT || rhs_tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        if (lhs_tag == PYIB_TAG_OBJECT) {
            double base = pyib_builtin_base(lhs, lhs_tag, &base_tag);
            if (!isnan(base)) return pyib_deep_equal(base, base_tag, rhs, rhs_tag);
        }
        if (rhs_tag == PYIB_TAG_OBJECT) {
            double base = pyib_builtin_base(rhs, rhs_tag, &base_tag);
            if (!isnan(base)) return pyib_deep_equal(lhs, lhs_tag, base, base_tag);
        }
        return false;
    }
    if ((lhs_tag == PYIB_TAG_BYTES || lhs_tag == PYIB_TAG_BYTEARRAY || lhs_tag == PYIB_TAG_MEMORYVIEW)
        && (rhs_tag == PYIB_TAG_BYTES || rhs_tag == PYIB_TAG_BYTEARRAY || rhs_tag == PYIB_TAG_MEMORYVIEW)) {
        if (lhs_tag == PYIB_TAG_MEMORYVIEW || rhs_tag == PYIB_TAG_MEMORYVIEW) {
            int32_t st = 0; double msg = 0;
            int32_t llen = lhs_tag == PYIB_TAG_MEMORYVIEW ? pyib_mv_len(lhs, &st, &msg) : pyib_list_lengths[pyib_list_index(lhs)];
            if (st != 0) return false;
            int32_t rlen = rhs_tag == PYIB_TAG_MEMORYVIEW ? pyib_mv_len(rhs, &st, &msg) : pyib_list_lengths[pyib_list_index(rhs)];
            if (st != 0) return false;
            if (llen != rlen) return false;
            for (int32_t i = 0; i < llen; i++) {
                int32_t lb = lhs_tag == PYIB_TAG_MEMORYVIEW ? pyib_mv_byte_at(lhs, i) : (int32_t)pyib_list_value_ptrs[pyib_list_index(lhs)][i];
                int32_t rb = rhs_tag == PYIB_TAG_MEMORYVIEW ? pyib_mv_byte_at(rhs, i) : (int32_t)pyib_list_value_ptrs[pyib_list_index(rhs)][i];
                if (lb != rb) return false;
            }
            return true;
        }
        return sequence_equal(lhs, rhs);
    }
    if (lhs_tag != rhs_tag) return false;

    /* Both tags are equal from here, so testing one is enough. A Path compares
     * by text like a string; its payload is a string id. */
    switch (lhs_tag) {
    case PYIB_TAG_OBJECT:
        return false; /* Identity and registered rich comparison were handled above. */

    case PYIB_TAG_STRING:
    case PYIB_TAG_PATH:
        return pyib_string_eq(lhs, rhs);

    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
    case PYIB_TAG_BYTES:
    case PYIB_TAG_BYTEARRAY:
        return sequence_equal(lhs, rhs);
    case PYIB_TAG_MODULE:
        return pyib_string_cmp(lhs, rhs) == 0;

    case PYIB_TAG_DICT:
        return dict_equal(lhs, rhs);

    /* Membership both ways, never slot by slot: two equal sets built in
     * different orders can have different tables, which is exactly the case a
     * positional walk gets wrong. */
    case PYIB_TAG_SET:
        return pyib_set_equal(lhs, rhs);

    /* Objects, generators, ranges, files: the payload compare is identity,
     * which is what Python's default `__eq__` does. Reaching here means the
     * payloads already differ, so this is false -- kept explicit because that
     * is a property of the check above, not of this arm. */
    default:
        return lhs == rhs;
    }
}

/* ------------------------------------------------------------ ordering */

/* Two sequences, lexicographically: the first differing element decides, and a
 * proper prefix sorts first -- CPython's rule for `[1, 2] < [1, 3]` and for
 * which element `xs.sort()` puts where. Elements recurse through
 * `pyib_value_cmp`, so nested containers order by content too.
 *
 * The same-row test is the self-reference cut: one row's contents are equal to
 * themselves without a walk, exactly as in `pyib_deep_equal`. */
static int32_t sequence_cmp(double lhs_id, double rhs_id) {
    int32_t lhs = pyib_list_index(lhs_id);
    int32_t rhs = pyib_list_index(rhs_id);
    if (lhs == rhs) {
        return 0;
    }
    int32_t lhs_length = pyib_list_lengths[lhs];
    int32_t rhs_length = pyib_list_lengths[rhs];
    const double *lhs_values = pyib_list_value_ptrs[lhs];
    const int32_t *lhs_tags = pyib_list_tag_ptrs[lhs];
    const double *rhs_values = pyib_list_value_ptrs[rhs];
    const int32_t *rhs_tags = pyib_list_tag_ptrs[rhs];
    int32_t shared = lhs_length < rhs_length ? lhs_length : rhs_length;
    for (int32_t i = 0; i < shared; i++) {
        int32_t order =
            pyib_value_cmp(lhs_values[i], lhs_tags[i], rhs_values[i], rhs_tags[i]);
        if (order != 0) {
            return order;
        }
    }
    if (lhs_length < rhs_length) {
        return -1;
    }
    return lhs_length > rhs_length ? 1 : 0;
}

/* Three-way ordering: negative, zero, positive as `lhs` sorts before, with, or
 * after `rhs`.
 *
 * This is the rule behind every ordering path -- `<`/`<=`/`>`/`>=`, `.sort()`,
 * `sorted()`, `min()`, `max()` -- so they cannot disagree. Strings and paths
 * order by content; two lists or tuples order lexicographically, elements by
 * this same function recursively; anything else orders by payload, which is
 * what makes `1`, `True` and `1.0` all compare equal here exactly as they do
 * above.
 *
 * Deliberately not a total order over mixed types: comparing a string with a
 * number orders their payloads, which is meaningless but is what the emitted
 * version did, and CPython raises TypeError there rather than defining one. */
int32_t pyib_value_cmp(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag) {
    if (lhs_tag == PYIB_TAG_BIGINT || rhs_tag == PYIB_TAG_BIGINT) {
        return pyib_bigint_compare(lhs, lhs_tag, rhs, rhs_tag);
    }
    if (lhs_tag == PYIB_TAG_STRING && rhs_tag == PYIB_TAG_STRING) {
        int32_t c = pyib_string_cmp(lhs, rhs);
        return c < 0 ? -1 : c > 0 ? 1 : 0;
    }
    /* A Path's payload is a string id, so text is the comparison -- the same
     * arm its equality takes. */
    if (lhs_tag == PYIB_TAG_PATH && rhs_tag == PYIB_TAG_PATH) {
        int32_t c = pyib_string_cmp(lhs, rhs);
        return c < 0 ? -1 : c > 0 ? 1 : 0;
    }
    if ((lhs_tag == PYIB_TAG_BYTES || lhs_tag == PYIB_TAG_BYTEARRAY)
        && (rhs_tag == PYIB_TAG_BYTES || rhs_tag == PYIB_TAG_BYTEARRAY)) {
        return sequence_cmp(lhs, rhs);
    }
    bool lhs_sequence =
        lhs_tag == PYIB_TAG_LIST || lhs_tag == PYIB_TAG_TUPLE;
    bool rhs_sequence =
        rhs_tag == PYIB_TAG_LIST || rhs_tag == PYIB_TAG_TUPLE;
    if (lhs_sequence && rhs_sequence) {
        return sequence_cmp(lhs, rhs);
    }
    /* A one-element ndarray (a NumPy scalar most often) orders by its value;
     * `pyib_value_order_check` has refused anything larger already. */
    if (lhs_tag == PYIB_TAG_ARRAY) lhs = pyib_array_scalar_value(lhs);
    if (rhs_tag == PYIB_TAG_ARRAY) rhs = pyib_array_scalar_value(rhs);
    if (isnan(lhs) || isnan(rhs)) {
        return 2;
    }
    if (lhs < rhs) {
        return -1;
    }
    return lhs > rhs ? 1 : 0;
}

/* ------------------------------------------------------------- hashing */

/* `pyib_hash_value` backs dict lookup, and it lives here rather than next to the
 * dict tables for one reason: it is correct only if it agrees with
 * `pyib_deep_equal` directly above. The obligation runs one way,
 *
 *     pyib_deep_equal(a, b)  =>  pyib_hash_value(a) == pyib_hash_value(b)
 *
 * so a collision only costs a comparison, while two equal values hashing apart
 * is a lookup that silently misses. Every arm below is forced by the arm of
 * `pyib_deep_equal` it sits under; moving one means moving the other. */

/* The mixer and the numeric hash moved to pyib_rt.h, so that a dict or set
 * probe can take the numeric case without a call into this file. These two
 * names are kept as the local spelling of them; there is one definition. */
#define mix32 pyib_hash_mix32
#define hash_double pyib_hash_double

#if defined(__aarch64__) && defined(__ARM_FEATURE_CRC32)
#include <arm_acle.h>
#endif

/* Hashing string *content*, for the lengths keys actually come in.
 *
 * What was here was FNV-1a, a byte at a time, and its cost is not the work but
 * the shape: `hash = (hash ^ byte) * prime` is one dependent multiply per
 * byte, which nothing can vectorise -- a 30-byte key is a 30-long dependency
 * chain, ~90 cycles at 3 cycles a multiply, paid on every cold probe.
 *
 * On AArch64 the CRC extension (mandatory from ARMv8.1, present on every Apple
 * silicon part, and enabled by both clangs this runtime is built with) turns
 * the same scan into one instruction per eight bytes at single-cycle
 * throughput: a 30-byte key is four CRCs and a tail. CRC alone is a weak
 * mixer -- it is linear -- so the accumulator finishes through `mix32`, the
 * splitmix finaliser the numeric hash already trusts, with the length folded
 * in beside it.
 *
 * The portable path processes eight bytes a step into two independent 64-bit
 * accumulators, giving the out-of-order core two dependency chains to overlap
 * where FNV gave it one.
 *
 * Either way the answer is a function of the content and the seed alone,
 * which is the whole of the equality obligation stated above: equal strings
 * are byte-identical, so they hash alike. The seed folds in the tag, exactly
 * as the FNV offset basis did, so a str and a Path of the same text still
 * hash apart. */
static uint32_t hash_bytes(const char *bytes, int32_t length, uint32_t seed) {
#if defined(__aarch64__) && defined(__ARM_FEATURE_CRC32)
    uint32_t crc = seed;
    int32_t i = 0;
    for (; i + 8 <= length; i += 8) {
        uint64_t word;
        memcpy(&word, bytes + i, sizeof word);
        crc = __crc32d(crc, word);
    }
    if (i + 4 <= length) {
        uint32_t word;
        memcpy(&word, bytes + i, sizeof word);
        crc = __crc32w(crc, word);
        i += 4;
    }
    if (i + 2 <= length) {
        uint16_t word;
        memcpy(&word, bytes + i, sizeof word);
        crc = __crc32h(crc, word);
        i += 2;
    }
    if (i < length) {
        crc = __crc32b(crc, (uint8_t)bytes[i]);
    }
    return mix32(((uint64_t)(uint32_t)length << 32) | (uint64_t)crc);
#else
    uint64_t acc_a = (uint64_t)seed ^ 0x9e3779b97f4a7c15ULL;
    uint64_t acc_b = (uint64_t)(uint32_t)length * 0xbf58476d1ce4e5b9ULL;
    int32_t i = 0;
    for (; i + 16 <= length; i += 16) {
        uint64_t x;
        uint64_t y;
        memcpy(&x, bytes + i, sizeof x);
        memcpy(&y, bytes + i + 8, sizeof y);
        acc_a = (acc_a ^ x) * 0x9e3779b97f4a7c15ULL;
        acc_a = (acc_a >> 29) | (acc_a << 35);
        acc_b = (acc_b ^ y) * 0xbf58476d1ce4e5b9ULL;
        acc_b = (acc_b >> 29) | (acc_b << 35);
    }
    if (i + 8 <= length) {
        uint64_t x;
        memcpy(&x, bytes + i, sizeof x);
        acc_a = (acc_a ^ x) * 0x9e3779b97f4a7c15ULL;
        i += 8;
    }
    for (; i < length; i++) {
        acc_b = (acc_b ^ (uint8_t)bytes[i]) * 0xbf58476d1ce4e5b9ULL;
    }
    return mix32(acc_a ^ acc_b);
#endif
}

/* Depth bound for the recursive arms.
 *
 * Python rejects a list or a dict as a key, so neither should arrive here at
 * all -- but pyib does not enforce hashability, and `pyib_deep_equal` is total
 * only because its identity check cuts self-reference short. Hashing has no
 * equivalent, so `a.append(a)` as a key would recurse forever. Past the bound
 * the answer is a constant, which is always a safe hash. */
#define PYIB_HASH_MAX_DEPTH 8

static uint32_t hash_at(double value, int32_t tag, int32_t depth);

static uint32_t hash_sequence(double id, int32_t tag, int32_t depth) {
    int32_t index = pyib_list_index(id);
    int32_t length = pyib_list_lengths[index];
    const double *values = pyib_list_value_ptrs[index];
    const int32_t *tags = pyib_list_tag_ptrs[index];
    /* Seeded with the tag, because `[1] == (1,)` is false. */
    uint32_t hash = mix32((uint64_t)(uint32_t)tag);
    for (int32_t i = 0; i < length; i++) {
        hash = hash * 31u + hash_at(values[i], tags[i], depth + 1);
    }
    return hash;
}

static uint32_t hash_at(double value, int32_t tag, int32_t depth) {
    if (pyib_exception_pending()) return 0;
    if (tag == PYIB_TAG_BIGINT)
        return (uint32_t)pyib_bigint_hash(value);
    if (depth >= PYIB_HASH_MAX_DEPTH) {
        return 0;
    }
    /* Numeric tags compare across each other, so the tag must not take part --
     * `True == 1` has to hash alike. */
    if (is_numeric_tag(tag)) {
        return hash_double(value);
    }
    switch (tag) {
    case PYIB_TAG_OBJECT:
        if (pyib_object_hash_check != NULL) pyib_object_hash_check(value);
        if (pyib_object_hash_fn != NULL) {
            double own = pyib_object_hash_fn(value);
            /* Hashed like the int it is, so an instance equal to a number
             * (by its `__eq__`) can share its bucket. */
            if (!isnan(own)) return hash_double(own);
        }
        return hash_double(value) ^ mix32((uint64_t)(uint32_t)tag);
    /* Content, not the id: ids are not canonical, so the same text can be both
     * interned and rebuilt at runtime. The tag is folded in because a Path
     * never equals a str.
     *
     * A string keeps its answer in its row. Content hashing is the whole
     * per-probe cost of a string-keyed dict -- FNV is a byte at a time and its
     * multiply is a dependency chain, so a group-by over 20M records paid it
     * 80M times for 64 distinct keys. Immutability is what makes the cache
     * sound: pyib_rt.h's string-table note is that a buffer is never rewritten,
     * so the only way a row's content changes is a release, and both the
     * release and the next `pyib_str_adopt` clear the column.
     *
     * A Path is not cached. Its payload is a string id like a str's, so one row
     * can be hashed under either tag and one column cannot hold both answers;
     * the str is the one on the hot path. */
    case PYIB_TAG_STRING: {
        int32_t index = pyib_str_index(value);
        uint32_t cached = pyib_string_hashes[index];
        if (cached != 0) {
            return cached;
        }
        const char *bytes = pyib_string_ptrs[index];
        int32_t length = pyib_string_lengths[index];
        uint32_t hash = hash_bytes(bytes, length, 2166136261u ^ (uint32_t)tag);
        /* 0 is the column's "not yet hashed" mark, so a string that hashes to
         * it takes 1 instead -- a function of the content like every other
         * answer here, which is all the equality obligation asks. */
        if (hash == 0) {
            hash = 1;
        }
        pyib_string_hashes[index] = hash;
        return hash;
    }

    case PYIB_TAG_PATH: {
        const char *bytes = pyib_str_buffer(value);
        int32_t length = pyib_str_length(value);
        return hash_bytes(bytes, length, 2166136261u ^ (uint32_t)tag);
    }

    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
    case PYIB_TAG_BYTES:
        return hash_sequence(value, tag, depth);

    /* Unhashable in Python, so a dict key of this shape is already a program
     * CPython would reject. Walking one on every probe to hash it by content is
     * not worth it; the tag alone is correct, just degenerate. */
    case PYIB_TAG_DICT:
    case PYIB_TAG_BYTEARRAY:
    case PYIB_TAG_MEMORYVIEW:
    case PYIB_TAG_MODULE:
        return mix32((uint64_t)(uint32_t)tag);

    /* A *frozen* set is hashable -- that is most of its reason to exist, since
     * it can then be a dict key or a member of another set. Content, not the
     * id: two equal frozensets built in different orders have different tables
     * and must hash alike. A mutable set keeps the degenerate answer the other
     * unhashable shapes use. */
    case PYIB_TAG_SET:
        if (pyib_set_is_frozen(value)) {
            return pyib_frozenset_hash(value);
        }
        return hash_double(value) ^ mix32((uint64_t)(uint32_t)tag);

    /* Everything else -- objects, generators, ranges, files, None, classes --
     * compares by tag and payload, so that is what it hashes. */
    default:
        return hash_double(value) ^ mix32((uint64_t)(uint32_t)tag);
    }
}

int32_t pyib_hash_value(double value, int32_t tag) {
    return (int32_t)hash_at(value, tag, 0);
}

/* `hash(x)`. An int (or bool, or integral float) hashes to itself, as in
 * CPython for the values pyib holds; an instance to its class's `__hash__`;
 * anything else to the table hash, which CPython's own differs from (str
 * hashes are randomized there anyway). Lists, dicts, sets and the
 * subclasses built on them are unhashable. */
double pyib_value_hash(double value, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL) return value;
    if (tag == PYIB_TAG_FLOAT && value == floor(value) && fabs(value) < 9007199254740992.0) return value;
    int32_t base_tag = 0;
    bool based = tag == PYIB_TAG_OBJECT && !isnan(pyib_builtin_base(value, tag, &base_tag));
    if (tag == PYIB_TAG_LIST || tag == PYIB_TAG_DICT || (tag == PYIB_TAG_SET && !pyib_set_is_frozen(value)) || based) {
        char text[160];
        snprintf(text, sizeof text, "unhashable type: '%s'", pyib_type_name(value, tag));
        *status = -2;
        *message = pyib_str_new(text, (int32_t)strlen(text));
        return 0;
    }
    if (tag == PYIB_TAG_OBJECT && pyib_object_hash_fn != NULL) {
        if (pyib_object_hash_check != NULL) pyib_object_hash_check(value);
        double own = pyib_object_hash_fn(value);
        if (!isnan(own)) return own;
    }
    return (double)hash_at(value, tag, 0);
}

/* id(v). `is` holds when the tags match and the payloads compare equal, so
 * the id is built from exactly those two. A heap value's payload is a
 * non-negative whole number below 2^46 (a handle), and so is any small int:
 * payload * 64 + tag is exact and distinct per (payload, tag). Anything else
 * -- a float, a negative or large int -- gets a 52-bit mix of its bits above
 * that range, which can collide only with another such value. -0.0 and 0.0
 * are `is`-equal and share an id. */
double pyib_value_id(double value, int32_t tag) {
    const double limit = 70368744177664.0; /* 2^46 */
    if (value == 0.0) value = 0.0;
    if (value >= 0.0 && value < limit && value == floor(value)) {
        return value * 64.0 + (double)(tag & 63);
    }
    uint64_t bits;
    memcpy(&bits, &value, sizeof bits);
    uint64_t mix = (bits ^ ((uint64_t)(uint32_t)tag << 32)) * 0x9E3779B97F4A7C15ull;
    mix ^= mix >> 29;
    return 4503599627370496.0 /* 2^52 */ + (double)(mix & ((1ull << 52) - 1));
}
