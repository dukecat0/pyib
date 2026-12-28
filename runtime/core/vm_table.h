/* runtime/core/vm_table.h -- non-relocating chunked virtual-memory columns.
 *
 * Every runtime id table (`list`, `dict`, `range`, `slots`, `object`, `set`,
 * `string`) historically grew its outer column arrays with `realloc`, which
 * could relocate the base pointer under concurrent readers.
 *
 * On POSIX (Linux/macOS), each column reserves a fixed virtual address range
 * with `mmap(PROT_NONE | MAP_NORESERVE)` once and commits 64 KB chunks lazily
 * with `mprotect(PROT_READ | PROT_WRITE)` as logical capacity grows. Existing
 * rows NEVER move, concurrent readers holding a valid base pointer never hit a
 * freed outer array, untouched pages consume zero physical RAM, and the flat
 * `pyib_*[id]` C/LLVM ABI stays completely unchanged.
 */
#ifndef PYIB_VM_TABLE_H
#define PYIB_VM_TABLE_H

#ifndef _DEFAULT_SOURCE
#define _DEFAULT_SOURCE
#endif

#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#if defined(__unix__) || defined(__APPLE__)
#include <sys/mman.h>
#define PYIB_VM_TABLE_POSIX 1
#ifndef MAP_ANONYMOUS
#define MAP_ANONYMOUS MAP_ANON
#endif
#ifdef MAP_NORESERVE
#define PYIB_VM_MMAP_FLAGS (MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE)
#else
#define PYIB_VM_MMAP_FLAGS (MAP_PRIVATE | MAP_ANONYMOUS)
#endif
#else
#define PYIB_VM_TABLE_POSIX 0
#endif

/* 4,194,304 simultaneous live rows per table (freed rows are recycled via free
 * lists, so total allocations over a program's lifetime are unbounded). */
#define PYIB_VM_TABLE_MAX_ROWS ((size_t)(1u << 22))
#define PYIB_VM_COMMIT_CHUNK   ((size_t)65536u)

static inline size_t pyib_vm_align_up(size_t n, size_t align) {
    return (n + align - 1u) & ~(align - 1u);
}

static inline size_t pyib_vm_reserved_bytes(size_t elem_size) {
    return pyib_vm_align_up(PYIB_VM_TABLE_MAX_ROWS * elem_size, PYIB_VM_COMMIT_CHUNK);
}

static inline void pyib_vm_col_ensure(void **slot, size_t elem_size,
                                      int32_t old_capacity, int32_t new_capacity) {
    if (new_capacity <= old_capacity) {
        return;
    }
    if ((size_t)new_capacity > PYIB_VM_TABLE_MAX_ROWS) {
        fprintf(stderr, "pyib: runtime table exceeded maximum live row limit (%zu)\n",
                PYIB_VM_TABLE_MAX_ROWS);
        exit(1);
    }
#if PYIB_VM_TABLE_POSIX
    size_t reserved = pyib_vm_reserved_bytes(elem_size);
    if (*slot == NULL) {
        void *mem = mmap(NULL, reserved, PROT_NONE, PYIB_VM_MMAP_FLAGS, -1, 0);
        if (mem == MAP_FAILED) {
            fprintf(stderr, "pyib: mmap reserve failed for runtime table (%zu bytes)\n", reserved);
            exit(1);
        }
        *slot = mem;
    }
    size_t old_committed = old_capacity > 0
        ? pyib_vm_align_up((size_t)old_capacity * elem_size, PYIB_VM_COMMIT_CHUNK)
        : 0;
    size_t new_committed = pyib_vm_align_up((size_t)new_capacity * elem_size, PYIB_VM_COMMIT_CHUNK);
    if (new_committed > reserved) {
        new_committed = reserved;
    }
    if (new_committed > old_committed) {
        char *chunk = (char *)(*slot) + old_committed;
        if (mprotect(chunk, new_committed - old_committed, PROT_READ | PROT_WRITE) != 0) {
            fprintf(stderr, "pyib: mprotect commit failed for runtime table (%zu bytes)\n",
                    new_committed - old_committed);
            exit(1);
        }
    }
#else
    (void)old_capacity;
    void *grown = realloc(*slot, (size_t)new_capacity * elem_size);
    if (grown == NULL) {
        fprintf(stderr, "pyib: realloc failed for runtime table\n");
        exit(1);
    }
    *slot = grown;
#endif
}

static inline void pyib_vm_col_release(void **slot, size_t elem_size) {
    if (*slot == NULL) {
        return;
    }
#if PYIB_VM_TABLE_POSIX
    (void)munmap(*slot, pyib_vm_reserved_bytes(elem_size));
#else
    (void)elem_size;
    free(*slot);
#endif
    *slot = NULL;
}

#endif /* PYIB_VM_TABLE_H */
