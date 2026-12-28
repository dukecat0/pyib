/* Shared non-collecting allocation accounting, also used by standalone arrays. */
#ifndef PYIB_GC_DEBT_H
#define PYIB_GC_DEBT_H
#include "sync.h"
#include <stddef.h>
#include <stdint.h>

extern int32_t pyib_gc_allocated;

/* All debt writers saturate at the same ceiling. Only a generated safepoint
 * may collect, after spilling roots; accounting must never invoke collection. */
static inline void pyib_gc_add_allocation_debt(size_t units) {
    if (__builtin_expect(pyib_multithreaded, 0)) {
        int32_t cur = __atomic_load_n(&pyib_gc_allocated, __ATOMIC_RELAXED);
        for (;;) {
            size_t room = (size_t)(INT32_MAX - cur);
            int32_t next = units >= room ? INT32_MAX : cur + (int32_t)units;
            if (__atomic_compare_exchange_n(
                    &pyib_gc_allocated, &cur, next, 1, __ATOMIC_RELAXED, __ATOMIC_RELAXED)) {
                return;
            }
        }
    }
    size_t room = (size_t)(INT32_MAX - pyib_gc_allocated);
    pyib_gc_allocated = units >= room ? INT32_MAX : pyib_gc_allocated + (int32_t)units;
}
#endif
