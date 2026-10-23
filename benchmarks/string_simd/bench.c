/* Direct string-runtime benchmark. Build/run through bench.py, not pyib.
 * Inputs and validation are untimed; upper/lower allocation AND release are
 * timed. No LTO, and the volatile runtime-selected function pointer prevents
 * devirtualization/hoisting of repeated predicate calls. Eight distinct inputs
 * are selected by a runtime-seeded recurrence. No AVX2 is required.
 */
/* Darwin's sysctl headers need their BSD typedefs; do not hide them with a
 * strict POSIX feature level. Other hosts need POSIX clocks exposed. */
#if !defined(__APPLE__) && !defined(_POSIX_C_SOURCE)
#define _POSIX_C_SOURCE 200809L
#endif
#include "pyib_rt.h"
#include <errno.h>
#include <inttypes.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#ifdef __APPLE__
#include <sys/sysctl.h>
#endif

#define INPUTS 8
#define MAX_BATCH UINT64_C(1000000000)
typedef double (*kernel_fn)(double);
static kernel_fn volatile selected_kernel;

struct operation {
    const char *name;
    kernel_fn fn;
    int produces_string;
    const char *pattern;
    const char *unicode_suffix;
};
static const struct operation operations[] = {
    {"isascii", pyib_str_isascii, 0, "aZ09 _bY!xQ", "\xc3\xa9"},
    {"isalpha", pyib_str_isalpha, 0, "aZbYxQ", "\xc3\xa9"},
    {"isdigit", pyib_str_isdigit, 0, "0192837465", "\xd9\xa9"},
    {"isspace", pyib_str_isspace, 0, "\t\n\v\f\r \x1c\x1d\x1e\x1f", "\xe3\x80\x80"},
    {"isprintable", pyib_str_isprintable, 0, "aZ09 _bY!xQ", "\xc3\xa9"},
    {"islower", pyib_str_islower, 0, "az09 _by!xq", "\xc3\xa9"},
    {"isupper", pyib_str_isupper, 0, "AZ09 _BY!XQ", "\xc3\x89"},
    {"istitle", pyib_str_istitle, 0, "Abc Def ", "\xc3\xa9"},
    {"upper", pyib_str_upper, 1, "aZ09 _bY!xQ", "\xc3\x9f"},
    {"lower", pyib_str_lower, 1, "aZ09 _bY!xQ", "\xce\xa3"},
};

static void fail(const char *message) {
    fprintf(stderr, "string_simd bench: %s\n", message);
    exit(2);
}

static uint64_t number(const char *text, uint64_t maximum) {
    char *end;
    errno = 0;
    if (!text[0] || text[0] == '-') fail("invalid unsigned integer");
    unsigned long long value = strtoull(text, &end, 10);
    if (errno || *end || value > maximum) fail("integer out of range");
    return (uint64_t)value;
}

static void info(void) {
#if defined(__x86_64__)
    const char *target = "x86_64";
#elif defined(__aarch64__) || defined(__arm64__)
    const char *target = "arm64";
#elif defined(__i386__)
    const char *target = "x86";
#else
    const char *target = "other";
#endif
#ifdef __SSE2__
    const char *sse2 = "true";
#else
    const char *sse2 = "false";
#endif
#ifdef __AVX2__
    const char *avx2 = "true";
#else
    const char *avx2 = "false";
#endif
    int translated = -1, query_errno = 0;
#ifdef __APPLE__
    const char *apple = "true";
    size_t size = sizeof translated;
    if (sysctlbyname("sysctl.proc_translated", &translated, &size, NULL, 0)) {
        query_errno = errno;
        translated = -1;
    }
#else
    const char *apple = "false";
#endif
    printf("{\"preprocessor_target\":\"%s\",\"sse2\":%s,\"avx2\":%s,"
           "\"pointer_bits\":%zu,\"apple\":%s,\"proc_translated\":",
           target, sse2, avx2, sizeof(void *) * 8, apple);
    if (translated < 0) printf("null");
    else printf("%d", translated);
    printf(",\"proc_translated_errno\":%d}\n", query_errno);
}

/* Only constant-sized observation overhead is timed. Full output bytes are
 * independently checked against CPython by --validate, outside any timer. */
static uint64_t string_token(double value) {
    int32_t n = pyib_str_length(value);
    const unsigned char *p = (const unsigned char *)pyib_str_buffer(value);
    if (n <= 0) fail("unexpected empty mapping result");
    return (uint64_t)n * 131 + (uint64_t)p[0] * 17
           + (uint64_t)p[n / 2] * 5 + p[n - 1];
}

