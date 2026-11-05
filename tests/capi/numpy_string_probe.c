/* Selected storage paths in unchanged NumPy static_string.c. Raw packed slots
 * contain native string data; no ndarray/dtype instance or API table is faked. */
#define PY_SSIZE_T_CLEAN
#define NPY_NO_DEPRECATED_API NPY_API_VERSION
#define _MULTIARRAYMODULE
#include <Python.h>
#include "numpy/arrayobject.h"
#include "stringdtype/static_string.h"
#include <assert.h>
#include <stddef.h>

typedef union { max_align_t alignment; unsigned char bytes[sizeof(npy_static_string)]; } Slot;
static npy_packed_static_string *packed(Slot *slot) { return (npy_packed_static_string *)slot->bytes; }
static int live;
static void *allocate(size_t size) { void *p = malloc(size); if (p) live++; return p; }
static void *resize(void *pointer, size_t size) { int fresh = pointer == NULL; void *p = realloc(pointer, size); if (p && fresh) live++; return p; }
static void release(void *pointer) { if (pointer) { live--; free(pointer); } }
static PyObject *run_probe(PyObject *self, PyObject *ignored) {
    (void)self; (void)ignored; assert(!live);
    npy_string_allocator *a = NpyString_new_allocator(allocate, release, resize);
    npy_string_allocator *b = NpyString_new_allocator(allocate, release, resize); assert(a && b);
    Slot first = {0}, second = {0};
    PyObject *out = PyList_New(0); assert(out);
    const size_t sizes[] = {0, 4, 7, 15, 16, 255, 256, 1024, 3, 300, 0};
    char data[1024]; memset(data, 'x', sizeof(data));
    for (size_t i = 0; i < sizeof(sizes) / sizeof(sizes[0]); i++) {
        size_t n = sizes[i];
        if (n == 7) memcpy(data, "a\xc3\xa9\xf0\x9f\x98\x80", 7);
        else { memset(data, 'x', sizeof(data)); if (n > 3) data[3] = '\0'; }
        assert(!NpyString_pack(a, packed(&first), data, n));
        assert(NpyString_size(packed(&first)) == n && !NpyString_isnull(packed(&first)));
        npy_static_string value = {0, NULL}; assert(!NpyString_load(a, packed(&first), &value));
        assert(value.size == n && (!n || !memcmp(value.buf, data, n)));
        assert(!NpyString_free(packed(&second), b));
        assert(!NpyString_dup(packed(&first), packed(&second), a, b));
        npy_static_string copy = {0, NULL}; assert(!NpyString_load(b, packed(&second), &copy));
        assert(copy.size == n && !NpyString_cmp(&value, &copy));
        if (n) assert(!memcmp(value.buf, copy.buf, n));
        PyObject *text = PyUnicode_FromStringAndSize(value.buf, (Py_ssize_t)n); assert(text);
        PyObject *prefix = PyUnicode_Substring(text, 0, 4); assert(prefix);
        PyObject *row = Py_BuildValue("(nnO)", (Py_ssize_t)n, PyUnicode_GetLength(text), prefix); assert(row);
        assert(!PyList_Append(out, row)); Py_DECREF(row); Py_DECREF(prefix); Py_DECREF(text);
    }
    assert(!NpyString_pack_null(a, packed(&first)) && NpyString_isnull(packed(&first)));
    npy_static_string missing = {42, "invalid"};
    assert(NpyString_load(a, packed(&first), &missing) == 1 && !missing.size && !missing.buf);
    assert(!NpyString_dup(packed(&first), packed(&second), a, b) && NpyString_isnull(packed(&second)));
    assert(!NpyString_free(packed(&first), a)); assert(!NpyString_free(packed(&second), b));
    assert(!NpyString_newemptysize(300, packed(&first), a));
    npy_static_string empty_buffer = {0, NULL}; assert(!NpyString_load(a, packed(&first), &empty_buffer) && empty_buffer.size == 300);
    memset((void *)empty_buffer.buf, 'z', 300);
    assert(!NpyString_free(packed(&first), a));
    assert(NpyString_newemptysize(SIZE_MAX, packed(&first), a) == -1 && !PyErr_Occurred());
    NpyString_free_allocator(a); NpyString_free_allocator(b); assert(!live && !PyErr_Occurred());
    return out;
}
static PyMethodDef methods[] = {{"run", run_probe, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef definition = {PyModuleDef_HEAD_INIT, .m_name="numpy_string_probe", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_numpy_string_probe(void) { return PyModule_Create(&definition); }
