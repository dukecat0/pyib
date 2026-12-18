/* Growable Unicode construction over real pyib character storage. The buffer
 * is private to the writer until Finish; readonly inputs are retained safely. */
#include "capi/type_internal.h"

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
void _PyUnicodeWriter_Init(_PyUnicodeWriter *w) { memset(w, 0, sizeof(*w)); w->min_char = 127; }
void _PyUnicodeWriter_Dealloc(_PyUnicodeWriter *w) {
    PyObject *old = w->buffer; _PyUnicodeWriter_Init(w); Py_XDECREF(old);
}
int _PyUnicodeWriter_Prepare(_PyUnicodeWriter *w, Py_ssize_t length, Py_UCS4 maximum) {
    if (!w || length < 0 || w->pos < 0 || w->size < 0 || w->min_length < 0)
        return error(PyExc_SystemError, "invalid Unicode writer state");
    if (!length) return 0;
    if (maximum > 0x10ffff || w->min_char > 0x10ffff) return error(PyExc_SystemError, "character exceeds Unicode range");
    if (w->pos > PY_SSIZE_T_MAX - length) { PyErr_NoMemory(); return -1; }
    Py_ssize_t required = w->pos + length;
    if (!w->readonly && w->buffer && required <= w->size && maximum <= w->maxchar) return 0;
    Py_ssize_t size = required > w->min_length ? required : w->min_length;
    if (size < w->size) size = w->size;
    if (w->overallocate && size <= PY_SSIZE_T_MAX - size / 4) size += size / 4;
    if (maximum < w->maxchar) maximum = w->maxchar;
    if (maximum < w->min_char) maximum = w->min_char;
    PyObject *next = PyUnicode_New(size, maximum); if (!next) return -1;
    for (Py_ssize_t i = 0; i < w->pos; i++)
        PyUnicode_WRITE(PyUnicode_KIND(next), PyUnicode_DATA(next), i, PyUnicode_READ(w->kind, w->data, i));
    PyObject *old = w->buffer; w->buffer = next; w->data = PyUnicode_DATA(next);
    w->kind = PyUnicode_KIND(next); w->maxchar = PyUnicode_MAX_CHAR_VALUE(next); w->size = size; w->readonly = 0;
    Py_XDECREF(old); return 0;
}
int _PyUnicodeWriter_PrepareInternal(_PyUnicodeWriter *w, Py_ssize_t n, Py_UCS4 maximum) {
    return _PyUnicodeWriter_Prepare(w, n, maximum);
}
int _PyUnicodeWriter_WriteChar(_PyUnicodeWriter *w, Py_UCS4 ch) {
    if (ch > 0x10ffff) return error(PyExc_SystemError, "character exceeds Unicode range");
    if (_PyUnicodeWriter_Prepare(w, 1, ch)) return -1;
    PyUnicode_WRITE(w->kind, w->data, w->pos++, ch); return 0;
}
int _PyUnicodeWriter_WriteSubstring(_PyUnicodeWriter *w, PyObject *s, Py_ssize_t start, Py_ssize_t end) {
    if (!s || !PyUnicode_Check(s)) return error(PyExc_TypeError, "writer requires a string");
    if (start < 0 || end < start || end > PyUnicode_GET_LENGTH(s)) return error(PyExc_ValueError, "invalid Unicode writer substring bounds");
    if (start == end) return 0;
    PyObject *anchor = s == w->buffer ? PyUnicode_Substring(s, start, end) : Py_NewRef(s);
    if (!anchor) return -1;
    if (s == w->buffer) { end -= start; start = 0; }
    Py_UCS4 maximum = 0;
    for (Py_ssize_t i = start; i < end; i++) if (PyUnicode_READ_CHAR(anchor, i) > maximum) maximum = PyUnicode_READ_CHAR(anchor, i);
    int result = _PyUnicodeWriter_Prepare(w, end - start, maximum);
    if (!result) for (Py_ssize_t i = start; i < end; i++) PyUnicode_WRITE(w->kind, w->data, w->pos++, PyUnicode_READ_CHAR(anchor, i));
    Py_DECREF(anchor); return result;
}
int _PyUnicodeWriter_WriteStr(_PyUnicodeWriter *w, PyObject *s) {
    if (!s || !PyUnicode_Check(s)) return error(PyExc_TypeError, "writer requires a string");
    Py_ssize_t n = PyUnicode_GET_LENGTH(s);
    if (!n) return 0;
    if (!w->buffer && !w->pos && !w->overallocate) {
        w->buffer = Py_NewRef(s); w->data = PyUnicode_DATA(s); w->kind = PyUnicode_KIND(s);
        w->maxchar = PyUnicode_MAX_CHAR_VALUE(s); w->readonly = 1; w->pos = n; w->size = 0; return 0;
    }
    return _PyUnicodeWriter_WriteSubstring(w, s, 0, n);
}
static int write_bytes(_PyUnicodeWriter *w, const char *text, Py_ssize_t size, int ascii) {
    if (!text) return error(PyExc_SystemError, "NULL writer input");
    if (size < 0) size = (Py_ssize_t)strlen(text);
    if (ascii) for (Py_ssize_t i = 0; i < size; i++) if ((unsigned char)text[i] > 127)
        return error(PyExc_ValueError, "writer ASCII input contains a non-ASCII byte");
    PyObject *s = PyUnicode_FromKindAndData(1, text, size); if (!s) return -1;
    int result = _PyUnicodeWriter_WriteStr(w, s); Py_DECREF(s); return result;
}
int _PyUnicodeWriter_WriteASCIIString(_PyUnicodeWriter *w, const char *s, Py_ssize_t n) { return write_bytes(w, s, n, 1); }
int _PyUnicodeWriter_WriteLatin1String(_PyUnicodeWriter *w, const char *s, Py_ssize_t n) { return write_bytes(w, s, n, 0); }
PyObject *_PyUnicodeWriter_Finish(_PyUnicodeWriter *w) {
    PyObject *result;
    if (!w->buffer) result = PyUnicode_FromString("");
    else if (w->readonly) { result = w->buffer; w->buffer = NULL; }
    else result = PyUnicode_FromKindAndData(w->kind, w->data, w->pos);
    _PyUnicodeWriter_Dealloc(w); return result;
}
