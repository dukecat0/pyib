#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>
#include <float.h>
#include <math.h>

typedef struct { PyObject_HEAD int mode; } TextObject;
static PyObject *mutating_list;
static int init(PyObject *o, PyObject *args, PyObject *kw) { (void)kw; return PyArg_ParseTuple(args, "i", &((TextObject *)o)->mode) ? 0 : -1; }
static PyObject *text(PyObject *o, int repr) {
    switch (((TextObject *)o)->mode) {
    case 1: return PyLong_FromLong(1);
    case 2: PyErr_SetString(PyExc_ValueError, "text callback failed"); return NULL;
    case 3: PyErr_SetString(PyExc_ValueError, "invalid result"); return PyUnicode_FromString("ignored");
    case 4: return repr ? PyObject_Repr(o) : PyObject_Str(o);
    case 5: assert(mutating_list && !PyList_SetSlice(mutating_list, 0, PY_SSIZE_T_MAX, NULL)); return PyUnicode_FromString("removed");
    default: return PyUnicode_FromString(repr ? "repr-\xc3\xa9" : "str-\xf0\x9f\x98\x80");
    }
}
static PyObject *repr_slot(PyObject *o) { return text(o, 1); }
static PyObject *str_slot(PyObject *o) { return text(o, 0); }
static PyTypeObject TextType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="format_demo.Text", .tp_basicsize=sizeof(TextObject), .tp_flags=Py_TPFLAGS_DEFAULT | Py_TPFLAGS_BASETYPE,
    .tp_new=PyType_GenericNew, .tp_init=init, .tp_repr=repr_slot, .tp_str=str_slot};
