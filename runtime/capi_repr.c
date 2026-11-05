#include "capi/type_internal.h"
#include "pyib_rt.h"

typedef struct ReprEntry { PyObject *object; struct ReprEntry *next; } ReprEntry;
static _Thread_local ReprEntry *active;
static _Thread_local int repr_depth;
static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
int Py_ReprEnter(PyObject *o) {
    if (!o) return error(PyExc_SystemError, "NULL repr object");
    int depth = 0;
    for (ReprEntry *p = active; p; p = p->next) { if (p->object == o) return 1; depth++; }
    if (depth >= 128) return error(PyExc_RecursionError, "maximum C API repr depth exceeded");
    ReprEntry *entry = malloc(sizeof(*entry)); if (!entry) { PyErr_NoMemory(); return -1; }
    entry->object = Py_NewRef(o); entry->next = active; active = entry; return 0;
}
void Py_ReprLeave(PyObject *o) {
    ReprEntry **link = &active;
    while (*link && (*link)->object != o) link = &(*link)->next;
    if (*link) { ReprEntry *old = *link; *link = old->next; Py_DECREF(old->object); free(old); }
}
static int ascii(_PyUnicodeWriter *w, const char *s) { return _PyUnicodeWriter_WriteASCIIString(w, s, -1); }
static int escaped(_PyUnicodeWriter *w, Py_UCS4 ch) {
    char text[12];
    int n = ch < 256 ? snprintf(text, sizeof(text), "\\x%02x", (unsigned int)ch) :
        ch < 65536 ? snprintf(text, sizeof(text), "\\u%04x", (unsigned int)ch) :
        snprintf(text, sizeof(text), "\\U%08x", (unsigned int)ch);
    return _PyUnicodeWriter_WriteASCIIString(w, text, n);
}
static PyObject *quoted(PyObject *o, int bytes) {
    Py_ssize_t n = bytes ? PyBytes_Size(o) : PyUnicode_GET_LENGTH(o);
    const unsigned char *data = bytes ? (unsigned char *)PyBytes_AsString(o) : NULL;
    int single = 0, double_quote = 0;
    for (Py_ssize_t i = 0; i < n; i++) {
        Py_UCS4 ch = bytes ? data[i] : PyUnicode_READ_CHAR(o, i);
        if (ch == '\'') single = 1;
        if (ch == '"') double_quote = 1;
    }
    Py_UCS4 quote = single && !double_quote ? '"' : '\'';
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); w.overallocate = 1;
    if ((bytes && ascii(&w, "b")) || _PyUnicodeWriter_WriteChar(&w, quote)) goto failure;
    for (Py_ssize_t i = 0; i < n; i++) {
        Py_UCS4 ch = bytes ? data[i] : PyUnicode_READ_CHAR(o, i);
        if (ch == quote || ch == '\\') {
            if (_PyUnicodeWriter_WriteChar(&w, '\\') || _PyUnicodeWriter_WriteChar(&w, ch)) goto failure;
        } else if (ch == '\n' || ch == '\r' || ch == '\t') {
            if (ascii(&w, ch == '\n' ? "\\n" : ch == '\r' ? "\\r" : "\\t")) goto failure;
        } else if (bytes ? ch < 32 || ch >= 127 : !pyib_code_point_printable(ch)) {
            if (escaped(&w, ch)) goto failure;
        } else if (_PyUnicodeWriter_WriteChar(&w, ch)) goto failure;
    }
    if (_PyUnicodeWriter_WriteChar(&w, quote)) goto failure;
    return _PyUnicodeWriter_Finish(&w);
failure:
    _PyUnicodeWriter_Dealloc(&w); return NULL;
}
static int append_repr(_PyUnicodeWriter *w, PyObject *o) {
    PyObject *s = PyObject_Repr(o); if (!s) return -1;
    int result = _PyUnicodeWriter_WriteStr(w, s); Py_DECREF(s); return result;
}
static PyObject *container_repr(PyObject *o) {
    int tuple = PyTuple_Check(o), dict = PyDict_Check(o);
    int entered = Py_ReprEnter(o);
    if (entered) return entered < 0 ? NULL : PyUnicode_FromString(dict ? "{...}" : tuple ? "(...)" : "[...]");
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); w.overallocate = 1;
    if (ascii(&w, dict ? "{" : tuple ? "(" : "[")) goto failure;
    if (dict) {
        Py_ssize_t pos = 0, count = 0, expected = PyDict_Size(o); PyObject *key, *value;
        while (PyDict_Next(o, &pos, &key, &value)) {
            Py_INCREF(key); Py_INCREF(value);
            int failed = (count && ascii(&w, ", ")) || append_repr(&w, key) || ascii(&w, ": ") || append_repr(&w, value);
            Py_DECREF(key); Py_DECREF(value);
            if (failed) goto failure;
            if (PyDict_Size(o) != expected) { error(PyExc_RuntimeError, "dictionary resized during C API repr"); goto failure; }
            count++;
        }
    } else {
        for (Py_ssize_t i = 0; i < PyObject_Size(o); i++) {
            PyObject *item = tuple ? PyTuple_GetItem(o, i) : PyList_GetItem(o, i);
            if (!item) { error(PyExc_SystemError, "uninitialized sequence item in repr"); goto failure; }
            Py_INCREF(item);
            int failed = (i && ascii(&w, ", ")) || append_repr(&w, item); Py_DECREF(item);
            if (failed) goto failure;
        }
        if (tuple && PyTuple_Size(o) == 1 && ascii(&w, ",")) goto failure;
    }
    if (ascii(&w, dict ? "}" : tuple ? ")" : "]")) goto failure;
    Py_ReprLeave(o); return _PyUnicodeWriter_Finish(&w);
