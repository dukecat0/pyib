#include "capi/Python.h"

typedef int (*Converter)(PyObject *, void *);
typedef struct {
    char unit, modifier;
    const char *name;
    PyObject *value; /* Temporarily owned across converter reentry. Outputs borrow. */
    Converter cleanup;
    void *address;
    Py_buffer *buffer;
} Argument;
typedef struct {
    Py_ssize_t count, required, positional;
} Format;
static int bad_format(void) {
    PyErr_SetString(PyExc_NotImplementedError, "unsupported pyib C API argument format"); return 0;
}
static int invalid_format(const char *message) {
    PyErr_SetString(PyExc_SystemError, message); return 0;
}
/* Validate the complete format before reading va_args, including units for
 * omitted parameters. Each supported unit has a known output-pointer shape. */
static int inspect_format(const char *format, int keywords, Format *out) {
    if (!format) return invalid_format("NULL argument format");
    Py_ssize_t count = 0, required = -1, positional = -1;
    for (const char *p = format; *p && *p != ':' && *p != ';'; p++) {
        if (*p == '|') {
            if (required >= 0 || positional >= 0) return invalid_format("misplaced optional argument marker");
            required = count; continue;
        }
        if (*p == '$') {
            if (!keywords || required < 0 || positional >= 0) return invalid_format("misplaced keyword-only marker");
            positional = count; continue;
        }
        if (!strchr("OilLndpszyw", *p)) return bad_format();
        if (*p == 'O' && (p[1] == '!' || p[1] == '&')) p++;
        else if ((*p == 's' || *p == 'z' || *p == 'y') && (p[1] == '#' || p[1] == '*')) p++;
        else if (*p == 'w') { if (p[1] != '*') return bad_format(); p++; }
        if (count == PY_SSIZE_T_MAX) return invalid_format("too many argument format units");
        count++;
    }
    *out = (Format){count, required < 0 ? count : required, positional < 0 ? count : positional};
    return 1;
}
static int bind_arguments(PyObject *args, PyObject *kwargs, const char *format,
                          char **names, const Format *spec, Argument *slots) {
    const char *p = format;
    for (Py_ssize_t i = 0; i < spec->count; i++) {
        while (*p == '|' || *p == '$') p++;
        slots[i].unit = *p++;
        if ((slots[i].unit == 'O' && (*p == '!' || *p == '&')) ||
            (strchr("szyw", slots[i].unit) && (*p == '#' || *p == '*'))) slots[i].modifier = *p++;
    }
    if (names) {
        Py_ssize_t n = 0; int named = 0;
        while (names[n]) {
            if (n >= spec->count) return invalid_format("more keyword names than format units");
            const char *name = names[n];
            if (*name) named = 1;
            else if (named || n >= spec->positional) return invalid_format("positional-only names must be a leading prefix");
            for (Py_ssize_t i = 0; *name && i < n; i++) {
                if (!strcmp(names[i], name)) return invalid_format("duplicate name in keyword list");
            }
            slots[n++].name = name;
        }
        if (n != spec->count) return invalid_format("fewer keyword names than format units");
    }
    Py_ssize_t n = PyTuple_Size(args);
    if (n > spec->positional) {
        PyErr_Format(PyExc_TypeError, "expected at most %td positional arguments, got %td", spec->positional, n); return 0;
    }
    for (Py_ssize_t i = 0; i < n; i++) slots[i].value = Py_XNewRef(PyTuple_GetItem(args, i));
    if (kwargs) {
        Py_ssize_t pos = 0; PyObject *key, *value;
        while (PyDict_Next(kwargs, &pos, &key, &value)) {
            if (!PyUnicode_Check(key)) { PyErr_SetString(PyExc_TypeError, "keywords must be strings"); return 0; }
            Py_ssize_t size; const char *key_text = PyUnicode_AsUTF8AndSize(key, &size);
            if (!key_text) return 0;
            Py_ssize_t index = -1;
            for (Py_ssize_t i = 0; i < spec->count; i++) {
                const char *name = slots[i].name;
                if (name && *name && (size_t)size == strlen(name) && !memcmp(name, key_text, (size_t)size)) { index = i; break; }
            }
            if (index < 0) { PyErr_Format(PyExc_TypeError, "unexpected keyword argument '%s'", key_text); return 0; }
            if (slots[index].value) { PyErr_Format(PyExc_TypeError, "multiple values for argument '%s'", key_text); return 0; }
            slots[index].value = Py_NewRef(value);
        }
    }
    for (Py_ssize_t i = 0; i < spec->required; i++) {
        if (!slots[i].value) { PyErr_Format(PyExc_TypeError, "missing required argument %td", i + 1); return 0; }
    }
    return 1;
}
/* Even a missing optional value must consume its output arguments: a later
 * value can be supplied by name, and must write to its own output slot. */
