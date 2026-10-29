/* Unchanged source for CPython and pyib controls. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#ifdef PYIB_CAPI_VERSION
#include <context.h>
#endif
#include <tracemalloc.h>
#include <pthread.h>
#include <assert.h>
#include <stdint.h>

static void expected(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static void capture(PyObject *out, PyObject *variable, PyObject *fallback) {
    PyObject *value = NULL; assert(!PyContextVar_Get(variable, fallback, &value));
    if (!value) value = PyUnicode_FromString("MISSING");
    assert(value && !PyList_Append(out, value)); Py_DECREF(value);
}
static PyObject *model(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyObject *out = PyList_New(0), *context = PyContext_New(); assert(out && context);
    assert(PyContext_CheckExact(context) && !PyContext_Enter(context));
    PyObject *fallback = PyLong_FromLong(22), *def = PyLong_FromLong(33);
    PyObject *variable = PyContextVar_New("value", NULL), *other = PyContextVar_New("value", def);
    Py_DECREF(def); assert(variable && other && PyContextVar_CheckExact(variable));
    capture(out, variable, NULL); capture(out, variable, fallback); capture(out, other, NULL);
    capture(out, other, fallback); capture(out, variable, Py_None);
    PyObject *one = PyLong_FromLong(1), *two = PyLong_FromLong(2), *nine = PyLong_FromLong(9);
    PyObject *first = PyContextVar_Set(variable, one), *second = PyContextVar_Set(variable, two);
    assert(first && second && PyContextToken_CheckExact(first)); capture(out, variable, fallback);
    PyObject *copy = PyContext_CopyCurrent(); assert(copy && !PyContext_Enter(copy));
    capture(out, variable, NULL);
    PyObject *inside = PyContextVar_Set(variable, nine); assert(inside); capture(out, variable, NULL);
    assert(!PyContext_Exit(copy)); capture(out, variable, NULL);
    assert(PyContextVar_Reset(variable, inside) == -1); expected(PyExc_ValueError);
    assert(PyContextVar_Reset(other, second) == -1); expected(PyExc_ValueError);
    assert(!PyContextVar_Reset(variable, second)); capture(out, variable, NULL);
    assert(PyContextVar_Reset(variable, second) == -1); expected(PyExc_RuntimeError);
    assert(!PyContextVar_Reset(variable, first)); capture(out, variable, NULL);
    assert(!PyContext_Enter(copy)); capture(out, variable, NULL);
    assert(!PyContextVar_Reset(variable, inside)); capture(out, variable, NULL);
    PyObject *another = PyContext_Copy(copy); assert(another);
    assert(!PyContext_Exit(copy) && !PyContext_Enter(another)); capture(out, variable, NULL);
    /* Out-of-order resets are valid: a later token can restore a removed binding. */
    PyObject *a = PyContextVar_Set(variable, one), *b = PyContextVar_Set(variable, nine); assert(a && b);
    assert(!PyContextVar_Reset(variable, a)); capture(out, variable, NULL);
    assert(!PyContextVar_Reset(variable, b)); capture(out, variable, NULL);
    assert(!PyContext_Exit(another));
    PyObject *empty = PyContext_New(); assert(empty && !PyContext_Enter(empty));
    capture(out, variable, NULL); capture(out, other, NULL);
    assert(PyContext_Enter(empty) == -1); expected(PyExc_RuntimeError);
    assert(PyContext_Exit(context) == -1); expected(PyExc_RuntimeError);
    assert(!PyContext_Exit(empty));
    assert(PyContext_Exit(empty) == -1); expected(PyExc_RuntimeError);
    assert(!PyContext_Exit(context));
    Py_DECREF(empty); Py_DECREF(another); Py_DECREF(copy); Py_DECREF(context);
    Py_DECREF(first); Py_DECREF(second); Py_DECREF(inside); Py_DECREF(a); Py_DECREF(b);
    Py_DECREF(one); Py_DECREF(two); Py_DECREF(nine); Py_DECREF(variable); Py_DECREF(other); Py_DECREF(fallback);
    assert(!PyErr_Occurred()); return out;
}
typedef struct { PyObject *variable, *context, *token; long before, after; int freed; } Worker;
static void capsule_free(PyObject *capsule) {
    Worker *worker = PyCapsule_GetPointer(capsule, "worker"); assert(worker); worker->freed++;
}
static long get_long(PyObject *variable) {
    PyObject *value = NULL; assert(!PyContextVar_Get(variable, NULL, &value) && value);
    long result = PyLong_AsLong(value); Py_DECREF(value); assert(!PyErr_Occurred()); return result;
}
static void *worker(void *argument) {
    Worker *state = argument;
    PyGILState_STATE scope = PyGILState_Ensure();
    state->before = get_long(state->variable);
    assert(PyContext_Enter(state->context) == -1); expected(PyExc_RuntimeError);
    assert(PyContextVar_Reset(state->variable, state->token) == -1); expected(PyExc_ValueError);
    PyObject *number = PyLong_FromLong(44), *token = PyContextVar_Set(state->variable, number);
    Py_DECREF(number); assert(token); Py_DECREF(token); state->after = get_long(state->variable);
    PyObject *owned = PyContextVar_New("worker resource", NULL), *capsule = PyCapsule_New(state, "worker", capsule_free);
    assert(owned && capsule); token = PyContextVar_Set(owned, capsule); assert(token);
    Py_DECREF(owned); Py_DECREF(capsule); Py_DECREF(token);
    PyGILState_Release(scope); return NULL;
}
static PyObject *threads(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyObject *zero = PyLong_FromLong(0), *number = PyLong_FromLong(17);
    Worker state = {PyContextVar_New("thread value", zero), PyContext_New(), NULL, 0, 0, 0};
    Py_DECREF(zero); assert(state.variable && state.context && !PyContext_Enter(state.context));
    state.token = PyContextVar_Set(state.variable, number); Py_DECREF(number); assert(state.token);
    pthread_t thread;
    Py_BEGIN_ALLOW_THREADS
        assert(!pthread_create(&thread, NULL, worker, &state)); assert(!pthread_join(thread, NULL));
    Py_END_ALLOW_THREADS
    long original = get_long(state.variable); assert(!PyContext_Exit(state.context));
    PyObject *out = Py_BuildValue("(llli)", state.before, state.after, original, state.freed);
    Py_DECREF(state.token); Py_DECREF(state.context); Py_DECREF(state.variable); return out;
}
static PyObject *tracing(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyErr_SetString(PyExc_ValueError, "preserved trace error");
    void *data = PyMem_RawMalloc(8); assert(data);
    assert(PyTraceMalloc_Track(0, (uintptr_t)data, 8) == -2);
    assert(PyTraceMalloc_Track(UINT_MAX, 0, SIZE_MAX) == -2);
    assert(PyTraceMalloc_Untrack(UINT_MAX, (uintptr_t)data) == -2);
    Py_BEGIN_ALLOW_THREADS
        assert(PyTraceMalloc_Track(0, (uintptr_t)data, 8) == -2);
        assert(PyTraceMalloc_Untrack(0, (uintptr_t)data) == -2);
    Py_END_ALLOW_THREADS
    PyMem_RawFree(data); expected(PyExc_ValueError); Py_RETURN_TRUE;
}
static PyObject *bad(PyObject *self, PyObject *args) {
    (void)self; int code; if (!PyArg_ParseTuple(args, "i", &code)) return NULL;
    PyObject *value = NULL, *result = NULL;
    switch (code) {
    case 0: return PyContext_Copy(Py_None);
    case 1: if (PyContext_Enter(Py_None) < 0) return NULL; break;
    case 2: if (PyContext_Exit(Py_None) < 0) return NULL; break;
    case 3: if (PyContextVar_Get(Py_None, NULL, &value) < 0) return NULL; break;
    case 4: return PyContextVar_Set(Py_None, Py_None);
    case 5: if (PyContextVar_Reset(Py_None, Py_None) < 0) return NULL; break;
    default:
        value = PyContextVar_New("bad token", NULL); if (!value) return NULL;
        if (PyContextVar_Reset(value, Py_None) == 0) result = Py_NewRef(Py_None);
        Py_DECREF(value); return result;
    }
    Py_XDECREF(value); Py_RETURN_NONE;
}
static PyMethodDef methods[] = {
    {"model", model, METH_NOARGS, NULL}, {"threads", threads, METH_NOARGS, NULL},
    {"tracing", tracing, METH_NOARGS, NULL}, {"bad", bad, METH_VARARGS, NULL},
    {NULL, NULL, 0, NULL}
};
static PyModuleDef definition = {PyModuleDef_HEAD_INIT, "context_demo", NULL, -1, methods, NULL, NULL, NULL, NULL};
PyMODINIT_FUNC PyInit_context_demo(void) { return PyModule_Create(&definition); }
