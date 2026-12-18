#include "pyib_rt.h"
#include "capi/pyib_capi.h"
#include "capi/pyib_ndarray.h"
#include <limits.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#define MAX_DEPTH 64
static PyObject *from_array(double value, int numpy) {
    int32_t dtype = pyib_array_dtype(value), rank = pyib_array_ndim(value);
    const char *format = dtype == PYIB_DTYPE_F64 ? "d" : dtype == PYIB_DTYPE_I64 ?
        (sizeof(long) == 8 ? "l" : "q") : dtype == PYIB_DTYPE_BOOL ? "?" : dtype == PYIB_DTYPE_F16 ? "e" : dtype == PYIB_DTYPE_F32 ? "f" : "b";
    Py_ssize_t shape[PyBUF_MAX_NDIM];
    for (int i = 0; i < rank; i++) {
        double extent = pyib_array_shape_at(value, i);
        if (extent >= (double)PY_SSIZE_T_MAX) { PyErr_SetString(PyExc_OverflowError, "array dimension is too large"); return NULL; }
        shape[i] = (Py_ssize_t)extent;
    }
    double size = pyib_array_size(value), item = pyib_array_itemsize(value);
    if (size * item >= (double)PY_SSIZE_T_MAX) { PyErr_SetString(PyExc_OverflowError, "array buffer is too large"); return NULL; }
    Py_ssize_t bytes = (Py_ssize_t)(size * item);
    void *data = malloc(bytes ? (size_t)bytes : 1); if (!data) return PyErr_NoMemory();
    pyib_array_copy_to_buffer(value, data, (size_t)bytes);
    Py_buffer view = {0}; view.buf = data; view.len = bytes; view.itemsize = (Py_ssize_t)item;
    view.ndim = rank; view.shape = shape; view.format = (char *)format; view.readonly = pyib_array_is_scalar(value);
    PyObject *result = PyibCAPI_MemoryViewFromCopy(&view); free(data);
    if (numpy && result) {
        PyObject *array = PyibArray_FromBuffer(result); Py_DECREF(result); return array;
    }
    return result;
}
static int memoryview_to_value(PyObject *object, double *value, int32_t *tag) {
    Py_buffer view;
    if (PyObject_GetBuffer(object, &view, PyBUF_FULL_RO)) return -1;
    int status = -1, dtype = -1, widen_int32 = 0, complex_pairs = 0;
    const char *format = view.format ? view.format : "B";
    if (format[0] == '@') format++;
    if (!strcmp(format, "d") || !strcmp(format, "=d")) dtype = PYIB_DTYPE_F64;
    else if (!strcmp(format, "q") || !strcmp(format, "=q") || (sizeof(long) == 8 && !strcmp(format, "l"))) dtype = PYIB_DTYPE_I64;
    else if (!strcmp(format, "?") || !strcmp(format, "=?")) dtype = PYIB_DTYPE_BOOL;
    else if (!strcmp(format, "e") || !strcmp(format, "=e")) dtype = PYIB_DTYPE_F16;
    else if (!strcmp(format, "f") || !strcmp(format, "=f")) dtype = PYIB_DTYPE_F32;
    else if (!strcmp(format, "b") || !strcmp(format, "=b")) dtype = PYIB_DTYPE_I8;
    else if (!strcmp(format, "i") || !strcmp(format, "=i")) { dtype = PYIB_DTYPE_I64; widen_int32 = 1; }
    else if (!strcmp(format, "Zd") || !strcmp(format, "=Zd")) { dtype = PYIB_DTYPE_F64; complex_pairs = 1; }
    if ((!strcmp(format, "B") || !strcmp(format, "=B")) && view.itemsize == 1 && view.ndim == 1) {
        if (view.len > INT32_MAX) { PyErr_SetString(PyExc_OverflowError, "memoryview exceeds native bytes length limit"); goto done; }
        char *data = malloc(view.len ? (size_t)view.len : 1); if (!data) { PyErr_NoMemory(); goto done; }
        if (PyBuffer_ToContiguous(data, &view, view.len, 'C')) { free(data); goto done; }
        double out = pyib_list_new_reserved((int32_t)view.len);
        for (Py_ssize_t i = 0; i < view.len; i++) pyib_list_append(out, (unsigned char)data[i], PYIB_TAG_INT);
        free(data); *value = out; *tag = PYIB_TAG_BYTES; status = 0; goto done;
    }
    int expected = complex_pairs ? 16 : widen_int32 ? 4 : dtype == PYIB_DTYPE_F64 || dtype == PYIB_DTYPE_I64 ? 8 : dtype == PYIB_DTYPE_F16 ? 2 : dtype == PYIB_DTYPE_F32 ? 4 : 1;
    if (dtype < 0 || view.itemsize != expected) { PyErr_SetString(PyExc_NotImplementedError, "memoryview format has no native array dtype"); goto done; }
    if (complex_pairs && view.ndim >= PYIB_ARRAY_MAX_NDIM) {
        PyErr_SetString(PyExc_OverflowError, "complex pair output exceeds native array dimension limit"); goto done;
    }
    int64_t shape[PYIB_ARRAY_MAX_NDIM], capacity = widen_int32 ? 8 : expected;
    for (int i = 0; i < view.ndim; i++) {
        shape[i] = view.shape ? view.shape[i] : view.len / view.itemsize;
        int64_t extent = shape[i] ? shape[i] : 1;
        if (capacity > INT64_MAX / extent) { PyErr_SetString(PyExc_OverflowError, "memoryview shape exceeds native array capacity"); goto done; }
        capacity *= extent;
    }
    int rank = view.ndim;
    if (complex_pairs) shape[rank++] = 2;
    double out = pyib_array_new_shape(dtype, rank, shape);
    if (widen_int32) {
        char *data = malloc(view.len ? (size_t)view.len : 1);
        if (!data) { pyib_array_release(out); PyErr_NoMemory(); goto done; }
        if (PyBuffer_ToContiguous(data, &view, view.len, 'C')) { free(data); pyib_array_release(out); goto done; }
        int64_t *destination = pyib_array_data[pyib_id_index_of(out)];
        for (Py_ssize_t i = 0; i < view.len / 4; i++) {
            int32_t item; memcpy(&item, data + i * 4, 4); destination[i] = item;
        }
        free(data);
    } else if (PyBuffer_ToContiguous(pyib_array_data[pyib_id_index_of(out)], &view, view.len, 'C')) { pyib_array_release(out); goto done; }
    *value = out; *tag = PYIB_TAG_ARRAY; status = 0;
done:
    PyBuffer_Release(&view); return status;
}
static PyObject *from_value(double value, int32_t tag, int depth, int numpy) {
    if (depth > MAX_DEPTH) { PyErr_SetString(PyExc_ValueError, "C API copy exceeds 64 levels (possibly cyclic)"); return NULL; }
    switch (tag) {
    case PYIB_TAG_ARRAY: return from_array(value, numpy);
    case PYIB_TAG_NONE: return Py_NewRef(Py_None);
    case PYIB_TAG_BOOL: return PyBool_FromLong(value != 0);
    case PYIB_TAG_INT:
        if (!isfinite(value) || trunc(value) != value || value < -0x1p63 || value >= 0x1p63) {
            PyErr_SetString(PyExc_OverflowError, "pyib integer does not fit C API int64"); return NULL;
        }
        return PyLong_FromLongLong((long long)value);
    case PYIB_TAG_FLOAT: return PyFloat_FromDouble(value);
    case PYIB_TAG_STRING: return PyUnicode_FromStringAndSize(pyib_str_buffer(value), pyib_str_length(value));
    case PYIB_TAG_BYTES: {
        int32_t row = pyib_list_index(value), n = pyib_list_lengths[row];
        PyObject *out = PyBytes_FromStringAndSize(NULL, n); if (!out) return NULL;
        char *bytes = PyBytes_AsString(out);
        for (int32_t i = 0; i < n; i++) {
            double byte = pyib_list_value_ptrs[row][i];
            if (pyib_list_tag_ptrs[row][i] != PYIB_TAG_INT || byte < 0 || byte > 255 || trunc(byte) != byte) {
                Py_DECREF(out); PyErr_SetString(PyExc_ValueError, "invalid native bytes element"); return NULL;
            }
            bytes[i] = (char)(unsigned char)byte;
        }
        return out;
    }
    case PYIB_TAG_LIST: case PYIB_TAG_TUPLE: {
        int32_t row = pyib_list_index(value), n = pyib_list_lengths[row];
        PyObject *out = tag == PYIB_TAG_LIST ? PyList_New(n) : PyTuple_New(n);
        if (!out) return NULL;
        for (int32_t i = 0; i < n; i++) {
            PyObject *item = from_value(pyib_list_value_ptrs[row][i], pyib_list_tag_ptrs[row][i], depth + 1, numpy);
            if (!item) { Py_DECREF(out); return NULL; }
            int status = tag == PYIB_TAG_LIST ? PyList_SetItem(out, i, item) : PyTuple_SetItem(out, i, item);
            if (status) { Py_DECREF(out); return NULL; }
        }
        return out;
    }
    case PYIB_TAG_DICT: {
        int32_t row = pyib_dict_index(value), n = pyib_dict_lengths[row];
        PyObject *out = PyDict_New(); if (!out) return NULL;
        for (int32_t i = 0; i < n; i++) {
            PyObject *key = from_value(pyib_dict_key_values[row][i], pyib_dict_key_tags[row][i], depth + 1, numpy);
            PyObject *item = key ? from_value(pyib_dict_values[row][i], pyib_dict_value_tags[row][i], depth + 1, numpy) : NULL;
            int status = key && item ? PyDict_SetItem(out, key, item) : -1;
            Py_XDECREF(key); Py_XDECREF(item);
            if (status) { Py_DECREF(out); return NULL; }
        }
        return out;
    }
    default: PyErr_Format(PyExc_NotImplementedError, "pyib tag %d has no C API conversion", tag); return NULL;
    }
}
PyObject *PyibCAPI_FromValue(double value, int32_t tag) { return from_value(value, tag, 0, 0); }
static int to_value(PyObject *o, double *value, int32_t *tag, int depth) {
    if (!o) { PyErr_SetString(PyExc_SystemError, "cannot convert NULL to a pyib value"); return -1; }
    if (depth > MAX_DEPTH) { PyErr_SetString(PyExc_ValueError, "C API copy exceeds 64 levels (possibly cyclic)"); return -1; }
    if (PyObject_CheckBuffer(o) && !PyBytes_Check(o)) return memoryview_to_value(o, value, tag);
    if (o == Py_None) { *value = 0; *tag = PYIB_TAG_NONE; }
    else if (PyBool_Check(o)) { *value = o == Py_True; *tag = PYIB_TAG_BOOL; }
    else if (PyLong_Check(o)) {
        long long n = PyLong_AsLongLong(o); double d = (double)n;
        if (d < -0x1p63 || d >= 0x1p63 || (long long)d != n) {
            PyErr_SetString(PyExc_OverflowError, "C API integer is not exactly representable by pyib"); return -1;
        }
        *value = d; *tag = PYIB_TAG_INT;
    } else if (PyFloat_Check(o)) { *value = PyFloat_AsDouble(o); *tag = PYIB_TAG_FLOAT; }
    else if (PyUnicode_Check(o) || PyBytes_Check(o)) {
        Py_ssize_t n; const char *s;
        if (PyUnicode_Check(o)) s = PyUnicode_AsUTF8AndSize(o, &n);
        else { s = PyBytes_AsString(o); n = PyBytes_Size(o); }
        if (!s) return -1;
        if (n > INT32_MAX) { PyErr_SetString(PyExc_OverflowError, "C API string exceeds pyib length limit"); return -1; }
        if (PyUnicode_Check(o)) { *value = pyib_str_new(s, (int32_t)n); *tag = PYIB_TAG_STRING; }
        else {
            *value = pyib_list_new_reserved((int32_t)n); *tag = PYIB_TAG_BYTES;
            for (Py_ssize_t i = 0; i < n; i++) pyib_list_append(*value, (unsigned char)s[i], PYIB_TAG_INT);
        }
    } else if (PyList_Check(o) || PyTuple_Check(o)) {
        Py_ssize_t n = PyObject_Size(o);
        if (n > INT32_MAX) { PyErr_SetString(PyExc_OverflowError, "C API sequence exceeds pyib length limit"); return -1; }
        double out = pyib_list_new_reserved((int32_t)n);
        for (Py_ssize_t i = 0; i < n; i++) {
            PyObject *item = PyList_Check(o) ? PyList_GetItem(o, i) : PyTuple_GetItem(o, i);
            double v; int32_t t;
            if (to_value(item, &v, &t, depth + 1)) { pyib_list_release(out); return -1; }
            pyib_list_append(out, v, t);
        }
        *tag = PyList_Check(o) ? PYIB_TAG_LIST : PYIB_TAG_TUPLE;
        *value = *tag == PYIB_TAG_TUPLE ? pyib_tuple_finish(out) : out;
    } else if (PyDict_Check(o)) {
        double out = pyib_dict_new(); Py_ssize_t pos = 0; PyObject *key, *item;
        while (PyDict_Next(o, &pos, &key, &item)) {
            double k, v; int32_t kt, vt;
            if (to_value(key, &k, &kt, depth + 1) || to_value(item, &v, &vt, depth + 1)) { pyib_dict_release(out); return -1; }
            pyib_dict_store(out, k, kt, v, vt);
        }
        *value = out; *tag = PYIB_TAG_DICT;
    } else { PyErr_Format(PyExc_NotImplementedError, "C API type '%s' has no pyib conversion", Py_TYPE(o)->tp_name); return -1; }
    return PyErr_Occurred() ? -1 : 0;
}
int PyibCAPI_ToValue(PyObject *o, double *value, int32_t *tag) { return to_value(o, value, tag, 0); }
double pyib_capi_call(double module, int32_t module_tag, double name, int32_t name_tag,
                     double arguments, int32_t arguments_tag, int32_t *out_tag) {
    return pyib_capi_call_keywords(module, module_tag, name, name_tag, arguments,
                                   arguments_tag, 0, PYIB_TAG_NONE, out_tag);
}
static int apply_array_dtypes(PyObject *args, PyObject *kwargs, PyObject *dtypes) {
    Py_ssize_t position = 0; PyObject *key, *dtype;
    while (PyDict_Next(dtypes, &position, &key, &dtype)) {
        if (!PyUnicode_Check(dtype)) { PyErr_SetString(PyExc_TypeError, "array dtype must be a string"); return -1; }
        Py_ssize_t length; const char *name = PyUnicode_AsUTF8AndSize(dtype, &length);
        int requested_type;
        if (length == 5 && !memcmp(name, "int32", 5)) requested_type = 5;
        else if (length == 16 && !memcmp(name, "complex128_pairs", 16)) requested_type = 15;
        else {
            PyErr_SetString(PyExc_NotImplementedError, "unsupported array dtype override"); return -1;
        }
        int positional = PyLong_Check(key) && !PyBool_Check(key);
        Py_ssize_t index = -1; PyObject *old = NULL;
        if (positional) {
            index = PyLong_AsSsize_t(key); if (PyErr_Occurred()) return -1;
            old = PyTuple_GetItem(args, index);
        } else if (PyUnicode_Check(key)) {
            old = kwargs ? PyDict_GetItemWithError(kwargs, key) : NULL;
            if (!old && !PyErr_Occurred()) PyErr_SetString(PyExc_KeyError, "array dtype refers to a missing keyword");
        } else { PyErr_SetString(PyExc_TypeError, "array dtype key must be a positional index or keyword name"); return -1; }
        if (!old) return -1;
        if (!Py_IS_TYPE(old, &PyibArray_Type)) {
            PyErr_SetString(PyExc_TypeError, "array dtype override requires an array argument"); return -1;
        }
        PyObject *converted = PyibArray_FromBufferType(old, requested_type); if (!converted) return -1;
        if (positional) {
            if (PyTuple_SetItem(args, index, converted)) return -1;
        } else {
            int status = PyDict_SetItem(kwargs, key, converted); Py_DECREF(converted);
            if (status) return -1;
        }
    }
    return 0;
}
static double call_boundary(double module, int32_t module_tag, double name, int32_t name_tag,
                              double arguments, int32_t arguments_tag, double keywords,
                              int32_t keywords_tag, double array_dtypes, int32_t dtypes_tag,
                              int32_t *out_tag, int numpy) {
    if (module_tag != PYIB_TAG_STRING || name_tag != PYIB_TAG_STRING) {
        PyErr_SetString(PyExc_TypeError, "C API module and method names must be strings"); goto error;
    }
    /* Method and module names are C strings; embedded NUL must not truncate. */
    const char *m = pyib_str_buffer(module), *s = pyib_str_buffer(name);
    if (memchr(m, 0, (size_t)pyib_str_length(module)) || memchr(s, 0, (size_t)pyib_str_length(name))) {
        PyErr_SetString(PyExc_ValueError, "C API module and method names cannot contain NUL"); goto error;
    }
    PyObject *mod = PyImport_ImportModule(m); if (!mod) goto error;
    PyObject *method = PyObject_GetAttrString(mod, s); Py_DECREF(mod); if (!method) goto error;
    PyObject *args = NULL;
    if (arguments_tag != PYIB_TAG_TUPLE) PyErr_SetString(PyExc_TypeError, "pyib_capi.call arguments must be a tuple");
    else args = from_value(arguments, arguments_tag, 0, numpy);
    PyObject *kwargs = NULL;
    if (args && keywords_tag != PYIB_TAG_NONE) {
        if (keywords_tag != PYIB_TAG_DICT) PyErr_SetString(PyExc_TypeError, "pyib_capi.call keywords must be a dictionary or None");
        else kwargs = from_value(keywords, keywords_tag, 0, numpy);
    }
    if (args && !PyErr_Occurred() && dtypes_tag != PYIB_TAG_NONE) {
        if (dtypes_tag != PYIB_TAG_DICT) PyErr_SetString(PyExc_TypeError, "array dtypes must be a dictionary or None");
        else {
            PyObject *dtypes = PyibCAPI_FromValue(array_dtypes, dtypes_tag);
            if (dtypes) { (void)apply_array_dtypes(args, kwargs, dtypes); Py_DECREF(dtypes); }
        }
    }
    PyObject *result = args && !PyErr_Occurred() ? PyObject_Call(method, args, kwargs) : NULL;
    if (result && numpy) {
        PyObject *outputs = PyTuple_Pack(3, result, args, kwargs ? kwargs : Py_None);
        Py_DECREF(result); result = outputs;
    }
    Py_XDECREF(args); Py_XDECREF(kwargs); Py_DECREF(method); if (!result) goto error;
    double value = 0; int status = PyibCAPI_ToValue(result, &value, out_tag); Py_DECREF(result);
    if (status) goto error;
    return value;
error:
    fputs("pyib C extension: ", stderr); PyErr_Print(); exit(1);
}
double pyib_capi_call_keywords(double module, int32_t module_tag, double name, int32_t name_tag,
                              double arguments, int32_t arguments_tag, double keywords,
                              int32_t keywords_tag, int32_t *out_tag) {
    return call_boundary(module, module_tag, name, name_tag, arguments, arguments_tag,
                         keywords, keywords_tag, 0, PYIB_TAG_NONE, out_tag, 0);
}
double pyib_capi_call_numpy(double module, int32_t module_tag, double name, int32_t name_tag,
                           double arguments, int32_t arguments_tag, double keywords,
                           int32_t keywords_tag, int32_t *out_tag) {
    return call_boundary(module, module_tag, name, name_tag, arguments, arguments_tag,
                         keywords, keywords_tag, 0, PYIB_TAG_NONE, out_tag, 1);
}
double pyib_capi_call_numpy_typed(double module, int32_t module_tag, double name, int32_t name_tag,
                                 double arguments, int32_t arguments_tag, double keywords,
                                 int32_t keywords_tag, double array_dtypes, int32_t dtypes_tag,
                                 int32_t *out_tag) {
    return call_boundary(module, module_tag, name, name_tag, arguments, arguments_tag,
                         keywords, keywords_tag, array_dtypes, dtypes_tag, out_tag, 1);
}
