/* Layer 2: a mark-sweep collector for what a region cannot reclaim.
 *
 * DESIGN.md#memory stages the layers as regions, then id reuse, then this. Regions
 * reclaim what dies with a frame or a loop iteration; reuse hands the row back.
 * What neither reaches is a value that outlives its frame and then dies anyway,
 * and the commonest shape of that is module-level code, where *every* binding is
 * a global:
 *
 *     for i in range(n):
 *         xs = [i, i + 1]      # last iteration's list is garbage; no region
 *                              # can roll back a store into a global
 *
 * THE ROOT PROBLEM, AND WHY THE SAFEPOINT IS WHERE IT IS.
 *
 * DESIGN.md#memory claimed every id in the global region is reachable from a root the
 * runtime can enumerate, on the grounds that promotion is the only way an id
 * gets there and promotion writes it into a buffer. That is not true of the
 * regions that were built. They do not promote: an allocation the analysis
 * cannot prove frame-local is simply *not tracked*, so it appears in no buffer
 * at all. The counterexample is three lines and it is ordinary code:
 *
 *     def build():  return [1, 2, 3]     # returned, so not tracked here
 *     def work():
 *         xs = build()                   # a call result, so not tracked here
 *         for i in range(n): ...         # a collection in here would sweep xs
 *
 * `xs` is in no region log, no global and no generator frame. It lives in an
 * alloca that mem2reg has since promoted to a register, which is exactly the
 * root map DESIGN.md explains pyib does not have and does not want.
 *
 * So the collector does not run wherever it likes. It runs at a **safepoint**,
 * and a safepoint is placed at the header of a supported loop. A module body
 * can collect with no active user frame; a direct module callee can collect
 * after its caller's live expression values have been preserved and its own
 * locals spilled. Deeper function calls cannot collect yet: the suspended
 * function caller's live registers are not enumerated. Other roots include globals,
 * which the compiler emits a table of; the loop header's own block parameters,
 * which the emitted code pushes as roots because the iterator is one of them;
 * the exception state; and the attribute storage of instances. That set is
 * enumerable, and `can_place_safepoint` in the emitter refuses the safepoint
 * rather than guessing whenever it cannot prove the set is complete.
 *
 * Regions still reclaim most function-local allocations. Collection supplies
 * reclamation where conditional retention defeats the region's ownership proof.
 */

#include "pyib_rt.h"
#include "sync.h"

/* For INT32_MAX, the "never fire again" threshold a disabled collector takes. */
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* ------------------------------------------------------------------ roots */

/* The module globals, as the compiler knows them: two parallel arrays of
 * pointers, one per `(value, tag)` pair. Registered once from `main` before any
 * module body runs, and pointing at storage in the generated module that
 * outlives everything. */
static double *const *pyib_gc_global_values = NULL;
static int32_t *const *pyib_gc_global_tags = NULL;
static int32_t pyib_gc_global_count = 0;

/* The exception tables and the in-flight exception. An exception
 * instance holds a message (a string id) and an args tuple (a list id), both of
 * which are sweepable -- and the row itself is swept now, which is what the
 * last four of these are for: `codes` (negative on a free row, which is how a
 * dead one is told from a live one), `gens` to bump on release, `links` to
 * thread the free list through, and the head `pyib_new_exception` reads.
 *
 * Every one of them is the address of a global in the generated module rather
 * than a table this file can name, because the columns are realloc'd as the
 * table grows -- hence the extra level of indirection on the five that are
 * columns. */
static double *const *pyib_gc_exc_messages = NULL;
static double *const *pyib_gc_exc_args = NULL;
static double *const *pyib_gc_exc_objects = NULL;
static const int32_t *const *pyib_gc_exc_causes = NULL;
static int32_t *const *pyib_gc_exc_codes = NULL;
static uint32_t *const *pyib_gc_exc_gens = NULL;
static int32_t *const *pyib_gc_exc_links = NULL;
static int32_t *pyib_gc_exc_free_head = NULL;
static const int32_t *pyib_gc_next_exc_id = NULL;
static const int32_t *pyib_gc_exc_value = NULL;
static const int32_t *pyib_gc_exc_current_value = NULL;

/* `os.environ` is a dict in a module-internal global rather than a named one,
 * so it is not in the module-globals table the collector walks. Registered as
 * its own root, by pointer to the index the generated module stores it under. */
static const int32_t *pyib_gc_env_dict = NULL;

/* Function defaults: one payload per plain function, the packed id of the
 * tuple its `def` built, 0 where the function has none. The generated module
 * writes each slot at the definition site -- the one moment CPython evaluates
 * defaults -- and a call that omits a defaulted parameter reads the slot back.
 * Nothing else names those tuples, so this is a root of its own: without it a
 * global default (`bodies=SYSTEM`) is swept at the first safepoint and the call
 * reads a recycled row. */
static const double *pyib_gc_fn_defaults = NULL;
static int32_t pyib_gc_fn_defaults_count = 0;

/* Generator frames. Every one of these is the address of an internal global in
 * the generated module rather than a table this file can name, and it has to be
 * the address of the *global* because the tables move: they are realloc'd as
 * the generator table grows. Hence the extra level of indirection on the four
 * that are tables -- `*pyib_gc_gen_values` is the current values table. */
static double ***pyib_gc_gen_values = NULL;
static int32_t ***pyib_gc_gen_tags = NULL;
static int32_t **pyib_gc_gen_kinds = NULL;
static int32_t **pyib_gc_gen_done = NULL;
static const int32_t *pyib_gc_gen_next_id = NULL;
static const int32_t *pyib_gc_gen_slot_counts = NULL;
static int32_t pyib_gc_gen_kind_count = 0;
/* What the sweep needs to hand a row back: the generation to bump, the column
 * the free list is threaded through, and its head. */
static int32_t **pyib_gc_gen_generations = NULL;
static int32_t **pyib_gc_gen_links = NULL;
static int32_t *pyib_gc_gen_free_head = NULL;

/* Values live in registers at the safepoint, pushed by the emitted code just
 * before it asks whether to collect and dropped immediately after. A stack
 * rather than a fixed slot because a loop header can carry several parameters.
 *
 * This is the whole of the "spill only what the analysis already computed"
 * idea, and it is one push per live value once per iteration rather than a
 * statepoint at every call. */
#include <pthread.h>

typedef struct {
    double value;
    int32_t tag;
} PyibRoot;

typedef struct PyibGcRootStack {
    PyibRoot *entries;
    int32_t len;
    int32_t capacity;
    /* Roots of a suspended module caller survive each collection in its direct
     * callee. Deeper callers are not enumerated yet, so their loops cannot collect. */
    int32_t preserved;
    int32_t function_depth;
    int32_t is_heap;
    struct PyibGcRootStack *next;
} PyibGcRootStack;

