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
 * Ids are never reused, so the outer arrays only grow and `pyib_next_list_id` is
 * a watermark rather than a count of anything live. That is also what
 * `pyib_id_index` bounds-checks against.
 *
 * The growth policies below are the ones the emitter used, preserved exactly --
 * they differ between the three cases and the differences are deliberate.
 */

#include "pyib_rt.h"

#include <stdlib.h>

/* Matches INITIAL_LIST_TABLE_CAPACITY and friends in src/compiler/types.rs. */
#define PYIB_INITIAL_LIST_TABLE_CAPACITY 256
#define PYIB_INITIAL_DICT_TABLE_CAPACITY 256
#define PYIB_INITIAL_LIST_CAPACITY 8
#define PYIB_INITIAL_DICT_CAPACITY 8

double **pyib_list_value_ptrs = NULL;
int32_t **pyib_list_tag_ptrs = NULL;
int32_t *pyib_list_lengths = NULL;
int32_t *pyib_list_capacities = NULL;
int32_t pyib_next_list_id = 0;
int32_t pyib_list_table_capacity = 0;

double **pyib_dict_key_values = NULL;
int32_t **pyib_dict_key_tags = NULL;
double **pyib_dict_values = NULL;
int32_t **pyib_dict_value_tags = NULL;
int32_t *pyib_dict_lengths = NULL;
int32_t *pyib_dict_capacities = NULL;
int32_t pyib_next_dict_id = 0;
int32_t pyib_dict_table_capacity = 0;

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

int32_t pyib_list_new(void) {
    int32_t id = pyib_next_list_id;
    pyib_next_list_id = id + 1;

    if (id >= pyib_list_table_capacity) {
        int32_t capacity =
            grown_table_capacity(pyib_list_table_capacity, PYIB_INITIAL_LIST_TABLE_CAPACITY);
        pyib_list_value_ptrs = realloc(pyib_list_value_ptrs, (size_t)capacity * sizeof(double *));
        pyib_list_tag_ptrs = realloc(pyib_list_tag_ptrs, (size_t)capacity * sizeof(int32_t *));
        pyib_list_lengths = realloc(pyib_list_lengths, (size_t)capacity * sizeof(int32_t));
        pyib_list_capacities = realloc(pyib_list_capacities, (size_t)capacity * sizeof(int32_t));
        pyib_list_table_capacity = capacity;
    }

    pyib_list_lengths[id] = 0;
    pyib_list_capacities[id] = PYIB_INITIAL_LIST_CAPACITY;
    pyib_list_value_ptrs[id] = malloc(PYIB_INITIAL_LIST_CAPACITY * sizeof(double));
    pyib_list_tag_ptrs[id] = malloc(PYIB_INITIAL_LIST_CAPACITY * sizeof(int32_t));
    return id;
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
    int32_t doubled = capacity * 2;
    int32_t required = index + 1;
    int32_t next = doubled >= required ? doubled : required;
    pyib_list_value_ptrs[id] =
        realloc(pyib_list_value_ptrs[id], (size_t)next * sizeof(double));
    pyib_list_tag_ptrs[id] = realloc(pyib_list_tag_ptrs[id], (size_t)next * sizeof(int32_t));
    pyib_list_capacities[id] = next;
}

void pyib_list_append(double id_value, double value, int32_t tag) {
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];
    pyib_list_reserve(id_value, length);
    pyib_list_value_ptrs[id][length] = value;
    pyib_list_tag_ptrs[id][length] = tag;
    pyib_list_lengths[id] = length + 1;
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
    }
    return -1.0;
}

/* Open a gap at `index` and write into it.
 *
 * `index` is the caller's responsibility, as it is for `pyib_list_reserve`: the
 * emitter bounds-checks first because only it can raise the Python error with
 * the right message. Checking again here could not produce that, only a second
 * diagnostic for the same mistake. */
void pyib_list_insert_at(double id_value, int32_t index, double value, int32_t tag) {
    int32_t id = pyib_list_index(id_value);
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
    pyib_list_lengths[id] = length + 1;
}

/* Close the gap at `index`. Removing the last element shifts nothing, which is
 * what makes this `pop()` as well as `remove()`. */
void pyib_list_delete_at(double id_value, int32_t index) {
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];
    double *values = pyib_list_value_ptrs[id];
    int32_t *tags = pyib_list_tag_ptrs[id];

    for (int32_t i = index + 1; i < length; i++) {
        values[i - 1] = values[i];
        tags[i - 1] = tags[i];
    }
    pyib_list_lengths[id] = length - 1;
}

void pyib_list_free_all(void) {
    for (int32_t id = 0; id < pyib_next_list_id; id++) {
        free(pyib_list_value_ptrs[id]);
        free(pyib_list_tag_ptrs[id]);
    }
    free(pyib_list_value_ptrs);
    free(pyib_list_tag_ptrs);
    free(pyib_list_lengths);
    free(pyib_list_capacities);
    pyib_list_value_ptrs = NULL;
    pyib_list_tag_ptrs = NULL;
    pyib_list_lengths = NULL;
    pyib_list_capacities = NULL;
    pyib_next_list_id = 0;
    pyib_list_table_capacity = 0;
}

/* --------------------------------------------------------------- dicts */

