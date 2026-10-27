/* Private owned byte batches for compiler-proven immediate str.join consumers.
 * Each owner is an ordinary empty list row, traced/released by the existing GC.
 * No Python child handles are retained. A batch can outlive another independently.
 * The C codec is a control; Goose is selected explicitly and never falls back. */
#include "pyib_rt.h"
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#if defined(__linux__) && __SIZEOF_POINTER__ == 8
#include <dlfcn.h>
#include <pthread.h>
#endif

typedef struct Batch {
    double owner;
    unsigned char *data;
    size_t used, capacity, text_bytes, count;
    int backend;
    struct Batch *next;
} Batch;
static Batch *batches;
static void fail(const char *message) {
    fprintf(stderr, "pyib: owned batches: %s\n", message);
    exit(1);
}
static Batch *find(double owner) {
    for (Batch *b = batches; b; b = b->next)
        if (b->owner == owner)
            return b;
    fail("invalid batch owner");
    return NULL;
}
void pyib_owned_batch_release(double owner) {
    Batch **slot = &batches;
    while (*slot) {
        Batch *b = *slot;
        if (b->owner == owner) {
            *slot = b->next;
            free(b->data);
            free(b);
            return;
        }
        slot = &b->next;
    }
}
/* Test/diagnostic probes, not compiler or Python APIs. */
int32_t pyib_owned_batch_live_count(void) {
    int32_t n = 0;
    for (Batch *b = batches; b; b = b->next)
        n++;
    return n;
}
size_t pyib_owned_batch_retained_bytes(void) {
    size_t n = 0;
    for (Batch *b = batches; b; b = b->next)
        n += b->capacity;
    return n;
}

#if defined(__linux__) && __SIZEOF_POINTER__ == 8
#pragma pack(push, 1)
typedef struct {
    unsigned char *data;
    int64_t len;
} Slice;
#pragma pack(pop)
static struct {
    void *library;
    pthread_t owner;
    int64_t (*append)(Slice, Slice);
    int64_t (*join)(Slice, Slice, Slice, int64_t);
} api;
static pthread_mutex_t api_lock = PTHREAD_MUTEX_INITIALIZER;
static void *symbol(void *library, const char *name) {
    void *p = dlsym(library, name);
    if (!p)
        fail("incompatible Goose library; rebuild tools/setup_goose_batches.sh");
    return p;
}
static void require_goose(void) {
    pthread_mutex_lock(&api_lock);
    if (api.library) {
        if (!pthread_equal(api.owner, pthread_self()))
            fail("Goose requires its initialization thread");
        pthread_mutex_unlock(&api_lock);
        return;
    }
    const char *path = getenv("PYIB_GOOSE_BATCH_LIBRARY");
    void *library =
        dlopen(path && *path ? path : "libpyib_owned_batches.so", RTLD_NOW | RTLD_LOCAL);
    if (!library) {
        fprintf(stderr,
                "pyib: owned batches: cannot load Goose library: %s; run "
                "tools/setup_goose_batches.sh\n",
                dlerror());
        exit(1);
    }
    int32_t (*abi)(void) = symbol(library, "pyib_owned_batch_abi");
    if (abi() != 1)
        fail("Goose ABI mismatch; rebuild tools/setup_goose_batches.sh");
    int32_t (*initialize)(void) = symbol(library, "pyib_owned_batch_initialize");
    api.append = symbol(library, "pyib_goose_batch_append");
    api.join = symbol(library, "pyib_goose_batch_join");
    if (!initialize())
        fail("Goose requires its initialization thread");
    api.owner = pthread_self();
    api.library = library;
    pthread_mutex_unlock(&api_lock);
}
static int64_t goose_append(Batch *b, const char *text, size_t length) {
    require_goose();
    Slice out = {b->data + b->used, (int64_t)(b->capacity - b->used)},
          in = {(unsigned char *)text, (int64_t)length};
    return api.append(out, in);
}
static int64_t goose_join(Batch *b, const char *sep, size_t length, char *output, size_t total) {
    require_goose();
    Slice in = {b->data, (int64_t)b->used}, separator = {(unsigned char *)sep, (int64_t)length},
          out = {(unsigned char *)output, (int64_t)total};
    return api.join(in, separator, out, (int64_t)b->count);
}
#else
static void require_goose(void) { fail("Goose owned batches require 64-bit Linux"); }
static int64_t goose_append(Batch *b, const char *s, size_t n) {
    (void)b;
    (void)s;
    (void)n;
    require_goose();
    return -1;
}
static int64_t goose_join(Batch *b, const char *s, size_t n, char *o, size_t t) {
    (void)b;
    (void)s;
    (void)n;
    (void)o;
    (void)t;
    require_goose();
    return -1;
}
#endif

