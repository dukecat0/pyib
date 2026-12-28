/* Reclaiming what a frame allocated and did not let out.
 *
 * DESIGN.md#memory's Layer 0. The compiler's escape analysis decides, per allocation
 * site, whether anything outside the frame can still reach the value; the sites
 * where nothing can are the only ones that call `pyib_region_track`, so this
 * file never has to decide anything -- it frees exactly what it was handed.
 *
 * That division is deliberate. Liveness is a whole-program question the IR can
 * answer and C cannot, and a runtime that tried to second-guess it would need
 * the root map DESIGN.md explains pyib does not have.
 *
 * Each release also hands the *row* back, which is stage 4: the id goes on its
 * table's free list with the generation bumped, so the next allocation of that
 * kind reuses it. What this file logs is therefore a packed id -- index and
 * generation -- and each table unpacks its own.
 */

#include "pyib_rt.h"

#include "sync.h"

#include <pthread.h>
#include <stdlib.h>

typedef struct {
    double id;
    int32_t kind;
    /* Whether the exit frees the value's *elements* as well as the value. Only
     * ever set for a list the compiler proved owns its contents -- see
     * `pyib_region_track_deep` -- and kept beside `kind` rather than encoded
     * into it so that the collector, which reads `kind` as a tag, sees an
     * ordinary list and marks it the way it always did. */
    bool deep;
} PyibTracked;

typedef struct PyibRegionLog {
    PyibTracked *entries;
    int32_t len;
    int32_t capacity;
    int32_t is_heap;
    struct PyibRegionLog *next;
} PyibRegionLog;

static PyibRegionLog main_region_log = {0};
static pthread_once_t region_tls_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t region_list_mutex;
static pthread_key_t region_tls_key;
static PyibRegionLog *region_log_head = &main_region_log;

static void region_log_destroy(void *raw) {
    PyibRegionLog *log = (PyibRegionLog *)raw;
    if (log == NULL || !log->is_heap) {
        return;
    }
    (void)pthread_mutex_lock(&region_list_mutex);
    PyibRegionLog **pp = &region_log_head;
    while (*pp != NULL && *pp != log) {
        pp = &(*pp)->next;
    }
    if (*pp == log) {
        *pp = log->next;
    }
    (void)pthread_mutex_unlock(&region_list_mutex);
    free(log->entries);
    free(log);
}

static void region_tls_init(void) {
    (void)pthread_mutex_init(&region_list_mutex, NULL);
    (void)pthread_key_create(&region_tls_key, region_log_destroy);
}

static PyibRegionLog *region_log_slow(void) {
    (void)pthread_once(&region_tls_once, region_tls_init);
    PyibRegionLog *log = (PyibRegionLog *)pthread_getspecific(region_tls_key);
    if (log != NULL) {
        return log;
    }
    if (main_region_log.next == NULL && region_log_head == &main_region_log && pyib_thread_is_main_hint() == 1) {
        (void)pthread_setspecific(region_tls_key, &main_region_log);
        return &main_region_log;
    }
    log = (PyibRegionLog *)calloc(1, sizeof(PyibRegionLog));
    if (log == NULL) {
        return &main_region_log;
    }
    log->is_heap = 1;
    (void)pthread_mutex_lock(&region_list_mutex);
    log->next = region_log_head;
    region_log_head = log;
    (void)pthread_mutex_unlock(&region_list_mutex);
    (void)pthread_setspecific(region_tls_key, log);
    return log;
}

static inline PyibRegionLog *region_current_log(void) {
    if (__builtin_expect(!pyib_multithreaded, 1)) {
        return &main_region_log;
    }
    return region_log_slow();
}

int32_t pyib_region_enter(void) {
    return region_current_log()->len;
}

/* The log, for the collector to trace as a root set. Every entry is a row some
 * frame still owns and has not yet let go of, so a sweep must not take it. */
int32_t pyib_region_tracked_count(void) {
    return region_current_log()->len;
}