static PyibGcRootStack main_root_stack = {0};
static pthread_once_t roots_tls_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t roots_list_mutex;
static pthread_key_t roots_tls_key;
static PyibGcRootStack *root_stack_head = &main_root_stack;

static void root_stack_destroy(void *raw) {
    PyibGcRootStack *st = (PyibGcRootStack *)raw;
    if (st == NULL || !st->is_heap) {
        return;
    }
    (void)pthread_mutex_lock(&roots_list_mutex);
    PyibGcRootStack **pp = &root_stack_head;
    while (*pp != NULL && *pp != st) {
        pp = &(*pp)->next;
    }
    if (*pp == st) {
        *pp = st->next;
    }
    (void)pthread_mutex_unlock(&roots_list_mutex);
    free(st->entries);
    free(st);
}

static void roots_tls_init(void) {
    (void)pthread_mutex_init(&roots_list_mutex, NULL);
    (void)pthread_key_create(&roots_tls_key, root_stack_destroy);
}

static PyibGcRootStack *root_stack_slow(void) {
    (void)pthread_once(&roots_tls_once, roots_tls_init);
    PyibGcRootStack *st = (PyibGcRootStack *)pthread_getspecific(roots_tls_key);
    if (st != NULL) {
        return st;
    }
    if (pyib_thread_is_main_hint() == 1) {
        (void)pthread_setspecific(roots_tls_key, &main_root_stack);
        return &main_root_stack;
    }
    st = (PyibGcRootStack *)calloc(1, sizeof(PyibGcRootStack));
    if (st == NULL) {
        return &main_root_stack;
    }
    st->is_heap = 1;
    (void)pthread_mutex_lock(&roots_list_mutex);
    st->next = root_stack_head;
    root_stack_head = st;
    (void)pthread_mutex_unlock(&roots_list_mutex);
    (void)pthread_setspecific(roots_tls_key, st);
    return st;
}

static inline PyibGcRootStack *root_stack_current(void) {
    if (__builtin_expect(!pyib_multithreaded, 1)) {
        return &main_root_stack;
    }
    return root_stack_slow();
}

int32_t pyib_gc_roots_mark(void) { return root_stack_current()->preserved; }
void pyib_gc_roots_preserve(void) {
    PyibGcRootStack *st = root_stack_current();
    st->preserved = st->len;
}
void pyib_gc_roots_restore(int32_t mark) {
    PyibGcRootStack *st = root_stack_current();
    st->preserved = mark;
    st->len = mark;
}
int32_t pyib_gc_function_enter(void) {
    PyibGcRootStack *st = root_stack_current();
    int32_t depth = st->function_depth;
    st->function_depth++;
    return depth;
}
void pyib_gc_function_leave(int32_t depth) { root_stack_current()->function_depth = depth; }
bool pyib_gc_can_collect(bool module) {
    PyibGcRootStack *st = root_stack_current();
    return !pyib_gc_disabled && (module ? st->function_depth == 0 :
        st->function_depth == 1 && st->preserved > 0);
}

void pyib_gc_init(const double *const *global_values, const int32_t *const *global_tags,
                  int32_t count) {
    pyib_gc_global_values = (double *const *)global_values;
    pyib_gc_global_tags = (int32_t *const *)global_tags;
    pyib_gc_global_count = count;
}

void pyib_gc_register_exceptions(double *const *messages, double *const *args,
                                 const int32_t *const *causes, const int32_t *next_id,
                                 const int32_t *in_flight, const int32_t *current,
                                 int32_t *const *codes, uint32_t *const *gens,
                                 int32_t *const *links, int32_t *free_head) {
    pyib_gc_exc_messages = messages;
    pyib_gc_exc_args = args;
    pyib_gc_exc_causes = causes;
    pyib_gc_next_exc_id = next_id;
    pyib_gc_exc_value = in_flight;
    pyib_gc_exc_current_value = current;
    pyib_gc_exc_codes = codes;
    pyib_gc_exc_gens = gens;
    pyib_gc_exc_links = links;
    pyib_gc_exc_free_head = free_head;
}

void pyib_gc_register_exception_objects(double *const *objects) {
    pyib_gc_exc_objects = objects;
}

void pyib_gc_register_environ(const int32_t *env_dict_index) {
    pyib_gc_env_dict = env_dict_index;
}

void pyib_gc_register_defaults(const double *defaults, int32_t count) {
    pyib_gc_fn_defaults = defaults;
    pyib_gc_fn_defaults_count = count;
}

void pyib_gc_register_generators(double ***values, int32_t ***tags, int32_t **kinds,
                                 int32_t **done, const int32_t *next_id,
                                 const int32_t *slot_counts, int32_t kind_count,
                                 int32_t **generations, int32_t **links,
                                 int32_t *free_head) {
    pyib_gc_gen_values = values;
    pyib_gc_gen_tags = tags;
    pyib_gc_gen_kinds = kinds;
    pyib_gc_gen_done = done;
    pyib_gc_gen_next_id = next_id;
    pyib_gc_gen_slot_counts = slot_counts;
    pyib_gc_gen_kind_count = kind_count;
    pyib_gc_gen_generations = generations;
    pyib_gc_gen_links = links;
    pyib_gc_gen_free_head = free_head;
}

/* A generator's kind -- which generator function it runs -- or -1 for an id
 * that names no live generator (or a program with none). protocol.c names it
 * in a repr. */
int32_t pyib_gen_kind_of(double id) {
    if (pyib_gc_gen_kinds == NULL || pyib_gc_gen_next_id == NULL || *pyib_gc_gen_kinds == NULL) return -1;
    int32_t index = (int32_t)pyib_id_index_of(id);
    if (index < 0 || index >= *pyib_gc_gen_next_id) return -1;
    return (*pyib_gc_gen_kinds)[index];
}

/* Native libraries can retain Python values beyond a compiled frame. Slots
 * are reused on release, so churn costs space proportional to live callbacks. */
typedef struct { double value; int32_t tag, next; bool live; } PyibPinnedRoot;
static PyibPinnedRoot *pyib_gc_pins;
static int32_t pyib_gc_pin_count, pyib_gc_pin_capacity, pyib_gc_pin_free = -1;

