/* Bulk operations must preserve payload bits, tags and shallow references,
 * including when reservations move buffers or allocation moves outer tables. */
#include "pyib_rt.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

static double child, text;

static double element(int32_t i, int32_t *tag) {
    switch (i % 8) {
    case 0: *tag = PYIB_TAG_INT; return i;
    case 1: *tag = PYIB_TAG_FLOAT; return -0.0;
    case 2: *tag = PYIB_TAG_BOOL; return 1;
    case 3: *tag = PYIB_TAG_STRING; return text;
    case 4: *tag = PYIB_TAG_LIST; return child;
    case 5: *tag = PYIB_TAG_NONE; return 0;
    case 6: *tag = PYIB_TAG_FLOAT; return INFINITY;
    default: *tag = PYIB_TAG_FLOAT; return NAN;
    }
}

static double sequence(int32_t n, int32_t room) {
    double out = pyib_list_new_reserved(room);
    for (int32_t i = 0; i < n; i++) {
        int32_t tag;
        double value = element(i, &tag);
        pyib_list_append(out, value, tag);
    }
    return out;
}

static void check_span(double list, int32_t offset, int32_t n, bool reverse) {
    int32_t id = pyib_list_index(list);
    assert(pyib_list_lengths[id] >= offset + n);
    for (int32_t i = 0; i < n; i++) {
        int32_t tag;
        double value = element(reverse ? n - 1 - i : i, &tag);
        assert(pyib_list_tag_ptrs[id][offset + i] == tag);
        assert(memcmp(&pyib_list_value_ptrs[id][offset + i], &value, sizeof value) == 0);
    }
}

static void collect(void) {
    pyib_gc_threshold = 0;
    pyib_gc_safepoint();
}

static void check_operations(int32_t n) {
    child = pyib_list_new();
    pyib_list_append(child, 42, PYIB_TAG_INT);
    text = pyib_str_new("shared", 6);
    double source = sequence(n, n);
    double copy = pyib_list_copy(source, false);
    double reverse = pyib_list_copy(source, true);
    double concat = pyib_list_concat(source, source);
    double extended = sequence(7, 7);
    double mixed = pyib_list_concat(extended, source);
    double empty = pyib_list_new();
    double left_empty = pyib_list_concat(empty, source);
    double right_empty = pyib_list_concat(source, empty);
    pyib_list_extend(extended, source);
    assert(copy != source && reverse != source && concat != source);
    assert(pyib_list_lengths[pyib_list_index(copy)] == n);
    assert(pyib_list_lengths[pyib_list_index(reverse)] == n);
    assert(pyib_list_lengths[pyib_list_index(concat)] == n * 2);
    assert(pyib_list_lengths[pyib_list_index(extended)] == n + 7);
    assert(pyib_list_lengths[pyib_list_index(mixed)] == n + 7);
    assert(pyib_list_lengths[pyib_list_index(left_empty)] == n);
    assert(pyib_list_lengths[pyib_list_index(right_empty)] == n);
    check_span(copy, 0, n, false);
    check_span(reverse, 0, n, true);
    check_span(concat, 0, n, false);
    check_span(concat, n, n, false);
    check_span(extended, 0, 7, false);
    check_span(extended, 7, n, false);
    check_span(mixed, 0, 7, false);
    check_span(mixed, 7, n, false);
    check_span(left_empty, 0, n, false);
    check_span(right_empty, 0, n, false);
    check_span(source, 0, n, false);

    /* First grows a full source; the second has spare capacity and stays put. */
    pyib_list_extend(source, source);
    assert(pyib_list_lengths[pyib_list_index(source)] == n * 2);
    check_span(source, 0, n, false);
    check_span(source, n, n, false);
    double spare = sequence(n, n * 4);
    pyib_list_extend(spare, spare);
    assert(pyib_list_lengths[pyib_list_index(spare)] == n * 2);
    check_span(spare, 0, n, false);
    check_span(spare, n, n, false);

    /* Only copied containers retain these children through the collector. */
    pyib_gc_root_push(copy, PYIB_TAG_LIST);
    pyib_gc_root_push(reverse, PYIB_TAG_TUPLE);
    pyib_gc_root_push(concat, PYIB_TAG_LIST);
    pyib_gc_root_push(extended, PYIB_TAG_LIST);
    pyib_gc_root_push(mixed, PYIB_TAG_LIST);
    pyib_gc_root_push(left_empty, PYIB_TAG_LIST);
    pyib_gc_root_push(right_empty, PYIB_TAG_LIST);
    collect();
    check_span(copy, 0, n, false);
    check_span(reverse, 0, n, true);
    check_span(concat, n, n, false);
    check_span(mixed, 7, n, false);
    check_span(left_empty, 0, n, false);
    check_span(right_empty, 0, n, false);
    assert(pyib_list_lengths[pyib_list_index(child)] == 1);
    assert(pyib_str_length(text) == 6);
    /* Shallow references still share the child, and the new buffers are independent. */
    pyib_list_append(child, 99, PYIB_TAG_INT);
    if (n > 4) {
        int32_t id = pyib_list_index(copy);
        assert(pyib_list_lengths[pyib_list_index(pyib_list_value_ptrs[id][4])] == 2);
        pyib_list_value_ptrs[id][0] = -123;
        check_span(reverse, 0, n, true);
        check_span(concat, 0, n, false);
    }
    collect();
}

static void outer_growth(bool concatenate) {
    child = pyib_list_new();
    text = pyib_str_new("shared", 6);
    double source = sequence(9, 9);
    while (pyib_next_list_id < pyib_list_table_capacity) {
        pyib_list_new();
    }
    int32_t capacity = pyib_list_table_capacity;
    double out = concatenate ? pyib_list_concat(source, source) : pyib_list_copy(source, false);
    assert(pyib_list_table_capacity > capacity);
    check_span(out, 0, 9, false);
    if (concatenate) check_span(out, 9, 9, false);
    /* Leave rows allocated until both outer-growth checks have run. */
}

int main(int argc, char **argv) {
    if (argc > 1) {
        double source = pyib_list_new();
        pyib_list_append(source, 1, PYIB_TAG_INT);
        double target = pyib_list_new();
        if (!strncmp(argv[1], "overflow", 8)) {
            pyib_list_lengths[pyib_list_index(target)] = INT32_MAX;
        } else {
            pyib_list_release(source);
            pyib_list_new(); /* recycle its row before using the stale handle */
        }
        if (!strcmp(argv[1], "overflow-reserve")) pyib_list_reserve(target, INT32_MAX);
        else if (!strcmp(argv[1], "overflow-extend") || !strcmp(argv[1], "stale-extend"))
            pyib_list_extend(target, source);
        else if (!strcmp(argv[1], "overflow-concat") || !strcmp(argv[1], "stale-concat"))
            pyib_list_concat(target, source);
        else pyib_list_copy(source, false);
        assert(!"invalid input did not trap");
    }
    pyib_gc_init(NULL, NULL, 0);
    outer_growth(false);
    outer_growth(true);
    collect();
    const int32_t sizes[] = {0, 1, 7, 8, 9, 16, 17, 32, 33, 257, 4097, 65537};
    for (size_t i = 0; i < sizeof sizes / sizeof sizes[0]; i++) check_operations(sizes[i]);
    puts("List bulk: mixed tags, shallow copies, reverse, self-extension, table growth, reuse and GC passed");
    return 0;
}
