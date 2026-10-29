#include "capi/pyib_capi.h"
#include "pyib_rt.h"
#include <assert.h>
#include <stdio.h>

static void expected(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
void capi_buffer_checks(void) {
    PyObject *bytes = PyBytes_FromString("abcd"), *memory = PyMemoryView_FromObject(bytes);
    assert(memory && PyMemoryView_Check(memory)); assert(PyMemoryView_GET_BASE(memory) == bytes);
    Py_DECREF(bytes);
    PyObject *nested = PyMemoryView_FromObject(memory);
    assert(nested && PyMemoryView_GET_BASE(nested) == PyMemoryView_GET_BASE(memory));
    Py_DECREF(memory);
    Py_buffer export;
    assert(!PyObject_GetBuffer(nested, &export, PyBUF_FULL_RO)); Py_DECREF(nested);
    assert(export.obj && export.len == 4 && export.shape[0] == 4 && export.strides[0] == 1);
    assert(!memcmp(export.buf, "abcd", 4)); PyBuffer_Release(&export); PyBuffer_Release(&export);
    signed char data[12]; for (int i = 0; i < 12; i++) data[i] = (signed char)i;
    Py_ssize_t shape[] = {2, 3}, strides[] = {6, 2};
    Py_buffer v = {0}; v.buf = data; v.len = 6; v.itemsize = 1; v.ndim = 2;
    v.shape = shape; v.strides = strides; v.format = "b";
    memory = PyMemoryView_FromBuffer(&v); assert(memory && !PyMemoryView_GET_BASE(memory));
    assert(PyMemoryView_GET_BUFFER(memory)->shape != shape);
    shape[0] = 1; assert(PyMemoryView_GET_BUFFER(memory)->shape[0] == 2); shape[0] = 2;
    assert(!PyBuffer_IsContiguous(&v, 'C') && !PyBuffer_IsContiguous(&v, 'F'));
    assert(PyObject_GetBuffer(memory, &export, PyBUF_SIMPLE) == -1); expected(PyExc_BufferError); assert(!export.obj);
    assert(PyObject_GetBuffer(memory, &export, PyBUF_C_CONTIGUOUS) == -1); expected(PyExc_BufferError);
    assert(!PyObject_GetBuffer(memory, &export, PyBUF_FULL));
    char c[6], f[6];
    assert(!PyBuffer_ToContiguous(c, &export, 6, 'C')); assert(!memcmp(c, "\0\2\4\6\10\12", 6));
    assert(!PyBuffer_ToContiguous(f, &export, 6, 'F')); assert(!memcmp(f, "\0\6\2\10\4\12", 6));
    Py_ssize_t index[] = {1, 2}; assert(PyBuffer_GetPointer(&export, index) == data + 10);
    assert(!PyBuffer_FromContiguous(&export, "abcdef", 6, 'F'));
    assert(data[0] == 'a' && data[6] == 'b' && data[2] == 'c' && data[10] == 'f' && data[1] == 1);
    PyObject *copy = PyibCAPI_MemoryViewFromCopy(&export); assert(copy);
    assert(PyBuffer_IsContiguous(PyMemoryView_GET_BUFFER(copy), 'C'));
    PyBuffer_Release(&export); Py_DECREF(memory); Py_DECREF(copy);
    /* Genuine Fortran storage accepts F/ANY requests and refuses C requests. */
    strides[0] = 1; strides[1] = 2;
    assert(!PyBuffer_IsContiguous(&v, 'C') && PyBuffer_IsContiguous(&v, 'F'));
    memory = PyMemoryView_FromBuffer(&v); assert(memory);
    assert(!PyObject_GetBuffer(memory, &export, PyBUF_F_CONTIGUOUS)); PyBuffer_Release(&export);
    assert(!PyObject_GetBuffer(memory, &export, PyBUF_ANY_CONTIGUOUS)); PyBuffer_Release(&export);
    assert(PyObject_GetBuffer(memory, &export, PyBUF_C_CONTIGUOUS) == -1); expected(PyExc_BufferError); Py_DECREF(memory);
    /* Reversed external views, including a shape-less single axis. */
    for (int i = 0; i < 12; i++) data[i] = (signed char)i;
    Py_ssize_t reverse_shape = 4, reverse_stride = -2;
    v.buf = data + 6; v.ndim = 1; v.len = 4; v.shape = &reverse_shape; v.strides = &reverse_stride;
    assert(!PyBuffer_ToContiguous(c, &v, 4, 'C')); assert(!memcmp(c, "\6\4\2\0", 4));
    v.shape = NULL;
    assert(!PyBuffer_ToContiguous(c, &v, 4, 'C')); assert(!memcmp(c, "\6\4\2\0", 4));
    memory = PyMemoryView_FromMemory((char *)data, 12, PyBUF_WRITE); assert(memory);
    assert(PyObject_GetBuffer(memory, &export, PyBUF_FORMAT) == -1); expected(PyExc_BufferError);
    assert(!PyObject_GetBuffer(memory, &export, PyBUF_SIMPLE)); assert(export.ndim == 1 && !export.shape && !export.format);
    PyBuffer_Release(&export); Py_DECREF(memory);
    /* Invalid descriptors are refused before dereferencing their data. */
    v.buf = NULL; assert(!PyMemoryView_FromBuffer(&v)); expected(PyExc_BufferError);
    v.buf = data; v.shape = &reverse_shape; v.len = 3;
    assert(!PyMemoryView_FromBuffer(&v)); expected(PyExc_BufferError);
    v.len = 4; Py_ssize_t indirect = 0; v.suboffsets = &indirect;
    assert(!PyMemoryView_FromBuffer(&v)); expected(PyExc_NotImplementedError); v.suboffsets = NULL;
    v.readonly = 1; assert(PyBuffer_FromContiguous(&v, "abcd", 4, 'C') == -1); expected(PyExc_BufferError);
    Py_ssize_t huge_shape[3] = {0, PY_SSIZE_T_MAX, PY_SSIZE_T_MAX};
    v.len = 0; v.ndim = 3; v.shape = huge_shape; v.strides = NULL;
    assert(!PyMemoryView_FromBuffer(&v)); expected(PyExc_OverflowError);
    Py_ssize_t three = 3, huge_stride = PY_SSIZE_T_MAX, last_index = 2;
    v.len = 3; v.ndim = 1; v.shape = &three; v.strides = &huge_stride;
    assert(!PyBuffer_GetPointer(&v, &last_index)); expected(PyExc_OverflowError);
    /* Parsing owns the lease until explicit release or a later parse error. */
    bytes = PyBytes_FromStringAndSize("a\0b", 3);
    PyObject *args = PyTuple_Pack(2, bytes, Py_None); int value = 7;
    Py_ssize_t refs = Py_REFCNT(bytes); Py_buffer parsed = {0};
    assert(!PyArg_ParseTuple(args, "y*i", &parsed, &value)); expected(PyExc_TypeError);
    assert(!parsed.obj && Py_REFCNT(bytes) == refs); Py_DECREF(args);
    args = PyTuple_Pack(1, bytes);
    assert(!PyArg_ParseTuple(args, "w*", &parsed)); expected(PyExc_TypeError); Py_DECREF(args); Py_DECREF(bytes);
    PyObject *text = PyUnicode_FromString("hé"); args = PyTuple_Pack(1, text);
    assert(PyArg_ParseTuple(args, "s*", &parsed)); assert(parsed.len == 3 && parsed.readonly);
    Py_DECREF(args); Py_DECREF(text); assert(!memcmp(parsed.buf, "hé", 3)); PyBuffer_Release(&parsed);
    args = PyTuple_Pack(1, Py_None); assert(PyArg_ParseTuple(args, "z*", &parsed));
    assert(!parsed.obj && !parsed.buf && parsed.len == 0); PyBuffer_Release(&parsed); Py_DECREF(args);
    assert(!PyErr_Occurred());
}
void capi_array_checks(void) {
    int64_t shape[] = {2, 3}; double array = pyib_array_new_shape(PYIB_DTYPE_I64, 2, shape);
    int64_t *raw = pyib_array_data[pyib_id_index_of(array)];
    for (int i = 0; i < 6; i++) raw[i] = INT64_C(9007199254740993) + i;
    double transpose = pyib_array_transpose(array);
    PyObject *memory = PyibCAPI_FromValue(transpose, PYIB_TAG_ARRAY); assert(memory);
    pyib_array_release(transpose); pyib_array_release(array);
    Py_buffer v; assert(!PyObject_GetBuffer(memory, &v, PyBUF_FULL));
    assert(v.ndim == 2 && v.shape[0] == 3 && v.shape[1] == 2 && v.itemsize == 8);
    assert(((int64_t *)v.buf)[1] == INT64_C(9007199254740996));
    ((int64_t *)v.buf)[0] = INT64_MAX; PyBuffer_Release(&v);
    int32_t tag; double out; assert(!PyibCAPI_ToValue(memory, &out, &tag)); Py_DECREF(memory);
    assert(tag == PYIB_TAG_ARRAY && pyib_array_dtype(out) == PYIB_DTYPE_I64);
    assert(((int64_t *)pyib_array_data[pyib_id_index_of(out)])[0] == INT64_MAX); pyib_array_release(out);
    /* Exact float16 bit copies, including a noncanonical NaN payload. */
    shape[0] = 2; array = pyib_array_new_shape(PYIB_DTYPE_F16, 1, shape);
    uint16_t *half = pyib_array_data[pyib_id_index_of(array)]; half[0] = 0x7c01; half[1] = 0x8000;
    memory = PyibCAPI_FromValue(array, PYIB_TAG_ARRAY); assert(memory);
    assert(!PyibCAPI_ToValue(memory, &out, &tag));
    assert(!memcmp(pyib_array_data[pyib_id_index_of(out)], half, 4));
    Py_DECREF(memory); pyib_array_release(array); pyib_array_release(out);
    /* Unsupported structured/endian formats never silently coerce. */
    char data[8] = {0}; Py_buffer external = {0}; Py_ssize_t count = 1;
    external.buf = data; external.len = external.itemsize = 8; external.ndim = 1; external.shape = &count; external.format = ">d";
    memory = PyMemoryView_FromBuffer(&external); assert(memory);
    assert(PyibCAPI_ToValue(memory, &out, &tag) == -1); expected(PyExc_NotImplementedError); Py_DECREF(memory);
}
