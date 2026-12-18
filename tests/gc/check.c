/* Include the collector to inject scratch-allocation failure and exercise exact
 * scan boundaries. The runner links every other runtime translation unit. */
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef GC_TEST_ASAN
#include <sanitizer/asan_interface.h>
#endif

static int fail_growth;
static int scratch_allocations;
static void *gc_realloc(void *ptr, size_t size) {
    scratch_allocations++;
    return fail_growth ? NULL : realloc(ptr, size);
}
#define realloc gc_realloc
#include "../../runtime/core/collect.c"
#undef realloc

static void force_gc(void) {
    pyib_gc_threshold = 0;
    pyib_gc_safepoint();
}

static void scan_boundaries(void) {
    double child = pyib_str_new("child", 5);
    uint8_t *bits = calloc(bitmap_size(pyib_next_string_id), 1);
    PyibMarks marks = {.strings = bits};
    const int32_t scalars[] = {
        PYIB_TAG_FLOAT, PYIB_TAG_BOOL, PYIB_TAG_INT, PYIB_TAG_NONE, -1, -2,
        PYIB_TAG_UNSET,
    };
    /* Every lane and tail position, with exact-sized buffers and a four-byte
     * tag offset to catch alignment assumptions and vector overreads. */
    for (int length = 0; length <= 65; length++) {
        int32_t *storage = malloc((size_t)(length + 1) * sizeof(int32_t));
        int32_t *tags = storage + 1;
        double *values = malloc((size_t)(length + 1) * sizeof(double));
        for (size_t kind = 0; kind < sizeof scalars / sizeof scalars[0]; kind++) {
            for (int position = -1; position < length; position++) {
                for (int i = 0; i < length; i++) {
                    tags[i] = scalars[kind];
                    values[i] = i % 2 ? NAN : -INFINITY;
                }
                if (position >= 0) {
                    tags[position] = PYIB_TAG_STRING;
                    values[position] = child;
                }
#ifdef GC_TEST_ASAN
                for (int i = 0; i < length; i++) {
                    if (tags[i] < 0 || tags[i] == PYIB_TAG_UNSET) {
                        __asan_poison_memory_region(values + i, sizeof(double));
                    }
                }
#endif
                memset(bits, 0, bitmap_size(pyib_next_string_id));
                mark_values(&marks, values, tags, length);
                assert(is_marked(bits, pyib_id_index_of(child)) == (position >= 0));
#ifdef GC_TEST_ASAN
                __asan_unpoison_memory_region(values, (size_t)(length + 1) * sizeof(double));
#endif
            }
        }
        free(storage);
        free(values);
    }
    /* Scalar roots must not convert non-finite payloads to integer handles. */
    mark_value(&marks, NAN, PYIB_TAG_FLOAT);
    mark_value(&marks, -INFINITY, PYIB_TAG_FLOAT);
    mark_value(&marks, -42, PYIB_TAG_INT);
    free(bits);
    force_gc();
    assert(pyib_string_ptrs[pyib_id_index_of(child)] == NULL);
}

