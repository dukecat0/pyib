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

#include <string.h>

/* Floats, ints and bools compare across tags, so `True == 1` and `1 == 1.0`
 * as in Python. All three keep their value in the payload as a double, so the
 * comparison is the payload compare it always was -- the split is of type, not
 * of storage. */
static bool is_numeric_tag(int32_t tag) {
    return tag == PYIB_TAG_FLOAT || tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL;
}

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

/* How two instances compare, when the program defines `__eq__`. See the
 * `PYIB_TAG_OBJECT` arm below, and `pyib_register_object_text` in print.c for
 * the same arrangement on the printing side. */
static bool (*pyib_object_eq)(double, double) = NULL;

void pyib_register_object_eq(bool (*fn)(double, double)) {
    pyib_object_eq = fn;
}

bool pyib_deep_equal(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag) {
    if (is_numeric_tag(lhs_tag) && is_numeric_tag(rhs_tag)) {
        return lhs == rhs;
    }

    /* Anything else has to carry the same tag: `None == 0` and `[1] == (1,)`
     * are both false in Python. */
    if (lhs_tag != rhs_tag) {
        return false;
    }

    /* Same tag and same payload is the same object, equal to itself without a
     * walk. NaN cannot reach here -- it is PYIB_TAG_FLOAT, settled above -- so
     * this is also what stops a self-referential list recursing forever. */
    if (lhs == rhs) {
        return true;
    }

    /* Both tags are equal from here, so testing one is enough. A Path compares
     * by text like a string; its payload is a string id. */
    switch (lhs_tag) {
    /* An instance, when the program defines `__eq__` for its class. Registered
     * by the generated module for the same reason the printer's renderer is:
     * which class implements it is a compile-time fact, and `[a] == [b]`
     * recurses to here with the emitter long gone.
     *
     * Unregistered, the identity test above is the answer -- which is CPython's
     * default `__eq__`, so falling through costs nothing. */
    case PYIB_TAG_OBJECT:
        if (pyib_object_eq != NULL) {
            return pyib_object_eq(lhs, rhs);
        }
        return false;

    case PYIB_TAG_STRING:
    case PYIB_TAG_PATH:
        return pyib_string_eq(lhs, rhs);

    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
        return sequence_equal(lhs, rhs);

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
    if (lhs_tag == PYIB_TAG_STRING && rhs_tag == PYIB_TAG_STRING) {
        return pyib_string_cmp(lhs, rhs);
    }
    /* A Path's payload is a string id, so text is the comparison -- the same
     * arm its equality takes. */
    if (lhs_tag == PYIB_TAG_PATH && rhs_tag == PYIB_TAG_PATH) {
        return pyib_string_cmp(lhs, rhs);
    }
    bool lhs_sequence =
        lhs_tag == PYIB_TAG_LIST || lhs_tag == PYIB_TAG_TUPLE;
    bool rhs_sequence =
        rhs_tag == PYIB_TAG_LIST || rhs_tag == PYIB_TAG_TUPLE;
    if (lhs_sequence && rhs_sequence) {
        return sequence_cmp(lhs, rhs);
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

static uint32_t mix32(uint64_t bits) {
    /* splitmix64's finaliser, folded to 32 bits. Doubles holding small integers
     * differ only in a few high bits, and those are exactly what dict keys tend
     * to be, so the low bits the probe uses have to come from a mix rather than
     * from the payload directly. */
    bits ^= bits >> 30;
    bits *= 0xbf58476d1ce4e5b9ULL;
    bits ^= bits >> 27;
    bits *= 0x94d049bb133111ebULL;
    bits ^= bits >> 31;
    return (uint32_t)(bits ^ (bits >> 32));
}

static uint32_t hash_double(double value) {
    /* `0.0 == -0.0` while their bit patterns differ, so the sign of zero cannot
     * reach the mix. */
    if (value == 0.0) {
        value = 0.0;
    }
    uint64_t bits;
    memcpy(&bits, &value, sizeof bits);
    return mix32(bits);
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
    if (depth >= PYIB_HASH_MAX_DEPTH) {
        return 0;
    }
    /* Numeric tags compare across each other, so the tag must not take part --
     * `True == 1` has to hash alike. */
    if (is_numeric_tag(tag)) {
        return hash_double(value);
    }
    switch (tag) {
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
        uint32_t hash = 2166136261u ^ (uint32_t)tag;
        for (int32_t i = 0; i < length; i++) {
            hash = (hash ^ (uint8_t)bytes[i]) * 16777619u;
        }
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
        uint32_t hash = 2166136261u ^ (uint32_t)tag;
        for (int32_t i = 0; i < length; i++) {
            hash = (hash ^ (uint8_t)bytes[i]) * 16777619u;
        }
        return hash;
    }

    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
        return hash_sequence(value, tag, depth);

    /* Unhashable in Python, so a dict key of this shape is already a program
     * CPython would reject. Walking one on every probe to hash it by content is
     * not worth it; the tag alone is correct, just degenerate. */
    case PYIB_TAG_DICT:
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
