/* runtime/stdlib/thread_rt.c -- native _thread primitives and time.sleep.
 *
 * Uses POSIX pthreads, mutexes, condvars, and pthread_getspecific (no
 * _Thread_local so ORC JIT links the runtime archive cleanly). Blocking
 * waits (lock acquire, rlock acquire, time.sleep) release the runtime
 * execution guard and mark the thread blocking for STW GC before waiting.
 *
 * Lock ordering invariant: never call pyib_runtime_enter() while holding a
 * lock's internal mutex, preventing AB-BA deadlocks between Python locks and
 * the runtime execution guard.
 */
#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include "pyib_rt.h"
#include "sync.h"

#include <errno.h>
#include <math.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

typedef void (*PyibThreadDispatch)(double fn_val, int32_t fn_tag, double args_val, int32_t args_tag);

static pthread_once_t rt_once = PTHREAD_ONCE_INIT;
static pthread_key_t tid_key;
static pthread_mutex_t table_mu;
static pthread_cond_t workers_done_cv;
static int32_t live_workers = 0;
static int64_t next_tid = 2;
static PyibThreadDispatch thread_dispatch = NULL;

typedef struct {
    pthread_mutex_t mu;
    pthread_cond_t cv;
    int32_t locked;
} PyibLock;

typedef struct {
    pthread_mutex_t mu;
    pthread_cond_t cv;
    int64_t owner;
    int32_t count;
} PyibRLock;

static PyibLock **locks = NULL;
static int32_t lock_count = 0;
static int32_t lock_cap = 0;

static PyibRLock **rlocks = NULL;
static int32_t rlock_count = 0;
static int32_t rlock_cap = 0;

static void rt_checked(int code, const char *what) {
    if (code != 0) {
        fprintf(stderr, "pyib: _thread error in %s (%d)\n", what, code);
        exit(1);
    }
}

static void rt_init(void) {
    rt_checked(pthread_key_create(&tid_key, NULL), "tid_key");
    rt_checked(pthread_mutex_init(&table_mu, NULL), "table_mu");
    rt_checked(pthread_cond_init(&workers_done_cv, NULL), "workers_done_cv");
}

static int64_t self_tid(void) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    int64_t id = (int64_t)(intptr_t)pthread_getspecific(tid_key);
    if (id == 0) {
        /* Calling thread never went through worker entry -> main thread. */
        id = 1;
        rt_checked(pthread_setspecific(tid_key, (void *)(intptr_t)id), "setspecific");
    }
    return id;
}

static struct timespec deadline_from_timeout(double timeout) {
    struct timespec ts;
    clock_gettime(CLOCK_REALTIME, &ts);
    if (timeout > 0.0) {
        double whole = floor(timeout);
        double frac = timeout - whole;
        if (whole > 1e9) whole = 1e9;
        ts.tv_sec += (time_t)whole;
        long ns = (long)(frac * 1e9);
        ts.tv_nsec += ns;
        if (ts.tv_nsec >= 1000000000L) {
            ts.tv_sec += 1;
            ts.tv_nsec -= 1000000000L;
        }
    }
    return ts;
}

double pyib_thread_get_ident(void) {
    return (double)self_tid();
}

void pyib_thread_register_dispatch(void *fn) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    thread_dispatch = (PyibThreadDispatch)fn;
}

typedef struct ThreadStartArg {
    double fn_val;
    int32_t fn_tag;
    double args_val;
    int32_t args_tag;
    int64_t tid;
    struct ThreadStartArg *next;
} ThreadStartArg;

static ThreadStartArg *active_threads = NULL;

void pyib_thread_gc_roots(PyibLocalRetain retain, void *context) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu gc lock");
    for (ThreadStartArg *cur = active_threads; cur != NULL; cur = cur->next) {
        retain(context, cur->fn_val, cur->fn_tag);
        retain(context, cur->args_val, cur->args_tag);
    }
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu gc unlock");
}