static void retained_graph(void) {
    for (int round = 0; round < 40; round++) {
        double root = pyib_list_new();
        double dict = pyib_dict_new();
        double set = pyib_set_new();
        double object = pyib_object_new(0, 33);
        double key = pyib_str_new("key", 3);
        double value = pyib_str_new("value", 5);
        double member = pyib_str_new("member", 6);
        double attribute = pyib_str_new("attribute", 9);
        double range = pyib_range_new(0, 10, 1);
        double complex = pyib_complex_new(2, 3);
        double base = pyib_array_ones(8);
        double view = pyib_array_slice(base, 1, 5, 1);
        pyib_dict_store(dict, key, PYIB_TAG_STRING, value, PYIB_TAG_STRING);
        pyib_dict_store(dict, 42, PYIB_TAG_INT, root, PYIB_TAG_LIST); /* cycle */
        for (int i = 0; i < 50; i++) {
            pyib_set_add(set, i, PYIB_TAG_INT);
        }
        for (int i = 0; i < 50; i += 2) {
            pyib_set_discard(set, i, PYIB_TAG_INT); /* tombstones */
        }
        pyib_set_add(set, member, PYIB_TAG_STRING);
        int slots = pyib_id_index_of(pyib_object_attrs[pyib_id_index_of(object)]);
        pyib_slot_values[slots][32] = attribute;
        pyib_slot_tags[slots][32] = PYIB_TAG_STRING;
        pyib_list_append(root, dict, PYIB_TAG_DICT);
        pyib_list_append(root, set, PYIB_TAG_SET);
        pyib_list_append(root, object, PYIB_TAG_OBJECT);
        pyib_list_append(root, range, PYIB_TAG_RANGE);
        pyib_list_append(root, complex, PYIB_TAG_COMPLEX);
        pyib_list_append(root, view, PYIB_TAG_ARRAY);
        pyib_list_append(root, root, PYIB_TAG_CLOSURE); /* same list layout */
        double garbage = pyib_str_new("garbage", 7);
        for (int pass = 0; pass < 3; pass++) {
            pyib_gc_root_push(root, PYIB_TAG_TUPLE);
            force_gc();
            assert(pyib_string_ptrs[pyib_id_index_of(key)] != NULL);
            assert(pyib_string_ptrs[pyib_id_index_of(value)] != NULL);
            assert(pyib_string_ptrs[pyib_id_index_of(member)] != NULL);
            assert(pyib_string_ptrs[pyib_id_index_of(attribute)] != NULL);
            assert(pyib_string_ptrs[pyib_id_index_of(garbage)] == NULL);
            assert(pyib_array_sum(view) == 4);
            assert(pyib_range_length(range) == 10);
            assert(pyib_complex_real(complex) == 2);
        }
        force_gc(); /* no roots: reclaim the cycle and every child */
        assert(pyib_list_capacities[pyib_id_index_of(root)] == 0);
        assert(pyib_dict_capacities[pyib_id_index_of(dict)] == 0);
        assert(pyib_set_keys[pyib_id_index_of(set)] == NULL);
        assert(pyib_object_class[pyib_id_index_of(object)] < 0);
        assert(pyib_slot_counts[slots] < 0);
        assert(pyib_array_data[pyib_id_index_of(base)] == NULL);
        assert(pyib_string_ptrs[pyib_id_index_of(attribute)] == NULL);
    }
}

static void registered_frames(void) {
    double message = pyib_str_new("exception", 9);
    double args = pyib_list_new();
    pyib_list_append(args, message, PYIB_TAG_STRING);
    double *messages = &message, *arguments = &args;
    int32_t cause = -1, count = 1, active = -1, code = 1, link = 0, free_head = 0;
    uint32_t gen = 0, *gens = &gen;
    const int32_t *causes = &cause;
    int32_t *codes = &code, *links = &link;
    pyib_gc_register_exceptions(&messages, &arguments, &causes, &count,
                               &active, &active, &codes, &gens, &links, &free_head);
    double *frame = calloc(33, sizeof(double)), **frames = &frame;
    int32_t *tags = calloc(33, sizeof(int32_t)), **frame_tags = &tags;
    frame[32] = 0; /* exception id */
    tags[32] = PYIB_TAG_EXCEPTION;
    int32_t kind = 0, done = 0, generation = 0, state = 0, gen_free = 0, slots = 33;
    int32_t *kinds = &kind, *dones = &done, *generations = &generation, *states = &state;
    pyib_gc_register_generators(&frames, &frame_tags, &kinds, &dones, &count,
                               &slots, 1, &generations, &states, &gen_free);
    pyib_gc_root_push(pyib_id_pack(0, 0), PYIB_TAG_GENERATOR);
    force_gc();
    assert(done == 0 && code == 1);
    assert(pyib_string_ptrs[pyib_id_index_of(message)] != NULL);
    force_gc();
    assert(done == 1 && frame == NULL && tags == NULL);
    assert(code == -1 && gen == 1 && generation == 1);
    assert(free_head == 1 && gen_free == 1);
    assert(pyib_string_ptrs[pyib_id_index_of(message)] == NULL);
    pyib_gc_register_generators(NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL);
    pyib_gc_register_exceptions(NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL);
}