int32_t pyib_gc_pin(double value, int32_t tag) {
    pyib_table_lock();
    int32_t slot;
    if (pyib_gc_pin_free >= 0) {
        slot = pyib_gc_pin_free;
        pyib_gc_pin_free = pyib_gc_pins[slot].next;
    } else {
        if (pyib_gc_pin_count == pyib_gc_pin_capacity) {
            if (pyib_gc_pin_capacity > INT32_MAX / 2) {
                pyib_table_unlock();
                fprintf(stderr, "pyib: too many native callback roots\n"); exit(1);
            }
            int32_t capacity = pyib_gc_pin_capacity ? pyib_gc_pin_capacity * 2 : 32;
            PyibPinnedRoot *grown = realloc(pyib_gc_pins, (size_t)capacity * sizeof(*grown));
            if (!grown) { pyib_table_unlock(); fprintf(stderr, "pyib: cannot retain native callback root\n"); exit(1); }
            pyib_gc_pins = grown;
            pyib_gc_pin_capacity = capacity;
        }
        slot = pyib_gc_pin_count++;
    }
    pyib_gc_pins[slot] = (PyibPinnedRoot){value, tag, -1, true};
    pyib_table_unlock();
    return slot;
}

void pyib_gc_unpin(int32_t slot) {
    pyib_table_lock();
    if (slot < 0 || slot >= pyib_gc_pin_count || !pyib_gc_pins[slot].live) {
        pyib_table_unlock();
        fprintf(stderr, "pyib: invalid native callback root\n"); exit(1);
    }
    pyib_gc_pins[slot].live = false;
    pyib_gc_pins[slot].next = pyib_gc_pin_free;
    pyib_gc_pin_free = slot;
    pyib_table_unlock();
}

void pyib_gc_root_push(double value, int32_t tag) {
    PyibGcRootStack *st = root_stack_current();
    if (st->len == st->capacity) {
        int32_t capacity = st->capacity ? st->capacity * 2 : 32;
        PyibRoot *grown = (PyibRoot *)realloc(st->entries, (size_t)capacity * sizeof(PyibRoot));
        if (grown == NULL) {
            /* Dropping a root would let the sweep free something live, which is
             * a wrong answer rather than a shortage. Refusing to collect is the
             * safe failure. */
            pyib_gc_disabled = 1;
            pyib_gc_threshold = INT32_MAX;
            return;
        }
        st->entries = grown;
        st->capacity = capacity;
    }
    st->entries[st->len].value = value;
    st->entries[st->len].tag = tag;
    st->len++;
}

void pyib_gc_roots_reset(void) {
    PyibGcRootStack *st = root_stack_current();
    st->len = st->preserved;
}

/* ----------------------------------------------------------------- policy */

int32_t pyib_gc_disabled = 0;

/* Rows handed out since the last collection, and the number that triggers the
 * next one. Proportional to what survived, which is the standard policy: work
 * is amortised against allocation rather than against time, so a program that
 * retains everything collects rarely instead of collecting constantly and
 * freeing nothing. */
int32_t pyib_gc_allocated = 0;

/* BigInt rows have variable-size limbs. Accrue saturating allocation debt in
 * 64-byte units, but never collect here: generated safepoints own root spills. */
void pyib_gc_note_allocation(size_t bytes) {
    size_t debt = bytes / 64 + (bytes % 64 != 0);
    if (debt == 0) debt = 1;
    pyib_gc_add_allocation_debt(debt);
}

/* Generated generator/exception rows use the same saturating policy. */
void pyib_gc_note_object_allocation(void) {
    pyib_gc_add_allocation_debt(1);
}
/* Not static any more: generated code reads it to decide whether a safepoint is
 * worth taking, so the two calls a loop header used to make unconditionally --
 * a root push per live value and `pyib_gc_safepoint` itself -- now happen only
 * on the iteration that can actually collect. See the note on the declaration
 * in pyib_rt.h.
 *
 * It starts at 0 rather than at 4096 so that the *first* safepoint always
 * enters this file, whatever the caller. That is what makes the arrangement
 * self-bootstrapping: `PYIB_GC_STRESS` is an environment variable, so no
 * initialiser can read it, and the inline test cannot consult it. One trivial
 * collection at the first loop header settles the question -- `collect` sets
 * the threshold below, consulting stress, and every later check reads the
 * answer. */
int32_t pyib_gc_threshold = 0;

/* Set from the environment once, and only for testing: collect at *every*
 * safepoint. The suite runs under it so that programs which would never reach
 * the threshold still exercise mark and sweep -- a collector that only runs on
 * big inputs is a collector the tests never see. */
static int32_t pyib_gc_stress = -1;

static int32_t gc_stress(void) {
    if (pyib_gc_stress < 0) {
        pyib_gc_stress = getenv("PYIB_GC_STRESS") != NULL;
    }
    return pyib_gc_stress;
}

/* ------------------------------------------------------------------- mark */

/* One bit per row, per sweepable table, allocated for the collection and freed
 * with it. A bitmap over indices rather than a bit in the object, because the
 * tables are dense arrays of small entries -- DESIGN.md#memory's Layer 2. */
typedef struct {
    uint8_t *lists;
    uint8_t *dicts;
    uint8_t *sets;
    uint8_t *arrays;
    uint8_t *strings;
    uint8_t *slots;
    uint8_t *objects;
    /* Ranges are three numbers and a row. Nothing points *out* of one, so the
     * bitmap is only ever read by the sweep -- but the sweep needs it, because
     * a range in a module global is as live as any list there. */
    uint8_t *ranges;
    /* A complex is two numbers and a row, which is a range with one more
     * column -- same sweep story, same reason the bitmap exists. */
    uint8_t *complexes;
    uint8_t *mvs;
    /* Exceptions are swept now that their table has a free list. The bitmap is
     * also what terminates the trace: `e.__cause__` can be another exception,
     * and without somewhere to record having been here a cause cycle would not
     * terminate. */
    uint8_t *exceptions;
    /* Generators are swept, and the bitmap is also what terminates the trace:
     * a `yield from` puts one generator's id in another's frame, and a frame
     * traces its locals. */
    uint8_t *generators;
} PyibMarks;

static int32_t mark_bit(uint8_t *bits, int32_t index) {
    uint8_t mask = (uint8_t)(1u << (index & 7));
    if (bits[index >> 3] & mask) {
        return 1;
    }
    bits[index >> 3] |= mask;
    return 0;
}

static int32_t is_marked(const uint8_t *bits, int32_t index) {
    return (bits[index >> 3] >> (index & 7)) & 1;
}

static void mark_value(PyibMarks *marks, double value, int32_t tag);
static void mark_retained(void *context, double value, int32_t tag) {
    mark_value((PyibMarks *)context, value, tag);
}
static void mark_generator(PyibMarks *marks, double packed);

/* Trace tag columns in small blocks. Scalar-only blocks never read payloads
 * or call mark_value; a reference in one block does not make us walk the rest
 * of a large numeric column again. INT (18) and None (10) must be excluded
 * explicitly: unlike FLOAT and BOOL, they are above RANGE (2).
 * Other non-heap markers may pass this conservative filter; mark_value's
 * switch still decides what owns a row. Negative set holes fail the filter. */
