/* The list and dict id tables: storage, allocation, growth, teardown.
 *
 * This is the half of `lists.rs` and `dicts.rs` that owns memory, and moving it
 * is what flips those tables to the arrangement the string table already has --
 * defined here, declared as externals by the generated module. Until now the
 * direction was reversed for them, because printing and equality only ever read
 * and the emitter still did all the allocating. See DESIGN.md, *Staging*.
 *
 * SHAPE. Both tables are two-level. The outer arrays are indexed by id and hold
 * one column each; `pyib_list_value_ptrs[id]` is that list's payload buffer and
 * `pyib_list_tag_ptrs[id]` its parallel tag buffer. `lengths[id]` is how many
 * elements are live and `capacities[id]` how many fit before a realloc.
 *
 * IDS ARE REUSED. A released row goes on a free list and is handed out again
 * with its generation bumped, so `pyib_next_list_id` is the high-water mark of
 * rows live *at once* rather than a count of every row ever handed out -- which
 * is what stops a loop that builds and drops one list per iteration from
 * growing the table with the iteration count. `pyib_id_index_checked` bounds-checks
 * against that watermark and checks the generation too, because the watermark
 * on its own stops being evidence of anything once a row can be handed out
 * twice. DESIGN.md#memory Layer 1, and the id layout is in pyib_rt.h.
 *
 * The tables have separate growth policies. Bulk list builders reserve their
 * known lengths directly rather than growing once per appended element.
 */

#include "pyib_rt.h"

#include "pool.h"
#include "vm_table.h"
#include "sort.h"

#include <math.h>
#include <stdlib.h>
#include <string.h>

/* Matches INITIAL_LIST_TABLE_CAPACITY and friends in src/compiler/types.rs. */
#define PYIB_INITIAL_LIST_TABLE_CAPACITY 256
#define PYIB_INITIAL_DICT_TABLE_CAPACITY 256
#define PYIB_INITIAL_LIST_CAPACITY 8
#define PYIB_INITIAL_DICT_CAPACITY 8
/* A power of two, and twice the initial entry capacity so a dict that fills to
 * capacity has not yet passed the half-full mark. */
#define PYIB_INITIAL_DICT_SLOTS 16

double **pyib_list_value_ptrs = NULL;
int32_t **pyib_list_tag_ptrs = NULL;
int32_t *pyib_list_lengths = NULL;
int32_t *pyib_list_capacities = NULL;
int32_t *pyib_list_type_ids = NULL;
/* The generation column (runtime/pyib_id.h). Zero-initialised and not yet
 * bumped -- that is Task 3. */
uint32_t *pyib_list_gens = NULL;
int32_t pyib_next_list_id = 0;
int32_t pyib_list_table_capacity = 0;

double **pyib_dict_key_values = NULL;
int32_t **pyib_dict_key_tags = NULL;
double **pyib_dict_values = NULL;
int32_t **pyib_dict_value_tags = NULL;
int32_t *pyib_dict_lengths = NULL;
int32_t *pyib_dict_capacities = NULL;
uint32_t *pyib_dict_gens = NULL;
int32_t pyib_next_dict_id = 0;
int32_t pyib_dict_table_capacity = 0;

/* Rows waiting to be handed out again, threaded through the `lengths` column of
 * each dead row -- a row with no buffers has no length to record, so the free
 * list costs no memory. -1 is the end. DESIGN.md#memory Layer 1.
 *
 * These are what turn `pyib_next_*_id` from "every row ever handed out" into
 * "the high-water mark of rows live at once", which is the whole reclamation
 * this stage buys: the table stops growing with the program's allocation count
 * and starts tracking its retention. */
static int32_t pyib_list_free_head = -1;
static int32_t pyib_dict_free_head = -1;
double pyib_empty_tuple = -1.0;

/* The lookup side of a dict, and the reason `d[k]` is not a scan.
 *
 * `key_hashes` runs parallel to the key columns above -- one `pyib_hash_value`
 * per entry, computed once when the entry is stored. `index_slots` is an
 * open-addressed table of *entry indices* (-1 for empty) sized to a power of two
 * with `index_masks` holding size-1.
 *
 * Splitting it this way is what keeps insertion order intact: the entry columns
 * stay exactly as they were, appended to and never reordered, so `.keys()`,
 * `.items()`, iteration, printing and `pyib_deep_equal` are untouched and still
 * walk 0..length. Only `pyib_dict_find` knows the probe table exists.
 *
 * These are internal to this file -- unlike the entry columns, the generated
 * module never names them.
 *
 * Two invariants hold them together:
 *   * every dict with a non-zero length has a probe table, because
 *     `pyib_dict_store` is the only way an entry appears and it maintains it;
 *   * the table is at most half full, which is what makes the probe loop
 *     terminate -- there is always an empty slot to stop at.
 * There is no deletion anywhere in pyib, so no tombstones and no rehash on
 * removal. */
static int32_t **pyib_dict_key_hashes = NULL;
static int64_t **pyib_dict_index_slots = NULL;

/* A probe slot carries the entry's hash beside its index: the index in the low
 * 32 bits, the hash in the high 32, and -1 (index -1) when empty. A probe that
 * meets another key's entry settles it from the slot it already loaded --
 * linear probing keeps its neighbours on the same cache line -- instead of
 * reading `key_hashes[entry]`, a separate array indexed at random. On a dict
 * bigger than the cache that was a miss per probe on top of the slot's own. */
static inline int64_t dict_slot(int32_t entry, uint32_t hash) {
    return (int64_t)(((uint64_t)hash << 32) | (uint32_t)entry);
}
static inline int32_t slot_entry(int64_t slot) { return (int32_t)(uint32_t)slot; }
static inline uint32_t slot_hash(int64_t slot) { return (uint32_t)((uint64_t)slot >> 32); }
static int32_t *pyib_dict_index_masks = NULL;

/* ------------------------------------------------------------ id tables */

/* Grow the outer arrays so `id` is addressable.
 *
 * One doubling is enough because ids are handed out one at a time, so `id` is
 * never more than one past the end -- the same assumption the emitter's
 * `emit_grow_id_table` made. */
static int32_t grown_table_capacity(int32_t capacity, int32_t initial) {
    return capacity == 0 ? initial : capacity * 2;
}

/* --------------------------------------------------------------- lists */

/* A row past the watermark, growing the outer arrays if it is the first past
 * the end.
 *
 * Out of line on purpose. `pyib_list_new` is inlined into generated code by the
 * bitcode link and only stays inlined while it is small; leaving this here cost
 * 25% of a string-allocating loop when the same shape was written into
 * `pyib_str_adopt` -- `pyib_str_adopt` simply stopped being inlined, which the
 * disassembly showed as a `call` where there had been none. The same trade
 * pool.h records for `pyib_pool_alloc`: the branch that runs every time stays
 * inline, the one that runs once per table doubling does not. */
__attribute__((noinline)) static int32_t list_fresh_row(void) {
    int32_t id = pyib_next_list_id;
    if (id >= pyib_list_table_capacity) {
        int32_t old_cap = pyib_list_table_capacity;
        int32_t capacity =
            grown_table_capacity(old_cap, PYIB_INITIAL_LIST_TABLE_CAPACITY);
        pyib_vm_col_ensure((void **)&pyib_list_value_ptrs, sizeof(double *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_list_tag_ptrs, sizeof(int32_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_list_lengths, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_list_capacities, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_list_type_ids, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_list_gens, sizeof(uint32_t), old_cap, capacity);
        pyib_list_table_capacity = capacity;
    }
    pyib_list_gens[id] = 0;
    pyib_next_list_id = id + 1;
    /* Fresh and recycled list rows both count toward the next collection:
     * every construction allocates element buffers, even with a reused id. */
    pyib_gc_add_allocation_debt(1);
    return id;
}

/* A row to build a list in: a recycled one when the free list has any, and a
 * fresh one otherwise.
 *
 * The generation is already in the row -- `pyib_list_release` bumped it on the
 * way out, and a row never used before starts at 1. See the id layout in
 * pyib_rt.h for why never 0. */
static int32_t list_take_row(void) {
    int32_t id = pyib_list_free_head;
    if (id >= 0) {
        pyib_list_free_head = pyib_list_lengths[id];
        pyib_gc_add_allocation_debt(1);
        return id;
    }
    return list_fresh_row();
}

/* An empty row whose buffers already hold `room` elements.
 *
 * `pyib_list_new` is this with no room asked for, and the two share a body
 * because the only difference is the capacity: a literal knows how many
 * elements it is about to write, and reserving for them here is what lets the
 * emitter store them straight into the buffers instead of appending. See
 * `emit_build_sequence_value` in src/compiler/lists.rs for the other half.
 *
 * The length stays zero. Filling the buffers is the caller's, and so is the
 * length that publishes them -- a row whose length covered slots nothing had
 * written would be readable, by a collector walking the table if by nothing
 * else, before it held values. */
static double list_new_with_capacity(int32_t capacity) {
    pyib_table_lock();
    int32_t id = list_take_row();

    pyib_list_lengths[id] = 0;
    pyib_list_type_ids[id] = -1;
    pyib_list_capacities[id] = capacity;
    /* From the pool rather than `malloc`: a fresh list is two blocks of 64 and
     * 32 bytes, which is exactly the size the pool is for, and a loop that
     * builds a list per iteration pays for both of them every time round. The
     * capacity recorded above is what `pyib_pool_free` is given back -- see the
     * contract at the top of pool.h. */
    pyib_list_value_ptrs[id] = pyib_pool_alloc((size_t)capacity * sizeof(double));
    pyib_list_tag_ptrs[id] = pyib_pool_alloc((size_t)capacity * sizeof(int32_t));
    double packed = pyib_id_pack(id, pyib_list_gens[id]);
    pyib_table_unlock();
    return packed;
}

double pyib_list_new_reserved(int32_t room) {
    return list_new_with_capacity(room > PYIB_INITIAL_LIST_CAPACITY ? room : PYIB_INITIAL_LIST_CAPACITY);
}

/* A row for a tuple literal of `room` elements, with exactly that much room.
 *
 * A list literal reserves `PYIB_INITIAL_LIST_CAPACITY` so its first appends
 * need no growth, but a tuple is never appended to, and the slack was most of
 * its cost: a pair took 64 + 32 bytes of pool blocks to hold 16 + 8. Code
 * building small tuples by the million (an autograd graph keeps two per node)
 * touched three times the memory it used. A capacity of zero marks a free
 * row, so the smallest is one; anything that does grow such a row goes
 * through `pyib_list_reserve` like any other. */
double pyib_tuple_new_reserved(int32_t room) {
    return list_new_with_capacity(room > 0 ? room : 1);
}

double pyib_list_new(void) {
    return pyib_list_new_reserved(0);
}

static int32_t pyib_empty_tuple_ready = 0;

double pyib_tuple_empty(void) {
    if (!__atomic_load_n(&pyib_empty_tuple_ready, __ATOMIC_ACQUIRE)) {
        pyib_table_lock();
        if (pyib_empty_tuple < 0) {
            pyib_empty_tuple = pyib_list_new();
            __atomic_store_n(&pyib_empty_tuple_ready, 1, __ATOMIC_RELEASE);
        }
        pyib_table_unlock();
    }
    return pyib_empty_tuple;
}

double pyib_tuple_finish(double value) {
    if (pyib_list_lengths[pyib_list_index(value)] != 0) return value;
    pyib_list_release(value);
    return pyib_tuple_empty();
}

double pyib_tuple_from_iterable(double value, int32_t tag) {
    if (tag == PYIB_TAG_TUPLE && pyib_tuple_type_id(value) < 0) {
        /* Exact tuples, including empty rows produced by older native APIs,
         * belong to their caller and preserve identity. */
        return value;
    }
    return pyib_tuple_finish(pyib_iterable_to_list(value, tag));
}

/* Tuple subclasses share element storage, equality, hashing, and tracing with
 * ordinary tuples. Only construction sets this identity; copies/slices start
 * as plain rows. Metadata owns bytes rather than movable Python string rows. */
typedef struct {
    char *text;
    char **fields;
    int32_t count;
} NamedTupleLayout;
static NamedTupleLayout *namedtuple_layouts;
static int32_t namedtuple_layout_count;
static double (*tuple_text)(double);
static double (*tuple_str)(double);
static double (*tuple_truth)(double);

void pyib_register_tuple_text(double (*fn)(double)) { tuple_text = fn; }
void pyib_register_tuple_str(double (*fn)(double)) { tuple_str = fn; }
void pyib_register_tuple_truth(double (*fn)(double)) { tuple_truth = fn; }
/* A negative text id means the class uses its generated field representation.
 * Exceptions travel in the registered exception state, never in a string id. */
double pyib_tuple_text_of(double value) {
    return tuple_text ? tuple_text(value) : -1.0;
}
double pyib_tuple_str_of(double value) {
    return tuple_str ? tuple_str(value) : -1.0;
}
double pyib_tuple_truth_of(double value) {
    return tuple_truth ? tuple_truth(value) : pyib_list_lengths[pyib_list_index(value)] != 0;
}

double pyib_tuple_subclass(double value, int32_t class_id, double specification) {
    if (class_id < 0) abort();
    /* Zero-field records still have per-instance identity and must never
     * install their class on the shared plain empty tuple. */
    if (value == pyib_empty_tuple) value = pyib_list_new();
    int32_t row = pyib_list_index(value);
    if (class_id >= namedtuple_layout_count) {
        int32_t count = class_id + 1;
        NamedTupleLayout *grown = realloc(namedtuple_layouts, (size_t)count * sizeof(*grown));
        if (!grown) abort();
        memset(grown + namedtuple_layout_count, 0, (size_t)(count - namedtuple_layout_count) * sizeof(*grown));
        namedtuple_layouts = grown;
        namedtuple_layout_count = count;
    }
    NamedTupleLayout *layout = &namedtuple_layouts[class_id];
    if (!layout->text) {
        int32_t length = pyib_str_length(specification);
        layout->text = malloc((size_t)length + 1);
        if (!layout->text) abort();
        memcpy(layout->text, pyib_str_buffer(specification), (size_t)length);
        layout->text[length] = 0;
        for (int32_t i = 0; i < length; ++i) layout->count += layout->text[i] == '\n';
        layout->fields = malloc((size_t)(layout->count ? layout->count : 1) * sizeof(char *));
        if (!layout->fields) abort();
        int32_t field = 0;
        for (int32_t i = 0; i < length; ++i) {
            if (layout->text[i] == '\n') {
                layout->text[i] = 0;
                layout->fields[field++] = layout->text + i + 1;
            }
        }
    }
    if (layout->count != pyib_list_lengths[row]) abort();
    pyib_list_type_ids[row] = class_id;
    return value;
}

int32_t pyib_tuple_type_id(double value) {
    return pyib_list_type_ids[pyib_list_index(value)];
}

const char *pyib_tuple_type_name(double value) {
    int32_t id = pyib_tuple_type_id(value);
    return id < 0 ? NULL : namedtuple_layouts[id].text;
}

const char *pyib_tuple_field_name(double value, int32_t field) {
    int32_t id = pyib_tuple_type_id(value);
    return id < 0 || field < 0 || field >= namedtuple_layouts[id].count ? NULL : namedtuple_layouts[id].fields[field];
}

static int32_t tuple_field(double value, double name) {
    int32_t id = pyib_tuple_type_id(value);
    if (id < 0) return -1;
    const char *text = pyib_str_buffer(name);
    int32_t length = pyib_str_length(name);
    for (int32_t i = 0; i < namedtuple_layouts[id].count; ++i) {
        const char *field = namedtuple_layouts[id].fields[i];
        if ((int32_t)strlen(field) == length && memcmp(field, text, (size_t)length) == 0) return i;
    }
    return -1;
}

double pyib_tuple_attr_value(double value, double name) {
    int32_t field = tuple_field(value, name);
    return field < 0 ? 0 : pyib_list_value_ptrs[pyib_list_index(value)][field];
}

int32_t pyib_tuple_attr_tag(double value, double name) {
    int32_t field = tuple_field(value, name);
    /* These members exist on tuples/records, but need runtime metadata or a
     * bound callable. Never present their unfinished implementation as absence. */
    if (field < 0) {
        const char *text = pyib_str_buffer(name);
        int32_t length = pyib_str_length(name);
        if ((length > 0 && text[0] == '_') ||
            (length == 5 && (memcmp(text, "count", 5) == 0 || memcmp(text, "index", 5) == 0))) return -2;
    }
    return field < 0 ? -1 : pyib_list_tag_ptrs[pyib_list_index(value)][field];
}

/* Make room to write at `index`.
 *
 * Doubling is not always enough here, unlike the dict below: a slice or an
 * `insert` can land past the end by more than the current capacity, so the
 * result is whichever of "twice as big" and "exactly big enough" is larger. */
void pyib_list_reserve(double id_value, int32_t index) {
    int32_t id = pyib_list_index(id_value);
    int32_t capacity = pyib_list_capacities[id];
    if ((uint32_t)index < (uint32_t)capacity) {
        return;
    }
    if (index == INT32_MAX) {
        pyib_trap_math("list is too large");
    }
    int32_t doubled = capacity > INT32_MAX / 2 ? INT32_MAX : capacity * 2;
    int32_t required = index + 1;
    int32_t next = doubled >= required ? doubled : required;
    /* The whole old block is carried over rather than just the first `length`
     * elements, which is what `realloc` did here before. `insert` and slice
     * assignment write past `length` and fix it afterwards, so the live region
     * is not always the recorded one, and copying the capacity cannot be wrong
     * about it. It is at most a few hundred bytes. */
    pyib_container_lock((uint32_t)id);
    capacity = pyib_list_capacities[id];
    if ((uint32_t)index < (uint32_t)capacity) {
        pyib_container_unlock((uint32_t)id);
        return;
    }
    double *next_vals = pyib_pool_grow_safe(
        pyib_list_value_ptrs[id], (size_t)capacity * sizeof(double),
        (size_t)capacity * sizeof(double), (size_t)next * sizeof(double));
    int32_t *next_tags = pyib_pool_grow_safe(
        pyib_list_tag_ptrs[id], (size_t)capacity * sizeof(int32_t),
        (size_t)capacity * sizeof(int32_t), (size_t)next * sizeof(int32_t));
    __atomic_store_n(&pyib_list_value_ptrs[id], next_vals, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_list_tag_ptrs[id], next_tags, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_list_capacities[id], next, __ATOMIC_RELEASE);
    pyib_container_unlock((uint32_t)id);
}

void pyib_list_append(double id_value, double value, int32_t tag) {
    int32_t id = pyib_list_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t length = pyib_list_lengths[id];
    pyib_list_reserve(id_value, length);
    pyib_list_value_ptrs[id][length] = value;
    pyib_list_tag_ptrs[id][length] = tag;
    __atomic_store_n(&pyib_list_lengths[id], length + 1, __ATOMIC_RELEASE);
    pyib_container_unlock((uint32_t)id);
}

/* How many elements equal `needle`, as a number payload.
 *
 * Equality is `pyib_deep_equal`, which is what makes `xs.count(x)` and `x in xs`
 * agree with `==` -- and what makes a list of lists compare by content. The
 * emitted version asked `emit_runtime_equal`, but an element's tag is a load
 * rather than a constant, so that always reached the same call. */
double pyib_list_count(double id_value, double needle, int32_t needle_tag) {
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];
    int32_t hits = 0;
    for (int32_t i = 0; i < length; i++) {
        if (pyib_deep_equal(values[i], tags[i], needle, needle_tag)) {
            hits++;
        }
        if (pyib_exception_pending()) return 0;
    }
    return (double)hits;
}

/* Index of the first element equal to `needle`, or -1.
 *
 * The emitted scan ran to the end even after a hit, because its counted loop had
 * no early exit; returning here is the same answer sooner. */
double pyib_list_find(double id_value, double needle, int32_t needle_tag) {
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];
    for (int32_t i = 0; i < length; i++) {
        if (pyib_deep_equal(values[i], tags[i], needle, needle_tag)) {
            return (double)i;
        }
        if (pyib_exception_pending()) return -1;
    }
    return -1.0;
}

