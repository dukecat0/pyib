#include "pyib_rt.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int32_t *pyib_exc_codes = NULL;
double *pyib_exc_messages = NULL;
double *pyib_exc_args = NULL;
int32_t *pyib_exc_gens = NULL;
int32_t pyib_next_exc_id = 0;
const char *const pyib_exc_class_names[] = {"Exception"};
const int32_t pyib_exc_class_count = 1;
const int32_t pyib_exc_parents[] = {0};
const int32_t pyib_user_class_count = 0;
const int32_t pyib_user_class_bases_offsets[] = {0};
const int32_t pyib_user_class_bases[] = {0};

static double root;
static int32_t root_tag = PYIB_TAG_NONE;
static const double *values[] = {&root};
static const int32_t *tags[] = {&root_tag};
static double text(const char *s) { return pyib_str_new(s, (int32_t)strlen(s)); }
static int row(double value) { return (int)pyib_id_index_of(value); }
static void collect(void) { pyib_gc_threshold = 0; pyib_gc_safepoint(); }
static int truth_calls, text_calls;
static int32_t exception_code;
static double custom_text(double tuple) {
    text_calls++;
    return pyib_tuple_type_id(tuple) == 0 ? text("custom tuple") : -1;
}
static double custom_truth(double tuple) {
    truth_calls++;
    if (truth_calls == 3) { exception_code = 1; return 0; }
    return pyib_tuple_type_id(tuple) != 0;
}

int main(void) {
    pyib_gc_init(values, tags, 1);
    for (int iteration = 0; iteration < 2000; ++iteration) {
        double child = pyib_list_new();
        pyib_list_append(child, iteration, PYIB_TAG_INT);
        double pair = pyib_list_new();
        pyib_list_append(pair, child, PYIB_TAG_LIST);
        pyib_list_append(pair, iteration + 1, PYIB_TAG_INT);
        root = pyib_tuple_subclass(pair, iteration % 32, text("Pair\nx\ny"));
        root_tag = PYIB_TAG_TUPLE;
        collect(); /* Specification string is dead; tuple still owns its child. */
        assert(strcmp(pyib_tuple_type_name(pair), "Pair") == 0);
        assert(strcmp(pyib_tuple_field_name(pair, 1), "y") == 0);
        assert(pyib_tuple_type_id(pair) == iteration % 32);
        assert(pyib_class_is(pair, PYIB_TAG_TUPLE, iteration % 32) == 1);
        double name = text("x");
        assert(pyib_tuple_attr_tag(pair, name) == PYIB_TAG_LIST);
        assert(pyib_tuple_attr_value(pair, name) == child);
        assert(pyib_list_capacities[row(child)] > 0);
        assert(pyib_list_value_ptrs[row(child)][0] == iteration);
        assert(pyib_tuple_attr_tag(pair, text("missing")) == -1);
        assert(pyib_tuple_attr_tag(pair, text("_fields")) == -2);
        assert(pyib_tuple_attr_tag(pair, text("count")) == -2);
        root_tag = PYIB_TAG_NONE;
        collect();
        assert(pyib_list_capacities[row(pair)] == 0);
        assert(pyib_list_capacities[row(child)] == 0);
        double plain = pyib_list_new();
        double second = pyib_list_new();
        assert(row(plain) == row(pair) || row(second) == row(pair));
        assert(plain != pair && second != pair);
        assert(pyib_tuple_type_id(plain) == -1);
        assert(pyib_tuple_type_id(second) == -1);
        assert(pyib_tuple_type_name(plain) == NULL);
        pyib_list_release(plain);
        pyib_list_release(second);
    }
    pyib_list_free_all();
    pyib_list_free_all();
    double empty = pyib_tuple_subclass(pyib_list_new(), 0, text("Empty"));
    assert(strcmp(pyib_tuple_type_name(empty), "Empty") == 0);
    assert(pyib_tuple_field_name(empty, 0) == NULL);
    pyib_register_exception_state(&exception_code);
    assert(pyib_tuple_text_of(empty) == -1);
    assert(pyib_tuple_truth_of(empty) == 0);
    pyib_register_tuple_text(custom_text);
    pyib_register_tuple_truth(custom_truth);
    double rendered = pyib_repr_of(empty, PYIB_TAG_TUPLE);
    assert(pyib_str_length(rendered) == 12 && memcmp(pyib_str_buffer(rendered), "custom tuple", 12) == 0);
    assert(text_calls == 1);
    double seq = pyib_list_new();
    pyib_list_append(seq, empty, PYIB_TAG_TUPLE);
    pyib_list_append(seq, empty, PYIB_TAG_TUPLE);
    pyib_list_append(seq, empty, PYIB_TAG_TUPLE);
    assert(pyib_any_all(seq, 0) == 0 && truth_calls == 3 && exception_code == 1);
    exception_code = 0;
    pyib_list_free_all();
    empty = pyib_list_new();
    assert(pyib_tuple_text_of(empty) == -1);
    assert(pyib_tuple_truth_of(empty) == 0);
    assert(text_calls == 1 && truth_calls == 3);
    pyib_list_free_all();
    int32_t status = -1;
    double subject = pyib_list_new();
    pyib_list_append(subject, 7, PYIB_TAG_INT);
    assert(pyib_tuple_repeat(subject, 1, PYIB_TAG_INT, &status) == subject && status == 0);
    root = pyib_tuple_repeat(subject, 3, PYIB_TAG_INT, &status);
    root_tag = PYIB_TAG_TUPLE;
    assert(status == 0 && root != subject && pyib_list_lengths[row(root)] == 3);
    assert(pyib_tuple_type_id(root) == -1);
    pyib_list_release(subject);
    collect();
    for (int i = 0; i < 3; ++i) assert(pyib_list_value_ptrs[row(root)][i] == 7);
    assert(pyib_tuple_repeat(root, 4294967296.0, PYIB_TAG_INT, &status) == 0 && status == 2);
    assert(pyib_tuple_repeat(root, 1, PYIB_TAG_FLOAT, &status) == 0 && status == 1);
    assert(pyib_tuple_repeat(root, 1, PYIB_TAG_OBJECT, &status) == 0 && status == 3);
    assert(pyib_tuple_repeat(root, -4294967296.0, PYIB_TAG_INT, &status) == pyib_tuple_empty() && status == 0);
    root_tag = PYIB_TAG_NONE;
    pyib_list_free_all();
    for (int iteration = 0; iteration < 3; ++iteration) {
        double canonical = pyib_tuple_empty();
        pyib_list_release(canonical);
        collect();
        assert(pyib_list_capacities[row(canonical)] > 0);
        assert(pyib_tuple_empty() == canonical);
        assert(pyib_tuple_finish(pyib_list_new()) == canonical);
        double borrowed = pyib_list_new();
        assert(pyib_tuple_from_iterable(borrowed, PYIB_TAG_TUPLE) == borrowed);
        assert(pyib_list_capacities[row(borrowed)] > 0);
        pyib_list_release(borrowed);
        double record = pyib_tuple_subclass(canonical, 0, text("Empty"));
        assert(record != canonical);
        assert(pyib_tuple_type_id(record) == 0);
        assert(pyib_tuple_type_id(canonical) == -1);
        assert(pyib_tuple_from_iterable(record, PYIB_TAG_TUPLE) == canonical);
        pyib_list_free_all();
    }
    puts("namedtuple runtime: metadata ownership, tracing, row reuse and teardown passed");
    return 0;
}
