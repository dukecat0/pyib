/* Bytes construction uses independent storage. Buffer leases stay live until
 * copying finishes, including when exporters invoke other C API callbacks. */
#include "capi/Python.h"

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
typedef struct { char *data; Py_ssize_t size, capacity; } Builder;
static int write_bytes(Builder *b, const char *data, Py_ssize_t size) {
    if (size < 0 || size >= PY_SSIZE_T_MAX - b->size) { PyErr_NoMemory(); return -1; }
    Py_ssize_t needed = b->size + size;
    if (needed > b->capacity) {
        Py_ssize_t capacity = needed < 64 ? 64 : needed;
        if (capacity <= PY_SSIZE_T_MAX - capacity / 4 - 1) capacity += capacity / 4;
        char *grown = realloc(b->data, (size_t)capacity);
        if (!grown) { PyErr_NoMemory(); return -1; }
        b->data = grown; b->capacity = capacity;
    }
    if (size) memcpy(b->data + b->size, data, (size_t)size);
    b->size = needed; return 0;
}
static PyObject *finish(Builder *b) {
    PyObject *result = PyBytes_FromStringAndSize(b->data, b->size); free(b->data); return result;
}
PyObject *PyBytes_FromObject(PyObject *object) {
    if (!object) { error(PyExc_SystemError, "NULL bytes source"); return NULL; }
    if (PyBytes_CheckExact(object)) return Py_NewRef(object);
    if (PyObject_CheckBuffer(object)) {
        Py_buffer view;
        if (PyObject_GetBuffer(object, &view, PyBUF_FULL_RO)) return NULL;
        PyObject *result = PyBytes_FromStringAndSize(NULL, view.len);
        if (result && PyBuffer_ToContiguous(PyBytes_AS_STRING(result), &view, view.len, 'C')) Py_CLEAR(result);
        PyBuffer_Release(&view); return result;
    }
    if (PyUnicode_Check(object)) { error(PyExc_TypeError, "cannot convert Unicode to bytes without an encoding"); return NULL; }
    PyObject *iterator = PyObject_GetIter(object); if (!iterator) return NULL;
    Builder b = {0}; PyObject *item;
    while ((item = PyIter_Next(iterator))) {
        Py_ssize_t value = PyNumber_AsSsize_t(item, NULL); Py_DECREF(item);
        if (value == -1 && PyErr_Occurred()) goto failure;
        if (value < 0 || value > 255) { error(PyExc_ValueError, "bytes must be in range(0, 256)"); goto failure; }
        char byte = (char)value;
        if (write_bytes(&b, &byte, 1)) goto failure;
    }
    if (PyErr_Occurred()) goto failure;
    Py_DECREF(iterator); return finish(&b);
failure:
    Py_DECREF(iterator); free(b.data); return NULL;
}
PyObject *_PyBytes_Join(PyObject *separator, PyObject *iterable) {
    if (!separator || !PyBytes_Check(separator) || !iterable) {
        error(PyExc_SystemError, "invalid bytes join arguments"); return NULL;
    }
    /* A snapshot owns every item even if a buffer callback mutates the list. */
    PyObject *items = PySequence_Tuple(iterable); if (!items) return NULL;
    Py_ssize_t count = PyTuple_GET_SIZE(items), size = 0, sep_size = PyBytes_GET_SIZE(separator);
    if (count == 1 && PyBytes_CheckExact(PyTuple_GET_ITEM(items, 0))) {
        PyObject *result = Py_NewRef(PyTuple_GET_ITEM(items, 0)); Py_DECREF(items); return result;
    }
    if ((size_t)count > SIZE_MAX / sizeof(Py_buffer)) { Py_DECREF(items); return PyErr_NoMemory(); }
    Py_buffer *views = count ? calloc((size_t)count, sizeof(*views)) : NULL;
    if (count && !views) { Py_DECREF(items); return PyErr_NoMemory(); }
    PyObject *result = NULL;
    Py_ssize_t acquired = 0;
    for (Py_ssize_t i = 0; i < count; i++) {
        if (PyObject_GetBuffer(PyTuple_GET_ITEM(items, i), &views[i], PyBUF_SIMPLE)) {
            error(PyExc_TypeError, "bytes join item does not export a contiguous buffer"); goto done;
        }
        acquired++;
        if (views[i].len > PY_SSIZE_T_MAX - size) { error(PyExc_OverflowError, "bytes join is too large"); goto done; }
        size += views[i].len;
        if (i) {
            if (sep_size > PY_SSIZE_T_MAX - size) { error(PyExc_OverflowError, "bytes join is too large"); goto done; }
            size += sep_size;
        }
        if (PyList_Check(iterable) && PyList_GET_SIZE(iterable) != count) {
            error(PyExc_RuntimeError, "sequence changed size during iteration"); goto done;
        }
    }
    result = PyBytes_FromStringAndSize(NULL, size);
    if (result) {
        char *data = PyBytes_AS_STRING(result); Py_ssize_t position = 0;
        for (Py_ssize_t i = 0; i < count; i++) {
            if (i && sep_size) { memcpy(data + position, PyBytes_AS_STRING(separator), (size_t)sep_size); position += sep_size; }
            if (views[i].len) { memcpy(data + position, views[i].buf, (size_t)views[i].len); position += views[i].len; }
        }
    }
done:
    for (Py_ssize_t i = 0; i < acquired; i++) PyBuffer_Release(&views[i]);
    free(views); Py_DECREF(items); return result;
}
void PyBytes_Concat(PyObject **address, PyObject *right) {
    if (!address) { error(PyExc_SystemError, "NULL bytes address"); return; }
    if (!*address) return;
    if (!right) { Py_CLEAR(*address); return; }
    PyObject *left = *address, *result = NULL;
    Py_buffer a = {0}, b = {0};
    if (PyObject_GetBuffer(left, &a, PyBUF_SIMPLE) || PyObject_GetBuffer(right, &b, PyBUF_SIMPLE)) {
        error(PyExc_TypeError, "bytes concatenation requires contiguous buffers");
        goto done;
    }
    if (!a.len && PyBytes_CheckExact(right)) { result = Py_NewRef(right); goto done; }
    if (!b.len && PyBytes_CheckExact(left)) { result = Py_NewRef(left); goto done; }
    if (b.len >= PY_SSIZE_T_MAX - a.len) { PyErr_NoMemory(); goto done; }
    result = PyBytes_FromStringAndSize(NULL, a.len + b.len);
    if (result) {
        char *data = PyBytes_AS_STRING(result);
        if (a.len) memcpy(data, a.buf, (size_t)a.len);
        if (b.len) memcpy(data + a.len, b.buf, (size_t)b.len);
    }
done:
    PyBuffer_Release(&a); PyBuffer_Release(&b);
    *address = result; Py_DECREF(left);
}
void PyBytes_ConcatAndDel(PyObject **address, PyObject *right) {
    PyBytes_Concat(address, right); Py_XDECREF(right);
}
/* Unlike PyUnicode_FromFormat, this API ignores numeric widths/precisions,
 * limits %c to a byte, and copies the remaining format at an unknown code. */