/* Python's index bounds normalize negatives against the initial length. A
 * positive stop may exceed it: __eq__ can append elements during the scan.
 * Reload columns after every comparison because callbacks may grow the tables. */
double pyib_list_find_range(double value, double needle, int32_t needle_tag,
                            double start, double stop) {
    int32_t id = pyib_list_index(value), length = pyib_list_lengths[id];
    if (start < 0) start += length;
    if (stop < 0) stop += length;
    if (start < 0) start = 0;
    if (stop < 0) stop = 0;
    if (start > INT32_MAX) start = INT32_MAX;
    if (stop > INT32_MAX) stop = INT32_MAX;
    for (int32_t i = (int32_t)start; i < (int32_t)stop; i++) {
        id = pyib_list_index(value);
        if (i >= pyib_list_lengths[id]) break;
        double item = pyib_list_value_ptrs[id][i];
        int32_t tag = pyib_list_tag_ptrs[id][i];
        bool equal = (tag == needle_tag && item == needle)
            || pyib_deep_equal(item, tag, needle, needle_tag);
        if (pyib_exception_pending()) return -1;
        if (equal) return i;
    }
    return -1;
}

/* Open a gap at `index` and write into it.
 *
 * `index` is the caller's responsibility, as it is for `pyib_list_reserve`: the
 * emitter bounds-checks first because only it can raise the Python error with
 * the right message. Checking again here could not produce that, only a second
 * diagnostic for the same mistake. */
void pyib_list_insert_at(double id_value, int32_t index, double value, int32_t tag) {
    int32_t id = pyib_list_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t length = pyib_list_lengths[id];
    /* Before the buffers are read: this can realloc them. */
    pyib_list_reserve(id_value, length);
    double *values = pyib_list_value_ptrs[id];
    int32_t *tags = pyib_list_tag_ptrs[id];

    for (int32_t i = length - 1; i >= index; i--) {
        values[i + 1] = values[i];
        tags[i + 1] = tags[i];
    }
    values[index] = value;
    tags[index] = tag;
    __atomic_store_n(&pyib_list_lengths[id], length + 1, __ATOMIC_RELEASE);
    pyib_container_unlock((uint32_t)id);
}

/* Close the gap at `index`. Removing the last element shifts nothing, which is
 * what makes this `pop()` as well as `remove()`. */
void pyib_list_delete_at(double id_value, int32_t index) {
    int32_t id = pyib_list_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t length = pyib_list_lengths[id];
    double *values = pyib_list_value_ptrs[id];
    int32_t *tags = pyib_list_tag_ptrs[id];

    for (int32_t i = index + 1; i < length; i++) {
        values[i - 1] = values[i];
        tags[i - 1] = tags[i];
    }
    __atomic_store_n(&pyib_list_lengths[id], length - 1, __ATOMIC_RELEASE);
    pyib_container_unlock((uint32_t)id);
}

/* `xs[start:end] = ys`, the step-1 slice assignment `STORE_SLICE` carries.
 *
 * Bounds follow CPython's: an omitted bound is its default, a negative one
 * counts back from the length, and both clamp -- so `xs[-10:10] = ys` writes
 * the whole list and `xs[5:2] = ys` writes nothing. The replacement may be any
 * length: the tail shifts, which is what makes this an insert and a delete in
 * one. The clamping happens in double space because the bounds arrive as
 * doubles and casting an out-of-range double to int32 is undefined where the
 * clamp that precedes it makes the cast merely exact.
 */
static inline void container_lock_pair(uint32_t a, uint32_t b) {
    uint32_t sa = a & (PYIB_CONTAINER_LOCK_STRIPES - 1);
    uint32_t sb = b & (PYIB_CONTAINER_LOCK_STRIPES - 1);
    if (sa <= sb) {
        pyib_container_lock(a);
        if (sa != sb) {
            pyib_container_lock(b);
        }
    } else {
        pyib_container_lock(b);
        pyib_container_lock(a);
    }
}

static inline void container_unlock_pair(uint32_t a, uint32_t b) {
    uint32_t sa = a & (PYIB_CONTAINER_LOCK_STRIPES - 1);
    uint32_t sb = b & (PYIB_CONTAINER_LOCK_STRIPES - 1);
    if (sa != sb) {
        pyib_container_unlock(b);
    }
    pyib_container_unlock(a);
}

void pyib_list_set_slice(double id_value, double start_raw, bool start_none,
                         double end_raw, bool end_none, double value_id) {
    int32_t id = pyib_list_index(id_value);
    int32_t source = pyib_list_index(value_id);
    container_lock_pair((uint32_t)id, (uint32_t)source);
    int32_t length = pyib_list_lengths[id];

    double start_d = start_none ? 0.0 : start_raw;
    if (start_d < 0.0) {
        start_d += (double)length;
    }
    if (start_d < 0.0) {
        start_d = 0.0;
    }
    if (start_d > (double)length) {
        start_d = (double)length;
    }
    double end_d = end_none ? (double)length : end_raw;
    if (end_d < 0.0) {
        end_d += (double)length;
    }
    if (end_d < 0.0) {
        end_d = 0.0;
    }
    if (end_d > (double)length) {
        end_d = (double)length;
    }
    int32_t start = (int32_t)start_d;
    int32_t end = (int32_t)end_d;
    if (end < start) {
        end = start;
    }

    int32_t source_length = pyib_list_lengths[source];

    /* `xs[1:2] = xs`: the value being read is the list being written, so its
     * elements are lifted out before the shift below moves them. Two different
     * lists cannot alias -- each owns its buffer -- so only the self-assignment
     * pays for the copy. Sized for one element even when empty, because
     * `memcpy` of zero bytes still may not take a null pointer. */
    double *copy_values = NULL;
    int32_t *copy_tags = NULL;
    if (source == id) {
        copy_values = malloc((size_t)(source_length > 0 ? source_length : 1) * sizeof(double));
        copy_tags = malloc((size_t)(source_length > 0 ? source_length : 1) * sizeof(int32_t));
        memcpy(copy_values, pyib_list_value_ptrs[source], (size_t)source_length * sizeof(double));
        memcpy(copy_tags, pyib_list_tag_ptrs[source], (size_t)source_length * sizeof(int32_t));
    }

    int32_t tail = length - end;
    int32_t new_length = start + source_length + tail;
    if (new_length > 0) {
        pyib_list_reserve(id_value, new_length - 1);
    }
    /* Re-read after the reserve: growing the buffer can move it. */
    double *values = pyib_list_value_ptrs[id];
    int32_t *tags = pyib_list_tag_ptrs[id];

    memmove(values + start + source_length, values + end, (size_t)tail * sizeof(double));
    memmove(tags + start + source_length, tags + end, (size_t)tail * sizeof(int32_t));
    const double *read_values = copy_values ? copy_values : pyib_list_value_ptrs[source];
    const int32_t *read_tags = copy_tags ? copy_tags : pyib_list_tag_ptrs[source];
    memcpy(values + start, read_values, (size_t)source_length * sizeof(double));
    memcpy(tags + start, read_tags, (size_t)source_length * sizeof(int32_t));
    __atomic_store_n(&pyib_list_lengths[id], new_length, __ATOMIC_RELEASE);
    container_unlock_pair((uint32_t)id, (uint32_t)source);

    free(copy_values);
    free(copy_tags);
}

/* One element, so the value and its tag move together through the sort.
 *
 * `extra` is the sort's own field, and is what lets `.sort()` and
 * `sorted(key=...)` share one implementation. `.sort()` does not use it;
 * `sorted(key=...)` sorts the *keys* and puts an element's original index
 * there, so that a single gather at the end puts the elements in the order the
 * keys came out in. Sixteen bytes either way -- the padding after `tag` was
 * already being moved, and this spends it rather than moving a second value
 * and a second tag beside every key.
 *
 * The union is a *string key*, and it is the same sixteen bytes read
 * differently: a resolved buffer pointer where the value sits, that string's
 * length where the tag sits. A sort of strings fills these once, up front, and
 * then never touches the string table again -- see `pyib_list_sort`. Nothing
 * in the merge machinery looks inside an element except `element_cmp`, so one
 * union and one `kind` buy the whole thing without a third copy of the merge. */
typedef struct {
    union {
        double value;
        const char *key;
    };
    /* The tag, or -- for `SORT_STRKEY` -- the key's length. */
    int32_t tag;
    int32_t extra;
} pyib_element;

/* Two elements' order.
 *
 * `kind` says what the callers found when they filled `items`: every tag a
 * number, every tag a string, or neither. Those are the two lists programs
 * sort, and `pyib_value_cmp`'s answer for each is the one line below it -- so
 * knowing which saves a call out of the file per comparison, of which there
 * are n log n. It costs nothing to check: it is the same answer every time for
 * a given sort.
 *
 * There is deliberately no `reverse` flag here. A second flag was tried and
 * cost half the sort: with one, clang specialises the merge for each answer
 * and the comparison folds to two instructions; with two it stops, and every
 * comparison pays for a branch it already knew the answer to. Measured on 100k
 * elements, the flag alone took random ints from 9.5 ms to 11.6 and random
 * strings from 31.6 to 64.5. `pyib_sorted_by` gets the same effect for nothing
 * by walking its input and its output backwards -- see there. */
typedef enum { SORT_MIXED, SORT_NUMERIC, SORT_STRING, SORT_STRKEY } pyib_sort_kind;

static inline int32_t element_cmp(const pyib_element *a, const pyib_element *b,
                                  pyib_sort_kind kind) {
    if (kind == SORT_NUMERIC) {
        return a->value < b->value ? -1 : (a->value > b->value ? 1 : 0);
    }
    if (kind == SORT_STRKEY) {
        int32_t min_len = a->tag < b->tag ? a->tag : b->tag;
        int order = memcmp(a->key, b->key, (size_t)min_len);
        return order != 0 ? order : a->tag - b->tag;
    }
    if (kind == SORT_STRING) {
        return pyib_string_cmp(a->value, b->value);
    }
    return pyib_value_cmp(a->value, a->tag, b->value, b->tag);
}

static inline pyib_sort_kind sort_kind(bool numeric, bool strings) {
    return numeric ? SORT_NUMERIC : strings ? SORT_STRING : SORT_MIXED;
}

/* How many elements at the front of `run` come before `key`.
 *
 * `run` is ascending, so "comes before" holds for a prefix and fails after it,
 * and this returns that boundary. `inclusive` decides which side an element
 * that compares *equal* to the key falls on, and it is the whole of what keeps
 * the merge below stable: an element of the left run that ties with the key
 * still goes first, one of the right run does not.
 *
 * Doubling and then bisecting, rather than stepping. That is the point of it:
 * when one run is winning steadily the boundary is far off, and reaching it
 * costs log(distance) comparisons here against one per element crossed in the
 * merge. */
static int32_t gallop(const pyib_element *run, int32_t count, const pyib_element *key,
                      bool inclusive, pyib_sort_kind kind) {
    /* 64-bit so the doubling cannot overflow on the last step before it
     * passes `count`; the answer is an index into a list and fits in 32. */
    int64_t low = 0;
    int64_t high = 1;
    while (high < count) {
        int32_t order = element_cmp(&run[high], key, kind);
        if (!(inclusive ? order <= 0 : order < 0)) {
            break;
        }
        low = high + 1;
        high = high * 2 + 1;
    }
    if (high > count) {
        high = count;
    }
    while (low < high) {
        int64_t mid = low + (high - low) / 2;
        int32_t order = element_cmp(&run[mid], key, kind);
        if (inclusive ? order <= 0 : order < 0) {
            low = mid + 1;
        } else {
            high = mid;
        }
    }
    return (int32_t)low;
}

/* How long both runs have to be before a merge bothers trimming them. */
#define PYIB_MIN_TRIM 16

/* How many trims in a row may fail to pay before a sort stops trying them.
 *
 * Trimming only pays when the two runs barely overlap, and whether they do is
 * a property of the list, not of the merge: a shuffled list interleaves at
 * every scale and no merge in it will ever be worth trimming, while a nearly
 * ordered one is worth trimming at every level. So the answer is worth
 * learning once per sort rather than re-deriving per merge. Four wrong
 * guesses cost eight searches and buy the rest of the sort. */
#define PYIB_TRIM_CREDIT 4

/* Merge two adjacent ascending runs of `src` into `dst`.
 *
 * `<= 0` takes from the left run on a tie, which is what keeps equal elements
 * in their original order.
 *
 * TRIMMED FIRST, because the runs a nearly ordered list is made of barely
 * overlap: the front of the left run is usually all below the right run, and
 * the back of the right run all above the left. Two searches find where those
 * two stretches end, and each goes across in one `memcpy` without a comparison
 * per element. What is left to merge is the overlap, which on ordered-ish data
 * is a small fraction of the two runs and on shuffled data is all of them.
 *
 * The searches are per *merge*, not per element, which is the whole reason
 * they are affordable. Counting streaks inside the merge loop instead --
 * Timsort's other half, and the first thing tried here -- pays for the
 * bookkeeping on every element whether it ever fires or not, and measured 0.74x
 * on shuffled ints: two increments and two compares are a lot beside a
 * comparison that is two instructions. */