static void unlink_thread_arg(ThreadStartArg *target) {
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu unlink lock");
    ThreadStartArg **pp = &active_threads;
    while (*pp != NULL && *pp != target) {
        pp = &(*pp)->next;
    }
    if (*pp == target) {
        *pp = target->next;
    }
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu unlink unlock");
}

static void *worker_entry(void *raw) {
    ThreadStartArg *arg = (ThreadStartArg *)raw;
    rt_checked(pthread_setspecific(tid_key, (void *)(intptr_t)arg->tid), "worker setspecific");
    pyib_thread_register();
    if (thread_dispatch != NULL) {
        thread_dispatch(arg->fn_val, arg->fn_tag, arg->args_val, arg->args_tag);
    }
    unlink_thread_arg(arg);
    pyib_local_thread_clear();
    pyib_thread_unregister();
    free(arg);
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu worker done lock");
    live_workers--;
    if (live_workers == 0) {
        rt_checked(pthread_cond_broadcast(&workers_done_cv), "workers_done broadcast");
    }
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu worker done unlock");
    return NULL;
}

void pyib_thread_wait_all(void) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    pyib_gc_enter_blocking();
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu wait_all lock");
    while (live_workers > 0) {
        rt_checked(pthread_cond_wait(&workers_done_cv, &table_mu), "workers_done wait");
    }
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu wait_all unlock");
    pyib_gc_leave_blocking();
}

double pyib_thread_start_new_thread(double fn_val, int32_t fn_tag, double args_val, int32_t args_tag) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    if (thread_dispatch == NULL) {
        fprintf(stderr, "pyib: _thread.start_new_thread called without registered dispatcher\n");
        exit(1);
    }
    /* Ensure main thread has a stable ident and enable multithreaded guards. */
    (void)self_tid();
    pyib_runtime_enable_multithreading();
    ThreadStartArg *arg = (ThreadStartArg *)malloc(sizeof(ThreadStartArg));
    if (arg == NULL) {
        fprintf(stderr, "pyib: out of memory spawning thread\n");
        exit(1);
    }
    arg->fn_val = fn_val;
    arg->fn_tag = fn_tag;
    arg->args_val = args_val;
    arg->args_tag = args_tag;
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu lock");
    int64_t tid = next_tid++;
    arg->tid = tid;
    arg->next = active_threads;
    active_threads = arg;
    live_workers++;
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu unlock");
    pthread_t pt;
    int err = pthread_create(&pt, NULL, worker_entry, arg);
    if (err != 0) {
        unlink_thread_arg(arg);
        rt_checked(pthread_mutex_lock(&table_mu), "table_mu err lock");
        live_workers--;
        if (live_workers == 0) {
            rt_checked(pthread_cond_broadcast(&workers_done_cv), "workers_done err broadcast");
        }
        rt_checked(pthread_mutex_unlock(&table_mu), "table_mu err unlock");
        free(arg);
        fprintf(stderr, "pyib: pthread_create failed (%d)\n", err);
        exit(1);
    }
    (void)pthread_detach(pt);
    return (double)tid;
}

void pyib_time_sleep(double seconds) {
    if (!(seconds > 0.0)) {
        return;
    }
    struct timespec req;
    struct timespec rem;
    double whole = floor(seconds);
    double frac = seconds - whole;
    req.tv_sec = (time_t)whole;
    req.tv_nsec = (long)(frac * 1e9);
    if (req.tv_nsec >= 1000000000L) {
        req.tv_sec += 1;
        req.tv_nsec -= 1000000000L;
    }
    int32_t held = pyib_runtime_begin_blocking();
    while (nanosleep(&req, &rem) == -1 && errno == EINTR) {
        req = rem;
    }
    pyib_runtime_end_blocking(held);
}

/* ---- Native Lock ---- */

