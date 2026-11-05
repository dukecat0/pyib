/* Identical source is compiled against CPython and pyib. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>

static PyObject *category(int code, int *owned) {
    *owned = 0;
    switch (code) {
    case 0: return NULL;
    case 1: return PyExc_UserWarning;
    case 2: return PyExc_RuntimeWarning;
    case 3: return PyExc_DeprecationWarning;
    case 4: return PyExc_FutureWarning;
    case 5: return PyExc_ValueError;
    case 6: *owned = 1; return PyErr_NewException("diagnostics_demo.CustomWarning", PyExc_RuntimeWarning, NULL);
    case 7: return Py_None;
    case 8: return PyExc_ResourceWarning;
    case 9: return PyExc_ImportWarning;
    case 10: return PyExc_PendingDeprecationWarning;
    case 11: return PyExc_SyntaxWarning;
    case 12: return PyExc_UnicodeWarning;
    case 13: return PyExc_BytesWarning;
    default: return PyExc_EncodingWarning;
    }
}
static PyObject *warn_method(PyObject *self, PyObject *args) {
    (void)self;
    int code, explicit_location = 0; const char *message; Py_ssize_t stacklevel = 1;
    if (!PyArg_ParseTuple(args, "is|in:warn", &code, &message, &explicit_location, &stacklevel)) return NULL;
    int owned; PyObject *type = category(code, &owned);
    if (owned && !type) return NULL;
    int status = explicit_location ?
        PyErr_WarnExplicit(type, message, "extension_input.py", 7, "extension_input", NULL) :
        PyErr_WarnEx(type, message, stacklevel);
    if (owned) Py_DECREF(type);
    if (status < 0) return NULL;
    return PyLong_FromLong(status);
}
static PyObject *unraisable(PyObject *self, PyObject *args) {
    (void)self;
    int code = 0, context_kind = 1;
    if (!PyArg_ParseTuple(args, "|ii:unraisable", &code, &context_kind)) return NULL;
    PyObject *context = context_kind == 1 ? PyUnicode_FromString("cleanup context") :
                        context_kind == 0 ? Py_NewRef(Py_None) : NULL;
    if (context_kind == 1 && !context) return NULL;
    if (code != 3) {
        PyObject *type = code == 2 ? PyErr_NewException("diagnostics_demo.CustomFailure", PyExc_RuntimeError, NULL) :
            Py_NewRef(code == 1 ? PyExc_RuntimeWarning : PyExc_ValueError);
        if (!type) { Py_XDECREF(context); return NULL; }
        PyErr_SetString(type, "cleanup failed: hé🙂"); Py_DECREF(type);
    }
    PyErr_WriteUnraisable(context); Py_XDECREF(context);
    assert(!PyErr_Occurred()); Py_RETURN_TRUE;
}
static PyObject *warning_cleanup(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    int status = PyErr_WarnEx(PyExc_RuntimeWarning, "allocator cleanup warning", 1);
    if (status < 0) {
        PyObject *context = PyUnicode_FromString("PyDataMem_UserFREE");
        PyErr_WriteUnraisable(context ? context : Py_None); Py_XDECREF(context);
    }
    assert(!PyErr_Occurred()); return PyLong_FromLong(status);
}
static PyObject *explicit_registry(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyObject *registry = PyDict_New(); if (!registry) return NULL;
    int status = PyErr_WarnExplicit(PyExc_RuntimeWarning, "registry", "extension_input.py", 7, NULL, registry);
    Py_DECREF(registry); if (status < 0) return NULL; Py_RETURN_NONE;
}
static PyMethodDef methods[] = {
    {"warn", warn_method, METH_VARARGS, NULL},
    {"unraisable", unraisable, METH_VARARGS, NULL},
    {"warning_cleanup", warning_cleanup, METH_NOARGS, NULL},
    {"explicit_registry", explicit_registry, METH_NOARGS, NULL},
    {NULL, NULL, 0, NULL}
};
static PyModuleDef definition = {PyModuleDef_HEAD_INIT, "diagnostics_demo", NULL, -1, methods, NULL, NULL, NULL, NULL};
PyMODINIT_FUNC PyInit_diagnostics_demo(void) { return PyModule_Create(&definition); }
