/* runtime/sets.c -- Python `set`, laid out the way CPython lays one out.
 *
 * Every other container here is insertion-ordered, because CPython's is: a list
 * keeps what you appended and a dict has kept insertion order since 3.7. A set
 * has no such order to copy. What it has instead is an order that *falls out*
 * of an implementation, and `print({8, 1})` showing `{8, 1}` while
 * `print({1, 8})` also shows `{8, 1}` is something a differential test against
 * CPython sees immediately.
 *
 * So this is not "a dict without values", which is what the id tables next door
 * would have made cheap. It is CPython's `setobject.c` table: entries live *in*
 * the slots rather than in an insertion array beside them, sized from
 * PySet_MINSIZE up by powers of two, probed with the same linear-then-perturbed
 * sequence, resized on the same load factor. Iteration walks slots, so the
 * order is whatever the hashes make it -- and for the values pyib can hash
 * exactly like CPython, that is byte-for-byte the order CPython prints.
 *
 * **Which values those are is the honest limit.** `set_hash` reproduces
 * `_Py_HashDouble` for every numeric, which covers every pyib `int` and `bool`
 * (they are doubles under 2^53, where CPython's int hash is the value itself)
 * and every float besides. Anything else -- a string, a tuple, a Path -- is
 * hashed with `pyib_hash_value`, and its slot order is pyib's rather than
 * CPython's. That is not a gap that can be closed: CPython randomises string
 * hashes per process, so a string set has no stable order to match, in CPython
 * or anywhere else.
 */

#include "pyib_rt.h"

#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>

#include "pool.h"
#include "vm_table.h"
#include "pyib_id.h"

/* CPython's constants, named as CPython names them so the algorithm below can
 * be read against `Objects/setobject.c` line by line. */
#define PYIB_SET_MINSIZE 8
#define PYIB_SET_LINEAR_PROBES 9
#define PYIB_SET_PERTURB_SHIFT 5

/* A slot's tag column doubles as its state. A live slot holds the value's real
 * tag, which is never negative, so the two markers cannot collide with one.
 *
 * The dummy is what makes deletion possible without rehashing: a probe that
 * stopped at a hole would miss every entry inserted past it. */
#define PYIB_SET_EMPTY (-1)
#define PYIB_SET_DUMMY (-2)

/* Columns, one row per set id. `keys`, `tags` and `hashes` are each `mask + 1`
 * long -- the whole table, holes included -- which is what makes slot order
 * readable by walking them.
 *
 * `used` is the number of live entries and is what `len()` reports; `fill` adds
 * the dummies and is what the resize policy watches, exactly as in CPython. */
double **pyib_set_keys = NULL;
int32_t **pyib_set_tags = NULL;
static int64_t **pyib_set_hashes = NULL;
int32_t *pyib_set_masks = NULL;
int32_t *pyib_set_used = NULL;
static int32_t *pyib_set_fill = NULL;
uint32_t *pyib_set_gens = NULL;
/* Whether the row is a frozenset. A flag rather than a second tag, because
 * every set operation then works unchanged and the two questions only the type
 * answers -- printing, and hashability -- are runtime reads anyway. See
 * DESIGN.md, *frozenset*. */
static int8_t *pyib_set_frozen = NULL;

int32_t pyib_next_set_id = 0;
int32_t pyib_set_table_capacity = 0;
static int32_t pyib_set_free_head = -1;

/* ----------------------------------------------------------------- hashing */

#define PYIB_HASH_BITS 61
#define PYIB_HASH_MODULUS (((uint64_t)1 << PYIB_HASH_BITS) - 1)
#define PYIB_HASH_INF 314159

/* `_Py_HashDouble`, transcribed.
 *
 * Reproduced rather than approximated because the slot a number lands in *is*
 * its hash modulo the table size, so anything but the same function gives a
 * different print order. It is exact for integral values -- CPython's `int`
 * hash is `n mod (2^61 - 1)`, which for anything under 2^53 is `n` -- so pyib's
 * ints and bools land where CPython's do without a separate integer path. */
