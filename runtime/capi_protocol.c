/* Abstract object protocols over pyib-owned containers and rebuilt C types. */
#include "capi/type_internal.h"

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
Py_ssize_t pyib_capi_checked_length(PyObject *o, lenfunc length) {
    Py_ssize_t n = length(o);
    if (n < 0) {
        if (!PyErr_Occurred()) error(PyExc_SystemError, "length callback returned a negative length without an exception");
        return -1;
    }
    if (PyErr_Occurred()) return error(PyExc_SystemError, "length callback returned with an exception");
    return n;
}
static int checked_status(int status) {
    if (status < 0) {
        if (!PyErr_Occurred()) error(PyExc_SystemError, "assignment callback failed without an exception");
        return -1;
    }
    if (PyErr_Occurred()) return error(PyExc_SystemError, "assignment callback returned with an exception");
    return 0;
}
int PyObject_Not(PyObject *o) { int result = PyObject_IsTrue(o); return result < 0 ? -1 : !result; }
PyObject *PyObject_Type(PyObject *o) {
    if (!o) { error(PyExc_SystemError, "NULL object"); return NULL; }
    return Py_NewRef((PyObject *)Py_TYPE(o));
}
/* Custom metaclasses, unions, and Python-level class hooks are not part of this
 * runtime. Validate classinfo lazily, as CPython does for a tuple of types. */