static int convert_argument(Argument *slot, va_list *ap) {
    PyObject *o = slot->value;
    switch (slot->unit) {
    case 'O': {
        if (slot->modifier == '&') {
            Converter converter = va_arg(*ap, Converter); void *address = va_arg(*ap, void *);
            if (!converter) return invalid_format("NULL argument converter");
            if (!o) return 1;
            int result = converter(o, address);
            if (!result) {
                if (!PyErr_Occurred()) PyErr_SetString(PyExc_SystemError, "argument converter failed without an exception");
                return 0;
            }
            if (result == Py_CLEANUP_SUPPORTED) { slot->cleanup = converter; slot->address = address; }
        } else {
            PyTypeObject *type = slot->modifier == '!' ? va_arg(*ap, PyTypeObject *) : NULL;
            PyObject **out = va_arg(*ap, PyObject **);
            if (slot->modifier == '!' && !type) return invalid_format("NULL argument type");
            if (!o) return 1;
            if (type && !PyObject_TypeCheck(o, type)) {
                PyErr_Format(PyExc_TypeError, "expected %s, got %s", type->tp_name, Py_TYPE(o)->tp_name); return 0;
            }
            *out = o;
        }
        break;
    }
    case 'i': {
        int *out = va_arg(*ap, int *); if (!o) return 1;
        long long value = PyLong_AsLongLong(o);
        if (PyErr_Occurred()) return 0;
        if (value < INT_MIN || value > INT_MAX) { PyErr_SetString(PyExc_OverflowError, "integer does not fit C int"); return 0; }
        *out = (int)value; break;
    }
    case 'l': { long *out = va_arg(*ap, long *); if (o) { long v = PyLong_AsLong(o); if (PyErr_Occurred()) return 0; *out = v; } break; }
    case 'L': { long long *out = va_arg(*ap, long long *); if (o) { long long v = PyLong_AsLongLong(o); if (PyErr_Occurred()) return 0; *out = v; } break; }
    case 'n': { Py_ssize_t *out = va_arg(*ap, Py_ssize_t *); if (o) { Py_ssize_t v = PyNumber_AsSsize_t(o, PyExc_OverflowError); if (PyErr_Occurred()) return 0; *out = v; } break; }
    case 'd': { double *out = va_arg(*ap, double *); if (o) { double v = PyFloat_AsDouble(o); if (PyErr_Occurred()) return 0; *out = v; } break; }
    case 'p': { int *out = va_arg(*ap, int *); if (o) { int v = PyObject_IsTrue(o); if (v < 0) return 0; *out = v; } break; }
    case 's': case 'z': case 'y': case 'w': {
        if (slot->modifier == '*') {
            Py_buffer *out = va_arg(*ap, Py_buffer *); if (!o) return 1;
            if (slot->unit == 'z' && o == Py_None) { memset(out, 0, sizeof(*out)); return 1; }
            if ((slot->unit == 's' || slot->unit == 'z') && PyUnicode_Check(o)) {
                Py_ssize_t n; const char *text = PyUnicode_AsUTF8AndSize(o, &n);
                if (!text || PyBuffer_FillInfo(out, o, (void *)text, n, 1, PyBUF_SIMPLE)) return 0;
            } else if (PyObject_GetBuffer(o, out, slot->unit == 'w' ? PyBUF_WRITABLE : PyBUF_SIMPLE)) {
                if (slot->unit == 'w') PyErr_SetString(PyExc_TypeError, "expected a contiguous read-write bytes-like object");
                return 0;
            }
            slot->buffer = out; break;
        }
        const char **out = va_arg(*ap, const char **);
        Py_ssize_t *length = slot->modifier == '#' ? va_arg(*ap, Py_ssize_t *) : NULL;
        if (!o) return 1;
        const char *text; Py_ssize_t size = 0;
        if (slot->unit == 'z' && o == Py_None) text = NULL;
        else if (slot->unit == 'y' || (length && PyBytes_Check(o))) { text = PyBytes_AsString(o); if (!text) return 0; size = PyBytes_Size(o); }
        else { text = PyUnicode_AsUTF8AndSize(o, &size); if (!text) return 0; }
        if (!length && text && memchr(text, 0, (size_t)size)) { PyErr_SetString(PyExc_ValueError, "embedded null byte"); return 0; }
        *out = text; if (length) *length = size; break;
    }
    default: return bad_format();
    }
    return PyErr_Occurred() ? 0 : 1;
}
static void clean_arguments(Argument *slots, Py_ssize_t count) {
    PyObject *type, *value, *traceback; PyErr_Fetch(&type, &value, &traceback);
    while (count) {
        Argument *slot = &slots[--count];
        if (slot->buffer) PyBuffer_Release(slot->buffer);
        if (slot->cleanup) slot->cleanup(NULL, slot->address);
    }
    PyErr_Restore(type, value, traceback);
}
static int parse_arguments(PyObject *args, PyObject *kwargs, const char *format,
                           char **names, int keywords, va_list *ap) {
    if (!PyTuple_Check(args)) return invalid_format("argument parser requires a tuple");
    if (kwargs && !PyDict_Check(kwargs)) return invalid_format("argument parser keywords must be a dictionary");
    if (keywords && !names) return invalid_format("NULL keyword list");
    Format spec;
    if (!inspect_format(format, keywords, &spec)) return 0;
    if ((size_t)spec.count > SIZE_MAX / sizeof(Argument)) { PyErr_NoMemory(); return 0; }
    Argument *slots = calloc(spec.count ? (size_t)spec.count : 1, sizeof(*slots));
    if (!slots) { PyErr_NoMemory(); return 0; }
    int result = bind_arguments(args, kwargs, format, names, &spec, slots);
    if (result) {
        for (Py_ssize_t i = 0; i < spec.count; i++) {
            if (!convert_argument(&slots[i], ap)) { result = 0; break; }
        }
        if (!result) clean_arguments(slots, spec.count);
    }
    for (Py_ssize_t i = 0; i < spec.count; i++) Py_XDECREF(slots[i].value);
    free(slots); return result;
}
int PyArg_ParseTuple(PyObject *args, const char *format, ...) {
    va_list ap; va_start(ap, format);
    int result = parse_arguments(args, NULL, format, NULL, 0, &ap);
    va_end(ap); return result;
}
int PyArg_ParseTupleAndKeywords(PyObject *args, PyObject *kwargs, const char *format, char **names, ...) {
    va_list ap; va_start(ap, names);
    int result = parse_arguments(args, kwargs, format, names, 1, &ap);
    va_end(ap); return result;
}
int PyArg_VaParse(PyObject *args, const char *format, va_list input) {
    va_list ap; va_copy(ap, input);
    int result = parse_arguments(args, NULL, format, NULL, 0, &ap);
    va_end(ap); return result;
}
int PyArg_VaParseTupleAndKeywords(PyObject *args, PyObject *kwargs, const char *format, char **names, va_list input) {
    va_list ap; va_copy(ap, input);
    int result = parse_arguments(args, kwargs, format, names, 1, &ap);
    va_end(ap); return result;
}
static void skip(const char **p) { while (**p == ' ' || **p == '\t' || **p == ',' || **p == ':') (*p)++; }
static PyObject *build_one(const char **p, va_list *ap, int depth) {
    skip(p);
    if (depth > 64) { PyErr_SetString(PyExc_ValueError, "Py_BuildValue nesting exceeds 64"); return NULL; }
    char unit = *(*p)++;
    switch (unit) {
    case 'i': return PyLong_FromLong(va_arg(*ap, int));
    case 'l': return PyLong_FromLong(va_arg(*ap, long));
    case 'L': return PyLong_FromLongLong(va_arg(*ap, long long));
    case 'n': return PyLong_FromSsize_t(va_arg(*ap, Py_ssize_t));
    case 'd': case 'f': return PyFloat_FromDouble(va_arg(*ap, double));
    case 'O': case 'N': {
        PyObject *o = va_arg(*ap, PyObject *);
        if (!o) { if (!PyErr_Occurred()) PyErr_SetString(PyExc_SystemError, "NULL Py_BuildValue object"); return NULL; }
        return unit == 'N' ? o : Py_NewRef(o);
    }
    case 's': case 'z': case 'y': {
        const char *s = va_arg(*ap, const char *);
        Py_ssize_t n;
        if (**p == '#') { (*p)++; n = va_arg(*ap, Py_ssize_t); }
        else n = s ? (Py_ssize_t)strlen(s) : 0;
        if (!s) return Py_NewRef(Py_None);
        return unit == 'y' ? PyBytes_FromStringAndSize(s, n) : PyUnicode_FromStringAndSize(s, n);
    }
    case '(': case '[': case '{': {
        char end = unit == '(' ? ')' : unit == '[' ? ']' : '}';
        PyObject *items = PyList_New(0); if (!items) return NULL;
        skip(p);
        while (**p && **p != end) {
            PyObject *o = build_one(p, ap, depth + 1);
            if (!o || PyList_Append(items, o)) { Py_XDECREF(o); Py_DECREF(items); return NULL; }
            Py_DECREF(o); skip(p);
        }
        if (**p != end) { Py_DECREF(items); bad_format(); return NULL; }
        (*p)++;
        if (unit == '[') return items;
        Py_ssize_t n = PyList_Size(items);
        if (unit == '{' && n % 2) { Py_DECREF(items); bad_format(); return NULL; }
        PyObject *out = unit == '(' ? PyTuple_New(n) : PyDict_New();
        if (!out) { Py_DECREF(items); return NULL; }
        for (Py_ssize_t i = 0; i < n; i += unit == '(' ? 1 : 2) {
            int status = unit == '(' ? PyTuple_SetItem(out, i, Py_NewRef(PyList_GetItem(items, i))) :
                PyDict_SetItem(out, PyList_GetItem(items, i), PyList_GetItem(items, i + 1));
            if (status) { Py_DECREF(items); Py_DECREF(out); return NULL; }
        }
        Py_DECREF(items); return out;
    }
    default: bad_format(); return NULL;
    }
}
static PyObject *build_value(const char *format, va_list *ap) {
    if (!format) { PyErr_SetString(PyExc_SystemError, "NULL build format"); return NULL; }
    const char *p = format; skip(&p);
    if (!*p) return Py_NewRef(Py_None);
    PyObject *first = build_one(&p, ap, 0); skip(&p);
    if (!first || !*p) return first;
    PyObject *items = PyList_New(0);
    if (!items || PyList_Append(items, first)) { Py_XDECREF(items); Py_DECREF(first); return NULL; }
    Py_DECREF(first);
    while (*p) {
        PyObject *item = build_one(&p, ap, 0);
        if (!item || PyList_Append(items, item)) { Py_XDECREF(item); Py_DECREF(items); return NULL; }
        Py_DECREF(item); skip(&p);
    }
    PyObject *out = PyTuple_New(PyList_Size(items));
    if (out) for (Py_ssize_t i = 0; i < PyList_Size(items); i++) PyTuple_SetItem(out, i, Py_NewRef(PyList_GetItem(items, i)));
    Py_DECREF(items); return out;
}
PyObject *Py_VaBuildValue(const char *format, va_list input) {
    va_list ap; va_copy(ap, input);
    PyObject *result = build_value(format, &ap); va_end(ap); return result;
}
PyObject *Py_BuildValue(const char *format, ...) {
    va_list ap; va_start(ap, format);
    PyObject *result = build_value(format, &ap); va_end(ap); return result;
}
