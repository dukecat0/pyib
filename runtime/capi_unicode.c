/* Native character storage and a lazy, owned UTF-8 cache. This is a source
 * API layout; it does not emulate CPython's compact/inline allocation ABI. */
#include "capi/type_internal.h"

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static int unicode(PyObject *o) { return o && PyUnicode_Check(o) ? 1 : (error(PyExc_TypeError, "expected str"), 0); }
static void destroy(PyObject *o) {
    PyUnicodeObject *s = (PyUnicodeObject *)o; free(s->data); free(s->utf8); free(s);
}
static PyObject *richcompare(PyObject *a, PyObject *b, int op) {
    if (!PyUnicode_Check(b)) Py_RETURN_NOTIMPLEMENTED;
    int c = PyUnicode_Compare(a, b);
    switch (op) {
    case Py_LT: return PyBool_FromLong(c < 0); case Py_LE: return PyBool_FromLong(c <= 0);
    case Py_EQ: return PyBool_FromLong(c == 0); case Py_NE: return PyBool_FromLong(c != 0);
    case Py_GT: return PyBool_FromLong(c > 0); default: return PyBool_FromLong(c >= 0);
    }
}
PyTypeObject PyUnicode_Type = {
    .ob_refcnt = PY_SSIZE_T_MAX, .ob_type = &PyType_Type, .tp_name = "str",
    .tp_basicsize = sizeof(PyUnicodeObject), .tp_flags = Py_TPFLAGS_READY,
    .tp_dealloc = destroy, .tp_free = free, .tp_base = &PyBaseObject_Type,
    .tp_hash = pyib_capi_unicode_hash, .tp_richcompare = richcompare
};
int PyUnicode_READY(PyObject *o) { return unicode(o) ? 0 : -1; }
PyObject *PyUnicode_New(Py_ssize_t length, Py_UCS4 maxchar) {
    if (length < 0 || (length && maxchar > 0x10ffff)) {
        error(PyExc_SystemError, "invalid Unicode allocation parameters"); return NULL;
    }
    if (!length) maxchar = 127;
    int kind = maxchar <= 255 ? 1 : maxchar <= 65535 ? 2 : 4;
    if ((size_t)length >= (size_t)PY_SSIZE_T_MAX / (size_t)kind) return PyErr_NoMemory();
    PyUnicodeObject *s = calloc(1, sizeof(*s)); if (!s) return PyErr_NoMemory();
    s->ob_refcnt = 1; s->ob_type = &PyUnicode_Type; s->length = length; s->hash = -1; s->kind = kind;
    s->maxchar = maxchar <= 127 ? 127 : kind == 1 ? 255 : kind == 2 ? 65535 : 0x10ffff;
    s->data = calloc((size_t)length + 1, (size_t)kind);
    if (!s->data) { Py_DECREF(s); return PyErr_NoMemory(); }
    return (PyObject *)s;
}
PyObject *PyUnicode_FromKindAndData(int kind, const void *data, Py_ssize_t length) {
    if (kind != 1 && kind != 2 && kind != 4) { error(PyExc_SystemError, "invalid Unicode storage kind"); return NULL; }
    if (length < 0 || (length && !data)) { error(PyExc_ValueError, "invalid Unicode source buffer"); return NULL; }
    if ((size_t)length > (size_t)PY_SSIZE_T_MAX / (size_t)kind) return PyErr_NoMemory();
    Py_UCS4 maximum = 0;
    for (Py_ssize_t i = 0; i < length; i++) {
        Py_UCS4 value = PyUnicode_READ(kind, data, i);
        if (value > 0x10ffff) { error(PyExc_ValueError, "character exceeds Unicode range"); return NULL; }
        if (value > maximum) maximum = value;
    }
    PyObject *s = PyUnicode_New(length, maximum); if (!s) return NULL;
    for (Py_ssize_t i = 0; i < length; i++) PyUnicode_WRITE(PyUnicode_KIND(s), PyUnicode_DATA(s), i, PyUnicode_READ(kind, data, i));
    return s;
}
PyObject *PyUnicode_FromOrdinal(int value) {
    if (value < 0 || value > 0x10ffff) { error(PyExc_ValueError, "character exceeds Unicode range"); return NULL; }
    Py_UCS4 unit = (Py_UCS4)value; return PyUnicode_FromKindAndData(4, &unit, 1);
}
/* Returns one strict UTF-8 code point, advancing position only within size. */
static int utf8_next(const char *data, Py_ssize_t size, Py_ssize_t *position, Py_UCS4 *value) {
    unsigned char first = (unsigned char)data[(*position)++];
    int more; Py_UCS4 minimum;
    if (first < 0x80) { *value = first; return 0; }
    if (first >= 0xc2 && first <= 0xdf) { more = 1; *value = first & 31; minimum = 0x80; }
    else if (first >= 0xe0 && first <= 0xef) { more = 2; *value = first & 15; minimum = 0x800; }
    else if (first >= 0xf0 && first <= 0xf4) { more = 3; *value = first & 7; minimum = 0x10000; }
    else return -1;
    if (size - *position < more) return -1;
    while (more--) {
        unsigned char next = (unsigned char)data[(*position)++]; if ((next & 0xc0) != 0x80) return -1;
        *value = (*value << 6) | (next & 63);
    }
    return *value < minimum || *value > 0x10ffff || (*value >= 0xd800 && *value <= 0xdfff) ? -1 : 0;
}
PyObject *PyUnicode_FromStringAndSize(const char *data, Py_ssize_t size) {
    if (size < 0 || (!data && size)) { error(PyExc_SystemError, "invalid UTF-8 source buffer"); return NULL; }
    if (size == PY_SSIZE_T_MAX) return PyErr_NoMemory();
    Py_ssize_t length = 0; Py_UCS4 maxchar = 0;
    for (Py_ssize_t pos = 0; pos < size; length++) {
        Py_UCS4 value;
        if (utf8_next(data, size, &pos, &value)) { error(PyExc_UnicodeDecodeError, "invalid UTF-8 input"); return NULL; }
        if (value > maxchar) maxchar = value;
    }
    PyObject *o = PyUnicode_New(length, maxchar); if (!o) return NULL;
    PyUnicodeObject *s = (PyUnicodeObject *)o;
    for (Py_ssize_t pos = 0, i = 0; pos < size; i++) {
        Py_UCS4 value; (void)utf8_next(data, size, &pos, &value); PyUnicode_WRITE(s->kind, s->data, i, value);
    }
    return o;
}
PyObject *PyUnicode_FromString(const char *text) {
    if (!text) { error(PyExc_SystemError, "NULL Unicode input"); return NULL; }
    return PyUnicode_FromStringAndSize(text, (Py_ssize_t)strlen(text));
}
PyObject *PyUnicode_DecodeUTF8(const char *data, Py_ssize_t size, const char *errors) {
    if (errors && strcmp(errors, "strict")) { error(PyExc_NotImplementedError, "only strict UTF-8 decoding is supported"); return NULL; }
    return PyUnicode_FromStringAndSize(data, size);
}
PyObject *PyUnicode_FromWideChar(const wchar_t *data, Py_ssize_t size) {
    if (size == -1 && data) size = (Py_ssize_t)wcslen(data);
    if (size < 0 || (size && !data)) { error(PyExc_SystemError, "invalid wide-character source"); return NULL; }
    if ((size_t)size > (size_t)PY_SSIZE_T_MAX / sizeof(Py_UCS4)) return PyErr_NoMemory();
    Py_UCS4 *units = size ? malloc((size_t)size * sizeof(Py_UCS4)) : NULL;
    if (size && !units) return PyErr_NoMemory();
    Py_ssize_t length = 0;
    for (Py_ssize_t i = 0; i < size; i++) {
        Py_UCS4 value = (Py_UCS4)data[i];
        if (sizeof(wchar_t) == 2 && value >= 0xd800 && value <= 0xdbff && i + 1 < size) {
            Py_UCS4 next = (Py_UCS4)data[i + 1];
            if (next >= 0xdc00 && next <= 0xdfff) { value = 0x10000 + ((value - 0xd800) << 10) + next - 0xdc00; i++; }
        }
        if (value > 0x10ffff) { free(units); error(PyExc_ValueError, "wide character exceeds Unicode range"); return NULL; }
        units[length++] = value;
    }
    PyObject *result = PyUnicode_FromKindAndData(4, units, length); free(units); return result;
}
Py_ssize_t PyUnicode_GetLength(PyObject *o) { return unicode(o) ? PyUnicode_GET_LENGTH(o) : -1; }
Py_UCS4 PyUnicode_ReadChar(PyObject *o, Py_ssize_t index) {
    if (!unicode(o)) return (Py_UCS4)-1;
    if (index < 0 || index >= PyUnicode_GET_LENGTH(o)) { error(PyExc_IndexError, "string index out of range"); return (Py_UCS4)-1; }
    return PyUnicode_READ_CHAR(o, index);
}
int PyUnicode_WriteChar(PyObject *o, Py_ssize_t index, Py_UCS4 value) {
    if (!unicode(o)) return -1;
    if (index < 0 || index >= PyUnicode_GET_LENGTH(o)) return error(PyExc_IndexError, "string index out of range");
    if (Py_REFCNT(o) != 1) return error(PyExc_SystemError, "cannot modify a shared string");
    if (((PyUnicodeObject *)o)->hash != -1) return error(PyExc_SystemError, "cannot modify a hashed string");
    if (((PyUnicodeObject *)o)->utf8) return error(PyExc_NotImplementedError, "cannot modify a string after exporting UTF-8 storage");
    if (value > PyUnicode_MAX_CHAR_VALUE(o)) return error(PyExc_ValueError, "character exceeds string storage capacity");
    PyUnicodeObject *s = (PyUnicodeObject *)o;
    PyUnicode_WRITE(s->kind, s->data, index, value); return 0;
}
Py_UCS4 *PyUnicode_AsUCS4(PyObject *o, Py_UCS4 *buffer, Py_ssize_t size, int copy_null) {
    if (!unicode(o)) return NULL;
    Py_ssize_t n = PyUnicode_GET_LENGTH(o);
    if (size < n || (copy_null && size == n)) {
        if (buffer && size > 0) buffer[0] = 0;
        error(PyExc_SystemError, "Unicode destination buffer is too small"); return NULL;
    }
    if (!buffer) { error(PyExc_SystemError, "NULL Unicode destination buffer"); return NULL; }
    for (Py_ssize_t i = 0; i < n; i++) buffer[i] = PyUnicode_READ_CHAR(o, i);
    if (copy_null) buffer[n] = 0;
    return buffer;
}
Py_UCS4 *PyUnicode_AsUCS4Copy(PyObject *o) {
    if (!unicode(o)) return NULL;
    Py_ssize_t n = PyUnicode_GET_LENGTH(o); if (n == PY_SSIZE_T_MAX) return PyErr_NoMemory(), NULL;
    Py_UCS4 *buffer = PyMem_New(Py_UCS4, n + 1); if (!buffer) return PyErr_NoMemory(), NULL;
    if (!PyUnicode_AsUCS4(o, buffer, n + 1, 1)) { PyMem_Free(buffer); return NULL; }
    return buffer;
}
static int encode_one(Py_UCS4 value, char *out) {
    if (value < 0x80) { out[0] = (char)value; return 1; }
    if (value < 0x800) { out[0] = (char)(0xc0 | (value >> 6)); out[1] = (char)(0x80 | (value & 63)); return 2; }
    if (value < 0x10000) { out[0] = (char)(0xe0 | (value >> 12)); out[1] = (char)(0x80 | ((value >> 6) & 63)); out[2] = (char)(0x80 | (value & 63)); return 3; }
    out[0] = (char)(0xf0 | (value >> 18)); out[1] = (char)(0x80 | ((value >> 12) & 63));
    out[2] = (char)(0x80 | ((value >> 6) & 63)); out[3] = (char)(0x80 | (value & 63)); return 4;
}
const char *PyUnicode_AsUTF8AndSize(PyObject *o, Py_ssize_t *size) {
    if (!unicode(o)) return NULL;
    PyUnicodeObject *s = (PyUnicodeObject *)o;
    if (!s->utf8) {
        if (s->length > (PY_SSIZE_T_MAX - 1) / 4) return PyErr_NoMemory(), NULL;
        for (Py_ssize_t i = 0; i < s->length; i++) {
            Py_UCS4 value = PyUnicode_READ_CHAR(o, i);
            if (value >= 0xd800 && value <= 0xdfff) { error(PyExc_UnicodeEncodeError, "surrogates cannot be encoded as UTF-8"); return NULL; }
        }
        char *text = malloc((size_t)s->length * 4 + 1); if (!text) return PyErr_NoMemory(), NULL;
        Py_ssize_t used = 0;
        for (Py_ssize_t i = 0; i < s->length; i++) used += encode_one(PyUnicode_READ_CHAR(o, i), text + used);
        text[used] = '\0'; s->utf8 = text; s->utf8_length = used;
    }
    if (size) *size = s->utf8_length;
    return s->utf8;
}
const char *PyUnicode_AsUTF8(PyObject *o) { return PyUnicode_AsUTF8AndSize(o, NULL); }
PyObject *PyUnicode_AsUTF8String(PyObject *o) {
    Py_ssize_t size; const char *text = PyUnicode_AsUTF8AndSize(o, &size);
    return text ? PyBytes_FromStringAndSize(text, size) : NULL;
}
static PyObject *encode_byte(PyObject *o, Py_UCS4 limit) {
    if (!unicode(o)) return NULL;
    Py_ssize_t n = PyUnicode_GET_LENGTH(o);
    PyObject *bytes = PyBytes_FromStringAndSize(NULL, n); if (!bytes) return NULL;
    char *out = PyBytes_AS_STRING(bytes);
    for (Py_ssize_t i = 0; i < n; i++) {
        Py_UCS4 value = PyUnicode_READ_CHAR(o, i);
        if (value > limit) { Py_DECREF(bytes); error(PyExc_UnicodeEncodeError, "character is outside the codec range"); return NULL; }
        out[i] = (char)value;
    }
    return bytes;
}
PyObject *PyUnicode_AsASCIIString(PyObject *o) { return encode_byte(o, 127); }
PyObject *PyUnicode_AsLatin1String(PyObject *o) { return encode_byte(o, 255); }
PyObject *PyUnicode_Substring(PyObject *o, Py_ssize_t start, Py_ssize_t end) {
    if (!unicode(o)) return NULL;
    if (start < 0 || end < 0) { error(PyExc_IndexError, "string index out of range"); return NULL; }
    Py_ssize_t n = PyUnicode_GET_LENGTH(o);
    if (start > n) start = n;
    if (end > n) end = n;
    if (end < start) end = start;
    return PyUnicode_FromKindAndData(PyUnicode_KIND(o), (const char *)PyUnicode_DATA(o) + start * PyUnicode_KIND(o), end - start);
}
PyObject *PyUnicode_Concat(PyObject *a, PyObject *b) {
    if (!unicode(a) || !unicode(b)) return NULL;
    Py_ssize_t x = PyUnicode_GET_LENGTH(a), y = PyUnicode_GET_LENGTH(b);
    if (x > PY_SSIZE_T_MAX - y) return PyErr_NoMemory();
    Py_UCS4 maximum = PyUnicode_MAX_CHAR_VALUE(a) > PyUnicode_MAX_CHAR_VALUE(b) ? PyUnicode_MAX_CHAR_VALUE(a) : PyUnicode_MAX_CHAR_VALUE(b);
    PyObject *result = PyUnicode_New(x + y, maximum); if (!result) return NULL;
    for (Py_ssize_t i = 0; i < x + y; i++) PyUnicode_WRITE(PyUnicode_KIND(result), PyUnicode_DATA(result), i,
        i < x ? PyUnicode_READ_CHAR(a, i) : PyUnicode_READ_CHAR(b, i - x));
    return result;
}
void PyUnicode_Append(PyObject **a, PyObject *b) {
    if (!a) { error(PyExc_SystemError, "NULL Unicode destination"); return; }
    PyObject *result = PyUnicode_Concat(*a, b); Py_XDECREF(*a); *a = result;
}
void PyUnicode_AppendAndDel(PyObject **a, PyObject *b) { PyUnicode_Append(a, b); Py_XDECREF(b); }
PyObject *PyUnicode_Join(PyObject *separator, PyObject *iterable) {
    if (!unicode(separator)) return NULL;
    /* Use a stable tuple: callbacks from an iterator must finish before
     * measuring the data, and aliased mutable lists cannot invalidate it. */
    PyObject *fast = PySequence_Fast(iterable, "can only join an iterable"); if (!fast) return NULL;
    PyObject *items = PySequence_Tuple(fast); Py_DECREF(fast); if (!items) return NULL;
    Py_ssize_t count = PyTuple_Size(items), length = 0, sep = PyUnicode_GET_LENGTH(separator);
    Py_UCS4 maximum = 0;
    for (Py_ssize_t i = 0; i < count; i++) {
        PyObject *item = PyTuple_GET_ITEM(items, i);
        if (!unicode(item)) { Py_DECREF(items); return NULL; }
        Py_ssize_t n = PyUnicode_GET_LENGTH(item);
        if (n > PY_SSIZE_T_MAX - length) { Py_DECREF(items); return PyErr_NoMemory(); }
        length += n;
        if (PyUnicode_MAX_CHAR_VALUE(item) > maximum) maximum = PyUnicode_MAX_CHAR_VALUE(item);
    }
    if (count > 1) {
        if (sep && count - 1 > (PY_SSIZE_T_MAX - length) / sep) { Py_DECREF(items); return PyErr_NoMemory(); }
        length += (count - 1) * sep;
        if (PyUnicode_MAX_CHAR_VALUE(separator) > maximum) maximum = PyUnicode_MAX_CHAR_VALUE(separator);
    }
    PyObject *result = PyUnicode_New(length, maximum);
    if (result) {
        Py_ssize_t pos = 0;
        for (Py_ssize_t i = 0; i < count; i++) {
            if (i) for (Py_ssize_t j = 0; j < sep; j++) PyUnicode_WRITE(PyUnicode_KIND(result), PyUnicode_DATA(result), pos++, PyUnicode_READ_CHAR(separator, j));
            PyObject *item = PyTuple_GET_ITEM(items, i);
            for (Py_ssize_t j = 0; j < PyUnicode_GET_LENGTH(item); j++) PyUnicode_WRITE(PyUnicode_KIND(result), PyUnicode_DATA(result), pos++, PyUnicode_READ_CHAR(item, j));
        }
    }
    Py_DECREF(items); return result;
}
int PyUnicode_Compare(PyObject *a, PyObject *b) {
    if (!unicode(a) || !unicode(b)) return -1;
    Py_ssize_t x = PyUnicode_GET_LENGTH(a), y = PyUnicode_GET_LENGTH(b), n = x < y ? x : y;
    for (Py_ssize_t i = 0; i < n; i++) {
        Py_UCS4 left = PyUnicode_READ_CHAR(a, i), right = PyUnicode_READ_CHAR(b, i);
        if (left != right) return left < right ? -1 : 1;
    }
    return x < y ? -1 : x > y ? 1 : 0;
}
int PyUnicode_CompareWithASCIIString(PyObject *o, const char *text) {
    if (!unicode(o) || !text) { if (!text) error(PyExc_SystemError, "NULL ASCII string"); return -1; }
    Py_ssize_t n = PyUnicode_GET_LENGTH(o), i = 0;
    while (i < n && text[i]) {
        Py_UCS4 left = PyUnicode_READ_CHAR(o, i), right = (unsigned char)text[i];
        if (left != right) return left < right ? -1 : 1;
        i++;
    }
    return i < n ? 1 : text[i] ? -1 : 0;
}
int _PyUnicode_EQ(PyObject *a, PyObject *b) { return PyUnicode_Compare(a, b) == 0; }
Py_hash_t pyib_capi_unicode_hash(PyObject *o) {
    PyUnicodeObject *s = (PyUnicodeObject *)o; if (s->hash != -1) return s->hash;
    uint64_t hash = UINT64_C(14695981039346656037);
    for (Py_ssize_t i = 0; i < s->length; i++) {
        Py_UCS4 value = PyUnicode_READ_CHAR(o, i);
        for (int shift = 0; shift < 32; shift += 8) hash = (hash ^ ((value >> shift) & 255)) * UINT64_C(1099511628211);
    }
    hash ^= (uint64_t)s->length; s->hash = s->length ? (Py_hash_t)hash : 0;
    if (s->hash == -1) s->hash = -2;
    return s->hash;
}
