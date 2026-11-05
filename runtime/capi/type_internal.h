#ifndef PYIB_CAPI_TYPE_INTERNAL_H
#define PYIB_CAPI_TYPE_INTERNAL_H
#include "Python.h"
int pyib_capi_valid_method(const PyMethodDef *);
PyObject *pyib_capi_checked_result(PyObject *);
PyObject *pyib_capi_type_call(PyTypeObject *, PyObject *, PyObject *);
void pyib_capi_type_destroy(PyObject *);
void pyib_capi_clear_warnings(void);
int pyib_capi_clear_context(void);
Py_ssize_t pyib_capi_checked_length(PyObject *, lenfunc);
int pyib_capi_list_delitem(PyObject *, Py_ssize_t);
int pyib_capi_dict_merge(PyObject *, PyObject *, int);
typedef struct {
    PyObject_HEAD
    PyObject *args, *traceback, *context, *cause;
    int suppress_context;
} PyibException;
PyObject *pyib_capi_exception_new(PyTypeObject *, PyObject *, PyObject *);
void pyib_capi_exception_destroy(PyObject *);
extern PyGetSetDef pyib_capi_exception_properties[];
int pyib_capi_list_setslice(PyObject *, Py_ssize_t, Py_ssize_t, Py_ssize_t, Py_ssize_t, PyObject *);
PyObject *pyib_capi_sequence_slice(PyObject *, PyObject *);
PyObject *pyib_capi_fast_call(PyCFunction, PyObject *, PyObject *, PyObject *, int);
Py_hash_t pyib_capi_unicode_hash(PyObject *);
PyObject *pyib_capi_integer_text(PyObject *);
PyObject *pyib_capi_unicode_format(const char *, va_list, int);
#endif