static void merge_runs(const pyib_element *src, pyib_element *dst, int32_t start,
                       int32_t middle, int32_t end, pyib_sort_kind kind, int32_t *trim_credit) {
    int32_t left = start;
    int32_t right = middle;
    int32_t out = start;
    int32_t right_end = end;

    /* Short runs skip the trimming. The two searches cost about 2*log2 of the
     * runs whether they find anything or not, and they are paid per merge --
     * so on shuffled input, where the first passes are merging runs of two and
     * there are n/4 of them, they would be most of the sort. A list that is
     * nearly in order arrives with long runs from the first pass, which is the
     * case the trimming is for. */
    if (*trim_credit > 0 && middle - start >= PYIB_MIN_TRIM && end - middle >= PYIB_MIN_TRIM) {
    /* Everything in the left run below the right run's first element is
     * already in its final place. Inclusive, because a left element that ties
     * with it still goes first. */
        int32_t head = gallop(&src[start], middle - start, &src[middle], true, kind);
        memcpy(&dst[start], &src[start], (size_t)head * sizeof *dst);
        left = start + head;
        out = start + head;
        if (left == middle) {
            /* The runs did not overlap at all: one copy and it is done. */
            memcpy(&dst[out], &src[middle], (size_t)(end - middle) * sizeof *dst);
            *trim_credit = PYIB_TRIM_CREDIT;
            return;
        }
        /* And everything in the right run at or above the left run's last
         * element belongs after all of it. Exclusive, for the same tie rule
         * read from the other side: a right element that ties has to wait. */
        right_end = middle + gallop(&src[middle], end - middle, &src[middle - 1], false, kind);
        /* What the two searches bought: the elements at either end that go
         * across without a comparison. Under an eighth of the merge and they
         * did not cover their own cost. */
        int32_t skipped = head + (end - right_end);
        if (skipped * 8 < end - start) {
            (*trim_credit)--;
        } else {
            *trim_credit = PYIB_TRIM_CREDIT;
        }
    }

    while (left < middle && right < right_end) {
        if (element_cmp(&src[left], &src[right], kind) <= 0) {
            dst[out++] = src[left++];
        } else {
            dst[out++] = src[right++];
        }
    }
    if (left < middle) {
        memcpy(&dst[out], &src[left], (size_t)(middle - left) * sizeof *dst);
        out += middle - left;
    } else {
        memcpy(&dst[out], &src[right], (size_t)(right_end - right) * sizeof *dst);
        out += right_end - right;
    }
    /* The stretch the second search set aside, still in order. */
    memcpy(&dst[out], &src[right_end], (size_t)(end - right_end) * sizeof *dst);
}

/* One past the end of the ascending run beginning at `start`, having turned a
 * descending one round so that it is ascending too.
 *
 * Only a *strictly* descending run may be reversed. One that contains an equal
 * pair would come back with those two swapped, and swapping equal elements is
 * exactly what stability forbids -- `1` and `True` compare the same and print
 * differently, so it would be visible. */
static int32_t take_run(pyib_element *items, int32_t start, int32_t length,
                        pyib_sort_kind kind) {
    int32_t end = start + 1;
    if (end >= length) {
        return length;
    }
    if (element_cmp(&items[end], &items[start], kind) < 0) {
        while (end + 1 < length && element_cmp(&items[end + 1], &items[end], kind) < 0) {
            end++;
        }
        for (int32_t low = start, high = end; low < high; low++, high--) {
            pyib_element swap = items[low];
            items[low] = items[high];
            items[high] = swap;
        }
    } else {
        while (end + 1 < length && element_cmp(&items[end + 1], &items[end], kind) >= 0) {
            end++;
        }
    }
    return end + 1;
}

/* Stable natural merge: find the runs the list already has, then merge them
 * pairwise until one is left. Returns whichever buffer that one is in.
 *
 * NATURAL, rather than starting from runs of one and doubling, because the
 * lists programs sort are usually not shuffled. A sorted list is one run and
 * this does no merging at all; a nearly sorted one is a handful of runs and
 * does a pass or two, where doubling from one always ran ceil(log2 n) passes
 * over everything whatever the input looked like. Measured on 100k elements
 * against CPython, which sorts by runs too: pyib was 21x slower on a sorted
 * list, 22x on a reversed one and 15x on a nearly sorted one, and level only
 * on shuffled input, where there are no runs for either side to find.
 *
 * PING-PONG, rather than merging into `scratch` and copying back, because the
 * copy back was a second full pass over the array for every pass of merging --
 * the same bytes moved twice. The two buffers swap roles instead, and the one
 * holding the answer is returned rather than assumed. */
static const pyib_element *merge_sort_elements(pyib_element *items, pyib_element *scratch,
                                               int32_t length, int32_t *runs,
                                               pyib_sort_kind kind) {
    int32_t count = 0;
    for (int32_t at = 0; at < length;) {
        runs[count++] = at;
        at = take_run(items, at, length, kind);
    }
    runs[count] = length;

    pyib_element *src = items;
    pyib_element *dst = scratch;
    int32_t trim_credit = PYIB_TRIM_CREDIT;
    while (count > 1) {
        int32_t merged = 0;
        for (int32_t i = 0; i < count; i += 2) {
            const int32_t start = runs[i];
            if (i + 1 == count) {
                /* An odd run at the end has nothing to merge with, and is
                 * carried across so that the two buffers stay interchangeable
                 * -- `dst` has to hold the whole array, not most of it. */
                memcpy(dst + start, src + start, (size_t)(length - start) * sizeof *dst);
                runs[merged++] = start;
                break;
            }
            merge_runs(src, dst, start, runs[i + 1], runs[i + 2], kind, &trim_credit);
            runs[merged++] = start;
        }
        /* Written back over the boundaries it is reading, which is safe
         * because the write is always at least two entries behind the read. */
        runs[merged] = length;
        count = merged;
        pyib_element *swap = src;
        src = dst;
        dst = swap;
    }
    return src;
}

/* ------------------------------------------------ the same sort, over values

 * A list whose tags are all the *same* tag -- every element an `int`, or every
 * one a `str`, which is very nearly every list anybody sorts -- does not need
 * its tags to move: afterwards they are all the tag they already were. What is
 * left to sort is the values, eight bytes rather than sixteen, and they can be
 * sorted where they lie rather than copied into a working array and back.
 *
 * That is why there are two of these, having just been made one. The sort above
 * is bound by moving elements rather than comparing them -- on a nearly ordered
 * list it makes 3.4 comparisons an element against 11 moves -- and a move of
 * eight bytes measured 0.53 ns against 1.16 for sixteen, linear in the bytes.
 * Halving the element is the only thing left that halves the sort; DESIGN.md#performance
 * finding 19 has the measurements that rule out the alternatives. The tagged
 * version stays for the lists that really are mixed, where a tag has to travel
 * beside its value or `1` and `True` come out in the wrong order.
 *
 * Everything else -- natural runs, the ping-pong, the trimming and its credit
 * -- is the same algorithm as above, and the two are checked against each
 * other by the same differential harness. */

static inline int32_t value_cmp(double a, double b, bool numeric) {
    if (numeric) {
        return a < b ? -1 : (a > b ? 1 : 0);
    }
    return pyib_string_cmp(a, b);
}

static int32_t gallop_values(const double *run, int32_t count, double key, bool inclusive,
                             bool numeric) {
    int64_t low = 0;
    int64_t high = 1;
    while (high < count) {
        int32_t order = value_cmp(run[high], key, numeric);
        if (!(inclusive ? order <= 0 : order < 0)) {
            break;
        }
        low = high + 1;
        high = high * 2 + 1;
    }
    if (high > count) {
        high = count;
    }
    while (low < high) {
        int64_t mid = low + (high - low) / 2;
        int32_t order = value_cmp(run[mid], key, numeric);
        if (inclusive ? order <= 0 : order < 0) {
            low = mid + 1;
        } else {
            high = mid;
        }
    }
    return (int32_t)low;
}

static void merge_value_runs(const double *src, double *dst, int32_t start, int32_t middle,
                             int32_t end, bool numeric, int32_t *trim_credit) {
    int32_t left = start;
    int32_t right = middle;
    int32_t out = start;
    int32_t right_end = end;

    if (*trim_credit > 0 && middle - start >= PYIB_MIN_TRIM && end - middle >= PYIB_MIN_TRIM) {
        int32_t head = gallop_values(&src[start], middle - start, src[middle], true, numeric);
        memcpy(&dst[start], &src[start], (size_t)head * sizeof *dst);
        left = start + head;
        out = start + head;
        if (left == middle) {
            memcpy(&dst[out], &src[middle], (size_t)(end - middle) * sizeof *dst);
            *trim_credit = PYIB_TRIM_CREDIT;
            return;
        }
        right_end =
            middle + gallop_values(&src[middle], end - middle, src[middle - 1], false, numeric);
        int32_t skipped = head + (end - right_end);
        if (skipped * 8 < end - start) {
            (*trim_credit)--;
        } else {
            *trim_credit = PYIB_TRIM_CREDIT;
        }
    }

    while (left < middle && right < right_end) {
        if (value_cmp(src[left], src[right], numeric) <= 0) {
            dst[out++] = src[left++];
        } else {
            dst[out++] = src[right++];
        }
    }
    if (left < middle) {
        memcpy(&dst[out], &src[left], (size_t)(middle - left) * sizeof *dst);
        out += middle - left;
    } else {
        memcpy(&dst[out], &src[right], (size_t)(right_end - right) * sizeof *dst);
        out += right_end - right;
    }
    memcpy(&dst[out], &src[right_end], (size_t)(end - right_end) * sizeof *dst);
}

static int32_t take_value_run(double *items, int32_t start, int32_t length, bool numeric) {
    int32_t end = start + 1;
    if (end >= length) {
        return length;
    }
    if (value_cmp(items[end], items[start], numeric) < 0) {
        while (end + 1 < length && value_cmp(items[end + 1], items[end], numeric) < 0) {
            end++;
        }
        for (int32_t low = start, high = end; low < high; low++, high--) {
            double swap = items[low];
            items[low] = items[high];
            items[high] = swap;
        }
    } else {
        while (end + 1 < length && value_cmp(items[end + 1], items[end], numeric) >= 0) {
            end++;
        }
    }
    return end + 1;
}

static const double *merge_sort_values(double *items, double *scratch, int32_t length,
                                       int32_t *runs, bool numeric) {
    int32_t count = 0;
    for (int32_t at = 0; at < length;) {
        runs[count++] = at;
        at = take_value_run(items, at, length, numeric);
    }
    runs[count] = length;

    double *src = items;
    double *dst = scratch;
    int32_t trim_credit = PYIB_TRIM_CREDIT;
    while (count > 1) {
        int32_t merged = 0;
        for (int32_t i = 0; i < count; i += 2) {
            const int32_t start = runs[i];
            if (i + 1 == count) {
                memcpy(dst + start, src + start, (size_t)(length - start) * sizeof *dst);
                runs[merged++] = start;
                break;
            }
            merge_value_runs(src, dst, start, runs[i + 1], runs[i + 2], numeric, &trim_credit);
            runs[merged++] = start;
        }
        runs[merged] = length;
        count = merged;
        double *swap = src;
        src = dst;
        dst = swap;
    }
    return src;
}

/* `xs.sort()`.
 *
 * The emitted version was a bubble sort -- `length` outer passes with no early
 * exit, so a 1,000-element list ran a million comparisons, each one a call.
 *
 * This is the one port that does *not* match its predecessor's allocation
 * count, against the rule under *The runtime moves out*: two buffers per sort
 * call, where the in-place bubble allocated nothing. That is deliberate. The
 * allocations are per call rather than per element, and they buy O(n log n);
 * the rule exists to stop a port quietly adding a malloc per operation, which
 * this is not. */
/* `.sort()` over a list whose every element is a string.
 *
 * Kept out of `pyib_list_sort` deliberately. The sort in this file is unusually
 * sensitive to whether clang specialises the merge per comparison kind --
 * DESIGN.md#performance finding 19 records a second flag costing half the sort for that
 * reason alone -- and the first version of this lived inline, where the extra
 * code moved the *numeric* rows by up to 32% in both directions without
 * changing one instruction they execute. A separate function puts the
 * inlining decision back where it was.
 */
static void sort_uniform_strings(double *values, int32_t length, int32_t *runs) {

    /* Resolve every id to its buffer and length *once*, then sort those.
     *
     * The eight-byte path above would be the obvious home for a list of
     * strings -- an id is a double and only the values move -- and it was,
     * and it was the wrong home. `pyib_string_cmp(id, id)` is not a
     * compare; it is two checked accessors, four array loads across two
     * tables, and then a compare, and a sort asks for it n log n times
     * over data it could have resolved n times. Measured on 100k of the
     * strings `benchmarks/bench_runtime.c` sorts, 4M comparisons, best of five:
     *
     *     pyib_string_cmp(id, id)          21.99 ns   (what this replaces)
     *     resolved to a table row          13.31
     *     resolved to a pointer and length  9.80
     *
     * and on strings built to share twelve leading bytes, so that every
     * memcmp runs its full length: 23.20, 16.52 and 13.02. The win is
     * 1.8x-2.2x and it does not depend on what the strings look like.
     *
     * It costs the element growing from eight bytes to sixteen, which
     * doubles what each merge pass moves -- 0.53 ns against 1.16 per
     * element per pass. On a hundred thousand random strings that is about
     * a millisecond against the twenty this saves, because a sort of
     * strings is bound by its comparisons in a way a sort of numbers is
     * not. The numeric path above keeps its eight bytes for exactly that
     * reason: there the comparison is two instructions and movement is all
     * there is.
     *
     * `extra` carries the element's original index, so the ids come back
     * with one gather -- the same decorate-sort-undecorate `pyib_sorted_by`
     * below does, and for the same reason. */
    pyib_element *items = malloc((size_t)length * 2 * sizeof *items);
    pyib_element *scratch = items + length;
    for (int32_t i = 0; i < length; i++) {
        int32_t row = pyib_str_index(values[i]);
        items[i].key = pyib_string_ptrs[row];
        items[i].tag = pyib_string_lengths[row];
        items[i].extra = i;
    }
    const pyib_element *sorted =
        merge_sort_elements(items, scratch, length, runs, SORT_STRKEY);
    /* Not over `values`, which the gather is still reading through
     * `extra` -- and not over whichever half the ping-pong left the answer
     * in, which it is reading `extra` *from*. The other half is free and
     * is twice the size this needs. */
    double *gathered = (double *)(sorted == items ? scratch : items);
    for (int32_t i = 0; i < length; i++) {
        gathered[i] = values[sorted[i].extra];
    }
    memcpy(values, gathered, (size_t)length * sizeof *values);
    free(items);
}

void pyib_list_sort(double id_value) {
    int32_t id = pyib_list_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t length = pyib_list_lengths[id];
    if (length < 2) {
        pyib_container_unlock((uint32_t)id);
        return;
    }
    double *values = pyib_list_value_ptrs[id];
    int32_t *tags = pyib_list_tag_ptrs[id];

    /* One pass to answer what the comparator would otherwise ask n log n
     * times, and what decides whether the tags need to travel at all. */
    bool numeric = true;
    bool strings = true;
    bool uniform = true;
    for (int32_t i = 0; i < length; i++) {
        numeric &= pyib_is_numeric_tag(tags[i]);
        strings &= tags[i] == PYIB_TAG_STRING;
        uniform &= tags[i] == tags[0];
    }

    /* Equal values are indistinguishable only on this uniform-tag scalar
     * path. Keep keyed sorting and mixed tags on the stable merge machinery. */
    if (uniform && numeric && length >= PYIB_SORT_SIMD_MIN_LENGTH
        && pyib_sort_try_numeric(values, length)) {
        pyib_container_unlock((uint32_t)id);
        return;
    }

    /* A run is at least two elements long -- a shorter one would mean a
     * descending pair, which the run scan takes as a run of its own -- so
     * there can never be more than half as many runs as elements. */
    int32_t *runs = malloc(((size_t)length / 2 + 2) * sizeof *runs);

    if (uniform && numeric) {
        /* Every tag is already the tag it will end up with, so only the values
         * move, and they move in place: one scratch buffer to ping-pong
         * against, and no copy in or out unless the answer lands in it. */
        double *scratch = malloc((size_t)length * sizeof *scratch);
        const double *sorted = merge_sort_values(values, scratch, length, runs, numeric);
        if (sorted != values) {
            memcpy(values, sorted, (size_t)length * sizeof *values);
        }
        free(scratch);
        free(runs);
        pyib_container_unlock((uint32_t)id);
        return;
    }

    if (uniform && strings) {
        sort_uniform_strings(values, length, runs);
        free(runs);
        pyib_container_unlock((uint32_t)id);
        return;
    }

    /* Mixed tags, so each one travels beside its value. Both halves of the
     * ping-pong in one allocation. */
    pyib_element *items = malloc((size_t)length * 2 * sizeof *items);
    pyib_element *scratch = items + length;
    for (int32_t i = 0; i < length; i++) {
        items[i].value = values[i];
        items[i].tag = tags[i];
        items[i].extra = i;
    }
    const pyib_element *sorted =
        merge_sort_elements(items, scratch, length, runs, sort_kind(numeric, strings));
    for (int32_t i = 0; i < length; i++) {
        values[i] = sorted[i].value;
        tags[i] = sorted[i].tag;
    }
    free(items);
    free(runs);
    pyib_container_unlock((uint32_t)id);
}

