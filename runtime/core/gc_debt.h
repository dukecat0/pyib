/* Shared non-collecting allocation accounting, also used by standalone arrays. */
#ifndef PYIB_GC_DEBT_H
#define PYIB_GC_DEBT_H
#include <stddef.h>
#include <stdint.h>

extern int32_t pyib_gc_allocated;

/* All debt writers saturate at the same ceiling. Only a generated safepoint
 * may collect, after spilling roots; accounting must never invoke collection. */
static inline void pyib_gc_add_allocation_debt(size_t units) {
    size_t room = (size_t)(INT32_MAX - pyib_gc_allocated);
    pyib_gc_allocated = units >= room ? INT32_MAX : pyib_gc_allocated + (int32_t)units;
}
#endif
