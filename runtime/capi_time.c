/* Signed nanosecond timestamps, pure saturating arithmetic, and POSIX clocks.
 * Unchecked clock reads and integer helpers never access Python thread state. */
#include "capi/Python.h"
#include <errno.h>
#include <math.h>

#define NS INT64_C(1000000000)
static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static _PyTime_t clamp(__int128 value) {
    return value > _PyTime_MAX ? _PyTime_MAX : value < _PyTime_MIN ? _PyTime_MIN : (_PyTime_t)value;
}
static void misuse(void) {
    fputs("Fatal pyib C API error: invalid timestamp arithmetic arguments\n", stderr); abort();
}
_PyTime_t _PyTime_Add(_PyTime_t a, _PyTime_t b) { return clamp((__int128)a + b); }
_PyTime_t _PyTime_FromSeconds(int seconds) { return (_PyTime_t)seconds * NS; }
_PyTime_t _PyTime_FromNanoseconds(_PyTime_t ns) { return ns; }
_PyTime_t _PyTime_FromMicrosecondsClamp(_PyTime_t us) { return clamp((__int128)us * 1000); }
_PyTime_t _PyTime_MulDiv(_PyTime_t ticks, _PyTime_t mul, _PyTime_t div) {
    if (mul < 0 || div <= 0) misuse();
    return clamp((__int128)ticks * mul / div);
}
static _PyTime_t divide(_PyTime_t value, _PyTime_t unit, _PyTime_round_t mode) {
    _PyTime_t q = value / unit, r = value % unit;
    switch (mode) {
    case _PyTime_ROUND_FLOOR: return r < 0 ? q - 1 : q;
    case _PyTime_ROUND_CEILING: return r > 0 ? q + 1 : q;
    case _PyTime_ROUND_UP: return q + (r > 0) - (r < 0);
    case _PyTime_ROUND_HALF_EVEN: {
        _PyTime_t twice = (r < 0 ? -r : r) * 2;
        return twice > unit || (twice == unit && q % 2) ? q + (r > 0) - (r < 0) : q;
    }
    default: misuse(); return 0;
    }
}
_PyTime_t _PyTime_AsMilliseconds(_PyTime_t value, _PyTime_round_t mode) { return divide(value, 1000000, mode); }
_PyTime_t _PyTime_AsMicroseconds(_PyTime_t value, _PyTime_round_t mode) { return divide(value, 1000, mode); }
_PyTime_t _PyTime_AsNanoseconds(_PyTime_t value) { return value; }
PyObject *_PyTime_AsNanosecondsObject(_PyTime_t value) { return PyLong_FromLongLong(value); }
double _PyTime_AsSecondsDouble(_PyTime_t value) {
    return value % NS ? (double)value / (double)NS : (double)(value / NS);
}
int _PyTime_FromNanosecondsObject(_PyTime_t *result, PyObject *object) {
    if (!result || !object) return error(PyExc_SystemError, "NULL timestamp conversion argument");
    if (!PyLong_Check(object)) return error(PyExc_TypeError, "nanosecond timestamp must be an integer");
    long long value = PyLong_AsLongLong(object);
    if (value == -1 && PyErr_Occurred()) return -1;
    *result = value; return 0;
}
static double round_float(double value, _PyTime_round_t mode) {
    switch (mode) {
    case _PyTime_ROUND_FLOOR: return floor(value);
    case _PyTime_ROUND_CEILING: return ceil(value);
    case _PyTime_ROUND_UP: return copysign(ceil(fabs(value)), value);
    case _PyTime_ROUND_HALF_EVEN: {
        double down = floor(value), fraction = value - down;
        return fraction > 0.5 || (fraction == 0.5 && fmod(down, 2.0)) ? down + 1.0 : down;
    }
    default: misuse(); return 0;
    }
}
static int from_object(_PyTime_t *result, PyObject *object, _PyTime_round_t mode, _PyTime_t scale) {
    if (!result || !object) return error(PyExc_SystemError, "NULL timestamp conversion argument");
    if (mode < _PyTime_ROUND_FLOOR || mode > _PyTime_ROUND_UP) return error(PyExc_SystemError, "invalid timestamp rounding mode");
    if (PyFloat_Check(object)) {
        double value = PyFloat_AsDouble(object) * (double)scale;
        if (isnan(value)) return error(PyExc_ValueError, "invalid NaN timestamp");
        value = round_float(value, mode);
        if (!(value >= -0x1p63 && value < 0x1p63)) return error(PyExc_OverflowError, "timestamp is outside the nanosecond range");
        *result = (_PyTime_t)value; return 0;
    }
    long long value = PyLong_AsLongLong(object);
    if (value == -1 && PyErr_Occurred()) return -1;
    __int128 ns = (__int128)value * scale;
    if (ns < _PyTime_MIN || ns > _PyTime_MAX) return error(PyExc_OverflowError, "timestamp is outside the nanosecond range");
    *result = (_PyTime_t)ns; return 0;
}
int _PyTime_FromSecondsObject(_PyTime_t *result, PyObject *object, _PyTime_round_t mode) { return from_object(result, object, mode, NS); }
int _PyTime_FromMillisecondsObject(_PyTime_t *result, PyObject *object, _PyTime_round_t mode) { return from_object(result, object, mode, 1000000); }

