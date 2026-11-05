/* Mapping and iterable dictionary updates preserve already-applied items on
 * error. All callback operands are held across hashing and assignment. */
#include "capi/type_internal.h"

static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
int PyDict_Merge(PyObject *target, PyObject *source, int replace) {
    if (!target || !PyDict_Check(target) || !source) { PyErr_BadInternalCall(); return -1; }
    if (PyDict_Check(source)) return pyib_capi_dict_merge(target, source, replace != 0);
    PyObject *keys = PyObject_CallMethod(source, "keys", NULL); if (!keys) return -1;
    /* PyMapping_Keys materializes non-list results before applying any item. */
    if (!PyList_CheckExact(keys)) {
        PyObject *list = PySequence_List(keys); Py_DECREF(keys); keys = list;
        if (!keys) return -1;
    }
    PyObject *iterator = PyObject_GetIter(keys); Py_DECREF(keys); if (!iterator) return -1;
    PyObject *key;
    int status = -1;
    while ((key = PyIter_Next(iterator))) {
        int present = replace ? 0 : PyDict_Contains(target, key);
        if (present < 0) { Py_DECREF(key); goto done; }
        if (!present) {
            PyObject *value = PyObject_GetItem(source, key);
            if (!value) { Py_DECREF(key); goto done; }
            int failed = PyDict_SetItem(target, key, value); Py_DECREF(value);
            if (failed) { Py_DECREF(key); goto done; }
        }
        Py_DECREF(key);
    }
    if (!PyErr_Occurred()) status = 0;
done:
    Py_DECREF(iterator); return status;
}
int PyDict_Update(PyObject *target, PyObject *source) { return PyDict_Merge(target, source, 1); }
int PyDict_MergeFromSeq2(PyObject *target, PyObject *source, int replace) {
    if (!target || !PyDict_Check(target) || !source) { PyErr_BadInternalCall(); return -1; }
    PyObject *iterator = PyObject_GetIter(source); if (!iterator) return -1;
    PyObject *item;
    Py_ssize_t index = 0; int status = -1;
    while ((item = PyIter_Next(iterator))) {
        PyObject *pair = PySequence_Fast(item, "dictionary update element is not a sequence"); Py_DECREF(item);
        if (!pair) goto done;
        Py_ssize_t size = PySequence_Fast_GET_SIZE(pair);
        if (size != 2) {
            Py_DECREF(pair);
            PyErr_Format(PyExc_ValueError, "dictionary update sequence element #%zd has length %zd; 2 is required", index, size);
            goto done;
        }
        PyObject *key = Py_NewRef(PySequence_Fast_GET_ITEM(pair, 0));
        PyObject *value = Py_NewRef(PySequence_Fast_GET_ITEM(pair, 1)); Py_DECREF(pair);
        int present = replace ? 0 : PyDict_Contains(target, key);
        int failed = present < 0 ? -1 : present ? 0 : PyDict_SetItem(target, key, value);
        Py_DECREF(key); Py_DECREF(value);
        if (failed) goto done;
        if (index == PY_SSIZE_T_MAX) { error(PyExc_OverflowError, "too many dictionary update items"); goto done; }
        index++;
    }
    if (!PyErr_Occurred()) status = 0;
done:
    Py_DECREF(iterator); return status;
}
