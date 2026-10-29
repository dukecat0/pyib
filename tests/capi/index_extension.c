#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>
#include <math.h>

typedef struct { PyObject_HEAD int mode; } IndexObject;
static int index_calls;
static PyObject *index_value(PyObject *object) {
    index_calls++;
    switch (((IndexObject *)object)->mode) {
    case 1: return PyLong_FromUnsignedLongLong(ULLONG_MAX);
    case 2: return PyLong_FromDouble(-0x1p63 - 0x1p11);
    case 3: return PyFloat_FromDouble(1.5);
    case 4: PyErr_SetString(PyExc_ValueError, "index callback failed"); return NULL;
    case 5: return Py_NewRef(Py_True);
    case 8: return PyLong_FromLong(-1);
    default: return PyLong_FromLong(17);
    }
}
static int index_init(PyObject *object, PyObject *args, PyObject *kwargs) {
    (void)kwargs;
    return PyArg_ParseTuple(args, "i", &((IndexObject *)object)->mode) ? 0 : -1;
}
static PyNumberMethods index_number = {.nb_index = index_value};
static PyTypeObject IndexType = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "index_demo.StaticIndex", .tp_basicsize = sizeof(IndexObject),
    .tp_as_number = &index_number, .tp_flags = Py_TPFLAGS_DEFAULT | Py_TPFLAGS_BASETYPE,
    .tp_init = index_init, .tp_new = PyType_GenericNew
};
static PyObject *instance(PyObject *module, const char *name, int mode) {
    PyObject *type = PyObject_GetAttrString(module, name); if (!type) return NULL;
    PyObject *result = PyObject_CallFunction(type, "i", mode); Py_DECREF(type); return result;
}
static void append(PyObject *out, PyObject *value) { assert(value && !PyList_Append(out, value)); Py_DECREF(value); }
static void signed_result(PyObject *out, PyObject *value) {
    assert(value); int overflow = 42; char text[96];
    long long result = PyLong_AsLongLongAndOverflow(value, &overflow); assert(!PyErr_Occurred());
    PyOS_snprintf(text, sizeof(text), "%lld:%d", result, overflow); append(out, PyUnicode_FromString(text));
    overflow = 42; long short_result = PyLong_AsLongAndOverflow(value, &overflow); assert(!PyErr_Occurred());
    PyOS_snprintf(text, sizeof(text), "%ld:%d", short_result, overflow); append(out, PyUnicode_FromString(text));
}
static PyObject *model(PyObject *module, PyObject *unused) {
    (void)unused;
    PyObject *out = PyList_New(0); assert(out);
    const long long values[] = {LLONG_MIN, -1, 0, 1, LLONG_MAX};
    for (int i = 0; i < 5; i++) { PyObject *value = PyLong_FromLongLong(values[i]); signed_result(out, value); Py_DECREF(value); }
    PyObject *big = PyLong_FromUnsignedLongLong(ULLONG_MAX), *negative = PyLong_FromDouble(-0x1p63 - 0x1p11);
    assert(big && negative); signed_result(out, big); signed_result(out, negative);
    char text[96]; unsigned long long exact = PyLong_AsUnsignedLongLong(big); assert(!PyErr_Occurred());
    PyOS_snprintf(text, sizeof(text), "%llu", exact); append(out, PyUnicode_FromString(text));
    PyObject *wide = PyLong_FromUnsignedLong(ULONG_MAX); assert(wide);
    assert(PyLong_AsUnsignedLong(wide) == ULONG_MAX && !PyErr_Occurred()); Py_DECREF(wide);
    Py_ssize_t size = PyNumber_AsSsize_t(big, NULL); assert(!PyErr_Occurred());
    PyOS_snprintf(text, sizeof(text), "%td", size); append(out, PyUnicode_FromString(text));
    size = PyNumber_AsSsize_t(negative, NULL); assert(!PyErr_Occurred());
    PyOS_snprintf(text, sizeof(text), "%td", size); append(out, PyUnicode_FromString(text));
    PyObject *rounded = PyFloat_FromDouble(0x1p64), *power = PyLong_FromUnsignedLongLong(1ULL << 63);
    PyObject *power_float = PyFloat_FromDouble(0x1p63); assert(rounded && power && power_float);
    append(out, Py_BuildValue("(iiid)", PyObject_RichCompareBool(big, rounded, Py_EQ),
        PyObject_RichCompareBool(power, power_float, Py_EQ), PyObject_IsTrue(big), PyFloat_AsDouble(big)));
    PyObject *dict = PyDict_New(), *same = PyLong_FromUnsignedLongLong(ULLONG_MAX); assert(dict && same);
    assert(!PyDict_SetItem(dict, big, Py_True) && PyDict_GetItemWithError(dict, same) == Py_True);
    assert(!PyDict_SetItem(dict, power, Py_False) && PyDict_GetItemWithError(dict, power_float) == Py_False);
    append(out, PyLong_FromSsize_t(PyDict_Size(dict))); Py_DECREF(dict); Py_DECREF(same);
    Py_DECREF(rounded); Py_DECREF(power); Py_DECREF(power_float);
    for (int sign = -1; sign <= 1; sign += 2) {
        PyObject *value = PyLong_FromDouble(sign * 3.75); signed_result(out, value); Py_DECREF(value);
    }
    PyObject *boolean = PyNumber_Index(Py_True); assert(boolean && Py_IS_TYPE(boolean, &PyLong_Type));
    append(out, boolean);
    PyObject *boolean_source = instance(module, "HeapIndex", 5); assert(boolean_source);
    boolean = PyNumber_Index(boolean_source); assert(boolean && Py_IS_TYPE(boolean, &PyLong_Type));
    append(out, boolean); Py_DECREF(boolean_source);
    const char *names[] = {"StaticIndex", "HeapIndex", "InheritedIndex"};
    for (int i = 0; i < 3; i++) {
        PyObject *object = instance(module, names[i], i == 1 ? 8 : 0); assert(object);
        int before = index_calls; assert(PyIndex_Check(object) && index_calls == before);
        assert(PyType_GetSlot(Py_TYPE(object), Py_nb_index) == (void *)index_value);
        PyObject *value = PyNumber_Index(object); assert(value && Py_IS_TYPE(value, &PyLong_Type));
        append(out, value);
        append(out, PyLong_FromLongLong(PyLong_AsLongLong(object)));
        append(out, PyLong_FromLong(PyLong_AsLong(object)));
        append(out, PyLong_FromSsize_t(PyNumber_AsSsize_t(object, PyExc_OverflowError)));
        PyObject *args = PyTuple_Pack(1, object); assert(args);
        Py_ssize_t size = 123; double real = 123;
        assert(PyArg_ParseTuple(args, "n", &size) && PyArg_ParseTuple(args, "d", &real)); Py_DECREF(args);
        append(out, Py_BuildValue("(dnd)", PyFloat_AsDouble(object), size, real)); Py_DECREF(object);
    }
    assert(!PyIndex_Check(rounded = PyFloat_FromDouble(1.0))); Py_DECREF(rounded);
    Py_DECREF(big); Py_DECREF(negative); assert(!PyErr_Occurred()); return out;
}
static PyObject *bad(PyObject *module, PyObject *args) {
    int code; if (!PyArg_ParseTuple(args, "i", &code)) return NULL;
    PyObject *object = NULL, *result = NULL;
    if (code == 0 || code == 2 || code == 6 || code == 7 || code == 9 || code == 12 || code >= 14)
        object = instance(module, "HeapIndex", code == 0 || code == 12 || code == 16 ? 3 : code == 2 ? 4 : code == 9 ? 2 : code == 14 ? 5 : code == 15 ? 1 : 0);
    else if (code == 1) object = PyFloat_FromDouble(1.5);
    else if (code == 5) object = PyLong_FromLong(-1);
    else object = PyLong_FromUnsignedLongLong(ULLONG_MAX);
    if (!object) return NULL;
    switch (code) {
    case 0: case 3: (void)PyLong_AsLongLong(object); break;
    case 1: case 2: case 12: case 14: result = PyNumber_Index(object); break;
    case 4: case 6: (void)PyLong_AsSsize_t(object); break;
    case 5: case 7: (void)PyLong_AsUnsignedLongLong(object); break;
    case 8: (void)PyNumber_AsSsize_t(object, PyExc_ValueError); break;
    case 9: (void)PyNumber_AsSsize_t(object, PyExc_RuntimeError); break;
    case 10: result = PyLong_FromDouble(NAN); break;
    case 11: result = PyLong_FromDouble(INFINITY); break;
    case 15: {
        PyObject *tuple = PyTuple_Pack(1, object); Py_ssize_t size = 123; if (!tuple) break;
        assert(!PyArg_ParseTuple(tuple, "n", &size) && size == 123); Py_DECREF(tuple); break;
    }
    case 16: (void)PyFloat_AsDouble(object); break;
    default: (void)PyLong_AsLong(object); break;
    }
    Py_DECREF(object);
    if (PyErr_Occurred()) { Py_XDECREF(result); return NULL; }
    return result ? result : Py_NewRef(Py_None);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"bad", bad, METH_VARARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef definition = {PyModuleDef_HEAD_INIT, "index_demo", NULL, -1, methods, NULL, NULL, NULL, NULL};
PyMODINIT_FUNC PyInit_index_demo(void) {
    if (PyType_Ready(&IndexType)) return NULL;
    PyObject *module = PyModule_Create(&definition); if (!module) return NULL;
    PyType_Slot slots[] = {{Py_nb_index, (void *)index_value}, {Py_tp_init, (void *)index_init}, {0, NULL}};
    PyType_Spec spec = {"index_demo.HeapIndex", sizeof(IndexObject), 0, 0, slots};
    PyObject *heap = PyType_FromSpec(&spec), *bases = PyTuple_Pack(1, (PyObject *)&IndexType);
    PyType_Slot empty[] = {{0, NULL}}; spec.name = "index_demo.InheritedIndex"; spec.slots = empty;
    PyObject *child = bases ? PyType_FromSpecWithBases(&spec, bases) : NULL; Py_XDECREF(bases);
    if (!heap || !child || PyModule_AddObjectRef(module, "StaticIndex", (PyObject *)&IndexType) ||
        PyModule_AddObjectRef(module, "HeapIndex", heap) || PyModule_AddObjectRef(module, "InheritedIndex", child)) {
        Py_XDECREF(heap); Py_XDECREF(child); Py_DECREF(module); return NULL;
    }
    Py_DECREF(heap); Py_DECREF(child); return module;
}