/* `sorted(xs, key=f, reverse=r)`: a fresh list ordered by comparing each
 * element's *key*, the decorate-sort-undecorate shape CPython uses too. The
 * keys were computed by emitted code (the callable is a program function), so
 * this sees two parallel lists and one flag.
 *
 * The same sort as `.sort()`, over the keys, with each key carrying the index
 * of the element it belongs to. That is what `pyib_element`'s third field is
 * for. The alternative -- an element type holding the value, the key and both
 * their tags -- moved 32 bytes per element per merge pass to save one gather
 * at the end, and a gather over a list that fits in cache is the cheaper half
 * of that trade.
 *
 * `reverse` is a direction, not a flag: the keys go in backwards and the
 * elements come out backwards, and the sort in between is the same ascending
 * one. That is CPython's own trick -- it reverses the array, sorts, and
 * reverses again -- and it is what keeps `reverse=True` stable, because
 * reversing twice puts equal keys back in their original order. Here neither
 * reversal costs a pass: both are the direction a loop that had to run anyway
 * walks in. */
double pyib_sorted_by(double items_id, double keys_id, int32_t reverse) {
    int32_t source = pyib_list_index(items_id);
    int32_t keys = pyib_list_index(keys_id);
    int32_t length = pyib_list_lengths[source];
    if (pyib_list_lengths[keys] != length) {
        pyib_trap_math("sorted(): key count does not match element count");
    }
    double out = pyib_list_copy(items_id, false);
    if (length < 2) {
        return out;
    }

    const double *key_values = pyib_list_value_ptrs[keys];
    const int32_t *key_tags = pyib_list_tag_ptrs[keys];
    pyib_element *items = malloc((size_t)length * 2 * sizeof *items);
    pyib_element *scratch = items + length;
    int32_t *runs = malloc(((size_t)length / 2 + 2) * sizeof *runs);
    bool numeric = true;
    bool strings = true;
    for (int32_t i = 0; i < length; i++) {
        int32_t from = reverse ? length - 1 - i : i;
        items[i].value = key_values[from];
        items[i].tag = key_tags[from];
        items[i].extra = from;
        numeric &= pyib_is_numeric_tag(key_tags[from]);
        strings &= key_tags[from] == PYIB_TAG_STRING;
    }
    /* Keys that are all strings get the same resolve-once treatment
     * `pyib_list_sort` explains: one pass over the elements already in hand,
     * turning each id into the buffer and length the comparator wants, so the
     * merge never reaches the string table. `extra` is untouched -- it is what
     * the gather below reads -- and the id itself is not needed again, because
     * the gather goes back to the *source* list rather than to the keys. */
    pyib_sort_kind kind = sort_kind(numeric, strings);
    if (kind == SORT_STRING) {
        for (int32_t i = 0; i < length; i++) {
            int32_t row = pyib_str_index(items[i].value);
            items[i].key = pyib_string_ptrs[row];
            items[i].tag = pyib_string_lengths[row];
        }
        kind = SORT_STRKEY;
    }
    const pyib_element *sorted = merge_sort_elements(items, scratch, length, runs, kind);

    /* Read from the source and written through the copy's pointers, which
     * `pyib_list_copy` may have made fresh. Both are live: the gather reads
     * the source in the order the keys landed in. */
    const double *source_values = pyib_list_value_ptrs[source];
    const int32_t *source_tags = pyib_list_tag_ptrs[source];
    double *values = pyib_list_value_ptrs[pyib_list_index(out)];
    int32_t *tags = pyib_list_tag_ptrs[pyib_list_index(out)];
    for (int32_t i = 0; i < length; i++) {
        int32_t at = sorted[reverse ? length - 1 - i : i].extra;
        values[i] = source_values[at];
        tags[i] = source_tags[at];
    }
    free(items);
    free(runs);
    return out;
}

/* `xs * n`: a fresh list with the members repeated `n` times, in order.
 * A negative count is an empty list, as CPython has it. The append goes
 * through the ordinary growth path, so the result's capacity policy matches
 * every other list. */
double pyib_list_repeat(double id_value, int32_t count) {
    int32_t source = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[source];
    double out = pyib_list_new();
    if (count <= 0 || length == 0) {
        return out;
    }
    const double *values = pyib_list_value_ptrs[source];
    const int32_t *tags = pyib_list_tag_ptrs[source];
    for (int32_t round = 0; round < count; round++) {
        for (int32_t i = 0; i < length; i++) {
            pyib_list_append(out, values[i], tags[i]);
        }
    }
    return out;
}

/* Tuple multiplication can return borrowed storage. Check the native length
 * limit before narrowing the count, and never copy a subclass's metadata.
 * status: 1 invalid count, 2 size limit, 3 unimplemented index protocol. */
double pyib_tuple_repeat(double value, double count, int32_t tag, int32_t *status) {
    *status = 0;
    if (tag != PYIB_TAG_INT && tag != PYIB_TAG_BOOL) {
        *status = tag == PYIB_TAG_OBJECT || tag == PYIB_TAG_ENUM || tag == PYIB_TAG_ARRAY ? 3 : 1;
        return 0;
    }
    int32_t length = pyib_list_lengths[pyib_list_index(value)];
    if (count <= 0 || length == 0) return pyib_tuple_empty();
    if (!isfinite(count) || count > INT32_MAX / length) {
        *status = 2;
        return 0;
    }
    if (count == 1 && pyib_tuple_type_id(value) < 0) return value;
    return pyib_list_repeat(value, (int32_t)count);
}

/* `xs.reverse()`, in place. */
void pyib_list_reverse(double id_value) {
    int32_t id = pyib_list_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t length = pyib_list_lengths[id];
    double *values = pyib_list_value_ptrs[id];
    int32_t *tags = pyib_list_tag_ptrs[id];
    for (int32_t i = 0; i < length / 2; i++) {
        int32_t mirror = length - 1 - i;
        double value = values[i];
        values[i] = values[mirror];
        values[mirror] = value;
        int32_t tag = tags[i];
        tags[i] = tags[mirror];
        tags[mirror] = tag;
    }
    pyib_container_unlock((uint32_t)id);
}

/* `sum(xs)`.
 *
 * Payloads only, matching the emitted version exactly -- which is why summing a
 * list of strings adds table ids rather than raising the TypeError CPython
 * does. Preserved rather than fixed here: changing it is a semantics decision,
 * not a port. */
double pyib_list_sum(double id_value, int32_t *out_tag) {
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];
    double total = 0.0;
    /* CPython's `sum` of ints is an int, so rendering `sum([1,2,3])` as `6.0`
     * was part of the single-number-type divergence. An empty list sums to the
     * integer 0, as it does there. */
    int32_t total_tag = PYIB_TAG_INT;
    for (int32_t i = 0; i < length; i++) {
        /* An ndarray element -- NumPy scalars from `sum(a)` over a 1-D
         * array, rows from a deeper one -- is added as `+` adds it, left to
         * right like Python's `sum`, with NumPy's promotion. */
        if (tags[i] == PYIB_TAG_ARRAY || total_tag == PYIB_TAG_ARRAY) {
            double next = pyib_numpy_binary(total, total_tag, values[i], tags[i], PYIB_OP_ADD,
                                            0.0, PYIB_TAG_NONE, 1.0, PYIB_TAG_BOOL);
            if (total_tag == PYIB_TAG_ARRAY) pyib_array_release(total);
            else if (total_tag == PYIB_TAG_BIGINT) pyib_bigint_release(total);
            total = next;
            total_tag = PYIB_TAG_ARRAY;
            /* `values` may have moved: the array table grew, not the list
             * table, but re-read both columns to be safe. */
            values = pyib_list_value_ptrs[id];
            tags = pyib_list_tag_ptrs[id];
            continue;
        }
        /* A complex element makes the total complex from there on. Its
         * payload is a complex-table id, so adding it as a number read the
         * id: `sum([1j, 1j])` came out 0.0. */
        if (tags[i] == PYIB_TAG_COMPLEX || total_tag == PYIB_TAG_COMPLEX) {
            if (total_tag == PYIB_TAG_BIGINT || tags[i] == PYIB_TAG_BIGINT)
                pyib_trap_math("BigInt mixed-complex sum is not supported yet");
            double re = total_tag == PYIB_TAG_COMPLEX ? pyib_complex_real(total) : total;
            double im = total_tag == PYIB_TAG_COMPLEX ? pyib_complex_imag(total) : 0.0;
            if (tags[i] == PYIB_TAG_COMPLEX) {
                re += pyib_complex_real(values[i]);
                im += pyib_complex_imag(values[i]);
            } else {
                re += values[i];
            }
            /* The running total is ours; the element is borrowed. */
            if (total_tag == PYIB_TAG_COMPLEX) pyib_complex_release(total);
            total = pyib_complex_new(re, im);
            total_tag = PYIB_TAG_COMPLEX;
            values = pyib_list_value_ptrs[id];
            tags = pyib_list_tag_ptrs[id];
            continue;
        }
        bool integer = tags[i] == PYIB_TAG_INT || tags[i] == PYIB_TAG_BOOL || tags[i] == PYIB_TAG_BIGINT;
        if (total_tag != PYIB_TAG_FLOAT && integer) {
            if (total_tag != PYIB_TAG_BIGINT && tags[i] != PYIB_TAG_BIGINT &&
                total >= -9007199254740991.0 && total <= 9007199254740991.0 &&
                values[i] >= -9007199254740991.0 && values[i] <= 9007199254740991.0) {
                int64_t sum = (int64_t)total + (int64_t)values[i];
                if (sum >= -9007199254740991LL && sum <= 9007199254740991LL) {
                    total = (double)sum;
                    continue;
                }
            }
            double previous = total;
            bool previous_owned = total_tag == PYIB_TAG_BIGINT;
            total = pyib_int_binary(total, total_tag, values[i], tags[i], 0, &total_tag);
            /* Heap totals come only from our private binary calls, which return
             * new owned rows and never collect. Release after the addition, not
             * before it, and never release the borrowed values[i] operand. */
            if (previous_owned) pyib_bigint_release(previous);
        } else {
            if (total_tag == PYIB_TAG_BIGINT || tags[i] == PYIB_TAG_BIGINT)
                pyib_trap_math("BigInt mixed-float sum is not supported yet");
            total += values[i];
            total_tag = PYIB_TAG_FLOAT;
        }
    }
    *out_tag = total_tag;
    return total;
}

/* `min(xs)` / `max(xs)`. The winning element's tag goes out through `out_tag`,
 * because `min` of a list of strings is a string and not a raw table id.
 *
 * An empty list yields 0 rather than CPython's ValueError -- the emitted
 * version read element 0 of an empty buffer, so this is at least deterministic,
 * but it is still not the right answer. */
double pyib_list_min_max(double id_value, bool want_max, int32_t *out_tag) {
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];
    if (length <= 0) {
        *out_tag = PYIB_TAG_FLOAT;
        return 0.0;
    }

    double best = values[0];
    int32_t best_tag = tags[0];
    for (int32_t i = 1; i < length; i++) {
        int32_t order = pyib_value_cmp(values[i], tags[i], best, best_tag);
        /* Strictly better only, so the *first* of several equal elements wins --
         * which is what CPython returns. */
        if (want_max ? order > 0 : order < 0) {
            best = values[i];
            best_tag = tags[i];
        }
    }
    *out_tag = best_tag;
    return best;
}

/* `min(xs, key=f)` / `max(xs, key=f)`: `keys` is `f` mapped over `items`.
 * The element whose key is strictly best wins, so the first of several equal
 * keys does, as in CPython. An empty `items` sets `*out_tag` to -1, which the
 * caller raises as ValueError. */
double pyib_list_min_max_by(double items_id, double keys_id, bool want_max, int32_t *out_tag) {
    int32_t items = pyib_list_index(items_id);
    int32_t keys = pyib_list_index(keys_id);
    int32_t length = pyib_list_lengths[items];
    if (length <= 0) {
        *out_tag = -1;
        return 0.0;
    }
    if (pyib_list_lengths[keys] != length) {
        pyib_trap_math("min()/max(): key count does not match element count");
    }
    const double *key_values = pyib_list_value_ptrs[keys];
    const int32_t *key_tags = pyib_list_tag_ptrs[keys];
    int32_t best = 0;
    for (int32_t i = 1; i < length; i++) {
        int32_t order = pyib_value_cmp(key_values[i], key_tags[i], key_values[best], key_tags[best]);
        if (want_max ? order > 0 : order < 0) best = i;
    }
    *out_tag = pyib_list_tag_ptrs[items][best];
    return pyib_list_value_ptrs[items][best];
}

/* `min(a, b)` / `max(a, b)`: the two-argument form. The winning element's tag
 * goes out through `out_tag`, exactly as the list form does, and equal elements
 * keep the first argument -- which is what CPython returns. */
double pyib_pair_min_max(double a, int32_t a_tag, double b, int32_t b_tag,
                         bool want_max, int32_t *out_tag) {
    int32_t order = pyib_value_cmp(b, b_tag, a, a_tag);
    bool b_wins = want_max ? order > 0 : order < 0;
    *out_tag = b_wins ? b_tag : a_tag;
    return b_wins ? b : a;
}

/* Copy every element into a fresh list, optionally back to front. Backs
 * `list(xs)`, `tuple(xs)`, `xs.copy()` and `reversed(xs)`; the caller tags the
 * result, which is what makes the list and tuple cases the same code. */
double pyib_list_copy(double id_value, bool reverse) {
    int32_t source = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[source];
    double out = pyib_list_new_reserved(length);
    int32_t target = pyib_list_index(out);
    /* Read columns after allocation, which may grow the outer table. Reserve
     * the known length once and publish it only after both columns are filled. */
    const double *values = pyib_list_value_ptrs[source];
    const int32_t *tags = pyib_list_tag_ptrs[source];
    double *out_values = pyib_list_value_ptrs[target];
    int32_t *out_tags = pyib_list_tag_ptrs[target];
    if (reverse) {
        for (int32_t i = 0; i < length; i++) {
            out_values[i] = values[length - 1 - i];
            out_tags[i] = tags[length - 1 - i];
        }
    } else {
        memcpy(out_values, values, (size_t)length * sizeof(double));
        memcpy(out_tags, tags, (size_t)length * sizeof(int32_t));
    }
    pyib_list_lengths[target] = length;
    return out;
}

static int32_t list_combined_length(int32_t left, int32_t right) {
    if (right > INT32_MAX - left) {
        pyib_trap_math("list is too large");
    }
    return left + right;
}

/* `xs.extend(ys)`, and the same walk behind `list(...)` with a starred
 * argument. Reserve once before reading buffers: self-extension may move them.
 * Its source and destination spans are adjacent, so memcpy still applies. */
void pyib_list_extend(double list, double source) {
    int32_t from = pyib_list_index(source);
    int32_t target = pyib_list_index(list);
    container_lock_pair((uint32_t)target, (uint32_t)from);
    int32_t length = pyib_list_lengths[from];
    if (length == 0) {
        container_unlock_pair((uint32_t)target, (uint32_t)from);
        return;
    }
    int32_t offset = pyib_list_lengths[target];
    int32_t total = list_combined_length(offset, length);
    pyib_list_reserve(list, total - 1);
    memcpy(pyib_list_value_ptrs[target] + offset, pyib_list_value_ptrs[from],
           (size_t)length * sizeof(double));
    memcpy(pyib_list_tag_ptrs[target] + offset, pyib_list_tag_ptrs[from],
           (size_t)length * sizeof(int32_t));
    __atomic_store_n(&pyib_list_lengths[target], total, __ATOMIC_RELEASE);
    container_unlock_pair((uint32_t)target, (uint32_t)from);
}

/* `xs + ys`: a fresh list with `xs`' members then `ys`' members. The caller
 * tags the result -- list or tuple follows the left operand, which is what
 * makes `[1] + (2,)`-shaped mistakes the emitter's business rather than ours.
 * One reservation covers both inputs; neither input's buffer is touched. */
/* `xs *= n`: the list repeated in place, empty for n <= 0. */
double pyib_list_imul(double list, double count) {
    int32_t target = pyib_list_index(list);
    pyib_container_lock((uint32_t)target);
    double repeated = pyib_list_repeat(list, (int32_t)fmax(count, 0));
    __atomic_store_n(&pyib_list_lengths[target], 0, __ATOMIC_RELEASE);
    pyib_list_extend(list, repeated);
    pyib_container_unlock((uint32_t)target);
    return list;
}

double pyib_list_iadd(double a, double b, int32_t tag) {
    /* A list subclass instance, a str, a set, a dict or a range: their
     * elements as a list (`pyib_iterable_to_list` traps on the rest). */
    if (tag != PYIB_TAG_LIST && tag != PYIB_TAG_TUPLE) b = pyib_iterable_to_list(b, tag);
    pyib_list_extend(a, b);
    return a;
}