static PyTypeObject RawType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="format_demo.Raw", .tp_basicsize=sizeof(PyObject), .tp_flags=Py_TPFLAGS_DEFAULT, .tp_new=PyType_GenericNew};
static void append(PyObject *out, PyObject *value) { assert(value && !PyList_Append(out, value)); Py_DECREF(value); }
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static void texts(PyObject *out, PyObject *o) {
    assert(o); append(out, PyObject_Str(o)); append(out, PyObject_Repr(o)); append(out, PyObject_ASCII(o)); Py_DECREF(o);
}
static PyObject *from_va(const char *format, ...) {
    va_list args; va_start(args, format); PyObject *s = PyUnicode_FromFormatV(format, args); va_end(args); return s;
}
static PyObject *model(PyObject *module, PyObject *ignored) {
    (void)ignored; PyObject *out = PyList_New(0); assert(out);
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); append(out, _PyUnicodeWriter_Finish(&w));
    PyObject *source = PyUnicode_FromString("retained writer input"); assert(source);
    Py_ssize_t before = Py_REFCNT(source);
    assert(!_PyUnicodeWriter_WriteStr(&w, source) && w.readonly && w.buffer == source && Py_REFCNT(source) == before + 1);
    PyObject *same = _PyUnicodeWriter_Finish(&w); assert(same == source && !w.buffer); Py_DECREF(source); append(out, same);
    _PyUnicodeWriter_Init(&w); w.min_length = 8; w.overallocate = 1;
    assert(!_PyUnicodeWriter_Prepare(&w, 3, 127) && w.size >= 8);
    assert(!_PyUnicodeWriter_WriteASCIIString(&w, "begin", -1));
    assert(!_PyUnicodeWriter_WriteLatin1String(&w, "\xe9", 1) && w.kind == 1);
    assert(!_PyUnicodeWriter_WriteChar(&w, 0x1234) && w.kind == 2);
    assert(!_PyUnicodeWriter_WriteChar(&w, 0x1f600) && w.kind == 4);
    source = PyUnicode_FromString("012345"); assert(source);
    assert(!_PyUnicodeWriter_WriteSubstring(&w, source, 1, 4)); Py_DECREF(source);
    assert(!_PyUnicodeWriter_WriteChar(&w, 0)); append(out, _PyUnicodeWriter_Finish(&w)); assert(!w.buffer);
    _PyUnicodeWriter_Init(&w); source = PyUnicode_FromString("unchanged source"); assert(source);
    assert(!_PyUnicodeWriter_WriteStr(&w, source)); assert(!_PyUnicodeWriter_WriteChar(&w, 0x1f600));
    assert(!strcmp(PyUnicode_AsUTF8(source), "unchanged source")); Py_DECREF(source); append(out, _PyUnicodeWriter_Finish(&w));
    _PyUnicodeWriter_Init(&w); assert(!_PyUnicodeWriter_WriteChar(&w, 0xd800));
    source = _PyUnicodeWriter_Finish(&w); assert(source); append(out, PyObject_Repr(source)); Py_DECREF(source);
    texts(out, Py_NewRef(Py_None)); texts(out, Py_NewRef(Py_True)); texts(out, Py_NewRef(Py_False));
    texts(out, Py_NewRef(Py_NotImplemented)); texts(out, Py_NewRef(Py_Ellipsis));
    texts(out, PyLong_FromLongLong(LLONG_MIN)); texts(out, PyLong_FromUnsignedLongLong(ULLONG_MAX));
    const double numbers[] = {-0., 1., 1e-5, 1e16, 1.2345678901234567, DBL_MAX, DBL_MIN, 5e-324, INFINITY, -INFINITY, NAN};
    for (int i = 0; i < 11; i++) texts(out, PyFloat_FromDouble(numbers[i]));
    const char *strings[] = {"", "'", "\"", "both '\"", "\\\n\r\t", "a\xc3\xa9\xf0\x9f\x98\x80", "\xc2\xa0\xe2\x80\xa8\xe2\x80\x8b"};
    for (int i = 0; i < 7; i++) texts(out, PyUnicode_FromString(strings[i]));
    texts(out, PyUnicode_FromStringAndSize("a\0b", 3));
    Py_UCS4 codes[] = {0xd800, 0, 0x10ffff}; source = PyUnicode_FromKindAndData(4, codes, 3); assert(source);
    append(out, PyObject_Repr(source)); append(out, PyObject_ASCII(source)); Py_DECREF(source);
    texts(out, PyBytes_FromStringAndSize("\0\x80\xff'\"\n", 6));
    texts(out, Py_BuildValue("[siO]", "text", 3, Py_True)); texts(out, Py_BuildValue("(s)", "solo")); texts(out, PyTuple_New(0));
    texts(out, Py_BuildValue("{sOsi}", "flag", Py_True, "number", 3));
    source = PyList_New(0); assert(source && !PyList_Append(source, source));
    append(out, PyObject_Repr(source)); assert(!PyList_SetSlice(source, 0, PY_SSIZE_T_MAX, NULL)); Py_DECREF(source);
    source = PyDict_New(); assert(source && !PyDict_SetItemString(source, "self", source));
    append(out, PyObject_Repr(source)); PyDict_Clear(source); Py_DECREF(source);
    mutating_list = PyList_New(0); assert(mutating_list);
    source = PyObject_CallFunction((PyObject *)&TextType, "i", 5); assert(source && !PyList_Append(mutating_list, source)); Py_DECREF(source);
    append(out, PyObject_Repr(mutating_list)); assert(!PyList_Size(mutating_list)); Py_CLEAR(mutating_list);
    texts(out, PyObject_CallFunction(PyExc_ValueError, "s", "message"));
    texts(out, PyObject_CallFunction(PyExc_RuntimeError, "si", "two", 2)); texts(out, PyObject_CallNoArgs(PyExc_Exception));
    texts(out, Py_NewRef((PyObject *)&PyLong_Type)); texts(out, Py_NewRef((PyObject *)&TextType));
    PyObject *object = PyObject_CallFunction((PyObject *)&TextType, "i", 0); assert(object); texts(out, Py_NewRef(object));
    PyObject *sub = PyObject_GetAttrString(module, "Child"); assert(sub);
    PyObject *child = PyObject_CallFunction(sub, "i", 0); assert(child); texts(out, child); Py_DECREF(sub);
    source = PyUnicode_FromString("a\xc3\xa9\xf0\x9f\x98\x80"); assert(source);
    append(out, from_va("%d %i %u %x %ld %lu %lld %llu %zd %zu %%", -7, 8, UINT_MAX, 255u,
        LONG_MIN, ULONG_MAX, LLONG_MIN, ULLONG_MAX, (Py_ssize_t)-3, (size_t)4));
    append(out, PyUnicode_FromFormat("%010d|%.5d|%08.4d|%10u|%8x", -7, 42, -3, 7u, 255u));
    append(out, PyUnicode_FromFormat("[%6.2U]|[%8.3s]|%c", source, "\xc3\xa9\xf0\x9f\x98\x80", 0x1f600));
    append(out, PyUnicode_FromFormat("%S|%R|%A|%U", object, object, object, source));
    append(out, PyUnicode_FromFormat("%V|%V|%d", source, "ignored", (PyObject *)NULL, "fallback", 12));
    append(out, PyUnicode_FromFormat("%s|%s|%.2s|%p", "\xff\xe2(\xa1", "\xed\xa0\x80", "\xe2\x82\xac", (void *)(uintptr_t)0x1234));
    append(out, PyUnicode_FromFormat("zero%cend", 0));
    append(out, PyUnicode_FromFormat("%.0d|%08.0d|%p", 0, 0, (void *)NULL));
    PyErr_SetString(PyExc_ValueError, "prior error");
    assert(!PyErr_Format(PyExc_TypeError, "new %S / %R / %U", object, source, source));
    PyObject *type, *value, *tb; PyErr_Fetch(&type, &value, &tb); assert(type == PyExc_TypeError);
    PyErr_NormalizeException(&type, &value, &tb); append(out, PyObject_Str(value)); Py_DECREF(type); Py_DECREF(value); Py_XDECREF(tb);
    Py_DECREF(source); Py_DECREF(object);
    object = PyObject_CallNoArgs((PyObject *)&RawType); assert(object); source = PyObject_Repr(object); assert(source);
    assert(!strncmp(PyUnicode_AsUTF8(source), "<format_demo.Raw object at 0x", 28)); Py_DECREF(source); Py_DECREF(object);
    assert(!PyErr_Occurred()); return out;
}
static PyObject *bad_result(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored;
    PyObject *o = PyObject_CallFunction((PyObject *)&TextType, "i", 3); if (!o) return NULL;
    PyObject *result = PyObject_Repr(o); Py_DECREF(o); return result;
}
static PyObject *errors(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored;
    for (int mode = 1; mode <= 4; mode++) {
        if (mode == 3) continue; /* Check inconsistent results at the call boundary. */
        PyObject *o = PyObject_CallFunction((PyObject *)&TextType, "i", mode); assert(o);
        assert(!PyObject_Repr(o)); expect(mode == 1 ? PyExc_TypeError : mode == 2 ? PyExc_ValueError : mode == 3 ? PyExc_SystemError : PyExc_RecursionError);
        assert(!PyObject_Str(o)); expect(mode == 1 ? PyExc_TypeError : mode == 2 ? PyExc_ValueError : mode == 3 ? PyExc_SystemError : PyExc_RecursionError);
        if (mode == 2) { assert(!PyErr_Format(PyExc_TypeError, "%S", o)); expect(PyExc_ValueError); }
        Py_DECREF(o);
    }
    assert(!PyObject_CallMethod(module, "bad_result", NULL)); expect(PyExc_SystemError);
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w);
    assert(_PyUnicodeWriter_WriteChar(&w, 0x110000) == -1); expect(PyExc_SystemError); _PyUnicodeWriter_Dealloc(&w);
    return PyLong_FromLong(9);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL},
    {"bad_result", bad_result, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="format_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_format_demo(void) {
    if (PyType_Ready(&TextType) || PyType_Ready(&RawType)) return NULL;
    PyObject *m = PyModule_Create(&def); if (!m) return NULL;
    PyType_Slot slots[] = {{0, NULL}}; PyType_Spec spec = {"format_demo.Child", sizeof(TextObject), 0, Py_TPFLAGS_DEFAULT, slots};
    PyObject *bases = PyTuple_Pack(1, (PyObject *)&TextType); assert(bases);
    PyObject *child = PyType_FromSpecWithBases(&spec, bases); Py_DECREF(bases); assert(child);
    assert(PyType_GetSlot((PyTypeObject *)child, Py_tp_repr) == (void *)repr_slot);
    assert(!PyModule_AddObject(m, "Child", child)); return m;
}