double pyib_thread_lock_new(void) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    PyibLock *lk = (PyibLock *)calloc(1, sizeof(PyibLock));
    if (lk == NULL) {
        fprintf(stderr, "pyib: out of memory allocating Lock\n");
        exit(1);
    }
    rt_checked(pthread_mutex_init(&lk->mu, NULL), "lock mu");
    rt_checked(pthread_cond_init(&lk->cv, NULL), "lock cv");
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu lock");
    if (lock_count == lock_cap) {
        int32_t next_cap = lock_cap == 0 ? 16 : lock_cap * 2;
        PyibLock **next = (PyibLock **)realloc(locks, (size_t)next_cap * sizeof(PyibLock *));
        if (next == NULL) {
            fprintf(stderr, "pyib: out of memory growing Lock table\n");
            exit(1);
        }
        locks = next;
        lock_cap = next_cap;
    }
    int32_t id = lock_count++;
    locks[id] = lk;
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu unlock");
    return (double)id;
}

static PyibLock *get_lock(int32_t id) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu lock");
    PyibLock *lk = (id >= 0 && id < lock_count) ? locks[id] : NULL;
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu unlock");
    if (lk == NULL) {
        fprintf(stderr, "pyib: invalid _thread.Lock handle %d\n", id);
        exit(1);
    }
    return lk;
}

int32_t pyib_thread_lock_acquire(int32_t id, int32_t blocking, double timeout) {
    PyibLock *lk = get_lock(id);
    rt_checked(pthread_mutex_lock(&lk->mu), "lock acquire");
    if (!lk->locked) {
        lk->locked = 1;
        rt_checked(pthread_mutex_unlock(&lk->mu), "lock acquire unlock");
        return 1;
    }
    if (!blocking) {
        rt_checked(pthread_mutex_unlock(&lk->mu), "lock try unlock");
        return 0;
    }
    rt_checked(pthread_mutex_unlock(&lk->mu), "lock pre-block unlock");

    int32_t has_timeout = (timeout >= 0.0);
    struct timespec dl;
    if (has_timeout) {
        dl = deadline_from_timeout(timeout);
    }
    int32_t held = pyib_runtime_begin_blocking();
    int32_t acquired = 0;
    rt_checked(pthread_mutex_lock(&lk->mu), "lock wait lock");
    while (lk->locked) {
        if (has_timeout) {
            int rc = pthread_cond_timedwait(&lk->cv, &lk->mu, &dl);
            if (rc == ETIMEDOUT) {
                break;
            }
            if (rc != 0) {
                rt_checked(rc, "lock timedwait");
            }
        } else {
            rt_checked(pthread_cond_wait(&lk->cv, &lk->mu), "lock wait");
        }
    }
    if (!lk->locked) {
        lk->locked = 1;
        acquired = 1;
    }
    rt_checked(pthread_mutex_unlock(&lk->mu), "lock wait unlock");
    pyib_runtime_end_blocking(held);
    return acquired;
}

int32_t pyib_thread_lock_release(int32_t id) {
    PyibLock *lk = get_lock(id);
    rt_checked(pthread_mutex_lock(&lk->mu), "lock release");
    if (!lk->locked) {
        rt_checked(pthread_mutex_unlock(&lk->mu), "lock release unlock");
        return -1;
    }
    lk->locked = 0;
    rt_checked(pthread_cond_signal(&lk->cv), "lock signal");
    rt_checked(pthread_mutex_unlock(&lk->mu), "lock release unlock");
    return 0;
}

int32_t pyib_thread_lock_locked(int32_t id) {
    PyibLock *lk = get_lock(id);
    rt_checked(pthread_mutex_lock(&lk->mu), "lock locked");
    int32_t v = lk->locked;
    rt_checked(pthread_mutex_unlock(&lk->mu), "lock locked unlock");
    return v;
}

/* ---- Native RLock ---- */

