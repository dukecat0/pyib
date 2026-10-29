#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>
#include <math.h>

typedef struct { PyObject_HEAD int value; } Key;
static int calls;
static int init(PyObject *o, PyObject *args, PyObject *kw) {
    (void)kw; return PyArg_ParseTuple(args, "i", &((Key *)o)->value) ? 0 : -1;
}
static Py_hash_t hash(PyObject *o) {
    calls++;
    if (((Key *)o)->value < 0) { PyErr_SetString(PyExc_ValueError, "hash failed"); return -1; }
    return 17;
}
static PyObject *compare(PyObject *a, PyObject *b, int op) {
    if (Py_TYPE(a) != Py_TYPE(b) || (op != Py_EQ && op != Py_NE)) Py_RETURN_NOTIMPLEMENTED;
    return PyBool_FromLong((((Key *)a)->value == ((Key *)b)->value) == (op == Py_EQ));
}
static PyTypeObject KeyType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="hash_demo.Key", .tp_basicsize=sizeof(Key), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_init=init, .tp_hash=hash, .tp_richcompare=compare};
static void append(PyObject *list, PyObject *value) { assert(value && !PyList_Append(list, value)); Py_DECREF(value); }
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *model(PyObject *m, PyObject *ignored) {
    (void)m; (void)ignored; PyObject *out = PyList_New(0); assert(out);
    PyObject *numbers[] = {PyLong_FromLong(-1), PyLong_FromLongLong(LLONG_MIN), PyLong_FromLongLong(LLONG_MAX),
        PyLong_FromUnsignedLongLong(ULLONG_MAX), PyFloat_FromDouble(-0.), PyFloat_FromDouble(1.5),
        PyFloat_FromDouble(0x1p63), PyFloat_FromDouble(0x1p64), PyFloat_FromDouble(1e-300), PyFloat_FromDouble(INFINITY)};
    for (int i = 0; i < 10; i++) {
        assert(numbers[i]); Py_hash_t h = PyObject_Hash(numbers[i]); assert(h != -1 && !PyErr_Occurred());
        char text[64]; PyOS_snprintf(text, sizeof(text), "%td", h);
        append(out, PyUnicode_FromString(text)); Py_DECREF(numbers[i]);
    }
    PyObject *a = PyObject_CallFunction((PyObject *)&KeyType, "i", 1), *b = PyObject_CallFunction((PyObject *)&KeyType, "i", 2);
    PyObject *same = PyObject_CallFunction((PyObject *)&KeyType, "i", 1); assert(a && b && same);
    PyObject *dict = PyDict_New(); assert(dict);
    assert(!PyDict_SetItem(dict, a, Py_True) && !PyDict_SetItem(dict, b, Py_False));
    assert(PyDict_GetItemWithError(dict, same) == Py_True && PyDict_GetItemWithError(dict, b) == Py_False);
    append(out, PyLong_FromSsize_t(PyDict_Size(dict)));
    int before = calls; PyObject *copy = PyDict_Copy(dict); assert(copy && calls == before); Py_DECREF(copy);
    assert(!PyDict_DelItem(dict, same)); append(out, PyLong_FromLong(PyDict_Contains(dict, a)));
    append(out, PyLong_FromLong(PyDict_Contains(dict, b)));
    PyObject *tuple = PyTuple_Pack(2, a, Py_True), *alias = PyTuple_Pack(2, same, Py_True); assert(tuple && alias);
    assert(PyObject_Hash(tuple) == PyObject_Hash(alias));
    assert(!PyDict_SetItem(dict, tuple, Py_None) && PyDict_GetItemWithError(dict, alias) == Py_None);
    append(out, PyLong_FromSsize_t(PyDict_Size(dict)));
    assert(!PyDict_SetItem(dict, (PyObject *)&KeyType, Py_True)); assert(PyDict_GetItemWithError(dict, (PyObject *)&KeyType) == Py_True);
    PyObject *text = PyUnicode_FromString("same"), *text2 = PyUnicode_FromString("same"); assert(text && text2);
    append(out, PyBool_FromLong(PyObject_Hash(text) == PyObject_Hash(text2))); Py_DECREF(text); Py_DECREF(text2);
    PyObject *invalid = PyObject_CallFunction((PyObject *)&KeyType, "i", -1); assert(invalid);
    assert(!PyDict_GetItem(dict, invalid) && !PyErr_Occurred());
    PyErr_SetString(PyExc_TypeError, "pending"); assert(!PyDict_GetItem(dict, invalid) && !PyErr_Occurred());
    Py_DECREF(invalid); Py_DECREF(tuple); Py_DECREF(alias); Py_DECREF(a); Py_DECREF(b); Py_DECREF(same); Py_DECREF(dict);
    assert(!PyErr_Occurred()); return out;
}
static PyObject *errors(PyObject *m, PyObject *ignored) {
    (void)m; (void)ignored;
    PyObject *list = PyList_New(0); assert(list);
    assert(PyObject_Hash(list) == -1); expect(PyExc_TypeError);
    PyObject *tuple = PyTuple_Pack(1, list); assert(tuple);
    assert(PyObject_Hash(tuple) == -1); expect(PyExc_TypeError); Py_DECREF(tuple);
    PyObject *dict = PyDict_New(); assert(dict);
    assert(PyDict_SetItem(dict, list, Py_None) == -1); expect(PyExc_TypeError); Py_DECREF(list);
    PyObject *invalid = PyObject_CallFunction((PyObject *)&KeyType, "i", -1); assert(invalid);
    assert(PyDict_Contains(dict, invalid) == -1); expect(PyExc_ValueError); Py_DECREF(invalid); Py_DECREF(dict);
    return PyLong_FromLong(4);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="hash_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_hash_demo(void) { if (PyType_Ready(&KeyType)) return NULL; return PyModule_Create(&def); }
