/* runtime/core/sync.c -- thin striped container locks and STW GC coordinator. */
#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include "sync.h"

#include <pthread.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

_Static_assert(offsetof(PyibExecState, current_closure) == 0, "current_closure offset");
_Static_assert(offsetof(PyibExecState, gen_sent_value) == 8, "gen_sent_value offset");
_Static_assert(offsetof(PyibExecState, gen_done) == 16, "gen_done offset");
_Static_assert(offsetof(PyibExecState, gen_sent_tag) == 20, "gen_sent_tag offset");
_Static_assert(offsetof(PyibExecState, exc_type) == 24, "exc_type offset");
_Static_assert(offsetof(PyibExecState, exc_value) == 28, "exc_value offset");
_Static_assert(offsetof(PyibExecState, exc_current) == 32, "exc_current offset");
_Static_assert(offsetof(PyibExecState, exc_current_value) == 36, "exc_current_value offset");

int32_t pyib_multithreaded = 0;
int32_t pyib_exec_uses_tls = 0;
volatile int32_t pyib_gc_stop_requested = 0;
PyibExecState pyib_exec_state_main = {0};

static pthread_once_t sync_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t table_mutex;
static pthread_mutex_t container_mutexes[PYIB_CONTAINER_LOCK_STRIPES];

/* STW coordinator state. Protected by stw_mutex. */
static pthread_mutex_t stw_mutex;
static pthread_cond_t stw_all_parked;
static pthread_cond_t stw_resume;
static pthread_key_t thread_state_key;

typedef struct {
    int32_t registered;
    int32_t blocking;
    int32_t parked;
} PyibThreadState;

static int32_t stw_total_threads = 0;
static int32_t stw_active_threads = 0;
static int32_t stw_parked_threads = 0;
static int32_t stw_collecting = 0;
static uint64_t stw_epoch = 0;

static void sync_checked(int code, const char *what) {
    if (code != 0) {
        fprintf(stderr, "pyib: sync error in %s (%d)\n", what, code);
        exit(1);
    }
}

static void sync_init(void) {
    pthread_mutexattr_t rec_attr;
    sync_checked(pthread_mutexattr_init(&rec_attr), "mutexattr_init");
    sync_checked(pthread_mutexattr_settype(&rec_attr, PTHREAD_MUTEX_RECURSIVE), "mutexattr_settype");
    sync_checked(pthread_mutex_init(&table_mutex, &rec_attr), "table_mutex init");
    for (int i = 0; i < PYIB_CONTAINER_LOCK_STRIPES; i++) {
        sync_checked(pthread_mutex_init(&container_mutexes[i], &rec_attr), "container_mutex init");
    }
    sync_checked(pthread_mutexattr_destroy(&rec_attr), "mutexattr_destroy");
    sync_checked(pthread_mutex_init(&stw_mutex, NULL), "stw_mutex init");
    sync_checked(pthread_cond_init(&stw_all_parked, NULL), "stw_all_parked init");
    sync_checked(pthread_cond_init(&stw_resume, NULL), "stw_resume init");
    sync_checked(pthread_key_create(&thread_state_key, free), "thread_state_key create");
}

static PyibThreadState *get_thread_state(void) {
    sync_checked(pthread_once(&sync_once, sync_init), "pthread_once");
    PyibThreadState *st = (PyibThreadState *)pthread_getspecific(thread_state_key);
    if (st == NULL) {
        st = (PyibThreadState *)calloc(1, sizeof(PyibThreadState));
        if (st == NULL) {
            fprintf(stderr, "pyib: out of memory allocating thread state\n");
            exit(1);
        }
        sync_checked(pthread_setspecific(thread_state_key, st), "pthread_setspecific");
    }
    return st;
}

static pthread_t main_pthread;
static int32_t main_pthread_set = 0;

void pyib_runtime_enable_multithreading(void) {
    sync_checked(pthread_once(&sync_once, sync_init), "pthread_once");
    if (!__atomic_load_n(&main_pthread_set, __ATOMIC_ACQUIRE)) {
        main_pthread = pthread_self();
        __atomic_store_n(&main_pthread_set, 1, __ATOMIC_RELEASE);
    }
    pyib_thread_register();
    __atomic_store_n(&pyib_multithreaded, 1, __ATOMIC_RELEASE);
}