void pyib_region_tracked_at(int32_t index, double *out_id, int32_t *out_kind) {
    PyibRegionLog *log = region_current_log();
    if (index < 0 || index >= log->len) {
        *out_id = 0;
        *out_kind = 0;
        return;
    }
    *out_id = log->entries[index].id;
    *out_kind = log->entries[index].kind;
}

void pyib_region_trace_all(PyibLocalRetain retain, void *context) {
    if (__builtin_expect(!pyib_multithreaded, 1)) {
        for (int32_t i = 0; i < main_region_log.len; i++) {
            retain(context, main_region_log.entries[i].id, main_region_log.entries[i].kind);
        }
        return;
    }
    (void)pthread_once(&region_tls_once, region_tls_init);
    (void)pthread_mutex_lock(&region_list_mutex);
    for (PyibRegionLog *log = region_log_head; log != NULL; log = log->next) {
        for (int32_t i = 0; i < log->len; i++) {
            retain(context, log->entries[i].id, log->entries[i].kind);
        }
    }
    (void)pthread_mutex_unlock(&region_list_mutex);
}

/* Append one entry, or drop it if the log cannot grow. */
static void pyib_region_log_push(double id, int32_t kind, bool deep) {
    PyibRegionLog *log = region_current_log();
    if (log->len == log->capacity) {
        int32_t capacity = log->capacity ? log->capacity * 2 : 64;
        PyibTracked *grown =
            (PyibTracked *)realloc(log->entries, (size_t)capacity * sizeof(PyibTracked));
        if (grown == NULL) {
            /* Losing the log loses only the reclamation, so dropping the entry
             * leaks rather than corrupts. Any other response here would turn a
             * memory shortage into a wrong answer. */
            return;
        }
        log->entries = grown;
        log->capacity = capacity;
    }
    log->entries[log->len].id = id;
    log->entries[log->len].kind = kind;
    log->entries[log->len].deep = deep;
    log->len++;
}

void pyib_region_track(double id, int32_t tag) {
    /* Promoting arithmetic owns a row only on its BigInt branch. Never grow
     * a frame's allocation log for successful immediate numeric results. */
    if (tag == PYIB_TAG_INT || tag == PYIB_TAG_FLOAT || tag == PYIB_TAG_BOOL
        || tag == PYIB_TAG_NONE || tag == PYIB_TAG_NOTIMPLEMENTED)
        return;
    pyib_region_log_push(id, tag, false);
}

/* DESIGN.md#memory's second open leak, and the whole of this file's part in it: one
 * flag. Everything that makes it safe is decided in `escape::deep_owned`, which
 * has to prove that no element read out of this list is reachable once the
 * region ends -- the same shape of proof the ordinary track already rests on,
 * one level down. */
void pyib_region_track_deep(double id) {
    pyib_region_log_push(id, PYIB_TAG_LIST, true);
}

/* Free one tracked value's buffers and hand its row back.
 *
 * The row is emptied rather than left dangling, and its generation is bumped on
 * the way out. Before generations that made a mistake in the escape analysis
 * surface as an empty container -- a wrong *answer*, which the differential
 * suite catches on 89 programs, rather than a heap corruption that appears
 * somewhere else entirely. It is stronger now: the id a mistaken frame still
 * holds names a generation the row no longer wears, so the read traps at
 * `pyib_id_index_checked` and names the table it happened in. */
