#include <Python.h>
#include <assert.h>
void pyib_capi_check_format(void) {
    PyObject *source = PyUnicode_FromString("stable input"); assert(source);
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); assert(!_PyUnicodeWriter_WriteStr(&w, source));
    PyObject *buffer = w.buffer; Py_ssize_t pos = w.pos; w.min_length = PY_SSIZE_T_MAX;
    assert(_PyUnicodeWriter_Prepare(&w, 1, 0x10ffff) == -1 && PyErr_ExceptionMatches(PyExc_MemoryError)); PyErr_Clear();
    assert(w.buffer == buffer && w.pos == pos && !strcmp(PyUnicode_AsUTF8(source), "stable input"));
    _PyUnicodeWriter_Dealloc(&w); Py_DECREF(source);
    assert(!PyUnicode_FromFormat("%Q") && PyErr_ExceptionMatches(PyExc_NotImplementedError)); PyErr_Clear();
    assert(!PyUnicode_FromFormat("%U", Py_True) && PyErr_ExceptionMatches(PyExc_TypeError)); PyErr_Clear();
    assert(!PyUnicode_FromFormat("%*s", 4, "text") && PyErr_ExceptionMatches(PyExc_NotImplementedError)); PyErr_Clear();
    assert(!PyUnicode_FromFormat("%999999999999999999999999d", 1) && PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    char expected[128]; snprintf(expected, sizeof(expected), "%td %hhd %ju %.2f", (Py_ssize_t)-9, 260, UINTMAX_MAX, 1.25);
    assert(!PyErr_Format(PyExc_ValueError, "%td %hhd %ju %.2f", (Py_ssize_t)-9, 260, UINTMAX_MAX, 1.25));
    PyObject *type, *value, *tb; PyErr_Fetch(&type, &value, &tb);
    assert(type == PyExc_ValueError && !strcmp(PyUnicode_AsUTF8(value), expected));
    Py_DECREF(type); Py_DECREF(value); Py_XDECREF(tb);
    PyObject *module = PyImport_ImportModule("format_demo"); assert(module);
    PyObject *child = PyObject_GetAttrString(module, "Child"); assert(child);
    void *slot = PyType_GetSlot((PyTypeObject *)child, Py_tp_repr); assert(slot);
    assert(PyObject_SetAttrString(child, "__repr__", Py_None) == -1 && PyErr_ExceptionMatches(PyExc_NotImplementedError)); PyErr_Clear();
    assert(PyType_GetSlot((PyTypeObject *)child, Py_tp_repr) == slot);
    Py_DECREF(child); Py_DECREF(module); assert(!PyErr_Occurred());
}
