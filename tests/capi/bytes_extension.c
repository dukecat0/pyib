#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>

static void append(PyObject *out, PyObject *value) { assert(value && !PyList_Append(out, value)); Py_DECREF(value); }
static void bytes(PyObject *out, PyObject *value) {
    assert(value && PyBytes_CheckExact(value));
    assert(PyBytes_AS_STRING(value)[PyBytes_GET_SIZE(value)] == 0);
    append(out, PyObject_Repr(value)); Py_DECREF(value);
}
static void expect_at(PyObject *type, int line) {
    if (!PyErr_ExceptionMatches(type)) {
        fprintf(stderr, "line %d: expected %s, received %s\n", line, ((PyTypeObject *)type)->tp_name,
            PyErr_Occurred() ? ((PyTypeObject *)PyErr_Occurred())->tp_name : "no exception");
        assert(0);
    }
    PyErr_Clear();
}
#define expect(type) expect_at(type, __LINE__)
typedef struct { PyObject_HEAD int mode; } Exporter;
static int exports, releases;
static PyObject *mutating_list;
static int getbuffer(PyObject *object, Py_buffer *view, int flags) {
    Exporter *o = (Exporter *)object;
    if (o->mode == 1) { PyErr_SetString(PyExc_ValueError, "refused export"); return -1; }
    int status = PyBuffer_FillInfo(view, object, "export\0bytes", 12, 1, flags);
    if (!status) {
        exports++;
        /* Retain the exporter in view->obj before dropping its list owner. */
        if (o->mode == 2) { assert(mutating_list && !PyList_SetSlice(mutating_list, 0, PY_SSIZE_T_MAX, NULL)); }
    }
    return status;
}
static void releasebuffer(PyObject *object, Py_buffer *view) { (void)object; (void)view; releases++; }
static PyBufferProcs buffer = {.bf_getbuffer=getbuffer, .bf_releasebuffer=releasebuffer};
static PyTypeObject ExportType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="bytes_demo.Exporter", .tp_basicsize=sizeof(Exporter), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_as_buffer=&buffer};
typedef struct { PyObject_HEAD int mode; } Index;
static PyObject *index_value(PyObject *object) {
    int mode = ((Index *)object)->mode;
    if (mode == 1) { PyErr_SetString(PyExc_RuntimeError, "bad index"); return NULL; }
    if (mode == 2) { assert(mutating_list && !PyList_SetSlice(mutating_list, 0, PY_SSIZE_T_MAX, NULL)); }
    return PyLong_FromLong(255);
}
static PyNumberMethods number = {.nb_index=index_value};
static PyTypeObject IndexType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="bytes_demo.Index", .tp_basicsize=sizeof(Index), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_as_number=&number};
static PyObject *exporter(int mode) {
    Exporter *o = (Exporter *)PyObject_CallNoArgs((PyObject *)&ExportType); assert(o); o->mode = mode; return (PyObject *)o;
}
static PyObject *index_object(int mode) {
    Index *o = (Index *)PyObject_CallNoArgs((PyObject *)&IndexType); assert(o); o->mode = mode; return (PyObject *)o;
}
static PyObject *strided(void) {
    Py_ssize_t shape = 3, stride = 2;
    Py_buffer view = {.buf="abcdef", .len=3, .readonly=1, .itemsize=1, .format="B", .ndim=1,
        .shape=&shape, .strides=&stride};
    PyObject *result = PyMemoryView_FromBuffer(&view); assert(result); return result;
}
static PyObject *from_va(const char *format, ...) {
    va_list args; va_start(args, format); PyObject *result = PyBytes_FromFormatV(format, args); va_end(args); return result;
}
static PyObject *model(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored;
    PyObject *out = PyList_New(0); assert(out); exports = releases = 0;
    PyObject *source = PyBytes_FromStringAndSize("hello\0world", 11); assert(source);
    PyObject *same = PyBytes_FromObject(source); assert(same == source); Py_DECREF(source); bytes(out, same);
    source = Py_BuildValue("[iii]", 0, 128, 255); assert(source); bytes(out, PyBytes_FromObject(source));
    PyObject *iterator = PyObject_GetIter(source); assert(iterator); bytes(out, PyBytes_FromObject(iterator)); Py_DECREF(iterator); Py_DECREF(source);
    source = PyTuple_New(0); bytes(out, PyBytes_FromObject(source)); Py_DECREF(source);
    source = PyList_New(513); assert(source);
    for (int i = 0; i < 513; i++) PyList_SET_ITEM(source, i, PyLong_FromLong(i & 255));
    same = PyBytes_FromObject(source); assert(same && PyBytes_GET_SIZE(same) == 513);
    for (int i = 0; i < 513; i++) assert((unsigned char)PyBytes_AS_STRING(same)[i] == (i & 255));
    append(out, PyLong_FromSsize_t(PyBytes_GET_SIZE(same))); Py_DECREF(source); Py_DECREF(same);
    source = Py_BuildValue("(iOi)", 1, Py_True, 2); bytes(out, PyBytes_FromObject(source)); Py_DECREF(source);
    source = index_object(0); PyObject *items = PyTuple_Pack(1, source); Py_DECREF(source);
    bytes(out, PyBytes_FromObject(items)); Py_DECREF(items);
    mutating_list = PyList_New(0); source = index_object(2); assert(!PyList_Append(mutating_list, source)); Py_DECREF(source);
    /* nb_index clears the list and drops the source's last container reference. */
    bytes(out, PyBytes_FromObject(mutating_list)); assert(!PyList_Size(mutating_list)); Py_CLEAR(mutating_list);
    source = strided(); bytes(out, PyBytes_FromObject(source)); Py_DECREF(source);
    Py_ssize_t shape[] = {2, 3}, strides[] = {1, 2};
    Py_buffer matrix = {.buf="abcdef", .len=6, .readonly=1, .itemsize=1, .format="B", .ndim=2, .shape=shape, .strides=strides};
    source = PyMemoryView_FromBuffer(&matrix); assert(source); bytes(out, PyBytes_FromObject(source)); Py_DECREF(source);
    source = exporter(0); Py_ssize_t refs = Py_REFCNT(source);
    bytes(out, PyBytes_FromObject(source)); assert(Py_REFCNT(source) == refs && exports == 1 && releases == 1);
    PyObject *sep = PyBytes_FromStringAndSize("|\0", 2); assert(sep);
    items = PyTuple_Pack(2, source, source); bytes(out, _PyBytes_Join(sep, items)); Py_DECREF(items);
    assert(exports == 3 && releases == 3 && Py_REFCNT(source) == refs);
    Py_DECREF(source);
    items = PyTuple_New(0); bytes(out, _PyBytes_Join(sep, items)); Py_DECREF(items);
    source = PyBytes_FromString("single"); items = PyTuple_Pack(1, source);
    same = _PyBytes_Join(sep, items); assert(same == source); Py_DECREF(source); Py_DECREF(items); bytes(out, same);
    items = Py_BuildValue("[yy]", "a", "b"); assert(items); iterator = PyObject_GetIter(items); assert(iterator);
    bytes(out, _PyBytes_Join(sep, iterator)); Py_DECREF(iterator); Py_DECREF(items); Py_DECREF(sep);
    source = PyBytes_FromStringAndSize("abcd", 4); assert(source);
    assert(!_PyBytes_Resize(&source, 12)); memcpy(PyBytes_AS_STRING(source) + 4, "ef\0ghijk", 8); bytes(out, Py_NewRef(source));
    assert(!_PyBytes_Resize(&source, 3)); bytes(out, Py_NewRef(source));
    assert(!_PyBytes_Resize(&source, 0)); bytes(out, source);
    source = PyBytes_FromString("shared no-op"); assert(source); same = Py_NewRef(source);
    assert(!_PyBytes_Resize(&source, PyBytes_GET_SIZE(source)) && source == same); Py_DECREF(same); bytes(out, source);
    source = PyBytes_FromString(""); same = Py_NewRef(source); assert(!_PyBytes_Resize(&source, 5));
    memcpy(PyBytes_AS_STRING(source), "grown", 5); assert(!PyBytes_GET_SIZE(same)); Py_DECREF(same); bytes(out, source);
    source = PyBytes_FromStringAndSize("a\0b", 3); assert(source); same = Py_NewRef(source);
    PyBytes_Concat(&source, source); assert(source); bytes(out, source); bytes(out, same);
    source = PyBytes_FromString("left"); same = PyMemoryView_FromMemory("right", 5, PyBUF_READ); assert(source && same);
    PyBytes_Concat(&source, same); Py_DECREF(same); bytes(out, source);
    source = PyBytes_FromString("take"); PyBytes_ConcatAndDel(&source, PyBytes_FromString(" ownership")); bytes(out, source);
    source = PyBytes_FromString(""); same = PyBytes_FromString("empty left"); PyBytes_Concat(&source, same);
    assert(source == same); Py_DECREF(same); bytes(out, source);
    source = PyBytes_FromString("empty right"); same = Py_NewRef(source);
    PyBytes_ConcatAndDel(&source, PyBytes_FromString("")); assert(source == same); Py_DECREF(same); bytes(out, source);
    source = PyBytes_FromString("discard"); PyBytes_Concat(&source, NULL); assert(!source && !PyErr_Occurred());
    PyBytes_Concat(&source, Py_None); assert(!source && !PyErr_Occurred());
    bytes(out, PyBytes_FromFormat("raw\xff: %c%c / %s / %%", 0, 255, "\x80\xff"));
    bytes(out, from_va("%d|%i|%u|%x|%ld|%lu|%zd|%zu", INT_MIN, INT_MAX, UINT_MAX, UINT_MAX,
        LONG_MIN, ULONG_MAX, (Py_ssize_t)PY_SSIZE_T_MIN, (size_t)SIZE_MAX));
    bytes(out, PyBytes_FromFormat("%010d|%.2d|%8.3s|%.0s", -12, 1234, "abcdef", "full"));
    bytes(out, PyBytes_FromFormat("%p|%p", (void *)(uintptr_t)0x1234, (void *)NULL));
    bytes(out, PyBytes_FromFormat("head %q %d", 42));
    bytes(out, PyBytes_FromFormat("tail %")); bytes(out, PyBytes_FromFormat("unknown %lld %s", (long long)1234, "ignored"));
    bytes(out, PyBytes_FromFormat("%5%|%*s", "ignored star"));
    char long_text[514]; memset(long_text, 'x', 513); long_text[513] = 0;
    source = PyBytes_FromFormat("%s|%s", long_text, long_text); assert(source && PyBytes_GET_SIZE(source) == 1027);
    assert(PyBytes_AS_STRING(source)[513] == '|'); append(out, PyLong_FromSsize_t(PyBytes_GET_SIZE(source))); Py_DECREF(source);
    assert(!PyErr_Occurred()); return out;
}
static PyObject *errors(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored;
    PyObject *invalid[] = {PyLong_FromLong(3), PyUnicode_FromString("no encoding"), Py_BuildValue("[i]", -1),
        Py_BuildValue("(i)", 256), Py_BuildValue("(d)", 1.5), Py_BuildValue("(N)", PyLong_FromUnsignedLongLong(ULLONG_MAX)),
        PyTuple_Pack(1, Py_None)};
    for (int i = 0; i < 7; i++) {
        assert(invalid[i] && !PyBytes_FromObject(invalid[i]));
        expect(i == 2 || i == 3 || i == 5 ? PyExc_ValueError : PyExc_TypeError); Py_DECREF(invalid[i]);
    }
    PyObject *source = index_object(1), *items = PyTuple_Pack(1, source); Py_DECREF(source);
    assert(!PyBytes_FromObject(items)); expect(PyExc_RuntimeError); Py_DECREF(items);
    source = PyBytes_FromString("shared resize"); PyObject *same = Py_NewRef(source);
    assert(_PyBytes_Resize(&source, 30) == -1 && !source); expect(PyExc_SystemError);
    assert(!strcmp(PyBytes_AS_STRING(same), "shared resize"));
    Py_DECREF(same);
    source = PyBytes_FromString("negative resize"); assert(_PyBytes_Resize(&source, -1) == -1 && !source); expect(PyExc_SystemError);
    source = PyLong_FromLong(1); assert(_PyBytes_Resize(&source, 5) == -1 && !source); expect(PyExc_SystemError);
    source = PyBytes_FromString("bad right"); PyBytes_Concat(&source, Py_None); assert(!source); expect(PyExc_TypeError);
    source = PyUnicode_FromString("bad left"); same = PyBytes_FromString("right"); PyBytes_ConcatAndDel(&source, same); assert(!source); expect(PyExc_TypeError);
    source = exporter(0); same = exporter(1); items = PyTuple_Pack(2, source, same); Py_DECREF(same);
    PyObject *sep = PyBytes_FromString(","); assert(sep);
    int before = exports, released = releases;
    Py_ssize_t refs = Py_REFCNT(source);
    assert(!_PyBytes_Join(sep, items)); expect(PyExc_TypeError);
    assert(exports == before + 1 && releases == released + 1 && Py_REFCNT(source) == refs);
    Py_DECREF(items); Py_DECREF(source);
    source = strided(); items = PyTuple_Pack(1, source); Py_DECREF(source);
    assert(!_PyBytes_Join(sep, items)); expect(PyExc_TypeError); Py_DECREF(items);
    items = PyTuple_Pack(1, Py_None); assert(!_PyBytes_Join(sep, items)); expect(PyExc_TypeError); Py_DECREF(items);
    source = exporter(1); assert(!PyBytes_FromObject(source)); expect(PyExc_ValueError); Py_DECREF(source);
    mutating_list = PyList_New(0); source = exporter(2); assert(!PyList_Append(mutating_list, source)); Py_DECREF(source);
    before = exports; released = releases;
    assert(!_PyBytes_Join(sep, mutating_list)); expect(PyExc_RuntimeError);
    assert(exports == before + 1 && releases == released + 1 && !PyList_Size(mutating_list));
    Py_CLEAR(mutating_list); Py_DECREF(sep);
    assert(!PyBytes_FromFormat("%c", -1)); expect(PyExc_OverflowError);
    assert(!PyBytes_FromFormat("%c", 256)); expect(PyExc_OverflowError);
    assert(!PyErr_Occurred()); return PyLong_FromLong(20);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="bytes_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_bytes_demo(void) {
    if (PyType_Ready(&ExportType) || PyType_Ready(&IndexType)) return NULL;
    return PyModule_Create(&def);
}
