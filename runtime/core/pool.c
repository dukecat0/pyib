/* The pool's state and its two cold paths. Everything on the hot path is
 * `static inline` in pool.h -- see the comment there for why, and for the size
 * contract `pyib_pool_free` depends on.
 */

#include "pool.h"

#include <pthread.h>

void *pyib_pool_free_lists[PYIB_POOL_CLASSES];
char *pyib_pool_next = NULL;
size_t pyib_pool_left = 0;

/* Per-thread free-list arena used once pyib_multithreaded != 0. Uses
 * pthread_getspecific instead of _Thread_local so ORC JIT can link the runtime
 * archive without TLS relocations. */
typedef struct {
    void *free_lists[PYIB_POOL_CLASSES];
    char *next;
    size_t left;
} PyibPoolArena;

static pthread_once_t pool_tls_once = PTHREAD_ONCE_INIT;
static pthread_key_t pool_tls_key;

static void pool_tls_init(void) {
    (void)pthread_key_create(&pool_tls_key, free);
}

static PyibPoolArena *pool_thread_arena(void) {
    (void)pthread_once(&pool_tls_once, pool_tls_init);
    PyibPoolArena *arena = (PyibPoolArena *)pthread_getspecific(pool_tls_key);
    if (arena == NULL) {
        arena = (PyibPoolArena *)calloc(1, sizeof(PyibPoolArena));
        if (arena == NULL) {
            return NULL;
        }
        (void)pthread_setspecific(pool_tls_key, arena);
    }
    return arena;
}

void *pyib_pool_new_chunk(size_t size) {
    /* Whatever is left of the current chunk is abandoned rather than tracked:
     * it is under 256 bytes once per 64KB, and a remainder list would cost more
     * to maintain than it recovers. */
    char *chunk = (char *)malloc(PYIB_POOL_CHUNK);
    if (chunk == NULL) {
        /* Out of memory for a chunk, but perhaps not for one block. Falling
         * back leaves the failure where malloc puts it instead of carving from
         * a null pointer. The block is still freed by class, and the class only
         * decides which list it joins, so nothing downstream can tell the
         * difference. */
        return malloc(size);
    }
    pyib_pool_next = chunk + size;
    pyib_pool_left = PYIB_POOL_CHUNK - size;
    return chunk;
}

void *pyib_pool_alloc_mt(size_t bytes) {
    int32_t class_index = pyib_pool_class(bytes);
    if (class_index < 0) {
        return malloc(bytes);
    }
    PyibPoolArena *arena = pool_thread_arena();
    if (arena == NULL) {
        return malloc(bytes);
    }
    void *block = arena->free_lists[class_index];
    if (block != NULL) {
        memcpy(&arena->free_lists[class_index], block, sizeof(void *));
        return block;
    }
    size_t size = ((size_t)class_index + 1) * PYIB_POOL_GRAIN;
    if (size > arena->left) {
        char *chunk = (char *)malloc(PYIB_POOL_CHUNK);
        if (chunk == NULL) {
            return malloc(size);
        }
        arena->next = chunk + size;
        arena->left = PYIB_POOL_CHUNK - size;
        return chunk;
    }
    block = arena->next;
    arena->next += size;
    arena->left -= size;
    return block;
}

void pyib_pool_free_mt(void *block, size_t bytes) {
    int32_t class_index = pyib_pool_class(bytes);
    if (class_index < 0) {
        free(block);
        return;
    }
    PyibPoolArena *arena = pool_thread_arena();
    if (arena == NULL) {
        return;
    }
    memcpy(block, &arena->free_lists[class_index], sizeof(void *));
    arena->free_lists[class_index] = block;
}

void *pyib_pool_grow(void *block, size_t bytes, size_t used, size_t next_bytes) {
    /* `realloc` in the shape the pool can serve: a block moves to a bigger
     * class and the live prefix comes with it. Both sizes above the pool's
     * ceiling is the common case for a list that has grown large, and there
     * `realloc` can extend in place -- worth keeping rather than always
     * copying. */
    if (pyib_pool_class(bytes) < 0 && pyib_pool_class(next_bytes) < 0) {
        return realloc(block, next_bytes);
    }
    void *grown = pyib_pool_alloc(next_bytes);
    if (grown != NULL && block != NULL && used > 0) {
        memcpy(grown, block, used);
    }
    pyib_pool_free(block, bytes);
    return grown;
}

void *pyib_pool_grow_safe(void *block, size_t bytes, size_t used, size_t next_bytes) {
    if (__builtin_expect(!pyib_multithreaded, 1)) {
        return pyib_pool_grow(block, bytes, used, next_bytes);
    }
    void *grown = pyib_pool_alloc(next_bytes);
    if (grown != NULL && block != NULL && used > 0) {
        memcpy(grown, block, used);
    }
    pyib_defer_pool_free(block, bytes);
    return grown;
}