static int class_check(PyObject *object, PyObject *classes, int subclass, int depth) {
    if (depth > 128) return error(PyExc_RecursionError, "classinfo nesting exceeds 128 levels");
    if (classes && PyTuple_Check(classes)) {
        for (Py_ssize_t i = 0; i < PyTuple_Size(classes); i++) {
            int result = class_check(object, PyTuple_GetItem(classes, i), subclass, depth + 1);
            if (result) return result;
        }
        return 0;
    }
    if (!classes || !PyType_Check(classes)) return error(PyExc_TypeError, "classinfo must be a type or tuple of types");
    if (!object || (subclass && !PyType_Check(object))) return error(PyExc_TypeError, "issubclass requires a class");
    return PyType_IsSubtype(subclass ? (PyTypeObject *)object : Py_TYPE(object), (PyTypeObject *)classes);
}
int PyObject_IsInstance(PyObject *object, PyObject *classes) { return class_check(object, classes, 0, 0); }
int PyObject_IsSubclass(PyObject *object, PyObject *classes) { return class_check(object, classes, 1, 0); }
int PyObject_AsFileDescriptor(PyObject *o) {
    if (!o) return error(PyExc_SystemError, "NULL file descriptor operand");
    PyObject *number;
    if (PyLong_Check(o)) number = Py_NewRef(o);
    else {
        PyObject *method = PyObject_GetAttrString(o, "fileno");
        if (!method) {
            if (PyErr_ExceptionMatches(PyExc_AttributeError)) error(PyExc_TypeError, "object must be an integer or have a fileno method");
            return -1;
        }
        number = PyObject_CallNoArgs(method); Py_DECREF(method); if (!number) return -1;
    }
    if (!PyLong_Check(number)) { Py_DECREF(number); return error(PyExc_TypeError, "fileno must return an integer"); }
    long fd = PyLong_AsLong(number); Py_DECREF(number);
    if (fd == -1 && PyErr_Occurred()) return -1;
    if (fd > INT_MAX || fd < INT_MIN) return error(PyExc_OverflowError, "file descriptor does not fit a C int");
    if (fd < 0) return error(PyExc_ValueError, "file descriptor cannot be negative");
    return (int)fd;
}
int _PyObject_LookupAttr(PyObject *o, PyObject *name, PyObject **result) {
    *result = PyObject_GetAttr(o, name);
    if (*result) return 1;
    if (PyErr_ExceptionMatches(PyExc_AttributeError)) { PyErr_Clear(); return 0; }
    return -1;
}
int PyObject_HasAttr(PyObject *o, PyObject *name) {
    PyObject *result = PyObject_GetAttr(o, name);
    if (!result) { PyErr_Clear(); return 0; }
    Py_DECREF(result); return 1;
}
int PyObject_HasAttrString(PyObject *o, const char *name) {
    PyObject *result = PyObject_GetAttrString(o, name);
    if (!result) { PyErr_Clear(); return 0; }
    Py_DECREF(result); return 1;
}
int PySequence_Check(PyObject *o) {
    return o && (PyList_Check(o) || PyTuple_Check(o) || PyUnicode_Check(o) || PyBytes_Check(o) ||
        (!PyDict_Check(o) && Py_TYPE(o)->tp_as_sequence && Py_TYPE(o)->tp_as_sequence->sq_item));
}
int PyMapping_Check(PyObject *o) {
    return o && (PyDict_Check(o) || PyList_Check(o) || PyTuple_Check(o) || PyUnicode_Check(o) || PyBytes_Check(o) ||
        (Py_TYPE(o)->tp_as_mapping && Py_TYPE(o)->tp_as_mapping->mp_subscript));
}
Py_ssize_t PySequence_Size(PyObject *o) {
    if (o && (PyList_Check(o) || PyTuple_Check(o) || PyUnicode_Check(o) || PyBytes_Check(o))) return PyObject_Size(o);
    if (o && Py_TYPE(o)->tp_as_sequence && Py_TYPE(o)->tp_as_sequence->sq_length)
        return pyib_capi_checked_length(o, Py_TYPE(o)->tp_as_sequence->sq_length);
    return error(PyExc_TypeError, "object has no sequence length");
}
Py_ssize_t PyMapping_Size(PyObject *o) {
    if (o && (PyDict_Check(o) || PyList_Check(o) || PyTuple_Check(o) || PyUnicode_Check(o) || PyBytes_Check(o))) return PyObject_Size(o);
    if (o && Py_TYPE(o)->tp_as_mapping && Py_TYPE(o)->tp_as_mapping->mp_length)
        return pyib_capi_checked_length(o, Py_TYPE(o)->tp_as_mapping->mp_length);
    return error(PyExc_TypeError, "object has no mapping length");
}
/* Negative sequence indices are adjusted only when a length slot is present. */
static int sequence_index(PyObject *o, Py_ssize_t *i) {
    if (*i >= 0) return 0;
    if (PyList_Check(o) || PyTuple_Check(o) || PyUnicode_Check(o) || PyBytes_Check(o) ||
        (Py_TYPE(o)->tp_as_sequence && Py_TYPE(o)->tp_as_sequence->sq_length)) {
        Py_ssize_t n = PySequence_Size(o); if (n < 0) return -1;
        *i += n;
    }
    return 0;
}
PyObject *PySequence_GetItem(PyObject *o, Py_ssize_t i) {
    if (!o) { error(PyExc_SystemError, "NULL sequence"); return NULL; }
    if (sequence_index(o, &i)) return NULL;
    if (PyList_Check(o) || PyTuple_Check(o)) {
        PyObject *item = PyList_Check(o) ? PyList_GetItem(o, i) : PyTuple_GetItem(o, i);
        return Py_XNewRef(item);
    }
    if (PyUnicode_Check(o) || PyBytes_Check(o)) {
        Py_ssize_t n = PyObject_Size(o);
        if (i < 0 || i >= n) { error(PyExc_IndexError, "string index out of range"); return NULL; }
        if (PyBytes_Check(o)) return PyLong_FromLong((unsigned char)PyBytes_AsString(o)[i]);
        return PyUnicode_FromOrdinal((int)PyUnicode_READ_CHAR(o, i));
    }
    if (Py_TYPE(o)->tp_as_sequence && Py_TYPE(o)->tp_as_sequence->sq_item)
        return pyib_capi_checked_result(Py_TYPE(o)->tp_as_sequence->sq_item(o, i));
    error(PyExc_TypeError, "object does not support sequence indexing"); return NULL;
}
int PySequence_SetItem(PyObject *o, Py_ssize_t i, PyObject *value) {
    if (!o) return error(PyExc_SystemError, "NULL sequence");
    if (sequence_index(o, &i)) return -1;
    if (PyList_Check(o)) {
        if (!value) return pyib_capi_list_delitem(o, i);
        return PyList_SetItem(o, i, Py_NewRef(value));
    }
    if (Py_TYPE(o)->tp_as_sequence && Py_TYPE(o)->tp_as_sequence->sq_ass_item)
        return checked_status(Py_TYPE(o)->tp_as_sequence->sq_ass_item(o, i, value));
    return error(PyExc_TypeError, "object does not support sequence assignment");
}
int PySequence_DelItem(PyObject *o, Py_ssize_t i) { return PySequence_SetItem(o, i, NULL); }
PyObject *PyObject_GetItem(PyObject *o, PyObject *key) {
    if (!o || !key) { error(PyExc_SystemError, "NULL subscript operand"); return NULL; }
    if (PyDict_Check(o)) {
        PyObject *item = PyDict_GetItemWithError(o, key);
        if (!item && !PyErr_Occurred()) error(PyExc_KeyError, "dictionary key not found");
        return Py_XNewRef(item);
    }
    if (Py_TYPE(o)->tp_as_mapping && Py_TYPE(o)->tp_as_mapping->mp_subscript)
        return pyib_capi_checked_result(Py_TYPE(o)->tp_as_mapping->mp_subscript(o, key));
    if (PySequence_Check(o)) {
        if (PySlice_Check(key)) return pyib_capi_sequence_slice(o, key);
        Py_ssize_t i = PyNumber_AsSsize_t(key, PyExc_IndexError);
        return i == -1 && PyErr_Occurred() ? NULL : PySequence_GetItem(o, i);
    }
    error(PyExc_TypeError, "object is not subscriptable"); return NULL;
}
int PyObject_SetItem(PyObject *o, PyObject *key, PyObject *value) {
    if (!o || !key) return error(PyExc_SystemError, "NULL subscript operand");
    if (PyDict_Check(o)) return value ? PyDict_SetItem(o, key, value) : PyDict_DelItem(o, key);
    if (Py_TYPE(o)->tp_as_mapping && Py_TYPE(o)->tp_as_mapping->mp_ass_subscript)
        return checked_status(Py_TYPE(o)->tp_as_mapping->mp_ass_subscript(o, key, value));
    if (PySequence_Check(o)) {
        if (PySlice_Check(key) && PyList_Check(o)) {
            Py_ssize_t start, stop, step;
            if (PySlice_Unpack(key, &start, &stop, &step)) return -1;
            return pyib_capi_list_setslice(o, start, stop, step, -1, value);
        }
        Py_ssize_t i = PyNumber_AsSsize_t(key, PyExc_IndexError);
        return i == -1 && PyErr_Occurred() ? -1 : PySequence_SetItem(o, i, value);
    }
    return error(PyExc_TypeError, "object does not support item assignment");
}
int PyObject_DelItem(PyObject *o, PyObject *key) { return PyObject_SetItem(o, key, NULL); }
PyObject *PyMapping_GetItemString(PyObject *o, const char *text) {
    PyObject *key = PyUnicode_FromString(text); if (!key) return NULL;
    PyObject *result = PyObject_GetItem(o, key); Py_DECREF(key); return result;
}
int PyMapping_SetItemString(PyObject *o, const char *text, PyObject *value) {
    PyObject *key = PyUnicode_FromString(text); if (!key) return -1;
    int result = PyObject_SetItem(o, key, value); Py_DECREF(key); return result;
}
typedef struct { PyObject_HEAD PyObject *sequence; Py_ssize_t index, dict_size; } SequenceIterator;
static void iterator_destroy(PyObject *o) { Py_XDECREF(((SequenceIterator *)o)->sequence); free(o); }
PyObject *PyObject_SelfIter(PyObject *o) { return Py_NewRef(o); }
static PyObject *iterator_next(PyObject *o) {
    SequenceIterator *it = (SequenceIterator *)o;
    if (!it->sequence) return NULL;
    PyObject *item;
    if (PyDict_Check(it->sequence)) {
        if (PyDict_Size(it->sequence) != it->dict_size) {
            it->dict_size = -1;
            error(PyExc_RuntimeError, "dictionary changed size during iteration"); return NULL;
        }
        if (PyDict_Next(it->sequence, &it->index, &item, NULL)) return Py_NewRef(item);
    } else {
        item = PySequence_GetItem(it->sequence, it->index);
        if (item) {
            if (it->index == PY_SSIZE_T_MAX) { Py_DECREF(item); error(PyExc_OverflowError, "sequence iterator index overflow"); return NULL; }
            it->index++; return item;
        }
        if (PyErr_Occurred() && !PyErr_ExceptionMatches(PyExc_IndexError) && !PyErr_ExceptionMatches(PyExc_StopIteration)) return NULL;
        PyErr_Clear();
    }
    Py_CLEAR(it->sequence); return NULL;
}
static PyTypeObject iterator_type = {
    .ob_refcnt = PY_SSIZE_T_MAX, .ob_type = &PyType_Type, .tp_name = "iterator",
    .tp_basicsize = sizeof(SequenceIterator), .tp_flags = Py_TPFLAGS_READY,
    .tp_base = &PyBaseObject_Type, .tp_dealloc = iterator_destroy,
    .tp_iter = PyObject_SelfIter, .tp_iternext = iterator_next
};
static PyObject *iterator_new(PyObject *sequence) {
    SequenceIterator *it = calloc(1, sizeof(*it)); if (!it) return PyErr_NoMemory();
    it->ob_refcnt = 1; it->ob_type = &iterator_type; it->sequence = Py_NewRef(sequence);
    if (PyDict_Check(sequence)) it->dict_size = PyDict_Size(sequence);
    return (PyObject *)it;
}
PyObject *PySeqIter_New(PyObject *sequence) {
    if (!PySequence_Check(sequence)) { error(PyExc_SystemError, "sequence iterator requires a sequence"); return NULL; }
    return iterator_new(sequence);
}
int PyIter_Check(PyObject *o) { return o && Py_TYPE(o)->tp_iternext != NULL; }
PyObject *PyObject_GetIter(PyObject *o) {
    if (!o) { error(PyExc_SystemError, "NULL iterable"); return NULL; }
    if (Py_TYPE(o)->tp_iter) {
        PyObject *it = pyib_capi_checked_result(Py_TYPE(o)->tp_iter(o));
        if (it && !PyIter_Check(it)) { Py_DECREF(it); error(PyExc_TypeError, "iter callback returned a non-iterator"); return NULL; }
        return it;
    }
    if (PyDict_Check(o)) return iterator_new(o);
    if (PySequence_Check(o)) return PySeqIter_New(o);
    error(PyExc_TypeError, "object is not iterable"); return NULL;
}
PyObject *PyIter_Next(PyObject *o) {
    if (!PyIter_Check(o)) { error(PyExc_TypeError, "object is not an iterator"); return NULL; }
    PyObject *item = Py_TYPE(o)->tp_iternext(o);
    if (item) return pyib_capi_checked_result(item);
    if (PyErr_ExceptionMatches(PyExc_StopIteration)) PyErr_Clear();
    return NULL;
}
/* Consume an owned iterator without calling its tp_iter a second time. */
static PyObject *list_from_iterator(PyObject *it) {
    PyObject *list = PyList_New(0); if (!list) { Py_DECREF(it); return NULL; }
    PyObject *item;
    while ((item = PyIter_Next(it))) {
        int result = PyList_Append(list, item); Py_DECREF(item);
        if (result) break;
    }
    Py_DECREF(it);
    if (PyErr_Occurred()) { Py_DECREF(list); return NULL; }
    return list;
}
PyObject *PySequence_List(PyObject *o) {
    PyObject *it = PyObject_GetIter(o); return it ? list_from_iterator(it) : NULL;
}
PyObject *PySequence_Tuple(PyObject *o) {
    if (o && Py_IS_TYPE(o, &PyTuple_Type)) return Py_NewRef(o);
    PyObject *list = PySequence_List(o); if (!list) return NULL;
    Py_ssize_t n = PyList_Size(list); PyObject *tuple = PyTuple_New(n);
    if (tuple) for (Py_ssize_t i = 0; i < n; i++) PyTuple_SET_ITEM(tuple, i, Py_NewRef(PyList_GET_ITEM(list, i)));
    Py_DECREF(list); return tuple;
}
PyObject *PySequence_Fast(PyObject *o, const char *message) {
    if (o && (Py_IS_TYPE(o, &PyList_Type) || Py_IS_TYPE(o, &PyTuple_Type))) return Py_NewRef(o);
    PyObject *it = PyObject_GetIter(o);
    if (!it) { if (PyErr_ExceptionMatches(PyExc_TypeError)) PyErr_SetString(PyExc_TypeError, message); return NULL; }
    /* CPython first obtains an iterator here, then PySequence_List obtains
     * its iterator again. Preserve observable tp_iter callbacks. */
    PyObject *list = PySequence_List(it); Py_DECREF(it); return list;
}
int PySequence_Contains(PyObject *o, PyObject *value) {
    if (!o || !value) return error(PyExc_SystemError, "NULL containment operand");
    if (PyDict_Check(o)) return PyDict_Contains(o, value);
    if (Py_TYPE(o)->tp_as_sequence && Py_TYPE(o)->tp_as_sequence->sq_contains) {
        int result = Py_TYPE(o)->tp_as_sequence->sq_contains(o, value);
        return checked_status(result) ? -1 : result != 0;
    }
    if (PyUnicode_Check(o) || PyBytes_Check(o)) {
        Py_ssize_t n, m; const char *haystack, *needle;
        if (PyUnicode_Check(o)) {
            if (!PyUnicode_Check(value)) return error(PyExc_TypeError, "string containment requires a string");
            n = PyUnicode_GET_LENGTH(o); m = PyUnicode_GET_LENGTH(value);
            for (Py_ssize_t i = 0; i <= n - m; i++) {
                Py_ssize_t j = 0;
                while (j < m && PyUnicode_READ_CHAR(o, i + j) == PyUnicode_READ_CHAR(value, j)) j++;
                if (j == m) return 1;
            }
            return 0;
        } else if (PyIndex_Check(value)) {
            Py_ssize_t byte = PyNumber_AsSsize_t(value, PyExc_OverflowError);
            if (byte == -1 && PyErr_Occurred()) return -1;
            if (byte < 0 || byte > 255) return error(PyExc_ValueError, "byte must be in range(0, 256)");
            return memchr(PyBytes_AsString(o), (unsigned char)byte, (size_t)PyBytes_Size(o)) != NULL;
        } else {
            if (!PyBytes_Check(value)) return error(PyExc_TypeError, "bytes containment requires an integer or bytes");
            haystack = PyBytes_AsString(o); n = PyBytes_Size(o); needle = PyBytes_AsString(value); m = PyBytes_Size(value);
        }
        if (!haystack || !needle) return -1;
        for (Py_ssize_t i = 0; i <= n - m; i++) if (!memcmp(haystack + i, needle, (size_t)m)) return 1;
        return 0;
    }
    PyObject *it = PyObject_GetIter(o); if (!it) return -1;
    PyObject *item; int result = 0;
    while ((item = PyIter_Next(it))) {
        result = PyObject_RichCompareBool(item, value, Py_EQ); Py_DECREF(item);
        if (result) break;
    }
    Py_DECREF(it); return PyErr_Occurred() ? -1 : result;
}
