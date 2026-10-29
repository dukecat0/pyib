/* Positional call helpers use the same dispatcher as PyObject_Call. Values
 * built from N are owned; object-vararg and one-argument inputs are borrowed. */
#include "capi/type_internal.h"

static PyObject *null_call(void) {
    PyErr_SetString(PyExc_SystemError, "NULL object in C API call helper"); return NULL;
}
/* Both argument arrays and kwnames are borrowed for the duration of a native
 * FASTCALL callback. Tuple/dict callers are packed without exposing runtime
 * tagged-value storage. */
PyObject *pyib_capi_fast_call(PyCFunction function, PyObject *self, PyObject *args, PyObject *kwargs, int keywords) {
    Py_ssize_t n = PyTuple_Size(args), k = kwargs ? PyDict_Size(kwargs) : 0;
    if (k && !keywords) { PyErr_SetString(PyExc_TypeError, "function takes no keyword arguments"); return NULL; }
    if (n > PY_SSIZE_T_MAX - k || (size_t)(n + k) > SIZE_MAX / sizeof(PyObject *)) return PyErr_NoMemory();
    PyObject **stack = n + k ? malloc((size_t)(n + k) * sizeof(PyObject *)) : NULL;
    if (n + k && !stack) return PyErr_NoMemory();
    /* Strong anchors allow the callback to mutate the original kwargs dict. */
    PyObject *names = k ? PyTuple_New(k) : NULL;
    if (k && !names) { free(stack); return NULL; }
    for (Py_ssize_t i = 0; i < n; i++) stack[i] = Py_NewRef(PyTuple_GET_ITEM(args, i));
    Py_ssize_t pos = 0, index = n; PyObject *key, *value;
    while (kwargs && PyDict_Next(kwargs, &pos, &key, &value)) {
        PyTuple_SET_ITEM(names, index - n, Py_NewRef(key)); stack[index++] = Py_NewRef(value);
    }
    PyObject *result;
    if (keywords) result = ((_PyCFunctionFastWithKeywords)(void (*)(void))function)(self, stack, n, names);
    else result = ((_PyCFunctionFast)(void (*)(void))function)(self, stack, n);
    for (Py_ssize_t i = 0; i < n + k; i++) Py_DECREF(stack[i]);
    free(stack); Py_XDECREF(names); return result;
}
static PyObject *vector_args(PyObject *const *stack, Py_ssize_t n) {
    if (n && !stack) return null_call();
    PyObject *args = PyTuple_New(n); if (!args) return NULL;
    for (Py_ssize_t i = 0; i < n; i++) {
        if (!stack[i]) { Py_DECREF(args); return null_call(); }
        PyTuple_SET_ITEM(args, i, Py_NewRef(stack[i]));
    }
    return args;
}
PyObject *PyObject_VectorcallDict(PyObject *callable, PyObject *const *stack, size_t nargsf, PyObject *kwargs) {
    PyObject *args = vector_args(stack, PyVectorcall_NARGS(nargsf)); if (!args) return NULL;
    PyObject *result = PyObject_Call(callable, args, kwargs); Py_DECREF(args); return result;
}
PyObject *PyObject_Vectorcall(PyObject *callable, PyObject *const *stack, size_t nargsf, PyObject *names) {
    Py_ssize_t n = PyVectorcall_NARGS(nargsf), k = names ? PyTuple_Size(names) : 0;
    if (k < 0) return NULL;
    if (n > PY_SSIZE_T_MAX - k || (n + k && !stack)) return null_call();
    PyObject *kwargs = names ? PyDict_New() : NULL;
    if (names && !kwargs) return NULL;
    for (Py_ssize_t i = 0; i < k; i++) {
        PyObject *key = PyTuple_GET_ITEM(names, i);
        if (!PyUnicode_Check(key)) { PyErr_SetString(PyExc_TypeError, "keyword names must be strings"); goto failure; }
        if (PyDict_Contains(kwargs, key)) { PyErr_SetString(PyExc_TypeError, "duplicate keyword argument"); goto failure; }
        if (!stack[n + i]) { null_call(); goto failure; }
        if (PyDict_SetItem(kwargs, key, stack[n + i])) goto failure;
    }
    {
        PyObject *result = PyObject_VectorcallDict(callable, stack, (size_t)n, kwargs); Py_XDECREF(kwargs); return result;
    }
 failure:
    Py_XDECREF(kwargs); return NULL;
}
PyObject *PyObject_VectorcallMethod(PyObject *name, PyObject *const *stack, size_t nargsf, PyObject *names) {
    Py_ssize_t n = PyVectorcall_NARGS(nargsf);
    if (!n || !stack || !stack[0]) return null_call();
    PyObject *method = PyObject_GetAttr(stack[0], name); if (!method) return NULL;
    PyObject *result = PyObject_Vectorcall(method, stack + 1, (size_t)(n - 1), names); Py_DECREF(method); return result;
}
PyObject *PyObject_CallNoArgs(PyObject *callable) {
    return callable ? PyObject_CallObject(callable, NULL) : null_call();
}
PyObject *PyObject_CallOneArg(PyObject *callable, PyObject *argument) {
    if (!callable || !argument) return null_call();
    PyObject *args = PyTuple_Pack(1, argument); if (!args) return NULL;
    PyObject *result = PyObject_CallObject(callable, args); Py_DECREF(args); return result;
}
static PyObject *call_format(PyObject *callable, const char *format, va_list ap) {
    if (!callable) return null_call();
    if (!format || !format[strspn(format, " \t,:")]) return PyObject_CallNoArgs(callable);
    PyObject *built = Py_VaBuildValue(format, ap); if (!built) return NULL;
    PyObject *args = PyTuple_Check(built) ? Py_NewRef(built) : PyTuple_Pack(1, built);
    Py_DECREF(built); if (!args) return NULL;
    PyObject *result = PyObject_CallObject(callable, args); Py_DECREF(args); return result;
}
PyObject *PyObject_CallFunction(PyObject *callable, const char *format, ...) {
    va_list ap; va_start(ap, format);
    PyObject *result = call_format(callable, format, ap); va_end(ap); return result;
}
PyObject *PyObject_CallMethod(PyObject *object, const char *name, const char *format, ...) {
    if (!object || !name) return null_call();
    PyObject *method = PyObject_GetAttrString(object, name); if (!method) return NULL;
    /* CallMethod rejects non-callable attributes before building arguments;
     * in particular, an N argument has not transferred ownership yet. */
    if (!PyCallable_Check(method)) {
        Py_DECREF(method); PyErr_SetString(PyExc_TypeError, "method is not callable"); return NULL;
    }
    va_list ap; va_start(ap, format);
    PyObject *result = call_format(method, format, ap); va_end(ap);
    Py_DECREF(method); return result;
}
static PyObject *call_objects(PyObject *callable, va_list input) {
    if (!callable) return null_call();
    va_list ap; va_copy(ap, input);
    Py_ssize_t count = 0;
    while (va_arg(ap, PyObject *)) {
        if (count == PY_SSIZE_T_MAX / (Py_ssize_t)sizeof(PyObject *)) {
            va_end(ap); return PyErr_NoMemory();
        }
        count++;
    }
    va_end(ap);
    PyObject *args = PyTuple_New(count); if (!args) return NULL;
    va_copy(ap, input);
    for (Py_ssize_t i = 0; i < count; i++) PyTuple_SetItem(args, i, Py_NewRef(va_arg(ap, PyObject *)));
    va_end(ap);
    PyObject *result = PyObject_CallObject(callable, args); Py_DECREF(args); return result;
}
PyObject *PyObject_CallFunctionObjArgs(PyObject *callable, ...) {
    va_list ap; va_start(ap, callable);
    PyObject *result = call_objects(callable, ap); va_end(ap); return result;
}
PyObject *PyObject_CallMethodObjArgs(PyObject *object, PyObject *name, ...) {
    if (!object || !name) return null_call();
    PyObject *method = PyObject_GetAttr(object, name); if (!method) return NULL;
    va_list ap; va_start(ap, name);
    PyObject *result = call_objects(method, ap); va_end(ap);
    Py_DECREF(method); return result;
}
PyObject *PyObject_CallMethodNoArgs(PyObject *object, PyObject *name) {
    if (!object || !name) return null_call();
    PyObject *method = PyObject_GetAttr(object, name); if (!method) return NULL;
    PyObject *result = PyObject_CallNoArgs(method); Py_DECREF(method); return result;
}
PyObject *PyObject_CallMethodOneArg(PyObject *object, PyObject *name, PyObject *argument) {
    if (!object || !name || !argument) return null_call();
    PyObject *method = PyObject_GetAttr(object, name); if (!method) return NULL;
    PyObject *result = PyObject_CallOneArg(method, argument); Py_DECREF(method); return result;
}
