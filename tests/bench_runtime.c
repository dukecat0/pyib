/* The runtime's primitives, timed one per process. Driven by bench_runtime.py.
 *
 * Every workload prints one line, `label<TAB>nanoseconds`, and the harness runs
 * this once per workload so that nothing is measured after somebody else's
 * allocations. See bench_runtime.py for why that matters.
 *
 * Built by bench_runtime.py with -flto over every runtime source; see there.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

/* What a generated program defines and a bare harness does not. The runtime
 * refers to these; nothing here reaches them. */
int32_t *pyib_exc_codes = NULL;
double *pyib_exc_messages = NULL;
double *pyib_exc_args = NULL;
int32_t *pyib_exc_gens = NULL;
int32_t pyib_next_exc_id = 0;
const char *const pyib_exc_class_names[] = {"Exception"};
const int32_t pyib_exc_class_count = 1;
const int32_t pyib_user_class_count = 0;
const int32_t pyib_user_class_bases_offsets[] = {0};
const int32_t pyib_user_class_bases[] = {0};

static uint64_t rng = 0x9e3779b97f4a7c15ull;
static uint64_t rnd(void) {
    rng ^= rng << 13;
    rng ^= rng >> 7;
    rng ^= rng << 17;
    return rng;
}

static volatile double sink_value;
static volatile int32_t sink_flag;

static struct timespec started;
static void tick(void) { clock_gettime(CLOCK_MONOTONIC, &started); }
static double tock(long count) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    double ns = (double)(now.tv_sec - started.tv_sec) * 1e9
                + (double)(now.tv_nsec - started.tv_nsec);
    return ns / (double)count;
}

static double text(const char *literal) {
    return pyib_str_new(literal, (int32_t)strlen(literal));
}

/* Sizes. READS and TEMPS are per-operation loops; SCALE is the number of live
 * things the accumulating workloads build, and has to match bench_runtime.py. */
#define READS 2000000L
#define TEMPS 400000L
#define SCALE 400000L
#define SORTED_LENGTH 200000

/* ------------------------------------------------------------------- reads */

/* How many keys the lookup rows draw from.
 *
 * The keys are drawn from an array rather than generated in the loop so that
 * this side does the same work per iteration as the CPython side, which cannot
 * avoid a list index to reach its key. A random number generator inline here
 * would be cheaper than that index and the ratio would flatter pyib by the
 * difference. */
#define KEYS (1 << 16)

static double read_only(int which, const char **label) {
    switch (which) {
        case 0: {
            *label = "dict lookup hit, int key";
            double d = pyib_dict_new();
            for (long i = 0; i < SCALE; i++) {
                pyib_dict_store(d, (double)i, PYIB_TAG_INT, (double)i, PYIB_TAG_INT);
            }
            double *keys = malloc(KEYS * sizeof *keys);
            for (int i = 0; i < KEYS; i++) keys[i] = (double)(rnd() % SCALE);
            tick();
            for (long i = 0; i < READS; i++) {
                sink_flag = pyib_dict_find(d, keys[i & (KEYS - 1)], PYIB_TAG_INT);
            }
            double ns = tock(READS);
            free(keys);
            return ns;
        }
        case 1: {
            *label = "dict lookup miss, int key";
            double d = pyib_dict_new();
            for (long i = 0; i < SCALE; i++) {
                pyib_dict_store(d, (double)i, PYIB_TAG_INT, (double)i, PYIB_TAG_INT);
            }
            double *keys = malloc(KEYS * sizeof *keys);
            for (int i = 0; i < KEYS; i++) keys[i] = (double)(SCALE + i);
            tick();
            for (long i = 0; i < READS; i++) {
                sink_flag = pyib_dict_find(d, keys[i & (KEYS - 1)], PYIB_TAG_INT);
            }
            double ns = tock(READS);
            free(keys);
            return ns;
        }
        case 2: {
            *label = "dict lookup hit, str key";
            double d = pyib_dict_new();
            double *rows = malloc((size_t)SCALE * sizeof *rows);
            for (long i = 0; i < SCALE; i++) {
                char buffer[24];
                int length = snprintf(buffer, sizeof buffer, "key%08ld", i);
                rows[i] = pyib_str_new(buffer, length);
                pyib_dict_store(d, rows[i], PYIB_TAG_STRING, (double)i, PYIB_TAG_INT);
            }
            double *keys = malloc(KEYS * sizeof *keys);
            for (int i = 0; i < KEYS; i++) keys[i] = rows[rnd() % SCALE];
            tick();
            for (long i = 0; i < READS; i++) {
                sink_flag = pyib_dict_find(d, keys[i & (KEYS - 1)], PYIB_TAG_STRING);
            }
            double ns = tock(READS);
            free(keys);
            free(rows);
            return ns;
        }
        case 3:
        case 4: {
            bool hit = which == 3;
            *label = hit ? "set contains hit, int" : "set contains miss, int";
            double s = pyib_set_new();
            for (long i = 0; i < SCALE; i++) {
                pyib_set_add(s, (double)i, PYIB_TAG_INT);
            }
            double *keys = malloc(KEYS * sizeof *keys);
            for (int i = 0; i < KEYS; i++) {
                keys[i] = hit ? (double)(rnd() % SCALE) : (double)(SCALE + i);
            }
            tick();
            for (long i = 0; i < READS; i++) {
                sink_flag = pyib_set_contains(s, keys[i & (KEYS - 1)], PYIB_TAG_INT);
            }
            double ns = tock(READS);
            free(keys);
            return ns;
        }
        default: break;
    }

    double haystack = text("the quick brown fox jumps over");
    double other = text("the lazy dog and then some more");
    double present = text("jumps");
    double absent = text("zebra");
    switch (which) {
        case 5:
            *label = "str find, hit";
            tick();
            for (long i = 0; i < READS; i++) sink_value = pyib_str_find(haystack, present);
            return tock(READS);
        case 6:
            *label = "str find, miss";
            tick();
            for (long i = 0; i < READS; i++) sink_value = pyib_str_find(haystack, absent);
            return tock(READS);
        case 7:
            *label = "str startswith";
            tick();
            for (long i = 0; i < READS; i++) sink_flag = pyib_str_startswith(haystack, present);
            return tock(READS);
        case 8:
            *label = "str compare";
            tick();
            for (long i = 0; i < READS; i++) sink_flag = pyib_string_cmp(haystack, other);
            return tock(READS);
        default:
            *label = "str equal, differ";
            tick();
            for (long i = 0; i < READS; i++) sink_flag = pyib_string_eq(haystack, other);
            return tock(READS);
    }
}

