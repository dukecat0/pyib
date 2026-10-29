/* CPython primitive locks are non-owner binary semaphores: a different thread
 * may release them. An ordinary pthread_mutex alone has different semantics. */
#include "capi/Python.h"
#include <pthread.h>

typedef struct { pthread_mutex_t mutex; pthread_cond_t ready; int held; } Lock;
static void misuse(void) {
    fputs("Fatal pyib C API error: invalid primitive lock operation\n", stderr); abort();
}
PyThread_type_lock PyThread_allocate_lock(void) {
    Lock *lock = calloc(1, sizeof(*lock)); if (!lock) return NULL;
    if (pthread_mutex_init(&lock->mutex, NULL)) { free(lock); return NULL; }
    if (pthread_cond_init(&lock->ready, NULL)) { pthread_mutex_destroy(&lock->mutex); free(lock); return NULL; }
    return lock;
}
void PyThread_free_lock(PyThread_type_lock pointer) {
    Lock *lock = pointer; if (!lock) return;
    /* The caller must have stopped all users before freeing a primitive lock.
     * Freeing a held lock is supported; there must be no waiting threads. */
    if (pthread_cond_destroy(&lock->ready) || pthread_mutex_destroy(&lock->mutex)) misuse();
    free(lock);
}
int PyThread_acquire_lock(PyThread_type_lock pointer, int wait) {
    Lock *lock = pointer; if (!lock) misuse();
    if (pthread_mutex_lock(&lock->mutex)) misuse();
    while (lock->held && wait) if (pthread_cond_wait(&lock->ready, &lock->mutex)) misuse();
    int acquired = !lock->held; if (acquired) lock->held = 1;
    if (pthread_mutex_unlock(&lock->mutex)) misuse();
    return acquired;
}
void PyThread_release_lock(PyThread_type_lock pointer) {
    Lock *lock = pointer; if (!lock) misuse();
    if (pthread_mutex_lock(&lock->mutex)) misuse();
    if (!lock->held) misuse();
    lock->held = 0;
    if (pthread_cond_signal(&lock->ready) || pthread_mutex_unlock(&lock->mutex)) misuse();
}
