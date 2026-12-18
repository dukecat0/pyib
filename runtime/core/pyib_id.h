/* runtime/pyib_id.h -- the id encoding, in one place.
 *
 * A value's payload for any table-backed type is a double holding an exact
 * integer: low 32 bits are the table index, the next 21 are a generation
 * counter. Both fit under 2^53, so the double is exact and no NaN box is
 * involved -- numbers are untouched.
 *
 * This is the encoding the runtime is moving to. The layout it replaces packs a
 * 24-bit index and a 7-bit generation into an int32_t so a packed id keeps
 * fitting the three columns the generated module stores one in whole -- the
 * exception table's `messages` and `args`, and the object table's `attrs`. That
 * bought a ceiling of 16,777,216 live rows per table and a generation wrap
 * after 127 reuses of one row. 32 bits of index under 21 of generation removes
 * both ceilings at once, and costs nothing in payload terms because the whole
 * thing still sits under 2^53.
 *
 * The generation is what a stale id trips over. A recycled row keeps its index
 * but moves to a new generation, so an id issued against the previous occupant
 * no longer matches: `pyib_id_index_checked` compares the id's generation
 * against the row's and traps on a mismatch. The generation is 21 bits, so it
 * wraps after 2^21 reuses of one row, and a stale id from 2^21 occupants ago
 * would coincidentally match the row again. Use-after-free is therefore caught
 * with probability 1 - 2^-21 rather than always, and that is the accepted
 * trade: 21 bits is what fits under 2^53 beside the 32-bit index, and a full
 * wrap on a single row is beyond any program this compiler is aimed at. The
 * string table bumps its generation now (Task 3); the list, dict and slot
 * tables follow.
 */

#ifndef PYIB_ID_H
#define PYIB_ID_H

#include <stdint.h>

#define PYIB_ID_INDEX_BITS 32
#define PYIB_ID_GEN_BITS   21
#define PYIB_ID_INDEX_MASK ((uint64_t)0xFFFFFFFFu)
#define PYIB_ID_GEN_MASK   (((uint64_t)1 << PYIB_ID_GEN_BITS) - 1)

static inline uint32_t pyib_id_index_of(double id) {
    return (uint32_t)((uint64_t)id & PYIB_ID_INDEX_MASK);
}

static inline uint32_t pyib_id_gen_of(double id) {
    return (uint32_t)(((uint64_t)id >> PYIB_ID_INDEX_BITS) & PYIB_ID_GEN_MASK);
}

static inline double pyib_id_pack(uint32_t index, uint32_t generation) {
    return (double)((uint64_t)index
                    | ((uint64_t)(generation & PYIB_ID_GEN_MASK) << PYIB_ID_INDEX_BITS));
}

/* Per-table generation columns, parallel to the existing id columns.
 * Zero-initialised; `pyib_str_release` bumps the string column when it recycles
 * a row (Task 3), and the list, dict and slot columns follow in Task 4. */
extern uint32_t *pyib_string_gens;
extern uint32_t *pyib_list_gens;
extern uint32_t *pyib_dict_gens;
extern uint32_t *pyib_slot_gens;
extern uint32_t *pyib_object_gens;

#endif /* PYIB_ID_H */