/* ------------------------------------------------------------------ temps */

/* Each of these produces a string and then releases it, which is the shape a
 * loop body has: the temporary dies before the next iteration and its table row
 * comes back round. Measuring without the release measures a string table
 * growing through hundreds of thousands of cold rows instead. */
static double temporaries(int which, const char **label) {
    double subject = text("the quick brown fox jumps over");
    double needle = text("jumps");
    double replacement = text("zebra");
    double space = text(" ");
    double mixed = text("Hello, World");
    double parts = pyib_str_split(subject, space);
    char buffer[32];

    switch (which) {
        case 0:
            *label = "str new (10 bytes)";
            tick();
            for (long i = 0; i < TEMPS; i++) {
                int length = snprintf(buffer, sizeof buffer, "n%09ld", i);
                double v = pyib_str_new(buffer, length);
                sink_value = v;
                pyib_str_release(v);
            }
            return tock(TEMPS);
        case 1:
            *label = "str concat (30+31)";
            tick();
            for (long i = 0; i < TEMPS; i++) {
                double v = pyib_str_concat(subject, replacement);
                sink_value = v;
                pyib_str_release(v);
            }
            return tock(TEMPS);
        case 2:
            *label = "str slice [4:15]";
            tick();
            for (long i = 0; i < TEMPS; i++) {
                double v = pyib_str_slice(subject, 4, false, 15, false, 1, false);
                sink_value = v;
                pyib_str_release(v);
            }
            return tock(TEMPS);
        case 3:
            *label = "str upper (12)";
            tick();
            for (long i = 0; i < TEMPS; i++) {
                double v = pyib_str_upper(mixed);
                sink_value = v;
                pyib_str_release(v);
            }
            return tock(TEMPS);
        case 4:
            *label = "str replace";
            tick();
            for (long i = 0; i < TEMPS; i++) {
                double v = pyib_str_replace(subject, needle, replacement);
                sink_value = v;
                pyib_str_release(v);
            }
            return tock(TEMPS);
        case 5:
            *label = "str split, 6 parts";
            tick();
            for (long i = 0; i < TEMPS; i++) {
                double list = pyib_str_split(subject, space);
                int32_t id = pyib_list_index(list);
                for (int32_t j = 0; j < pyib_list_lengths[id]; j++) {
                    pyib_str_release(pyib_list_value_ptrs[id][j]);
                }
                pyib_list_release(list);
            }
            return tock(TEMPS);
        default:
            *label = "str join, 6 parts";
            tick();
            for (long i = 0; i < TEMPS; i++) {
                double v = pyib_str_join(space, parts);
                sink_value = v;
                pyib_str_release(v);
            }
            return tock(TEMPS);
    }
}