static void scratch_growth(void) {
    /* First growth failure must neither sweep nor clear allocation debt. */
    double root = pyib_list_new();
    fail_growth = 1;
    int32_t debt = pyib_gc_allocated;
    force_gc();
    assert(pyib_gc_allocated == debt);
    assert(pyib_list_capacities[pyib_id_index_of(root)] != 0);
    fail_growth = 0;
    pyib_gc_root_push(root, PYIB_TAG_LIST);
    force_gc();
    int calls = scratch_allocations;
    for (int i = 0; i < 20; i++) {
        pyib_gc_root_push(root, PYIB_TAG_LIST);
        force_gc();
    }
    assert(scratch_allocations == calls); /* no allocations in steady state */
    uint8_t *old = pyib_gc_bits;
    size_t capacity = pyib_gc_bits_capacity;
    for (size_t i = 0; i < capacity * 8 + 17; i++) {
        pyib_list_append(root, pyib_list_new(), PYIB_TAG_LIST);
    }
    fail_growth = 1;
    debt = pyib_gc_allocated;
    pyib_gc_root_push(root, PYIB_TAG_LIST);
    force_gc();
    assert(pyib_gc_bits == old && pyib_gc_bits_capacity == capacity);
    assert(pyib_gc_allocated == debt);
    fail_growth = 0;
    pyib_gc_root_push(root, PYIB_TAG_LIST);
    force_gc();
    assert(pyib_gc_bits_capacity > capacity);
    for (int i = 0; i < pyib_next_list_id; i++) {
        assert(pyib_list_capacities[i] != 0);
    }
    force_gc();
    for (int i = 0; i < pyib_next_list_id; i++) {
        assert(pyib_list_capacities[i] == 0);
    }
}

static void regex_lifecycle(void) {
    double source = pyib_str_new("(?P<x>a+)", 9);
    double pattern = pyib_re_compile(source, 0);
    double subject = pyib_str_new("aaa1", 4);
    double match = pyib_re_search(pattern, subject);
    pyib_gc_root_push(match, PYIB_TAG_MATCH);
    force_gc();
    assert(pyib_re_start(match, 0, 0) == 0);
    assert(pyib_str_length(pyib_re_pattern_source(pattern)) == 9);
    double dead = pyib_re_compile(pyib_str_new("b+", 2), 0);
    pyib_gc_root_push(match, PYIB_TAG_MATCH);
    force_gc();
    double reused = pyib_re_compile(pyib_str_new("c+", 2), 0);
    assert(pyib_id_index_of(dead) == pyib_id_index_of(reused));
    assert(dead != reused);
    for (int i = 0; i < 100; i++) {
        pyib_re_search(reused, pyib_str_new("ccc", 3));
        pyib_gc_root_push(match, PYIB_TAG_MATCH);
        pyib_gc_root_push(reused, PYIB_TAG_PATTERN);
        force_gc();
    }
    double name = pyib_str_new("x", 1);
    assert(pyib_str_length(pyib_re_group(match, name, 1)) == 3);
    force_gc();
    assert(pyib_string_ptrs[pyib_id_index_of(subject)] == NULL);
    assert(pyib_string_ptrs[pyib_id_index_of(source)] == NULL);
}

static void inplace_sets(void) {
    const int lengths[] = {3, 1, 1, 2};
    for (int frozen = 0; frozen < 2; frozen++) {
        for (int op = 0; op < 4; op++) {
            double a = pyib_set_new(), b = pyib_set_new();
            pyib_set_add(a, 1, PYIB_TAG_INT);
            pyib_set_add(a, 2, PYIB_TAG_INT);
            pyib_set_add(b, 2, PYIB_TAG_INT);
            pyib_set_add(b, 3, PYIB_TAG_INT);
            if (frozen) {
                double elements = pyib_set_to_list(a);
                double immutable = pyib_frozenset_from_list(elements);
                pyib_list_release(elements);
                pyib_set_release(a);
                a = immutable;
            }
            double result = pyib_set_inplace(a, b, PYIB_TAG_SET, op);
            assert((result == a) == !frozen);
            assert(pyib_set_is_frozen(result) == (bool)frozen);
            assert(pyib_set_length(result) == lengths[op]);
            if (frozen) assert(pyib_set_length(a) == 2);
            pyib_gc_root_push(a, PYIB_TAG_SET);
            pyib_gc_root_push(result, PYIB_TAG_SET);
            force_gc();
            assert(pyib_set_length(result) == lengths[op]);
            force_gc();
        }
    }
}

