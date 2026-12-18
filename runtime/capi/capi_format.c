/* Object-aware Unicode formatting. No Python object conversion is passed to
 * libc's printf parser; each numeric conversion uses a validated C format. */
#include "capi/type_internal.h"
#include <inttypes.h>

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static int decimal(const char **cursor, Py_ssize_t *value) {
    *value = 0;
    while (**cursor >= '0' && **cursor <= '9') {
        int digit = *(*cursor)++ - '0';
        if (*value > (PY_SSIZE_T_MAX - digit) / 10) return error(PyExc_OverflowError, "format width or precision is too large");
        *value = *value * 10 + digit;
    }
    return 0;
}
/* CPython's %s conversion uses UTF-8 replacement, including a precision that
 * cuts a multibyte sequence. Typed Unicode APIs retain their strict policy. */
static PyObject *utf8_replaced(const char *s, Py_ssize_t n) {
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); w.overallocate = 1;
    for (Py_ssize_t i = 0; i < n;) {
        unsigned char first = (unsigned char)s[i]; Py_UCS4 value;
        int count = first < 128 ? 1 : first >= 0xc2 && first <= 0xdf ? 2 :
            first >= 0xe0 && first <= 0xef ? 3 : first >= 0xf0 && first <= 0xf4 ? 4 : 0;
        if (count == 1) { value = first; i++; }
        else if (!count) { value = 0xfffd; i++; }
        else {
            value = first & (count == 2 ? 31 : count == 3 ? 15 : 7);
            int j = 1;
            for (; j < count && i + j < n; j++) {
                unsigned char next = (unsigned char)s[i + j];
                if ((next & 0xc0) != 0x80 || (j == 1 &&
                    ((first == 0xe0 && next < 0xa0) || (first == 0xed && next >= 0xa0) ||
                     (first == 0xf0 && next < 0x90) || (first == 0xf4 && next >= 0x90)))) break;
                value = (value << 6) | (next & 63);
            }
            i += j; if (j != count) value = 0xfffd;
        }
        if (_PyUnicodeWriter_WriteChar(&w, value)) { _PyUnicodeWriter_Dealloc(&w); return NULL; }
    }
    return _PyUnicodeWriter_Finish(&w);
}
static int padded(_PyUnicodeWriter *w, PyObject *text, Py_ssize_t width, Py_ssize_t precision) {
    Py_ssize_t n = PyUnicode_GET_LENGTH(text);
    if (precision >= 0 && n > precision) n = precision;
    Py_ssize_t padding = width > n ? width - n : 0;
    if (padding && _PyUnicodeWriter_Prepare(w, padding, 127)) return -1;
    for (Py_ssize_t i = 0; i < padding; i++) PyUnicode_WRITE(w->kind, w->data, w->pos++, ' ');
    return _PyUnicodeWriter_WriteSubstring(w, text, 0, n);
}
static PyObject *number(const char *format, char conversion, const char *length, va_list *args) {
    int n = -1; char *text = NULL;
#define RENDER(type, expression) do { \
    type value = (expression); n = snprintf(NULL, 0, format, value); \
    if (n < 0) { error(PyExc_SystemError, "invalid numeric format"); return NULL; } \
    text = malloc((size_t)n + 4); if (!text) return PyErr_NoMemory(); \
    snprintf(text, (size_t)n + 1, format, value); \
} while (0)
    if (conversion == 'p') { RENDER(void *, va_arg(*args, void *)); }
    else if (strchr("feg", conversion)) { RENDER(double, va_arg(*args, double)); }
    else if (conversion == 'd' || conversion == 'i') {
        if (!strcmp(length, "ll")) { RENDER(long long, va_arg(*args, long long)); }
        else if (!strcmp(length, "l")) { RENDER(long, va_arg(*args, long)); }
        else if (!strcmp(length, "z") || !strcmp(length, "t")) { RENDER(Py_ssize_t, va_arg(*args, Py_ssize_t)); }
        else if (!strcmp(length, "j")) { RENDER(intmax_t, va_arg(*args, intmax_t)); }
        else { RENDER(int, va_arg(*args, int)); }
    } else {
        if (!strcmp(length, "ll")) { RENDER(unsigned long long, va_arg(*args, unsigned long long)); }
        else if (!strcmp(length, "l")) { RENDER(unsigned long, va_arg(*args, unsigned long)); }
        else if (!strcmp(length, "z") || !strcmp(length, "t")) { RENDER(size_t, va_arg(*args, size_t)); }
        else if (!strcmp(length, "j")) { RENDER(uintmax_t, va_arg(*args, uintmax_t)); }
        else { RENDER(unsigned int, va_arg(*args, unsigned int)); }
    }
