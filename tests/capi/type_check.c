#include <Python.h>
#include <structmember.h>
#include <assert.h>
#include <string.h>

static void expected(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *get(PyObject *o, const char *name) { PyObject *v = PyObject_GetAttrString(o, name); assert(v); return v; }
static int broken_init(PyObject *o, PyObject *args, PyObject *kwargs) { (void)o; (void)args; (void)kwargs; return -1; }
static PyObject *foreign_new(PyTypeObject *type, PyObject *args, PyObject *kwargs) { (void)type; (void)args; (void)kwargs; return PyLong_FromLong(42); }
void capi_type_checks(void) {
    PyObject *module = PyImport_ImportModule("capi_demo"); assert(module);
    PyObject *type = get(module, "HeapCounter"), *base = get(module, "Counter");
    assert(PyType_Check(type) && PyType_IsSubtype((PyTypeObject *)type, (PyTypeObject *)base));
    assert(PyType_GetSlot((PyTypeObject *)type, Py_tp_new));
    Py_ssize_t refs = Py_REFCNT(type);
    PyObject *args = Py_BuildValue("(l)", 12L), *object = PyObject_CallObject(type, args); assert(object); Py_DECREF(args);
    assert(Py_REFCNT(type) == refs + 1 && PyObject_TypeCheck(object, (PyTypeObject *)base));
    PyObject *name = get(type, "__name__"); assert(!strcmp(PyUnicode_AsUTF8(name), "HeapCounter")); Py_DECREF(name);
    PyObject *value = PyLong_FromLong(9); assert(!PyObject_SetAttrString(object, "count", value)); Py_DECREF(value);
    value = get(object, "doubled"); assert(PyFloat_AsDouble(value) == 18.0); Py_DECREF(value);
    value = PyLong_FromLong(24); assert(!PyObject_SetAttrString(object, "doubled", value)); Py_DECREF(value);
    value = get(object, "count"); assert(PyLong_AsLong(value) == 12); Py_DECREF(value);
    value = PyUnicode_FromString("owned"); assert(!PyObject_SetAttrString(object, "label", value));
    assert(Py_REFCNT(value) == 2); Py_DECREF(value);
    assert(!PyObject_DelAttrString(object, "label")); assert(!PyObject_GetAttrString(object, "label")); expected(PyExc_AttributeError);
    value = PyLong_FromLong(1); assert(PyObject_SetAttrString(object, "active", value) == -1); expected(PyExc_TypeError); Py_DECREF(value);
    value = PyBool_FromLong(0); assert(!PyObject_SetAttrString(object, "active", value)); Py_DECREF(value);
    value = get(object, "active"); assert(value == Py_False); Py_DECREF(value);
    value = PyLong_FromLong(1); assert(PyObject_SetAttrString(object, "marker", value) == -1); expected(PyExc_AttributeError); Py_DECREF(value);
    PyObject *method = get(object, "increment"); assert(PyCFunction_GetSelf(method) == object);
    assert(PyCFunction_GetFlags(method) == METH_VARARGS && PyCFunction_GetFunction(method));
    PyObject *memory = PyMemoryView_FromObject(object); assert(memory); Py_DECREF(object);
    args = PyTuple_New(0); value = PyObject_CallObject(method, args); assert(value && PyLong_AsLong(value) == 13);
    Py_DECREF(value); Py_DECREF(args); Py_DECREF(method);
    /* A memoryview's lease is now the only owner of the heap instance. */
    assert(Py_REFCNT(type) == refs + 1);
    Py_buffer exported; assert(!PyObject_GetBuffer(memory, &exported, PyBUF_FULL)); Py_DECREF(memory);
    assert(exported.itemsize == 8 && *(double *)exported.buf == 13.0); PyBuffer_Release(&exported);
    assert(Py_REFCNT(type) == refs);
    value = PyUnicode_FromString("constant"); assert(!PyObject_SetAttrString(type, "custom", value)); Py_DECREF(value);
    args = PyTuple_New(0); object = PyObject_CallObject(type, args); assert(object); Py_DECREF(args);
    value = get(object, "custom"); assert(!strcmp(PyUnicode_AsUTF8(value), "constant")); Py_DECREF(value); Py_DECREF(object);
    Py_DECREF(type); Py_DECREF(base); Py_DECREF(module);
    /* Heap metadata must not reference the caller's specification buffers. */
    char spec_name[] = "native.Independent", doc[] = "Owned documentation";
    PyType_Slot slots[] = {{Py_tp_doc, doc}, {0, NULL}};
    PyType_Spec spec = {spec_name, sizeof(PyObject), 0, Py_TPFLAGS_DEFAULT, slots};
    type = PyType_FromSpec(&spec); assert(type); memset(spec_name, 'x', sizeof(spec_name) - 1); memset(doc, 'y', sizeof(doc) - 1);
    name = get(type, "__name__"); assert(!strcmp(PyUnicode_AsUTF8(name), "Independent")); Py_DECREF(name);
    name = get(type, "__doc__"); assert(!strcmp(PyUnicode_AsUTF8(name), "Owned documentation")); Py_DECREF(name);
    object = PyObject_CallObject(type, NULL); assert(object); assert(Py_REFCNT(type) == 2);
    Py_DECREF(type); Py_DECREF(object);
    /* A heap child retains its heap base after all creating refs are gone. */
    PyType_Slot empty_slots[] = {{0, NULL}};
    spec = (PyType_Spec){"native.Parent", sizeof(PyObject), 0, Py_TPFLAGS_BASETYPE, empty_slots};
    base = PyType_FromSpec(&spec); assert(base);
    PyObject *bases = PyTuple_Pack(1, base); assert(bases);
    spec = (PyType_Spec){"native.Child", sizeof(PyObject), 0, 0, empty_slots};
    type = PyType_FromSpecWithBases(&spec, bases); Py_DECREF(bases); assert(type);
    assert(Py_REFCNT(base) == 2); Py_DECREF(base);
    object = PyObject_New(PyObject, (PyTypeObject *)type); assert(object);
    Py_DECREF(type); Py_DECREF(object);
    /* Failed initialization releases its allocated instance and type ref. */
    PyType_Slot failure_slots[] = {{Py_tp_init, (void *)broken_init}, {0, NULL}};
    spec = (PyType_Spec){"native.Broken", sizeof(PyObject), 0, Py_TPFLAGS_DEFAULT, failure_slots};
    type = PyType_FromSpec(&spec); assert(type); assert(!PyObject_CallObject(type, NULL)); expected(PyExc_SystemError); assert(Py_REFCNT(type) == 1); Py_DECREF(type);
    PyType_Slot foreign_slots[] = {{Py_tp_new, (void *)foreign_new}, {Py_tp_init, (void *)broken_init}, {0, NULL}};
    spec = (PyType_Spec){"native.Foreign", sizeof(PyObject), 0, Py_TPFLAGS_DEFAULT, foreign_slots};
    type = PyType_FromSpec(&spec); assert(type); value = PyObject_CallObject(type, NULL); assert(value && PyLong_AsLong(value) == 42); Py_DECREF(value); Py_DECREF(type);
    /* Invalid layouts, unsupported slots and cycles fail before allocation. */
    PyTypeObject cycle = {PyVarObject_HEAD_INIT(NULL, 0) .tp_name = "native.Cycle", .tp_basicsize = sizeof(PyObject)};
    cycle.tp_base = &cycle; assert(PyType_Ready(&cycle) == -1); expected(PyExc_TypeError); assert(!(cycle.tp_flags & Py_TPFLAGS_READYING));
    PyMemberDef invalid[] = {{"bad", T_LONG, sizeof(PyObject) - 1, 0, NULL}, {NULL, 0, 0, 0, NULL}};
    PyTypeObject bad = {PyVarObject_HEAD_INIT(NULL, 0) .tp_name = "native.Bad", .tp_basicsize = sizeof(PyObject), .tp_members = invalid};
    assert(PyType_Ready(&bad) == -1); expected(PyExc_TypeError);
    PyType_Slot gc_slots[] = {{0, NULL}};
    spec = (PyType_Spec){"native.GC", sizeof(PyObject), 0, Py_TPFLAGS_HAVE_GC, gc_slots};
    assert(!PyType_FromSpec(&spec)); expected(PyExc_NotImplementedError);
    spec.flags = Py_TPFLAGS_READY;
    assert(!PyType_FromSpec(&spec)); expected(PyExc_NotImplementedError);
    PyType_Slot unknown[] = {{9999, (void *)1}, {0, NULL}};
    spec = (PyType_Spec){"native.Unknown", sizeof(PyObject), 0, 0, unknown};
    assert(!PyType_FromSpec(&spec)); expected(PyExc_NotImplementedError);
    assert(!PyErr_Occurred());
}
