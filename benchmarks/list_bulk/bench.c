/* One bulk-list operation per process; setup excluded, results released. */
#include "pyib_rt.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static volatile double sink;
static double seconds(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec * 1e-9;
}

int main(int argc, char **argv) {
    assert(argc == 3);
    int n = atoi(argv[2]);
    int kind = !strcmp(argv[1], "copy") ? 0 : !strcmp(argv[1], "reverse") ? 1 :
               !strcmp(argv[1], "extend") ? 2 : !strcmp(argv[1], "concat") ? 3 : 4;
    double source = pyib_list_new_reserved(n);
    int32_t from = pyib_list_index(source);
    for (int i = 0; i < n; i++) pyib_list_append(source, i, PYIB_TAG_INT);
    if (kind == 4 && n) pyib_list_reserve(source, n * 2 - 1);
    int rounds = n > 1000 ? 200 : 300000;
    double start = seconds();
    for (int r = 0; r < rounds; r++) {
        double out;
        if (kind < 2) out = pyib_list_copy(source, kind == 1);
        else if (kind == 2) {
            out = pyib_list_new();
            pyib_list_extend(out, source);
        } else if (kind == 3) out = pyib_list_concat(source, source);
        else {
            pyib_list_extend(source, source);
            out = source;
        }
        int32_t id = pyib_list_index(out);
        int expected_length = kind >= 3 ? n * 2 : n;
        assert(pyib_list_lengths[id] == expected_length);
        if (n) {
            assert(pyib_list_value_ptrs[id][0] == (kind == 1 ? n - 1 : 0));
            assert(pyib_list_value_ptrs[id][expected_length - 1] == (kind == 1 ? 0 : n - 1));
        }
        sink = out;
        if (kind == 4) pyib_list_lengths[from] = n;
        else pyib_list_release(out);
    }
    printf("%.9f\n", (seconds() - start) * 1e6 / rounds);
    return 0;
}
