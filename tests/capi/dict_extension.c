#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>

static void append(PyObject *out, PyObject *value) { assert(value && !PyList_Append(out, value)); Py_DECREF(value); }
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static void snapshot(PyObject *out, PyObject *dict) { append(out, PyDict_Items(dict)); }
typedef struct { PyObject_HEAD int value, mode; } Key;
static int hashes, comparisons, destroyed;
static PyObject *victim;
static Py_hash_t hash(PyObject *object) {
    Key *o = (Key *)object; hashes++;
    if (o->mode == 1) { PyErr_SetString(PyExc_ValueError, "hash refused"); return -1; }
    if (o->mode == 3) { o->mode = 0; assert(victim); PyDict_Clear(victim); }
    return 17;
}
static PyObject *compare(PyObject *a, PyObject *b, int op) {
    if (Py_TYPE(a) != Py_TYPE(b) || (op != Py_EQ && op != Py_NE)) Py_RETURN_NOTIMPLEMENTED;
    Key *o = (Key *)a; comparisons++;
    if (o->mode == 2) { PyErr_SetString(PyExc_RuntimeError, "comparison refused"); return NULL; }
    if (o->mode == 4) {
        o->mode = 0; assert(victim); PyDict_Clear(victim);
        assert(!PyDict_SetItemString(victim, "replacement", Py_True));
        assert(!PyDict_SetItemString(victim, "additional", Py_False));
    }
    return PyBool_FromLong((o->value == ((Key *)b)->value) == (op == Py_EQ));
}
static void destroy_key(PyObject *object) {
    if (((Key *)object)->mode == 5) {
        assert(victim && !PyDict_GET_SIZE(victim));
        assert(!PyDict_SetItemString(victim, "from destructor", Py_True)); destroyed++;
    }
    Py_TYPE(object)->tp_free(object);
}
static PyTypeObject KeyType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="dict_demo.Key", .tp_basicsize=sizeof(Key), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_hash=hash, .tp_richcompare=compare, .tp_dealloc=destroy_key};
static PyObject *key(int value, int mode) {
    Key *o = (Key *)PyObject_CallNoArgs((PyObject *)&KeyType); assert(o); o->value = value; o->mode = mode; return (PyObject *)o;
}
typedef struct { PyObject_HEAD Py_ssize_t index; int pairs; } FailingIterator;
static PyObject *failing_next(PyObject *object) {
    FailingIterator *o = (FailingIterator *)object;
    if (!o->index++) return o->pairs ? Py_BuildValue("(si)", "partial", 1) : PyUnicode_FromString("a");
    PyErr_SetString(PyExc_RuntimeError, "iterator refused"); return NULL;
}
static PyTypeObject IteratorType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="dict_demo.Iterator", .tp_basicsize=sizeof(FailingIterator), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_iter=PyObject_SelfIter, .tp_iternext=failing_next};
typedef struct { PyObject_HEAD PyObject *data; int mode; } Mapping;
static int key_calls, get_calls;
static PyObject *keys(PyObject *object, PyObject *ignored) {
    (void)ignored; Mapping *o = (Mapping *)object; key_calls++;
    if (o->mode == 1) { PyErr_SetString(PyExc_ValueError, "keys refused"); return NULL; }
    if (o->mode == 2) return PyLong_FromLong(42);
    if (o->mode == 4) return PyObject_CallNoArgs((PyObject *)&IteratorType);
    PyObject *list = PyDict_Keys(o->data); if (!list) return NULL;
    PyObject *iterator = PyObject_GetIter(list); Py_DECREF(list); return iterator;
}
static PyObject *get(PyObject *object, PyObject *k) {
    Mapping *o = (Mapping *)object; get_calls++;
    if (o->mode == 3 || (o->mode == 5 && !PyUnicode_CompareWithASCIIString(k, "b"))) {
        PyErr_SetString(PyExc_LookupError, "getitem refused"); return NULL;
    }
    return PyObject_GetItem(o->data, k);
}
static void destroy_mapping(PyObject *object) { Py_XDECREF(((Mapping *)object)->data); Py_TYPE(object)->tp_free(object); }
static PyMappingMethods mapping = {.mp_subscript=get};
static PyMethodDef mapping_methods[] = {{"keys", keys, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyTypeObject MappingType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="dict_demo.Mapping", .tp_basicsize=sizeof(Mapping), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_as_mapping=&mapping, .tp_methods=mapping_methods, .tp_dealloc=destroy_mapping};
static PyObject *make_mapping(PyObject *data, int mode) {
    Mapping *o = (Mapping *)PyObject_CallNoArgs((PyObject *)&MappingType); assert(o);
    o->data = Py_NewRef(data); o->mode = mode; return (PyObject *)o;
}
static PyObject *model(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored; PyObject *out = PyList_New(0); assert(out);
    PyObject *d = PyDict_New(), *k = PyUnicode_FromString("first"), *value = PyList_New(0); assert(d && k && value);
    Py_ssize_t before = Py_REFCNT(value);
    assert(PyDict_SetDefault(d, k, value) == value && Py_REFCNT(value) == before + 1);
    PyObject *unused = PyList_New(0); assert(unused); before = Py_REFCNT(value);
    assert(PyDict_SetDefault(d, k, unused) == value && Py_REFCNT(value) == before && Py_REFCNT(unused) == 1);
    Py_DECREF(unused); snapshot(out, d);
    Py_DECREF(value); before = Py_REFCNT(PyDict_GetItemWithError(d, k));
    value = _PyDict_Pop(d, k, NULL); assert(value && Py_REFCNT(value) == before);
    append(out, value); append(out, PyLong_FromSsize_t(PyDict_GET_SIZE(d)));
    value = PyList_New(0); assert(value); before = Py_REFCNT(value);
    PyObject *found = _PyDict_Pop(d, k, value); assert(found == value && Py_REFCNT(value) == before + 1);
    Py_DECREF(found); Py_DECREF(value); Py_DECREF(k);
    k = key(1, 0); hashes = 0;
    assert(PyDict_SetDefault(d, k, Py_True) == Py_True && hashes == 1);
    assert(PyDict_SetDefault(d, k, Py_False) == Py_True && hashes == 2);
    append(out, PyLong_FromLong(hashes)); hashes = 0;
    found = _PyDict_Pop(d, k, NULL); assert(found == Py_True && hashes == 1); append(out, found);
    ((Key *)k)->mode = 1; hashes = 0;
    assert(_PyDict_Pop(d, k, Py_False) == Py_False && !hashes); /* Empty: no hash callback. */
    ((Key *)k)->mode = 0; assert(!PyDict_SetItem(d, k, Py_True));
    PyObject *source = PyDict_Copy(d), *target = PyDict_New(); assert(source && target);
    ((Key *)k)->mode = 1; hashes = 0;
    assert(!PyDict_Merge(target, source, 0) && !hashes && PyDict_Size(target) == 1);
    assert(!PyDict_Update(target, source) && !hashes);
    assert(!PyDict_Merge(target, target, 1) && !hashes);
    append(out, PyLong_FromSsize_t(PyDict_Size(target))); ((Key *)k)->mode = 0;
    PyDict_Clear(target); Py_DECREF(target); Py_DECREF(source); PyDict_Clear(d); Py_DECREF(k);
    k = key(1, 0); PyObject *collision = key(2, 0);
    assert(!PyDict_SetItem(d, k, Py_True) && !PyDict_SetItem(d, collision, Py_False));
    ((Key *)k)->mode = 2; target = PyDict_New(); assert(target); comparisons = 0;
    assert(!PyDict_Update(target, d) && !comparisons && PyDict_Size(target) == 2);
    append(out, PyLong_FromSsize_t(PyDict_Size(target))); ((Key *)k)->mode = 0;
    Py_DECREF(k); Py_DECREF(collision); Py_DECREF(target); PyDict_Clear(d);
    source = Py_BuildValue("{sisisi}", "b", 2, "a", 3, "c", 4); assert(source);
    assert(!PyDict_SetItemString(d, "a", Py_True));
    assert(!PyDict_Merge(d, source, 0)); snapshot(out, d);
    assert(!PyDict_Merge(d, source, -7)); snapshot(out, d); /* Any nonzero flag replaces. */
    PyDict_Clear(d); PyObject *m = make_mapping(source, 0); key_calls = get_calls = 0;
    assert(!PyDict_SetItemString(d, "a", Py_False));
    assert(!PyDict_Merge(d, m, 0) && key_calls == 1 && get_calls == 2); snapshot(out, d);
    assert(!PyDict_Update(d, m) && key_calls == 2 && get_calls == 5); snapshot(out, d); Py_DECREF(m);
    m = make_mapping(source, 3); /* Existing keys skip __getitem__ with override=0. */
    assert(!PyDict_Merge(d, m, 0)); Py_DECREF(m); Py_DECREF(source);
    PyObject *pairs = Py_BuildValue("[(si)(si)(si)]", "x", 1, "y", 2, "x", 3); assert(pairs);
    PyDict_Clear(d); assert(!PyDict_MergeFromSeq2(d, pairs, 0)); snapshot(out, d);
    assert(!PyDict_MergeFromSeq2(d, pairs, 1)); snapshot(out, d);
    PyObject *it = PyObject_GetIter(pairs); assert(it); PyDict_Clear(d);
    assert(!PyDict_MergeFromSeq2(d, it, 1)); snapshot(out, d); Py_DECREF(it); Py_DECREF(pairs);
    pairs = Py_BuildValue("[ys]", "ab", "xy"); assert(pairs); PyDict_Clear(d);
    assert(!PyDict_MergeFromSeq2(d, pairs, 1)); snapshot(out, d); Py_DECREF(pairs);
    pairs = PyList_New(0); assert(!PyDict_MergeFromSeq2(d, pairs, 1)); Py_DECREF(pairs);
    PyObject *pair = Py_BuildValue("[si]", "iterator pair", 9); assert(pair); it = PyObject_GetIter(pair); assert(it);
    pairs = PyTuple_Pack(1, it); Py_DECREF(it); Py_DECREF(pair);
    assert(!PyDict_MergeFromSeq2(d, pairs, 1)); snapshot(out, d); Py_DECREF(pairs);
    /* A hash callback can clear the dictionary before insertion. */
    victim = d; k = key(2, 3); assert(PyDict_SetDefault(d, k, Py_True) == Py_True);
    assert(PyDict_Size(d) == 1); append(out, PyLong_FromSsize_t(PyDict_Size(d))); Py_DECREF(k); PyDict_Clear(d);
    /* Pop transfers the value before a removed key's destructor reenters. */
    k = key(3, 5); assert(!PyDict_SetItem(d, k, Py_True)); Py_DECREF(k);
    k = key(3, 0); destroyed = 0; found = _PyDict_Pop(d, k, NULL); assert(found == Py_True && destroyed == 1);
    Py_DECREF(found); Py_DECREF(k); snapshot(out, d); victim = NULL;
    Py_DECREF(d); assert(!PyErr_Occurred()); return out;
}
static PyObject *errors(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored;
    PyObject *d = PyDict_New(), *k = PyUnicode_FromString("missing"); assert(d && k);
    assert(!_PyDict_Pop(d, k, NULL) && PyErr_ExceptionMatches(PyExc_KeyError));
    PyObject *type, *value, *tb; PyErr_Fetch(&type, &value, &tb); PyErr_NormalizeException(&type, &value, &tb);
    PyObject *args = PyObject_GetAttrString(value, "args"); assert(args && PyTuple_GetItem(args, 0) == k);
    Py_DECREF(args); Py_DECREF(type); Py_DECREF(value); Py_XDECREF(tb); Py_DECREF(k);
    k = key(1, 1); assert(!PyDict_SetDefault(d, k, Py_True)); expect(PyExc_ValueError);
    assert(!PyDict_SetItemString(d, "keep", Py_True));
    assert(!_PyDict_Pop(d, k, Py_False)); expect(PyExc_ValueError); Py_DECREF(k);
    PyObject *list = PyList_New(0); assert(list);
    assert(!PyDict_SetDefault(d, list, Py_True)); expect(PyExc_TypeError);
    assert(!_PyDict_Pop(d, list, Py_False)); expect(PyExc_TypeError); Py_DECREF(list);
    PyDict_Clear(d); k = key(1, 2); assert(!PyDict_SetItem(d, k, Py_True));
    PyObject *other = key(2, 0); assert(!PyDict_SetDefault(d, other, Py_False)); expect(PyExc_RuntimeError);
    assert(!_PyDict_Pop(d, other, Py_False)); expect(PyExc_RuntimeError); Py_DECREF(k); Py_DECREF(other); PyDict_Clear(d);
    PyObject *data = Py_BuildValue("{sisi}", "a", 1, "b", 2); assert(data);
    for (int mode = 1; mode <= 5; mode++) {
        PyObject *m = make_mapping(data, mode);
        assert(PyDict_Update(d, m) == -1); expect(mode == 1 ? PyExc_ValueError : mode == 2 ? PyExc_TypeError : mode == 3 || mode == 5 ? PyExc_LookupError : PyExc_RuntimeError);
        assert(PyDict_Size(d) == (mode == 5 ? 1 : 0));
        if (mode == 5) assert(PyDict_GetItemString(d, "a"));
        PyDict_Clear(d); Py_DECREF(m);
    }
    Py_DECREF(data);
    PyObject *pairs = Py_BuildValue("[(si)(iii)]", "applied", 1, 1, 2, 3); assert(pairs);
    assert(PyDict_MergeFromSeq2(d, pairs, 1) == -1); expect(PyExc_ValueError);
    assert(PyDict_Size(d) == 1 && PyDict_GetItemString(d, "applied")); Py_DECREF(pairs); PyDict_Clear(d);
    pairs = Py_BuildValue("[i]", 3); assert(PyDict_MergeFromSeq2(d, pairs, 1) == -1); expect(PyExc_TypeError); Py_DECREF(pairs);
    pairs = PyList_New(0); assert(PyDict_Update(d, pairs) == -1); expect(PyExc_AttributeError); Py_DECREF(pairs);
    pairs = PyObject_CallNoArgs((PyObject *)&IteratorType); assert(pairs); ((FailingIterator *)pairs)->pairs = 1;
    assert(PyDict_MergeFromSeq2(d, pairs, 1) == -1); expect(PyExc_RuntimeError);
    assert(PyDict_Size(d) == 1 && PyDict_GetItemString(d, "partial")); Py_DECREF(pairs); PyDict_Clear(d);
    /* A comparison mutates the active merge source. */
    k = key(1, 4); other = key(2, 0); assert(!PyDict_SetItem(d, k, Py_True));
    PyObject *source = PyDict_New(); assert(source && !PyDict_SetItem(source, other, Py_False)); victim = source;
    assert(PyDict_Merge(d, source, 1) == -1); expect(PyExc_RuntimeError); victim = NULL;
    Py_DECREF(source); Py_DECREF(k); Py_DECREF(other); PyDict_Clear(d);
    PyErr_BadInternalCall(); expect(PyExc_SystemError);
    void (*bad_call)(void) = &PyErr_BadInternalCall; bad_call(); expect(PyExc_SystemError);
    Py_DECREF(d); assert(!PyErr_Occurred()); return PyLong_FromLong(19);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="dict_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_dict_demo(void) {
    if (PyType_Ready(&KeyType) || PyType_Ready(&IteratorType) || PyType_Ready(&MappingType)) return NULL;
    return PyModule_Create(&def);
}