static struct timespec now(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts)) fail("clock_gettime failed");
    return ts;
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--info") == 0) {
        info();
        return 0;
    }
    if (argc != 7 && argc != 8)
        fail("usage: bench OP LENGTH ascii|late-unicode BATCH SEED v1 [--validate]");
    const struct operation *op = NULL;
    for (size_t i = 0; i < sizeof operations / sizeof operations[0]; i++)
        if (strcmp(argv[1], operations[i].name) == 0) op = &operations[i];
    if (!op) fail("unknown operation");
    int32_t length = (int32_t)number(argv[2], 65536);
    if (!length) fail("length must be positive");
    int unicode = strcmp(argv[3], "late-unicode") == 0;
    if (!unicode && strcmp(argv[3], "ascii") != 0) fail("unknown input profile");
    uint64_t batch = number(argv[4], MAX_BATCH);
    uint32_t seed = (uint32_t)number(argv[5], UINT32_MAX);
    /* argc includes the executable: accept a reserved protocol version, so
     * changes to the driver/kernel interface cannot silently mismeasure. */
    if (strcmp(argv[6], "v1") != 0) fail("unknown protocol version");
    int validate = argc == 8;
    if (validate && strcmp(argv[7], "--validate") != 0) fail("unknown option");
    if (!batch) fail("batch must be positive");
    selected_kernel = op->fn;

    double inputs[INPUTS];
    int32_t prefix = length - unicode;
    size_t suffix = unicode ? strlen(op->unicode_suffix) : 0;
    size_t pattern_length = strlen(op->pattern);
    char *buffer = malloc((size_t)prefix + suffix + 1);
    if (!buffer) fail("malloc failed");
    pyib_str_table_init(NULL, NULL, 0);
    for (int variant = 0; variant < INPUTS; variant++) {
        int title = strcmp(op->name, "istitle") == 0;
        size_t offset = title ? 0 : (size_t)variant;
        for (int32_t i = 0; i < prefix; i++)
            buffer[i] = op->pattern[((size_t)i + offset) % pattern_length];
        if (title && prefix) buffer[0] = (char)('A' + variant);
        if (suffix) memcpy(buffer + prefix, op->unicode_suffix, suffix);
        inputs[variant] = pyib_str_new(buffer, prefix + (int32_t)suffix);
    }
    free(buffer);

    if (validate) {
        printf("{\"mode\":\"validate\",\"variants\":[");
        for (int i = 0; i < INPUTS; i++) {
            double result = selected_kernel(inputs[i]);
            printf("%s{\"index\":%d,", i ? "," : "", i);
            if (op->produces_string) {
                int32_t n = pyib_str_length(result);
                const unsigned char *p = (const unsigned char *)pyib_str_buffer(result);
                printf("\"output_hex\":\"");
                for (int32_t j = 0; j < n; j++) printf("%02x", p[j]);
                printf("\",\"token\":%" PRIu64 "}", string_token(result));
                pyib_str_release(result);
            } else {
                if (result != 0.0 && result != 1.0) fail("invalid predicate result");
                printf("\"result\":%.0f,\"token\":%.0f}", result, result);
            }
        }
        printf("]}\n");
    } else {
        uint64_t checksum = 0;
        uint32_t state = seed;
        struct timespec start = now();
        if (op->produces_string) {
            for (uint64_t i = 0; i < batch; i++) {
                state = state * UINT32_C(1664525) + UINT32_C(1013904223);
                unsigned index = state & (INPUTS - 1);
                double result = selected_kernel(inputs[index]);
                checksum += string_token(result) + index;
                pyib_str_release(result);
            }
        } else {
            for (uint64_t i = 0; i < batch; i++) {
                state = state * UINT32_C(1664525) + UINT32_C(1013904223);
                unsigned index = state & (INPUTS - 1);
                checksum += (uint64_t)selected_kernel(inputs[index]) + index;
            }
        }
        struct timespec stop = now();
        double seconds = (double)(stop.tv_sec - start.tv_sec)
                         + (double)(stop.tv_nsec - start.tv_nsec) * 1e-9;
        if (!isfinite(seconds) || seconds <= 0) fail("zero/nonfinite kernel time");
        printf("{\"mode\":\"sample\",\"batch\":%" PRIu64 ",\"seed\":%" PRIu32
               ",\"checksum\":%" PRIu64 ",\"seconds\":%.17g}\n",
               batch, seed, checksum, seconds);
    }
    for (int i = 0; i < INPUTS; i++) pyib_str_release(inputs[i]);
    return 0;
}