#undef RENDER
    if (conversion == 'p' && strncmp(text, "0x", 2)) { memmove(text + 2, text, (size_t)n + 1); memcpy(text, "0x", 2); n += 2; }
    PyObject *result = PyUnicode_FromStringAndSize(text, n); free(text); return result;
}
PyObject *pyib_capi_unicode_format(const char *format, va_list original, int legacy) {
    if (!format) { error(PyExc_SystemError, "NULL format string"); return NULL; }
    if (!legacy) for (const unsigned char *p = (const unsigned char *)format; *p; p++)
        if (*p > 127) { error(PyExc_ValueError, "Unicode format must be ASCII"); return NULL; }
    va_list args; va_copy(args, original);
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); w.overallocate = 1;
    const char *p = format;
    while (*p) {
        const char *literal = p;
        while (*p && *p != '%') p++;
        if (p > literal) {
            PyObject *part = PyUnicode_FromStringAndSize(literal, p - literal); if (!part) goto failure;
            int failed = _PyUnicodeWriter_WriteStr(&w, part); Py_DECREF(part); if (failed) goto failure;
        }
        if (!*p) break;
        p++;
        if (*p == '%') { p++; if (_PyUnicodeWriter_WriteChar(&w, '%')) goto failure; continue; }
        int zero = *p == '0'; if (zero) p++;
        Py_ssize_t width, precision = -1;
        if (decimal(&p, &width)) goto failure;
        if (*p == '.') { p++; if (decimal(&p, &precision)) goto failure; }
        char length[3] = {0};
        if (*p && strchr("lz", *p)) { length[0] = *p++; if (length[0] == 'l' && *p == 'l') { length[1] = *p++; } }
        else if (legacy && *p && strchr("hjt", *p)) { length[0] = *p++; if (length[0] == 'h' && *p == 'h') length[1] = *p++; }
        char code = *p; if (code) p++;
        if (!code) { error(PyExc_NotImplementedError, "incomplete Unicode format"); goto failure; }
        PyObject *text = NULL;
        int numeric = strchr(legacy ? "diuoxXfegp" : "diuxp", code) != NULL;
        if (numeric) {
            if ((strchr("fegp", code) && length[0]) || width > INT_MAX || precision > INT_MAX) {
                error(PyExc_NotImplementedError, "unsupported numeric format length or size"); goto failure;
            }
            char spec[96], widths[32] = "", precisions[32] = "";
            int integer = strchr("diuoxX", code) != NULL;
            int manual_zero = integer && zero && precision >= 0;
            if (width && !manual_zero) snprintf(widths, sizeof(widths), "%td", width);
            if (precision >= 0) snprintf(precisions, sizeof(precisions), ".%td", integer && !precision ? 1 : precision);
            snprintf(spec, sizeof(spec), "%%%s%s%s%s%c", zero && !manual_zero ? "0" : "", widths, precisions, length, code);
            text = number(spec, code, length, &args);
            if (text && manual_zero && PyUnicode_GET_LENGTH(text) < width) {
                Py_ssize_t n = PyUnicode_GET_LENGTH(text), start = n && PyUnicode_READ_CHAR(text, 0) == '-' ? 1 : 0;
                PyObject *padded_number = PyUnicode_New(width, 127);
                if (padded_number) {
                    if (start) PyUnicode_WRITE(1, PyUnicode_DATA(padded_number), 0, '-');
                    for (Py_ssize_t i = start; i < start + width - n; i++) PyUnicode_WRITE(1, PyUnicode_DATA(padded_number), i, '0');
                    for (Py_ssize_t i = start; i < n; i++) PyUnicode_WRITE(1, PyUnicode_DATA(padded_number), width - n + i, PyUnicode_READ_CHAR(text, i));
                }
                Py_DECREF(text); text = padded_number;
            }
        } else {
            if (length[0]) { error(PyExc_NotImplementedError, "unsupported Unicode conversion length"); goto failure; }
            if (code == 'c') text = PyUnicode_FromOrdinal(va_arg(args, int));
            else if (code == 's') {
                const char *s = va_arg(args, const char *);
                if (!s) { error(PyExc_SystemError, "NULL string format argument"); goto failure; }
                Py_ssize_t n = (Py_ssize_t)strlen(s); if (precision >= 0 && n > precision) n = precision;
                text = utf8_replaced(s, n); precision = -1;
            } else if (strchr("USRAV", code)) {
                PyObject *object = va_arg(args, PyObject *);
                const char *fallback = code == 'V' ? va_arg(args, const char *) : NULL;
                if (code == 'V' && !object) {
                    if (!fallback) { error(PyExc_SystemError, "NULL fallback format argument"); goto failure; }
                    Py_ssize_t n = (Py_ssize_t)strlen(fallback); if (precision >= 0 && n > precision) n = precision;
                    text = utf8_replaced(fallback, n); precision = -1;
                } else if (code == 'U' || code == 'V') {
                    if (!object || !PyUnicode_Check(object)) { error(PyExc_TypeError, "Unicode format argument must be a string"); goto failure; }
                    text = Py_NewRef(object);
                } else text = code == 'S' ? PyObject_Str(object) : code == 'R' ? PyObject_Repr(object) : PyObject_ASCII(object);
            } else { error(PyExc_NotImplementedError, "unsupported Unicode conversion"); goto failure; }
        }
        if (!text) goto failure;
        int failed = numeric ? _PyUnicodeWriter_WriteStr(&w, text) : padded(&w, text, width, precision);
        Py_DECREF(text); if (failed) goto failure;
    }
    va_end(args); return _PyUnicodeWriter_Finish(&w);
failure:
    va_end(args); _PyUnicodeWriter_Dealloc(&w); return NULL;
}
PyObject *PyUnicode_FromFormatV(const char *format, va_list args) { return pyib_capi_unicode_format(format, args, 0); }
PyObject *PyUnicode_FromFormat(const char *format, ...) {
    va_list args; va_start(args, format); PyObject *result = PyUnicode_FromFormatV(format, args); va_end(args); return result;
}
