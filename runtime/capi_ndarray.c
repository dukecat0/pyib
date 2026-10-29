/* Owned array objects used by the opt-in NumPy source API. All storage and
 * strided-buffer metadata are copied; no native runtime tables are borrowed. */
#include "capi/pyib_capi.h"
#include "capi/pyib_ndarray.h"

struct PyibArray { PyObject_HEAD PyObject *memory; int type_num; };
static void destroy_array(PyObject *object) {
    Py_DECREF(((PyibArray *)object)->memory); free(object);
}
static int export_array(PyObject *object, Py_buffer *view, int flags) {
    PyibArray *array = (PyibArray *)object;
    if (PyObject_GetBuffer(array->memory, view, flags)) return -1;
    PyObject *owner = view->obj;
    view->obj = Py_NewRef(object); Py_DECREF(owner); return 0;
}
static PyBufferProcs buffer = {export_array, NULL};
PyTypeObject PyibArray_Type = {
    .ob_refcnt = PY_SSIZE_T_MAX, .ob_type = &PyType_Type,
    .tp_name = "pyib.ndarray", .tp_basicsize = sizeof(PyibArray),
    .tp_dealloc = destroy_array, .tp_as_buffer = &buffer,
    .tp_flags = Py_TPFLAGS_READY, .tp_base = &PyBaseObject_Type, .tp_free = free,
    .tp_hash = PyObject_HashNotImplemented
};
int PyibArray_ImportAPI(int version) {
    if (version != PYIB_NUMPY_CAPI_VERSION) {
        PyErr_SetString(PyExc_ImportError, "unsupported pyib NumPy source API version"); return -1;
    }
    return 0;
}
PyObject *PyibArray_FromBufferType(PyObject *object, int requested_type) {
    Py_buffer view;
    if (PyObject_GetBuffer(object, &view, PyBUF_FULL_RO)) return NULL;
    const char *format = view.format ? view.format : "B";
    if (*format == '@') format++;
    int standard = *format == '=';
    if (standard) format++;
    int type_num = -1, expected = 0;
    if (!strcmp(format, "d")) { type_num = 12; expected = 8; }
    else if (!strcmp(format, "Zd")) { type_num = 15; expected = 16; }
    else if (!strcmp(format, "i")) { type_num = 5; expected = 4; }
    else if (!strcmp(format, "q")) { type_num = 9; expected = 8; }
    else if (!standard && !strcmp(format, "l") && sizeof(long) == 8) { type_num = 7; expected = 8; }
    else if (!strcmp(format, "?")) { type_num = 0; expected = 1; }
    else if (!strcmp(format, "e")) { type_num = 23; expected = 2; }
    else if (!strcmp(format, "b")) { type_num = 1; expected = 1; }
    PyObject *memory = NULL;
    if (type_num < 0 || view.itemsize != expected)
        PyErr_SetString(PyExc_NotImplementedError, "unsupported dtype in pyib NumPy source array");
    else if (view.readonly)
        PyErr_SetString(PyExc_BufferError, "pyib NumPy source arrays require writable input buffers");
    else memory = PyibCAPI_MemoryViewFromCopy(&view);
    PyBuffer_Release(&view);
    if (!memory) return NULL;
    if (requested_type != -1 && requested_type != type_num) {
        if (requested_type == 15) {
            Py_buffer *source = PyMemoryView_GET_BUFFER(memory);
            if (type_num != 12) {
                Py_DECREF(memory);
                PyErr_SetString(PyExc_TypeError, "complex pairs require a float64 array"); return NULL;
            }
            if (source->ndim < 1 || source->shape[source->ndim - 1] != 2) {
                Py_DECREF(memory);
                PyErr_SetString(PyExc_ValueError, "complex pairs require a trailing axis of length two"); return NULL;
            }
            Py_buffer converted = *source;
            converted.ndim--; converted.itemsize = 16; converted.format = "Zd";
            converted.strides = NULL; converted.obj = NULL;
            PyObject *copy = PyibCAPI_MemoryViewFromCopy(&converted);
            Py_DECREF(memory); if (!copy) return NULL;
            memory = copy; type_num = 15;
        } else if (requested_type != 5 || (type_num != 7 && type_num != 9)) {
            Py_DECREF(memory);
            PyErr_SetString(PyExc_TypeError, "int32 conversion requires a signed integer array"); return NULL;
        } else {
            Py_buffer *source = PyMemoryView_GET_BUFFER(memory);
            Py_ssize_t count = source->len / 8;
            int32_t *data = malloc(count ? (size_t)count * 4 : 1);
            if (!data) { Py_DECREF(memory); return PyErr_NoMemory(); }
            for (Py_ssize_t i = 0; i < count; i++) {
                int64_t value; memcpy(&value, (char *)source->buf + i * 8, 8);
                if (value < INT32_MIN || value > INT32_MAX) {
                    free(data); Py_DECREF(memory);
                    PyErr_SetString(PyExc_OverflowError, "array element does not fit int32"); return NULL;
                }
                data[i] = (int32_t)value;
            }
            Py_buffer converted = *source;
            converted.buf = data; converted.len = count * 4; converted.itemsize = 4;
            converted.format = "i"; converted.strides = NULL; converted.obj = NULL;
            PyObject *copy = PyibCAPI_MemoryViewFromCopy(&converted);
            free(data); Py_DECREF(memory); if (!copy) return NULL;
            memory = copy; type_num = 5;
        }
    }
    /* NumPy's owned C-order copies use zero strides for every empty axis set. */
    Py_buffer *owned = PyMemoryView_GET_BUFFER(memory);
    if (!owned->len && owned->ndim) memset(owned->strides, 0, (size_t)owned->ndim * sizeof(Py_ssize_t));
    PyibArray *array = calloc(1, sizeof(*array));
    if (!array) { Py_DECREF(memory); return PyErr_NoMemory(); }
    array->ob_refcnt = 1; array->ob_type = &PyibArray_Type;
    array->memory = memory; array->type_num = type_num; return (PyObject *)array;
}
PyObject *PyibArray_FromBuffer(PyObject *object) { return PyibArray_FromBufferType(object, -1); }
static PyibArray *checked(PyibArray *array) {
    if (!array || !Py_IS_TYPE(array, &PyibArray_Type)) {
        PyErr_SetString(PyExc_TypeError, "expected a pyib NumPy source array"); return NULL;
    }
    return array;
}
void *PyibArray_Data(PyibArray *array) {
    return checked(array) ? PyMemoryView_GET_BUFFER(array->memory)->buf : NULL;
}
int PyibArray_TypeNum(PyibArray *array) { return checked(array) ? array->type_num : -1; }
Py_ssize_t PyibArray_Size(PyibArray *array) {
    if (!checked(array)) return -1;
    Py_buffer *view = PyMemoryView_GET_BUFFER(array->memory);
    return view->len / view->itemsize;
}
int PyibArray_IsCContiguous(PyibArray *array) {
    return checked(array) ? PyBuffer_IsContiguous(PyMemoryView_GET_BUFFER(array->memory), 'C') : 0;
}
int PyibArray_NDim(PyibArray *array) {
    return checked(array) ? PyMemoryView_GET_BUFFER(array->memory)->ndim : -1;
}
Py_ssize_t *PyibArray_Dims(PyibArray *array) {
    return checked(array) ? PyMemoryView_GET_BUFFER(array->memory)->shape : NULL;
}
Py_ssize_t *PyibArray_Strides(PyibArray *array) {
    return checked(array) ? PyMemoryView_GET_BUFFER(array->memory)->strides : NULL;
}
Py_ssize_t PyibArray_ItemSize(PyibArray *array) {
    return checked(array) ? PyMemoryView_GET_BUFFER(array->memory)->itemsize : -1;
}
Py_ssize_t PyibArray_NBytes(PyibArray *array) {
    return checked(array) ? PyMemoryView_GET_BUFFER(array->memory)->len : -1;
}
int PyibArray_IsByteSwapped(PyibArray *array) { return checked(array) ? 0 : -1; }