static int64_t hash_double_cpython(double v) {
    /* An integral value -- which every pyib `int` and `bool` is, and which is
     * what a set in a real program mostly holds -- has a closed form, and the
     * loop below is a slow way of computing it. CPython's hash of an integer is
     * `n mod (2^61 - 1)` with the sign carried out, and for an integral double
     * that is exactly what the loop arrives at.
     *
     * `2^61 - 1` is a Mersenne modulus, so the reduction is a fold rather than
     * a division: `2^61 = 1 (mod M)`, so the top bits can be added to the low
     * ones. `|n| < 2^63` makes the quotient at most 3, so one fold plus one
     * conditional subtraction is the whole reduction.
     *
     * The range test is a pair of comparisons rather than `fabs`, because that
     * is also what excludes a NaN and an infinity -- both compare false against
     * everything -- so the cast is always in range. DESIGN.md#performance finding 15. */
    if (v >= -9223372036854775808.0 && v < 9223372036854775808.0) {
        int64_t n = (int64_t)v;
        if ((double)n == v) {
            uint64_t magnitude = n < 0 ? -(uint64_t)n : (uint64_t)n;
            uint64_t x = (magnitude >> PYIB_HASH_BITS) + (magnitude & PYIB_HASH_MODULUS);
            if (x >= PYIB_HASH_MODULUS) {
                x -= PYIB_HASH_MODULUS;
            }
            int64_t hash = n < 0 ? -(int64_t)x : (int64_t)x;
            /* -1 is CPython's error sentinel, so no value may hash to it. */
            return hash == -1 ? -2 : hash;
        }
    }

    if (!isfinite(v)) {
        if (isinf(v)) {
            return v > 0 ? PYIB_HASH_INF : -PYIB_HASH_INF;
        }
        /* NaN hashes by object identity in CPython, which pyib has no equivalent
         * of. Zero is a legal hash for anything; a NaN is never equal to itself
         * so it can only ever occupy a slot, never be found in one. */
        return 0;
    }

    int exponent = 0;
    double m = frexp(v, &exponent);
    int sign = 1;
    if (m < 0) {
        sign = -1;
        m = -m;
    }

    uint64_t x = 0;
    while (m != 0.0) {
        x = ((x << 28) & PYIB_HASH_MODULUS) | (x >> (PYIB_HASH_BITS - 28));
        m *= 268435456.0; /* 2**28 */
        exponent -= 28;
        uint64_t y = (uint64_t)m;
        m -= (double)y;
        x += y;
        if (x >= PYIB_HASH_MODULUS) {
            x -= PYIB_HASH_MODULUS;
        }
    }

    int e = exponent >= 0 ? exponent % PYIB_HASH_BITS
                          : PYIB_HASH_BITS - 1 - ((-1 - exponent) % PYIB_HASH_BITS);
    x = ((x << e) & PYIB_HASH_MODULUS) | (x >> (PYIB_HASH_BITS - e));

    int64_t hash = (int64_t)x * sign;
    /* -1 is CPython's error sentinel, so no value is allowed to hash to it. */
    return hash == -1 ? -2 : hash;
}

/* A member's hash: CPython's for anything numeric, pyib's for everything else.
 *
 * The split is the whole story of this file's fidelity. Numbers are where the
 * order is reproducible and where programs that print a set literal live;
 * everything else is hashed consistently but not identically, which is enough
 * for membership and wrong only for the order it is printed in. */
static int64_t set_hash(double value, int32_t tag) {
    if (tag == PYIB_TAG_INT || tag == PYIB_TAG_FLOAT || tag == PYIB_TAG_BOOL) {
        return hash_double_cpython(value);
    }
    /* `pyib_hash_key`, not `pyib_hash_value`: it is the same answer for every
     * non-numeric tag and takes a string's cached hash without a call. */
    return (int64_t)pyib_hash_key(value, tag);
}

/* ---------------------------------------------------------------- id table */

