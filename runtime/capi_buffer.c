/* Direct PEP 3118 buffers and memoryviews. External raw buffers remain borrowed;
 * FromObject keeps its exporter alive, while the bridge owns independent copies. */
#include "capi/pyib_capi.h"

typedef struct {
    PyObject_HEAD
    Py_buffer view, lease;
    Py_ssize_t shape[PyBUF_MAX_NDIM], strides[PyBUF_MAX_NDIM];
    char *format;
    void *owned;
} MemoryView;
static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static void memoryview_destroy(PyObject *o) {
    MemoryView *m = (MemoryView *)o;
    PyBuffer_Release(&m->lease); free(m->format); free(m->owned); free(m);
}
PyTypeObject PyMemoryView_Type = {.ob_refcnt = PY_SSIZE_T_MAX, .ob_type = &PyType_Type, .tp_name = "memoryview",
    .tp_basicsize = sizeof(MemoryView), .tp_dealloc = memoryview_destroy, .tp_base = &PyBaseObject_Type,
    .tp_flags = Py_TPFLAGS_READY, .tp_free = free};
/* Check metadata before pointer arithmetic. Indirect buffers require exporter
 * callbacks and are deliberately refused by this direct-buffer implementation. */
static int validate(const Py_buffer *v) {
    if (!v || v->ndim < 0 || v->ndim > PyBUF_MAX_NDIM || v->len < 0 || v->itemsize <= 0)
        return error(PyExc_BufferError, "invalid buffer dimensions, length or item size");
    if (v->len && !v->buf) return error(PyExc_BufferError, "NULL data for a nonempty buffer");
    if (v->ndim > 1 && !v->shape) return error(PyExc_BufferError, "multidimensional buffer needs a shape");
    int empty = 0;
    for (int i = 0; v->shape && i < v->ndim; i++) {
        if (v->shape[i] < 0) return error(PyExc_BufferError, "negative buffer dimension");
        empty |= v->shape[i] == 0;
    }
    Py_ssize_t bytes = empty ? 0 : v->itemsize;
    if (v->shape) for (int i = 0; !empty && i < v->ndim; i++) {
        if (v->shape[i] && bytes > PY_SSIZE_T_MAX / v->shape[i]) return error(PyExc_OverflowError, "buffer shape is too large");
        bytes *= v->shape[i];
    }
    else if (v->ndim == 1) {
        if (v->len % v->itemsize) return error(PyExc_BufferError, "buffer length is not a multiple of item size");
        bytes = v->len;
    }
    if (bytes != v->len) return error(PyExc_BufferError, "buffer length does not match shape");
    if (v->suboffsets) return error(PyExc_NotImplementedError, "suboffset-based buffers are not supported");
    return 0;
}
int PyBuffer_IsContiguous(const Py_buffer *v, char order) {
    if (!v || v->ndim < 0 || v->ndim > PyBUF_MAX_NDIM || v->itemsize <= 0 || v->len < 0) return 0;
    if (order == 'A') return PyBuffer_IsContiguous(v, 'C') || PyBuffer_IsContiguous(v, 'F');
    if (order != 'C' && order != 'F') return 0;
    if (v->suboffsets) return 0;
    if (!v->len || !v->ndim) return 1;
    if (!v->shape) return v->ndim == 1 && (!v->strides || v->strides[0] == v->itemsize);
    Py_ssize_t step = v->itemsize;
    for (int n = 0; n < v->ndim; n++) {
        int i = order == 'C' ? v->ndim - 1 - n : n;
        if (v->shape[i] < 0) return 0;
        if (v->shape[i] <= 1) continue;
        if (v->strides) { if (v->strides[i] != step) return 0; }
        else if (order == 'F') {
            for (int j = i + 1; j < v->ndim; j++) if (v->shape[j] > 1) return 0;
        }
        if (step > PY_SSIZE_T_MAX / v->shape[i]) return 0;
        step *= v->shape[i];
    }
    return 1;
}
int PyBuffer_FillInfo(Py_buffer *v, PyObject *exporter, void *buf, Py_ssize_t len, int readonly, int flags) {
    if (!v) return error(PyExc_BufferError, "NULL buffer view");
    memset(v, 0, sizeof(*v));
    if (len < 0 || (len && !buf)) return error(PyExc_BufferError, "invalid buffer storage");
    if (readonly && (flags & PyBUF_WRITABLE)) return error(PyExc_BufferError, "buffer is read-only");
    v->buf = buf; v->obj = Py_XNewRef(exporter); v->len = len; v->itemsize = 1; v->readonly = readonly != 0; v->ndim = 1;
    if (flags & PyBUF_FORMAT) v->format = "B";
    if (flags & PyBUF_ND) v->shape = &v->len;
    if ((flags & PyBUF_STRIDES) == PyBUF_STRIDES) v->strides = &v->itemsize;
    return 0;
}
int PyObject_CheckBuffer(PyObject *o) {
    return o && (PyBytes_Check(o) || PyMemoryView_Check(o) ||
                 (Py_TYPE(o)->tp_as_buffer && Py_TYPE(o)->tp_as_buffer->bf_getbuffer));
}
int PyObject_GetBuffer(PyObject *o, Py_buffer *v, int flags) {
    if (!v) return error(PyExc_BufferError, "NULL buffer view");
    memset(v, 0, sizeof(*v));
    if (PyBytes_Check(o)) return PyBuffer_FillInfo(v, o, PyBytes_AsString(o), PyBytes_Size(o), 1, flags);
    if (o && Py_TYPE(o)->tp_as_buffer && Py_TYPE(o)->tp_as_buffer->bf_getbuffer) {
        int status = Py_TYPE(o)->tp_as_buffer->bf_getbuffer(o, v, flags);
        if (status || PyErr_Occurred()) {
            if (v->obj) PyBuffer_Release(v);
            if (!status || !PyErr_Occurred()) error(PyExc_SystemError, "invalid result from buffer exporter");
            return -1;
        }
        if (!v->obj) return error(PyExc_SystemError, "buffer exporter did not retain an owner");
        if (validate(v) || ((flags & PyBUF_WRITABLE) && v->readonly)) {
            if (!PyErr_Occurred()) error(PyExc_BufferError, "buffer is read-only");
            PyBuffer_Release(v); return -1;
        }
        return 0;
    }
    if (!o || !PyMemoryView_Check(o)) return error(PyExc_TypeError, "object does not export a buffer");
    MemoryView *m = (MemoryView *)o; const Py_buffer *src = &m->view;
    if (validate(src)) return -1;
    if (src->readonly && (flags & PyBUF_WRITABLE)) return error(PyExc_BufferError, "buffer is read-only");
    if (((flags & PyBUF_C_CONTIGUOUS) == PyBUF_C_CONTIGUOUS && !PyBuffer_IsContiguous(src, 'C')) ||
        ((flags & PyBUF_F_CONTIGUOUS) == PyBUF_F_CONTIGUOUS && !PyBuffer_IsContiguous(src, 'F')) ||
        ((flags & PyBUF_ANY_CONTIGUOUS) == PyBUF_ANY_CONTIGUOUS && !PyBuffer_IsContiguous(src, 'A')) ||
        ((flags & PyBUF_STRIDES) != PyBUF_STRIDES && !PyBuffer_IsContiguous(src, 'C')))
        return error(PyExc_BufferError, "buffer is not contiguous in the requested order");
    if (!(flags & PyBUF_ND) && (flags & PyBUF_FORMAT)) return error(PyExc_BufferError, "formatted memoryview requires dimension information");
    *v = *src; v->obj = Py_NewRef(o);
    if (!v->format) v->format = "B";
    if (!(flags & PyBUF_FORMAT)) v->format = NULL;
    if (!(flags & PyBUF_ND)) { v->shape = NULL; v->ndim = 1; }
    if ((flags & PyBUF_STRIDES) != PyBUF_STRIDES) v->strides = NULL;
    return 0;
}
void PyBuffer_Release(Py_buffer *v) {
    if (!v || !v->obj) return;
    PyObject *o = v->obj, *type, *value, *traceback;
    PyErr_Fetch(&type, &value, &traceback);
    PyBufferProcs *buffer = Py_TYPE(o)->tp_as_buffer;
    if (buffer && buffer->bf_releasebuffer) buffer->bf_releasebuffer(o, v);
    v->obj = NULL; Py_DECREF(o); PyErr_Restore(type, value, traceback);
}
Py_buffer *PyibCAPI_MemoryViewBuffer(PyObject *o) {
    if (!o || !PyMemoryView_Check(o)) { error(PyExc_TypeError, "expected memoryview"); return NULL; }
    return &((MemoryView *)o)->view;
}
PyObject *PyibCAPI_MemoryViewBase(PyObject *o) {
    if (!PyibCAPI_MemoryViewBuffer(o)) return NULL;
    return ((MemoryView *)o)->view.obj;
}
/* Clone metadata, never borrowing shape/stride/format arrays on a C stack. */
PyObject *PyMemoryView_FromBuffer(const Py_buffer *v) {
    if (validate(v)) return NULL;
    MemoryView *m = calloc(1, sizeof(*m)); if (!m) return PyErr_NoMemory();
    m->ob_refcnt = 1; m->ob_type = &PyMemoryView_Type; m->view = *v; m->view.obj = NULL;
    const char *format = v->format ? v->format : "B";
    m->format = malloc(strlen(format) + 1);
    if (!m->format) { Py_DECREF(m); return PyErr_NoMemory(); }
    strcpy(m->format, format); m->view.format = m->format;
    Py_ssize_t step = v->itemsize;
    for (int i = v->ndim - 1; i >= 0; i--) {
        m->shape[i] = v->shape ? v->shape[i] : v->len / v->itemsize;
        m->strides[i] = v->strides ? v->strides[i] : step;
        if (!v->strides) {
            if (m->shape[i] && step > PY_SSIZE_T_MAX / m->shape[i]) {
                Py_DECREF(m); error(PyExc_OverflowError, "buffer strides are too large"); return NULL;
            }
            step *= m->shape[i];
        }
    }
    m->view.shape = v->ndim ? m->shape : NULL; m->view.strides = v->ndim ? m->strides : NULL;
    m->view.suboffsets = NULL; m->view.internal = NULL;
    return (PyObject *)m;
}
PyObject *PyMemoryView_FromObject(PyObject *o) {
    Py_buffer v;
    if (PyObject_GetBuffer(o, &v, PyBUF_FULL_RO)) return NULL;
    PyObject *result = PyMemoryView_FromBuffer(&v);
    if (result) {
        MemoryView *m = (MemoryView *)result;
        m->lease = v;
        m->view.obj = PyMemoryView_Check(o) ? PyMemoryView_GET_BASE(o) : v.obj;
    }
    else PyBuffer_Release(&v);
    return result;
}
PyObject *PyMemoryView_FromMemory(char *data, Py_ssize_t size, int flags) {
    if (flags != PyBUF_READ && flags != PyBUF_WRITE) { error(PyExc_ValueError, "invalid memoryview access mode"); return NULL; }
    Py_buffer v;
    if (PyBuffer_FillInfo(&v, NULL, data, size, flags == PyBUF_READ, PyBUF_FULL_RO)) return NULL;
    return PyMemoryView_FromBuffer(&v);
}
/* Checked offset arithmetic supports negative strides without signed overflow. */
void *PyBuffer_GetPointer(const Py_buffer *v, const Py_ssize_t *indices) {
    if (validate(v)) return NULL;
    if (!v->len) { error(PyExc_IndexError, "empty buffer has no elements"); return NULL; }
    if (v->ndim && !indices) { error(PyExc_BufferError, "NULL buffer indices"); return NULL; }
    Py_ssize_t offset = 0, step = v->itemsize;
    for (int i = v->ndim - 1; i >= 0; i--) {
        Py_ssize_t extent = v->shape ? v->shape[i] : v->len / v->itemsize;
        if (indices[i] < 0 || indices[i] >= extent) { error(PyExc_IndexError, "buffer index out of range"); return NULL; }
        Py_ssize_t stride = v->strides ? v->strides[i] : step, term;
        if (indices[i] && ((stride > 0 && stride > PY_SSIZE_T_MAX / indices[i]) ||
            (stride < 0 && stride < PY_SSIZE_T_MIN / indices[i]))) { error(PyExc_OverflowError, "buffer offset overflow"); return NULL; }
        term = stride * indices[i];
        if ((term > 0 && offset > PY_SSIZE_T_MAX - term) || (term < 0 && offset < PY_SSIZE_T_MIN - term)) {
            error(PyExc_OverflowError, "buffer offset overflow"); return NULL;
        }
        offset += term;
        if (!v->strides && extent) step *= extent;
    }
    if (!v->buf) return NULL;
    return (char *)v->buf + offset;
}
static int copy_buffer(const Py_buffer *v, void *data, Py_ssize_t length, char order, int writing) {
    if (validate(v)) return -1;
    if (length < 0 || length > v->len || (length && !data)) return error(PyExc_ValueError, "invalid buffer copy length");
    if (writing && v->readonly) return error(PyExc_BufferError, "buffer is read-only");
    if (order == 'A') order = PyBuffer_IsContiguous(v, 'F') ? 'F' : 'C';
    if (order != 'C' && order != 'F') return error(PyExc_ValueError, "invalid buffer traversal order");
    if (!length) return 0;
    if (PyBuffer_IsContiguous(v, order)) {
        if (writing) memmove(v->buf, data, (size_t)length); else memmove(data, v->buf, (size_t)length);
        return 0;
    }
    Py_ssize_t indices[PyBUF_MAX_NDIM] = {0}, at = 0;
    while (at < length) {
        void *element = PyBuffer_GetPointer(v, indices); if (!element) return -1;
        Py_ssize_t n = length - at < v->itemsize ? length - at : v->itemsize;
        if (writing) memcpy(element, (char *)data + at, (size_t)n); else memcpy((char *)data + at, element, (size_t)n);
        at += n;
        for (int axis = 0; axis < v->ndim; axis++) {
            int i = order == 'C' ? v->ndim - 1 - axis : axis;
            if (++indices[i] < (v->shape ? v->shape[i] : v->len / v->itemsize)) break;
            indices[i] = 0;
        }
    }
    return 0;
}
int PyBuffer_ToContiguous(void *data, const Py_buffer *v, Py_ssize_t n, char order) { return copy_buffer(v, data, n, order, 0); }
int PyBuffer_FromContiguous(const Py_buffer *v, const void *data, Py_ssize_t n, char order) { return copy_buffer(v, (void *)data, n, order, 1); }
PyObject *PyibCAPI_MemoryViewFromCopy(const Py_buffer *v) {
    if (validate(v)) return NULL;
    Py_buffer contiguous = *v; contiguous.strides = NULL;
    PyObject *result = PyMemoryView_FromBuffer(&contiguous); if (!result) return NULL;
    MemoryView *m = (MemoryView *)result;
    m->owned = malloc(v->len ? (size_t)v->len : 1);
    if (!m->owned) { Py_DECREF(m); return PyErr_NoMemory(); }
    if (PyBuffer_ToContiguous(m->owned, v, v->len, 'C')) { Py_DECREF(m); return NULL; }
    m->view.buf = m->owned;
    return result;
}
