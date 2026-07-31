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

/* Numbers and bools compare across tags, so `True == 1` as in Python. */
static bool is_numeric_tag(int32_t tag) {
    return tag == PYIB_TAG_NUMBER || tag == PYIB_TAG_BOOL;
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

/* Index of `key` in dict `id`, or -1. The linear scan `emit_dict_find_index`
 * performs, with the same first-match-wins rule; probing through
 * `pyib_deep_equal` is what makes a tuple key match by content. */
static int32_t dict_find(int32_t id, double key, int32_t key_tag) {
    int32_t length = pyib_dict_lengths[id];
    const double *keys = pyib_dict_key_values[id];
    const int32_t *key_tags = pyib_dict_key_tags[id];
    for (int32_t i = 0; i < length; i++) {
        if (pyib_deep_equal(keys[i], key_tags[i], key, key_tag)) {
            return i;
        }
    }
    return -1;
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
        int32_t found = dict_find(right, keys[i], key_tags[i]);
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
     * walk. NaN cannot reach here -- it is PYIB_TAG_NUMBER, settled above -- so
     * this is also what stops a self-referential list recursing forever. */
    if (lhs == rhs) {
        return true;
    }

    /* Both tags are equal from here, so testing one is enough. A Path compares
     * by text like a string; its payload is a string id. */
    switch (lhs_tag) {
    case PYIB_TAG_STRING:
    case PYIB_TAG_PATH:
        return pyib_string_eq(lhs, rhs);

    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
        return sequence_equal(lhs, rhs);

    case PYIB_TAG_DICT:
        return dict_equal(lhs, rhs);

    /* Objects, generators, ranges, files: the payload compare is identity,
     * which is what Python's default `__eq__` does. Reaching here means the
     * payloads already differ, so this is false -- kept explicit because that
     * is a property of the check above, not of this arm. */
    default:
        return lhs == rhs;
    }
}