double pyib_thread_rlock_new(void) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    PyibRLock *rl = (PyibRLock *)calloc(1, sizeof(PyibRLock));
    if (rl == NULL) {
        fprintf(stderr, "pyib: out of memory allocating RLock\n");
        exit(1);
    }
    rt_checked(pthread_mutex_init(&rl->mu, NULL), "rlock mu");
    rt_checked(pthread_cond_init(&rl->cv, NULL), "rlock cv");
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu lock");
    if (rlock_count == rlock_cap) {
        int32_t next_cap = rlock_cap == 0 ? 16 : rlock_cap * 2;
        PyibRLock **next = (PyibRLock **)realloc(rlocks, (size_t)next_cap * sizeof(PyibRLock *));
        if (next == NULL) {
            fprintf(stderr, "pyib: out of memory growing RLock table\n");
            exit(1);
        }
        rlocks = next;
        rlock_cap = next_cap;
    }
    int32_t id = rlock_count++;
    rlocks[id] = rl;
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu unlock");
    return (double)id;
}

static PyibRLock *get_rlock(int32_t id) {
    rt_checked(pthread_once(&rt_once, rt_init), "pthread_once");
    rt_checked(pthread_mutex_lock(&table_mu), "table_mu lock");
    PyibRLock *rl = (id >= 0 && id < rlock_count) ? rlocks[id] : NULL;
    rt_checked(pthread_mutex_unlock(&table_mu), "table_mu unlock");
    if (rl == NULL) {
        fprintf(stderr, "pyib: invalid _thread.RLock handle %d\n", id);
        exit(1);
    }
    return rl;
}

int32_t pyib_thread_rlock_acquire(int32_t id, int32_t blocking, double timeout) {
    PyibRLock *rl = get_rlock(id);
    int64_t me = self_tid();
    rt_checked(pthread_mutex_lock(&rl->mu), "rlock acquire");
    if (rl->count == 0 || rl->owner == me) {
        rl->owner = me;
        rl->count++;
        rt_checked(pthread_mutex_unlock(&rl->mu), "rlock acquire unlock");
        return 1;
    }
    if (!blocking) {
        rt_checked(pthread_mutex_unlock(&rl->mu), "rlock try unlock");
        return 0;
    }
    rt_checked(pthread_mutex_unlock(&rl->mu), "rlock pre-block unlock");

    int32_t has_timeout = (timeout >= 0.0);
    struct timespec dl;
    if (has_timeout) {
        dl = deadline_from_timeout(timeout);
    }
    int32_t held = pyib_runtime_begin_blocking();
    int32_t acquired = 0;
    rt_checked(pthread_mutex_lock(&rl->mu), "rlock wait lock");
    while (rl->count > 0 && rl->owner != me) {
        if (has_timeout) {
            int rc = pthread_cond_timedwait(&rl->cv, &rl->mu, &dl);
            if (rc == ETIMEDOUT) {
                break;
            }
            if (rc != 0) {
                rt_checked(rc, "rlock timedwait");
            }
        } else {
            rt_checked(pthread_cond_wait(&rl->cv, &rl->mu), "rlock wait");
        }
    }
    if (rl->count == 0 || rl->owner == me) {
        rl->owner = me;
        rl->count++;
        acquired = 1;
    }
    rt_checked(pthread_mutex_unlock(&rl->mu), "rlock wait unlock");
    pyib_runtime_end_blocking(held);
    return acquired;
}

int32_t pyib_thread_rlock_release(int32_t id) {
    PyibRLock *rl = get_rlock(id);
    int64_t me = self_tid();
    rt_checked(pthread_mutex_lock(&rl->mu), "rlock release");
    if (rl->count == 0 || rl->owner != me) {
        rt_checked(pthread_mutex_unlock(&rl->mu), "rlock release unlock");
        return -1;
    }
    rl->count--;
    if (rl->count == 0) {
        rl->owner = 0;
        rt_checked(pthread_cond_signal(&rl->cv), "rlock signal");
    }
    rt_checked(pthread_mutex_unlock(&rl->mu), "rlock release unlock");
    return 0;
}

int32_t pyib_thread_rlock_locked(int32_t id) {
    PyibRLock *rl = get_rlock(id);
    rt_checked(pthread_mutex_lock(&rl->mu), "rlock locked");
    int32_t v = rl->count > 0 ? 1 : 0;
    rt_checked(pthread_mutex_unlock(&rl->mu), "rlock locked unlock");
    return v;
}
