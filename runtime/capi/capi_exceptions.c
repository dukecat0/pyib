/* Exception instances and explicit chaining. Interpreter traceback frames are
 * unavailable; None is the only supported traceback assignment. */
#include "capi/type_internal.h"

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static int valid(PyObject *o) {
    if (o && PyExceptionInstance_Check(o)) return 1;
    error(PyExc_TypeError, "expected a BaseException instance"); return 0;
}
static int matches(PyObject *given, PyObject *expected, int depth) {
    if (!given || !expected) return 0;
    if (depth > 128) return 0;
    if (PyTuple_Check(expected)) {
        for (Py_ssize_t i = 0; i < PyTuple_Size(expected); i++)
            if (matches(given, PyTuple_GetItem(expected, i), depth + 1)) return 1;
        return 0;
    }
    if (PyExceptionInstance_Check(given)) given = (PyObject *)Py_TYPE(given);
    if (PyExceptionClass_Check(given) && PyExceptionClass_Check(expected))
        return PyType_IsSubtype((PyTypeObject *)given, (PyTypeObject *)expected);
    return given == expected;
}
int PyErr_GivenExceptionMatches(PyObject *given, PyObject *expected) { return matches(given, expected, 0); }
static void normalize(PyObject **type, PyObject **value, PyObject **traceback, int depth) {
    if (!*type) return;
    PyObject *t = *type, *v = *value;
    if (PyExceptionClass_Check(t)) {
        if (v && PyExceptionInstance_Check(v) && PyObject_TypeCheck(v, (PyTypeObject *)t)) {
            *type = Py_NewRef((PyObject *)Py_TYPE(v)); Py_DECREF(t); return;
        }
        PyObject *args = !v || v == Py_None ? PyTuple_New(0) : PyTuple_Check(v) ? Py_NewRef(v) : PyTuple_Pack(1, v);
        PyObject *instance = args ? PyObject_CallObject(t, args) : NULL; Py_XDECREF(args);
        if (instance && PyExceptionInstance_Check(instance)) {
            *type = Py_NewRef((PyObject *)Py_TYPE(instance)); *value = instance;
            Py_DECREF(t); Py_XDECREF(v); return;
        }
        Py_XDECREF(instance);
        if (!PyErr_Occurred()) error(PyExc_TypeError, "exception constructor must return a BaseException instance");
    } else error(PyExc_TypeError, "exceptions must derive from BaseException");
    Py_DECREF(t); Py_XDECREF(v); Py_XDECREF(*traceback);
    PyErr_Fetch(type, value, traceback);
    /* Builtin constructors cannot recurse through Python code in this runtime. */
    if (*type && !PyExceptionInstance_Check(*value) && depth < 2) normalize(type, value, traceback, depth + 1);
}
void PyErr_NormalizeException(PyObject **type, PyObject **value, PyObject **traceback) { normalize(type, value, traceback, 0); }
void PyErr_SetObject(PyObject *type, PyObject *value) {
    if (!type || !PyExceptionClass_Check(type)) { error(PyExc_SystemError, "exception type must derive from BaseException"); return; }
    PyObject *t = Py_NewRef(type), *v = Py_XNewRef(value), *tb = NULL;
    PyErr_Clear(); PyErr_NormalizeException(&t, &v, &tb); PyErr_Restore(t, v, tb);
}
PyObject *PyException_GetTraceback(PyObject *o) {
    return valid(o) ? Py_XNewRef(((PyibException *)o)->traceback) : NULL;
}
int PyException_SetTraceback(PyObject *o, PyObject *tb) {
    if (!valid(o)) return -1;
    if (tb != Py_None) return error(PyExc_TypeError, "traceback must be None in the pyib C API");
    Py_CLEAR(((PyibException *)o)->traceback); return 0;
}
PyObject *PyException_GetContext(PyObject *o) { return valid(o) ? Py_XNewRef(((PyibException *)o)->context) : NULL; }
PyObject *PyException_GetCause(PyObject *o) { return valid(o) ? Py_XNewRef(((PyibException *)o)->cause) : NULL; }
void PyException_SetContext(PyObject *o, PyObject *context) {
    if (!valid(o)) { Py_XDECREF(context); return; }
    if (context && !PyExceptionInstance_Check(context)) { Py_DECREF(context); error(PyExc_TypeError, "context must be an exception"); return; }
    PyObject *old = ((PyibException *)o)->context; ((PyibException *)o)->context = context; Py_XDECREF(old);
}
void PyException_SetCause(PyObject *o, PyObject *cause) {
    if (!valid(o)) { Py_XDECREF(cause); return; }
    if (cause && !PyExceptionInstance_Check(cause)) { Py_DECREF(cause); error(PyExc_TypeError, "cause must be an exception"); return; }
    PyObject *old = ((PyibException *)o)->cause; ((PyibException *)o)->cause = cause;
    ((PyibException *)o)->suppress_context = 1; Py_XDECREF(old);
}