typedef int32_t pyib_tag_vec __attribute__((vector_size(16), aligned(4)));

static int32_t may_trace_tag(int32_t tag) {
    return tag >= PYIB_TAG_RANGE && tag != PYIB_TAG_INT && tag != PYIB_TAG_NONE
        && tag != PYIB_TAG_NOTIMPLEMENTED;
}

static pyib_tag_vec trace_lanes(pyib_tag_vec lane) {
    const pyib_tag_vec threshold = {PYIB_TAG_RANGE, PYIB_TAG_RANGE, PYIB_TAG_RANGE,
                                    PYIB_TAG_RANGE};
    const pyib_tag_vec ints = {PYIB_TAG_INT, PYIB_TAG_INT, PYIB_TAG_INT, PYIB_TAG_INT};
    const pyib_tag_vec none = {PYIB_TAG_NONE, PYIB_TAG_NONE, PYIB_TAG_NONE, PYIB_TAG_NONE};
    const pyib_tag_vec not_impl = {PYIB_TAG_NOTIMPLEMENTED, PYIB_TAG_NOTIMPLEMENTED,
                                   PYIB_TAG_NOTIMPLEMENTED, PYIB_TAG_NOTIMPLEMENTED};
    return (lane >= threshold) & (lane != ints) & (lane != none) & (lane != not_impl);
}

static void mark_element(PyibMarks *marks, const double *values,
                         const int32_t *tags, int32_t index) {
    int32_t tag = tags[index];
    /* Set holes and unassigned object slots have uninitialized payloads.
     * Reject them before loading the value, including inside mixed blocks. */
    if (may_trace_tag(tag) && tag != PYIB_TAG_UNSET) {
        mark_value(marks, values[index], tag);
    }
}

static void mark_values(PyibMarks *marks, const double *values,
                        const int32_t *tags, int32_t length) {
    int32_t i = 0;
    for (; length - i >= 32; i += 32) {
        pyib_tag_vec hits = {0, 0, 0, 0};
        for (int32_t j = 0; j < 32; j += 4) {
            pyib_tag_vec lane;
            memcpy(&lane, tags + i + j, sizeof lane);
            hits |= trace_lanes(lane);
        }
        if ((hits[0] | hits[1] | hits[2] | hits[3]) == 0) {
            continue;
        }
        for (int32_t j = i; j < i + 32; j += 4) {
            mark_element(marks, values, tags, j);
            mark_element(marks, values, tags, j + 1);
            mark_element(marks, values, tags, j + 2);
            mark_element(marks, values, tags, j + 3);
        }
    }
    for (; i < length; i++) {
        mark_element(marks, values, tags, i);
    }
}

static void mark_slots(PyibMarks *marks, double packed) {
    int32_t id = pyib_id_index_of(packed);
    if (id < 0 || id >= pyib_next_slots_id || mark_bit(marks->slots, id)) {
        return;
    }
    int32_t count = pyib_slot_counts[id];
    if (count <= 0) {
        return;
    }
    mark_values(marks, pyib_slot_values[id], pyib_slot_tags[id], count);
}

static void mark_local_slots(void *context, double packed) {
    mark_slots(context, packed);
}

/* An exception instance: its message, its args tuple, and whatever it was
 * raised `from`. Swept now, so the bitmap decides the row's fate as well as
 * terminating a `__cause__` cycle.
 *
 * A row whose `codes` is negative is already on the free list. Marking one
 * would be harmless -- the sweep skips it too -- but *walking* one would follow
 * a stale message id into the string table, so it stops here. */
static void mark_exception(PyibMarks *marks, int32_t instance) {
    if (pyib_gc_next_exc_id == NULL || instance < 0 || instance >= *pyib_gc_next_exc_id) {
        return;
    }
    if (pyib_gc_exc_codes != NULL && *pyib_gc_exc_codes != NULL
        && (*pyib_gc_exc_codes)[instance] < 0) {
        return;
    }
    if (mark_bit(marks->exceptions, instance)) {
        return;
    }
    if (pyib_gc_exc_messages != NULL && *pyib_gc_exc_messages != NULL) {
        mark_value(marks, (*pyib_gc_exc_messages)[instance], PYIB_TAG_STRING);
    }
    if (pyib_gc_exc_args != NULL && *pyib_gc_exc_args != NULL) {
        mark_value(marks, (*pyib_gc_exc_args)[instance], PYIB_TAG_TUPLE);
    }
    if (pyib_gc_exc_objects != NULL && *pyib_gc_exc_objects != NULL) {
        double obj = (*pyib_gc_exc_objects)[instance];
        if (obj >= 0.0) {
            mark_value(marks, obj, PYIB_TAG_OBJECT);
        }
    }
    if (pyib_gc_exc_causes != NULL && *pyib_gc_exc_causes != NULL) {
        mark_exception(marks, (*pyib_gc_exc_causes)[instance]);
    }
}