__attribute__((noinline)) static int32_t set_fresh_row(void) {
    int32_t id = pyib_next_set_id;
    if (id >= pyib_set_table_capacity) {
        int32_t old_cap = pyib_set_table_capacity;
        int32_t capacity = old_cap == 0 ? 8 : old_cap * 2;
        pyib_vm_col_ensure((void **)&pyib_set_keys, sizeof(double *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_set_tags, sizeof(int32_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_set_hashes, sizeof(int64_t *), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_set_masks, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_set_used, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_set_fill, sizeof(int32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_set_gens, sizeof(uint32_t), old_cap, capacity);
        pyib_vm_col_ensure((void **)&pyib_set_frozen, sizeof(int8_t), old_cap, capacity);
        pyib_set_table_capacity = capacity;
    }
    pyib_set_gens[id] = 0;
    pyib_next_set_id = id + 1;
    pyib_gc_add_allocation_debt(1);
    return id;
}

/* A recycled row when one is free, a fresh one otherwise -- the arrangement the
 * list and dict tables already use, with `used` as the free-list link because it
 * is the field nothing may read while the row is dead. */
static int32_t set_take_row(void) {
    int32_t id = pyib_set_free_head;
    if (id >= 0) {
        pyib_set_free_head = pyib_set_used[id];
        return id;
    }
    return set_fresh_row();
}

/* Allocate a slot table of `slots` entries, every one empty. */
static void set_alloc_table(int32_t id, int32_t slots) {
    pyib_set_keys[id] = pyib_pool_alloc((size_t)slots * sizeof(double));
    pyib_set_tags[id] = pyib_pool_alloc((size_t)slots * sizeof(int32_t));
    pyib_set_hashes[id] = pyib_pool_alloc((size_t)slots * sizeof(int64_t));
    for (int32_t i = 0; i < slots; i++) {
        pyib_set_tags[id][i] = PYIB_SET_EMPTY;
    }
    pyib_set_masks[id] = slots - 1;
}

double pyib_set_new(void) {
    pyib_table_lock();
    int32_t id = set_take_row();
    pyib_set_used[id] = 0;
    pyib_set_fill[id] = 0;
    /* A recycled row arrives with whatever its previous occupant was. */
    pyib_set_frozen[id] = 0;
    set_alloc_table(id, PYIB_SET_MINSIZE);
    double packed = pyib_id_pack((uint32_t)id, pyib_set_gens[id]);
    pyib_table_unlock();
    return packed;
}

double pyib_frozenset_new(void) {
    double id = pyib_set_new();
    pyib_set_frozen[pyib_set_index(id)] = 1;
    return id;
}

bool pyib_set_is_frozen(double id_value) {
    return pyib_set_frozen[pyib_set_index(id_value)] != 0;
}

double pyib_frozenset_from_list(double list_value) {
    double result = pyib_set_from_list(list_value);
    pyib_set_frozen[pyib_set_index(result)] = 1;
    return result;
}

/* --------------------------------------------------------------- the table */

/* `set_insert_clean`: place an entry in a table known to contain neither a
 * match nor a dummy, which is what a resize rebuilds into. No comparisons, so
 * no `pyib_deep_equal` calls while rehashing. */
static void set_insert_clean(double *keys, int32_t *tags, int64_t *hashes, uint64_t mask,
                            double key, int32_t tag, int64_t hash) {
    uint64_t perturb = (uint64_t)hash;
    uint64_t i = (uint64_t)hash & mask;
    for (;;) {
        if (tags[i] == PYIB_SET_EMPTY) {
            keys[i] = key;
            tags[i] = tag;
            hashes[i] = hash;
            return;
        }
        if (i + PYIB_SET_LINEAR_PROBES <= mask) {
            for (uint64_t j = 1; j <= PYIB_SET_LINEAR_PROBES; j++) {
                if (tags[i + j] == PYIB_SET_EMPTY) {
                    keys[i + j] = key;
                    tags[i + j] = tag;
                    hashes[i + j] = hash;
                    return;
                }
            }
        }
        perturb >>= PYIB_SET_PERTURB_SHIFT;
        i = (i * 5 + 1 + perturb) & mask;
    }
}

/* `set_table_resize`: the smallest power of two strictly greater than `minused`,
 * never below PySet_MINSIZE, refilled by walking the old slots in order.
 *
 * Walking the old table in *slot* order rather than insertion order is not a
 * detail: it is what makes the resulting order a function of the values alone,
 * so two programs that build the same set by different routes print it the
 * same way -- as CPython does. */
static void set_resize(int32_t id, int32_t minused) {
    int32_t old_slots = pyib_set_masks[id] + 1;
    double *old_keys = pyib_set_keys[id];
    int32_t *old_tags = pyib_set_tags[id];
    int64_t *old_hashes = pyib_set_hashes[id];

    int32_t slots = PYIB_SET_MINSIZE;
    while (slots <= minused) {
        slots <<= 1;
    }

    set_alloc_table(id, slots);
    double *keys = pyib_set_keys[id];
    int32_t *tags = pyib_set_tags[id];
    int64_t *hashes = pyib_set_hashes[id];
    uint64_t mask = (uint64_t)slots - 1;

    for (int32_t i = 0; i < old_slots; i++) {
        if (old_tags[i] == PYIB_SET_EMPTY || old_tags[i] == PYIB_SET_DUMMY) {
            continue;
        }
        set_insert_clean(keys, tags, hashes, mask, old_keys[i], old_tags[i], old_hashes[i]);
    }
    /* Dummies do not survive a rebuild, so the fill comes back down to the live
     * count -- the one place `fill` and `used` are reconciled. */
    pyib_set_fill[id] = pyib_set_used[id];

    pyib_defer_pool_free(old_keys, (size_t)old_slots * sizeof(double));
    pyib_defer_pool_free(old_tags, (size_t)old_slots * sizeof(int32_t));
    pyib_defer_pool_free(old_hashes, (size_t)old_slots * sizeof(int64_t));
}

/* The slot `key` occupies, or -1. `*out_free` is left at the first dummy seen,
 * which is where an insertion should go if the search comes up empty. */
static int64_t set_lookup(int32_t id, double key, int32_t tag, int64_t hash, int64_t *out_free) {
    const double *keys = pyib_set_keys[id];
    const int32_t *tags = pyib_set_tags[id];
    const int64_t *hashes = pyib_set_hashes[id];
    uint64_t mask = (uint64_t)pyib_set_masks[id];
    uint64_t perturb = (uint64_t)hash;
    uint64_t i = (uint64_t)hash & mask;
    int64_t freeslot = -1;

    for (;;) {
        uint64_t probes = (i + PYIB_SET_LINEAR_PROBES <= mask) ? PYIB_SET_LINEAR_PROBES : 0;
        for (uint64_t j = 0; j <= probes; j++) {
            uint64_t slot = i + j;
            int32_t slot_tag = tags[slot];
            if (slot_tag == PYIB_SET_EMPTY) {
                if (out_free != NULL) {
                    *out_free = freeslot;
                }
                return -(int64_t)slot - 2; /* the empty slot, encoded */
            }
            if (slot_tag == PYIB_SET_DUMMY) {
                if (freeslot < 0) {
                    freeslot = (int64_t)slot;
                }
                continue;
            }
            /* The stored hash settles almost every mismatch without touching the
             * value, and `pyib_same_value` settles the match without a call --
             * the same trade `dict_find_hashed` makes, for the same reason. */
            if (hashes[slot] == hash
                && (pyib_same_value(keys[slot], slot_tag, key, tag)
                    || pyib_deep_equal(keys[slot], slot_tag, key, tag))) {
                if (out_free != NULL) {
                    *out_free = freeslot;
                }
                return (int64_t)slot;
            }
            if (pyib_exception_pending()) return -1;
        }
        perturb >>= PYIB_SET_PERTURB_SHIFT;
        i = (i * 5 + 1 + perturb) & mask;
    }
}

/* Whether the lookup landed on an empty slot rather than a match, and which
 * slot that was. The encoding keeps `set_lookup` to one return value: a match is
 * its slot, a miss is `-slot - 2`, and -1 is left free to mean "no dummy". */
static bool set_missed(int64_t result) { return result < -1; }
static uint64_t set_missed_slot(int64_t result) { return (uint64_t)(-result - 2); }

bool pyib_set_contains(double id_value, double key, int32_t tag) {
    int32_t id = pyib_set_index(id_value);
    int64_t hash = set_hash(key, tag);
    int64_t found = set_lookup(id, key, tag, hash, NULL);
    return !pyib_exception_pending() && !set_missed(found);
}

/* `set_add_entry`. Returns whether the value was new, which is what `.add()`
 * ignores and the set operators below use to count. */
bool pyib_set_add(double id_value, double key, int32_t tag) {
    int32_t id = pyib_set_index(id_value);
    pyib_container_lock((uint32_t)id);
    int64_t hash = set_hash(key, tag);
    int64_t freeslot = -1;
    int64_t found = set_lookup(id, key, tag, hash, &freeslot);
    if (pyib_exception_pending()) { pyib_container_unlock((uint32_t)id); return false; }
    if (!set_missed(found)) {
        pyib_container_unlock((uint32_t)id);
        return false;
    }

    /* A dummy is reused in place: it is already counted in `fill`, so only the
     * live count moves and no resize can be due. */
    if (freeslot >= 0) {
        pyib_set_keys[id][freeslot] = key;
        pyib_set_tags[id][freeslot] = tag;
        pyib_set_hashes[id][freeslot] = hash;
        pyib_set_used[id]++;
        pyib_container_unlock((uint32_t)id);
        return true;
    }

    uint64_t slot = set_missed_slot(found);
    pyib_set_keys[id][slot] = key;
    pyib_set_tags[id][slot] = tag;
    pyib_set_hashes[id][slot] = hash;
    pyib_set_used[id]++;
    pyib_set_fill[id]++;

    /* CPython's load factor exactly: grow once the table is three-fifths full,
     * to four times the live count (twice, past fifty thousand entries). The
     * numbers matter because they decide the table size, and the table size
     * decides the order. */
    if ((int64_t)pyib_set_fill[id] * 5 >= (int64_t)pyib_set_masks[id] * 3) {
        int32_t used = pyib_set_used[id];
        set_resize(id, used > 50000 ? used * 2 : used * 4);
    }
    pyib_container_unlock((uint32_t)id);
    return true;
}

/* `set_discard_entry`: the slot becomes a dummy so probes that ran past it
 * still terminate where they should. Returns whether anything was removed. */
bool pyib_set_discard(double id_value, double key, int32_t tag) {
    int32_t id = pyib_set_index(id_value);
    pyib_container_lock((uint32_t)id);
    int64_t hash = set_hash(key, tag);
    int64_t found = set_lookup(id, key, tag, hash, NULL);
    if (pyib_exception_pending()) { pyib_container_unlock((uint32_t)id); return false; }
    if (set_missed(found)) {
        pyib_container_unlock((uint32_t)id);
        return false;
    }
    pyib_set_tags[id][found] = PYIB_SET_DUMMY;
    pyib_set_used[id]--;
    pyib_container_unlock((uint32_t)id);
    return true;
}

int32_t pyib_set_length(double id_value) { return pyib_set_used[pyib_set_index(id_value)]; }

void pyib_set_clear(double id_value) {
    int32_t id = pyib_set_index(id_value);
    pyib_container_lock((uint32_t)id);
    int32_t slots = pyib_set_masks[id] + 1;
    for (int32_t i = 0; i < slots; i++) {
        pyib_set_tags[id][i] = PYIB_SET_EMPTY;
    }
    pyib_set_used[id] = 0;
    pyib_set_fill[id] = 0;
    pyib_container_unlock((uint32_t)id);
}

/* ------------------------------------------------------------- as a sequence */

/* The members in slot order, as a list.
 *
 * Iteration, `list(s)`, `sorted(s)` and printing all go through this rather than
 * through a slot cursor in generated code. One allocation per walk buys a set
 * that reuses every loop shape the list already has, and the alternative --
 * teaching codegen a second iterator protocol -- is a great deal of machinery
 * for a container whose common use is `x in s`. */
double pyib_set_to_list(double id_value) {
    int32_t id = pyib_set_index(id_value);
    int32_t slots = pyib_set_masks[id] + 1;
    double list = pyib_list_new();
    const double *keys = pyib_set_keys[id];
    const int32_t *tags = pyib_set_tags[id];
    for (int32_t i = 0; i < slots; i++) {
        if (tags[i] == PYIB_SET_EMPTY || tags[i] == PYIB_SET_DUMMY) {
            continue;
        }
        pyib_list_append(list, keys[i], tags[i]);
    }
    return list;
}

/* ------------------------------------------------------------------ operators */

/* `set_merge`: every value of one set added to another. The engine behind `|`,
 * `.update()` with a set argument, and `set(s)`.
 *
 * Not a loop of `pyib_set_add`, and the difference is the *table size*. Adding
 * one at a time grows the table when it is three-fifths full, to four times the
 * live count; CPython resizes once up front instead, to twice the combined
 * count, and only then inserts. The two arrive at different sizes for the same
 * union -- `{-3, -1, 0} | {-4, -3, -2, 8}` ends at 32 slots one way and 16 the
 * other -- and the size is what decides which slot each value lands in, which
 * is what decides the iteration order. So a union printed a correct set in an
 * order CPython does not use, on a program `tests/fuzz_programs.py` wrote.
 *
 * The two fast paths are CPython's and are not optimisations: they are where
 * the order comes from. A destination that is empty and the same size as the
 * source copies slot for slot, which is what makes `s.copy()` and `set(s)`
 * iterate exactly as `s` does; an empty destination of any size cannot hold a
 * duplicate, so every insert is the clean one a rebuild uses. */
static void set_add_all_from_set(double dst_value, double src_value) {
    int32_t dst = pyib_set_index(dst_value);
    int32_t src = pyib_set_index(src_value);
    if (dst == src) {
        /* `s |= s`. CPython returns before merging, and merging in place while
         * resizing would read a table it had already freed. */
        return;
    }
    int32_t other_used = pyib_set_used[src];
    if (((int64_t)pyib_set_fill[dst] + other_used) * 5 >= (int64_t)pyib_set_masks[dst] * 3) {
        set_resize(dst, (pyib_set_used[dst] + other_used) * 2);
    }
    int32_t src_slots = pyib_set_masks[src] + 1;

    if (pyib_set_fill[dst] == 0 && pyib_set_masks[dst] == pyib_set_masks[src] &&
        pyib_set_fill[src] == other_used) {
        for (int32_t i = 0; i < src_slots; i++) {
            int32_t tag = pyib_set_tags[src][i];
            if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
                continue;
            }
            pyib_set_keys[dst][i] = pyib_set_keys[src][i];
            pyib_set_tags[dst][i] = tag;
            pyib_set_hashes[dst][i] = pyib_set_hashes[src][i];
        }
        pyib_set_fill[dst] = pyib_set_fill[src];
        pyib_set_used[dst] = other_used;
        return;
    }

    if (pyib_set_fill[dst] == 0) {
        double *keys = pyib_set_keys[dst];
        int32_t *tags = pyib_set_tags[dst];
        int64_t *hashes = pyib_set_hashes[dst];
        uint64_t mask = (uint64_t)pyib_set_masks[dst];
        for (int32_t i = 0; i < src_slots; i++) {
            int32_t tag = pyib_set_tags[src][i];
            if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
                continue;
            }
            set_insert_clean(keys, tags, hashes, mask, pyib_set_keys[src][i], tag,
                             pyib_set_hashes[src][i]);
        }
        pyib_set_fill[dst] = other_used;
        pyib_set_used[dst] = other_used;
        return;
    }

    for (int32_t i = 0; i < src_slots; i++) {
        int32_t tag = pyib_set_tags[src][i];
        if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
            continue;
        }
        pyib_set_add(dst_value, pyib_set_keys[src][i], tag);
        if (pyib_exception_pending()) return;
    }
}

