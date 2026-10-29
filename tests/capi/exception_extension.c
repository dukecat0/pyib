#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>

typedef struct { PyObject_HEAD int mode; } FileLike;
static int init_file(PyObject *o, PyObject *args, PyObject *kw) {
    (void)kw; return PyArg_ParseTuple(args, "i", &((FileLike *)o)->mode) ? 0 : -1;
}
static PyObject *file_number(PyObject *o, PyObject *ignored) {
    (void)ignored;
    switch (((FileLike *)o)->mode) {
    case 1: return PyFloat_FromDouble(3.0);
    case 2: return PyLong_FromLong(-1);
    case 3: return PyLong_FromUnsignedLongLong(ULLONG_MAX);
    case 4: PyErr_SetString(PyExc_OSError, "fileno failed"); return NULL;
    default: return PyLong_FromLong(7);
    }
}
static PyMethodDef file_methods[] = {{"fileno", file_number, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyTypeObject FileType = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="exception_demo.File", .tp_basicsize=sizeof(FileLike), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_init=init_file, .tp_methods=file_methods
};
static void append(PyObject *list, PyObject *value) { assert(value && !PyList_Append(list, value)); Py_DECREF(value); }
static PyObject *model(PyObject *m, PyObject *ignored) {
    (void)ignored; PyObject *out = PyList_New(0); assert(out);
    PyObject *parent = PyErr_NewException("exception_demo.Parent", PyExc_ValueError, NULL); assert(parent);
    PyObject *child = PyErr_NewException("exception_demo.Child", parent, NULL); assert(child);
    PyObject *instance = PyObject_CallFunction(child, "s", "message"); assert(instance && PyExceptionInstance_Check(instance));
    PyObject *classes = PyTuple_Pack(2, PyExc_KeyError, PyExc_ValueError); assert(classes);
    append(out, Py_BuildValue("(iiiiiii)", PyErr_GivenExceptionMatches(instance, parent),
        PyErr_GivenExceptionMatches(child, classes), PyErr_GivenExceptionMatches(PyExc_IndexError, PyExc_LookupError),
        PyErr_GivenExceptionMatches(PyExc_OverflowError, PyExc_ArithmeticError),
        PyErr_GivenExceptionMatches(PyExc_ZeroDivisionError, PyExc_ArithmeticError), PyExc_IOError == PyExc_OSError,
        PyObject_IsInstance(instance, classes)));
    PyErr_SetObject(parent, instance); assert(PyErr_Occurred() == child && PyErr_ExceptionMatches(classes));
    PyObject *t, *v, *tb; PyErr_Fetch(&t, &v, &tb); assert(t == child && v == instance && !tb);
    PyErr_NormalizeException(&t, &v, &tb); assert(t == child && v == instance && !tb);
    append(out, PyObject_GetAttrString(v, "args")); Py_DECREF(t); Py_DECREF(v);
    PyObject *builtin = PyObject_CallFunction(PyExc_RuntimeError, "s", "outer"); assert(builtin);
    append(out, PyObject_GetAttrString(builtin, "args"));
    Py_ssize_t before = Py_REFCNT(instance); PyException_SetContext(builtin, Py_NewRef(instance));
    assert(Py_REFCNT(instance) == before + 1);
    PyObject *link = PyException_GetContext(builtin); assert(link == instance); Py_DECREF(link);
    append(out, PyObject_GetAttrString(builtin, "__suppress_context__"));
    PyException_SetCause(builtin, Py_NewRef(instance)); assert(Py_REFCNT(instance) == before + 2);
    link = PyException_GetCause(builtin); assert(link == instance); Py_DECREF(link);
    append(out, PyObject_GetAttrString(builtin, "__suppress_context__"));
    assert(!PyException_GetTraceback(builtin) && !PyErr_Occurred());
    assert(!PyException_SetTraceback(builtin, Py_None)); append(out, PyObject_GetAttrString(builtin, "__traceback__"));
    assert(!PyObject_SetAttrString(builtin, "__context__", Py_None));
    assert(!PyObject_SetAttrString(builtin, "__cause__", Py_None)); assert(Py_REFCNT(instance) == before);
    append(out, PyObject_GetAttrString(builtin, "__cause__")); append(out, PyObject_GetAttrString(builtin, "__context__"));
    append(out, PyObject_GetAttrString(builtin, "__suppress_context__"));
    assert(!PyObject_SetAttrString(builtin, "__suppress_context__", Py_False));
    append(out, PyObject_GetAttrString(builtin, "__suppress_context__"));
    PyObject *args = Py_BuildValue("[ii]", 3, 4); assert(args); assert(!PyObject_SetAttrString(builtin, "args", args)); Py_DECREF(args);
    append(out, PyObject_GetAttrString(builtin, "args"));
    t = Py_NewRef(PyExc_TypeError); v = Py_BuildValue("(si)", "bad", 42); tb = NULL; assert(v);
    PyErr_NormalizeException(&t, &v, &tb); assert(t == PyExc_TypeError && PyExceptionInstance_Check(v) && !tb);
    append(out, PyObject_GetAttrString(v, "args")); Py_DECREF(t); Py_DECREF(v);
    t = Py_NewRef(parent); v = NULL; tb = NULL;
    PyErr_NormalizeException(&t, &v, &tb); assert(t == parent && PyExceptionInstance_Check(v));
    append(out, PyObject_GetAttrString(v, "args")); Py_DECREF(t); Py_DECREF(v);
    PyErr_SetObject(PyExc_OSError, Py_None); PyErr_Fetch(&t, &v, &tb);
    assert(t == PyExc_OSError && PyExceptionInstance_Check(v)); append(out, PyObject_GetAttrString(v, "args")); Py_DECREF(t); Py_DECREF(v);
    PyErr_SetString(PyExc_EOFError, "end"); PyErr_Fetch(&t, &v, &tb); PyErr_NormalizeException(&t, &v, &tb);
    assert(t == PyExc_EOFError && PyExceptionInstance_Check(v)); append(out, PyObject_GetAttrString(v, "args")); Py_DECREF(t); Py_DECREF(v);
    PyObject *fd = PyLong_FromLong(4); assert(fd); append(out, PyLong_FromLong(PyObject_AsFileDescriptor(fd))); Py_DECREF(fd);
    fd = PyObject_CallFunction((PyObject *)&FileType, "i", 0); assert(fd);
    append(out, PyLong_FromLong(PyObject_AsFileDescriptor(fd))); Py_DECREF(fd);
    Py_DECREF(builtin); Py_DECREF(instance); Py_DECREF(child); Py_DECREF(parent); Py_DECREF(classes);
    assert(!PyErr_Occurred()); (void)m; return out;
}
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *errors(PyObject *m, PyObject *ignored) {
    (void)m; (void)ignored;
    for (int code = 1; code <= 4; code++) {
        PyObject *fd = PyObject_CallFunction((PyObject *)&FileType, "i", code); assert(fd);
        assert(PyObject_AsFileDescriptor(fd) == -1);
        expect(code == 1 ? PyExc_TypeError : code == 2 ? PyExc_ValueError : code == 3 ? PyExc_OverflowError : PyExc_OSError); Py_DECREF(fd);
    }
    assert(PyObject_AsFileDescriptor(Py_None) == -1); expect(PyExc_TypeError);
    PyObject *instance = PyObject_CallNoArgs(PyExc_TypeError); assert(instance);
    assert(PyException_SetTraceback(instance, Py_True) == -1); expect(PyExc_TypeError);
    assert(PyObject_SetAttrString(instance, "__cause__", Py_True) == -1); expect(PyExc_TypeError);
    assert(PyObject_SetAttrString(instance, "__context__", Py_True) == -1); expect(PyExc_TypeError);
    assert(PyObject_SetAttrString(instance, "__suppress_context__", Py_None) == -1); expect(PyExc_TypeError);
    Py_DECREF(instance); return PyLong_FromLong(9);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="exception_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_exception_demo(void) {
    if (PyType_Ready(&FileType)) return NULL;
    return PyModule_Create(&def);
}
