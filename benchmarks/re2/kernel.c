/* Benchmark-only access to the unchanged Pike VM. No production source edits.
 * Include the original TU to expose re_run without adding a runtime API.
 * Matching returns all capture spans, without allocating public match objects.
 */
#include "stdlib/regex.c"

/* Generated-program globals, matching benchmarks/bench_runtime.c. */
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

typedef struct {
    double id;
    ReProg *program;
} BenchPattern;

double bench_pyib_source(const char *pattern, int32_t length) {
    return pyib_str_new(pattern, length);
}

void *bench_pyib_compile(double source, int32_t flags) {
    BenchPattern *out = malloc(sizeof(*out));
    if (!out) abort();
    out->id = pyib_re_compile(source, flags);
    out->program = prog_at(out->id, "benchmark");
    return out;
}

void bench_pyib_destroy(void *opaque) {
    /* The driver owns exactly one compiled pattern at a time. */
    pyib_re_gc_begin();
    pyib_re_gc_sweep();
    free(opaque);
}

int bench_pyib_groups(void *opaque) {
    return ((BenchPattern *)opaque)->program->ngroups;
}

int bench_pyib_match(void *opaque, const char *subject, int32_t length,
                     int anchor, int32_t *slots) {
    ReProg *program = ((BenchPattern *)opaque)->program;
    return re_run(program, subject, length, 0, anchor != 0, anchor == 2,
                  slots, 2 * (program->ngroups + 1));
}

static void no_visit(void *context, double value, int32_t tag) {
    (void)context; (void)value; (void)tag;
}

int bench_pyib_public_check(void *opaque, const char *subject, int32_t length,
                            int anchor, const int32_t *expected, int found) {
    BenchPattern *pattern = opaque;
    double text = pyib_str_new(subject, length);
    double match = re_apply(pattern->id, text, 0, anchor != 0, anchor == 2);
    int okay = (match >= 0) == found;
    if (okay && found) {
        ReMatch *actual = match_at(match);
        okay = memcmp(actual->slots, expected,
                      (size_t)(2 * (actual->ngroups + 1)) * sizeof(int32_t)) == 0;
    }
    pyib_re_gc_begin();
    pyib_re_gc_trace(pattern->id, PYIB_TAG_PATTERN, no_visit, NULL);
    pyib_re_gc_sweep();
    pyib_str_release(text);
    return okay;
}