void pyib_owned_batch_enable(double owner, int32_t backend) {
    int32_t id = pyib_list_index(owner);
    if (pyib_list_lengths[id] != 0 || backend < 0 || backend > 1)
        fail("invalid batch initialization");
    for (Batch *b = batches; b; b = b->next)
        if (b->owner == owner)
            fail("duplicate batch initialization");
    if (backend)
        require_goose();
    Batch *b = calloc(1, sizeof *b);
    if (!b)
        fail("out of memory");
    b->owner = owner;
    b->backend = backend;
    b->next = batches;
    batches = b;
}
void pyib_owned_batch_append(double owner, double text) {
    Batch *b = find(owner);
    size_t length = (size_t)pyib_str_length(text);
    if (length > INT32_MAX - 5u || b->used > (size_t)INT32_MAX - length - 5u)
        fail("batch exceeds supported byte size");
    size_t needed = b->used + length + 5;
    if (needed > b->capacity) {
        size_t capacity = b->capacity ? b->capacity : 256;
        while (capacity < needed) {
            if (capacity > (size_t)INT32_MAX / 2) {
                capacity = needed;
                break;
            }
            capacity *= 2;
        }
        void *data = realloc(b->data, capacity);
        if (!data)
            fail("out of memory");
        b->data = data;
        b->capacity = capacity;
    }
    const char *input = pyib_str_buffer(text);
    size_t written;
    if (b->backend) {
        int64_t n = goose_append(b, input, length);
        if (n < 0 || (uint64_t)n > b->capacity - b->used)
            fail("Goose append rejected its buffer");
        written = (size_t)n;
    } else {
        size_t value = length;
        written = 0;
        do {
            unsigned char byte = value & 127;
            value >>= 7;
            b->data[b->used + written++] = byte | (value ? 128 : 0);
        } while (value);
        if (length)
            memcpy(b->data + b->used + written, input, length);
        written += length;
    }
    b->used += written;
    b->text_bytes += length;
    b->count++;
}
double pyib_owned_batch_join(double separator, double owner) {
    Batch *b = find(owner);
    size_t sep_len = (size_t)pyib_str_length(separator), total = b->text_bytes;
    if (total > INT32_MAX - 1u ||
        (b->count > 1 && sep_len > ((size_t)INT32_MAX - 1 - total) / (b->count - 1)))
        fail("joined string exceeds supported byte size");
    if (b->count > 1)
        total += (b->count - 1) * sep_len;
    char *output = pyib_str_alloc((int32_t)total + 1);
    const char *sep = pyib_str_buffer(separator);
    if (b->backend) {
        if (goose_join(b, sep, sep_len, output, total) != (int64_t)total)
            fail("Goose join rejected its buffer");
    } else {
        size_t pos = 0, out = 0;
        for (size_t i = 0; i < b->count; i++) {
            if (i && sep_len) {
                memcpy(output + out, sep, sep_len);
                out += sep_len;
            }
            size_t length = 0;
            unsigned shift = 0;
            for (;;) {
                if (pos >= b->used || shift > 28)
                    fail("invalid batch framing");
                unsigned byte = b->data[pos++];
                length |= (size_t)(byte & 127) << shift;
                if (!(byte & 128))
                    break;
                shift += 7;
            }
            if (length > b->used - pos || length > total - out)
                fail("invalid batch length");
            if (length)
                memcpy(output + out, b->data + pos, length);
            pos += length;
            out += length;
        }
        if (pos != b->used || out != total)
            fail("invalid batch image");
    }
    output[total] = 0;
    pyib_owned_batch_release(owner); // The ordinary empty list row remains GC-owned.
    return pyib_str_adopt(output, (int32_t)total);
}