static void rooted_calls(void) {
    assert(pyib_gc_roots_mark() == 0);
    assert(pyib_gc_can_collect(true));
    assert(!pyib_gc_can_collect(false));
    double held = pyib_list_new();
    pyib_list_append(held, 123, PYIB_TAG_INT);
    pyib_gc_root_push(held, PYIB_TAG_LIST);
    pyib_gc_roots_preserve();
    int32_t depth = pyib_gc_function_enter();
    assert(!pyib_gc_can_collect(true));
    assert(pyib_gc_can_collect(false));
    force_gc();
    force_gc(); /* the suspended caller survives both root resets */
    assert(pyib_list_lengths[pyib_id_index_of(held)] == 1);
    int32_t inner = pyib_gc_function_enter();
    assert(!pyib_gc_can_collect(false));
    pyib_gc_function_leave(inner);
    assert(pyib_gc_can_collect(false));
    int32_t outer_mark = pyib_gc_roots_mark();
    double extra = pyib_list_new();
    pyib_gc_root_push(extra, PYIB_TAG_LIST);
    pyib_gc_roots_preserve();
    force_gc();
    assert(pyib_list_capacities[pyib_id_index_of(extra)] != 0);
    pyib_gc_roots_restore(outer_mark);
    force_gc();
    assert(pyib_list_capacities[pyib_id_index_of(extra)] == 0);
    assert(pyib_list_capacities[pyib_id_index_of(held)] != 0);
    pyib_gc_function_leave(depth);
    pyib_gc_roots_restore(0);
    force_gc();
    assert(pyib_list_capacities[pyib_id_index_of(held)] == 0);
    int32_t allocated = pyib_gc_allocated;
    int32_t watermark = pyib_next_list_id;
    double recycled = pyib_list_new();
    assert(pyib_next_list_id == watermark);
    assert(pyib_gc_allocated == allocated + 1);
    pyib_list_release(recycled);
    assert(pyib_gc_can_collect(true));
    assert(!pyib_gc_can_collect(false));
}

static void pinned_callbacks(void) {
    for (int round = 0; round < 100; round++) {
        double child = pyib_str_new("retained capture", 16);
        double closure = pyib_list_new();
        pyib_list_append(closure, child, PYIB_TAG_STRING);
        int32_t slot = pyib_gc_pin(closure, PYIB_TAG_CLOSURE);
        force_gc();
        assert(pyib_string_ptrs[pyib_id_index_of(child)] != NULL);
        assert(pyib_list_value_ptrs[pyib_id_index_of(closure)] != NULL);
        pyib_gc_unpin(slot);
        force_gc();
        assert(pyib_string_ptrs[pyib_id_index_of(child)] == NULL);
        assert(pyib_list_value_ptrs[pyib_id_index_of(closure)] == NULL);
    }
    assert(pyib_gc_pin_count <= 1); /* Native registration churn reuses slots. */
}

int main(int argc, char **argv) {
    if (argc == 2) {
        double old = pyib_re_compile(pyib_str_new("a", 1), 0);
        force_gc();
        pyib_re_compile(pyib_str_new("b", 1), 0);
        pyib_re_group_count(old); /* must reject the stale generation */
        return 99;
    }
    scratch_growth();
    scan_boundaries();
    retained_graph();
    registered_frames();
    regex_lifecycle();
    inplace_sets();
    rooted_calls();
    pinned_callbacks();
    puts("GC: scan boundaries, cycles, all tables, reuse and allocation failure passed");
    return 0;
}