void pyib_set_update(double dst, double src) { set_add_all_from_set(dst, src); }

/* Keep the original handle and aliases. A failed callback must not clear it. */
double pyib_set_inplace(double dst, double src, int32_t tag, int32_t op) {
    if (tag != PYIB_TAG_SET) {
        fprintf(stderr, "pyib: unsupported set in-place operands\n"); exit(1);
    }
    // Immutable receivers use ordinary algebra and rebind; mutable aliases
    // retain the original row. Frozensets share the set tag and table.
    if (pyib_set_is_frozen(dst)) {
        return op == 0 ? pyib_set_union(dst, src)
            : op == 1 ? pyib_set_intersection(dst, src)
            : op == 2 ? pyib_set_difference(dst, src)
            : pyib_set_symmetric_difference(dst, src);
    }
    if (op == 0) { pyib_set_update(dst, src); return dst; }
    double result = op == 1 ? pyib_set_intersection(dst, src)
        : op == 2 ? pyib_set_difference(dst, src) : pyib_set_symmetric_difference(dst, src);
    if (!pyib_exception_pending()) {
        pyib_set_clear(dst);
        pyib_set_update(dst, result);
    }
    pyib_set_release(result);
    return dst;
}

/* The same, from a list or tuple.
 *
 * This is what a set *literal* reaches: CPython constant-folds `{1, 2, 3}` to a
 * frozenset it loads and a `SET_UPDATE`, and the bridge hands that constant over
 * as its elements in CPython's own iteration order -- which is the order they
 * have to be inserted in for the resulting table to come out the same. */
