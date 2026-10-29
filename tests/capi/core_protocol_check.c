#include <Python.h>
#include <assert.h>

extern PyObject *PyInit_protocol_demo(void);
extern PyObject *PyInit_exception_demo(void);
extern PyObject *PyInit_slice_demo(void);
extern PyObject *PyInit_dispatch_demo(void);
extern PyObject *PyInit_hash_demo(void);
extern PyObject *PyInit_storage_demo(void);
extern PyObject *PyInit_format_demo(void);
extern PyObject *PyInit_bytes_demo(void);
extern PyObject *PyInit_dict_demo(void);
extern PyObject *PyInit_time_demo(void);
extern void pyib_capi_check_format(void);
static Py_ssize_t three(PyObject *o) { (void)o; return 3; }
static PyObject *value(PyObject *o, Py_ssize_t i) { (void)o; return PyLong_FromSsize_t(i); }
static int freed;
static void destroy(PyObject *o) { freed++; Py_TYPE(o)->tp_free(o); }
static void run_module(const char *name, PyObject *(*init)(void)) {
    assert(!PyImport_AppendInittab(name, init));
    PyObject *m = PyImport_ImportModule(name); assert(m);
    PyObject *result = PyObject_CallMethod(m, "model", NULL); assert(result); Py_DECREF(result);
    result = PyObject_CallMethod(m, "errors", NULL); assert(result); Py_DECREF(result); Py_DECREF(m);
}
int main(void) {
    run_module("protocol_demo", PyInit_protocol_demo); run_module("exception_demo", PyInit_exception_demo);
    run_module("slice_demo", PyInit_slice_demo);
    run_module("dispatch_demo", PyInit_dispatch_demo);
    run_module("hash_demo", PyInit_hash_demo);
    run_module("storage_demo", PyInit_storage_demo);
    run_module("format_demo", PyInit_format_demo);
    run_module("bytes_demo", PyInit_bytes_demo);
    run_module("dict_demo", PyInit_dict_demo);
    run_module("time_demo", PyInit_time_demo);
    pyib_capi_check_format();
    PyObject *failed_bytes = PyBytes_FromString("resize failure"); assert(failed_bytes);
    assert(_PyBytes_Resize(&failed_bytes, PY_SSIZE_T_MAX) == -1 && !failed_bytes);
    assert(PyErr_ExceptionMatches(PyExc_MemoryError)); PyErr_Clear();
    assert(!PyBytes_FromFormat("%.99999999999999999999999999s", "overflow"));
    assert(PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    PyObject *repr_root = PyList_New(0); assert(repr_root);
    Py_ssize_t before_repr = Py_REFCNT(repr_root);
    assert(!Py_ReprEnter(repr_root) && Py_REFCNT(repr_root) == before_repr + 1);
    assert(Py_ReprEnter(repr_root) == 1); Py_ReprLeave(repr_root); assert(Py_REFCNT(repr_root) == before_repr);
    Py_DECREF(repr_root);
    /* Primitive locks work detached and preserve an existing error. */
    PyErr_SetString(PyExc_ValueError, "preserved across primitive locking");
    PyThreadState *saved = PyEval_SaveThread();
    PyThread_type_lock lock = PyThread_allocate_lock(); assert(lock);
    assert(PyThread_acquire_lock(lock, NOWAIT_LOCK)); assert(!PyThread_acquire_lock(lock, NOWAIT_LOCK));
    PyThread_release_lock(lock); PyThread_free_lock(lock); PyEval_RestoreThread(saved);
    assert(PyErr_ExceptionMatches(PyExc_ValueError)); PyErr_Clear();
    PyObject *unicode = PyUnicode_New(3, 127); assert(unicode);
    assert(!PyUnicode_WriteChar(unicode, 0, 'o') && !PyUnicode_WriteChar(unicode, 1, 'k'));
    const char *exported = PyUnicode_AsUTF8(unicode); assert(exported && exported[0] == 'o' && exported[1] == 'k');
    assert(PyUnicode_WriteChar(unicode, 0, 'n') == -1 && PyErr_ExceptionMatches(PyExc_NotImplementedError)); PyErr_Clear();
    assert(PyUnicode_AsUTF8(unicode) == exported && exported[0] == 'o'); Py_DECREF(unicode);
    assert(!PyUnicode_New(PY_SSIZE_T_MAX, 0x10ffff) && PyErr_ExceptionMatches(PyExc_MemoryError)); PyErr_Clear();
    /* Word storage is read by memcpy, so caller buffers need not be aligned. */
    unsigned char unaligned[5] = {0}; Py_UCS4 point = 0x1f600; memcpy(unaligned + 1, &point, 4);
    unicode = PyUnicode_FromKindAndData(4, unaligned + 1, 1); assert(unicode && PyUnicode_READ_CHAR(unicode, 0) == point);
    assert(((PyASCIIObject *)unicode)->hash == -1 && PyObject_Hash(unicode) != -1 && ((PyASCIIObject *)unicode)->hash != -1);
    Py_DECREF(unicode);
    assert(!_PyLong_New(4) && PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    PyLongObject *too_wide = _PyLong_New(3); assert(too_wide);
    too_wide->long_value.ob_digit[0] = 0; too_wide->long_value.ob_digit[1] = 0; too_wide->long_value.ob_digit[2] = 16;
    assert(PyLong_AsLongLong((PyObject *)too_wide) == -1 && PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    assert(PyObject_Hash((PyObject *)too_wide) == -1 && PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    assert(PyFloat_AsDouble((PyObject *)too_wide) == -1 && PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    too_wide->long_value.lv_tag = (uintptr_t)4 << 3;
    assert(PyObject_IsTrue((PyObject *)too_wide) == -1 && PyErr_ExceptionMatches(PyExc_OverflowError)); PyErr_Clear();
    Py_DECREF(too_wide);
    PySequenceMethods sequence = {.sq_length = three, .sq_item = value};
    PyMappingMethods mapping = {.mp_length = three};
    static PyTypeObject type = {PyVarObject_HEAD_INIT(NULL, 0)
        .tp_name="NativeSequence", .tp_basicsize=sizeof(PyObject), .tp_dealloc=destroy,
        .tp_flags=Py_TPFLAGS_DEFAULT, .tp_new=PyType_GenericNew};
    type.tp_as_sequence = &sequence; type.tp_as_mapping = &mapping;
    assert(!PyType_Ready(&type));
    memset(&sequence, 0, sizeof(sequence)); memset(&mapping, 0, sizeof(mapping));
    assert(PyType_GetSlot(&type, Py_sq_item) == (void *)value);
    assert(PyType_GetSlot(&type, Py_sq_length) == (void *)three);
    assert(PyType_GetSlot(&type, Py_mp_length) == (void *)three);
    PyObject *o = PyObject_CallNoArgs((PyObject *)&type); assert(o && PyObject_Size(o) == 3);
    PyObject *it = PyObject_GetIter(o); assert(it); Py_DECREF(o); assert(!freed);
    /* A sequence iterator owns its source until released or exhausted. */
    Py_DECREF(it); assert(freed == 1);
    PyObject *context = PyObject_CallNoArgs(PyExc_RuntimeError); assert(context);
    PyObject *outer = PyObject_CallNoArgs(PyExc_ValueError); assert(outer);
    PyException_SetContext(outer, context); /* steals */
    assert(Py_REFCNT(context) == 1); context = PyException_GetContext(outer); assert(Py_REFCNT(context) == 2);
    Py_DECREF(context); PyException_SetContext(outer, NULL); Py_DECREF(outer);
    PyibCAPI_ClearModules(); assert(!PyErr_Occurred());
    puts("Core object protocols, exception ownership and copied slot tables passed"); return 0;
}