static void mark_value(PyibMarks *marks, double value, int32_t tag) {
    /* Convert only heap payloads. Scalar roots and mixed blocks can contain
     * NaN, infinity or negative numbers, none of which is an unsigned id. */
    int32_t id;
    switch (tag) {
    case PYIB_TAG_BIGINT:
        pyib_bigint_gc_mark(value);
        return;
    case PYIB_TAG_MATCH:
    case PYIB_TAG_PATTERN:
        pyib_re_gc_trace(value, tag, mark_retained, marks);
        return;
    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
    case PYIB_TAG_SLICE:
    case PYIB_TAG_BYTES:
    case PYIB_TAG_BYTEARRAY:
    /* A closure's payload is a list id -- `[function index, cell, ...]` -- so
     * marking it is marking that list, and marking the list is what keeps its
     * cells alive. Without this case a closure in a module global was a root
     * that marked nothing: the row was swept at the first safepoint and the
     * next call through it read a recycled list. */
    case PYIB_TAG_CLOSURE: {
        id = pyib_id_index_of(value);
        if (id < 0 || id >= pyib_next_list_id || mark_bit(marks->lists, id)) {
            return;
        }
        int32_t length = pyib_list_lengths[id];
        const double *values = pyib_list_value_ptrs[id];
        const int32_t *tags = pyib_list_tag_ptrs[id];
        if (values == NULL || tags == NULL) {
            return;
        }
        mark_values(marks, values, tags, length);
        return;
    }
    case PYIB_TAG_DICT: {
        id = pyib_id_index_of(value);
        if (id < 0 || id >= pyib_next_dict_id || mark_bit(marks->dicts, id)) {
            return;
        }
        int32_t length = pyib_dict_lengths[id];
        if (pyib_dict_key_values[id] == NULL) {
            return;
        }
        mark_values(marks, pyib_dict_key_values[id], pyib_dict_key_tags[id], length);
        mark_values(marks, pyib_dict_values[id], pyib_dict_value_tags[id], length);
        return;
    }
    /* Walked by slot, holes included, because that is where a set's members
     * live -- there is no insertion array beside the table the way a dict has
     * one. See runtime/sets.c. */
    case PYIB_TAG_SET: {
        id = pyib_id_index_of(value);
        if (id < 0 || id >= pyib_next_set_id || mark_bit(marks->sets, id)) {
            return;
        }
        if (pyib_set_keys[id] == NULL) {
            return;
        }
        int32_t slots = pyib_set_masks[id] + 1;
        mark_values(marks, pyib_set_keys[id], pyib_set_tags[id], slots);
        return;
    }
    /* An array holds no pyib values -- its elements are a dense buffer of one C
     * type -- so there is nothing here to recurse into. What there is instead
     * is the `base` link, and it is not optional: a view owns no buffer, so if
     * the base were swept while a view of it was live, the view would be left
     * reading freed memory. Marking base-through-view is the whole of what
     * keeps `b = a[1:]` safe after `a` goes out of scope. */
    case PYIB_TAG_ARRAY: {
        id = pyib_id_index_of(value);
        if (id < 0 || id >= pyib_next_array_id || mark_bit(marks->arrays, id)) {
            return;
        }
        if (pyib_array_data[id] == NULL) {
            return;
        }
        int32_t base = pyib_array_bases[id];
        if (base >= 0 && base < pyib_next_array_id) {
            /* A view names its owner rather than the view it was taken from
             * (see `array_new_view`), so this never walks a chain. */
            mark_bit(marks->arrays, base);
        }
        return;
    }
    case PYIB_TAG_STRING:
    case PYIB_TAG_PATH:
    case PYIB_TAG_FILE:
        id = pyib_id_index_of(value);
        /* All three carry a string id: a Path is its text, and an open file is
         * a snapshot of its contents. See TAG_FILE in src/compiler/types.rs. */
        if (id < 0 || id >= pyib_next_string_id) {
            return;
        }
        mark_bit(marks->strings, id);
        return;
    case PYIB_TAG_OBJECT:
        id = pyib_id_index_of(value);
        /* Instances are traced and now swept, like the other four tables: the
         * object bitmap records the mark, and a row left unmarked after the
         * trace is released below. Marking the row before its storage is also
         * what makes a cycle through instance attributes terminate on the object
         * bitmap rather than relying on the slots one.
         *
         * A negative class means the row is on the free list -- already
         * released, its attrs stale -- so there is nothing behind it to mark. */
        if (pyib_object_class == NULL || id < 0 || id >= pyib_next_object_id
            || pyib_object_class[id] < 0) {
            return;
        }
        if (mark_bit(marks->objects, id)) {
            return;
        }
        mark_slots(marks, pyib_object_attrs[id]);
        pyib_local_gc_trace(value, mark_local_slots, mark_retained, marks);
        return;
    case PYIB_TAG_RANGE:
        id = pyib_id_index_of(value);
        /* Marked, not walked: a range holds start, end and step and no ids, so
         * there is nothing here to recurse into. */
        if (id >= 0 && id < pyib_next_range_id) {
            mark_bit(marks->ranges, id);
        }
        return;
    case PYIB_TAG_COMPLEX:
        id = pyib_id_index_of(value);
        /* The same answer as a range's: two numbers and a row, nothing to
         * walk. */
        if (id >= 0 && id < pyib_next_complex_id) {
            mark_bit(marks->complexes, id);
        }
        return;
    case PYIB_TAG_MEMORYVIEW:
        id = pyib_id_index_of(value);
        if (id >= 0 && id < pyib_next_mv_id && !mark_bit(marks->mvs, id)) {
            mark_value(marks, pyib_mv_targets[id], pyib_mv_target_tags[id]);
        }
        return;
    case PYIB_TAG_MODULE:
        mark_value(marks, value, PYIB_TAG_STRING);
        return;
    case PYIB_TAG_EXCEPTION:
        mark_exception(marks, pyib_id_index_of(value));
        return;
    case PYIB_TAG_GENERATOR:
        /* Takes the whole payload rather than the index: the generation above
         * it is what tells a live generator from a handle to the row's previous
         * occupant. */
        mark_generator(marks, value);
        return;
    default:
        /* Numbers, bools, None, slices and class markers: nothing with a
         * sweepable row behind it. */
        return;
    }
}

/* A generator's frame: its row, and then its locals.
 *
 * These used to be roots -- every unfinished frame traced, whether anything
 * could still reach the generator or not -- which kept a generator abandoned
 * part-way alive forever, along with everything in its frame. They are reached
 * through the id now, so an abandoned generator is simply not marked and the
 * sweep hands its row back.
 *
 * The generation is checked rather than assumed. A row is recycled the moment
 * the generator in it finishes, so a handle to the previous occupant names a
 * row that has moved on; marking it would keep the *new* generator alive on
 * behalf of a dead one. That is conservative rather than unsafe, but it is
 * also avoidable in one compare.
 *
 * What is traced is the locals region and nothing else. The buffers are wider
 * than that -- see `GeneratorInfo` in src/compiler/types.rs -- but the extra is
 * headroom: `degen` spills everything that has to cross a suspension into
 * ordinary locals, so there is no operand stack in the frame to walk and
 * `pyib_gen_sp` stays 0. Slots the body has not written yet read as tag 0,
 * because the generator's construction clears the region. */
static void mark_generator(PyibMarks *marks, double packed) {
    if (pyib_gc_gen_values == NULL || pyib_gc_gen_next_id == NULL) {
        return;
    }
    int32_t id = pyib_id_index_of(packed);
    if (id < 0 || id >= *pyib_gc_gen_next_id) {
        return;
    }
    double **values = *pyib_gc_gen_values;
    int32_t **tags = *pyib_gc_gen_tags;
    const int32_t *kinds = *pyib_gc_gen_kinds;
    const int32_t *done = *pyib_gc_gen_done;
    const int32_t *generations = *pyib_gc_gen_generations;
    if (values == NULL || tags == NULL || kinds == NULL || done == NULL
        || generations == NULL) {
        return;
    }
    /* Finished, and its buffers freed with it. The null check is the same fact
     * read from the other side, and both are kept: the flag is what the emitter
     * maintains, the null is what release leaves behind. */
    if (done[id] != 0 || values[id] == NULL || tags[id] == NULL) {
        return;
    }
    if (generations[id] != (int32_t)pyib_id_gen_of(packed)) {
        return; /* a handle to whoever had this row before */
    }
    if (mark_bit(marks->generators, id)) {
        return;
    }
    int32_t kind = kinds[id];
    if (kind < 0 || kind >= pyib_gc_gen_kind_count) {
        return;
    }
    int32_t slots = pyib_gc_gen_slot_counts[kind];
    mark_values(marks, values[id], tags[id], slots);
}

