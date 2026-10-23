/* Test-only bridge; production runtime sources are compiled unchanged. */
#include "pyib_rt.h"
#include "bridge.h"
#include <assert.h>
struct sort_view bench_view(double packed) {
    int32_t id = pyib_list_index(packed);
    struct sort_view v = {pyib_list_value_ptrs[id], pyib_list_tag_ptrs[id],
                          pyib_list_lengths[id], 0};
    v.numeric = v.length && pyib_is_numeric_tag(v.tags[0]);
    return v;
}
void bench_init(void) { pyib_str_table_init(NULL, NULL, 0); }
double bench_create(const double *values, const int32_t *tags, int32_t n) {
    double id = pyib_list_new_reserved(n);
    for (int32_t i = 0; i < n; ++i) pyib_list_append(id, values[i], tags[i]);
    return id;
}
void bench_reset(double id, const double *values, const int32_t *tags, int32_t n) {
    struct sort_view v = bench_view(id);
    assert(v.length == n);
    memcpy(v.values, values, (size_t)n * sizeof *values);
    memcpy(v.tags, tags, (size_t)n * sizeof *tags);
}
void bench_release(double id) { pyib_list_release(id); }
double bench_string(const char *s, int32_t n) { return pyib_str_new(s, n); }
int bench_string_cmp(double a, double b) { return pyib_string_cmp(a, b); }
int32_t bench_tag(int kind) {
    const int32_t tags[] = {PYIB_TAG_INT, PYIB_TAG_FLOAT, PYIB_TAG_BOOL, PYIB_TAG_STRING};
    assert(kind >= 0 && kind < 4);
    return tags[kind];
}