void pyib_set_update_from_list(double dst, double list_value) {
    int32_t list = pyib_list_index(list_value);
    int32_t length = pyib_list_lengths[list];
    const double *values = pyib_list_value_ptrs[list];
    const int32_t *tags = pyib_list_tag_ptrs[list];
    for (int32_t i = 0; i < length; i++) {
        pyib_set_add(dst, values[i], tags[i]);
        if (pyib_exception_pending()) return;
    }
}

/* `set(xs)` over a list or tuple: the one conversion, and the reason a set
 * literal does not need its own builder -- the emitter builds the sequence it
 * already knows how to build and hands it here. */
double pyib_set_from_list(double list_value) {
    int32_t list = pyib_list_index(list_value);
    int32_t length = pyib_list_lengths[list];
    double result = pyib_set_new();
    const double *values = pyib_list_value_ptrs[list];
    const int32_t *tags = pyib_list_tag_ptrs[list];
    for (int32_t i = 0; i < length; i++) {
        pyib_set_add(result, values[i], tags[i]);
        if (pyib_exception_pending()) return result;
    }
    return result;
}

double pyib_set_union(double a, double b) {
    double result = pyib_set_new();
    /* The result takes the *left* operand's type, as CPython's operators and
     * methods both do -- `frozenset | set` is a frozenset, `set | frozenset` a
     * set. `.copy()` is a union with an empty set, so it inherits the same
     * way. */
    pyib_set_frozen[pyib_set_index(result)] = pyib_set_is_frozen(a);
    set_add_all_from_set(result, a);
    if (pyib_exception_pending()) return result;
    set_add_all_from_set(result, b);
    return result;
}

