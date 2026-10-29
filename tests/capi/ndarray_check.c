#include "capi/pyib_ndarray.h"
#include "capi/pyib_capi.h"
#include "pyib_rt.h"
#include <assert.h>
#include <string.h>
static void expected(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static void complex_checks(void) {
    double source[] = {1, 10, 2, 20, 3, 30, 4, 40, 5, 50, 6, 60};
    Py_ssize_t shape[] = {3, 2, 2}, strides[] = {16, 48, 8};
    Py_buffer view = {0}; view.buf = source; view.len = sizeof(source); view.itemsize = 8;
    view.ndim = 3; view.shape = shape; view.strides = strides; view.format = "d";
    PyObject *memory = PyMemoryView_FromBuffer(&view); assert(memory);
    PyObject *array = PyibArray_FromBufferType(memory, 15); assert(array && Py_REFCNT(memory) == 1);
    Py_DECREF(memory);
    const double expected_data[] = {1, 10, 4, 40, 2, 20, 5, 50, 3, 30, 6, 60};
    assert(PyibArray_TypeNum((PyibArray *)array) == 15 && PyibArray_Size((PyibArray *)array) == 6);
    assert(PyibArray_NDim((PyibArray *)array) == 2 && PyibArray_ItemSize((PyibArray *)array) == 16);
    assert(PyibArray_NBytes((PyibArray *)array) == sizeof(source));
    assert(PyibArray_Dims((PyibArray *)array)[1] == 2 && PyibArray_Strides((PyibArray *)array)[1] == 16);
    assert(!memcmp(PyibArray_Data((PyibArray *)array), expected_data, sizeof(expected_data)));
    Py_buffer exported; assert(!PyObject_GetBuffer(array, &exported, PyBUF_FULL));
    assert(exported.ndim == 2 && exported.itemsize == 16 && !strcmp(exported.format, "Zd"));
    assert(exported.shape[0] == 3 && exported.shape[1] == 2 && exported.strides[0] == 32);
    Py_DECREF(array);
    memory = PyMemoryView_FromBuffer(&exported); assert(memory);
    double value; int32_t tag; assert(!PyibCAPI_ToValue(memory, &value, &tag)); Py_DECREF(memory);
    PyBuffer_Release(&exported);
    assert(tag == PYIB_TAG_ARRAY && pyib_array_dtype(value) == PYIB_DTYPE_F64 && pyib_array_ndim(value) == 3);
    assert(pyib_array_shape_at(value, 2) == 2);
    assert(!memcmp(pyib_array_data[pyib_id_index_of(value)], expected_data, sizeof(expected_data)));
    pyib_array_release(value); assert(source[0] == 1);
    /* Exported complex views can also have negative item strides. */
    Py_ssize_t count = 3, backwards = -32;
    view.buf = source + 10; view.len = 48; view.itemsize = 16; view.ndim = 1;
    view.shape = &count; view.strides = &backwards; view.format = "Zd";
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    const double reverse[] = {6, 60, 4, 40, 2, 20};
    assert(!PyibCAPI_ToValue(memory, &value, &tag));
    assert(pyib_array_ndim(value) == 2 && pyib_array_shape_at(value, 0) == 3);
    assert(!memcmp(pyib_array_data[pyib_id_index_of(value)], reverse, sizeof(reverse))); pyib_array_release(value);
    array = PyibArray_FromBuffer(memory); Py_DECREF(memory); assert(array);
    assert(!memcmp(PyibArray_Data((PyibArray *)array), reverse, sizeof(reverse))); Py_DECREF(array);
    /* Complex scalar bit copies preserve a signaling NaN payload and -0. */
    uint64_t bits[] = {UINT64_C(0x7ff0000000000001), UINT64_C(0x8000000000000000)};
    view.buf = bits; view.len = view.itemsize = 16; view.ndim = 0;
    view.shape = view.strides = NULL; view.format = "=Zd";
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    array = PyibArray_FromBuffer(memory); Py_DECREF(memory); assert(array);
    assert(PyibArray_NDim((PyibArray *)array) == 0 && !PyibArray_Dims((PyibArray *)array) &&
           !PyibArray_Strides((PyibArray *)array) && !PyErr_Occurred());
    assert(PyibArray_Size((PyibArray *)array) == 1 && !PyibCAPI_ToValue(array, &value, &tag)); Py_DECREF(array);
    assert(pyib_array_ndim(value) == 1 && pyib_array_shape_at(value, 0) == 2);
    assert(!memcmp(pyib_array_data[pyib_id_index_of(value)], bits, sizeof(bits))); pyib_array_release(value);
    view.format = ">Zd"; memory = PyMemoryView_FromBuffer(&view); assert(memory);
    assert(!PyibArray_FromBuffer(memory)); expected(PyExc_NotImplementedError);
    assert(PyibCAPI_ToValue(memory, &value, &tag) == -1); expected(PyExc_NotImplementedError); Py_DECREF(memory);
    Py_ssize_t dimensions[PyBUF_MAX_NDIM];
    for (int i = 0; i < PyBUF_MAX_NDIM; i++) dimensions[i] = 1;
    view.format = "Zd"; view.ndim = PyBUF_MAX_NDIM; view.shape = dimensions;
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    assert(PyibCAPI_ToValue(memory, &value, &tag) == -1); expected(PyExc_OverflowError); Py_DECREF(memory);
    /* A malformed pair shape must not leave the input buffer leased. */
    double invalid[] = {1, 2, 3}; Py_ssize_t three = 3;
    view.buf = invalid; view.len = sizeof(invalid); view.itemsize = 8;
    view.ndim = 1; view.shape = &three; view.format = "d";
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    assert(!PyibArray_FromBufferType(memory, 15)); expected(PyExc_ValueError);
    assert(Py_REFCNT(memory) == 1); Py_DECREF(memory);
}
static void int32_checks(void) {
    int64_t source[] = {INT32_MIN, 0, INT32_MAX, -1};
    Py_ssize_t shape[] = {2, 2}, strides[] = {8, 16};
    Py_buffer view = {0}; view.buf = source; view.len = sizeof(source); view.itemsize = 8;
    view.ndim = 2; view.shape = shape; view.strides = strides; view.format = "q";
    PyObject *memory = PyMemoryView_FromBuffer(&view); assert(memory);
    PyObject *array = PyibArray_FromBufferType(memory, 5); assert(array && Py_REFCNT(memory) == 1);
    Py_DECREF(memory);
    const int32_t expected_data[] = {INT32_MIN, INT32_MAX, 0, -1};
    assert(PyibArray_TypeNum((PyibArray *)array) == 5 && PyibArray_Size((PyibArray *)array) == 4);
    assert(!memcmp(PyibArray_Data((PyibArray *)array), expected_data, sizeof(expected_data)));
    Py_buffer exported; assert(!PyObject_GetBuffer(array, &exported, PyBUF_FULL));
    assert(exported.itemsize == 4 && !strcmp(exported.format, "i")); Py_DECREF(array);
    memory = PyMemoryView_FromBuffer(&exported); assert(memory);
    double value; int32_t tag; assert(!PyibCAPI_ToValue(memory, &value, &tag)); Py_DECREF(memory);
    PyBuffer_Release(&exported);
    assert(tag == PYIB_TAG_ARRAY && pyib_array_dtype(value) == PYIB_DTYPE_I64);
    const int64_t widened[] = {INT32_MIN, INT32_MAX, 0, -1};
    assert(!memcmp(pyib_array_data[pyib_id_index_of(value)], widened, sizeof(widened)));
    pyib_array_release(value);
    source[0] = (int64_t)INT32_MAX + 1;
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    assert(!PyibArray_FromBufferType(memory, 5)); expected(PyExc_OverflowError); assert(Py_REFCNT(memory) == 1);
    source[0] = (int64_t)INT32_MIN - 1;
    assert(!PyibArray_FromBufferType(memory, 5)); expected(PyExc_OverflowError); assert(Py_REFCNT(memory) == 1);
    Py_DECREF(memory);
    int32_t narrow[] = {INT32_MIN, INT32_MAX}; Py_ssize_t two = 2;
    view.buf = narrow; view.len = sizeof(narrow); view.itemsize = 4; view.ndim = 1;
    view.shape = &two; view.strides = NULL; view.format = "=i";
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    array = PyibArray_FromBuffer(memory); Py_DECREF(memory); assert(array);
    assert(PyibArray_TypeNum((PyibArray *)array) == 5);
    assert(!memcmp(PyibArray_Data((PyibArray *)array), narrow, sizeof(narrow))); Py_DECREF(array);
}
void capi_ndarray_checks(void) {
    complex_checks();
    int32_checks();
    assert(!PyibArray_ImportAPI(PYIB_NUMPY_CAPI_VERSION));
    assert(PyibArray_ImportAPI(-1) == -1); expected(PyExc_ImportError);
    double source[] = {1, 2, 3, 4, 5, 6};
    Py_ssize_t shape[] = {3, 2}, strides[] = {8, 24};
    Py_buffer view = {0}; view.buf = source; view.len = sizeof(source); view.itemsize = 8;
    view.ndim = 2; view.shape = shape; view.strides = strides; view.format = "d";
    PyObject *memory = PyMemoryView_FromBuffer(&view); assert(memory);
    PyObject *array = PyibArray_FromBuffer(memory); Py_DECREF(memory); assert(array);
    assert(PyibArray_TypeNum((PyibArray *)array) == 12 && PyibArray_Size((PyibArray *)array) == 6);
    assert(PyibArray_IsCContiguous((PyibArray *)array) && !PyibArray_IsByteSwapped((PyibArray *)array));
    const double expected_data[] = {1, 4, 2, 5, 3, 6};
    assert(!memcmp(PyibArray_Data((PyibArray *)array), expected_data, sizeof(expected_data)));
    ((double *)PyibArray_Data((PyibArray *)array))[0] = 42; assert(source[0] == 1);
    Py_buffer exported; assert(!PyObject_GetBuffer(array, &exported, PyBUF_FULL));
    assert(exported.obj == array && Py_REFCNT(array) == 2);
    Py_DECREF(array); assert(exported.shape[0] == 3 && ((double *)exported.buf)[0] == 42);
    PyBuffer_Release(&exported);
    const char *formats[] = {"d", "l", "q", "?", "e", "b"};
    const int sizes[] = {8, sizeof(long), 8, 1, 2, 1}, types[] = {12, 7, 9, 0, 23, 1};
    unsigned char bits[8] = {0x01, 0x7c, 0, 0x80, 0xff, 0xff, 0xff, 0x7f};
    Py_ssize_t count = 1;
    view.buf = bits; view.ndim = 1; view.shape = &count; view.strides = NULL;
    for (int i = 0; i < 6; i++) {
        if (i == 1 && sizeof(long) != 8) continue;
        view.format = (char *)formats[i]; view.len = view.itemsize = sizes[i];
        memory = PyMemoryView_FromBuffer(&view); assert(memory);
        array = PyibArray_FromBuffer(memory); Py_DECREF(memory); assert(array);
        assert(PyibArray_TypeNum((PyibArray *)array) == types[i]);
        assert(!memcmp(PyibArray_Data((PyibArray *)array), bits, sizes[i])); Py_DECREF(array);
    }
    view.format = ">d"; view.len = view.itemsize = 8;
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    assert(!PyibArray_FromBuffer(memory)); expected(PyExc_NotImplementedError); Py_DECREF(memory);
    view.format = "d"; view.readonly = 1;
    memory = PyMemoryView_FromBuffer(&view); assert(memory);
    assert(!PyibArray_FromBuffer(memory)); expected(PyExc_BufferError); Py_DECREF(memory);
    assert(!PyibArray_Data((PyibArray *)Py_None)); expected(PyExc_TypeError);
    assert(PyibArray_NDim((PyibArray *)Py_None) == -1); expected(PyExc_TypeError);
    assert(!PyibArray_Dims(NULL)); expected(PyExc_TypeError);
    assert(!PyibArray_Strides((PyibArray *)Py_None)); expected(PyExc_TypeError);
    assert(PyibArray_ItemSize(NULL) == -1); expected(PyExc_TypeError);
    assert(PyibArray_NBytes((PyibArray *)Py_None) == -1); expected(PyExc_TypeError);
    assert(!PyErr_Occurred());
}
void capi_large_array_scalar(void) {
    int64_t shape[] = {1};
    double array = pyib_array_new_shape(PYIB_DTYPE_I64, 1, shape);
    ((int64_t *)pyib_array_data[pyib_id_index_of(array)])[0] = INT64_C(9007199254740993);
    double scalar = pyib_array_scalar_element(array, 0); int32_t tag;
    (void)pyib_capi_scalar_operand(scalar, PYIB_TAG_ARRAY, &tag);
    assert(!"large scalar conversion must fail before returning a rounded integer");
}