static void mark_exception_cb(void *ctx, int32_t exc_id) {
    mark_exception((PyibMarks *)ctx, exc_id);
}

static void mark_roots(PyibMarks *marks) {
    if (pyib_empty_tuple >= 0) mark_value(marks, pyib_empty_tuple, PYIB_TAG_TUPLE);
    for (int32_t i = 0; i < pyib_class_dict_count; i++) {
        if (!isnan(pyib_class_dict_rows[i])) {
            mark_value(marks, pyib_class_dict_rows[i], PYIB_TAG_DICT);
        }
    }
    for (int32_t i = 0; i < pyib_gc_pin_count; i++) {
        if (pyib_gc_pins[i].live) mark_value(marks, pyib_gc_pins[i].value, pyib_gc_pins[i].tag);
    }
    pyib_local_gc_roots(mark_retained, marks);
    pyib_thread_gc_roots(mark_retained, marks);
    for (int32_t i = 0; i < pyib_gc_global_count; i++) {
        mark_value(marks, *pyib_gc_global_values[i], *pyib_gc_global_tags[i]);
    }
    if (__builtin_expect(!pyib_multithreaded, 1)) {
        for (int32_t i = 0; i < main_root_stack.len; i++) {
            mark_value(marks, main_root_stack.entries[i].value, main_root_stack.entries[i].tag);
        }
    } else {
        (void)pthread_once(&roots_tls_once, roots_tls_init);
        (void)pthread_mutex_lock(&roots_list_mutex);
        for (PyibGcRootStack *st = root_stack_head; st != NULL; st = st->next) {
            for (int32_t i = 0; i < st->len; i++) {
                mark_value(marks, st->entries[i].value, st->entries[i].tag);
            }
        }
        (void)pthread_mutex_unlock(&roots_list_mutex);
    }
    if (pyib_gc_exc_value != NULL) {
        mark_exception(marks, *pyib_gc_exc_value);
    }
    if (pyib_gc_exc_current_value != NULL) {
        mark_exception(marks, *pyib_gc_exc_current_value);
    }
    pyib_exec_gc_roots(mark_exception_cb, marks);
    /* `os.environ`, stored by index (a generation-0 id: the dict lives for the
     * whole program and is never recycled). */
    if (pyib_gc_env_dict != NULL && *pyib_gc_env_dict >= 0) {
        mark_value(marks, (double)(uint32_t)*pyib_gc_env_dict, PYIB_TAG_DICT);
    }
    /* The function-defaults tuples. A zero slot is a function without
     * defaults -- ids are never 0 -- and marking a tuple walks every element,
     * so a default of `SYSTEM` keeps the dict alive. */
    for (int32_t i = 0; i < pyib_gc_fn_defaults_count; i++) {
        double packed = pyib_gc_fn_defaults[i];
        if (packed != 0.0) {
            mark_value(marks, packed, PYIB_TAG_TUPLE);
        }
    }
    /* Every row any thread's region owns until frame exit, even if no local
     * currently references it. */
    pyib_region_trace_all(mark_retained, marks);
}

/* ------------------------------------------------------------------ sweep */

/* Generator rows nothing marked.
 *
 * The release has to agree with `emit_release_gen_row` in
 * src/compiler/generators.rs, which is the same operation emitted into the step
 * that finishes a generator: free both buffers, null them, set `done`, bump the
 * generation, and push the row onto the free list whose head is biased by one.
 * The two are the only writers of that list, and a row released twice would be
 * on it twice and handed to two generators -- which is what the `done` flag and
 * the null buffers are checked for here.
 *
 * Frames are not swept by rows going *free*: a row on the free list has already
 * had its buffers freed, and `done` is what says so. */
static int32_t sweep_generators(PyibMarks *marks) {
    if (pyib_gc_gen_values == NULL || pyib_gc_gen_next_id == NULL
        || pyib_gc_gen_free_head == NULL) {
        return 0;
    }
    double **values = *pyib_gc_gen_values;
    int32_t **tags = *pyib_gc_gen_tags;
    int32_t *done = *pyib_gc_gen_done;
    int32_t *generations = *pyib_gc_gen_generations;
    int32_t *links = *pyib_gc_gen_links;
    if (values == NULL || tags == NULL || done == NULL || generations == NULL
        || links == NULL) {
        return 0;
    }
    int32_t live = 0;
    for (int32_t id = 0; id < *pyib_gc_gen_next_id; id++) {
        if (done[id] != 0 || values[id] == NULL) {
            continue; /* already released, by the step that finished it or by us */
        }
        if (is_marked(marks->generators, id)) {
            live++;
            continue;
        }
        free(values[id]);
        free(tags[id]);
        values[id] = NULL;
        tags[id] = NULL;
        done[id] = 1;
        generations[id] = (int32_t)((generations[id] + 1) & PYIB_ID_GEN_MASK);
        links[id] = *pyib_gc_gen_free_head;
        *pyib_gc_gen_free_head = id + 1;
    }
    return live;
}

/* Exception rows nothing marked.
 *
 * The release agrees with `emit_new_exception_function` in
 * src/compiler/exceptions.rs, which is the only other writer of this free list:
 * negative `codes` marks the row dead, the generation is bumped so an id issued
 * against this occupant fails its check, and the row goes on the list whose head
 * is biased by one. Order matters -- bump, then push (DESIGN.md#memory invariant 2).
 *
 * Nothing is freed here beyond the row. The message string and the args tuple
 * are ordinary table-backed values with their own sweeps; what kept them alive
 * was being marked through this instance, and an instance nothing marks marks
 * neither. */
static int32_t sweep_exceptions(PyibMarks *marks) {
    if (pyib_gc_next_exc_id == NULL || pyib_gc_exc_codes == NULL || pyib_gc_exc_gens == NULL
        || pyib_gc_exc_links == NULL || pyib_gc_exc_free_head == NULL) {
        return 0;
    }
    int32_t *codes = *pyib_gc_exc_codes;
    uint32_t *gens = *pyib_gc_exc_gens;
    int32_t *links = *pyib_gc_exc_links;
    if (codes == NULL || gens == NULL || links == NULL) {
        return 0;
    }
    int32_t live = 0;
    for (int32_t id = 0; id < *pyib_gc_next_exc_id; id++) {
        if (codes[id] < 0) {
            continue; /* already on the free list */
        }
        if (is_marked(marks->exceptions, id)) {
            live++;
            continue;
        }
        codes[id] = -1;
        gens[id] = (gens[id] + 1) & (uint32_t)PYIB_ID_GEN_MASK;
        links[id] = *pyib_gc_exc_free_head;
        *pyib_gc_exc_free_head = id + 1;
    }
    return live;
}