/* A fresh set holding everything in `src`, keeping its type. `set_copy`. */
static double set_copy(double src_value) {
    double result = pyib_set_new();
    pyib_set_frozen[pyib_set_index(result)] = pyib_set_is_frozen(src_value);
    set_add_all_from_set(result, src_value);
    return result;
}

/* `&`, `-` and `^`.
 *
 * Each follows the *structure* of CPython's, not just its result. Which set is
 * walked and which is probed decides the order the answer is inserted in, and
 * that decides the order it iterates in -- so "the members of one side that are
 * in the other" is under-specified, and choosing the other side is a set that
 * prints its members in an order CPython does not use. All three shapes below
 * are ones `tests/fuzz_programs.py` produced. */
double pyib_set_intersection(double a_value, double b_value) {
    /* The *smaller* side is walked and the larger probed, which is CPython's
     * choice and is also the cheap one: a probe is O(1) and a walk is O(slots).
     * The result's type comes from the left operand whichever way the walk
     * goes, so the swap changes the order and nothing else. */
    double walked = a_value;
    double probed = b_value;
    if (pyib_set_length(b_value) < pyib_set_length(a_value)) {
        walked = b_value;
        probed = a_value;
    }
    int32_t src = pyib_set_index(walked);
    int32_t slots = pyib_set_masks[src] + 1;
    double result = pyib_set_new();
    pyib_set_frozen[pyib_set_index(result)] = pyib_set_is_frozen(a_value);
    for (int32_t i = 0; i < slots; i++) {
        int32_t tag = pyib_set_tags[src][i];
        if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
            continue;
        }
        if (pyib_set_contains(probed, pyib_set_keys[src][i], tag)) {
            pyib_set_add(result, pyib_set_keys[src][i], tag);
        }
        if (pyib_exception_pending()) return result;
    }
    return result;
}

