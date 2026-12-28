/* The small-block allocator every string buffer and list column comes from.
 *
 * It exists because measurement said the allocator *was* the cost. Once the
 * Unicode case tables and `snprintf` were off the hot path, a string
 * concatenation was ~35ns of which ~30 was the `malloc`/`free` pair, on buffers
 * averaging eight bytes. A general allocator has to be good at every size and
 * at freeing in any order. What pyib allocates is small, uniform in size, and
 * freed either by a region all at once or not at all.
 *
 * So: size classes of 16 bytes up to 256, carved from 64KB chunks by bumping a
 * pointer, with a free list per class. Anything larger goes to `malloc`, which
 * is the right answer for a block big enough that one call does not show up.
 *
 * THE CONTRACT. `pyib_pool_free` must be given the same size the block was
 * allocated with, because that is what names the class it goes back to. Every
 * caller already knows it -- a list records `capacities[id]`, and a string
 * buffer carries the size in four bytes ahead of it (see `pyib_str_alloc`).
 * That is why this takes a size rather than reading a header of its own: the
 * callers that have the number for free should not pay for one.
 *
 * WHY THE FAST PATHS ARE IN A HEADER. An allocation is a load, a branch and a
 * store; a call to another translation unit costs about as much as the work.
 * Bitcode linking would inline across the boundary, but it is optional -- when
 * no clang matching inkwell's LLVM is found the runtime links as an archive
 * instead (see build.rs), and measured against that fallback the out-of-line
 * version cost 13% of `benchmark_strings`. `static inline` here is what makes
 * the two link paths perform the same. Only the slow paths -- refilling a class
 * and growing a block -- live in pool.c.
 *
 * Chunks are never returned to the process. That matches what pyib already does
 * -- the id tables only ever grow -- and it is what makes freeing a block a push
 * onto a list rather than a decision.
 */

#ifndef PYIB_POOL_H
#define PYIB_POOL_H

#include "sync.h"

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define PYIB_POOL_GRAIN 16
#define PYIB_POOL_CLASSES 16
#define PYIB_POOL_MAX (PYIB_POOL_GRAIN * PYIB_POOL_CLASSES)
#define PYIB_POOL_CHUNK 65536

/* A free block's first bytes hold the next pointer, which is why the smallest
 * class is 16 and not 8: every block must be able to hold a link. Defined in
 * pool.c, so every translation unit shares one set of lists.
 *
 * Hidden, and it is worth the word: a plain external symbol is reached through
 * the GOT from another object, which is a load before the load, on the hottest
 * path in the runtime. Hidden visibility makes it PC-relative instead. Nothing
 * outside the runtime names it -- generated code goes through `pyib_str_alloc`. */
extern void *pyib_pool_free_lists[PYIB_POOL_CLASSES] __attribute__((visibility("hidden")));

/* The chunk being carved from. Inline for the same reason as the free lists:
 * a program compiled by the emitter never frees anything, so *every* allocation
 * it makes takes the bump path -- which makes the bump the hot path, not the
 * fallback it looks like. Moving it out of line cost 12% of `benchmark_strings`
 * on its own. */
extern char *pyib_pool_next __attribute__((visibility("hidden")));
extern size_t pyib_pool_left __attribute__((visibility("hidden")));

/* Start a new chunk and carve `size` from it. Once per 64KB, so genuinely cold. */
void *pyib_pool_new_chunk(size_t size);

/* Per-thread free-list arena slow paths, used only when pyib_multithreaded != 0. */
void *pyib_pool_alloc_mt(size_t bytes);
void pyib_pool_free_mt(void *block, size_t bytes);

/* Move a block into a bigger class, carrying `used` bytes of live prefix. */
void *pyib_pool_grow(void *block, size_t bytes, size_t used, size_t next_bytes);

/* Copy-on-grow helper safe for lock-free concurrent readers when multithreaded. */
void *pyib_pool_grow_safe(void *block, size_t bytes, size_t used, size_t next_bytes);

/* The class a request of `bytes` lands in, or -1 for "too big, use malloc". */
static inline int32_t pyib_pool_class(size_t bytes) {
    if (bytes > PYIB_POOL_MAX) {
        return -1;
    }
    if (bytes == 0) {
        bytes = 1;
    }
    return (int32_t)((bytes + PYIB_POOL_GRAIN - 1) / PYIB_POOL_GRAIN) - 1;
}

static inline void *pyib_pool_alloc(size_t bytes) {
    if (__builtin_expect(pyib_multithreaded, 0)) {
        return pyib_pool_alloc_mt(bytes);
    }
    int32_t class_index = pyib_pool_class(bytes);
    if (class_index < 0) {
        return malloc(bytes);
    }
    void *block = pyib_pool_free_lists[class_index];
    if (block != NULL) {
        memcpy(&pyib_pool_free_lists[class_index], block, sizeof(void *));
        return block;
    }
    size_t size = ((size_t)class_index + 1) * PYIB_POOL_GRAIN;
    if (size > pyib_pool_left) {
        return pyib_pool_new_chunk(size);
    }
    block = pyib_pool_next;
    pyib_pool_next += size;
    pyib_pool_left -= size;
    return block;
}

static inline void pyib_pool_free(void *block, size_t bytes) {
    if (block == NULL) {
        return;
    }
    if (__builtin_expect(pyib_multithreaded, 0)) {
        pyib_pool_free_mt(block, bytes);
        return;
    }
    int32_t class_index = pyib_pool_class(bytes);
    if (class_index < 0) {
        free(block);
        return;
    }
    memcpy(block, &pyib_pool_free_lists[class_index], sizeof(void *));
    pyib_pool_free_lists[class_index] = block;
}

#endif /* PYIB_POOL_H */
