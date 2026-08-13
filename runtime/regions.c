/* Reclaiming what a frame allocated and did not let out.
 *
 * MEMORY.md's Layer 0. The compiler's escape analysis decides, per allocation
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
 * `kind` is usually the value's tag, but it does not have to be: it names what
 * to release, and one thing worth releasing is not a tagged value at all. See
 * `PYIB_RELEASE_SLOTS`. */
typedef struct {
    double id;
    int32_t kind;
} PyibTracked;

/* An instance's attribute storage, tracked by the id of the storage rather than
 * by the id of the instance.
 *
 * Negative, so it cannot collide with a tag however many are added. The
 * alternative was to let this file read `pyib_object_attrs` -- the module-global
 * column mapping an instance to its slots -- which would have made the runtime
 * depend on a table only a program that defines a class emits. Tracking the
 * slots id directly keeps that dependency out: the slots table is the runtime's
 * own, and it is where all of an instance's storage lives. */
#define PYIB_RELEASE_SLOTS (-1)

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
static void pyib_region_log_push(double id, int32_t kind) {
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
    pyib_region_log_len++;
}

void pyib_region_track(double id, int32_t tag) {
    pyib_region_log_push(id, tag);
}

/* An instance, by the id of its attribute storage.
 *
 * Takes an `int32_t` index rather than a `double` id: the object table's attrs
 * column is now a double (Task 2), but the caller extracts the index before
 * passing it here to avoid carrying the generation through a function that only
 * needs the row. `pyib_slots_release` uses `pyib_id_index_of` (index only, no
 * generation check), so the zero generation this produces is fine for release. */
void pyib_region_track_slots(int32_t slots_id) {
    /* slots_id is a table index, not a full id; the cast to double produces
     * a generation-0 value, which is what release needs. */
    pyib_region_log_push((double)(uint32_t)slots_id, PYIB_RELEASE_SLOTS);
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
    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
        pyib_list_release(id);
        break;
    case PYIB_TAG_DICT:
        pyib_dict_release(id);
        break;
    case PYIB_TAG_STRING:
        pyib_str_release(id);
        break;
    /* An instance arrives as its attribute storage rather than as itself, so
     * there is no PYIB_TAG_OBJECT arm and this file still names no table it
     * does not own. What is *not* freed is the instance's row in the object
     * table -- its class and its attrs id, two i32 columns the generated module
     * owns -- for the same reason a list's row is not: ids are monotonic and
     * reuse is stage 4. The storage is the bulk of what an instance costs. */
    case PYIB_RELEASE_SLOTS:
        pyib_slots_release(id);
        break;
    default:
        break;
    }
}

void pyib_region_exit(int32_t mark) {
    if (mark < 0 || mark > pyib_region_log_len) {
        return;
    }
    for (int32_t index = pyib_region_log_len - 1; index >= mark; index--) {
        pyib_release(pyib_region_log[index].id, pyib_region_log[index].kind);
    }
    pyib_region_log_len = mark;
}