static void pyib_release(double id, int32_t kind) {
    switch (kind) {
    case PYIB_TAG_BIGINT:
        pyib_bigint_release(id);
        break;
    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
    case PYIB_TAG_BYTES:
    case PYIB_TAG_BYTEARRAY:
        pyib_list_release(id);
        break;
    case PYIB_TAG_MEMORYVIEW:
        pyib_mv_release(id);
        break;
    case PYIB_TAG_DICT:
        pyib_dict_release(id);
        break;
    case PYIB_TAG_SET:
        pyib_set_release(id);
        break;
    /* Releasing a *view* frees no buffer, only its descriptor -- which is why
     * a region may hold one safely. Releasing a base does free the buffer, so
     * escape analysis must not track a base that a view of it outlives; that is
     * `escape.rs`'s side of this, and the reason a view's escape escapes its
     * base too. */
    case PYIB_TAG_ARRAY:
        pyib_array_release(id);
        break;
    /* A range row is three numbers and no buffer, so releasing one is purely
     * the row going back on its free list -- and it is worth doing precisely
     * because nothing else would: a range in a function's loop is out of the
     * collector's reach entirely. */
    case PYIB_TAG_RANGE:
        pyib_range_release(id);
        break;
    case PYIB_TAG_STRING:
        pyib_str_release(id);
        break;
    /* Storage *and* row: `pyib_object_release` releases the instance's slots and
     * then hands the object row back to its own free list. Both halves come
     * back now that the object table is the runtime's -- it was the last one
     * whose ids only went up, so an instance used to keep 12 bytes forever. */
    case PYIB_TAG_OBJECT:
        pyib_object_release(id);
        break;
    default:
        break;
    }
}

/* Free one value the compiler proved dead, outside any region.
 *
 * The region log is the wrong instrument for a value that dies *during* an
 * iteration rather than at its end. `p = p.shifted(...)` kills the instance `p`
 * held the moment the slot is rewritten, but `p` is live at the loop header --
 * so the iteration's rollback must not take it, and the frame's rollback comes
 * 400,000 instances too late. The compiler emits a call here instead, at the
 * store, having proved the slot was the value's only name.
 *
 * Nothing is logged, so this is the one release with no region behind it: what
 * makes that sound is the proof at the call site, not anything visible here. A
 * tag with no table behind it -- a number, a bool, the zero a local starts life
 * holding -- falls through the switch and costs a compare. */
void pyib_release_value(double id, int32_t tag) {
    pyib_release(id, tag);
}

/* A list and everything in it.
 *
 * The elements first, because releasing the list hands its row back and the
 * next allocation may take it -- reading the columns afterwards would be
 * reading whatever that allocation wrote. Each element goes through the same
 * switch as anything else, so a piece that is a string frees its buffer and
 * gives its row back, and one that is a number costs a compare.
 *
 * Only reached for a list `pyib_region_track_deep` logged. Nothing here checks
 * that the elements are the frame's to free; that is the compiler's proof, and
 * this file's discipline of freeing exactly what it was handed is what keeps
 * the two from drifting into a shared responsibility neither owns. */
static void pyib_release_deep(double id) {
    int32_t index = pyib_list_index(id);
    int32_t length = pyib_list_lengths[index];
    const double *values = pyib_list_value_ptrs[index];
    const int32_t *tags = pyib_list_tag_ptrs[index];
    for (int32_t i = 0; i < length; i++) {
        pyib_release(values[i], tags[i]);
    }
    pyib_list_release(id);
}

/* The walk, kept out of line so the check below stays small enough to inline
 * when the runtime is linked as bitcode. */
__attribute__((noinline)) static void region_release_from(int32_t mark) {
    PyibRegionLog *log = region_current_log();
    for (int32_t index = log->len - 1; index >= mark; index--) {
        if (log->entries[index].deep) {
            pyib_release_deep(log->entries[index].id);
            continue;
        }
        pyib_release(log->entries[index].id, log->entries[index].kind);
    }
    log->len = mark;
}

/* A loop region exits once per iteration, and most iterations log nothing:
 * promoting arithmetic is tracked but only its BigInt branch is logged. So the
 * common case is a compare, not a call. `mark == len` releases nothing, which
 * is why it may return before the walk. */
void pyib_region_exit(int32_t mark) {
    PyibRegionLog *log = region_current_log();
    if (mark < 0 || mark >= log->len) {
        return;
    }
    region_release_from(mark);
}
