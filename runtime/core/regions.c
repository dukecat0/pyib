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

#include <stdlib.h>

/* One entry per tracked allocation, in allocation order. A region is a *range*
 * of this log rather than a structure of its own, so entering one costs a read
 * and leaving one costs a walk of what it added.
 *
 * `kind` is the value's tag, and every kind names a table this file can release
 * whole. That was not always true: an instance used to arrive as the id of its
 * attribute *storage* under a negative pseudo-kind, because the object table
 * was the generated module's and this file could not name it. The table is the
 * runtime's now, so an instance arrives as itself. */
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

static PyibTracked *pyib_region_log = NULL;
static int32_t pyib_region_log_len = 0;
static int32_t pyib_region_log_capacity = 0;

int32_t pyib_region_enter(void) {
    return pyib_region_log_len;
}

/* The log, for the collector to trace as a root set. Every entry is a row some
 * frame still owns and has not yet let go of, so a sweep must not take it. */
int32_t pyib_region_tracked_count(void) {
    return pyib_region_log_len;
}

void pyib_region_tracked_at(int32_t index, double *out_id, int32_t *out_kind) {
    if (index < 0 || index >= pyib_region_log_len) {
        *out_id = 0;
        *out_kind = 0;
        return;
    }
    *out_id = pyib_region_log[index].id;
    *out_kind = pyib_region_log[index].kind;
}

/* Append one entry, or drop it if the log cannot grow. */
static void pyib_region_log_push(double id, int32_t kind, bool deep) {
    if (pyib_region_log_len == pyib_region_log_capacity) {
        int32_t capacity = pyib_region_log_capacity ? pyib_region_log_capacity * 2 : 64;
        PyibTracked *grown =
            (PyibTracked *)realloc(pyib_region_log, (size_t)capacity * sizeof(PyibTracked));
        if (grown == NULL) {
            /* Losing the log loses only the reclamation, so dropping the entry
             * leaks rather than corrupts. Any other response here would turn a
             * memory shortage into a wrong answer. */
            return;
        }
        pyib_region_log = grown;
        pyib_region_log_capacity = capacity;
    }
    pyib_region_log[pyib_region_log_len].id = id;
    pyib_region_log[pyib_region_log_len].kind = kind;
    pyib_region_log[pyib_region_log_len].deep = deep;
    pyib_region_log_len++;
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
    for (int32_t index = pyib_region_log_len - 1; index >= mark; index--) {
        if (pyib_region_log[index].deep) {
            pyib_release_deep(pyib_region_log[index].id);
            continue;
        }
        pyib_release(pyib_region_log[index].id, pyib_region_log[index].kind);
    }
    pyib_region_log_len = mark;
}

/* A loop region exits once per iteration, and most iterations log nothing:
 * promoting arithmetic is tracked but only its BigInt branch is logged. So the
 * common case is a compare, not a call. `mark == len` releases nothing, which
 * is why it may return before the walk. */
void pyib_region_exit(int32_t mark) {
    if (mark < 0 || mark >= pyib_region_log_len) {
        return;
    }
    region_release_from(mark);
}
