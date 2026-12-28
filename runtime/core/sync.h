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

#include <stddef.h>
#include <stdint.h>

#define PYIB_CONTAINER_LOCK_STRIPES 64

extern int32_t pyib_multithreaded;
extern volatile int32_t pyib_gc_stop_requested;

void pyib_runtime_enable_multithreading(void);
int32_t pyib_runtime_is_multithreaded(void);
int32_t pyib_thread_is_main_hint(void);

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

/* Per-thread compiler execution state (zero-cost main static when single-threaded).
 * Field offsets are part of the compiler ABI (src/compiler/emit/thread_local.rs):
 *   0:  double  current_closure
 *   8:  double  gen_sent_value
 *   16: int32_t gen_done
 *   20: int32_t gen_sent_tag
 *   24: int32_t exc_type
 *   28: int32_t exc_value
 *   32: int32_t exc_current
 *   36: int32_t exc_current_value
 */
typedef struct PyibExecState {
    double current_closure;
    double gen_sent_value;
    int32_t gen_done;
    int32_t gen_sent_tag;
    int32_t exc_type;
    int32_t exc_value;
    int32_t exc_current;
    int32_t exc_current_value;
    int32_t is_heap;
    int32_t _pad;
    struct PyibExecState *next;
} PyibExecState;

extern int32_t pyib_exec_uses_tls;
extern PyibExecState pyib_exec_state_main;

void pyib_exec_set_tls_mode(void);
PyibExecState *pyib_exec_state_slow(void);
void pyib_exec_gc_roots(void (*visit_exc)(void *ctx, int32_t exc_id), void *ctx);

static inline PyibExecState *pyib_exec_state_inline(void) {
    if (__builtin_expect(!pyib_multithreaded, 1)) {
        return &pyib_exec_state_main;
    }
    return pyib_exec_state_slow();
}

/* Safepoint stop-the-world GC coordinator. */
void pyib_thread_register(void);
void pyib_thread_unregister(void);
void pyib_gc_enter_blocking(void);
void pyib_gc_leave_blocking(void);
void pyib_gc_stw_poll(void);
int32_t pyib_gc_stw_begin(void);
void pyib_gc_stw_end(void);

/* Deferred buffer retirement: when multithreaded, replaced container buffers
 * stay valid until the next STW GC cycle drains them in pyib_drain_deferred_frees(). */
void pyib_defer_pool_free(void *ptr, size_t bytes);
void pyib_drain_deferred_frees(void);

#endif /* PYIB_SYNC_H */
