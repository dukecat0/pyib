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
 * Ids are *not* reused here. Freeing an id's buffers recovers the bulk of what
 * it cost -- a three-element list is 96 bytes of value and tag arrays against a
 * 20-byte table row -- while leaving `pyib_next_*_id` monotonic, which is what
 * `pyib_id_index`'s bounds check depends on for its soundness. Reuse is stage
 * 4, and it wants the generation counter that makes a stale id detectable.
 */

#include "pyib_rt.h"

#include <stdlib.h>

/* One entry per tracked allocation, in allocation order. A region is a *range*
 * of this log rather than a structure of its own, so entering one costs a read
 * and leaving one costs a walk of what it added. */
typedef struct {
    int32_t id;
    int32_t tag;
} PyibTracked;

static PyibTracked *pyib_region_log = NULL;
static int32_t pyib_region_log_len = 0;
static int32_t pyib_region_log_capacity = 0;

int32_t pyib_region_enter(void) {
    return pyib_region_log_len;
}

void pyib_region_track(double id, int32_t tag) {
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
    pyib_region_log[pyib_region_log_len].id = (int32_t)(uint32_t)id;
    pyib_region_log[pyib_region_log_len].tag = tag;
    pyib_region_log_len++;
}

/* Free one tracked value's buffers, leaving its table row empty.
 *
 * The row is zeroed rather than left dangling: an id whose buffers are gone
 * reads as an empty container instead of through a freed pointer, so a mistake
 * in the escape analysis surfaces as a wrong *answer* -- which the differential
 * suite catches on 89 programs -- rather than as a heap corruption that
 * survives the test run and appears somewhere else entirely. */
static void pyib_release(int32_t id, int32_t tag) {
    switch (tag) {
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
    /* Objects are not here: their class and attribute columns are defined by
     * the *generated module* rather than by the runtime, so there is nothing in
     * this file to call. Reaching them needs the same extern-plus-definition
     * plumbing the exception columns use. An object's attributes live in a dict
     * whose id would be released by the arm above, if the site were tracked. */
    default:
        break;
    }
}

void pyib_region_exit(int32_t mark) {
    if (mark < 0 || mark > pyib_region_log_len) {
        return;
    }
    for (int32_t index = pyib_region_log_len - 1; index >= mark; index--) {
        pyib_release(pyib_region_log[index].id, pyib_region_log[index].tag);
    }
    pyib_region_log_len = mark;
}
