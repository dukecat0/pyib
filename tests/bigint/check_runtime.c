/* Real-runtime allocation policy and private sum accumulator regressions. */
#include "pyib_rt.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

static void debt_boundaries(void) {
    pyib_gc_allocated = INT32_MAX - 1;
    pyib_gc_note_allocation(64);
    assert(pyib_gc_allocated == INT32_MAX);
    double value = pyib_str_new("after saturation", 16);
    assert(pyib_gc_allocated == INT32_MAX);
    assert(pyib_str_length(value) == 16);

    pyib_gc_allocated = 0;
    pyib_gc_note_allocation(SIZE_MAX);
    assert(pyib_gc_allocated == INT32_MAX);
    value = pyib_str_new("after SIZE_MAX", 14);
    assert(pyib_gc_allocated == INT32_MAX);
    assert(pyib_str_length(value) == 14);
    pyib_gc_note_object_allocation();
    assert(pyib_gc_allocated == INT32_MAX);
    pyib_gc_allocated = INT32_MAX - 1;
    pyib_gc_note_object_allocation();
    pyib_gc_note_object_allocation();
    assert(pyib_gc_allocated == INT32_MAX);
    puts("runtime debt: near-INT32_MAX and allocation after SIZE_MAX passed");
}

static void force_gc(void) {
    pyib_gc_threshold = 0;
    pyib_gc_safepoint();
}

static void assert_decimal(double value, const char *expected) {
    double text = pyib_bigint_to_string(value);
    assert(pyib_str_length(text) == (int32_t)strlen(expected));
    assert(!memcmp(pyib_str_buffer(text), expected, strlen(expected)));
}

static void sum_accumulators(void) {
    const char *decimal = "9007199254740992";
    double input = pyib_bigint_from_decimal(decimal, (int32_t)strlen(decimal));
    double list = pyib_list_new();
    pyib_list_append(list, input, PYIB_TAG_BIGINT);
    for (int i = 0; i < 4096; i++) pyib_list_append(list, 1, PYIB_TAG_INT);
    assert(pyib_bigint_live_count() == 1);
    size_t input_bytes = pyib_bigint_limb_bytes();
    int32_t tag;
    double total = pyib_list_sum(list, &tag);
    assert(tag == PYIB_TAG_BIGINT && total != input);
    /* Only the borrowed input and the final owned result may remain live. */
    assert(pyib_bigint_live_count() == 2);
    assert(pyib_bigint_capacity() == 16);
    assert(pyib_bigint_limb_bytes() <= input_bytes * 2);
    int32_t expected_tag;
    double expected = pyib_int_binary(input, PYIB_TAG_BIGINT, 4096, PYIB_TAG_INT, 0, &expected_tag);
    assert(pyib_bigint_compare(total, tag, expected, expected_tag) == 0);
    pyib_bigint_release(expected);

    pyib_gc_root_push(list, PYIB_TAG_LIST);
    pyib_gc_root_push(total, tag);
    force_gc();
    assert(pyib_bigint_live_count() == 2);
    assert_decimal(input, decimal);
    assert(pyib_list_value_ptrs[pyib_id_index_of(list)][0] == input);
    assert(pyib_list_tag_ptrs[pyib_id_index_of(list)][0] == PYIB_TAG_BIGINT);
    /* The result can die without invalidating the list's borrowed value. */
    pyib_gc_root_push(list, PYIB_TAG_LIST);
    force_gc();
    assert(pyib_bigint_live_count() == 1);
    assert_decimal(input, decimal);
    force_gc();
    assert(pyib_bigint_live_count() == 0);
    assert(pyib_bigint_limb_bytes() == 0);
    puts("runtime sum: bounded private accumulators, borrowed input and GC passed");
}

int main(int argc, char **argv) {
    assert(argc == 2);
    if (!strcmp(argv[1], "debt")) debt_boundaries();
    else if (!strcmp(argv[1], "sum")) sum_accumulators();
    else return 2;
    return 0;
}
