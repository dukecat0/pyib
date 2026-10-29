/* Adapter to NumPy's unchanged alloc.c. No ndarray objects are created and no
 * _ARRAY_API provider is supplied. Unused array-dependent functions are removed
 * by the linker. Compile against the genuine NumPy core headers. */
#define PY_SSIZE_T_CLEAN
#define NPY_NO_DEPRECATED_API NPY_API_VERSION
#define _MULTIARRAYMODULE
#include <Python.h>
#include "numpy/arrayobject.h"
#include "alloc.h"
#include "multiarraymodule.h"
#include <assert.h>
#include <string.h>

npy_global_state_struct npy_global_state = {0};
static int allocations, zeroed, resizes, releases;
static int handler_context = 1729, handler_capsules_freed;
static void check_context(void *ctx) { assert(ctx == &handler_context && *(int *)ctx == 1729); }
static void *user_malloc(void *ctx, size_t size) { check_context(ctx); allocations++; return PyMem_RawMalloc(size); }
static void *user_calloc(void *ctx, size_t count, size_t size) { check_context(ctx); zeroed++; return PyMem_RawCalloc(count, size); }
static void *user_realloc(void *ctx, void *pointer, size_t size) { check_context(ctx); resizes++; return PyMem_RawRealloc(pointer, size); }
static void user_free(void *ctx, void *pointer, size_t size) { check_context(ctx); (void)size; releases++; PyMem_RawFree(pointer); }
static PyDataMem_Handler custom = {"probe_allocator", 1, {&handler_context, user_malloc, user_calloc, user_realloc, user_free}};
static void handler_destroy(PyObject *capsule) {
    check_context(PyCapsule_GetContext(capsule));
    assert(!strcmp(PyCapsule_GetName(capsule), MEM_HANDLER_CAPSULE_NAME));
    assert(PyCapsule_GetPointer(capsule, MEM_HANDLER_CAPSULE_NAME) == &custom);
    handler_capsules_freed++;
}
static int selected(PyObject *expected) {
    PyObject *handler = PyDataMem_GetHandler(); assert(handler);
    int result = handler == expected; Py_DECREF(handler); return result;
}
static PyObject *run_probe(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    allocations = zeroed = resizes = releases = 0;
    handler_capsules_freed = 0;
    assert(!PyDataMem_DefaultHandler && !current_handler);
    unsigned char *pointer = PyDataMem_NEW(32); assert(pointer);
    for (int i = 0; i < 32; i++) pointer[i] = (unsigned char)i;
    pointer = PyDataMem_RENEW(pointer, 64); assert(pointer);
    for (int i = 0; i < 32; i++) assert(pointer[i] == i);
    assert(!PyDataMem_RENEW(pointer, SIZE_MAX)); assert(pointer[17] == 17); PyDataMem_FREE(pointer);
    pointer = PyDataMem_NEW_ZEROED(4, 8); assert(pointer);
    for (int i = 0; i < 32; i++) assert(!pointer[i]); PyDataMem_FREE(pointer);
    assert(!PyDataMem_NEW_ZEROED(SIZE_MAX, 2) && !PyErr_Occurred());
    void *dims = npy_alloc_cache_dim(4); assert(dims); npy_free_cache_dim(dims, 4);
    dims = npy_alloc_cache_dim(4); assert(dims); npy_free_cache_dim(dims, 4);
    PyObject *context = PyContext_New(); assert(context && !PyContext_Enter(context));
    PyDataMem_DefaultHandler = PyCapsule_New(&default_handler, MEM_HANDLER_CAPSULE_NAME, NULL); assert(PyDataMem_DefaultHandler);
    current_handler = PyContextVar_New("current_allocator", PyDataMem_DefaultHandler); assert(current_handler);
    assert(selected(PyDataMem_DefaultHandler));
    PyObject *handler = PyCapsule_New(&custom, MEM_HANDLER_CAPSULE_NAME, NULL); assert(handler);
    assert(!PyCapsule_SetContext(handler, &handler_context) && !PyCapsule_SetDestructor(handler, handler_destroy));
    assert(PyCapsule_GetDestructor(handler) == handler_destroy);
    PyObject *old = PyDataMem_SetHandler(handler); assert(old == PyDataMem_DefaultHandler); Py_DECREF(old);
    assert(selected(handler));
    PyObject *copy = PyContext_CopyCurrent(), *empty = PyContext_New(); assert(copy && empty);
    pointer = PyDataMem_UserNEW(16, handler); assert(pointer); memcpy(pointer, "keep", 4);
    pointer = PyDataMem_UserRENEW(pointer, 32, handler); assert(pointer && !memcmp(pointer, "keep", 4));
    assert(!PyDataMem_UserRENEW(pointer, SIZE_MAX, handler)); assert(!memcmp(pointer, "keep", 4));
    PyDataMem_UserFREE(pointer, 32, handler);
    pointer = PyDataMem_UserNEW_ZEROED(2, 8, handler); assert(pointer);
    for (int i = 0; i < 16; i++) assert(!pointer[i]); PyDataMem_UserFREE(pointer, 16, handler);
    old = PyDataMem_SetHandler(NULL); assert(old == handler); Py_DECREF(old);
    assert(selected(PyDataMem_DefaultHandler));
    assert(!PyContext_Enter(copy) && selected(handler));
    assert(!PyContext_Exit(copy) && selected(PyDataMem_DefaultHandler));
    assert(!PyContext_Enter(empty) && selected(PyDataMem_DefaultHandler));
    assert(!PyContext_Exit(empty));
    PyObject *result = Py_BuildValue("(iiii)", allocations, zeroed, resizes, releases);
    Py_DECREF(copy); Py_DECREF(empty); assert(!handler_capsules_freed);
    Py_DECREF(handler); assert(handler_capsules_freed == 1);
    assert(!PyContext_Exit(context)); Py_DECREF(context);
    Py_CLEAR(current_handler); Py_CLEAR(PyDataMem_DefaultHandler);
    assert(!PyErr_Occurred()); return result;
}
static PyMethodDef methods[] = {{"run", run_probe, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef definition = {PyModuleDef_HEAD_INIT, "numpy_alloc_probe", NULL, -1, methods, NULL, NULL, NULL, NULL};
PyMODINIT_FUNC PyInit_numpy_alloc_probe(void) { return PyModule_Create(&definition); }