PyObject *PyBytes_FromFormatV(const char *format, va_list original) {
    if (!format) { error(PyExc_SystemError, "NULL bytes format"); return NULL; }
    va_list args; va_copy(args, original); Builder b = {0};
    const char *p = format;
    while (*p) {
        const char *literal = p;
        while (*p && *p != '%') p++;
        if (write_bytes(&b, literal, p - literal)) goto failure;
        if (!*p) break;
        const char *start = p++;
        while (*p >= '0' && *p <= '9') p++; /* Width is ignored. */
        Py_ssize_t precision = 0;
        if (*p == '.') {
            p++;
            while (*p >= '0' && *p <= '9') {
                int digit = *p++ - '0';
                if (precision > (PY_SSIZE_T_MAX - digit) / 10) { error(PyExc_OverflowError, "bytes format precision is too large"); goto failure; }
                precision = precision * 10 + digit;
            }
        }
        while (*p && *p != '%' && !((*p >= 'a' && *p <= 'z') || (*p >= 'A' && *p <= 'Z'))) p++;
        char length = 0;
        if ((*p == 'l' || *p == 'z') && (p[1] == 'd' || p[1] == 'u')) length = *p++;
        char code = *p; if (code) p++;
        char text[3 * sizeof(size_t) + 32]; const char *part = text; Py_ssize_t size;
        if (code == 'c') {
            int value = va_arg(args, int);
            if (value < 0 || value > 255) { error(PyExc_OverflowError, "bytes format character is outside range(256)"); goto failure; }
            text[0] = (char)value; size = 1;
        } else if (code == 'd' || code == 'u') {
            if (code == 'd') {
                if (length == 'l') snprintf(text, sizeof(text), "%ld", va_arg(args, long));
                else if (length == 'z') snprintf(text, sizeof(text), "%td", va_arg(args, Py_ssize_t));
                else snprintf(text, sizeof(text), "%d", va_arg(args, int));
            } else {
                if (length == 'l') snprintf(text, sizeof(text), "%lu", va_arg(args, unsigned long));
                else if (length == 'z') snprintf(text, sizeof(text), "%zu", va_arg(args, size_t));
                else snprintf(text, sizeof(text), "%u", va_arg(args, unsigned int));
            }
            size = (Py_ssize_t)strlen(text);
        } else if (code == 'i' || code == 'x') {
            if (code == 'i') snprintf(text, sizeof(text), "%i", va_arg(args, int));
            else snprintf(text, sizeof(text), "%x", va_arg(args, unsigned int));
            size = (Py_ssize_t)strlen(text);
        } else if (code == 'p') {
            snprintf(text, sizeof(text), "%p", va_arg(args, void *));
            if (strncmp(text, "0x", 2)) { size_t n = strlen(text); memmove(text + 2, text, n + 1); memcpy(text, "0x", 2); }
            size = (Py_ssize_t)strlen(text);
        } else if (code == 's') {
            part = va_arg(args, const char *);
            if (!part) { error(PyExc_SystemError, "NULL bytes format argument"); goto failure; }
            size = precision > 0 ? (Py_ssize_t)strnlen(part, (size_t)precision) : (Py_ssize_t)strlen(part);
        } else if (code == '%') { text[0] = '%'; size = 1; }
        else {
            if (write_bytes(&b, start, (Py_ssize_t)strlen(start))) goto failure;
            break;
        }
        if (write_bytes(&b, part, size)) goto failure;
    }
    va_end(args); return finish(&b);
failure:
    va_end(args); free(b.data); return NULL;
}
PyObject *PyBytes_FromFormat(const char *format, ...) {
    va_list args; va_start(args, format); PyObject *result = PyBytes_FromFormatV(format, args); va_end(args); return result;
}
