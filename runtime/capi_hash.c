#include "capi/Python.h"
#include <math.h>

Py_hash_t PyObject_HashNotImplemented(PyObject *o) {
    (void)o; PyErr_SetString(PyExc_TypeError, "unhashable type"); return -1;
}
Py_hash_t _Py_HashPointer(const void *pointer) {
    uintptr_t value = (uintptr_t)pointer;
    value = (value >> 4) | (value << (8 * sizeof(value) - 4));
    Py_hash_t result = (Py_hash_t)value; return result == -1 ? -2 : result;
}
Py_hash_t _Py_HashBytes(const void *data, Py_ssize_t size) {
    if (size < 0 || (size && !data)) { PyErr_SetString(PyExc_SystemError, "invalid hash buffer"); return -1; }
    if (!size) return 0;
    /* Internal, deterministic byte hash. This does not advertise CPython's
     * randomized SipHash output or process secret. */
    const unsigned char *bytes = data; uint64_t hash = UINT64_C(14695981039346656037);
    for (Py_ssize_t i = 0; i < size; i++) hash = (hash ^ bytes[i]) * UINT64_C(1099511628211);
    hash ^= (uint64_t)size; Py_hash_t result = (Py_hash_t)hash; return result == -1 ? -2 : result;
}
Py_hash_t _Py_HashDouble(PyObject *identity, double value) {
    if (isnan(value)) return _Py_HashPointer(identity);
    if (isinf(value)) return value > 0 ? 314159 : -314159;
    const int bits = sizeof(Py_hash_t) >= 8 ? 61 : 31;
    const uint64_t modulus = (UINT64_C(1) << bits) - 1;
    int exponent, sign = value < 0 ? -1 : 1;
    double fraction = frexp(fabs(value), &exponent); uint64_t hash = 0;
    while (fraction) {
        hash = ((hash << 28) & modulus) | (hash >> (bits - 28));
        fraction *= 268435456.0; exponent -= 28;
        uint64_t part = (uint64_t)fraction; fraction -= (double)part;
        hash += part; if (hash >= modulus) hash -= modulus;
    }
    exponent = exponent >= 0 ? exponent % bits : bits - 1 - ((-1 - exponent) % bits);
    hash = ((hash << exponent) & modulus) | (hash >> (bits - exponent));
    Py_hash_t result = sign * (Py_hash_t)hash; return result == -1 ? -2 : result;
}