double pyib_set_difference(double a_value, double b_value) {
    /* `set_copy_and_difference`, taken when the left side is more than four
     * times the right: copy the left -- which reproduces its table exactly --
     * and discard the right's members from it. The threshold is CPython's, and
     * `s - set()` is the shape that made it visible: the copy keeps `s`'s
     * order and the element-by-element build below does not. */
    if (pyib_set_length(a_value) > 4 * pyib_set_length(b_value)) {
        double result = set_copy(a_value);
        int32_t b = pyib_set_index(b_value);
        int32_t b_slots = pyib_set_masks[b] + 1;
        for (int32_t i = 0; i < b_slots; i++) {
            int32_t tag = pyib_set_tags[b][i];
            if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
                continue;
            }
            pyib_set_discard(result, pyib_set_keys[b][i], tag);
            if (pyib_exception_pending()) return result;
        }
        return result;
    }
    int32_t a = pyib_set_index(a_value);
    int32_t slots = pyib_set_masks[a] + 1;
    double result = pyib_set_new();
    pyib_set_frozen[pyib_set_index(result)] = pyib_set_is_frozen(a_value);
    for (int32_t i = 0; i < slots; i++) {
        int32_t tag = pyib_set_tags[a][i];
        if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
            continue;
        }
        if (!pyib_set_contains(b_value, pyib_set_keys[a][i], tag)) {
            if (pyib_exception_pending()) return result;
            pyib_set_add(result, pyib_set_keys[a][i], tag);
        }
        if (pyib_exception_pending()) return result;
    }
    return result;
}

double pyib_set_symmetric_difference(double a, double b) {
    /* CPython builds a copy of the *right* operand and toggles the left into
     * it: a member of the left already there is discarded, one that is not is
     * added. The result's type still comes from the left. Building it as two
     * differences unioned -- which is the same set -- laid it out differently,
     * because the members go in in a different order. */
    double result = set_copy(b);
    if (pyib_exception_pending()) return result;
    pyib_set_frozen[pyib_set_index(result)] = pyib_set_is_frozen(a);
    int32_t left = pyib_set_index(a);
    int32_t slots = pyib_set_masks[left] + 1;
    for (int32_t i = 0; i < slots; i++) {
        int32_t tag = pyib_set_tags[left][i];
        if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
            continue;
        }
        double key = pyib_set_keys[left][i];
        if (!pyib_set_discard(result, key, tag)) {
            if (pyib_exception_pending()) return result;
            pyib_set_add(result, key, tag);
        }
        if (pyib_exception_pending()) return result;
    }
    return result;
}

