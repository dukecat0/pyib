#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>

typedef struct { PyObject_HEAD int mode; Py_ssize_t index; long last; } Sample;
static int iter_calls;
static PyObject *counted_iter(PyObject *o) { iter_calls++; return Py_NewRef(o); }
static int init(PyObject *o, PyObject *args, PyObject *kw) {
    (void)kw; return PyArg_ParseTuple(args, "i", &((Sample *)o)->mode) ? 0 : -1;
}
static Py_ssize_t length(PyObject *o) {
    int mode = ((Sample *)o)->mode;
    if (mode == 1) { PyErr_SetString(PyExc_ValueError, "length failed"); return -1; }
    return mode == 2 ? 0 : 3;
}
static Py_ssize_t maplength(PyObject *o) { (void)o; return 7; }
static PyObject *item(PyObject *o, Py_ssize_t index) {
    if (((Sample *)o)->mode == 3) { PyErr_SetString(PyExc_ValueError, "item failed"); return NULL; }
    if (index < 0 || index >= 3) { PyErr_SetString(PyExc_IndexError, "end"); return NULL; }
    return PyLong_FromSsize_t(index + 10);
}
static int assign(PyObject *o, Py_ssize_t index, PyObject *value) {
    ((Sample *)o)->last = value ? PyLong_AsLong(value) + (long)index : -(long)index;
    return PyErr_Occurred() ? -1 : 0;
}
static PyObject *subscript(PyObject *o, PyObject *key) {
    (void)o; long i = PyLong_AsLong(key); return PyErr_Occurred() ? NULL : PyLong_FromLong(100 + i);
}
static int mapassign(PyObject *o, PyObject *key, PyObject *value) {
    long i = PyLong_AsLong(key); if (PyErr_Occurred()) return -1;
    ((Sample *)o)->last = value ? 1000 + i + PyLong_AsLong(value) : -1000 + i;
    return PyErr_Occurred() ? -1 : 0;
}
static int truth(PyObject *o) {
    if (((Sample *)o)->mode == 4) { PyErr_SetString(PyExc_ValueError, "truth failed"); return -1; }
    return ((Sample *)o)->mode != 2;
}
static PyObject *next(PyObject *o) {
    Sample *s = (Sample *)o;
    if (s->mode == 5) { PyErr_SetString(PyExc_ValueError, "next failed"); return NULL; }
    if (s->index == 2) { PyErr_SetString(PyExc_StopIteration, "end"); return NULL; }
    return PyLong_FromSsize_t(s->index++ + 20);
}
static PyObject *baditer(PyObject *o) { (void)o; return Py_NewRef(Py_None); }
static PySequenceMethods sequence = {.sq_length = length, .sq_item = item, .sq_ass_item = assign};
static PyTypeObject SampleType = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "protocol_demo.Sample", .tp_basicsize = sizeof(Sample), .tp_as_sequence = &sequence,
    .tp_flags = Py_TPFLAGS_DEFAULT | Py_TPFLAGS_BASETYPE, .tp_new = PyType_GenericNew, .tp_init = init
};
static PyObject *make(PyObject *m, const char *name, int mode) {
    PyObject *type = PyObject_GetAttrString(m, name); assert(type);
    PyObject *o = PyObject_CallFunction(type, "i", mode); Py_DECREF(type); assert(o); return o;
}
static void append(PyObject *out, PyObject *v) { assert(v && !PyList_Append(out, v)); Py_DECREF(v); }
static void num(PyObject *out, long n) { assert(!PyErr_Occurred()); append(out, PyLong_FromLong(n)); }
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *model(PyObject *module, PyObject *ignored) {
    (void)ignored; PyObject *out = PyList_New(0); assert(out);
    const char *names[] = {"Sample", "Heap", "Inherited", "Dual", "Truthy"};
    for (int j = 0; j < 5; j++) {
        PyObject *o = make(module, names[j], 0), *key = PyLong_FromLong(-1); assert(key);
        append(out, Py_BuildValue("(nnnii)", PyObject_Size(o), PySequence_Size(o),
            PyObject_Size(o), PySequence_Check(o), PyMapping_Check(o)));
        append(out, PySequence_GetItem(o, -1)); append(out, PyObject_GetItem(o, key));
        assert(!PySequence_SetItem(o, -1, Py_True)); num(out, ((Sample *)o)->last);
        assert(!PyObject_SetItem(o, key, Py_True)); num(out, ((Sample *)o)->last);
        assert(!PyObject_DelItem(o, key)); num(out, ((Sample *)o)->last);
        append(out, PySequence_List(o)); append(out, PySequence_Tuple(o));
        num(out, PySequence_Contains(o, key));
        PyObject *ten = PyLong_FromLong(10); num(out, PySequence_Contains(o, ten)); Py_DECREF(ten);
        PyObject *fast = PySequence_Fast(o, "expected iterable"); assert(fast);
        assert(PySequence_Fast_ITEMS(fast)[1] == PySequence_Fast_GET_ITEM(fast, 1));
        num(out, PySequence_Fast_GET_SIZE(fast)); Py_DECREF(fast);
        PyObject *classes = PyTuple_Pack(2, Py_None, (PyObject *)&SampleType); assert(classes);
        assert(PyObject_IsInstance(o, classes) == -1); expect(PyExc_TypeError); Py_DECREF(classes);
        classes = PyTuple_Pack(2, (PyObject *)&SampleType, Py_None); assert(classes);
        num(out, PyObject_IsInstance(o, classes)); num(out, PyObject_IsSubclass((PyObject *)Py_TYPE(o), classes)); Py_DECREF(classes);
        assert(PyType_GetSlot(Py_TYPE(o), Py_sq_item) == (void *)item);
        num(out, PyObject_IsTrue(o)); num(out, PyObject_Not(o));
        PyObject *type = PyObject_Type(o); assert(type == (PyObject *)Py_TYPE(o)); Py_DECREF(type);
        Py_DECREF(key); Py_DECREF(o);
    }
    PyObject *dual = make(module, "Dual", 0); num(out, PyMapping_Size(dual)); Py_DECREF(dual);
    PyObject *empty = make(module, "Sample", 2); num(out, PyObject_IsTrue(empty)); Py_DECREF(empty);
    empty = make(module, "Truthy", 2); num(out, PyObject_IsTrue(empty)); Py_DECREF(empty);
    PyObject *list = Py_BuildValue("[iii]", 1, 2, 3), *key = PyLong_FromLong(-1); assert(list && key);
    append(out, PyObject_GetItem(list, key)); assert(!PyObject_SetItem(list, key, Py_True));
    append(out, PySequence_List(list)); assert(!PyObject_DelItem(list, key)); append(out, PySequence_Tuple(list));
    PyObject *fast = PySequence_Fast(list, "list"); assert(fast == list); Py_DECREF(fast);
    PyObject *it = PyObject_GetIter(list); assert(it && PyIter_Check(it));
    Py_DECREF(list); append(out, PyIter_Next(it)); append(out, PyIter_Next(it));
    assert(!PyIter_Next(it) && !PyErr_Occurred()); assert(!PyIter_Next(it) && !PyErr_Occurred()); Py_DECREF(it);
    PyObject *text = PyUnicode_FromString("a\xc3\xa9\xf0\x9f\x98\x80"); assert(text);
    append(out, PySequence_List(text)); append(out, PyObject_GetItem(text, key));
    PyObject *part = PyUnicode_FromString("\xc3\xa9\xf0\x9f\x98\x80"); num(out, PySequence_Contains(text, part)); Py_DECREF(part); Py_DECREF(text);
    PyObject *bytes = PyBytes_FromStringAndSize("a\0b", 3), *zero = PyLong_FromLong(0); assert(bytes && zero);
    num(out, PySequence_Contains(bytes, zero)); append(out, PySequence_List(bytes)); Py_DECREF(bytes); Py_DECREF(zero);
    PyObject *dict = PyDict_New(); assert(dict);
    assert(!PyMapping_SetItemString(dict, "one", Py_True) && !PyMapping_SetItemString(dict, "two", Py_False));
    append(out, PyMapping_GetItemString(dict, "one"));
    append(out, PyDict_Keys(dict)); append(out, PyDict_Values(dict)); append(out, PyDict_Items(dict));
    PyObject *copy = PyDict_Copy(dict); assert(copy); assert(!PyDict_DelItemString(copy, "one")); append(out, PyDict_Keys(copy));
    PyErr_SetString(PyExc_ValueError, "preserved"); assert(PyDict_GetItem(dict, Py_None) == NULL); expect(PyExc_ValueError);
    PyObject *keys = PySequence_List(dict); append(out, keys);
    it = PyObject_GetIter(dict); assert(it); assert(!PyDict_SetItemString(dict, "third", Py_None));
    assert(!PyIter_Next(it)); expect(PyExc_RuntimeError); Py_DECREF(it);
    PyDict_Clear(dict); num(out, PyDict_Size(dict)); num(out, PyDict_Size(copy)); Py_DECREF(copy); Py_DECREF(dict);
    PyObject *custom = make(module, "Iterator", 0); append(out, PySequence_List(custom)); Py_DECREF(custom);
    custom = make(module, "Iterator", 0); int before_iter = iter_calls;
    append(out, PySequence_Fast(custom, "expected iterable"));
    assert(iter_calls == before_iter + 2); Py_DECREF(custom);
    PyObject *name = PyUnicode_FromString("missing"), *found = (PyObject *)1; assert(name);
    assert(_PyObject_LookupAttr(module, name, &found) == 0 && !found && !PyErr_Occurred());
    num(out, PyObject_HasAttr(module, name)); num(out, PyObject_HasAttrString(module, "Sample")); Py_DECREF(name);
    Py_DECREF(key); assert(!PyErr_Occurred()); return out;
}
static PyObject *errors(PyObject *module, PyObject *ignored) {
    (void)ignored;
    PyObject *o = make(module, "Sample", 1); assert(PyObject_Size(o) == -1); expect(PyExc_ValueError); Py_DECREF(o);
    o = make(module, "Sample", 3); assert(!PySequence_List(o)); expect(PyExc_ValueError); Py_DECREF(o);
    o = make(module, "Truthy", 4); assert(PyObject_IsTrue(o) == -1); expect(PyExc_ValueError); Py_DECREF(o);
    o = make(module, "Iterator", 5); assert(!PyIter_Next(o)); expect(PyExc_ValueError); Py_DECREF(o);
    o = make(module, "BadIterator", 0); assert(!PyObject_GetIter(o)); expect(PyExc_TypeError); Py_DECREF(o);
    assert(PyObject_IsSubclass(Py_True, (PyObject *)&PyLong_Type) == -1); expect(PyExc_TypeError);
    assert(PyObject_IsInstance(Py_True, Py_None) == -1); expect(PyExc_TypeError);
    assert(!PySequence_Fast(Py_None, "expected iterable")); expect(PyExc_TypeError);
    assert(!PyObject_GetItem(Py_None, Py_True)); expect(PyExc_TypeError);
    PyObject *dict = PyDict_New(); assert(dict); assert(!PyMapping_GetItemString(dict, "absent")); expect(PyExc_KeyError);
    assert(PyDict_DelItemString(dict, "absent") == -1); expect(PyExc_KeyError); Py_DECREF(dict);
    PyObject *list = PyList_New(0); assert(list); assert(!PyObject_GetItem(list, Py_None)); expect(PyExc_TypeError);
    assert(!PySequence_GetItem(list, -1)); expect(PyExc_IndexError); Py_DECREF(list);
    return PyLong_FromLong(13);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="protocol_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_protocol_demo(void) {
    if (PyType_Ready(&SampleType)) return NULL;
    PyObject *m = PyModule_Create(&def); if (!m) return NULL;
    assert(!PyModule_AddObjectRef(m, "Sample", (PyObject *)&SampleType));
    PyObject *bases = PyTuple_Pack(1, (PyObject *)&SampleType); assert(bases);
    PyType_Slot heap_slots[] = {{Py_sq_length, length}, {0, NULL}};
    PyType_Slot inherit_slots[] = {{0, NULL}};
    PyType_Slot dual_slots[] = {{Py_mp_length, maplength}, {Py_mp_subscript, subscript}, {Py_mp_ass_subscript, mapassign}, {0, NULL}};
    PyType_Slot truth_slots[] = {{Py_nb_bool, truth}, {0, NULL}};
    PyType_Slot iter_slots[] = {{Py_tp_iter, counted_iter}, {Py_tp_iternext, next}, {Py_tp_init, init}, {Py_tp_new, PyType_GenericNew}, {0, NULL}};
    PyType_Slot bad_slots[] = {{Py_tp_iter, baditer}, {Py_tp_init, init}, {Py_tp_new, PyType_GenericNew}, {0, NULL}};
    PyType_Slot *slots[] = {heap_slots, inherit_slots, dual_slots, truth_slots, iter_slots, bad_slots};
    const char *short_names[] = {"Heap", "Inherited", "Dual", "Truthy", "Iterator", "BadIterator"};
    const char *full_names[] = {"protocol_demo.Heap", "protocol_demo.Inherited", "protocol_demo.Dual", "protocol_demo.Truthy", "protocol_demo.Iterator", "protocol_demo.BadIterator"};
    for (int i = 0; i < 6; i++) {
        PyType_Spec spec = {full_names[i], sizeof(Sample), 0, Py_TPFLAGS_DEFAULT | Py_TPFLAGS_BASETYPE, slots[i]};
        PyObject *type = i < 4 ? PyType_FromSpecWithBases(&spec, bases) : PyType_FromSpec(&spec); assert(type);
        assert(!PyModule_AddObject(m, short_names[i], type));
    }
    Py_DECREF(bases); return m;
}