int32_t pyib_thread_is_main_hint(void) {
    if (!__atomic_load_n(&main_pthread_set, __ATOMIC_ACQUIRE)) {
        return 1;
    }
    return pthread_equal(pthread_self(), main_pthread) ? 1 : 0;
}

int32_t pyib_runtime_is_multithreaded(void) {
    return __atomic_load_n(&pyib_multithreaded, __ATOMIC_ACQUIRE);
}

void pyib_table_lock_slow(void) {
    sync_checked(pthread_once(&sync_once, sync_init), "pthread_once");
    sync_checked(pthread_mutex_lock(&table_mutex), "table_lock");
}

void pyib_table_unlock_slow(void) {
    sync_checked(pthread_mutex_unlock(&table_mutex), "table_unlock");
}

void pyib_container_lock_slow(uint32_t id) {
    sync_checked(pthread_once(&sync_once, sync_init), "pthread_once");
    sync_checked(pthread_mutex_lock(&container_mutexes[id & (PYIB_CONTAINER_LOCK_STRIPES - 1)]), "container_lock");
}

void pyib_container_unlock_slow(uint32_t id) {
    sync_checked(pthread_mutex_unlock(&container_mutexes[id & (PYIB_CONTAINER_LOCK_STRIPES - 1)]), "container_unlock");
}

void pyib_thread_register(void) {
    PyibThreadState *st = get_thread_state();
    if (st->registered) {
        return;
    }
    sync_checked(pthread_mutex_lock(&stw_mutex), "stw lock");
    while (stw_collecting) {
        sync_checked(pthread_cond_wait(&stw_resume, &stw_mutex), "stw wait");
    }
    st->registered = 1;
    st->blocking = 0;
    st->parked = 0;
    stw_total_threads++;
    stw_active_threads++;
    sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
}

void pyib_thread_unregister(void) {
    sync_checked(pthread_once(&sync_once, sync_init), "pthread_once");
    PyibThreadState *st = (PyibThreadState *)pthread_getspecific(thread_state_key);
    if (st == NULL || !st->registered) {
        return;
    }
    sync_checked(pthread_mutex_lock(&stw_mutex), "stw lock");
    st->registered = 0;
    stw_total_threads--;
    if (!st->blocking) {
        stw_active_threads--;
        if (st->parked) {
            st->parked = 0;
            stw_parked_threads--;
        }
        if (stw_collecting && stw_parked_threads >= stw_active_threads - 1) {
            sync_checked(pthread_cond_signal(&stw_all_parked), "stw signal");
        }
    }
    st->blocking = 0;
    sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
}

void pyib_gc_enter_blocking(void) {
    if (!__atomic_load_n(&pyib_multithreaded, __ATOMIC_ACQUIRE)) {
        return;
    }
    PyibThreadState *st = get_thread_state();
    if (!st->registered || st->blocking) {
        return;
    }
    sync_checked(pthread_mutex_lock(&stw_mutex), "stw lock");
    st->blocking = 1;
    stw_active_threads--;
    if (stw_collecting && stw_parked_threads >= stw_active_threads - 1) {
        sync_checked(pthread_cond_signal(&stw_all_parked), "stw signal");
    }
    sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
}

void pyib_gc_leave_blocking(void) {
    if (!__atomic_load_n(&pyib_multithreaded, __ATOMIC_ACQUIRE)) {
        return;
    }
    PyibThreadState *st = get_thread_state();
    if (!st->registered || !st->blocking) {
        return;
    }
    sync_checked(pthread_mutex_lock(&stw_mutex), "stw lock");
    while (stw_collecting) {
        sync_checked(pthread_cond_wait(&stw_resume, &stw_mutex), "stw wait");
    }
    st->blocking = 0;
    stw_active_threads++;
    sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
}

