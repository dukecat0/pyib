#ifndef PYIB_CAPI_BRIDGE_H
#define PYIB_CAPI_BRIDGE_H
#include "Python.h"
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
/* Owned deep copies. Supported: None/bool/int/float/UTF-8/bytes/list/tuple/dict,
 * and native arrays via memoryviews (five native dtypes, C-contiguous copies).
 * Mutation and identity do not cross this boundary. Cycles, unsupported tags,
 * and integers not exactly representable in the destination raise an error.
 * ToValue returns 0 on success, -1 with a C API exception on failure.
 */
PyObject *PyibCAPI_FromValue(double payload, int32_t tag);
int PyibCAPI_ToValue(PyObject *, double *payload, int32_t *tag);
/* Own a C-contiguous copy of a direct buffer, including its metadata. */
PyObject *PyibCAPI_MemoryViewFromCopy(const Py_buffer *);
#ifdef __cplusplus
}
#endif
#endif
