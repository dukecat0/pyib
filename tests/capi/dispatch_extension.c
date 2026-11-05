#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>
#include <math.h>

typedef struct { PyObject_HEAD int mode; } Comparable;
static int events;
static int init(PyObject *o, PyObject *args, PyObject *kw) {
    (void)kw; return PyArg_ParseTuple(args, "i", &((Comparable *)o)->mode) ? 0 : -1;
}
static PyObject *compare(PyObject *a, PyObject *b, int op, int tag) {
    (void)b; events = events * 10 + tag;
    switch (((Comparable *)a)->mode) {
    case 1: Py_RETURN_NOTIMPLEMENTED;
    case 2: PyErr_SetString(PyExc_ValueError, "comparison failed"); return NULL;
    case 3: return PyList_New(0);
    default: return PyLong_FromLong(100 * tag + op);
    }
}
static PyObject *compare_a(PyObject *a, PyObject *b, int op) { return compare(a, b, op, 1); }
static PyObject *compare_b(PyObject *a, PyObject *b, int op) { return compare(a, b, op, 2); }
static PyTypeObject Base = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="dispatch_demo.Comparable", .tp_basicsize=sizeof(Comparable),
    .tp_flags=Py_TPFLAGS_DEFAULT | Py_TPFLAGS_BASETYPE,
    .tp_new=PyType_GenericNew, .tp_init=init, .tp_richcompare=compare_a
};
static PyObject *fast(PyObject *self, PyObject *const *stack, Py_ssize_t n) {
    (void)self; PyObject *args = PyTuple_New(n); if (!args) return NULL;
    for (Py_ssize_t i = 0; i < n; i++) PyTuple_SET_ITEM(args, i, Py_NewRef(stack[i]));
    return args;
}
static PyObject *fast_keywords(PyObject *self, PyObject *const *stack, Py_ssize_t n, PyObject *names) {
    PyObject *args = fast(self, stack, n); if (!args) return NULL;
    Py_ssize_t k = names ? PyTuple_Size(names) : 0; PyObject *values = fast(self, stack ? stack + n : NULL, k);
    if (!values) { Py_DECREF(args); return NULL; }
    PyObject *result = PyTuple_Pack(3, args, names ? names : Py_None, values); Py_DECREF(args); Py_DECREF(values); return result;
}
static void append(PyObject *list, PyObject *value) { assert(value && !PyList_Append(list, value)); Py_DECREF(value); }
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *model(PyObject *module, PyObject *ignored) {
    (void)ignored; PyObject *out = PyList_New(0); assert(out);
    PyObject *numbers[] = {PyLong_FromLong(0), PyLong_FromLong(-1), PyLong_FromLongLong(LLONG_MIN),
        PyLong_FromLongLong(LLONG_MAX), PyLong_FromUnsignedLongLong(ULLONG_MAX),
        PyLong_FromLongLong(9007199254740993LL), PyFloat_FromDouble(9007199254740992.),
        PyFloat_FromDouble(0x1p64), PyFloat_FromDouble(-0x1p63), PyFloat_FromDouble(-0.5),
        PyFloat_FromDouble(INFINITY), PyFloat_FromDouble(-INFINITY), PyFloat_FromDouble(NAN)};
    for (int i = 0; i < 13; i++) for (int j = 0; j < 13; j++) for (int op = 0; op < 6; op++) {
        assert(numbers[i] && numbers[j]); append(out, PyObject_RichCompare(numbers[i], numbers[j], op));
    }
    append(out, PyLong_FromLong(PyObject_RichCompareBool(numbers[12], numbers[12], Py_EQ)));
    for (int i = 0; i < 13; i++) Py_DECREF(numbers[i]);
    PyObject *left = Py_BuildValue("[iii]", 1, 2, 3), *right = Py_BuildValue("[iii]", 1, 2, 4); assert(left && right);
    for (int op = 0; op < 6; op++) append(out, PyObject_RichCompare(left, right, op));
    Py_DECREF(left); Py_DECREF(right);
    left = Py_BuildValue("{si}", "a", 1); right = Py_BuildValue("{si}", "a", 1); assert(left && right);
    append(out, PyObject_RichCompare(left, right, Py_EQ)); append(out, PyObject_RichCompare(left, right, Py_NE)); Py_DECREF(left); Py_DECREF(right);
    left = PyUnicode_FromString("a\0"); right = PyUnicode_FromString("\xc3\xa9"); assert(left && right);
    for (int op = 0; op < 6; op++) append(out, PyObject_RichCompare(left, right, op)); Py_DECREF(left); Py_DECREF(right);
    left = PyObject_CallFunction((PyObject *)&Base, "i", 0); assert(left);
    PyObject *subtype = PyObject_GetAttrString(module, "Subtype"); assert(subtype);
    right = PyObject_CallFunction(subtype, "i", 0); assert(right); Py_DECREF(subtype);
    for (int direction = 0; direction < 2; direction++) for (int op = 0; op < 6; op++) {
        events = 0; PyObject *result = PyObject_RichCompare(direction ? right : left, direction ? left : right, op); assert(result);
        append(out, Py_BuildValue("(Oi)", result, events)); Py_DECREF(result);
    }
    ((Comparable *)right)->mode = 1;
    events = 0; PyObject *result = PyObject_RichCompare(left, right, Py_LT); assert(result);
    append(out, Py_BuildValue("(Oi)", result, events)); Py_DECREF(result);
    ((Comparable *)left)->mode = 1; events = 0;
    append(out, PyObject_RichCompare(left, right, Py_EQ)); append(out, PyLong_FromLong(events));
    ((Comparable *)left)->mode = 3; append(out, PyObject_RichCompare(left, right, Py_EQ));
    append(out, PyLong_FromLong(PyObject_RichCompareBool(left, right, Py_EQ))); Py_DECREF(left); Py_DECREF(right);
    PyObject *fn = PyObject_GetAttrString(module, "fast"), *kwfn = PyObject_GetAttrString(module, "fast_keywords"); assert(fn && kwfn);
    PyObject *stack[] = {Py_None, Py_True, Py_False};
    Py_ssize_t before = Py_REFCNT(module);
    append(out, PyObject_Vectorcall(fn, stack, 2 | PY_VECTORCALL_ARGUMENTS_OFFSET, NULL));
    append(out, PyObject_Vectorcall(fn, NULL, 0, NULL));
    PyObject *names = Py_BuildValue("(ss)", "first", "second"); assert(names);
    append(out, PyObject_Vectorcall(kwfn, stack, 1, names)); Py_DECREF(names);
    append(out, PyObject_CallNoArgs(kwfn));
    PyObject *kwargs = Py_BuildValue("{sO}", "key", Py_True); assert(kwargs);
    append(out, PyObject_VectorcallDict(kwfn, stack, 1, kwargs)); Py_DECREF(kwargs);
    PyObject *method_name = PyUnicode_FromString("fast_keywords"), *method_stack[] = {module, Py_False, Py_True}; assert(method_name);
    names = Py_BuildValue("(s)", "named"); assert(names);
    append(out, PyObject_VectorcallMethod(method_name, method_stack, 2 | PY_VECTORCALL_ARGUMENTS_OFFSET, names));
    Py_DECREF(method_name); Py_DECREF(names); assert(Py_REFCNT(module) == before);
    assert(PyCFunction_GetFlags(fn) == METH_FASTCALL && PyCFunction_GetFlags(kwfn) == (METH_FASTCALL | METH_KEYWORDS));
    Py_DECREF(fn); Py_DECREF(kwfn); assert(!PyErr_Occurred()); return out;
}
static PyObject *errors(PyObject *module, PyObject *ignored) {
    (void)ignored; PyObject *object = PyObject_CallFunction((PyObject *)&Base, "i", 2); assert(object);
    assert(!PyObject_RichCompare(object, Py_None, Py_EQ)); expect(PyExc_ValueError); Py_DECREF(object);
    assert(!PyObject_RichCompare(Py_None, Py_True, Py_LT)); expect(PyExc_TypeError);
    PyObject *fn = PyObject_GetAttrString(module, "fast"), *kwargs = Py_BuildValue("{si}", "key", 1); assert(fn && kwargs);
    assert(!PyObject_VectorcallDict(fn, NULL, 0, kwargs)); expect(PyExc_TypeError); Py_DECREF(fn); Py_DECREF(kwargs);
    object = PyObject_CallFunction((PyObject *)&Base, "i", 1); assert(object);
    PyObject *other = PyObject_CallFunction((PyObject *)&Base, "i", 1); assert(other);
    assert(!PyObject_RichCompare(object, other, Py_LT)); expect(PyExc_TypeError); Py_DECREF(object); Py_DECREF(other);
    return PyLong_FromLong(4);
}
static PyMethodDef methods[] = {
    {"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL},
    {"fast", (PyCFunction)(void (*)(void))fast, METH_FASTCALL, NULL},
    {"fast_keywords", (PyCFunction)(void (*)(void))fast_keywords, METH_FASTCALL | METH_KEYWORDS, NULL}, {NULL, NULL, 0, NULL}
};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="dispatch_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_dispatch_demo(void) {
    if (PyType_Ready(&Base)) return NULL;
    PyObject *module = PyModule_Create(&def); if (!module) return NULL;
    PyType_Slot slots[] = {{Py_tp_richcompare, compare_b}, {0, NULL}};
    PyType_Spec spec = {"dispatch_demo.Subtype", sizeof(Comparable), 0, Py_TPFLAGS_DEFAULT, slots};
    PyObject *bases = PyTuple_Pack(1, (PyObject *)&Base); assert(bases);
    PyObject *sub = PyType_FromSpecWithBases(&spec, bases); Py_DECREF(bases); assert(sub);
    assert(PyType_GetSlot((PyTypeObject *)sub, Py_tp_richcompare) == (void *)compare_b);
    assert(!PyModule_AddObject(module, "Subtype", sub)); return module;
}
