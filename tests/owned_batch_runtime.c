/* Owned byte storage must use ordinary collector lifetimes, not native pins
 * per element or an alternate heap. Compiled by run_owned_batches.py. */
#include "pyib_rt.h"
#include <assert.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
int32_t *pyib_exc_codes = NULL, *pyib_exc_gens = NULL, pyib_next_exc_id = 0;
double *pyib_exc_messages = NULL, *pyib_exc_args = NULL;
const char *const pyib_exc_class_names[] = {"Exception"};
const int32_t pyib_exc_class_count = 1, pyib_user_class_count = 0;
const int32_t pyib_user_class_bases_offsets[] = {0}, pyib_user_class_bases[] = {0},
              pyib_exc_parents[] = {-1};
static void collect(void) {
    pyib_gc_allocated = pyib_gc_threshold;
    pyib_gc_safepoint();
}
static double owner(int backend) {
    double list = pyib_list_new();
    pyib_owned_batch_enable(list, backend);
    return list;
}
static void *foreign(void *p) {
    double *v = p;
    pyib_owned_batch_append(v[0], v[1]);
    return NULL;
}
int main(int argc, char **argv) {
    assert(argc >= 2);
    int backend = atoi(argv[1]);
    pyib_gc_init(NULL, NULL, 0);
    if (argc > 2) {
        double values[] = {owner(backend), pyib_str_new("x", 1)};
        pthread_t thread;
        assert(!pthread_create(&thread, NULL, foreign, values));
        pthread_join(thread, NULL);
        return 9;
    }
    for (int repeat = 0; repeat < 3; repeat++) {
        double a = owner(backend), b = owner(backend);
        int pa = pyib_gc_pin(a, PYIB_TAG_LIST), pb = pyib_gc_pin(b, PYIB_TAG_LIST);
        double text = pyib_str_new("a\0\xc3\xa9x", 5);
        int id = pyib_str_index(text);
        uint32_t gen = pyib_string_gens[id];
        pyib_owned_batch_append(a, text);
        pyib_owned_batch_append(a, text);
        collect();
        assert(pyib_string_gens[id] != gen); // No retained child handle is needed.
        assert(pyib_owned_batch_live_count() == 2 && pyib_owned_batch_retained_bytes() > 0);
        double sep = pyib_str_new("|", 1), joined = pyib_owned_batch_join(sep, a);
        assert(pyib_str_length(joined) == 11 &&
               !memcmp(pyib_str_buffer(joined), "a\0\xc3\xa9x|a\0\xc3\xa9x", 11));
        assert(pyib_owned_batch_live_count() == 1);
        pyib_gc_unpin(pa);
        pyib_list_release(a);
        collect(); // b survives independently.
        assert(pyib_owned_batch_live_count() == 1);
        double empty = pyib_str_new("", 0);
        joined = pyib_owned_batch_join(empty, b);
        assert(pyib_str_length(joined) == 0);
        assert(pyib_owned_batch_live_count() == 0 && pyib_owned_batch_retained_bytes() == 0);
        pyib_gc_unpin(pb);
        pyib_list_release(b);
        collect();
        double abandoned = owner(backend);
        text = pyib_str_new("partially built", 15);
        pyib_owned_batch_append(abandoned, text);
        assert(pyib_owned_batch_live_count() == 1);
        collect();
        assert(pyib_owned_batch_live_count() == 0 && pyib_owned_batch_retained_bytes() == 0);
    }
    const int lengths[] = {0, 1, 127, 128, 16383, 16384, 65536};
    for (size_t k = 0; k < sizeof lengths / sizeof *lengths; k++) {
        int n = lengths[k];
        char *bytes = malloc((size_t)n + 1);
        assert(bytes);
        for (int i = 0; i < n; i++)
            bytes[i] = (char)(i % 127); // Includes embedded NULs.
        double a = owner(backend);
        int pin = pyib_gc_pin(a, PYIB_TAG_LIST);
        double text = pyib_str_new(bytes, n);
        pyib_owned_batch_append(a, text);
        pyib_owned_batch_append(a, text);
        collect();
        double sep = pyib_str_new("|", 1), joined = pyib_owned_batch_join(sep, a);
        const char *out = pyib_str_buffer(joined);
        assert(pyib_str_length(joined) == 2 * n + 1 && out[n] == '|');
        assert(!memcmp(out, bytes, (size_t)n) && !memcmp(out + n + 1, bytes, (size_t)n));
        free(bytes);
        pyib_gc_unpin(pin);
        collect();
        assert(pyib_owned_batch_live_count() == 0 && pyib_owned_batch_retained_bytes() == 0);
    }
    puts("owned batch lifetimes ok");
    return 0;
}