double pyib_list_concat(double a, double b) {
    int32_t left = pyib_list_index(a);
    int32_t right = pyib_list_index(b);
    int32_t left_length = pyib_list_lengths[left];
    int32_t right_length = pyib_list_lengths[right];
    int32_t total = list_combined_length(left_length, right_length);
    if (total == 0) {
        return pyib_list_new();
    }
    double out = pyib_list_new_reserved(total);
    int32_t target = pyib_list_index(out);
    double *values = pyib_list_value_ptrs[target];
    int32_t *tags = pyib_list_tag_ptrs[target];
    /* Re-read the inputs after allocation, which may grow the outer table. */
    memcpy(values, pyib_list_value_ptrs[left], (size_t)left_length * sizeof(double));
    memcpy(tags, pyib_list_tag_ptrs[left], (size_t)left_length * sizeof(int32_t));
    memcpy(values + left_length, pyib_list_value_ptrs[right],
           (size_t)right_length * sizeof(double));
    memcpy(tags + left_length, pyib_list_tag_ptrs[right],
           (size_t)right_length * sizeof(int32_t));
    pyib_list_lengths[target] = total;
    return out;
}

/* Release one list's buffers, leaving an empty row behind.
 *
 * Here rather than in `regions.c` because the columns are this file's business:
 * the reclamation knows *when* a value dies, and each table knows what it owns.
 * The row is zeroed rather than left dangling so that a mistake in the escape
 * analysis reads as an empty container -- a wrong answer the differential suite
 * catches -- instead of through a freed pointer.
 */
void pyib_list_release(double packed) {
    if (packed == pyib_empty_tuple) return;
    int32_t id = pyib_id_index_of(packed);
    pyib_table_lock();
    if (id < 0 || id >= pyib_next_list_id || pyib_list_capacities[id] == 0) {
        pyib_table_unlock();
        return;
    }
    int32_t capacity = pyib_list_capacities[id];
    pyib_pool_free(pyib_list_value_ptrs[id], (size_t)capacity * sizeof(double));
    pyib_pool_free(pyib_list_tag_ptrs[id], (size_t)capacity * sizeof(int32_t));
    pyib_list_value_ptrs[id] = NULL;
    pyib_list_tag_ptrs[id] = NULL;
    pyib_list_capacities[id] = 0;
    pyib_list_type_ids[id] = -1;
    pyib_list_gens[id] = (uint32_t)((pyib_list_gens[id] + 1) & PYIB_ID_GEN_MASK);
    pyib_list_lengths[id] = pyib_list_free_head;
    pyib_list_free_head = id;
    pyib_table_unlock();
}

void pyib_list_free_all(void) {
    for (int32_t id = 0; id < pyib_next_list_id; id++) {
        /* A region may already have released this row, which left the pointers
         * null and the capacity zero -- `pyib_pool_free` ignores a null block,
         * so the two paths do not collide. */
        int32_t capacity = pyib_list_capacities[id];
        pyib_pool_free(pyib_list_value_ptrs[id], (size_t)capacity * sizeof(double));
        pyib_pool_free(pyib_list_tag_ptrs[id], (size_t)capacity * sizeof(int32_t));
    }
    pyib_vm_col_release((void **)&pyib_list_value_ptrs, sizeof(double *));
    pyib_vm_col_release((void **)&pyib_list_tag_ptrs, sizeof(int32_t *));
    pyib_vm_col_release((void **)&pyib_list_lengths, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_list_capacities, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_list_type_ids, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_list_gens, sizeof(uint32_t));
    pyib_next_list_id = 0;
    pyib_list_table_capacity = 0;
    pyib_list_free_head = -1;
    pyib_empty_tuple = -1.0;
    pyib_empty_tuple_ready = 0;
    for (int32_t i = 0; i < namedtuple_layout_count; ++i) {
        free(namedtuple_layouts[i].fields);
        free(namedtuple_layouts[i].text);
    }
    free(namedtuple_layouts);
    namedtuple_layouts = NULL;
    namedtuple_layout_count = 0;
    tuple_text = NULL;
    tuple_str = NULL;
    tuple_truth = NULL;
}

/* --------------------------------------------------------------- dicts */