void pyib_gc_stw_poll(void) {
    if (!__atomic_load_n(&pyib_gc_stop_requested, __ATOMIC_ACQUIRE)) {
        return;
    }
    PyibThreadState *st = get_thread_state();
    if (!st->registered) {
        return;
    }
    sync_checked(pthread_mutex_lock(&stw_mutex), "stw lock");
    if (stw_collecting) {
        st->parked = 1;
        stw_parked_threads++;
        if (stw_parked_threads >= stw_active_threads - 1) {
            sync_checked(pthread_cond_signal(&stw_all_parked), "stw signal");
        }
        uint64_t seen = stw_epoch;
        while (stw_collecting && stw_epoch == seen) {
            sync_checked(pthread_cond_wait(&stw_resume, &stw_mutex), "stw wait");
        }
        st->parked = 0;
        stw_parked_threads--;
    }
    sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
}

int32_t pyib_gc_stw_begin(void) {
    PyibThreadState *st = get_thread_state();
    if (!st->registered) {
        pyib_thread_register();
    }
    sync_checked(pthread_mutex_lock(&stw_mutex), "stw lock");
    if (stw_collecting) {
        /* Another thread already won collection; park and let it finish. */
        st->parked = 1;
        stw_parked_threads++;
        if (stw_parked_threads >= stw_active_threads - 1) {
            sync_checked(pthread_cond_signal(&stw_all_parked), "stw signal");
        }
        uint64_t seen = stw_epoch;
        while (stw_collecting && stw_epoch == seen) {
            sync_checked(pthread_cond_wait(&stw_resume, &stw_mutex), "stw wait");
        }
        st->parked = 0;
        stw_parked_threads--;
        sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
        return 0;
    }
    stw_collecting = 1;
    __atomic_store_n(&pyib_gc_stop_requested, 1, __ATOMIC_RELEASE);
    while (stw_parked_threads < stw_active_threads - 1) {
        sync_checked(pthread_cond_wait(&stw_all_parked, &stw_mutex), "stw wait all");
    }
    sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
    return 1;
}

void pyib_gc_stw_end(void) {
    sync_checked(pthread_mutex_lock(&stw_mutex), "stw lock");
    __atomic_store_n(&pyib_gc_stop_requested, 0, __ATOMIC_RELEASE);
    stw_collecting = 0;
    stw_epoch++;
    sync_checked(pthread_cond_broadcast(&stw_resume), "stw broadcast");
    sync_checked(pthread_mutex_unlock(&stw_mutex), "stw unlock");
}

/* ---- Per-thread compiler execution state ---- */

static pthread_once_t exec_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t exec_list_mutex;
static pthread_key_t exec_state_key;
static PyibExecState *exec_state_head = &pyib_exec_state_main;

static void exec_state_destroy(void *raw) {
    PyibExecState *es = (PyibExecState *)raw;
    if (es == NULL || !es->is_heap) {
        return;
    }
    sync_checked(pthread_mutex_lock(&exec_list_mutex), "exec_list unlink lock");
    PyibExecState **pp = &exec_state_head;
    while (*pp != NULL && *pp != es) {
        pp = &(*pp)->next;
    }
    if (*pp == es) {
        *pp = es->next;
    }
    sync_checked(pthread_mutex_unlock(&exec_list_mutex), "exec_list unlink unlock");
    free(es);
}

static void exec_tls_init(void) {
    sync_checked(pthread_mutex_init(&exec_list_mutex, NULL), "exec_list_mutex init");
    sync_checked(pthread_key_create(&exec_state_key, exec_state_destroy), "exec_state_key create");
}

void pyib_exec_set_tls_mode(void) {
    sync_checked(pthread_once(&exec_once, exec_tls_init), "exec_once");
    /* Bind calling (main) thread to the static main struct so state written
     * before spawning any worker is preserved seamlessly. */
    if (pthread_getspecific(exec_state_key) == NULL) {
        sync_checked(pthread_setspecific(exec_state_key, &pyib_exec_state_main), "exec main tls");
    }
    __atomic_store_n(&pyib_exec_uses_tls, 1, __ATOMIC_RELEASE);
}

