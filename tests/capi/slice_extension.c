#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>

/* Reentrant index/conversion callbacks run before final bounds adjustment. */
static PyObject *target;
static int iteration;
static PyObject *resize_index(PyObject *o) {
    (void)o; PyObject *values = Py_BuildValue("[ii]", 6, 7); assert(values);
    assert(!PyList_SetSlice(target, 0, PY_SSIZE_T_MAX, values)); Py_DECREF(values);
    return PyLong_FromLong(0);
}
static PyNumberMethods index_number = {.nb_index=resize_index};
static PyTypeObject Index = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="slice_demo.Index", .tp_basicsize=sizeof(PyObject), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_as_number=&index_number};
static PyObject *resize_next(PyObject *o) {
    (void)o;
    if (iteration == 2) return NULL;
    if (iteration == 0) {
        PyObject *values = Py_BuildValue("[iiii]", 7, 8, 9, 10); assert(values);
        assert(!PyList_SetSlice(target, 0, PY_SSIZE_T_MAX, values)); Py_DECREF(values);
    }
    return PyLong_FromLong(20 + iteration++);
}
static PyTypeObject Resizer = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="slice_demo.Resizer", .tp_basicsize=sizeof(PyObject), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_iter=PyObject_SelfIter, .tp_iternext=resize_next};

