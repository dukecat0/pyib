#include "capi/pyib_capi.h"
#include "pyib_rt.h"
#include <assert.h>
#include <pthread.h>
#include <stdio.h>
#include <math.h>

PyObject *PyInit_capi_demo(void);
void capi_buffer_checks(void);
void capi_array_checks(void);
void capi_type_checks(void);
void capi_module_checks(void);
void capi_error_checks(void);
void capi_ndarray_checks(void);
void capi_large_array_scalar(void);
void capi_thread_misuse(const char *);
extern int capi_phase_freed;
extern int capi_fixture_freed;
extern int capi_converter_live;
static int capsules_destroyed;
static void capsule_destroy(PyObject *o) { assert(PyCapsule_GetPointer(o, "test")); capsules_destroyed++; }
static void expect_error(PyObject *type) { assert(PyErr_Occurred()); assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *call(PyObject *module, const char *name, PyObject *args) {
    PyObject *f = PyObject_GetAttrString(module, name); assert(f);
    PyObject *result = PyObject_CallObject(f, args); Py_DECREF(f); return result;
}
static void *thread_error(void *unused) {
    (void)unused; assert(!PyErr_Occurred());
    PyErr_SetString(PyExc_TypeError, "thread"); expect_error(PyExc_TypeError); return NULL;
}
static void reference_checks(void) {
    PyObject *one = PyLong_FromLong(1), *list = PyList_New(0), *dict = PyDict_New();
    assert(!PyList_Append(list, one)); assert(Py_REFCNT(one) == 2);
    Py_DECREF(one); one = PyList_GetItem(list, 0); assert(Py_REFCNT(one) == 1);
    assert(!PyDict_SetItemString(dict, "one", one)); assert(Py_REFCNT(one) == 2);
    assert(PyDict_GetItemString(dict, "one") == one);
    assert(PyDict_SetItem(dict, list, one) == -1); expect_error(PyExc_TypeError);
    PyObject *key = PyFloat_FromDouble(1.0), *flag = PyBool_FromLong(1);
    assert(!PyDict_SetItem(dict, one, Py_None)); assert(!PyDict_SetItem(dict, key, flag));
    assert(PyDict_Size(dict) == 2); assert(PyDict_GetItemWithError(dict, flag) == flag);
    Py_DECREF(key); Py_DECREF(flag);
    assert(PyList_SetItem(list, 99, PyLong_FromLong(2)) == -1); expect_error(PyExc_IndexError);
    Py_DECREF(list); Py_DECREF(dict);
    list = PyList_New(1); one = PyLong_FromLong(1);
    PyList_SET_ITEM(list, 0, one); PyList_SET_ITEM(list, 0, PyLong_FromLong(2));
    assert(Py_REFCNT(one) == 1); Py_DECREF(one); Py_DECREF(list);
    PyObject *t = PyTuple_Pack(1, Py_None); Py_INCREF(t);
    assert(PyTuple_SetItem(t, 0, PyLong_FromLong(3)) == -1); expect_error(PyExc_SystemError);
    Py_DECREF(t); Py_DECREF(t);
    PyObject *large = PyLong_FromLongLong(9007199254740993LL), *rounded = PyFloat_FromDouble(9007199254740992.0);
    assert(PyObject_RichCompareBool(large, rounded, Py_EQ) == 0); Py_DECREF(large); Py_DECREF(rounded);
    for (int i = 0; i < 1000; i++) { Py_INCREF(Py_None); Py_DECREF(Py_None); }
    assert(Py_REFCNT(Py_None) == PY_SSIZE_T_MAX);
    int payload = 7;
    PyObject *capsule = PyCapsule_New(&payload, "test", capsule_destroy);
    assert(PyCapsule_IsValid(capsule, "test")); assert(!PyCapsule_GetPointer(capsule, "other")); expect_error(PyExc_ValueError);
    Py_DECREF(capsule); assert(capsules_destroyed == 1);
}
static void errors_and_formats(void) {
    PyErr_SetString(PyExc_ValueError, "main");
    pthread_t thread; assert(!pthread_create(&thread, NULL, thread_error, NULL)); assert(!pthread_join(thread, NULL));
    assert(PyErr_ExceptionMatches(PyExc_Exception)); assert(PyErr_ExceptionMatches(PyExc_ValueError));
    PyObject *type, *value, *tb; PyErr_Fetch(&type, &value, &tb); assert(!PyErr_Occurred());
    assert(!strcmp(PyUnicode_AsUTF8(value), "main")); PyErr_Restore(type, value, tb); expect_error(PyExc_ValueError);
    PyObject *args = Py_BuildValue("(L)", 2147483648LL); int n = 123;
    assert(!PyArg_ParseTuple(args, "i", &n)); assert(n == 123); expect_error(PyExc_OverflowError);
    assert(PyArg_ParseTuple(args, "O!", &PyLong_Type, &value)); assert(value == PyTuple_GetItem(args, 0));
    assert(!PyArg_ParseTuple(args, "O!", &PyList_Type, &value)); expect_error(PyExc_TypeError);
    assert(!PyArg_ParseTuple(args, "O?", &value)); expect_error(PyExc_NotImplementedError);
    Py_DECREF(args);
    args = Py_BuildValue("(s#)", "a\0b", (Py_ssize_t)3);
    const char *s; Py_ssize_t size;
    assert(PyArg_ParseTuple(args, "s#", &s, &size)); assert(size == 3 && s[2] == 'b');
    assert(!PyArg_ParseTuple(args, "s", &s)); expect_error(PyExc_ValueError); Py_DECREF(args);
    args = Py_BuildValue("(y#)", "a\0b", (Py_ssize_t)3);
    assert(PyArg_ParseTuple(args, "s#", &s, &size)); assert(size == 3 && s[2] == 'b'); Py_DECREF(args);
    assert(!PyErr_Format(PyExc_ValueError, "object %R", Py_None)); expect_error(PyExc_ValueError);
    PyObject *text = PyUnicode_FromString("hé🙂"); assert(PyUnicode_GetLength(text) == 3); Py_DECREF(text);
    assert(!PyUnicode_FromStringAndSize("\xc0\x80", 2)); expect_error(PyExc_ValueError);
    assert(!PyUnicode_FromStringAndSize("\xed\xa0\x80", 3)); expect_error(PyExc_ValueError);
    PyObject *bytes = PyBytes_FromStringAndSize("a\0b", 3); Py_buffer view;
    assert(!PyObject_GetBuffer(bytes, &view, PyBUF_FULL_RO)); assert(view.len == 3 && view.readonly && view.shape[0] == 3 && view.strides[0] == 1);
    Py_DECREF(bytes); assert(!memcmp(view.buf, "a\0b", 3)); PyBuffer_Release(&view); PyBuffer_Release(&view);
    bytes = PyBytes_FromString("abc"); assert(PyObject_GetBuffer(bytes, &view, PyBUF_WRITABLE) == -1);
    assert(!view.obj); expect_error(PyExc_BufferError); Py_DECREF(bytes);
    assert(!Py_BuildValue("(i", 1)); expect_error(PyExc_NotImplementedError);
}

static int parse_va(PyObject *args, const char *format, ...) {
    va_list ap; va_start(ap, format);
    int result = PyArg_VaParse(args, format, ap); va_end(ap); return result;
}
static int conversions_live;
static int allocating_converter(PyObject *o, void *address) {
    char **owned = (char **)address;
    if (!o) {
        free(*owned); *owned = NULL; conversions_live--;
        /* A misbehaving cleanup must not replace the original exception. */
        PyErr_SetString(PyExc_RuntimeError, "cleanup exception"); return 1;
    }
    if (!PyUnicode_AsUTF8(o)) return 0;
    *owned = (char *)malloc(1); assert(*owned); conversions_live++;
    return Py_CLEANUP_SUPPORTED;
}
static int broken_converter(PyObject *o, void *address) { (void)o; (void)address; return 0; }
static PyObject *reentrant_keywords;
static int mutating_converter(PyObject *o, void *address) {
    (void)o; (void)address;
    return PyDict_SetItemString(reentrant_keywords, "later", Py_None) == 0;
}
static void keyword_parsing(void) {
    PyObject *args = Py_BuildValue("(ssO)", "one", "two", Py_None);
    char *first = NULL, *second = NULL; int last = 7;
    assert(!PyArg_ParseTuple(args, "O&O&i", allocating_converter, &first, allocating_converter, &second, &last));
    expect_error(PyExc_TypeError); assert(conversions_live == 0 && !first && !second && last == 7); Py_DECREF(args);
    args = Py_BuildValue("(i)", 42);
    assert(parse_va(args, "i|i", &last, &last)); assert(last == 42);
    assert(!PyArg_ParseTuple(args, "O&", broken_converter, &first)); expect_error(PyExc_SystemError);
    Py_DECREF(args);
    args = PyTuple_New(0);
    PyObject *kwargs = Py_BuildValue("{s:i}", "last", 99);
    char *names[] = {(char *)"typed", (char *)"converted", (char *)"label", (char *)"last", NULL};
    PyObject *typed = Py_None; const char *label = "default"; Py_ssize_t size = -1;
    last = 7;
    assert(PyArg_ParseTupleAndKeywords(args, kwargs, "|O!O&s#i", names,
        &PyList_Type, &typed, allocating_converter, &first, &label, &size, &last));
    assert(typed == Py_None && first == NULL && !strcmp(label, "default") && size == -1 && last == 99);
    assert(conversions_live == 0); Py_DECREF(kwargs);
    Py_DECREF(args); args = PyTuple_Pack(1, Py_None);
    kwargs = Py_BuildValue("{s:s}", "later", "kept alive during converter reentry");
    char *mutating_names[] = {(char *)"first", (char *)"later", NULL};
    reentrant_keywords = kwargs;
    assert(!PyArg_ParseTupleAndKeywords(args, kwargs, "O&i", mutating_names, mutating_converter, NULL, &last));
    expect_error(PyExc_TypeError); assert(PyDict_GetItemString(kwargs, "later") == Py_None);
    reentrant_keywords = NULL; Py_DECREF(kwargs); Py_DECREF(args); args = PyTuple_New(0);
    char *more_names[] = {(char *)"a", (char *)"b", NULL};
    char *fewer_names[] = {NULL};
    char *wrong_order[] = {(char *)"a", (char *)"", NULL};
    char *repeated[] = {(char *)"a", (char *)"a", NULL};
    assert(!PyArg_ParseTupleAndKeywords(args, NULL, "|i", more_names, &last)); expect_error(PyExc_SystemError);
    assert(!PyArg_ParseTupleAndKeywords(args, NULL, "|i", fewer_names, &last)); expect_error(PyExc_SystemError);
    assert(!PyArg_ParseTupleAndKeywords(args, NULL, "|ii", wrong_order, &last, &last)); expect_error(PyExc_SystemError);
    assert(!PyArg_ParseTupleAndKeywords(args, NULL, "|ii", repeated, &last, &last)); expect_error(PyExc_SystemError);
    assert(!PyArg_ParseTupleAndKeywords(args, NULL, "$i", more_names, &last)); expect_error(PyExc_SystemError);
    assert(!PyArg_ParseTuple(args, "|$i", &last)); expect_error(PyExc_SystemError);
    assert(!PyArg_ParseTuple(args, "|O&iQ", allocating_converter, &first, &last)); expect_error(PyExc_NotImplementedError);
    assert(conversions_live == 0);
    Py_DECREF(args);
    args = PyTuple_Pack(1, Py_True);
    assert(PyArg_ParseTuple(args, "O!", &PyLong_Type, &typed)); assert(typed == Py_True); Py_DECREF(args);
}
static void keyword_methods(PyObject *module) {
    PyObject *method = PyObject_GetAttrString(module, "summarize"); assert(method);
    PyObject *args = Py_BuildValue("([iii])", 1, 2, 3);
    PyObject *kwargs = Py_BuildValue("{s:s}", "label", "custom");
    Py_ssize_t args_refs = Py_REFCNT(args), kwargs_refs = Py_REFCNT(kwargs);
    PyObject *result = PyObject_Call(method, args, kwargs); assert(result);
    assert(PyFloat_AsDouble(PyDict_GetItemString(result, "total")) == 12.0);
    assert(!strcmp(PyUnicode_AsUTF8(PyDict_GetItemString(result, "label")), "custom")); Py_DECREF(result);
    assert(Py_REFCNT(args) == args_refs && Py_REFCNT(kwargs) == kwargs_refs);
    assert(!PyDict_SetItemString(kwargs, "values", Py_None));
    assert(!PyObject_Call(method, args, kwargs)); expect_error(PyExc_TypeError); Py_DECREF(kwargs);
    kwargs = Py_BuildValue("{s:i}", "enabled", 0);
    result = PyObject_Call(method, args, kwargs); assert(result);
    assert(PyFloat_AsDouble(PyDict_GetItemString(result, "total")) == 0.0); Py_DECREF(result); Py_DECREF(kwargs);
    kwargs = Py_BuildValue("{i:i}", 1, 2);
    assert(!PyObject_Call(method, args, kwargs)); expect_error(PyExc_TypeError); Py_DECREF(kwargs);
    PyObject *nul_key = PyUnicode_FromStringAndSize("factor\0ignored", 14);
    kwargs = PyDict_New(); assert(!PyDict_SetItem(kwargs, nul_key, Py_None)); Py_DECREF(nul_key);
    assert(!PyObject_Call(method, args, kwargs)); expect_error(PyExc_TypeError); Py_DECREF(kwargs);
    assert(!PyObject_Call(method, args, args)); expect_error(PyExc_TypeError);
    Py_DECREF(args); Py_DECREF(method);
    method = PyObject_GetAttrString(module, "converted_label");
    args = Py_BuildValue("(ss)", "owned", "not an int");
    assert(!PyObject_CallObject(method, args)); expect_error(PyExc_TypeError);
    assert(capi_converter_live == 0); Py_DECREF(args); Py_DECREF(method);
    method = PyObject_GetAttrString(module, "tick"); args = PyTuple_New(0); kwargs = PyDict_New();
    result = PyObject_Call(method, args, kwargs); assert(result); Py_DECREF(result);
    assert(!PyDict_SetItemString(kwargs, "unexpected", Py_None));
    assert(!PyObject_Call(method, args, kwargs)); expect_error(PyExc_TypeError);
    Py_DECREF(args); Py_DECREF(kwargs); Py_DECREF(method);
    method = PyObject_GetAttrString(module, "capture"); args = PyTuple_New(0);
    result = PyObject_CallObject(method, args); assert(result);
    assert(PyTuple_GetItem(result, 0) == args && PyTuple_GetItem(result, 1) == Py_None);
    Py_DECREF(result); Py_DECREF(args); Py_DECREF(method);
}
static void modules_check(void) {
    assert(!PyImport_AppendInittab("capi_demo", PyInit_capi_demo));
    PyObject *m = PyImport_ImportModule("capi_demo"); assert(m);
    PyObject *again = PyImport_ImportModule("capi_demo"); assert(again == m); Py_DECREF(again);
    PyObject *args = Py_BuildValue("(ll)", 12L, 30L), *r = call(m, "add", args);
    assert(r && PyLong_AsLong(r) == 42); Py_DECREF(r); Py_DECREF(args);
    r = call(m, "allocator_roundtrip", NULL); assert(r == Py_True); Py_DECREF(r);
    r = call(m, "call_model", NULL); assert(r); Py_DECREF(r);
    r = call(m, "call_ownership", NULL); assert(r); Py_DECREF(r);
    r = call(m, "capsule_model", NULL); assert(r); Py_DECREF(r);
    r = call(m, "tick", NULL); assert(PyLong_AsLong(r) == 1); Py_DECREF(r);
    r = call(m, "tick", NULL); assert(PyLong_AsLong(r) == 2); Py_DECREF(r);
    args = PyTuple_Pack(1, Py_None); assert(!call(m, "tick", args)); expect_error(PyExc_TypeError); Py_DECREF(args);
    assert(!call(m, "raises", NULL)); expect_error(PyExc_ValueError);
    assert(!call(m, "bad_null", NULL)); expect_error(PyExc_SystemError);
    assert(!call(m, "bad_result", NULL)); expect_error(PyExc_SystemError);
    keyword_methods(m); Py_DECREF(m);
    assert(!PyImport_ImportModule("missing")); expect_error(PyExc_ImportError);
}
static void bridge(void) {
    pyib_str_table_init(NULL, NULL, 0);
    double list = pyib_list_new(), bytes = pyib_list_new();
    pyib_list_append(bytes, 97, PYIB_TAG_INT); pyib_list_append(bytes, 0, PYIB_TAG_INT); pyib_list_append(bytes, 98, PYIB_TAG_INT);
    pyib_list_append(list, 42, PYIB_TAG_INT); pyib_list_append(list, bytes, PYIB_TAG_BYTES);
    PyObject *copy = PyibCAPI_FromValue(list, PYIB_TAG_LIST); assert(copy);
    /* C objects remain valid after the source table rows are released. */
    pyib_list_release(list); pyib_list_release(bytes);
    double out; int32_t tag; assert(!PyibCAPI_ToValue(copy, &out, &tag));
    assert(tag == PYIB_TAG_LIST); int32_t row = pyib_list_index(out);
    assert(pyib_list_lengths[row] == 2 && pyib_list_tag_ptrs[row][0] == PYIB_TAG_INT && pyib_list_value_ptrs[row][0] == 42);
    assert(pyib_list_lengths[pyib_list_index(pyib_list_value_ptrs[row][1])] == 3); Py_DECREF(copy);
    PyObject *big = PyLong_FromLongLong(9007199254740993LL);
    assert(PyibCAPI_ToValue(big, &out, &tag) == -1); expect_error(PyExc_OverflowError); Py_DECREF(big);
    assert(!PyibCAPI_FromValue(0, PYIB_TAG_PATTERN)); expect_error(PyExc_NotImplementedError);
    PyObject *cycle = PyList_New(0); assert(!PyList_Append(cycle, cycle));
    assert(PyibCAPI_ToValue(cycle, &out, &tag) == -1); expect_error(PyExc_ValueError);
    assert(!PyList_SetItem(cycle, 0, Py_NewRef(Py_None))); Py_DECREF(cycle);
    double module = pyib_str_new("capi_demo", 9), method = pyib_str_new("record", 6);
    double tuple = pyib_tuple_empty();
    out = pyib_capi_call(module, PYIB_TAG_STRING, method, PYIB_TAG_STRING, tuple, PYIB_TAG_TUPLE, &tag);
    assert(tag == PYIB_TAG_DICT && pyib_dict_lengths[pyib_dict_index(out)] == 3);
}
int main(int argc, char **argv) {
    if (argc == 2 && !strcmp(argv[1], "--large-array-scalar")) { capi_large_array_scalar(); return 1; }
    if (argc == 3 && !strcmp(argv[1], "--thread-state-misuse")) { capi_thread_misuse(argv[2]); return 1; }
    reference_checks(); errors_and_formats(); keyword_parsing(); modules_check();
    capi_type_checks(); capi_buffer_checks(); capi_module_checks(); capi_error_checks(); capi_ndarray_checks();
    if (argc == 1) { bridge(); capi_array_checks(); }
    PyibCAPI_ClearModules(); assert(capi_fixture_freed == 1); assert(capi_phase_freed == 1); assert(!PyErr_Occurred());
    puts("C API conformance passed"); return 0;
}