failure:
    Py_ReprLeave(o); _PyUnicodeWriter_Dealloc(&w); return NULL;
}
static PyObject *exception_text(PyObject *o, int repr) {
    PyObject *args = PyObject_GetAttrString(o, "args"); if (!args) return NULL;
    Py_ssize_t n = PyTuple_Size(args); PyObject *result;
    if (!repr) {
        result = !n ? PyUnicode_FromString("") : n == 1 ? PyObject_Str(PyTuple_GET_ITEM(args, 0)) : PyObject_Repr(args);
    } else {
        _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); w.overallocate = 1;
        const char *name = Py_TYPE(o)->tp_name, *dot = strrchr(name, '.');
        PyObject *text = PyUnicode_FromString(dot ? dot + 1 : name);
        int failed = !text || _PyUnicodeWriter_WriteStr(&w, text) || ascii(&w, "("); Py_XDECREF(text);
        for (Py_ssize_t i = 0; !failed && i < n; i++) failed = (i && ascii(&w, ", ")) || append_repr(&w, PyTuple_GET_ITEM(args, i));
        if (!failed) failed = ascii(&w, ")");
        result = failed ? NULL : _PyUnicodeWriter_Finish(&w);
        if (failed) _PyUnicodeWriter_Dealloc(&w);
    }
    Py_DECREF(args); return result;
}
static PyObject *slot_text(PyObject *o, reprfunc function) {
    PyObject *result = pyib_capi_checked_result(function(o)); if (!result) return NULL;
    if (!PyUnicode_Check(result)) { Py_DECREF(result); error(PyExc_TypeError, "string conversion callback returned a non-string"); return NULL; }
    return result;
}
static PyObject *text_impl(PyObject *o, int repr) {
    if (!o) return PyUnicode_FromString("<NULL>");
    if (!repr && PyUnicode_Check(o)) return Py_NewRef(o);
    reprfunc function = repr ? Py_TYPE(o)->tp_repr : Py_TYPE(o)->tp_str;
    if (function) return slot_text(o, function);
    if (!repr && Py_TYPE(o)->tp_repr) return slot_text(o, Py_TYPE(o)->tp_repr);
    if (o == Py_None || PyBool_Check(o) || o == Py_NotImplemented || o == Py_Ellipsis)
        return PyUnicode_FromString(o == Py_None ? "None" : o == Py_True ? "True" : o == Py_False ? "False" : o == Py_Ellipsis ? "Ellipsis" : "NotImplemented");
    if (PyLong_Check(o)) return pyib_capi_integer_text(o);
    if (PyFloat_Check(o)) { char buffer[PYIB_NUMBER_BUFFER]; int n = pyib_format_number(buffer, PyFloat_AsDouble(o)); return PyUnicode_FromStringAndSize(buffer, n); }
    if (PyUnicode_Check(o) || PyBytes_Check(o)) return quoted(o, PyBytes_Check(o));
    if (PyList_Check(o) || PyTuple_Check(o) || PyDict_Check(o)) return container_repr(o);
    if (PyType_Check(o)) return PyUnicode_FromFormat("<class '%s'>", ((PyTypeObject *)o)->tp_name);
    if (PyExceptionInstance_Check(o)) return exception_text(o, repr);
    if (Py_TYPE(o)->_pyib_state || Py_IS_TYPE(o, &PyBaseObject_Type))
        return PyUnicode_FromFormat("<%s object at %p>", Py_TYPE(o)->tp_name, (void *)o);
    error(PyExc_NotImplementedError, "repr is unavailable for this C API object type"); return NULL;
}
static PyObject *object_text(PyObject *o, int repr) {
    if (repr_depth >= 128) { error(PyExc_RecursionError, "maximum C API string conversion depth exceeded"); return NULL; }
    repr_depth++; PyObject *result = text_impl(o, repr); repr_depth--; return result;
}
PyObject *PyObject_Repr(PyObject *o) { return object_text(o, 1); }
PyObject *PyObject_Str(PyObject *o) { return object_text(o, 0); }
PyObject *PyObject_ASCII(PyObject *o) {
    PyObject *repr = PyObject_Repr(o); if (!repr) return NULL;
    _PyUnicodeWriter w; _PyUnicodeWriter_Init(&w); w.overallocate = 1;
    for (Py_ssize_t i = 0; i < PyUnicode_GET_LENGTH(repr); i++) {
        Py_UCS4 ch = PyUnicode_READ_CHAR(repr, i);
        if (ch < 128 ? _PyUnicodeWriter_WriteChar(&w, ch) : escaped(&w, ch)) {
            Py_DECREF(repr); _PyUnicodeWriter_Dealloc(&w); return NULL;
        }
    }
    Py_DECREF(repr); return _PyUnicodeWriter_Finish(&w);
}
