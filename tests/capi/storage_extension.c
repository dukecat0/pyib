#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <pythread.h>
#include <assert.h>
#include <pthread.h>

typedef struct { PyThread_type_lock lock; long total; } Counter;
static void *count_worker(void *pointer) {
    Counter *counter = pointer;
    for (int i = 0; i < 2000; i++) {
        assert(PyThread_acquire_lock(counter->lock, WAIT_LOCK)); counter->total++;
        PyThread_release_lock(counter->lock);
    }
    return NULL;
}
static void *release_worker(void *pointer) { PyThread_release_lock(pointer); return NULL; }
static void append(PyObject *list, PyObject *value) { assert(value && !PyList_Append(list, value)); Py_DECREF(value); }
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static void info(PyObject *out, PyObject *s) {
    assert(s && !PyUnicode_READY(s));
    append(out, Py_BuildValue("(inni)", PyUnicode_KIND(s), PyUnicode_GET_LENGTH(s), PyUnicode_GetLength(s), PyUnicode_IS_ASCII(s)));
    Py_UCS4 *copy = PyUnicode_AsUCS4Copy(s); assert(copy);
    Py_UCS4 *allocated = PyMem_New(Py_UCS4, PyUnicode_GET_LENGTH(s) + 1); assert(allocated);
    assert(PyUnicode_AsUCS4(s, allocated, PyUnicode_GET_LENGTH(s) + 1, 1) == allocated);
    PyObject *codes = PyList_New(0); assert(codes);
    for (Py_ssize_t i = 0; i < PyUnicode_GET_LENGTH(s); i++) {
        assert(copy[i] == PyUnicode_READ_CHAR(s, i) && allocated[i] == copy[i]);
        assert(PyUnicode_ReadChar(s, i) == copy[i]); append(codes, PyLong_FromUnsignedLong(copy[i]));
    }
    assert(copy[PyUnicode_GET_LENGTH(s)] == 0 && allocated[PyUnicode_GET_LENGTH(s)] == 0);
    PyMem_Free(copy); PyMem_Free(allocated); append(out, codes);
}
static void digits(PyObject *out, PyObject *integer) {
    assert(integer); PyLongObject *o = (PyLongObject *)integer;
    Py_ssize_t n = (Py_ssize_t)(o->long_value.lv_tag >> 3);
    PyObject *parts = PyTuple_New(n); assert(parts);
    for (Py_ssize_t i = 0; i < n; i++) PyTuple_SET_ITEM(parts, i, PyLong_FromUnsignedLong(o->long_value.ob_digit[i]));
    append(out, Py_BuildValue("(inO)", _PyLong_Sign(integer), n, parts)); Py_DECREF(parts); Py_DECREF(integer);
}
static PyObject *model(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored; PyObject *out = PyList_New(0); assert(out);
    PyThread_type_lock lock = PyThread_allocate_lock(); assert(lock);
    assert(PyThread_acquire_lock(lock, WAIT_LOCK)); assert(!PyThread_acquire_lock(lock, NOWAIT_LOCK));
    pthread_t thread; assert(!pthread_create(&thread, NULL, release_worker, lock)); assert(!pthread_join(thread, NULL));
    assert(PyThread_acquire_lock(lock, NOWAIT_LOCK));
    /* Freeing a held lock with no remaining users is valid. */
    PyThread_free_lock(lock);
    Counter counter = {.lock=PyThread_allocate_lock()}; assert(counter.lock);
    pthread_t workers[4];
    assert(PyThread_acquire_lock(counter.lock, WAIT_LOCK));
    for (int i = 0; i < 4; i++) assert(!pthread_create(&workers[i], NULL, count_worker, &counter));
    PyThread_release_lock(counter.lock);
    for (int i = 0; i < 4; i++) assert(!pthread_join(workers[i], NULL));
    assert(counter.total == 8000); append(out, PyLong_FromLong(counter.total)); PyThread_free_lock(counter.lock);
    digits(out, PyLong_FromLong(0)); digits(out, PyLong_FromLong(-1));
    digits(out, PyLong_FromLongLong(LLONG_MIN)); digits(out, PyLong_FromLongLong(LLONG_MAX));
    digits(out, PyLong_FromUnsignedLongLong(ULLONG_MAX)); digits(out, Py_NewRef(Py_True)); digits(out, Py_NewRef(Py_False));
    assert(PyLong_SHIFT == 30 && sizeof(digit) == 4);
    PyLongObject *written = _PyLong_New(3); assert(written);
    written->long_value.lv_tag = (uintptr_t)3 << 3;
    written->long_value.ob_digit[0] = PyLong_MASK; written->long_value.ob_digit[1] = PyLong_MASK; written->long_value.ob_digit[2] = 15;
    assert(PyLong_AsUnsignedLongLong((PyObject *)written) == ULLONG_MAX && !PyErr_Occurred()); digits(out, (PyObject *)written);
    written = _PyLong_New(3); assert(written);
    written->long_value.lv_tag = ((uintptr_t)3 << 3) | 2;
    written->long_value.ob_digit[0] = 0; written->long_value.ob_digit[1] = 0; written->long_value.ob_digit[2] = 8;
    assert(PyLong_AsLongLong((PyObject *)written) == LLONG_MIN && !PyErr_Occurred()); digits(out, (PyObject *)written);
    PyObject *small = PyLong_FromLong(42); assert(small); append(out, PyLong_FromLong(_PyLong_AsInt(small))); Py_DECREF(small);
    const Py_UCS4 values[] = {0, 65, 127, 128, 255, 256, 65535, 65536, 0x10ffff, 0xd800, 0xdfff};
    for (int i = 0; i < 11; i++) {
        PyObject *s = PyUnicode_FromKindAndData(PyUnicode_4BYTE_KIND, &values[i], 1); assert(s); info(out, s);
        PyObject *same = PyUnicode_FromOrdinal((int)values[i]); assert(same);
        assert(_PyUnicode_EQ(s, same) && PyObject_Hash(s) == PyObject_Hash(same));
        Py_DECREF(s); Py_DECREF(same);
    }
    const Py_UCS1 latin[] = {65, 0, 255}; const Py_UCS2 bmp[] = {0x1234, 0xffff};
    PyObject *s = PyUnicode_FromKindAndData(1, latin, 3); assert(s); info(out, s);
    PyObject *bytes = PyUnicode_AsLatin1String(s); assert(bytes && PyBytes_GET_SIZE(bytes) == 3 && !memcmp(PyBytes_AS_STRING(bytes), latin, 3)); Py_DECREF(bytes);
    append(out, Py_NewRef(s)); Py_DECREF(s);
    s = PyUnicode_FromKindAndData(2, bmp, 2); assert(s); info(out, s); Py_DECREF(s);
    s = PyUnicode_FromWideChar(L"a\u00e9\U0001f600", -1); assert(s); info(out, s); append(out, s);
    s = PyUnicode_FromStringAndSize("a\xc3\xa9\xf0\x9f\x98\x80\0", 8); assert(s); info(out, s);
    Py_ssize_t n = -1; const char *utf8 = PyUnicode_AsUTF8AndSize(s, &n); assert(utf8 && n == 8 && utf8[8] == 0);
    assert(PyUnicode_AsUTF8(s) == utf8); bytes = PyUnicode_AsUTF8String(s); assert(bytes && PyBytes_GET_SIZE(bytes) == n);
    assert(!memcmp(PyBytes_AS_STRING(bytes), utf8, (size_t)n)); Py_DECREF(bytes);
    append(out, PyUnicode_Substring(s, 1, 3)); append(out, PyUnicode_Substring(s, 99, 100)); Py_DECREF(s);
    for (int kind = 1; kind <= 4; kind *= 2) {
        Py_UCS4 maximum = kind == 1 ? 127 : kind == 2 ? 0xffff : 0x10ffff;
        s = PyUnicode_New(3, maximum); assert(s);
        assert(!PyUnicode_WriteChar(s, 0, 'a') && !PyUnicode_WriteChar(s, 1, maximum) && !PyUnicode_WriteChar(s, 2, 0));
        info(out, s); Py_DECREF(s);
    }
    s = PyUnicode_New(2, 0x10ffff); assert(s);
    PyUnicode_WRITE(PyUnicode_KIND(s), PyUnicode_DATA(s), 0, 0x1f600);
    PyUnicode_WRITE(PyUnicode_KIND(s), PyUnicode_DATA(s), 1, 0x00e9); info(out, s); append(out, s);
    PyObject *left = PyUnicode_FromString("left"), *right = PyUnicode_FromString("\xc3\xa9"), *sep = PyUnicode_FromString("-"); assert(left && right && sep);
    append(out, PyUnicode_Concat(left, right)); PyUnicode_Append(&left, right); assert(left); append(out, Py_NewRef(left));
    PyUnicode_AppendAndDel(&left, PyUnicode_FromString("tail")); assert(left); append(out, Py_NewRef(left));
    PyObject *empty = PyUnicode_FromString(""); assert(empty);
    PyObject *items = PyTuple_Pack(3, left, right, empty); Py_DECREF(empty); assert(items);
    append(out, PyUnicode_Join(sep, items)); Py_DECREF(items);
    append(out, PyLong_FromLong(PyUnicode_Compare(left, right))); assert(!PyErr_Occurred());
    append(out, PyLong_FromLong(PyUnicode_CompareWithASCIIString(left, "left"))); assert(!PyErr_Occurred());
    Py_DECREF(left); Py_DECREF(right); Py_DECREF(sep);
    Py_UCS4 surrogates[] = {0xd800, 'x', 0xdfff}; s = PyUnicode_FromKindAndData(4, surrogates, 3); assert(s);
    right = PyUnicode_FromOrdinal(0xd800); assert(right && PySequence_Contains(s, right));
    PyObject *one = PySequence_GetItem(s, 0); assert(one && _PyUnicode_EQ(one, right)); Py_DECREF(one); Py_DECREF(right);
    PyObject *step = PyLong_FromLong(-1); assert(step);
    PyObject *slice = PySlice_New(NULL, NULL, step); Py_DECREF(step); assert(slice);
    right = PyObject_GetItem(s, slice); assert(right); info(out, right); Py_DECREF(right); Py_DECREF(slice);
    assert(PyObject_Hash(s) != -1); Py_DECREF(s);
    assert(!PyErr_Occurred()); return out;
}
static PyObject *errors(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored;
    assert(!PyUnicode_FromStringAndSize("\xc0\x80", 2)); expect(PyExc_UnicodeDecodeError);
    assert(!PyUnicode_FromStringAndSize("\xed\xa0\x80", 3)); expect(PyExc_UnicodeDecodeError);
    assert(!PyUnicode_FromStringAndSize(NULL, 1)); expect(PyExc_SystemError);
    assert(!PyUnicode_FromOrdinal(-1)); expect(PyExc_ValueError);
    assert(!PyUnicode_FromOrdinal(0x110000)); expect(PyExc_ValueError);
    PyObject *s = PyUnicode_FromOrdinal(0xd800); assert(s);
    assert(!PyUnicode_AsUTF8(s)); expect(PyExc_UnicodeEncodeError); Py_DECREF(s);
    s = PyUnicode_FromString("\xc3\xa9"); assert(s); assert(!PyUnicode_AsASCIIString(s)); expect(PyExc_UnicodeEncodeError); Py_DECREF(s);
    s = PyUnicode_FromString("\xf0\x9f\x98\x80"); assert(s); assert(!PyUnicode_AsLatin1String(s)); expect(PyExc_UnicodeEncodeError); Py_DECREF(s);
    s = PyUnicode_New(3, 127); assert(s);
    assert(PyUnicode_WriteChar(s, 0, 256) == -1); expect(PyExc_ValueError);
    assert(PyUnicode_WriteChar(s, 3, 'x') == -1); expect(PyExc_IndexError);
    Py_INCREF(s); assert(PyUnicode_WriteChar(s, 0, 'x') == -1); expect(PyExc_SystemError); Py_DECREF(s);
    assert(PyObject_Hash(s) != -1); assert(PyUnicode_WriteChar(s, 0, 'x') == -1); expect(PyExc_SystemError);
    Py_UCS4 too_small[2] = {42, 42}; assert(!PyUnicode_AsUCS4(s, too_small, 2, 1)); expect(PyExc_SystemError); assert(too_small[0] == 0);
    assert(!PyUnicode_Substring(s, -1, 2)); expect(PyExc_IndexError); Py_DECREF(s);
    assert(!PyUnicode_New(-1, 127)); expect(PyExc_SystemError);
    assert(!PyUnicode_New(1, 0x110000)); expect(PyExc_SystemError);
    s = PyLong_FromLongLong(2147483648LL); assert(s);
    assert(_PyLong_AsInt(s) == -1); expect(PyExc_OverflowError); Py_DECREF(s);
    return PyLong_FromLong(17);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="storage_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_storage_demo(void) { return PyModule_Create(&def); }