/* Whether every member of `a` is in `b`. `<=`, and half of `==`. */
bool pyib_set_issubset(double a_value, double b_value) {
    int32_t a = pyib_set_index(a_value);
    if (pyib_set_used[a] > pyib_set_length(b_value)) {
        return false;
    }
    int32_t slots = pyib_set_masks[a] + 1;
    for (int32_t i = 0; i < slots; i++) {
        int32_t tag = pyib_set_tags[a][i];
        if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
            continue;
        }
        if (!pyib_set_contains(b_value, pyib_set_keys[a][i], tag)) {
            return false;
        }
    }
    return true;
}

/* Set equality is membership both ways, never slot-by-slot: two equal sets
 * built in different orders can have different tables, which is exactly the
 * case a positional comparison would get wrong. */
bool pyib_set_equal(double a, double b) {
    if (pyib_set_length(a) != pyib_set_length(b)) {
        return false;
    }
    return pyib_set_issubset(a, b);
}

/* A frozenset's content hash, which is what makes it usable as a dict key or a
 * member of another set -- the reason the type exists. CPython's algorithm,
 * transcribed: an order-independent combination of the members' hashes, so two
 * equal frozensets built in different orders hash alike even though their
 * tables differ. The members' hashes are already stored in the table, so this
 * is one pass over them and no re-hashing -- and no recursion either, since a
 * member that is itself a frozenset was content-hashed on insertion. */
uint32_t pyib_frozenset_hash(double id_value) {
    int32_t id = pyib_set_index(id_value);
    int32_t slots = pyib_set_masks[id] + 1;
    uint64_t hash = 0;
    for (int32_t i = 0; i < slots; i++) {
        int32_t tag = pyib_set_tags[id][i];
        if (tag == PYIB_SET_EMPTY || tag == PYIB_SET_DUMMY) {
            continue;
        }
        uint64_t member = (uint64_t)pyib_set_hashes[id][i];
        hash ^= (member ^ 5983829485769677ULL) * 3343181985761437ULL;
    }
    /* -1 is CPython's error sentinel; the constant is what its own hash falls
     * back to in that case. */
    if (hash == (uint64_t)-1) {
        hash = 5983829485769677ULL;
    }
    return (uint32_t)(hash ^ (hash >> 32));
}

/* --------------------------------------------------------------- reclamation */

void pyib_set_release(double packed) {
    int32_t id = pyib_set_index(packed);
    pyib_table_lock();
    if (pyib_set_keys[id] == NULL) {
        pyib_table_unlock();
        return;
    }
    int32_t slots = pyib_set_masks[id] + 1;
    pyib_pool_free(pyib_set_keys[id], (size_t)slots * sizeof(double));
    pyib_pool_free(pyib_set_tags[id], (size_t)slots * sizeof(int32_t));
    pyib_pool_free(pyib_set_hashes[id], (size_t)slots * sizeof(int64_t));
    pyib_set_keys[id] = NULL;
    pyib_set_tags[id] = NULL;
    pyib_set_hashes[id] = NULL;
    pyib_set_masks[id] = -1;
    pyib_set_fill[id] = 0;
    /* Bumped before the index becomes reusable, so an id still holding the old
     * generation fails its check rather than reading the next occupant. */
    pyib_set_gens[id] = (pyib_set_gens[id] + 1) & (uint32_t)PYIB_ID_GEN_MASK;
    pyib_set_used[id] = pyib_set_free_head;
    pyib_set_free_head = id;
    pyib_table_unlock();
}

void pyib_set_free_all(void) {
    for (int32_t id = 0; id < pyib_next_set_id; id++) {
        if (pyib_set_keys[id] == NULL) {
            continue;
        }
        int32_t slots = pyib_set_masks[id] + 1;
        pyib_pool_free(pyib_set_keys[id], (size_t)slots * sizeof(double));
        pyib_pool_free(pyib_set_tags[id], (size_t)slots * sizeof(int32_t));
        pyib_pool_free(pyib_set_hashes[id], (size_t)slots * sizeof(int64_t));
        pyib_set_keys[id] = NULL;
        pyib_set_tags[id] = NULL;
        pyib_set_hashes[id] = NULL;
    }
    pyib_vm_col_release((void **)&pyib_set_keys, sizeof(double *));
    pyib_vm_col_release((void **)&pyib_set_tags, sizeof(int32_t *));
    pyib_vm_col_release((void **)&pyib_set_hashes, sizeof(int64_t *));
    pyib_vm_col_release((void **)&pyib_set_masks, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_set_used, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_set_fill, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_set_gens, sizeof(uint32_t));
    pyib_vm_col_release((void **)&pyib_set_frozen, sizeof(int8_t));
    pyib_next_set_id = 0;
    pyib_set_table_capacity = 0;
    pyib_set_free_head = -1;
}