int32_t pyib_dict_new(void) {
    int32_t id = pyib_next_dict_id;
    pyib_next_dict_id = id + 1;

    if (id >= pyib_dict_table_capacity) {
        int32_t capacity =
            grown_table_capacity(pyib_dict_table_capacity, PYIB_INITIAL_DICT_TABLE_CAPACITY);
        pyib_dict_key_values = realloc(pyib_dict_key_values, (size_t)capacity * sizeof(double *));
        pyib_dict_key_tags = realloc(pyib_dict_key_tags, (size_t)capacity * sizeof(int32_t *));
        pyib_dict_values = realloc(pyib_dict_values, (size_t)capacity * sizeof(double *));
        pyib_dict_value_tags = realloc(pyib_dict_value_tags, (size_t)capacity * sizeof(int32_t *));
        pyib_dict_lengths = realloc(pyib_dict_lengths, (size_t)capacity * sizeof(int32_t));
        pyib_dict_capacities = realloc(pyib_dict_capacities, (size_t)capacity * sizeof(int32_t));
        pyib_dict_table_capacity = capacity;
    }

    pyib_dict_lengths[id] = 0;
    pyib_dict_capacities[id] = PYIB_INITIAL_DICT_CAPACITY;
    pyib_dict_key_values[id] = malloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(double));
    pyib_dict_key_tags[id] = malloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(int32_t));
    pyib_dict_values[id] = malloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(double));
    pyib_dict_value_tags[id] = malloc(PYIB_INITIAL_DICT_CAPACITY * sizeof(int32_t));
    return id;
}

/* Whichever of "twice as big" and "exactly big enough" is larger, matching the
 * list above. Doubling alone was enough while a dict only ever grew one entry at
 * a time; `pyib_object_init_attrs` writes a whole attribute layout at once, and
 * a class with more attributes than the initial capacity would land past a
 * single doubling. */
void pyib_dict_reserve(double id_value, int32_t index) {
    int32_t id = pyib_dict_index(id_value);
    int32_t capacity = pyib_dict_capacities[id];
    if ((uint32_t)index < (uint32_t)capacity) {
        return;
    }
    int32_t doubled = capacity * 2;
    int32_t required = index + 1;
    int32_t next = doubled >= required ? doubled : required;
    pyib_dict_key_values[id] = realloc(pyib_dict_key_values[id], (size_t)next * sizeof(double));
    pyib_dict_key_tags[id] = realloc(pyib_dict_key_tags[id], (size_t)next * sizeof(int32_t));
    pyib_dict_values[id] = realloc(pyib_dict_values[id], (size_t)next * sizeof(double));
    pyib_dict_value_tags[id] = realloc(pyib_dict_value_tags[id], (size_t)next * sizeof(int32_t));
    pyib_dict_capacities[id] = next;
}

/* Lay out an instance's attributes.
 *
 * Attribute names are static -- `STORE_ATTR` always carries a constant name and
 * pyib has no `setattr` -- so `assign_attribute_slots` can fix a slot per name
 * at compile time. Writing the whole key column here, once per construction, is
 * what lets every later `obj.x` be a load at a constant index instead of a
 * `pyib_dict_find` scan comparing string keys with `pyib_deep_equal`.
 *
 * Values are left PYIB_TAG_UNSET rather than zero: a slot now exists from
 * construction, so "has a slot" no longer means "has a value", and reading one
 * before `__init__` assigns it has to stay the trap it was when it was a failed
 * probe. */
void pyib_object_init_attrs(double id_value, const int32_t *name_ids, int32_t count) {
    if (count <= 0) {
        return;
    }
    int32_t id = pyib_dict_index(id_value);
    /* Before the buffers are read: this can realloc them. */
    pyib_dict_reserve(id_value, count - 1);
    double *keys = pyib_dict_key_values[id];
    int32_t *key_tags = pyib_dict_key_tags[id];
    int32_t *value_tags = pyib_dict_value_tags[id];
    for (int32_t i = 0; i < count; i++) {
        keys[i] = (double)name_ids[i];
        key_tags[i] = PYIB_TAG_STRING;
        value_tags[i] = PYIB_TAG_UNSET;
    }
    pyib_dict_lengths[id] = count;
}

/* Index of `key` in the dict, or -1.
 *
 * -1 is the not-found sentinel the emitter already used, spelled `u32::MAX`
 * there -- the same 32 bits either way, so the comparison at the call site is
 * unchanged.
 *
 * First match wins. Keys are unique, so that only matters for the moment inside
 * `pyib_dict_store` when a key is being replaced. Probing through
 * `pyib_deep_equal` is what makes a tuple key match by content. */
int32_t pyib_dict_find(double id_value, double key, int32_t key_tag) {
    int32_t id = pyib_dict_index(id_value);
    int32_t length = pyib_dict_lengths[id];
    const double *keys = pyib_dict_key_values[id];
    const int32_t *key_tags = pyib_dict_key_tags[id];
    for (int32_t i = 0; i < length; i++) {
        if (pyib_deep_equal(keys[i], key_tags[i], key, key_tag)) {
            return i;
        }
    }
    return -1;
}

void pyib_dict_free_all(void) {
    for (int32_t id = 0; id < pyib_next_dict_id; id++) {
        free(pyib_dict_key_values[id]);
        free(pyib_dict_key_tags[id]);
        free(pyib_dict_values[id]);
        free(pyib_dict_value_tags[id]);
    }
    free(pyib_dict_key_values);
    free(pyib_dict_key_tags);
    free(pyib_dict_values);
    free(pyib_dict_value_tags);
    free(pyib_dict_lengths);
    free(pyib_dict_capacities);
    pyib_dict_key_values = NULL;
    pyib_dict_key_tags = NULL;
    pyib_dict_values = NULL;
    pyib_dict_value_tags = NULL;
    pyib_dict_lengths = NULL;
    pyib_dict_capacities = NULL;
    pyib_next_dict_id = 0;
    pyib_dict_table_capacity = 0;
}
