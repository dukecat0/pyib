/* pyib's deliberately small NumPy source API. Unsupported names are absent.
 * Compile extensions against this header and pyib's Python.h together. */
#ifndef PYIB_NUMPY_ARRAYOBJECT_H
#define PYIB_NUMPY_ARRAYOBJECT_H
#include <pyib_ndarray.h>
typedef Py_intptr_t npy_intp;
typedef Py_uintptr_t npy_uintp;
typedef PyibArray PyArrayObject;
#define PyArray_Type PyibArray_Type
#define NPY_API_VERSION 0 /* No upstream capsule ABI/version is advertised. */
#define NPY_DOUBLE 12
#define NPY_INT 5
#if LONG_MAX == INT64_MAX
#define NPY_INT64 7
#else
#define NPY_INT64 9
#endif
#define NPY_CDOUBLE 15
#if defined(__GNUC__) || defined(__clang__)
#define NPY_UNUSED(name) name __attribute__((unused))
#else
#define NPY_UNUSED(name) name
#endif
#define PyArray_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyibArray_Type)
#define PyArray_DATA(o) PyibArray_Data((PyibArray *)(o))
#define PyArray_TYPE(o) PyibArray_TypeNum((PyibArray *)(o))
#define PyArray_SIZE(o) PyibArray_Size((PyibArray *)(o))
#define PyArray_NDIM(o) PyibArray_NDim((PyibArray *)(o))
#define PyArray_DIMS(o) PyibArray_Dims((PyibArray *)(o))
#define PyArray_SHAPE(o) PyArray_DIMS(o)
#define PyArray_STRIDES(o) PyibArray_Strides((PyibArray *)(o))
#define PyArray_DIM(o, i) (PyArray_DIMS(o)[(i)])
#define PyArray_STRIDE(o, i) (PyArray_STRIDES(o)[(i)])
#define PyArray_ITEMSIZE(o) PyibArray_ItemSize((PyibArray *)(o))
#define PyArray_NBYTES(o) PyibArray_NBytes((PyibArray *)(o))
#define PyArray_IS_C_CONTIGUOUS(o) PyibArray_IsCContiguous((PyibArray *)(o))
#define PyArray_ISBYTESWAPPED(o) PyibArray_IsByteSwapped((PyibArray *)(o))
#define PyArray_ImportNumPyAPI() PyibArray_ImportAPI(PYIB_NUMPY_CAPI_VERSION)
#define NPY_BEGIN_THREADS_DEF PyThreadState *_save = NULL
#define NPY_BEGIN_THREADS do { _save = PyEval_SaveThread(); } while (0)
#define NPY_END_THREADS do { if (_save) { PyEval_RestoreThread(_save); _save = NULL; } } while (0)
#endif