/* A row to build a dict in. Same shape as `list_take_row`; see there. */
__attribute__((noinline)) static int32_t dict_fresh_row(void) {
    int32_t id = pyib_next_dict_id;
    if (id >= pyib_dict_table_capacity) {
        int32_t old_cap = pyib_dict_table_capacity;
        int32_t capacity =
            grown_table_capacity(old_cap, PYIB_INITIAL_DICT_TABLE_CAPACITY);
        pyib_vm_col_ensure((void **)&pyib_dict_key_values, sizeof(double *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_key_tags, sizeof(int32_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_values, sizeof(double *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_value_tags, sizeof(int32_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_lengths, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_capacities, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_key_hashes, sizeof(int32_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_index_slots, sizeof(int64_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_index_masks, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_dict_gens, sizeof(uint32_t), old_cap, capacity);
        pyib_dict_table_capacity = capacity;
    }
    pyib_dict_gens[id] = 0;
    pyib_next_dict_id = id + 1;
    pyib_gc_add_allocation_debt(1);
    return id;
}

static int32_t dict_take_row(void) {
    int32_t id = pyib_dict_free_head;
    if (id >= 0) {
        pyib_dict_free_head = pyib_dict_lengths[id];
        return id;
    }
    return dict_fresh_row();
}

double pyib_dict_new(void) {
    pyib_table_lock();
    int32_t id = dict_take_row();

    pyib_dict_lengths[id] = 0;
    pyib_dict_capacities[id] = PYIB_INITIAL_DICT_CAPACITY;
    /* Six pool blocks rather than six `malloc`s. This is the allocation that
     * every class instance pays, not just every dict literal: an object's
     * attributes are a dict, so constructing one was six calls into the general
     * allocator before anything of the program's own ran. Sizes come back from
     * `capacities[id]` and the index mask -- see the contract in pool.h. */
    pyib_dict_key_values[id] = pyib_pool_alloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(double));
    pyib_dict_key_tags[id] = pyib_pool_alloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(int32_t));
    pyib_dict_values[id] = pyib_pool_alloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(double));
    pyib_dict_value_tags[id] = pyib_pool_alloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(int32_t));
    pyib_dict_key_hashes[id] = pyib_pool_alloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(int32_t));

    /* Allocated here rather than lazily, so "length > 0 implies a probe table"
     * holds from the moment the id exists and no caller has to check. */
    int64_t *slots = pyib_pool_alloc(PYIB_INITIAL_DICT_SLOTS * sizeof(int64_t));
    for (int32_t i = 0; i < PYIB_INITIAL_DICT_SLOTS; i++) {
        slots[i] = -1;
    }
    pyib_dict_index_slots[id] = slots;
    pyib_dict_index_masks[id] = PYIB_INITIAL_DICT_SLOTS - 1;
    double packed = pyib_id_pack(id, pyib_dict_gens[id]);
    pyib_table_unlock();
    return packed;
}

/* Resize the probe table to hold `entries` at half capacity and refill it.
 *
 * A rebuild is a straight reinsertion because there is no deletion: no
 * tombstones to carry over, and the entry indices themselves never move. */
static void dict_rebuild_index(int32_t id, int32_t entries) {
    int32_t slot_count = PYIB_INITIAL_DICT_SLOTS;
    while (slot_count < entries * 2) {
        slot_count *= 2;
    }
    /* A fresh block rather than a grow: every slot is overwritten with -1 below,
     * so carrying the old contents across would be copying bytes on their way to
     * being discarded. */
    int64_t *old = pyib_dict_index_slots[id];
    int32_t old_count = old == NULL ? 0 : pyib_dict_index_masks[id] + 1;
    int64_t *slots = pyib_pool_alloc((size_t)slot_count * sizeof(int64_t));
    for (int32_t i = 0; i < slot_count; i++) {
        slots[i] = -1;
    }

    uint32_t mask = (uint32_t)slot_count - 1;
    const int32_t *hashes = pyib_dict_key_hashes[id];
    int32_t length = pyib_dict_lengths[id];
    for (int32_t entry = 0; entry < length; entry++) {
        uint32_t probe = (uint32_t)hashes[entry] & mask;
        while (slot_entry(slots[probe]) >= 0) {
            probe = (probe + 1) & mask;
        }
        slots[probe] = dict_slot(entry, (uint32_t)hashes[entry]);
    }

    __atomic_store_n(&pyib_dict_index_slots[id], slots, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_dict_index_masks[id], (int32_t)mask, __ATOMIC_RELEASE);
    if (__builtin_expect(pyib_multithreaded, 0)) {
        pyib_defer_pool_free(old, (size_t)old_count * sizeof(int64_t));
    } else {
        pyib_pool_free(old, (size_t)old_count * sizeof(int64_t));
    }
}

/* Record `entry` in the probe table, growing it first if this entry would take
 * it past half full. */
static void dict_index_insert(int32_t id, int32_t entry, uint32_t hash) {
    int32_t slot_count = pyib_dict_index_masks[id] + 1;
    if ((entry + 1) * 2 > slot_count) {
        dict_rebuild_index(id, entry + 1);
        return;
    }
    int64_t *slots = pyib_dict_index_slots[id];
    uint32_t mask = (uint32_t)pyib_dict_index_masks[id];
    uint32_t probe = hash & mask;
    while (slot_entry(slots[probe]) >= 0) {
        probe = (probe + 1) & mask;
    }
    slots[probe] = dict_slot(entry, hash);
}

/* `pyib_dict_find` once the hash is already in hand, so storing does not hash
 * the key a second time -- which for a tuple key means walking it twice. */
static int32_t dict_find_hashed(int32_t id, double key, int32_t key_tag, uint32_t hash) {
    bool lock = __builtin_expect(pyib_multithreaded, 0);
    if (lock) {
        pyib_container_lock((uint32_t)id);
    }
    int32_t length = pyib_dict_lengths[id];
    if (length <= 0) {
        if (lock) {
            pyib_container_unlock((uint32_t)id);
        }
        return -1;
    }
    const int64_t *slots = pyib_dict_index_slots[id];
    const double *keys = pyib_dict_key_values[id];
    const int32_t *key_tags = pyib_dict_key_tags[id];
    uint32_t mask = (uint32_t)pyib_dict_index_masks[id];

    uint32_t probe = hash & mask;
    for (uint32_t steps = 0; steps <= mask; steps++) {
        int64_t slot = slots[probe];
        int32_t entry = slot_entry(slot);
        if (entry < 0) {
            if (lock) {
                pyib_container_unlock((uint32_t)id);
            }
            return -1;
        }
        /* The stored hash settles almost every mismatch without touching the
         * key at all, which is what makes the rare `pyib_deep_equal` call
         * affordable -- on two strings that is a length check plus a memcmp.
         *
         * `pyib_same_value` settles the *match* without one. A probe that finds
         * its key still had to call out of this file to be told that two equal
         * numbers are equal, and on an int-keyed dict that is every successful
         * lookup: `pyib_deep_equal` was 16% of `benchmark_dict`. The call
         * remains for the case only it can answer -- two strings with the same
         * text under different ids. */
        if (slot_hash(slot) == hash
            && (pyib_same_value(keys[entry], key_tags[entry], key, key_tag)
                || pyib_deep_equal(keys[entry], key_tags[entry], key, key_tag))) {
            if (lock) {
                pyib_container_unlock((uint32_t)id);
            }
            return entry;
        }
        if (pyib_exception_pending()) {
            if (lock) {
                pyib_container_unlock((uint32_t)id);
            }
            return -1;
        }
        probe = (probe + 1) & mask;
    }
    if (lock) {
        pyib_container_unlock((uint32_t)id);
    }
    return -1;
}

/* Whichever of "twice as big" and "exactly big enough" is larger, matching the
 * list above. Doubling alone covers a dict that grows one entry at a time, which
 * is now the only way one grows -- the policy is kept because a caller reserving
 * a range at once is a change away, and the two tables reading alike is worth
 * more than the branch it saves. */
void pyib_dict_reserve(double id_value, int32_t index) {
    int32_t id = pyib_dict_index(id_value);
    int32_t capacity = pyib_dict_capacities[id];
    if ((uint32_t)index < (uint32_t)capacity) {
        return;
    }
    pyib_container_lock((uint32_t)id);
    capacity = pyib_dict_capacities[id];
    if ((uint32_t)index < (uint32_t)capacity) {
        pyib_container_unlock((uint32_t)id);
        return;
    }
    int32_t doubled = capacity * 2;
    int32_t required = index + 1;
    int32_t next = doubled >= required ? doubled : required;
    size_t was = (size_t)capacity;
    size_t now = (size_t)next;
    double *nkvals = pyib_pool_grow_safe(pyib_dict_key_values[id], was * sizeof(double),
                                         was * sizeof(double), now * sizeof(double));
    int32_t *nktags = pyib_pool_grow_safe(pyib_dict_key_tags[id], was * sizeof(int32_t),
                                          was * sizeof(int32_t), now * sizeof(int32_t));
    double *nvals = pyib_pool_grow_safe(pyib_dict_values[id], was * sizeof(double),
                                        was * sizeof(double), now * sizeof(double));
    int32_t *nvtags = pyib_pool_grow_safe(pyib_dict_value_tags[id], was * sizeof(int32_t),
                                          was * sizeof(int32_t), now * sizeof(int32_t));
    int32_t *nhashes = pyib_pool_grow_safe(pyib_dict_key_hashes[id], was * sizeof(int32_t),
                                           was * sizeof(int32_t), now * sizeof(int32_t));
    __atomic_store_n(&pyib_dict_key_values[id], nkvals, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_dict_key_tags[id], nktags, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_dict_values[id], nvals, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_dict_value_tags[id], nvtags, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_dict_key_hashes[id], nhashes, __ATOMIC_RELEASE);
    __atomic_store_n(&pyib_dict_capacities[id], next, __ATOMIC_RELEASE);
    pyib_container_unlock((uint32_t)id);
}

/* Index of `key` in the dict, or -1.
 *
 * -1 is the not-found sentinel the emitter already used, spelled `u32::MAX`
 * there -- the same 32 bits either way, so the comparison at the call site is
 * unchanged.
 *
 * This was a scan of every entry through `pyib_deep_equal`, so `d[k]` cost time
 * proportional to the size of the dict. It is a probe of the index table now;
 * matching still finishes in `pyib_deep_equal`, which is what makes a tuple key
 * match by content, but only for entries whose hash already agreed. */
int32_t pyib_dict_find(double id_value, double key, int32_t key_tag) {
    int32_t id = pyib_dict_index(id_value);
    return dict_find_hashed(id, key, key_tag, pyib_hash_key(key, key_tag));
}

/* Atomic lookup: holds the per-dict stripe lock across both key probe and
 * reading `(value, tag)` so concurrent `pop`/`clear` shifting entries in place
 * can never produce a mismatched value. Returns 1 if found, 0 if missing. */
int32_t pyib_dict_lookup(double id_value, double key, int32_t key_tag,
                         double *out_value, int32_t *out_tag) {
    int32_t id = pyib_dict_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t found = dict_find_hashed(id, key, key_tag, pyib_hash_key(key, key_tag));
    if (pyib_exception_pending() || found < 0) {
        pyib_container_unlock((uint32_t)id);
        return 0;
    }
    *out_value = pyib_dict_values[id][found];
    *out_tag = pyib_dict_value_tags[id][found];
    pyib_container_unlock((uint32_t)id);
    return 1;
}

/* Insert or overwrite `key`.
 *
 * This was emitted -- `emit_dict_store_key` probed, selected between the found
 * index and the length, wrote four columns and bumped the length, at every store
 * site in the program. Bringing it here is what gives the index table and the
 * hash column a single writer to be maintained by; leaving the store in the
 * emitter would have meant teaching generated IR to probe and rehash.
 *
 * Insertion order is preserved: a new key appends at the end, an existing one is
 * updated where it already sits. Everything that walks 0..length -- `.keys()`,
 * `.items()`, iteration, printing -- therefore sees what it saw before. */
void pyib_dict_store(double id_value, double key, int32_t key_tag, double value,
                     int32_t value_tag) {
    int32_t id = pyib_dict_index(id_value);
    pyib_container_lock((uint32_t)id);
    uint32_t hash = pyib_hash_key(key, key_tag);

    int32_t found = dict_find_hashed(id, key, key_tag, hash);
    if (pyib_exception_pending()) {
        pyib_container_unlock((uint32_t)id);
        return;
    }
    if (found >= 0) {
        pyib_dict_values[id][found] = value;
        pyib_dict_value_tags[id][found] = value_tag;
        pyib_container_unlock((uint32_t)id);
        return;
    }

    int32_t length = pyib_dict_lengths[id];
    /* Before the buffers are read: this can realloc them. */
    pyib_dict_reserve(id_value, length);
    pyib_dict_key_values[id][length] = key;
    pyib_dict_key_tags[id][length] = key_tag;
    pyib_dict_key_hashes[id][length] = (int32_t)hash;
    pyib_dict_values[id][length] = value;
    pyib_dict_value_tags[id][length] = value_tag;
    __atomic_store_n(&pyib_dict_lengths[id], length + 1, __ATOMIC_RELEASE);

    dict_index_insert(id, length, hash);
    pyib_container_unlock((uint32_t)id);
}

/* `update(src)`: merge every entry of `src` into this dict. Each entry goes
 * through `pyib_dict_store`, which already gets insertion order right -- an
 * existing key is updated where it sits, a genuinely new one appends at the
 * end in `src`'s order -- so a walk of `src`'s columns is all this needs to
 * be. There is nothing to do when `src` is empty, and the walk reads `src`'s
 * own columns while `pyib_dict_store` may grow this dict's, which is safe
 * because the two share no storage. */
void pyib_dict_update(double dst_value, double src_value) {
    int32_t src = pyib_dict_index(src_value);
    int32_t length = pyib_dict_lengths[src];
    for (int32_t i = 0; i < length; i++) {
        pyib_dict_store(dst_value,
                        pyib_dict_key_values[src][i], pyib_dict_key_tags[src][i],
                        pyib_dict_values[src][i], pyib_dict_value_tags[src][i]);
        if (pyib_exception_pending()) return;
    }
}

/* `setdefault(key, default)`: the existing value when `key` is there,
 * otherwise `default`, which is inserted first. The answer's tag comes back
 * through `*out_tag`, the payload as the return value, the same shape
 * `pyib_list_sum` uses. */
double pyib_dict_setdefault(double id_value, double key, int32_t key_tag,
                            double default_value, int32_t default_tag,
                            int32_t *out_tag) {
    int32_t id = pyib_dict_index(id_value);
    pyib_container_lock((uint32_t)id);
    uint32_t hash = pyib_hash_key(key, key_tag);
    int32_t found = dict_find_hashed(id, key, key_tag, hash);
    if (pyib_exception_pending()) {
        pyib_container_unlock((uint32_t)id);
        *out_tag = PYIB_TAG_NONE;
        return 0;
    }
    if (found >= 0) {
        *out_tag = pyib_dict_value_tags[id][found];
        double val = pyib_dict_values[id][found];
        pyib_container_unlock((uint32_t)id);
        return val;
    }
    pyib_dict_store(id_value, key, key_tag, default_value, default_tag);
    pyib_container_unlock((uint32_t)id);
    *out_tag = default_tag;
    return default_value;
}

static void dict_remove_at_locked(int32_t id, int32_t index) {
    int32_t length = pyib_dict_lengths[id];
    if (index < 0 || index >= length) {
        return;
    }
    for (int32_t i = index + 1; i < length; i++) {
        pyib_dict_key_values[id][i - 1] = pyib_dict_key_values[id][i];
        pyib_dict_key_tags[id][i - 1] = pyib_dict_key_tags[id][i];
        pyib_dict_key_hashes[id][i - 1] = pyib_dict_key_hashes[id][i];
        pyib_dict_values[id][i - 1] = pyib_dict_values[id][i];
        pyib_dict_value_tags[id][i - 1] = pyib_dict_value_tags[id][i];
    }
    __atomic_store_n(&pyib_dict_lengths[id], length - 1, __ATOMIC_RELEASE);
    dict_rebuild_index(id, length - 1);
}

/* `pop`'s removal half: drop the entry at `index`, shifting the columns down
 * one and rebuilding the probe table, whose stored entry indices all moved.
 * The caller already read the value and tag out of the columns before this
 * runs, so nothing needs to come back. An out-of-range `index` (the miss
 * sentinel u32::MAX, which is -1 as an i32) is a no-op. */
void pyib_dict_remove_at(double id_value, int32_t index) {
    int32_t id = pyib_dict_index(id_value);
    pyib_container_lock((uint32_t)id);
    dict_remove_at_locked(id, index);
    pyib_container_unlock((uint32_t)id);
}

/* Atomic pop by key: holds the per-dict stripe lock across lookup, reading
 * `(value, tag)`, and removal. Returns 1 if found and removed, 0 if missing. */
int32_t pyib_dict_pop_key(double id_value, double key, int32_t key_tag,
                          double *out_value, int32_t *out_tag) {
    int32_t id = pyib_dict_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t found = dict_find_hashed(id, key, key_tag, pyib_hash_key(key, key_tag));
    if (pyib_exception_pending() || found < 0) {
        pyib_container_unlock((uint32_t)id);
        return 0;
    }
    *out_value = pyib_dict_values[id][found];
    *out_tag = pyib_dict_value_tags[id][found];
    dict_remove_at_locked(id, found);
    pyib_container_unlock((uint32_t)id);
    return 1;
}

/* `dict.fromkeys(items, value)`: every key mapped to the same value, later
 * duplicates keeping the first position. `items` is a list. */
double pyib_dict_fromkeys(double items, double value, int32_t tag) {
    double out = pyib_dict_new();
    int32_t row = pyib_list_index(items);
    int32_t count = pyib_list_lengths[row];
    for (int32_t i = 0; i < count; i++) {
        row = pyib_list_index(items);
        pyib_dict_store(out, pyib_list_value_ptrs[row][i], pyib_list_tag_ptrs[row][i], value, tag);
    }
    return out;
}

/* `d.clear()`: no entries, and an index that knows it. */
void pyib_dict_clear(double id_value) {
    int32_t id = pyib_dict_index(id_value);
    pyib_container_lock((uint32_t)id);
    __atomic_store_n(&pyib_dict_lengths[id], 0, __ATOMIC_RELEASE);
    dict_rebuild_index(id, 0);
    pyib_container_unlock((uint32_t)id);
}

/* `.keys()` / `.values()` as a fresh list, in insertion order -- which is what
 * the entry columns are, so this is a straight walk of 0..length. */
double pyib_dict_keys_or_values(double id_value, bool want_keys) {
    int32_t dict = pyib_dict_index(id_value);
    int32_t length = pyib_dict_lengths[dict];
    double out = pyib_list_new();
    for (int32_t i = 0; i < length; i++) {
        double value = want_keys ? pyib_dict_key_values[dict][i] : pyib_dict_values[dict][i];
        int32_t tag = want_keys ? pyib_dict_key_tags[dict][i] : pyib_dict_value_tags[dict][i];
        pyib_list_append(out, value, tag);
    }
    return out;
}

/* `.items()`: a list of `(key, value)` pairs, each pair a two-element list
 * wearing the tuple tag -- lists and tuples share storage here. */
double pyib_dict_items(double id_value) {
    int32_t dict = pyib_dict_index(id_value);
    int32_t length = pyib_dict_lengths[dict];
    double out = pyib_list_new();
    for (int32_t i = 0; i < length; i++) {
        double pair = pyib_list_new();
        pyib_list_append(pair, pyib_dict_key_values[dict][i],
                         pyib_dict_key_tags[dict][i]);
        pyib_list_append(pair, pyib_dict_values[dict][i],
                         pyib_dict_value_tags[dict][i]);
        pyib_list_append(out, pair, PYIB_TAG_TUPLE);
    }
    return out;
}

/* The same for a dict, which owns six buffers to a list's two: the four entry
 * columns, the hashes, and the open-addressed index. `index_masks` is a scalar
 * column and is zeroed with the rest of the row.
 */
void pyib_dict_release(double packed) {
    int32_t id = pyib_id_index_of(packed);
    pyib_table_lock();
    if (id < 0 || id >= pyib_next_dict_id || pyib_dict_capacities[id] == 0) {
        pyib_table_unlock();
        return;
    }
    /* Read before the fields are cleared: the capacity and the mask are what
     * name the size classes these blocks go back to. */
    size_t capacity = (size_t)pyib_dict_capacities[id];
    size_t slots = (size_t)pyib_dict_index_masks[id] + 1;
    pyib_pool_free(pyib_dict_key_values[id], capacity * sizeof(double));
    pyib_pool_free(pyib_dict_key_tags[id], capacity * sizeof(int32_t));
    pyib_pool_free(pyib_dict_values[id], capacity * sizeof(double));
    pyib_pool_free(pyib_dict_value_tags[id], capacity * sizeof(int32_t));
    pyib_pool_free(pyib_dict_key_hashes[id], capacity * sizeof(int32_t));
    pyib_pool_free(pyib_dict_index_slots[id], slots * sizeof(int64_t));
    pyib_dict_key_values[id] = NULL;
    pyib_dict_key_tags[id] = NULL;
    pyib_dict_values[id] = NULL;
    pyib_dict_value_tags[id] = NULL;
    pyib_dict_key_hashes[id] = NULL;
    pyib_dict_index_slots[id] = NULL;
    pyib_dict_capacities[id] = 0;
    pyib_dict_index_masks[id] = 0;
    /* Bump the generation before the row is reachable again -- see
     * pyib_list_release and pyib_id.h. */
    pyib_dict_gens[id] = (uint32_t)((pyib_dict_gens[id] + 1) & PYIB_ID_GEN_MASK);
    pyib_collections_forget(id);
    pyib_dict_lengths[id] = pyib_dict_free_head;
    pyib_dict_free_head = id;
    pyib_table_unlock();
}

void pyib_dict_free_all(void) {
    for (int32_t id = 0; id < pyib_next_dict_id; id++) {
        /* A region may already have released this row, which left the pointers
         * null -- `pyib_pool_free` ignores those, so the two paths do not
         * collide. */
        size_t capacity = (size_t)pyib_dict_capacities[id];
        size_t slots = (size_t)pyib_dict_index_masks[id] + 1;
        pyib_pool_free(pyib_dict_key_values[id], capacity * sizeof(double));
        pyib_pool_free(pyib_dict_key_tags[id], capacity * sizeof(int32_t));
        pyib_pool_free(pyib_dict_values[id], capacity * sizeof(double));
        pyib_pool_free(pyib_dict_value_tags[id], capacity * sizeof(int32_t));
        pyib_pool_free(pyib_dict_key_hashes[id], capacity * sizeof(int32_t));
        pyib_pool_free(pyib_dict_index_slots[id], slots * sizeof(int64_t));
    }
    pyib_vm_col_release((void **)&pyib_dict_key_values, sizeof(double *));
    pyib_vm_col_release((void **)&pyib_dict_key_tags, sizeof(int32_t *));
    pyib_vm_col_release((void **)&pyib_dict_values, sizeof(double *));
    pyib_vm_col_release((void **)&pyib_dict_value_tags, sizeof(int32_t *));
    pyib_vm_col_release((void **)&pyib_dict_lengths, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_dict_capacities, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_dict_key_hashes, sizeof(int32_t *));
    pyib_vm_col_release((void **)&pyib_dict_index_slots, sizeof(int64_t *));
    pyib_vm_col_release((void **)&pyib_dict_index_masks, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_dict_gens, sizeof(uint32_t));
    pyib_dict_free_head = -1;
    pyib_next_dict_id = 0;
    pyib_dict_table_capacity = 0;
}

/* --------------------------------------------------------------- slices */

/* A slice object, `TAG_SLICE`: a list row holding start, stop and step, so it
 * is stored, collected and walked as a tuple is. Slices written in a
 * subscript never become one -- their parts go straight to the indexer -- so a
 * value exists only where Python hands one over: `obj[a:b]` reaching a class's
 * `__getitem__`. */
double pyib_slice_new(double start, int32_t start_tag, double stop, int32_t stop_tag,
                      double step, int32_t step_tag) {
    double id = pyib_list_new_reserved(3);
    pyib_list_append(id, start, start_tag);
    pyib_list_append(id, stop, stop_tag);
    pyib_list_append(id, step, step_tag);
    return id;
}

/* --------------------------------------------------------------- ranges */

/* The range table: three columns, grow-only, and deliberately not a container
 * like the two above.
 *
 * A range value is `TAG_RANGE` with a payload that is a row id here -- start,
 * end and step side by side -- instead of the single stop bound it used to
 * carry. That is what lets `for x in nums` count the real numbers when the
 * range crossed an edge to get there: `MakeRange` minted the row where the
 * bounds were built, and `GetIter` reads them back out wherever the value
 * arrived from. See DESIGN.md, *A range's payload*.
 *
 * SHAPE. Three `double` columns, `pyib_range_starts[id]` etc., plus the two any
 * recycling table needs: a generation beside each row and a link column
 * threading the free list. The payload is the row id under its generation, the
 * same encoding every other table-backed value wears.
 *
 * The table used to be grow-only, on the argument that a range row owns no
 * memory of its own so there is nothing to reclaim. The row *is* the thing:
 * 24 bytes of columns per `range()` a program evaluates, and
 * `pyib_next_range_id` was every range ever built. A comprehension over
 * `range(3)` inside a loop inside a function -- where no safepoint runs and no
 * region reached this table -- grew at 24 B/iter and never came down. Rows come
 * back now, which is why `pyib_range_new` bumps `pyib_gc_allocated` like every
 * other allocation the collector may be asked to free.
 *
 * `pyib_range_links` is what says which rows are which: `PYIB_RANGE_LIVE` for a
 * row in use, otherwise the next free row's index (-1 ends the list). The sweep
 * reads it to skip a row already on the list, exactly as the other tables read
 * a NULL buffer or a negative class.
 *
 * The growth is the same one-doubling as the containers above; ids are handed
 * out one at a time, so `id` is never more than one past the end. */
double *pyib_range_starts = NULL;
double *pyib_range_ends = NULL;
double *pyib_range_steps = NULL;
uint32_t *pyib_range_gens = NULL;
int32_t *pyib_range_links = NULL;
int32_t pyib_next_range_id = 0;
int32_t pyib_range_table_capacity = 0;
static int32_t pyib_range_free_head = -1;

/* Matches INITIAL_RANGE_TABLE_CAPACITY in src/compiler/types.rs. */
#define PYIB_INITIAL_RANGE_TABLE_CAPACITY 256

/* A recycled row when one is free, a fresh one otherwise. The generation on a
 * recycled row was already bumped by the release that put it on the list, so
 * the id handed out here can never equal one issued against its last
 * occupant. */
double pyib_range_new(double start, double end, double step) {
    pyib_table_lock();
    int32_t id = pyib_range_free_head;
    if (id >= 0) {
        pyib_range_free_head = pyib_range_links[id];
    } else {
        id = pyib_next_range_id;
        if (id >= pyib_range_table_capacity) {
            int32_t old_cap = pyib_range_table_capacity;
            int32_t capacity =
                grown_table_capacity(old_cap, PYIB_INITIAL_RANGE_TABLE_CAPACITY);
            pyib_vm_col_ensure((void **)&pyib_range_starts, sizeof(double), old_cap, capacity);
            pyib_vm_col_ensure((void **)&pyib_range_ends, sizeof(double), old_cap, capacity);
            pyib_vm_col_ensure((void **)&pyib_range_steps, sizeof(double), old_cap, capacity);
            pyib_vm_col_ensure((void **)&pyib_range_gens, sizeof(uint32_t), old_cap, capacity);
            pyib_vm_col_ensure((void **)&pyib_range_links, sizeof(int32_t), old_cap, capacity);
            pyib_range_table_capacity = capacity;
        }
        pyib_range_gens[id] = 0;
        pyib_next_range_id = id + 1;
    }
    pyib_range_links[id] = PYIB_RANGE_LIVE;
    pyib_range_starts[id] = start;
    pyib_range_ends[id] = end;
    pyib_range_steps[id] = step;
    double packed = pyib_id_pack((uint32_t)id, pyib_range_gens[id]);
    pyib_table_unlock();
    /* Invariant 3 in DESIGN.md#memory: a row the collector may free has to move the
     * threshold, or the sweep that would reclaim it never runs. */
    pyib_gc_add_allocation_debt(1);
    return packed;
}

/* Hand a range row back. Nothing to free -- the row is three numbers -- so this
 * is the generation bump and the push, in that order, which is what makes a
 * still-held id fail its check rather than read the next occupant.
 *
 * Through the *checked* accessor, as `pyib_set_release` is and unlike
 * `pyib_list_release`, which tolerates a stale id by bounds-checking it itself.
 * The tolerant form cannot tell the harmless double release from the dangerous
 * one -- a row released, handed out again, and released a second time reads as
 * live and would go on the free list twice -- and the generation is exactly the
 * bit that separates them. */
void pyib_range_release(double packed) {
    pyib_table_lock();
    int32_t id = pyib_range_index(packed);
    if (pyib_range_links[id] != PYIB_RANGE_LIVE) {
        pyib_table_unlock();
        return; /* already free: a double release would list the row twice */
    }
    pyib_range_gens[id] = (pyib_range_gens[id] + 1) & (uint32_t)PYIB_ID_GEN_MASK;
    pyib_range_links[id] = pyib_range_free_head;
    pyib_range_free_head = id;
    pyib_table_unlock();
}

void pyib_range_free_all(void) {
    pyib_vm_col_release((void **)&pyib_range_starts, sizeof(double));
    pyib_vm_col_release((void **)&pyib_range_ends, sizeof(double));
    pyib_vm_col_release((void **)&pyib_range_steps, sizeof(double));
    pyib_vm_col_release((void **)&pyib_range_gens, sizeof(uint32_t));
    pyib_vm_col_release((void **)&pyib_range_links, sizeof(int32_t));
    pyib_next_range_id = 0;
    pyib_range_table_capacity = 0;
    pyib_range_free_head = -1;
}

/* `len(r)`, CPython's formula: the count of numbers in [start, end) at
 * distance `step`, which is zero unless the span points the same way as the
 * step. Computed here rather than emitted because the three bounds are C
 * columns and `len` is the only consumer that wants the count without walking.
 * The floor form is exact in a double for every span under 2^53 -- the same
 * bound every integer pyib handles already obeys. */
double pyib_range_length(double id_value) {
    int32_t id = pyib_range_index(id_value);
    double span = pyib_range_ends[id] - pyib_range_starts[id];
    double step = pyib_range_steps[id];
    if ((step > 0 && span > 0) || (step < 0 && span < 0)) {
        return floor((span - (step > 0 ? 1.0 : -1.0)) / step) + 1.0;
    }
    return 0.0;
}

/* ------------------------------------------------------------- complexes */

/* A complex number is two numbers and a row, which makes it a range with one
 * more column: no memory of its own beyond the row, generation-checked ids,
 * and a sweep that hands rows back. The same history applies -- grow-only cost
 * 16 B per `0j` a loop evaluated and never came down -- and the same fix, which
 * is why `pyib_complex_new` bumps `pyib_gc_allocated` exactly as the range's
 * does. `links` and `PYIB_RANGE_LIVE` say which rows are live, for the same
 * reason the range's do.
 *
 * The layout mirrors the range table column for column, and the reason it does
 * is the collector: `sweep` walks every table the same way, and one more table
 * shaped like the rest is one more entry in that loop rather than a special
 * case. */
double *pyib_complex_res = NULL;
double *pyib_complex_ims = NULL;
uint32_t *pyib_complex_gens = NULL;
int32_t *pyib_complex_links = NULL;
int32_t pyib_next_complex_id = 0;
int32_t pyib_complex_table_capacity = 0;
static int32_t pyib_complex_free_head = -1;

/* Matches PYIB_INITIAL_RANGE_TABLE_CAPACITY above: same table shape, same
 * initial size. */
#define PYIB_INITIAL_COMPLEX_TABLE_CAPACITY 256

double pyib_complex_new(double re, double im) {
    pyib_table_lock();
    int32_t id = pyib_complex_free_head;
    if (id >= 0) {
        pyib_complex_free_head = pyib_complex_links[id];
    } else {
        id = pyib_next_complex_id;
        if (id >= pyib_complex_table_capacity) {
            int32_t old_cap = pyib_complex_table_capacity;
            int32_t capacity = grown_table_capacity(
                old_cap, PYIB_INITIAL_COMPLEX_TABLE_CAPACITY);
            pyib_vm_col_ensure((void **)&pyib_complex_res, sizeof(double), old_cap, capacity);
            pyib_vm_col_ensure((void **)&pyib_complex_ims, sizeof(double), old_cap, capacity);
            pyib_vm_col_ensure((void **)&pyib_complex_gens, sizeof(uint32_t), old_cap, capacity);
            pyib_vm_col_ensure((void **)&pyib_complex_links, sizeof(int32_t), old_cap, capacity);
            pyib_complex_table_capacity = capacity;
        }
        pyib_complex_gens[id] = 0;
        pyib_next_complex_id = id + 1;
    }
    pyib_complex_links[id] = PYIB_RANGE_LIVE;
    pyib_complex_res[id] = re;
    pyib_complex_ims[id] = im;
    double packed = pyib_id_pack((uint32_t)id, pyib_complex_gens[id]);
    pyib_table_unlock();
    pyib_gc_add_allocation_debt(1);
    return packed;
}

void pyib_complex_release(double packed) {
    pyib_table_lock();
    int32_t id = pyib_complex_index(packed);
    if (pyib_complex_links[id] != PYIB_RANGE_LIVE) {
        pyib_table_unlock();
        return; /* already free: a double release would list the row twice */
    }
    pyib_complex_gens[id] = (pyib_complex_gens[id] + 1) & (uint32_t)PYIB_ID_GEN_MASK;
    pyib_complex_links[id] = pyib_complex_free_head;
    pyib_complex_free_head = id;
    pyib_table_unlock();
}

void pyib_complex_free_all(void) {
    pyib_vm_col_release((void **)&pyib_complex_res, sizeof(double));
    pyib_vm_col_release((void **)&pyib_complex_ims, sizeof(double));
    pyib_vm_col_release((void **)&pyib_complex_gens, sizeof(uint32_t));
    pyib_vm_col_release((void **)&pyib_complex_links, sizeof(int32_t));
    pyib_next_complex_id = 0;
    pyib_complex_table_capacity = 0;
    pyib_complex_free_head = -1;
}

/* ----------------------------------------------------------- memoryviews */

double *pyib_mv_targets = NULL;
int32_t *pyib_mv_target_tags = NULL;
int32_t *pyib_mv_offsets = NULL;
int32_t *pyib_mv_lengths = NULL;
int32_t *pyib_mv_flags = NULL; /* bit 0: readonly, bit 1: released */
uint32_t *pyib_mv_gens = NULL;
int32_t *pyib_mv_links = NULL;
int32_t pyib_next_mv_id = 0;
int32_t pyib_mv_table_capacity = 0;
static int32_t pyib_mv_free_head = -1;

#define PYIB_INITIAL_MV_TABLE_CAPACITY 64
#define PYIB_MV_READONLY 1
#define PYIB_MV_RELEASED 2

static double pyib_mv_alloc(double target, int32_t target_tag, int32_t offset,
                            int32_t length, int32_t flags) {
    pyib_table_lock();
    int32_t id = pyib_mv_free_head;
    if (id >= 0) {
        pyib_mv_free_head = pyib_mv_links[id];
    } else {
        id = pyib_next_mv_id;
        if (id >= pyib_mv_table_capacity) {
            int32_t old_cap = pyib_mv_table_capacity;
            int32_t cap = grown_table_capacity(old_cap, PYIB_INITIAL_MV_TABLE_CAPACITY);
            pyib_vm_col_ensure((void **)&pyib_mv_targets, sizeof(double), old_cap, cap);
            pyib_vm_col_ensure((void **)&pyib_mv_target_tags, sizeof(int32_t), old_cap, cap);
            pyib_vm_col_ensure((void **)&pyib_mv_offsets, sizeof(int32_t), old_cap, cap);
            pyib_vm_col_ensure((void **)&pyib_mv_lengths, sizeof(int32_t), old_cap, cap);
            pyib_vm_col_ensure((void **)&pyib_mv_flags, sizeof(int32_t), old_cap, cap);
            pyib_vm_col_ensure((void **)&pyib_mv_gens, sizeof(uint32_t), old_cap, cap);
            pyib_vm_col_ensure((void **)&pyib_mv_links, sizeof(int32_t), old_cap, cap);
            pyib_mv_table_capacity = cap;
        }
        pyib_mv_gens[id] = 0;
        pyib_next_mv_id = id + 1;
    }
    pyib_mv_links[id] = PYIB_RANGE_LIVE;
    pyib_mv_targets[id] = target;
    pyib_mv_target_tags[id] = target_tag;
    pyib_mv_offsets[id] = offset;
    pyib_mv_lengths[id] = length;
    pyib_mv_flags[id] = flags;
    double packed = pyib_id_pack((uint32_t)id, pyib_mv_gens[id]);
    pyib_table_unlock();
    pyib_gc_add_allocation_debt(1);
    return packed;
}

static bool mv_check_live(int32_t id, int32_t *status, double *message) {
    if (pyib_mv_flags[id] & PYIB_MV_RELEASED) {
        const char *msg = "operation forbidden on released memoryview object";
        *status = -1;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return false;
    }
    return true;
}

double pyib_mv_new(double obj, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_BYTES || tag == PYIB_TAG_BYTEARRAY) {
        int32_t len = pyib_list_lengths[pyib_list_index(obj)];
        int32_t flags = tag == PYIB_TAG_BYTES ? PYIB_MV_READONLY : 0;
        return pyib_mv_alloc(obj, tag, 0, len, flags);
    }
    if (tag == PYIB_TAG_MEMORYVIEW) {
        int32_t src = pyib_mv_index(obj);
        if (!mv_check_live(src, status, message)) return 0;
        return pyib_mv_alloc(pyib_mv_targets[src], pyib_mv_target_tags[src],
                             pyib_mv_offsets[src], pyib_mv_lengths[src],
                             pyib_mv_flags[src]);
    }
    char text[160];
    snprintf(text, sizeof text, "memoryview: a bytes-like object is required, not '%s'",
             pyib_type_name(obj, tag));
    *status = -2;
    *message = pyib_str_new(text, (int32_t)strlen(text));
    return 0;
}

