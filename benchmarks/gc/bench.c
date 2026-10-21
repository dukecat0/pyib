/* Direct collector benchmark: setup is untimed, every timed call collects.
 * Run via benchmarks/gc/bench.py. Each shape runs in a separate process. */
#include "pyib_rt.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

static double seconds(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec * 1e-9;
}

int main(int argc, char **argv) {
    assert(argc == 2);
    int shape = atoi(argv[1]);
    int length = shape == 0 ? 0 : 1000000;
    int rounds = shape == 0 ? 200000 : 200;
    double root = pyib_list_new_reserved(length);
    int32_t tag = PYIB_TAG_LIST;
    const double *roots[] = {&root};
    const int32_t *tags[] = {&tag};
    pyib_gc_init(roots, tags, 1);
    double child = pyib_str_new("retained", 8);
    for (int i = 0; i < length; i++) {
        int ref = shape == 4 || (shape == 3 && i % 4096 == 0);
        pyib_list_append(root, ref ? child : i,
                         ref ? PYIB_TAG_STRING :
                         shape == 1 ? PYIB_TAG_FLOAT :
                         shape == 5 ? PYIB_TAG_NONE : PYIB_TAG_INT);
    }
    pyib_gc_threshold = 0;
    pyib_gc_safepoint();
    double start = seconds();
    for (int i = 0; i < rounds; i++) {
        if (shape == 6) {
            for (int j = 0; j < 4096; j++) {
                double garbage = pyib_list_new();
                pyib_list_append(garbage, j, PYIB_TAG_INT);
            }
        }
        pyib_gc_threshold = 0;
        pyib_gc_safepoint();
    }
    double elapsed = seconds() - start;
    assert(pyib_list_lengths[pyib_id_index_of(root)] == length);
    if (shape == 3 || shape == 4) {
        assert(pyib_string_ptrs[pyib_id_index_of(child)] != NULL);
    }
    printf("%.3f\n", elapsed * 1e6 / rounds);
    return 0;
}
