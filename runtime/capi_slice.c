#include "capi/type_internal.h"

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static void slice_destroy(PyObject *o) {
    PySliceObject *slice = (PySliceObject *)o;
    Py_DECREF(slice->start); Py_DECREF(slice->stop); Py_DECREF(slice->step); free(slice);
}
static PyObject *slice_field(PyObject *o, void *closure) {
    PySliceObject *s = (PySliceObject *)o;
    return Py_NewRef((intptr_t)closure == 0 ? s->start : (intptr_t)closure == 1 ? s->stop : s->step);
}
static PyGetSetDef fields[] = {{"start", slice_field, NULL, NULL, (void *)0},
    {"stop", slice_field, NULL, NULL, (void *)1}, {"step", slice_field, NULL, NULL, (void *)2}, {NULL, NULL, NULL, NULL, NULL}};
static PyObject *slice_parts(PyObject *o) {
    PySliceObject *s = (PySliceObject *)o; return PyTuple_Pack(3, s->start, s->stop, s->step);
}
static PyObject *slice_compare(PyObject *a, PyObject *b, int op) {
    if (!PySlice_Check(b)) Py_RETURN_NOTIMPLEMENTED;
    PyObject *x = slice_parts(a), *y = slice_parts(b);
    PyObject *result = x && y ? PyObject_RichCompare(x, y, op) : NULL; Py_XDECREF(x); Py_XDECREF(y); return result;
}
static Py_hash_t slice_hash(PyObject *o) {
    PyObject *parts = slice_parts(o); if (!parts) return -1;
    Py_hash_t result = PyObject_Hash(parts); Py_DECREF(parts); return result;
}
PyTypeObject PySlice_Type = {
    .ob_refcnt = PY_SSIZE_T_MAX, .ob_type = &PyType_Type, .tp_name = "slice",
    .tp_basicsize = sizeof(PySliceObject), .tp_flags = Py_TPFLAGS_READY, .tp_base = &PyBaseObject_Type,
    .tp_dealloc = slice_destroy, .tp_getset = fields, .tp_richcompare = slice_compare, .tp_hash = slice_hash
};
PyObject *PySlice_New(PyObject *start, PyObject *stop, PyObject *step) {
    PySliceObject *s = calloc(1, sizeof(*s)); if (!s) return PyErr_NoMemory();
    s->ob_refcnt = 1; s->ob_type = &PySlice_Type;
    s->start = Py_NewRef(start ? start : Py_None); s->stop = Py_NewRef(stop ? stop : Py_None); s->step = Py_NewRef(step ? step : Py_None);
    return (PyObject *)s;
}
int PySlice_Unpack(PyObject *o, Py_ssize_t *start, Py_ssize_t *stop, Py_ssize_t *step) {
    if (!o || !PySlice_Check(o)) return error(PyExc_TypeError, "expected a slice");
    PySliceObject *s = (PySliceObject *)o;
    *step = s->step == Py_None ? 1 : PyNumber_AsSsize_t(s->step, NULL);
    if (*step == -1 && PyErr_Occurred()) return -1;
    if (!*step) return error(PyExc_ValueError, "slice step cannot be zero");
    if (*step < -PY_SSIZE_T_MAX) *step = -PY_SSIZE_T_MAX;
    *start = s->start == Py_None ? (*step < 0 ? PY_SSIZE_T_MAX : 0) : PyNumber_AsSsize_t(s->start, NULL);
    if (*start == -1 && PyErr_Occurred()) return -1;
    *stop = s->stop == Py_None ? (*step < 0 ? PY_SSIZE_T_MIN : PY_SSIZE_T_MAX) : PyNumber_AsSsize_t(s->stop, NULL);
    return *stop == -1 && PyErr_Occurred() ? -1 : 0;
}
Py_ssize_t PySlice_AdjustIndices(Py_ssize_t length, Py_ssize_t *start, Py_ssize_t *stop, Py_ssize_t step) {
    if (length < 0 || !step || step == PY_SSIZE_T_MIN) return error(PyExc_ValueError, "invalid slice adjustment parameters");
    if (*start < 0) { *start += length; if (*start < 0) *start = step < 0 ? -1 : 0; }
    else if (*start >= length) *start = step < 0 ? length - 1 : length;
    if (*stop < 0) { *stop += length; if (*stop < 0) *stop = step < 0 ? -1 : 0; }
    else if (*stop >= length) *stop = step < 0 ? length - 1 : length;
    if (step < 0) return *stop < *start ? (*start - *stop - 1) / -step + 1 : 0;
    return *start < *stop ? (*stop - *start - 1) / step + 1 : 0;
}
int PySlice_GetIndicesEx(PyObject *o, Py_ssize_t length, Py_ssize_t *start,
                         Py_ssize_t *stop, Py_ssize_t *step, Py_ssize_t *count) {
    if (PySlice_Unpack(o, start, stop, step)) { *count = 0; return -1; }
    *count = PySlice_AdjustIndices(length, start, stop, *step); return *count < 0 ? -1 : 0;
}
PyObject *pyib_capi_sequence_slice(PyObject *o, PyObject *slice) {
    if (!PyList_Check(o) && !PyTuple_Check(o) && !PyUnicode_Check(o) && !PyBytes_Check(o)) {
        error(PyExc_TypeError, "sequence does not support slicing"); return NULL;
    }
    Py_ssize_t start, stop, step, count;
    if (PySlice_Unpack(slice, &start, &stop, &step)) return NULL;
    /* Index callbacks can resize the source. Read its length afterwards. */
    Py_ssize_t length = PyObject_Size(o); if (length < 0) return NULL;
    count = PySlice_AdjustIndices(length, &start, &stop, step); if (count < 0) return NULL;
    if (PyList_Check(o) || PyTuple_Check(o)) {
        PyObject *result = PyList_Check(o) ? PyList_New(count) : PyTuple_New(count); if (!result) return NULL;
        for (Py_ssize_t i = 0, pos = start; i < count; i++) {
            PyObject *item = PySequence_GetItem(o, pos);
            if (!item) { Py_DECREF(result); return NULL; }
            PyibCAPI_SequenceSetItem(result, i, item); if (i + 1 < count) pos += step;
        }
        return result;
    }
    if (PyUnicode_Check(o)) {
        if ((size_t)count > (size_t)PY_SSIZE_T_MAX / sizeof(Py_UCS4)) return PyErr_NoMemory();
        Py_UCS4 *buffer = count ? malloc((size_t)count * sizeof(Py_UCS4)) : NULL;
        if (count && !buffer) return PyErr_NoMemory();
        for (Py_ssize_t i = 0, pos = start; i < count; i++) {
            buffer[i] = PyUnicode_READ_CHAR(o, pos); if (i + 1 < count) pos += step;
        }
        PyObject *result = PyUnicode_FromKindAndData(4, buffer, count); free(buffer); return result;
    }
    if (count == PY_SSIZE_T_MAX) return PyErr_NoMemory();
    char *buffer = malloc((size_t)count + 1); if (!buffer) return PyErr_NoMemory();
    Py_ssize_t used = 0;
    for (Py_ssize_t i = 0, pos = start; i < count; i++) {
        buffer[used++] = PyBytes_AsString(o)[pos];
        if (i + 1 < count) pos += step;
    }
    PyObject *result = PyBytes_FromStringAndSize(buffer, used);
    free(buffer); return result;
}
static void clamp(Py_ssize_t n, Py_ssize_t *low, Py_ssize_t *high) {
    if (*low < 0) *low = 0; else if (*low > n) *low = n;
    if (*high < *low) *high = *low; else if (*high > n) *high = n;
}
PyObject *PyList_GetSlice(PyObject *o, Py_ssize_t low, Py_ssize_t high) {
    if (!o || !PyList_Check(o)) { error(PyExc_SystemError, "expected list"); return NULL; }
    clamp(PyList_Size(o), &low, &high); PyObject *result = PyList_New(high - low); if (!result) return NULL;
    for (Py_ssize_t i = low; i < high; i++) PyList_SET_ITEM(result, i - low, Py_NewRef(PyList_GET_ITEM(o, i)));
    return result;
}
int PyList_SetSlice(PyObject *o, Py_ssize_t low, Py_ssize_t high, PyObject *value) {
    if (!o || !PyList_Check(o)) return error(PyExc_SystemError, "expected list");
    clamp(PyList_Size(o), &low, &high); return pyib_capi_list_setslice(o, low, high, 1, high - low, value);
}
PyObject *PyList_AsTuple(PyObject *o) {
    if (!o || !PyList_Check(o)) { error(PyExc_SystemError, "expected list"); return NULL; }
    return PySequence_Tuple(o);
}
static PyObject *bounds_slice(PyObject *o, Py_ssize_t low, Py_ssize_t high) {
    if (low < 0 || high < 0) {
        Py_ssize_t n = PySequence_Size(o);
        if (n < 0) return NULL;
        if (low < 0) low += n;
        if (high < 0) high += n;
        if (low < 0) low = 0;
        if (high < 0) high = 0;
    }
    PyObject *start = PyLong_FromSsize_t(low), *stop = PyLong_FromSsize_t(high);
    PyObject *slice = start && stop ? PySlice_New(start, stop, NULL) : NULL; Py_XDECREF(start); Py_XDECREF(stop); return slice;
}
PyObject *PySequence_GetSlice(PyObject *o, Py_ssize_t low, Py_ssize_t high) {
    PyObject *slice = bounds_slice(o, low, high); if (!slice) return NULL;
    PyObject *result = PyObject_GetItem(o, slice); Py_DECREF(slice); return result;
}
int PySequence_SetSlice(PyObject *o, Py_ssize_t low, Py_ssize_t high, PyObject *value) {
    PyObject *slice = bounds_slice(o, low, high); if (!slice) return -1;
    int result = PyObject_SetItem(o, slice, value); Py_DECREF(slice); return result;
}
int PySequence_DelSlice(PyObject *o, Py_ssize_t low, Py_ssize_t high) { return PySequence_SetSlice(o, low, high, NULL); }
