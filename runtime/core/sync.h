/* runtime/core/sync.h -- concurrency primitives and single-thread fast-path.
 *
 * When `pyib_multithreaded` is 0 (no worker thread has been spawned), every
 * container lock, table lock, and STW safepoint helper reduces to a single
 * predicted-not-taken branch with zero atomic or mutex traffic.
 *
 * Thread-local storage uses POSIX pthread_getspecific rather than _Thread_local
 * because LLVM ORC JIT's linker cannot resolve TLS relocations in the runtime
 * archive (see runtime/core/strings.c).
 */
#ifndef PYIB_SYNC_H
#define PYIB_SYNC_H

#include <stdint.h>

#define PYIB_CONTAINER_LOCK_STRIPES 64

extern int32_t pyib_multithreaded;
extern volatile int32_t pyib_gc_stop_requested;

void pyib_runtime_enable_multithreading(void);
int32_t pyib_runtime_is_multithreaded(void);

void pyib_table_lock_slow(void);
void pyib_table_unlock_slow(void);
void pyib_container_lock_slow(uint32_t id);
void pyib_container_unlock_slow(uint32_t id);

static inline void pyib_table_lock(void) {
    if (__builtin_expect(pyib_multithreaded, 0)) {
        pyib_table_lock_slow();
    }
}

static inline void pyib_table_unlock(void) {
    if (__builtin_expect(pyib_multithreaded, 0)) {
        pyib_table_unlock_slow();
    }
}

static inline void pyib_container_lock(uint32_t id) {
    if (__builtin_expect(pyib_multithreaded, 0)) {
        pyib_container_lock_slow(id);
    }
}

static inline void pyib_container_unlock(uint32_t id) {
    if (__builtin_expect(pyib_multithreaded, 0)) {
        pyib_container_unlock_slow(id);
    }
}

/* Safepoint stop-the-world GC coordinator. */
void pyib_thread_register(void);
void pyib_thread_unregister(void);
void pyib_gc_enter_blocking(void);
void pyib_gc_leave_blocking(void);
void pyib_gc_stw_poll(void);
int32_t pyib_gc_stw_begin(void);
void pyib_gc_stw_end(void);

#endif /* PYIB_SYNC_H */
