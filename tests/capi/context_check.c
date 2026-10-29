#include <context.h>
#include <assert.h>
#include <stdio.h>

int main(void) {
    PyObject *value = PyLong_FromLong(1), *variable = PyContextVar_New("owned", value);
    assert(variable && Py_REFCNT(value) == 2);
    PyObject *found = NULL; assert(!PyContextVar_Get(variable, NULL, &found) && found == value);
    Py_DECREF(found); assert(Py_REFCNT(value) == 2);
    PyErr_SetString(PyExc_ValueError, "pending lookup");
    assert(!PyContextVar_Get(variable, NULL, &found) && found == value); Py_DECREF(found);
    assert(PyErr_ExceptionMatches(PyExc_ValueError));
    PyibCAPI_ClearModules(); assert(PyErr_ExceptionMatches(PyExc_ValueError)); PyErr_Clear();
    PyObject *context = PyContext_New(); assert(context && !PyContext_Enter(context));
    PyObject *token = PyContextVar_Set(variable, value); assert(token);
    assert(Py_REFCNT(variable) == 3 && Py_REFCNT(value) == 3);
    PyibCAPI_ClearModules(); assert(PyErr_ExceptionMatches(PyExc_RuntimeError)); PyErr_Clear();
    assert(!PyContextVar_Reset(variable, token)); Py_DECREF(token);
    assert(Py_REFCNT(variable) == 1 && Py_REFCNT(value) == 2);
    assert(!PyContext_Exit(context)); Py_DECREF(context);
    token = PyContextVar_Set(variable, value); assert(token); Py_DECREF(token);
    assert(Py_REFCNT(variable) == 2 && Py_REFCNT(value) == 3);
    PyibCAPI_ClearModules();
    assert(!PyErr_Occurred() && Py_REFCNT(variable) == 1 && Py_REFCNT(value) == 2);
    Py_DECREF(variable); assert(Py_REFCNT(value) == 1); Py_DECREF(value);
    assert(PyContextVar_Get(Py_None, NULL, &found) == -1 && !found);
    assert(PyErr_ExceptionMatches(PyExc_TypeError)); PyErr_Clear();
    PyibCAPI_ClearModules(); assert(!PyErr_Occurred());
    puts("C API context ownership, token reset and thread-root cleanup passed"); return 0;
}
