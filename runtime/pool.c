/* The pool's state and its two cold paths. Everything on the hot path is
 * `static inline` in pool.h -- see the comment there for why, and for the size
 * contract `pyib_pool_free` depends on.
 */

#include "pool.h"

void *pyib_pool_free_lists[PYIB_POOL_CLASSES];
char *pyib_pool_next = NULL;
size_t pyib_pool_left = 0;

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