/* ------------------------------------------------------------ accumulating */

/* These keep everything they build, and the CPython side keeps it too, which is
 * what makes them comparable. They are the workloads where a table growing
 * through cold rows is the thing being measured, and legitimately so: a program
 * that reads a file into a list of lines pays exactly this. */
static double accumulating(int which, const char **label) {
    char buffer[32];
    switch (which) {
        case 0: {
            *label = "build a list of 400k ints";
            double xs = pyib_list_new();
            tick();
            for (long i = 0; i < SCALE; i++) pyib_list_append(xs, (double)i, PYIB_TAG_INT);
            return tock(SCALE);
        }
        case 1: {
            *label = "build a list of 400k strings";
            double xs = pyib_list_new();
            tick();
            for (long i = 0; i < SCALE; i++) {
                int length = snprintf(buffer, sizeof buffer, "item%08ld", i);
                pyib_list_append(xs, pyib_str_new(buffer, length), PYIB_TAG_STRING);
            }
            return tock(SCALE);
        }
        case 2: {
            *label = "build a 400k int set";
            double s = pyib_set_new();
            tick();
            for (long i = 0; i < SCALE; i++) pyib_set_add(s, (double)i, PYIB_TAG_INT);
            return tock(SCALE);
        }
        case 3: {
            *label = "build a 400k int->int dict";
            double d = pyib_dict_new();
            tick();
            for (long i = 0; i < SCALE; i++) {
                pyib_dict_store(d, (double)i, PYIB_TAG_INT, (double)i, PYIB_TAG_INT);
            }
            return tock(SCALE);
        }
        default: {
            *label = "build a 400k str->int dict";
            double d = pyib_dict_new();
            tick();
            for (long i = 0; i < SCALE; i++) {
                int length = snprintf(buffer, sizeof buffer, "item%08ld", i);
                pyib_dict_store(d, pyib_str_new(buffer, length), PYIB_TAG_STRING, (double)i,
                                PYIB_TAG_INT);
            }
            return tock(SCALE);
        }
    }
}

/* ------------------------------------------------------------------- sort */

static double sorting(int which, const char **label) {
    static const char *const names[] = {"sort: shuffled ints", "sort: already sorted",
                                        "sort: reversed",      "sort: nearly sorted",
                                        "sort: 32 distinct",   "sort: random strings"};
    *label = names[which];
    double xs = pyib_list_new_reserved(SORTED_LENGTH);
    for (int32_t i = 0; i < SORTED_LENGTH; i++) {
        double value;
        int32_t tag = PYIB_TAG_INT;
        switch (which) {
            case 0: value = (double)(rnd() % 1000000); break;
            case 1: value = (double)i; break;
            case 2: value = (double)(SORTED_LENGTH - i); break;
            /* One element in a hundred nudged out of place. */
            case 3: value = (double)i + (rnd() % 100 == 0 ? (double)(rnd() % 1000) : 0.0); break;
            case 4: value = (double)(rnd() % 32); break;
            default: {
                char buffer[24];
                int length = snprintf(buffer, sizeof buffer, "k%09llu",
                                      (unsigned long long)(rnd() % 1000000000));
                value = pyib_str_new(buffer, length);
                tag = PYIB_TAG_STRING;
                break;
            }
        }
        pyib_list_append(xs, value, tag);
    }
    tick();
    pyib_list_sort(xs);
    /* Per element, so it sits in the same column as everything else. */
    double ns = tock(SORTED_LENGTH);
    sink_value = pyib_list_value_ptrs[pyib_list_index(xs)][0];
    return ns;
}

int main(int argc, char **argv) {
    pyib_region_enter();
    if (argc < 3) {
        fprintf(stderr, "usage: bench_runtime <group> <index>\n");
        return 2;
    }
    const char *group = argv[1];
    int which = atoi(argv[2]);
    const char *label = "?";
    double ns;
    if (strcmp(group, "read") == 0) {
        ns = read_only(which, &label);
    } else if (strcmp(group, "temp") == 0) {
        ns = temporaries(which, &label);
    } else if (strcmp(group, "accum") == 0) {
        ns = accumulating(which, &label);
    } else if (strcmp(group, "sort") == 0) {
        ns = sorting(which, &label);
    } else {
        fprintf(stderr, "unknown group %s\n", group);
        return 2;
    }
    printf("%s\t%.4f\n", label, ns);
    return 0;
}