static int read_clock(clockid_t id, const char *name, int monotonic, _PyTime_t *result, _Py_clock_info_t *info, int raise) {
    struct timespec value, resolution;
    if (clock_gettime(id, &value) || (info && clock_getres(id, &resolution))) {
        if (raise) PyErr_Format(PyExc_OSError, "clock read failed: %s", strerror(errno));
        *result = 0; return -1;
    }
    __int128 ns = (__int128)value.tv_sec * NS + value.tv_nsec;
    *result = clamp(ns);
    if (raise && (ns < _PyTime_MIN || ns > _PyTime_MAX)) return error(PyExc_OverflowError, "clock is outside the nanosecond range");
    if (info) {
        info->implementation = name; info->monotonic = monotonic; info->adjustable = !monotonic;
        info->resolution = (double)resolution.tv_sec + (double)resolution.tv_nsec / (double)NS;
    }
    return 0;
}
static int with_info(clockid_t id, const char *name, int monotonic, _PyTime_t *result, _Py_clock_info_t *info) {
    if (!result) return error(PyExc_SystemError, "NULL clock output");
    return read_clock(id, name, monotonic, result, info, 1);
}
int _PyTime_GetSystemClockWithInfo(_PyTime_t *result, _Py_clock_info_t *info) {
    return with_info(CLOCK_REALTIME, "clock_gettime(CLOCK_REALTIME)", 0, result, info);
}
int _PyTime_GetMonotonicClockWithInfo(_PyTime_t *result, _Py_clock_info_t *info) {
    return with_info(CLOCK_MONOTONIC, "clock_gettime(CLOCK_MONOTONIC)", 1, result, info);
}
int _PyTime_GetPerfCounterWithInfo(_PyTime_t *result, _Py_clock_info_t *info) {
    return with_info(CLOCK_MONOTONIC, "clock_gettime(CLOCK_MONOTONIC)", 1, result, info);
}
_PyTime_t _PyTime_GetSystemClock(void) {
    _PyTime_t result; read_clock(CLOCK_REALTIME, NULL, 0, &result, NULL, 0); return result;
}
_PyTime_t _PyTime_GetMonotonicClock(void) {
    _PyTime_t result; read_clock(CLOCK_MONOTONIC, NULL, 1, &result, NULL, 0); return result;
}
_PyTime_t _PyTime_GetPerfCounter(void) { return _PyTime_GetMonotonicClock(); }
_PyTime_t _PyDeadline_Init(_PyTime_t timeout) { return _PyTime_Add(_PyTime_GetMonotonicClock(), timeout); }
_PyTime_t _PyDeadline_Get(_PyTime_t deadline) { return clamp((__int128)deadline - _PyTime_GetMonotonicClock()); }
