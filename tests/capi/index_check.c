#include <Python.h>
#include <assert.h>
#include <stdio.h>
static PyObject *index_value(PyObject *object) { (void)object; return PyLong_FromLong(17); }
static PyObject *binary_value(PyObject *a, PyObject *b) { (void)a; (void)b; return PyLong_FromLong(1); }
int main(void) {
    PyNumberMethods number = {0}; number.nb_index = index_value;
    PyTypeObject type = {PyVarObject_HEAD_INIT(NULL, 0) .tp_name = "native.Index", .tp_basicsize = sizeof(PyObject), .tp_as_number = &number};
    assert(!PyType_Ready(&type)); number.nb_index = NULL;
    PyObject *object = PyObject_CallNoArgs((PyObject *)&type); assert(object && PyIndex_Check(object));
    PyObject *value = PyNumber_Index(object); assert(value && PyLong_AsLong(value) == 17); Py_DECREF(value); Py_DECREF(object);
    PyNumberMethods unsupported = {0}; unsupported.nb_add = binary_value;
    PyTypeObject invalid = {PyVarObject_HEAD_INIT(NULL, 0) .tp_name = "native.Unsupported", .tp_basicsize = sizeof(PyObject), .tp_as_number = &unsupported};
    assert(PyType_Ready(&invalid) == -1 && !invalid._pyib_state && !(invalid.tp_flags & Py_TPFLAGS_READY));
    assert(PyErr_ExceptionMatches(PyExc_NotImplementedError)); PyErr_Clear();
    PyObject *big = PyLong_FromUnsignedLongLong(ULLONG_MAX); assert(big);
    PyErr_SetString(PyExc_ValueError, "existing overflow error"); int overflow = 9;
    assert(PyLong_AsLongLongAndOverflow(big, &overflow) == -1 && overflow == 1);
    assert(PyErr_ExceptionMatches(PyExc_ValueError)); PyErr_Clear();
    overflow = 9; assert(PyLong_AsLongAndOverflow(Py_None, &overflow) == -1 && overflow == 0);
    assert(PyErr_ExceptionMatches(PyExc_TypeError)); PyErr_Clear();
    assert(PyNumber_AsSsize_t(big, NULL) == PY_SSIZE_T_MAX && !PyErr_Occurred());
    Py_DECREF(big);
    PyObject *negative = PyLong_FromDouble(-0x1p63 - 0x1p11); assert(negative);
    overflow = 9; assert(PyLong_AsLongLongAndOverflow(negative, &overflow) == -1 && overflow == -1 && !PyErr_Occurred());
    Py_DECREF(negative);
    assert(!PyLong_FromDouble(0x1p64)); assert(PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    PyibCAPI_ClearModules(); assert(!PyErr_Occurred());
    puts("C API integer boundaries and owned index-slot tables passed"); return 0;
}