/* Rows still live after the mark, so the next threshold can be set against
 * what survived rather than against a constant. */
static int32_t sweep(PyibMarks *marks) {
    int32_t live = 0;
    for (int32_t id = 0; id < pyib_next_list_id; id++) {
        if (pyib_list_capacities[id] == 0) {
            continue; /* already free */
        }
        if (is_marked(marks->lists, id)) {
            live++;
            continue;
        }
        pyib_list_release(pyib_id_pack(id, pyib_list_gens[id]));
    }
    for (int32_t id = 0; id < pyib_next_dict_id; id++) {
        if (pyib_dict_capacities[id] == 0) {
            continue;
        }
        if (is_marked(marks->dicts, id)) {
            live++;
            continue;
        }
        pyib_dict_release(pyib_id_pack(id, pyib_dict_gens[id]));
    }
    for (int32_t id = 0; id < pyib_next_set_id; id++) {
        if (pyib_set_keys[id] == NULL) {
            continue;
        }
        if (is_marked(marks->sets, id)) {
            live++;
            continue;
        }
        pyib_set_release(pyib_id_pack(id, pyib_set_gens[id]));
    }
    for (int32_t id = 0; id < pyib_next_array_id; id++) {
        if (pyib_array_data[id] == NULL) {
            continue;
        }
        if (is_marked(marks->arrays, id)) {
            live++;
            continue;
        }
        pyib_array_release(pyib_array_id_of(id));
    }
    /* Constants are skipped rather than merely refused: their rows are borrowed
     * from the generated module and are live for the whole program. */
    for (int32_t id = pyib_string_constant_count; id < pyib_next_string_id; id++) {
        if (pyib_string_ptrs[id] == NULL) {
            continue;
        }
        if (is_marked(marks->strings, id)) {
            live++;
            continue;
        }
        pyib_str_release(pyib_id_pack(id, pyib_string_gens[id]));
    }
    /* Objects before slots: releasing an object releases its attribute storage
     * too, so by the time the slots pass runs a swept instance's storage row is
     * already free and `pyib_slot_counts` is negative, which that pass skips. */
    for (int32_t id = 0; id < pyib_next_object_id; id++) {
        if (pyib_object_class[id] < 0) {
            continue; /* already free */
        }
        if (is_marked(marks->objects, id)) {
            live++;
            continue;
        }
        pyib_object_release(pyib_id_pack(id, pyib_object_gens[id]));
    }
    for (int32_t id = 0; id < pyib_next_slots_id; id++) {
        if (pyib_slot_counts[id] < 0) {
            continue;
        }
        if (is_marked(marks->slots, id)) {
            live++;
            continue;
        }
        pyib_slots_release(pyib_id_pack(id, pyib_slot_gens[id]));
    }
    /* A row on the free list has `links` at something other than `PYIB_RANGE_LIVE`,
     * which is the only way to tell a dead range from a live one -- it owns no
     * buffer whose NULL would say so. */
    for (int32_t id = 0; id < pyib_next_range_id; id++) {
        if (pyib_range_links[id] != PYIB_RANGE_LIVE) {
            continue;
        }
        if (is_marked(marks->ranges, id)) {
            live++;
            continue;
        }
        pyib_range_release(pyib_id_pack((uint32_t)id, pyib_range_gens[id]));
    }
    for (int32_t id = 0; id < pyib_next_complex_id; id++) {
        if (pyib_complex_links[id] != PYIB_RANGE_LIVE) {
            continue;
        }
        if (is_marked(marks->complexes, id)) {
            live++;
            continue;
        }
        pyib_complex_release(pyib_id_pack((uint32_t)id, pyib_complex_gens[id]));
    }
    for (int32_t id = 0; id < pyib_next_mv_id; id++) {
        if (pyib_mv_links[id] != PYIB_RANGE_LIVE) {
            continue;
        }
        if (is_marked(marks->mvs, id)) {
            live++;
            continue;
        }
        pyib_mv_release(pyib_id_pack((uint32_t)id, pyib_mv_gens[id]));
    }
    live += sweep_exceptions(marks);
    live += sweep_generators(marks);
    return live;
}

static size_t bitmap_size(int32_t rows) {
    size_t bytes = (size_t)(rows > 0 ? rows : 1);
    return (bytes + 7) / 8;
}

/* Scratch storage follows table high-water sizes, just like the tables. Reuse
 * one allocation instead of allocating and freeing eleven maps per collection.
 * Marks are cleared over the current extent on every pass, including after a
 * failed growth attempt, so recycled rows never inherit an old mark. */
static uint8_t *pyib_gc_bits = NULL;
static size_t pyib_gc_bits_capacity = 0;

static void clear_dead_weakrefs(const PyibMarks *marks);

/* Trace and sweep once. Nothing is incremental and nothing moves, so there is
 * no barrier anywhere in the compiled program -- the whole cost is here. */
static void collect(void) {
    const size_t sizes[] = {
        bitmap_size(pyib_next_list_id),
        bitmap_size(pyib_next_dict_id),
        bitmap_size(pyib_next_set_id),
        bitmap_size(pyib_next_array_id),
        bitmap_size(pyib_next_string_id),
        bitmap_size(pyib_next_slots_id),
        bitmap_size(pyib_next_object_id),
        bitmap_size(pyib_next_range_id),
        bitmap_size(pyib_next_complex_id),
        bitmap_size(pyib_gc_next_exc_id != NULL ? *pyib_gc_next_exc_id : 0),
        bitmap_size(pyib_gc_gen_next_id != NULL ? *pyib_gc_gen_next_id : 0),
        bitmap_size(pyib_next_mv_id),
    };
    size_t bytes = 0;
    for (size_t i = 0; i < sizeof sizes / sizeof sizes[0]; i++) {
        bytes += sizes[i];
    }
    if (bytes > pyib_gc_bits_capacity) {
        size_t capacity = pyib_gc_bits_capacity ? pyib_gc_bits_capacity : 128;
        while (capacity < bytes) {
            capacity = capacity <= SIZE_MAX / 2 ? capacity * 2 : bytes;
        }
        uint8_t *grown = (uint8_t *)realloc(pyib_gc_bits, capacity);
        if (grown == NULL) {
            /* Keep the old allocation for a later retry. Never sweep after
             * an incomplete mark, and don't reset the allocation debt. */
            return;
        }
        pyib_gc_bits = grown;
        pyib_gc_bits_capacity = capacity;
    }
    memset(pyib_gc_bits, 0, bytes);
    uint8_t *maps[sizeof sizes / sizeof sizes[0]];
    size_t offset = 0;
    for (size_t i = 0; i < sizeof sizes / sizeof sizes[0]; i++) {
        maps[i] = pyib_gc_bits + offset;
        offset += sizes[i];
    }
    PyibMarks marks = {
        .lists = maps[0], .dicts = maps[1], .sets = maps[2],
        .arrays = maps[3], .strings = maps[4], .slots = maps[5],
        .objects = maps[6], .ranges = maps[7], .complexes = maps[8],
        .exceptions = maps[9], .generators = maps[10], .mvs = maps[11],
    };

    pyib_re_gc_begin();
    pyib_bigint_gc_begin();
    mark_roots(&marks);
    clear_dead_weakrefs(&marks);
    int32_t live = sweep(&marks) + pyib_re_gc_sweep() + pyib_bigint_gc_sweep();

    /* Collect again once allocation has produced as much as survived, with a
     * floor so a small program does not collect on every handful of rows.
     *
     * Under stress the threshold is 0, which is how "collect at every
     * safepoint" survives the check being inlined into the caller: the caller
     * can only test `allocated >= threshold`, so stress has to be expressed as
     * a threshold rather than as a flag this file reads on its own. */
    pyib_gc_threshold = gc_stress() ? 0 :
        (live > INT32_MAX / 2 ? INT32_MAX : (live > 2048 ? live * 2 : 4096));
    pyib_gc_allocated = 0;
}