double pyib_mv_slice(double mv, int32_t start, int32_t stop, int32_t step,
                     int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_mv_index(mv);
    if (!mv_check_live(id, status, message)) return 0;
    if (step != 1) {
        const char *msg = "memoryview slicing only supports step 1";
        *status = -1;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return 0;
    }
    int32_t len = stop > start ? stop - start : 0;
    return pyib_mv_alloc(pyib_mv_targets[id], pyib_mv_target_tags[id],
                         pyib_mv_offsets[id] + start, len,
                         pyib_mv_flags[id]);
}

int32_t pyib_mv_len(double mv, int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_mv_index(mv);
    if (!mv_check_live(id, status, message)) return 0;
    return pyib_mv_lengths[id];
}

int32_t pyib_mv_byte_at(double mv, int32_t idx) {
    int32_t id = pyib_mv_index(mv);
    int32_t row = pyib_list_index(pyib_mv_targets[id]);
    return (int32_t)pyib_list_value_ptrs[row][pyib_mv_offsets[id] + idx];
}

double pyib_mv_getitem(double mv, double index, int32_t index_tag, int32_t *out_tag,
                       int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_mv_index(mv);
    if (!mv_check_live(id, status, message)) return 0;
    if (index_tag != PYIB_TAG_INT && index_tag != PYIB_TAG_BOOL) {
        char text[160];
        snprintf(text, sizeof text, "memoryview: invalid slice key");
        *status = -2;
        *message = pyib_str_new(text, (int32_t)strlen(text));
        return 0;
    }
    int32_t len = pyib_mv_lengths[id];
    int32_t pos = (int32_t)index;
    if (pos < 0) pos += len;
    if (pos < 0 || pos >= len) {
        const char *msg = "index out of bounds on dimension 1";
        *status = -3;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return 0;
    }
    int32_t row = pyib_list_index(pyib_mv_targets[id]);
    int32_t off = pyib_mv_offsets[id] + pos;
    if (off >= pyib_list_lengths[row]) {
        const char *msg = "index out of bounds on dimension 1";
        *status = -3;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return 0;
    }
    *out_tag = PYIB_TAG_INT;
    return pyib_list_value_ptrs[row][off];
}

void pyib_mv_setitem(double mv, double key, int32_t key_tag, double value, int32_t val_tag,
                     int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_mv_index(mv);
    if (!mv_check_live(id, status, message)) return;
    if (pyib_mv_flags[id] & PYIB_MV_READONLY) {
        const char *msg = "cannot modify read-only memory";
        *status = -2;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return;
    }
    if (key_tag != PYIB_TAG_INT && key_tag != PYIB_TAG_BOOL) {
        const char *msg = "memoryview: invalid slice key";
        *status = -2;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return;
    }
    if (val_tag != PYIB_TAG_INT && val_tag != PYIB_TAG_BOOL) {
        const char *msg = "memoryview: invalid value for format 'B'";
        *status = -2;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return;
    }
    if (value < 0 || value > 255) {
        const char *msg = "memoryview: invalid value for format 'B'";
        *status = -1;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return;
    }
    int32_t len = pyib_mv_lengths[id];
    int32_t pos = (int32_t)key;
    if (pos < 0) pos += len;
    if (pos < 0 || pos >= len) {
        const char *msg = "index assignment out of bounds";
        *status = -3;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return;
    }
    int32_t row = pyib_list_index(pyib_mv_targets[id]);
    int32_t off = pyib_mv_offsets[id] + pos;
    if (off >= pyib_list_lengths[row]) {
        const char *msg = "index assignment out of bounds";
        *status = -3;
        *message = pyib_str_new(msg, (int32_t)strlen(msg));
        return;
    }
    pyib_list_value_ptrs[row][off] = value;
    pyib_list_tag_ptrs[row][off] = PYIB_TAG_INT;
}

double pyib_mv_copy_list(double mv, int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_mv_index(mv);
    if (!mv_check_live(id, status, message)) return pyib_list_new();
    int32_t row = pyib_list_index(pyib_mv_targets[id]);
    int32_t off = pyib_mv_offsets[id];
    int32_t len = pyib_mv_lengths[id];
    int32_t tlen = pyib_list_lengths[row];
    if (off + len > tlen) len = tlen > off ? tlen - off : 0;
    double out = pyib_list_new_reserved(len);
    for (int32_t i = 0; i < len; i++) {
        pyib_list_append(out, pyib_list_value_ptrs[row][off + i], PYIB_TAG_INT);
    }
    return out;
}

void pyib_mv_release_view(double mv) {
    int32_t id = pyib_mv_index(mv);
    pyib_mv_flags[id] |= PYIB_MV_RELEASED;
}

void pyib_mv_release(double packed) {
    pyib_table_lock();
    int32_t id = pyib_mv_index(packed);
    if (pyib_mv_links[id] != PYIB_RANGE_LIVE) {
        pyib_table_unlock();
        return;
    }
    pyib_mv_gens[id] = (pyib_mv_gens[id] + 1) & (uint32_t)PYIB_ID_GEN_MASK;
    pyib_mv_links[id] = pyib_mv_free_head;
    pyib_mv_free_head = id;
    pyib_table_unlock();
}

void pyib_mv_free_all(void) {
    pyib_vm_col_release((void **)&pyib_mv_targets, sizeof(double));
    pyib_vm_col_release((void **)&pyib_mv_target_tags, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_mv_offsets, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_mv_lengths, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_mv_flags, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_mv_gens, sizeof(uint32_t));
    pyib_vm_col_release((void **)&pyib_mv_links, sizeof(int32_t));
    pyib_next_mv_id = 0;
    pyib_mv_table_capacity = 0;
    pyib_mv_free_head = -1;
}

double pyib_complex_add(double a, double b) {
    int32_t ia = pyib_complex_index(a);
    int32_t ib = pyib_complex_index(b);
    return pyib_complex_new(pyib_complex_res[ia] + pyib_complex_res[ib],
                            pyib_complex_ims[ia] + pyib_complex_ims[ib]);
}

double pyib_complex_sub(double a, double b) {
    int32_t ia = pyib_complex_index(a);
    int32_t ib = pyib_complex_index(b);
    return pyib_complex_new(pyib_complex_res[ia] - pyib_complex_res[ib],
                            pyib_complex_ims[ia] - pyib_complex_ims[ib]);
}

double pyib_complex_mul(double a, double b) {
    int32_t ia = pyib_complex_index(a);
    int32_t ib = pyib_complex_index(b);
    double ar = pyib_complex_res[ia], ai = pyib_complex_ims[ia];
    double br = pyib_complex_res[ib], bi = pyib_complex_ims[ib];
    return pyib_complex_new(ar * br - ai * bi, ar * bi + ai * br);
}

/* `z / w`, CPython's algorithm (Smith's): scale by whichever divisor component
 * is larger so the products cannot overflow a double that the direct formula
 * would. A zero divisor raises ZeroDivisionError in CPython; the runtime cannot
 * build one, so this stops with a message rather than rendering an infinity
 * that no part of the program wrote. */
double pyib_complex_div(double a, double b) {
    int32_t ia = pyib_complex_index(a);
    int32_t ib = pyib_complex_index(b);
    double br = pyib_complex_res[ib], bi = pyib_complex_ims[ib];
    if (br == 0.0 && bi == 0.0) {
        fprintf(stderr, "pyib: division by zero\n");
        exit(1);
    }
    double ar = pyib_complex_res[ia], ai = pyib_complex_ims[ia];
    if (fabs(br) >= fabs(bi)) {
        double ratio = bi / br;
        double denom = br + bi * ratio;
        return pyib_complex_new((ar + ai * ratio) / denom, (ai - ar * ratio) / denom);
    }
    double ratio = br / bi;
    double denom = br * ratio + bi;
    return pyib_complex_new((ar * ratio + ai) / denom, (ai * ratio - ar) / denom);
}

double pyib_complex_neg(double a) {
    int32_t ia = pyib_complex_index(a);
    return pyib_complex_new(-pyib_complex_res[ia], -pyib_complex_ims[ia]);
}

