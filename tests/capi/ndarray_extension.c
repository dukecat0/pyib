/* Shared unchanged source: real NumPy headers for CPython, pyib source API for pyib. */
#include <Python.h>
#include <numpy/arrayobject.h>
static PyObject *inspect(PyObject *self, PyObject *object) {
    (void)self;
    if (!PyArray_Check(object)) { PyErr_SetString(PyExc_TypeError, "expected array"); return NULL; }
    return Py_BuildValue("(iniO)", PyArray_TYPE((PyArrayObject *)object),
        (Py_ssize_t)PyArray_SIZE((PyArrayObject *)object), PyArray_IS_C_CONTIGUOUS((PyArrayObject *)object), object);
}
static PyObject *mutate(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    static char *names[] = {(char *)"array", (char *)"factor", NULL};
    PyObject *object; double factor;
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "O!d", names, &PyArray_Type, &object, &factor)) return NULL;
    PyArrayObject *array = (PyArrayObject *)object;
    if (PyArray_TYPE(array) != NPY_DOUBLE || !PyArray_IS_C_CONTIGUOUS(array)) {
        PyErr_SetString(PyExc_TypeError, "expected C-contiguous float64 array"); return NULL;
    }
    double *data = PyArray_DATA(array);
    for (Py_ssize_t i = 0; i < PyArray_SIZE(array); i++) data[i] *= factor;
    return Py_NewRef(object);
}
static PyObject *metadata(PyObject *self, PyObject *object) {
    (void)self;
    if (!PyArray_Check(object)) { PyErr_SetString(PyExc_TypeError, "expected array"); return NULL; }
    PyArrayObject *array = (PyArrayObject *)object;
    int rank = PyArray_NDIM(array);
    PyObject *shape = PyTuple_New(rank), *strides = PyTuple_New(rank);
    if (!shape || !strides) { Py_XDECREF(shape); Py_XDECREF(strides); return NULL; }
    npy_intp *dims = PyArray_DIMS(array), *steps = PyArray_STRIDES(array);
    for (int axis = 0; axis < rank; axis++) {
        /* Both bulk and single-axis forms describe the owned C buffer. */
        if (dims[axis] != PyArray_DIM(array, axis) || dims[axis] != PyArray_SHAPE(array)[axis] ||
            steps[axis] != PyArray_STRIDE(array, axis)) {
            Py_DECREF(shape); Py_DECREF(strides); PyErr_SetString(PyExc_SystemError, "inconsistent metadata"); return NULL;
        }
        PyObject *dim = PyLong_FromSsize_t(dims[axis]), *step = PyLong_FromSsize_t(steps[axis]);
        if (!dim || !step) { Py_XDECREF(dim); Py_XDECREF(step); Py_DECREF(shape); Py_DECREF(strides); return NULL; }
        PyTuple_SetItem(shape, axis, dim); PyTuple_SetItem(strides, axis, step);
    }
    PyObject *result = Py_BuildValue("(iOOnn)", rank, shape, strides,
        (Py_ssize_t)PyArray_ITEMSIZE(array), (Py_ssize_t)PyArray_NBYTES(array));
    Py_DECREF(shape); Py_DECREF(strides); return result;
}
static PyObject *bump_int32(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    static char *names[] = {(char *)"array", NULL}; PyObject *object;
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "O!", names, &PyArray_Type, &object)) return NULL;
    PyArrayObject *array = (PyArrayObject *)object;
    if (PyArray_TYPE(array) != NPY_INT) { PyErr_SetString(PyExc_TypeError, "expected int32 array"); return NULL; }
    int *data = PyArray_DATA(array);
    for (Py_ssize_t i = 0; i < PyArray_SIZE(array); i++) if (data[i] == INT_MAX) {
        PyErr_SetString(PyExc_OverflowError, "increment would overflow int32"); return NULL;
    }
    for (Py_ssize_t i = 0; i < PyArray_SIZE(array); i++) data[i]++;
    return Py_NewRef(object);
}
static PyObject *rotate_complex(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    static char *names[] = {(char *)"array", NULL}; PyObject *object;
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "O!", names, &PyArray_Type, &object)) return NULL;
    PyArrayObject *array = (PyArrayObject *)object;
    if (PyArray_TYPE(array) != NPY_CDOUBLE) { PyErr_SetString(PyExc_TypeError, "expected complex128 array"); return NULL; }
    double *data = PyArray_DATA(array);
    for (Py_ssize_t i = 0; i < PyArray_SIZE(array); i++) {
        double real = data[2 * i], imaginary = data[2 * i + 1];
        data[2 * i] = -imaginary; data[2 * i + 1] = real;
    }
    return Py_NewRef(object);
}
static PyMethodDef methods[] = {
    {"inspect", inspect, METH_O, NULL},
    {"metadata", metadata, METH_O, NULL},
    {"mutate", (PyCFunction)(void (*)(void))mutate, METH_VARARGS | METH_KEYWORDS, NULL},
    {"bump_int32", (PyCFunction)(void (*)(void))bump_int32, METH_VARARGS | METH_KEYWORDS, NULL},
    {"rotate_complex", (PyCFunction)(void (*)(void))rotate_complex, METH_VARARGS | METH_KEYWORDS, NULL},
    {NULL, NULL, 0, NULL}
};
static PyModuleDef definition = {PyModuleDef_HEAD_INIT, "ndarray_demo", NULL, 0, methods, NULL, NULL, NULL, NULL};
PyMODINIT_FUNC PyInit_ndarray_demo(void) {
    if (PyArray_ImportNumPyAPI() < 0) return NULL;
    return PyModule_Create(&definition);
}