static void append(PyObject *list, PyObject *value) { assert(value && !PyList_Append(list, value)); Py_DECREF(value); }
static PyObject *make_slice(Py_ssize_t low, Py_ssize_t high, Py_ssize_t step, int omitted) {
    PyObject *a = PyLong_FromSsize_t(low), *b = PyLong_FromSsize_t(high), *c = PyLong_FromSsize_t(step); assert(a && b && c);
    PyObject *s = PySlice_New(omitted & 1 ? NULL : a, omitted & 2 ? NULL : b, omitted & 4 ? NULL : c);
    Py_DECREF(a); Py_DECREF(b); Py_DECREF(c); assert(s); return s;
}
static PyObject *model(PyObject *m, PyObject *ignored) {
    (void)m; (void)ignored; PyObject *out = PyList_New(0); assert(out);
    const Py_ssize_t bounds[] = {PY_SSIZE_T_MIN, -20, -5, -1, 0, 1, 4, 20, PY_SSIZE_T_MAX};
    const Py_ssize_t steps[] = {-PY_SSIZE_T_MAX, -3, -1, 1, 2, PY_SSIZE_T_MAX};
    /* Return every normalized result, not just a checksum. */
    for (int i = 0; i < 9; i++) for (int j = 0; j < 9; j++) for (int k = 0; k < 6; k++) {
        PyObject *s = make_slice(bounds[i], bounds[j], steps[k], (i + j + k) % 8);
        Py_ssize_t a, b, c, n; assert(!PySlice_GetIndicesEx(s, 5, &a, &b, &c, &n));
        char text[64]; PyOS_snprintf(text, sizeof(text), "%td", c);
        append(out, Py_BuildValue("(nnsn)", a, b, text, n)); Py_DECREF(s);
    }
    PyObject *list = Py_BuildValue("[iiiii]", 0, 1, 2, 3, 4), *tuple = PySequence_Tuple(list); assert(list && tuple);
    PyObject *text = PyUnicode_FromStringAndSize("a\xc3\xa9\xf0\x9f\x98\x80\0", 8);
    PyObject *bytes = PyBytes_FromStringAndSize("a\0bc", 4); assert(text && bytes);
    for (int i = 0; i < 6; i++) {
        PyObject *s = make_slice(-10, 10, steps[i], 3);
        append(out, PyObject_GetItem(list, s)); append(out, PyObject_GetItem(tuple, s));
        PyObject *sub = PyObject_GetItem(text, s); assert(sub); append(out, sub);
        sub = PyObject_GetItem(bytes, s); assert(sub); append(out, PySequence_List(sub)); Py_DECREF(sub);
        Py_DECREF(s);
    }
    append(out, PyList_GetSlice(list, -2, 20)); append(out, PySequence_GetSlice(list, -2, 20));
    append(out, PySequence_GetSlice(list, -6, -1)); append(out, PySequence_GetSlice(list, 4, 2));
    PyObject *replacement = Py_BuildValue("(ii)", 7, 8); assert(replacement);
    assert(!PyList_SetSlice(list, 1, 3, replacement)); append(out, PySequence_Tuple(list));
    assert(!PyList_SetSlice(list, 1, 2, list)); append(out, PySequence_Tuple(list));
    assert(!PySequence_DelSlice(list, -4, -2)); append(out, PySequence_Tuple(list));
    PyObject *s = make_slice(0, 0, -2, 3);
    Py_ssize_t a, b, c, n; assert(!PySlice_GetIndicesEx(s, PyList_Size(list), &a, &b, &c, &n));
    PyObject *extended = PyList_New(n); assert(extended);
    for (Py_ssize_t i = 0; i < n; i++) PyList_SET_ITEM(extended, i, PyLong_FromSsize_t(i + 20));
    assert(!PyObject_SetItem(list, s, extended)); append(out, PySequence_Tuple(list));
    assert(!PyObject_DelItem(list, s)); append(out, PySequence_Tuple(list)); Py_DECREF(s); Py_DECREF(extended);
    assert(!PyList_SetSlice(list, 0, PY_SSIZE_T_MAX, NULL)); append(out, PyList_AsTuple(list));
    s = PySlice_New(Py_True, Py_None, Py_None); assert(s);
    append(out, PyObject_GetAttrString(s, "start")); append(out, PyObject_GetAttrString(s, "stop")); append(out, PyObject_GetAttrString(s, "step"));
    PyObject *same_slice = PySlice_New(Py_True, Py_None, Py_None); assert(same_slice);
    append(out, PyObject_RichCompare(s, same_slice, Py_EQ));
    assert(PyObject_Hash(s) == PyObject_Hash(same_slice)); Py_DECREF(same_slice);
    Py_DECREF(s); Py_DECREF(replacement); Py_DECREF(list); Py_DECREF(tuple); Py_DECREF(text); Py_DECREF(bytes);
    target = Py_BuildValue("[iiiii]", 0, 1, 2, 3, 4); assert(target);
    PyObject *index = PyObject_CallNoArgs((PyObject *)&Index); assert(index);
    s = PySlice_New(index, NULL, NULL); assert(s);
    append(out, PyObject_GetItem(target, s)); Py_DECREF(index); Py_DECREF(s); Py_CLEAR(target);
    target = Py_BuildValue("[iiiiii]", 0, 1, 2, 3, 4, 5); assert(target);
    PyObject *resizer = PyObject_CallNoArgs((PyObject *)&Resizer); assert(resizer);
    iteration = 0; s = make_slice(0, 0, 2, 3);
    assert(!PyObject_SetItem(target, s, resizer)); append(out, PySequence_Tuple(target));
    Py_DECREF(s); Py_DECREF(resizer); Py_CLEAR(target);
    assert(!PyErr_Occurred()); return out;
}
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *errors(PyObject *m, PyObject *ignored) {
    (void)m; (void)ignored; Py_ssize_t a, b, c;
    PyObject *zero = PyLong_FromLong(0), *list = Py_BuildValue("[iii]", 1, 2, 3); assert(zero && list);
    PyObject *s = PySlice_New(NULL, NULL, zero); assert(s);
    assert(PySlice_Unpack(s, &a, &b, &c) == -1); expect(PyExc_ValueError); Py_DECREF(s);
    s = PySlice_New(Py_None, Py_None, Py_True); assert(s);
    assert(PyObject_SetItem(list, s, Py_None) == -1); expect(PyExc_TypeError); Py_DECREF(s);
    s = make_slice(0, 0, 2, 3); PyObject *empty = PyTuple_New(0); assert(empty);
    assert(PyObject_SetItem(list, s, empty) == -1); expect(PyExc_ValueError); Py_DECREF(empty);
    append(list, PyLong_FromLong(4)); /* failed assignment leaves the list usable */
    Py_DECREF(s); s = PySlice_New(Py_True, Py_None, Py_None); assert(s);
    assert(PyObject_SetAttrString(s, "start", Py_False) == -1); expect(PyExc_AttributeError);
    Py_DECREF(s); Py_DECREF(zero); Py_DECREF(list); return PyLong_FromLong(4);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="slice_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_slice_demo(void) {
    if (PyType_Ready(&Index) || PyType_Ready(&Resizer)) return NULL;
    return PyModule_Create(&def);
}
