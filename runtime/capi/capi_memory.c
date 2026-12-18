/* Default source-API allocators. No Python exception is set on failure.
 * RAW may be called without an attached thread; MEM and OBJ require one.
 * All three use libc, but callers must pair allocations within their domain. */
#include "capi/Python.h"

void *PyMem_RawMalloc(size_t size) {
    if (size > (size_t)PY_SSIZE_T_MAX) return NULL;
    return malloc(size ? size : 1);
}
void *PyMem_RawCalloc(size_t count, size_t itemsize) {
    if (itemsize && count > (size_t)PY_SSIZE_T_MAX / itemsize) return NULL;
    if (!count || !itemsize) return calloc(1, 1);
    return calloc(count, itemsize);
}
void *PyMem_RawRealloc(void *pointer, size_t size) {
    if (size > (size_t)PY_SSIZE_T_MAX) return NULL;
    return realloc(pointer, size ? size : 1);
}
void PyMem_RawFree(void *pointer) { free(pointer); }

void *PyMem_Malloc(size_t size) { (void)PyThreadState_Get(); return PyMem_RawMalloc(size); }
void *PyMem_Calloc(size_t count, size_t size) { (void)PyThreadState_Get(); return PyMem_RawCalloc(count, size); }
void *PyMem_Realloc(void *pointer, size_t size) { (void)PyThreadState_Get(); return PyMem_RawRealloc(pointer, size); }
void PyMem_Free(void *pointer) { (void)PyThreadState_Get(); PyMem_RawFree(pointer); }
void *PyObject_Malloc(size_t size) { (void)PyThreadState_Get(); return PyMem_RawMalloc(size); }
void *PyObject_Calloc(size_t count, size_t size) { (void)PyThreadState_Get(); return PyMem_RawCalloc(count, size); }
void *PyObject_Realloc(void *pointer, size_t size) { (void)PyThreadState_Get(); return PyMem_RawRealloc(pointer, size); }
void PyObject_Free(void *pointer) { (void)PyThreadState_Get(); PyMem_RawFree(pointer); }

/* There is no trace collector or start API. Report the disabled state using
 * CPython's documented return code, without accessing objects or error state. */
int PyTraceMalloc_Track(unsigned int domain, uintptr_t pointer, size_t size) {
    (void)domain; (void)pointer; (void)size; return -2;
}
int PyTraceMalloc_Untrack(unsigned int domain, uintptr_t pointer) {
    (void)domain; (void)pointer; return -2;
}
