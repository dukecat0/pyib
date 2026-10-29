#include <Python.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>

int main(void) {
    PyObject *warning = PyErr_NewException("native.OwnedWarning", PyExc_RuntimeWarning, NULL);
    assert(warning && Py_REFCNT(warning) == 1);
    assert(PyExceptionClass_Check(PyExc_Warning) && PyExceptionClass_Check(PyExc_EncodingWarning));
    assert(PyType_IsSubtype((PyTypeObject *)PyExc_RuntimeWarning, (PyTypeObject *)PyExc_Warning));
    assert(!PyErr_WarnEx(warning, "owned category", 1));
    assert(Py_REFCNT(warning) == 2);
    assert(!PyErr_WarnEx(warning, "owned category", 1) && Py_REFCNT(warning) == 2);
    PyibCAPI_ClearModules(); assert(Py_REFCNT(warning) == 1);
    assert(!PyErr_WarnEx(warning, "owned category", 1));
    PyibCAPI_ClearModules(); assert(Py_REFCNT(warning) == 1); Py_DECREF(warning);
    assert(PyErr_WarnEx(PyExc_ValueError, "not a warning", 1) == -1);
    assert(PyErr_ExceptionMatches(PyExc_TypeError)); PyErr_Clear();
    assert(PyErr_WarnEx(Py_None, "not a class", 1) == -1);
    assert(PyErr_ExceptionMatches(PyExc_TypeError)); PyErr_Clear();
    PyErr_SetString(PyExc_ValueError, "existing failure");
    assert(PyErr_WarnEx(PyExc_RuntimeWarning, "pending error", 1) == -1);
    assert(PyErr_ExceptionMatches(PyExc_ValueError)); PyErr_Clear();
    PyObject *context = PyUnicode_FromString("owned context"), *value = PyUnicode_FromString("owned error");
    assert(context && value);
    PyErr_Restore(Py_NewRef(PyExc_ValueError), Py_NewRef(value), NULL);
    PyErr_WriteUnraisable(context);
    assert(!PyErr_Occurred() && Py_REFCNT(context) == 1 && Py_REFCNT(value) == 1);
    Py_DECREF(value);
    PyObject *type = PyErr_NewException("native.Failure", PyExc_RuntimeError, NULL);
    PyObject *args = Py_BuildValue("(s)", "instance message");
    assert(type && args);
    PyObject *instance = PyObject_CallObject(type, args); Py_DECREF(args); assert(instance);
    PyErr_Restore(Py_NewRef(type), Py_NewRef(instance), NULL);
    PyErr_WriteUnraisable(context);
    assert(!PyErr_Occurred() && Py_REFCNT(instance) == 1 && Py_REFCNT(context) == 1);
    Py_DECREF(instance); Py_DECREF(type); Py_DECREF(context);
    PyErr_NoMemory(); PyErr_WriteUnraisable(NULL); assert(!PyErr_Occurred());
    PyErr_WriteUnraisable(Py_None); assert(!PyErr_Occurred());
    puts("C API diagnostic ownership and registry cleanup passed"); return 0;
}