PyibExecState *pyib_exec_state_slow(void) {
    sync_checked(pthread_once(&exec_once, exec_tls_init), "exec_once");
    PyibExecState *es = (PyibExecState *)pthread_getspecific(exec_state_key);
    if (es != NULL) {
        return es;
    }
    es = (PyibExecState *)calloc(1, sizeof(PyibExecState));
    if (es == NULL) {
        fprintf(stderr, "pyib: out of memory allocating exec state\n");
        exit(1);
    }
    es->is_heap = 1;
    sync_checked(pthread_mutex_lock(&exec_list_mutex), "exec_list link lock");
    es->next = exec_state_head;
    exec_state_head = es;
    sync_checked(pthread_mutex_unlock(&exec_list_mutex), "exec_list link unlock");
    sync_checked(pthread_setspecific(exec_state_key, es), "exec_state setspecific");
    return es;
}

PyibExecState *pyib_exec_state(void) {
    return pyib_exec_state_inline();
}

void pyib_exec_gc_roots(void (*visit_exc)(void *ctx, int32_t exc_id), void *ctx) {
    if (!__atomic_load_n(&pyib_exec_uses_tls, __ATOMIC_ACQUIRE)) {
        return;
    }
    sync_checked(pthread_once(&exec_once, exec_tls_init), "exec_once");
    sync_checked(pthread_mutex_lock(&exec_list_mutex), "exec_list gc lock");
    for (PyibExecState *cur = exec_state_head; cur != NULL; cur = cur->next) {
        if (cur->exc_value > 0) {
            visit_exc(ctx, cur->exc_value);
        }
        if (cur->exc_current_value > 0) {
            visit_exc(ctx, cur->exc_current_value);
        }
    }
    sync_checked(pthread_mutex_unlock(&exec_list_mutex), "exec_list gc unlock");
}

/* ---- Deferred pool retirement (freed at end of STW GC) ---- */

extern void pyib_pool_free_mt(void *block, size_t bytes);

typedef struct PyibDeferredFree {
    void *ptr;
    size_t bytes;
    struct PyibDeferredFree *next;
} PyibDeferredFree;

static pthread_once_t defer_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t defer_mutex;
static PyibDeferredFree *defer_head = NULL;

static void defer_init(void) {
    sync_checked(pthread_mutex_init(&defer_mutex, NULL), "defer_mutex init");
}

void pyib_defer_pool_free(void *ptr, size_t bytes) {
    if (ptr == NULL) {
        return;
    }
    if (!__atomic_load_n(&pyib_multithreaded, __ATOMIC_ACQUIRE)) {
        pyib_pool_free_mt(ptr, bytes);
        return;
    }
    PyibDeferredFree *node = (PyibDeferredFree *)malloc(sizeof(PyibDeferredFree));
    if (node == NULL) {
        /* Leak rather than free under a concurrent reader. */
        return;
    }
    node->ptr = ptr;
    node->bytes = bytes;
    sync_checked(pthread_once(&defer_once, defer_init), "defer_once");
    sync_checked(pthread_mutex_lock(&defer_mutex), "defer_lock");
    node->next = defer_head;
    defer_head = node;
    sync_checked(pthread_mutex_unlock(&defer_mutex), "defer_unlock");
}

/* Must only be called during STW GC when no other active thread can hold a
 * pointer to a retired container buffer. */
void pyib_drain_deferred_frees(void) {
    if (!__atomic_load_n(&pyib_multithreaded, __ATOMIC_ACQUIRE)) {
        return;
    }
    sync_checked(pthread_once(&defer_once, defer_init), "defer_once");
    sync_checked(pthread_mutex_lock(&defer_mutex), "defer_drain_lock");
    PyibDeferredFree *list = defer_head;
    defer_head = NULL;
    sync_checked(pthread_mutex_unlock(&defer_mutex), "defer_drain_unlock");
    while (list != NULL) {
        PyibDeferredFree *next = list->next;
        pyib_pool_free_mt(list->ptr, list->bytes);
        free(list);
        list = next;
    }
}
