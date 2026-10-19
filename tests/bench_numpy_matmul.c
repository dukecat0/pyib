/* Measure the public array ABI, with allocation/release included and input
 * construction, dynamic library loading and the first two products excluded. */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "arrays.h"

int32_t pyib_gc_allocated = 0;

static double seconds(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) exit(2);
    return (double)t.tv_sec + (double)t.tv_nsec * 1e-9;
}

int main(int argc, char **argv) {
    if (argc != 4) return 2;
    int n = atoi(argv[1]), iterations = atoi(argv[3]);
    if (n < 1 || n > 2048 || iterations < 1) return 2;
    const char *layout = argv[2];
    bool packed = !strcmp(layout, "packed"), batch = !strcmp(layout, "batch");
    int64_t shape[3] = {batch ? 16 : 1, n, packed ? n * 2 : n};
    double a = pyib_array_new_shape(PYIB_DTYPE_F64, batch ? 3 : 2, batch ? shape : shape + 1);
    double b = pyib_array_new(PYIB_DTYPE_F64, 2, n, n);
    for (int64_t i = 0; i < (int64_t)shape[0] * shape[1] * shape[2]; i++)
        pyib_array_set(a, (double)i, (double)(i % 17 - 8) / 32);
    for (int64_t i = 0; i < (int64_t)n * n; i++)
        pyib_array_set(b, (double)i, (double)(i % 13 - 6) / 16);
    if (!strcmp(layout, "transpose") || packed) a = pyib_array_transpose(a);
    if (packed) a = pyib_array_slice(a, 0, n * 2, 2);
    double first_seconds = 0;
    for (int i = 0; i < 2; i++) {
        double first_started = seconds();
        double c = pyib_array_matmul(a, b, -1, -1, 3);
        if (!i) first_seconds = seconds() - first_started;
        pyib_array_release(c);
    }
    double started = seconds(), result = 0;
    for (int i = 0; i < iterations; i++) {
        result = pyib_array_matmul(a, b, -1, -1, 3);
        if (i + 1 < iterations) pyib_array_release(result);
    }
    double elapsed = seconds() - started;
    printf("{\"seconds\":%.17g,\"first_seconds\":%.17g,\"checksum\":%.17g}\n",
           elapsed / iterations, first_seconds, pyib_array_sum(result));
    pyib_array_free_all();
    return 0;
}
