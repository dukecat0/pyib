#ifndef PYIB_CAPI_NDARRAY_H
#define PYIB_CAPI_NDARRAY_H
#include "Python.h"
#ifdef __cplusplus
extern "C" {
#endif
/* Source-only array API; neither CPython/NumPy object ABI nor _ARRAY_API. */
#define PYIB_NUMPY_CAPI_VERSION 1
typedef struct PyibArray PyibArray;
extern PyTypeObject PyibArray_Type;
PyObject *PyibArray_FromBuffer(PyObject *);
/* Exact copy, checked signed-int64 to int32 (5), or float64 trailing pairs
 * to complex128 (15). Complex buffers have PEP 3118 format Zd. */
PyObject *PyibArray_FromBufferType(PyObject *, int);
int PyibArray_ImportAPI(int);
void *PyibArray_Data(PyibArray *);
int PyibArray_TypeNum(PyibArray *);
Py_ssize_t PyibArray_Size(PyibArray *);
int PyibArray_NDim(PyibArray *);
/* Borrowed metadata pointers remain valid while the array is alive. Shape and
 * strides describe the owned copy and must not be changed by the caller. */
Py_ssize_t *PyibArray_Dims(PyibArray *);
Py_ssize_t *PyibArray_Strides(PyibArray *);
Py_ssize_t PyibArray_ItemSize(PyibArray *);
Py_ssize_t PyibArray_NBytes(PyibArray *);
int PyibArray_IsCContiguous(PyibArray *);
int PyibArray_IsByteSwapped(PyibArray *);
#ifdef __cplusplus
}
#endif
#endif
