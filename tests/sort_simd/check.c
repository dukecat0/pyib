/* Direct production-runtime regression: no compiler or test-only kernel.
 * CHECK deliberately survives -DNDEBUG. No global runtime tables in threads. */
#define _GNU_SOURCE
#include "pyib_rt.h"
#include "sort.h"
#include <inttypes.h>
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

static const char *context = "startup";
#define CHECK(x) do { if (!(x)) { \
    fprintf(stderr, "sort_simd: %s:%d: %s [%s]\n", __FILE__, __LINE__, #x, context); \
    exit(1); } } while (0)

typedef struct { double value; int32_t tag, index; } Record;
typedef struct { unsigned char *map, *body; size_t mapped, capacity; double *values; } Guard;
static uint64_t helper_cases, accepted, rejected, list_cases, nan_cases;
static int32_t target;
static FILE *nan_output;
static uint64_t next_random(uint64_t *s) {
    *s += UINT64_C(0x9e3779b97f4a7c15);
    uint64_t z = *s;
    z = (z ^ (z >> 30)) * UINT64_C(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)) * UINT64_C(0x94d049bb133111eb);
    return z ^ (z >> 31);
}
static uint64_t bits(double x) { uint64_t b; memcpy(&b, &x, 8); return b; }
static double number(uint64_t b) { double x; memcpy(&x, &b, 8); return x; }
static void *allocate(size_t n) { void *p = malloc(n ? n : 1); CHECK(p); return p; }
static int compare_record(const void *aa, const void *bb) {
    const Record *a = aa, *b = bb;
    if (a->value < b->value) return -1;
    if (a->value > b->value) return 1;
    return (a->index > b->index) - (a->index < b->index);
}
static int compare_bits(const void *aa, const void *bb) {
    uint64_t a, b; memcpy(&a, aa, 8); memcpy(&b, bb, 8);
    return (a > b) - (a < b);
}
static Record *reference(const double *a, const int32_t *tags, int32_t n, int32_t tag) {
    Record *r = allocate((size_t)n * sizeof *r);
    for (int32_t i = 0; i < n; ++i) r[i] = (Record){a[i], tags ? tags[i] : tag, i};
    qsort(r, (size_t)n, sizeof *r, compare_record);
    return r;
}
static Guard guard_new(int32_t n, int at_end) {
    size_t page = (size_t)sysconf(_SC_PAGESIZE), bytes = (size_t)n * 8;
    size_t capacity = ((bytes ? bytes : 1) + page - 1) / page * page;
    unsigned char *map = mmap(NULL, capacity + 2 * page, PROT_NONE,
                              MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    CHECK(map != MAP_FAILED);
    unsigned char *body = map + page;
    CHECK(mprotect(body, capacity, PROT_READ | PROT_WRITE) == 0);
    memset(body, 0xa5, capacity);
    double *values = (double *)(at_end ? body + capacity - bytes : body);
    return (Guard){map, body, capacity + 2 * page, capacity, values};
}
static void guard_free(Guard g, int32_t n) {
    unsigned char *start = (unsigned char *)g.values, *end = start + (size_t)n * 8;
    for (unsigned char *p = g.body; p < start; ++p) CHECK(*p == 0xa5);
    for (unsigned char *p = end; p < g.body + g.capacity; ++p) CHECK(*p == 0xa5);
    CHECK(munmap(g.map, g.mapped) == 0);
}
/* Independently evaluate the documented disorder threshold, not kernel output. */
static int direction_changes(const double *a, int32_t n) {
    int previous = 0, changes = 0;
    if (n < 4096) return 0;
    for (size_t k = 1; k <= 32; ++k) {
        size_t at = (size_t)(n - 1) * k / 32;
        int d = (a[at] > a[at - 1]) - (a[at] < a[at - 1]);
        if (d) { if (previous && previous != d) ++changes; previous = d; }
    }
    return changes;
}
static void force_disorder(double *a, int32_t n) {
    for (size_t k = 1; k <= 32; ++k) {
        size_t at = (size_t)(n - 1) * k / 32;
        a[at - 1] = k % 2 ? -12345 : 12345;
        a[at] = -a[at - 1];
    }
}
static int sampled(int32_t n, int32_t i) {
    for (size_t k = 1; k <= 32; ++k) {
        size_t at = (size_t)(n - 1) * k / 32;
        if ((size_t)i == at || (size_t)i == at - 1) return 1;
    }
    return 0;
}
/* Held-out deterministic seeds; no benchmark input generator is reused. */
static void generate(double *a, int32_t n, int distribution, uint64_t seed) {
    for (int32_t i = 0; i < n; ++i) {
        uint64_t r = next_random(&seed);
        switch (distribution) {
        case 0: a[i] = (double)((int64_t)(r % 2000001) - 1000000); break;
        case 1: a[i] = (double)(r % 9); break;
        case 2: a[i] = (double)i; break;
        case 3: a[i] = (double)(n - i); break;
        case 4: a[i] = 7; break;
        case 5: a[i] = (double)(i < n / 2 ? i : n - i); break;
        case 6: a[i] = (double)(i % 97); break;
        case 7: a[i] = (double)((i / 128) % 2 ? n - i : i); break;
        case 8: a[i] = (double)((int64_t)(r % 200001) - 100000) / 128; break;
        case 9:
            /* All finite binary64 exponents and signs, no negative zero. */
            if ((r & UINT64_C(0x7ff0000000000000)) == UINT64_C(0x7ff0000000000000))
                r ^= UINT64_C(0x0010000000000000);
            a[i] = number(r == UINT64_C(0x8000000000000000) ? 0 : r); break;
        case 10: a[i] = r % 7 == 0 ? INFINITY : r % 7 == 1 ? -INFINITY : (double)(r % 101); break;
        case 11: a[i] = (double)i; break;
        default: CHECK(0);
        }
    }
    if (distribution == 11 && n > 2) {
        for (int j = 0; j < 4; ++j) {
            int32_t x = (int32_t)(next_random(&seed) % (uint64_t)n);
            int32_t y = (int32_t)(next_random(&seed) % (uint64_t)n);
            double t = a[x]; a[x] = a[y]; a[y] = t;
        }
    }
}
static void check_helper(const double *input, int32_t n, int safe) {
    Record *expected = safe ? reference(input, NULL, n, PYIB_TAG_FLOAT) : NULL;
    int want = safe && n >= 4096 && direction_changes(input, n) >= 8 && target != 0;
    for (int at_end = 0; at_end <= 1; ++at_end) {
        Guard g = guard_new(n, at_end);
        memcpy(g.values, input, (size_t)n * 8);
        int got = pyib_sort_try_numeric(g.values, n);
        CHECK(got == want);
        if (got) {
            for (int32_t i = 0; i < n; ++i) CHECK(bits(g.values[i]) == bits(expected[i].value));
            ++accepted;
        } else {
            CHECK(memcmp(g.values, input, (size_t)n * 8) == 0);
            ++rejected;
        }
        ++helper_cases;
        guard_free(g, n);
    }
    free(expected);
}
static void check_list(const double *input, const int32_t *tags, int32_t n, int32_t tag, int has_nan) {
    Record *expected = has_nan ? NULL : reference(input, tags, n, tag);
    double list = pyib_list_new_reserved(n);
    for (int32_t i = 0; i < n; ++i) pyib_list_append(list, input[i], tags ? tags[i] : tag);
    pyib_list_sort(list);
    int32_t id = pyib_list_index(list);
    CHECK(pyib_list_lengths[id] == n);
    double *values = pyib_list_value_ptrs[id];
    int32_t *actual_tags = pyib_list_tag_ptrs[id];
    if (!has_nan) {
        for (int32_t i = 0; i < n; ++i) {
            CHECK(bits(values[i]) == bits(expected[i].value));
            CHECK(actual_tags[i] == expected[i].tag);
        }
    } else {
        /* NaN ordering is not a strict weak order: don't give it to qsort's
         * numeric comparator. Check bit multiset and exact off-mode output. */
        uint64_t *before = allocate((size_t)n * 8), *after = allocate((size_t)n * 8);
        memcpy(before, input, (size_t)n * 8); memcpy(after, values, (size_t)n * 8);
        qsort(before, (size_t)n, 8, compare_bits); qsort(after, (size_t)n, 8, compare_bits);
        CHECK(memcmp(before, after, (size_t)n * 8) == 0);
        for (int32_t i = 0; i < n; ++i) CHECK(actual_tags[i] == tag);
        CHECK(fwrite(&n, sizeof n, 1, nan_output) == 1);
        CHECK(fwrite(values, 8, (size_t)n, nan_output) == (size_t)n);
        CHECK(fwrite(actual_tags, 4, (size_t)n, nan_output) == (size_t)n);
        free(before); free(after); ++nan_cases;
    }
    pyib_list_release(list);
    free(expected); ++list_cases;
}

enum { THREADS = 8, THREAD_ROUNDS = 12 };
static pthread_barrier_t barrier;
typedef struct { int id, target; uint64_t accepted, rejected; } Thread;
static void *thread_main(void *arg) {
    Thread *t = arg;
    const int32_t n = 8193;
    double *input = allocate((size_t)n * 8), *work = allocate((size_t)n * 8);
    generate(input, n, 0, UINT64_C(0xd1b54a32d192ed03) + (uint64_t)t->id);
    force_disorder(input, n);
    Record *ref = reference(input, NULL, n, PYIB_TAG_FLOAT);
    int b = pthread_barrier_wait(&barrier);
    CHECK(b == 0 || b == PTHREAD_BARRIER_SERIAL_THREAD);
    /* First selector calls deliberately race, before runtime table init. */
    t->target = pyib_sort_simd_target();
    for (int round = 0; round < THREAD_ROUNDS; ++round) {
        memcpy(work, input, (size_t)n * 8);
        CHECK(pyib_sort_simd_target() == t->target);
        int got = pyib_sort_try_numeric(work, n);
        CHECK(got == (t->target != 0));
        if (got) {
            for (int32_t i = 0; i < n; ++i) CHECK(bits(work[i]) == bits(ref[i].value));
            ++t->accepted;
        } else { CHECK(memcmp(work, input, (size_t)n * 8) == 0); ++t->rejected; }
    }
    free(ref); free(work); free(input); return NULL;
}
static void run_threads(uint64_t *thread_accepted, uint64_t *thread_rejected) {
    pthread_t handles[THREADS]; Thread state[THREADS] = {{0}};
    CHECK(pthread_barrier_init(&barrier, NULL, THREADS) == 0);
    for (int i = 0; i < THREADS; ++i) {
        state[i].id = i;
        CHECK(pthread_create(&handles[i], NULL, thread_main, &state[i]) == 0);
    }
    for (int i = 0; i < THREADS; ++i) {
        CHECK(pthread_join(handles[i], NULL) == 0);
        CHECK(state[i].target == state[0].target);
        *thread_accepted += state[i].accepted; *thread_rejected += state[i].rejected;
    }
    CHECK(pthread_barrier_destroy(&barrier) == 0);
    target = state[0].target;
    CHECK(target >= 0 && target <= 3);
    const char *mode = getenv("PYIB_SORT_SIMD");
    char *saved = mode ? strdup(mode) : NULL;
    if (mode) CHECK(saved);
    if (mode && strcmp(mode, "auto") && strcmp(mode, "avx2")) CHECK(target == 0);
    if (mode && !strcmp(mode, "avx2")) CHECK(target <= 1);
    CHECK(setenv("PYIB_SORT_SIMD", target ? "off" : "auto", 1) == 0);
    CHECK(pyib_sort_simd_target() == target); /* Process cache ignores changes. */
    CHECK(saved ? setenv("PYIB_SORT_SIMD", saved, 1) == 0 : unsetenv("PYIB_SORT_SIMD") == 0);
    free(saved);
}
int main(int argc, char **argv) {
    CHECK(argc == 2);
    nan_output = fopen(argv[1], "wb"); CHECK(nan_output);
    uint64_t thread_accepted = 0, thread_rejected = 0;
    context = "threaded cold dispatch and TLS";
    run_threads(&thread_accepted, &thread_rejected);
    pyib_str_table_init(NULL, NULL, 0);
    CHECK(!pyib_sort_try_numeric(NULL, -1));
    CHECK(!pyib_sort_try_numeric(NULL, 0));
    static const int32_t sizes[] = {0,1,2,31,32,33,63,64,65,127,128,129,255,256,257,
                                    1023,2048,4094,4095,4096,4097,8191,8192,8193,16385,65537};
    static const uint64_t seeds[] = {UINT64_C(0x632be59bd9b4e019),
                                    UINT64_C(0x8cb92baa3f3d8dd7), UINT64_C(0xdb4f0b9175ae2165)};
    char label[160];
    for (size_t s = 0; s < sizeof seeds / sizeof *seeds; ++s) {
        for (size_t z = 0; z < sizeof sizes / sizeof *sizes; ++z) {
            int32_t n = sizes[z]; double *a = allocate((size_t)n * 8);
            int32_t *tags = allocate((size_t)n * sizeof *tags);
            for (int d = 0; d < 12; ++d) {
                snprintf(label, sizeof label, "seed=%zu n=%d distribution=%d", s, n, d); context = label;
                generate(a, n, d, seeds[s]);
                check_helper(a, n, 1);
                check_list(a, NULL, n, PYIB_TAG_FLOAT, 0);
                if (d < 8 || d == 11) check_list(a, NULL, n, PYIB_TAG_INT, 0);
            }
            /* Valid bools, then mixed ties: exact tag order and signed-zero
             * representation must travel with each stable element. */
            generate(a, n, 1, seeds[s]);
            for (int32_t i = 0; i < n; ++i) a[i] = (double)((int)a[i] % 2);
            context = "uniform boolean ties"; check_list(a, NULL, n, PYIB_TAG_BOOL, 0);
            for (int32_t i = 0; i < n; ++i) {
                tags[i] = i % 3 == 0 ? PYIB_TAG_INT : i % 3 == 1 ? PYIB_TAG_FLOAT : PYIB_TAG_BOOL;
                if (tags[i] == PYIB_TAG_FLOAT && a[i] == 0 && i % 2) a[i] = -0.0;
            }
            context = "mixed int/float/bool stable ties"; check_list(a, tags, n, 0, 0);
            free(tags); free(a);
        }
    }
    /* Force the prefilter to pass before injecting each unsafe bit pattern
     * at multiple proven UNSAMPLED offsets (including signaling NaNs). */
    static const int32_t bad_sizes[] = {4096,4097,8193};
    static const uint64_t unsafe[] = {UINT64_C(0x8000000000000000),
        UINT64_C(0x7ff8000000000001), UINT64_C(0x7ffabcde12345678),
        UINT64_C(0xfff8000000000042), UINT64_C(0x7ff0000000000001),
        UINT64_C(0xfff0000000000bad)};
    for (size_t z = 0; z < sizeof bad_sizes / sizeof *bad_sizes; ++z) {
        int32_t n = bad_sizes[z]; double *a = allocate((size_t)n * 8);
        generate(a, n, 0, seeds[0]); force_disorder(a, n);
        CHECK(direction_changes(a, n) >= 8);
        context = "forced disorder accepts, including both infinities";
        a[2] = INFINITY; a[3] = -INFINITY;
        check_helper(a, n, 1); check_list(a, NULL, n, PYIB_TAG_FLOAT, 0);
        for (int p = 0; p < 5; ++p) {
            int32_t at = p == 4 ? n - 1 : p * (n / 4);
            while (sampled(n, at)) --at;
            CHECK(at >= 0 && !sampled(n, at));
            double saved = a[at];
            for (size_t b = 0; b < sizeof unsafe / sizeof *unsafe; ++b) {
                snprintf(label, sizeof label, "unsafe n=%d at=%d bits=%016" PRIx64, n, at, unsafe[b]); context = label;
                a[at] = number(unsafe[b]);
                CHECK(direction_changes(a, n) >= 8);
                check_helper(a, n, 0);
                check_list(a, NULL, n, PYIB_TAG_FLOAT, b != 0);
            }
            a[at] = saved;
        }
        free(a);
    }
    CHECK(fclose(nan_output) == 0);
    CHECK(helper_cases == accepted + rejected);
    printf("{\"target\":%d,\"helper_cases\":%" PRIu64 ",\"accepted\":%" PRIu64
           ",\"rejected\":%" PRIu64 ",\"list_cases\":%" PRIu64 ",\"nan_cases\":%" PRIu64
           ",\"threads\":%d,\"thread_cases\":%d,\"thread_accepted\":%" PRIu64
           ",\"thread_rejected\":%" PRIu64 "}\n", target, helper_cases, accepted, rejected,
           list_cases, nan_cases, THREADS, THREADS * THREAD_ROUNDS, thread_accepted, thread_rejected);
    return 0;
}