/* Square-and-multiply over four doubles, which is `c_powi`'s own loop: the
 * running product starts at `1 + 0j` -- not a no-op when a part is infinite,
 * and CPython multiplies by it too -- and every step is `pyib_complex_mul`'s
 * expression in its operand order, so the answer is bit-identical to the
 * row-per-step version this replaced. `n` is non-negative here; the sign is
 * the caller's business. */
static void pow_parts(double *outr, double *outi, double br, double bi, int32_t n) {
    while (n > 0) {
        if (n & 1) {
            double r = *outr * br - *outi * bi;
            double i = *outr * bi + *outi * br;
            *outr = r;
            *outi = i;
        }
        n >>= 1;
        if (n > 0) {
            double r = br * br - bi * bi;
            double i = br * bi + bi * br;
            br = r;
            bi = i;
        }
    }
}

/* `z ** n` for an integer exponent, which is what `c_powi` does: repeated
 * multiplication, squaring where the bit allows -- carried in registers, so
 * the only row it takes is the one it returns. */
double pyib_complex_pow_int(double a, int32_t n) {
    /* The whole power runs in registers and mints exactly one row: the result.
     * Every multiply below is `pyib_complex_mul`'s own expression, in its own
     * operand order, so the answer is bit-identical to the row-per-step version
     * this replaces -- including the opening `1 * z`, which is not a no-op when
     * a part is infinite and is what `c_powi` does too.
     *
     * It was four rows and three releases for a `z ** 2`, and mandelbrot's
     * inner loop is `z**2 + c`: half that benchmark's time was the table
     * traffic of an exponent of two. */
    int32_t id = pyib_complex_index(a);
    double br = pyib_complex_res[id], bi = pyib_complex_ims[id];
    if (n < 0) {
        /* The reciprocal's positive power. CPython raises for a complex zero
         * base; pyib's caller checks for it, which only it can do with the
         * right message. Widened before negation: `-INT32_MIN` would overflow
         * the cast. */
        double denom = br * br + bi * bi;
        double inverted_r = br / denom, inverted_i = -bi / denom;
        br = inverted_r;
        bi = inverted_i;
        n = (int32_t)(-(int64_t)n);
    }
    double outr = 1.0, outi = 0.0;
    pow_parts(&outr, &outi, br, bi, n);
    return pyib_complex_new(outr, outi);
}

/* The same power, parts in and parts out, for a `z ** n` the emitter is
 * carrying unboxed: no row is read and none is minted. The real part is the
 * return value and the imaginary one goes to `out_im`, which is how
 * `pyib_pow_value` reports its second answer too. */
double pyib_complex_pow_parts(double re, double im, int32_t n, double *out_im) {
    double br = re, bi = im;
    if (n < 0) {
        double denom = br * br + bi * bi;
        double inverted_r = br / denom, inverted_i = -bi / denom;
        br = inverted_r;
        bi = inverted_i;
        n = (int32_t)(-(int64_t)n);
    }
    double outr = 1.0, outi = 0.0;
    pow_parts(&outr, &outi, br, bi, n);
    *out_im = outi;
    return outr;
}

/* `abs(z)` on parts the emitter is carrying. `hypot` for the same reason the
 * row version uses it: it is what CPython's `_Py_c_abs` calls. */
double pyib_complex_abs_parts(double re, double im) {
    return hypot(re, im);
}

/* `abs(z)` -- the magnitude, a plain number. CPython uses `hypot`, which is
 * what keeps a huge real part from overflowing a magnitude that fits. */
double pyib_complex_abs(double a) {
    int32_t id = pyib_complex_index(a);
    return hypot(pyib_complex_res[id], pyib_complex_ims[id]);
}

double pyib_complex_real(double a) {
    return pyib_complex_res[pyib_complex_index(a)];
}

double pyib_complex_imag(double a) {
    return pyib_complex_ims[pyib_complex_index(a)];
}

int32_t pyib_complex_equal(double a, double b) {
    int32_t ia = pyib_complex_index(a);
    int32_t ib = pyib_complex_index(b);
    return pyib_complex_res[ia] == pyib_complex_res[ib]
        && pyib_complex_ims[ia] == pyib_complex_ims[ib];
}

/* `repr(z)`, which is also what `str(z)` gives: the real part first, the
 * imaginary one suffixed `j`, parenthesised whenever the real part shows --
 * CPython's `repr(complex(3, 4))` is `(3+4j)`, its `repr(complex(0, 4))` is
 * `4j`. A part whose value is integral renders without the `.0` a float would
 * carry, which is why the two renderers below.
 *
 * 64 bytes covers every shape: two 24-character number renderings, the sign,
 * the `j` and the parentheses. */
double pyib_complex_str(double packed) {
    int32_t id = pyib_complex_index(packed);
    double re = pyib_complex_res[id];
    double im = pyib_complex_ims[id];
    char buffer[64];
    char *p = buffer;
    /* One part is `pyib_format_int` when it is integral (3, not 3.0) and
     * `pyib_format_number` otherwise, which is the shortest round-trip form. */
    #define PYIB_APPEND_PART(out, value)                                            \
        do {                                                                        \
            double v_ = (value);                                                    \
            if (v_ == 0.0 && signbit(v_)) {                                         \
                *out++ = '-'; *out++ = '0';                                         \
            } else if (v_ == floor(v_) && fabs(v_) < 1e18) {                        \
                out += pyib_format_int(out, v_);                                    \
            } else {                                                                \
                out += pyib_format_number(out, v_);                                 \
            }                                                                       \
        } while (0)
    if (re != 0.0 || signbit(re)) {
        /* `(3+4j)`: the real part shows, and CPython parenthesises whenever it
         * does. */
        *p++ = '(';
        PYIB_APPEND_PART(p, re);
        *p++ = (im < 0.0 || (im == 0.0 && signbit(im))) ? '-' : '+';
        PYIB_APPEND_PART(p, fabs(im));
        *p++ = 'j';
        *p++ = ')';
    } else {
        /* `0j` and `4j`: no real part, no parentheses. */
        PYIB_APPEND_PART(p, im);
        *p++ = 'j';
    }
    #undef PYIB_APPEND_PART
    *p = '\0';
    return pyib_str_new(buffer, (int32_t)(p - buffer));
}

/* ---------------------------------------------------- attribute slots */

/* Where a class instance keeps its attributes.
 *
 * This used to be a dict. Attribute names are static -- `STORE_ATTR` always
 * carries a constant name and pyib has no `setattr` -- so `assign_attribute_slots`
 * already fixed a slot per name at compile time and every access was a load at a
 * constant index. The dict's key column, hashes and probe table were therefore
 * built at every construction and then never read: `pyib_object_init_attrs`
 * wrote two keys, hashed them, and laid out a sixteen-slot index so that
 * `pyib_dict_find` -- which nothing called for an attribute -- would have found
 * them.
 *
 * What an instance actually needs is the two value columns. That is what this
 * is: six pool blocks and two hashes per construction become two blocks and
 * none, and the tables are indexed by the same id the attrs column already
 * held. Reads and writes are unchanged in shape, one indirection shorter.
 *
 * Slots are never grown. The count comes from the class and a class cannot gain
 * an attribute at run time, which is the same fact the compile-time slots rest
 * on.
 */
double **pyib_slot_values = NULL;
int32_t **pyib_slot_tags = NULL;
int32_t *pyib_slot_counts = NULL;
uint32_t *pyib_slot_gens = NULL;
int32_t pyib_next_slots_id = 0;
int32_t pyib_slots_table_capacity = 0;

/* Free rows, threaded through `pyib_slot_counts` like the two tables above --
 * but *encoded*, because a live row may legitimately hold a count of zero: a
 * class with no attributes still gets a row. `-2 - next` is negative for every
 * link including the -1 terminator, so "count is negative" means "free" with no
 * value a live row can take. */
static int32_t pyib_slots_free_head = -1;

#define slots_free_link(next) (-2 - (next))
#define slots_free_next(encoded) (-2 - (encoded))

#define PYIB_INITIAL_SLOTS_TABLE_CAPACITY 256

__attribute__((noinline)) static int32_t slots_fresh_row(void) {
    int32_t id = pyib_next_slots_id;
    if (id >= pyib_slots_table_capacity) {
        int32_t old_cap = pyib_slots_table_capacity;
        int32_t capacity =
            grown_table_capacity(old_cap, PYIB_INITIAL_SLOTS_TABLE_CAPACITY);
        pyib_vm_col_ensure((void **)&pyib_slot_values, sizeof(double *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_slot_tags, sizeof(int32_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_slot_counts, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_slot_gens, sizeof(uint32_t), old_cap, capacity);
        pyib_slots_table_capacity = capacity;
    }
    pyib_slot_gens[id] = 0;
    pyib_next_slots_id = id + 1;
    pyib_gc_add_allocation_debt(1);
    return id;
}

static int32_t slots_take_row(void) {
    int32_t id = pyib_slots_free_head;
    if (id >= 0) {
        pyib_slots_free_head = slots_free_next(pyib_slot_counts[id]);
        return id;
    }
    return slots_fresh_row();
}

/* The one block holding a row's `count` values and, after them, its tags. A
 * row with no slots has no block, and the pool takes a size of zero as nothing
 * to free. */
static size_t slots_block_bytes(int32_t count) {
    return count > 0 ? (size_t)count * (sizeof(double) + sizeof(int32_t)) : 0;
}

double pyib_slots_new(int32_t count) {
    pyib_table_lock();
    int32_t id = slots_take_row();
    double packed = pyib_id_pack(id, pyib_slot_gens[id]);

    pyib_slot_counts[id] = count;
    if (count <= 0) {
        pyib_slot_values[id] = NULL;
        pyib_slot_tags[id] = NULL;
        pyib_table_unlock();
        return packed;
    }

    /* One block, the values and then the tags, so an attribute read finds its
     * payload and its tag on the same cache line rather than on two. An object
     * graph is read node by node, so that line is usually cold. */
    double *values = pyib_pool_alloc(slots_block_bytes(count));
    pyib_slot_values[id] = values;
    int32_t *tags = (int32_t *)(values + count);
    /* Unset rather than zero: a slot exists from construction, so "has a slot"
     * is not "has a value", and reading one before `__init__` assigns it has to
     * stay the trap it was when the miss was a failed dict probe. */
    for (int32_t i = 0; i < count; i++) {
        tags[i] = PYIB_TAG_UNSET;
    }
    pyib_slot_tags[id] = tags;
    pyib_table_unlock();
    return packed;
}

void pyib_slots_release(double packed) {
    int32_t id = pyib_id_index_of(packed);
    pyib_table_lock();
    if (id < 0 || id >= pyib_next_slots_id) {
        pyib_table_unlock();
        return;
    }
    int32_t count = pyib_slot_counts[id];
    if (count < 0) {
        pyib_table_unlock();
        return;
    }
    pyib_pool_free(pyib_slot_values[id], slots_block_bytes(count));
    pyib_slot_values[id] = NULL;
    pyib_slot_tags[id] = NULL;
    pyib_slot_gens[id] = (uint32_t)((pyib_slot_gens[id] + 1) & PYIB_ID_GEN_MASK);
    pyib_slot_counts[id] = slots_free_link(pyib_slots_free_head);
    pyib_slots_free_head = id;
    pyib_table_unlock();
}

void pyib_slots_free_all(void) {
    for (int32_t id = 0; id < pyib_next_slots_id; id++) {
        /* A released row holds an encoded free-list link rather than a count,
         * and its buffers are already gone. */
        int32_t count = pyib_slot_counts[id];
        if (count < 0) {
            continue;
        }
        pyib_pool_free(pyib_slot_values[id], slots_block_bytes(count));
    }
    pyib_vm_col_release((void **)&pyib_slot_values, sizeof(double *));
    pyib_vm_col_release((void **)&pyib_slot_tags, sizeof(int32_t *));
    pyib_vm_col_release((void **)&pyib_slot_counts, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_slot_gens, sizeof(uint32_t));
    pyib_next_slots_id = 0;
    pyib_slots_table_capacity = 0;
    pyib_slots_free_head = -1;
}

/* ---------------------------------------------------------------- objects
 *
 * An instance's row: the class it belongs to, and the id of its attribute
 * storage in the slots table above.
 *
 * These two columns were the *generated module's* until now -- globals the
 * emitted code minted a row in inline and grew itself. That made this the last
 * table whose ids only ever went up: there was no runtime function to put a row
 * on a free list, and no generation column for a stale id to fail against. An
 * instance the escape analysis proved dead therefore gave back its storage and
 * kept its row, which is 12 bytes an instance on every program that builds one
 * in a loop -- measured at 12.4 B/iteration with everything else reclaimed.
 *
 * Here it is a table like the other four, and its rows come back.
 */
int32_t *pyib_object_class = NULL;
double *pyib_object_attrs = NULL;
uint32_t *pyib_object_gens = NULL;
int32_t pyib_next_object_id = 0;
int32_t pyib_object_table_capacity = 0;

/* Free rows, threaded through `pyib_object_class` and encoded the way the slots
 * table encodes its count -- because class 0 is a real class, so "negative"
 * rather than "zero" has to be what means free. `-2 - next` is negative for
 * every link including the -1 terminator. */
static int32_t pyib_objects_free_head = -1;

#define object_free_link(next) (-2 - (next))
#define object_free_next(encoded) (-2 - (encoded))

#define PYIB_INITIAL_OBJECT_TABLE_CAPACITY 256

/* Out of line for the reason `slots_fresh_row` is: a free-list path and a
 * growth path together push the caller past the inliner's threshold, and
 * `pyib_object_new` staying inlined into generated code is worth more than the
 * call this costs. See DESIGN.md#memory, *Layer 1 — id reuse*. */
__attribute__((noinline)) static int32_t object_fresh_row(void) {
    int32_t id = pyib_next_object_id;
    if (id >= pyib_object_table_capacity) {
        int32_t old_cap = pyib_object_table_capacity;
        int32_t capacity =
            grown_table_capacity(old_cap, PYIB_INITIAL_OBJECT_TABLE_CAPACITY);
        pyib_vm_col_ensure((void **)&pyib_object_class, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_object_attrs, sizeof(double), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_object_gens, sizeof(uint32_t), old_cap, capacity);
        pyib_object_table_capacity = capacity;
    }
    pyib_object_gens[id] = 0;
    pyib_next_object_id = id + 1;
    pyib_gc_add_allocation_debt(1);
    return id;
}

static int32_t object_take_row(void) {
    int32_t id = pyib_objects_free_head;
    if (id >= 0) {
        pyib_objects_free_head = object_free_next(pyib_object_class[id]);
        return id;
    }
    return object_fresh_row();
}

/* One instance: a row, and the attribute storage that goes with it.
 *
 * Both in one call because the emitter has no reason to hold them apart -- the
 * slot count is a compile-time constant of the class -- so construction is one
 * call passing two integers where it was a load, an add, a store, a growth
 * check, two column stores and a second call.
 *
 * Storage first, so that the row is taken and filled in one uninterrupted
 * stretch: `pyib_slots_new` reallocs a different table, and doing it after the
 * row was taken would leave a row briefly holding a class it does not have. */
double pyib_object_new(int32_t class_index, int32_t slot_count) {
    double attrs = pyib_slots_new(slot_count);
    pyib_table_lock();
    int32_t id = object_take_row();
    pyib_object_class[id] = class_index;
    pyib_object_attrs[id] = attrs;
    double packed = pyib_id_pack(id, pyib_object_gens[id]);
    pyib_table_unlock();
    return packed;
}

/* Free an instance: its storage, and then its row.
 *
 * The whole instance, unlike the slots-only release this replaces -- which is
 * the point of the table having moved here. */
void pyib_object_release(double packed) {
    int32_t id = (int32_t)pyib_id_index_of(packed);
    pyib_table_lock();
    if (id < 0 || id >= pyib_next_object_id || pyib_object_class[id] < 0
        || pyib_object_gens[id] != pyib_id_gen_of(packed)) {
        pyib_table_unlock();
        return;
    }
    double attrs = pyib_object_attrs[id];
    pyib_object_attrs[id] = 0;
    pyib_object_gens[id] = (uint32_t)((pyib_object_gens[id] + 1) & PYIB_ID_GEN_MASK);
    pyib_object_class[id] = object_free_link(pyib_objects_free_head);
    pyib_objects_free_head = id;
    pyib_table_unlock();
    pyib_local_forget(packed);
    pyib_slots_release(attrs);
}

void pyib_objects_free_all(void) {
    pyib_locals_free_all();
    /* The rows own nothing but their slots id, and the slots table frees its own
     * buffers in `pyib_slots_free_all`, so there is nothing to walk here. */
    pyib_vm_col_release((void **)&pyib_object_class, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_object_attrs, sizeof(double));
    pyib_vm_col_release((void **)&pyib_object_gens, sizeof(uint32_t));
    pyib_next_object_id = 0;
    pyib_object_table_capacity = 0;
    pyib_objects_free_head = -1;
}