void pyib_gc_safepoint(void) {
    if (__builtin_expect(pyib_multithreaded, 0)) {
        pyib_gc_stw_poll();
    }
    if (pyib_gc_disabled) {
        pyib_gc_roots_reset();
        return;
    }
    if (pyib_gc_allocated >= pyib_gc_threshold || gc_stress()) {
        if (__builtin_expect(pyib_multithreaded, 0)) {
            if (pyib_gc_stw_begin()) {
                collect();
                pyib_drain_deferred_frees();
                pyib_gc_stw_end();
            }
        } else {
            collect();
        }
    }
    pyib_gc_roots_reset();
}

/* --------------------------------------------------------------- weakrefs */

typedef struct {
    double payload;
    int32_t tag;
    int32_t alive;
} PyibWeakRef;

static PyibWeakRef *pyib_weakrefs = NULL;
static int32_t pyib_weakref_count = 0;
static int32_t pyib_weakref_cap = 0;

static int32_t weakref_target_live(const PyibMarks *marks, double payload, int32_t tag) {
    int32_t id = pyib_id_index_of(payload);
    switch (tag) {
    case PYIB_TAG_OBJECT:
        return id >= 0 && id < pyib_next_object_id && is_marked(marks->objects, id);
    case PYIB_TAG_SET:
        return id >= 0 && id < pyib_next_set_id && is_marked(marks->sets, id);
    case PYIB_TAG_GENERATOR:
        return pyib_gc_gen_next_id != NULL && id >= 0 && id < *pyib_gc_gen_next_id
            && is_marked(marks->generators, id);
    case PYIB_TAG_CLOSURE:
        return id >= 0 && id < pyib_next_list_id && is_marked(marks->lists, id);
    case PYIB_TAG_FUNCTION:
    case PYIB_TAG_CLASS:
        return 1;
    default:
        return 0;
    }
}

static void clear_dead_weakrefs(const PyibMarks *marks) {
    for (int32_t i = 0; i < pyib_weakref_count; i++) {
        if (pyib_weakrefs[i].alive
            && !weakref_target_live(marks, pyib_weakrefs[i].payload, pyib_weakrefs[i].tag)) {
            pyib_weakrefs[i].alive = 0;
            pyib_weakrefs[i].payload = 0.0;
            pyib_weakrefs[i].tag = PYIB_TAG_NONE;
        }
    }
}

double pyib_weakref_new(double value, int32_t tag) {
    if (tag != PYIB_TAG_OBJECT && tag != PYIB_TAG_SET && tag != PYIB_TAG_GENERATOR
        && tag != PYIB_TAG_CLOSURE && tag != PYIB_TAG_FUNCTION && tag != PYIB_TAG_CLASS) {
        fprintf(stderr, "pyib: TypeError: cannot create weak reference to this object type\n");
        exit(1);
    }
    pyib_table_lock();
    if (pyib_weakref_count == pyib_weakref_cap) {
        int32_t next_cap = pyib_weakref_cap ? pyib_weakref_cap * 2 : 32;
        PyibWeakRef *grown = (PyibWeakRef *)realloc(
            pyib_weakrefs, (size_t)next_cap * sizeof(PyibWeakRef));
        if (grown == NULL) {
            pyib_table_unlock();
            fprintf(stderr, "pyib: out of memory allocating weakref table\n");
            exit(1);
        }
        pyib_weakrefs = grown;
        pyib_weakref_cap = next_cap;
    }
    int32_t id = pyib_weakref_count++;
    pyib_weakrefs[id].payload = value;
    pyib_weakrefs[id].tag = tag;
    pyib_weakrefs[id].alive = 1;
    pyib_table_unlock();
    return (double)id;
}

bool pyib_weakref_alive(double ref_id) {
    int32_t id = (int32_t)ref_id;
    pyib_table_lock();
    bool alive = id >= 0 && id < pyib_weakref_count && pyib_weakrefs[id].alive != 0;
    pyib_table_unlock();
    return alive;
}

double pyib_weakref_get(double ref_id, int32_t *out_tag) {
    int32_t id = (int32_t)ref_id;
    pyib_table_lock();
    if (id < 0 || id >= pyib_weakref_count || !pyib_weakrefs[id].alive) {
        pyib_table_unlock();
        *out_tag = PYIB_TAG_NONE;
        return 0.0;
    }
    *out_tag = pyib_weakrefs[id].tag;
    double payload = pyib_weakrefs[id].payload;
    pyib_table_unlock();
    return payload;
}

double pyib_weakref_count_for(double value, int32_t tag) {
    int32_t count = 0;
    pyib_table_lock();
    for (int32_t i = 0; i < pyib_weakref_count; i++) {
        if (pyib_weakrefs[i].alive
            && pyib_weakrefs[i].tag == tag
            && pyib_weakrefs[i].payload == value) {
            count++;
        }
    }
    pyib_table_unlock();
    return (double)count;
}

double pyib_weakref_ids_for(double value, int32_t tag) {
    double out = pyib_list_new();
    pyib_table_lock();
    for (int32_t i = 0; i < pyib_weakref_count; i++) {
        if (pyib_weakrefs[i].alive
            && pyib_weakrefs[i].tag == tag
            && pyib_weakrefs[i].payload == value) {
            pyib_list_append(out, (double)i, PYIB_TAG_INT);
        }
    }
    pyib_table_unlock();
    return out;
}
