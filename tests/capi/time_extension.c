#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <assert.h>
#include <math.h>

static void append(PyObject *out, PyObject *value) { assert(value && !PyList_Append(out, value)); Py_DECREF(value); }
static void timestamp(PyObject *out, _PyTime_t value) {
    char text[64]; PyOS_snprintf(text, sizeof(text), "%lld", (long long)value); append(out, PyUnicode_FromString(text));
}
static void expect(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static void converted(PyObject *out, PyObject *object, _PyTime_round_t mode, int milliseconds) {
    _PyTime_t result;
    int status = milliseconds ? _PyTime_FromMillisecondsObject(&result, object, mode) : _PyTime_FromSecondsObject(&result, object, mode);
    if (!status) timestamp(out, result);
    else {
        PyObject *error = PyErr_Occurred(); assert(error);
        append(out, Py_BuildValue("(ss)", "error", ((PyTypeObject *)error)->tp_name)); PyErr_Clear();
    }
}
typedef struct { PyObject_HEAD int mode; } Index;
static PyObject *index_value(PyObject *object) {
    int mode = ((Index *)object)->mode;
    if (mode == 1) { PyErr_SetString(PyExc_RuntimeError, "index refused"); return NULL; }
    return mode == 2 ? PyFloat_FromDouble(3.0) : PyLong_FromLong(3);
}
static PyNumberMethods number = {.nb_index=index_value};
static PyTypeObject IndexType = {PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name="time_demo.Index", .tp_basicsize=sizeof(Index), .tp_flags=Py_TPFLAGS_DEFAULT,
    .tp_new=PyType_GenericNew, .tp_as_number=&number};
static PyObject *index_object(int mode) {
    Index *o = (Index *)PyObject_CallNoArgs((PyObject *)&IndexType); assert(o); o->mode = mode; return (PyObject *)o;
}
static void clocks(PyObject *out) {
    typedef int (*Clock)(_PyTime_t *, _Py_clock_info_t *);
    Clock readers[] = {_PyTime_GetSystemClockWithInfo, _PyTime_GetMonotonicClockWithInfo, _PyTime_GetPerfCounterWithInfo};
    for (int i = 0; i < 3; i++) {
        _PyTime_t before, value, after; _Py_clock_info_t info;
        assert(!readers[i](&before, NULL) && !readers[i](&value, &info) && !readers[i](&after, NULL));
        assert(before <= value && value <= after && info.implementation && *info.implementation);
        assert(info.monotonic == (i != 0) && info.adjustable == (i == 0));
        assert(info.resolution > 0. && info.resolution <= 1.);
        if (!i) assert(fabs(_PyTime_AsSecondsDouble(value) - (double)time(NULL)) < 3.);
        append(out, Py_BuildValue("(iii)", info.monotonic, info.adjustable, info.resolution > 0.));
    }
    _PyTime_t before = _PyTime_GetMonotonicClock(), deadline = _PyDeadline_Init(INT64_C(5000000000));
    _PyTime_t after = _PyTime_GetMonotonicClock();
    assert(deadline >= _PyTime_Add(before, INT64_C(5000000000)) && deadline <= _PyTime_Add(after, INT64_C(5000000000)));
    before = _PyTime_GetMonotonicClock(); _PyTime_t remaining = _PyDeadline_Get(deadline); after = _PyTime_GetMonotonicClock();
    assert(remaining >= deadline - after && remaining <= deadline - before);
    assert(_PyDeadline_Get(_PyDeadline_Init(-INT64_C(5000000000))) < 0);
    /* Pure helpers and unchecked clock reads work while detached. */
    PyThreadState *saved = PyEval_SaveThread();
    _PyTime_t system = _PyTime_GetSystemClock(), monotonic = _PyTime_GetMonotonicClock(), perf = _PyTime_GetPerfCounter();
    _PyTime_t saturated = _PyTime_Add(_PyTime_MAX, 1), micro = _PyTime_AsMicroseconds(-1500, _PyTime_ROUND_HALF_EVEN);
    PyEval_RestoreThread(saved);
    assert(system > 0 && monotonic > 0 && perf > 0 && saturated == _PyTime_MAX && micro == -2);
    PyErr_SetString(PyExc_ValueError, "preserved clock error");
    _PyTime_t value; assert(!_PyTime_GetMonotonicClockWithInfo(&value, NULL));
    assert(_PyTime_GetSystemClock() > 0 && PyErr_ExceptionMatches(PyExc_ValueError)); PyErr_Clear();
}
static PyObject *model(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored; PyObject *out = PyList_New(0); assert(out);
    const _PyTime_t values[] = {_PyTime_MIN, _PyTime_MIN + 1, -1000000001, -1000000000, -1000001, -1000000,
        -2500, -1500, -1001, -1000, -999, -500, -1, 0, 1, 499, 500, 999, 1000, 1001, 1500, 2500,
        1000000, 1000001, 1000000000, 1000000001, _PyTime_MAX - 1, _PyTime_MAX};
    for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
        _PyTime_t t = values[i];
        assert(_PyTime_FromNanoseconds(t) == t && _PyTime_AsNanoseconds(t) == t);
        PyObject *ns = _PyTime_AsNanosecondsObject(t); assert(ns); _PyTime_t roundtrip;
        assert(!_PyTime_FromNanosecondsObject(&roundtrip, ns) && roundtrip == t); Py_DECREF(ns);
        timestamp(out, _PyTime_FromMicrosecondsClamp(t)); append(out, PyFloat_FromDouble(_PyTime_AsSecondsDouble(t)));
        for (int mode = 0; mode < 4; mode++) {
            timestamp(out, _PyTime_AsMilliseconds(t, (_PyTime_round_t)mode));
            timestamp(out, _PyTime_AsMicroseconds(t, (_PyTime_round_t)mode));
        }
        for (size_t j = 0; j < sizeof(values) / sizeof(values[0]); j++) timestamp(out, _PyTime_Add(t, values[j]));
    }
    timestamp(out, _PyTime_FromSeconds(INT_MIN)); timestamp(out, _PyTime_FromSeconds(INT_MAX));
    assert(_PYTIME_FROMSECONDS(3) == _PyTime_FromSeconds(3));
    const _PyTime_t ratios[][2] = {{0, 1}, {1, 1}, {3, 2}, {1000000000, 1000}, {1000, 1000000000}, {17, 97}, {_PyTime_MAX, 1}};
    for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++)
        for (size_t j = 0; j < sizeof(ratios) / sizeof(ratios[0]); j++) timestamp(out, _PyTime_MulDiv(values[i], ratios[j][0], ratios[j][1]));
    const double floats[] = {-0., 0., 1e-12, -1e-12, 0.5e-9, -0.5e-9, 1.5e-9, -1.5e-9, 2.5e-9, -2.5e-9,
        0.5e-6, -0.5e-6, 1.5e-6, -1.5e-6, 2.5e-6, -2.5e-6, 1.25, -1.25,
        0x1p63 / 1e9, -0x1p63 / 1e9, 0x1p63 / 1e6, -0x1p63 / 1e6,
        INFINITY, -INFINITY, NAN};
    for (size_t i = 0; i < sizeof(floats) / sizeof(floats[0]); i++) {
        PyObject *object = PyFloat_FromDouble(floats[i]); assert(object);
        for (int mode = 0; mode < 4; mode++) { converted(out, object, (_PyTime_round_t)mode, 0); converted(out, object, (_PyTime_round_t)mode, 1); }
        Py_DECREF(object);
    }
    PyObject *integers[] = {PyLong_FromLong(0), PyLong_FromLong(-1), PyLong_FromLong(3), PyLong_FromLongLong(LLONG_MIN),
        PyLong_FromLongLong(LLONG_MAX), PyLong_FromUnsignedLongLong(ULLONG_MAX), Py_NewRef(Py_True), index_object(0)};
    for (size_t i = 0; i < sizeof(integers) / sizeof(integers[0]); i++) {
        assert(integers[i]); converted(out, integers[i], _PyTime_ROUND_FLOOR, 0); converted(out, integers[i], _PyTime_ROUND_UP, 1); Py_DECREF(integers[i]);
    }
    clocks(out); assert(!PyErr_Occurred()); return out;
}
static PyObject *errors(PyObject *module, PyObject *ignored) {
    (void)module; (void)ignored; _PyTime_t result;
    PyObject *objects[] = {Py_NewRef(Py_None), PyUnicode_FromString("1"), PyFloat_FromDouble(1.5), index_object(1), index_object(2),
        PyLong_FromUnsignedLongLong(ULLONG_MAX)};
    for (int i = 0; i < 6; i++) {
        assert(objects[i] && _PyTime_FromNanosecondsObject(&result, objects[i]) == -1);
        expect(i == 5 ? PyExc_OverflowError : PyExc_TypeError); Py_DECREF(objects[i]);
    }
    for (int i = 0; i < 2; i++) {
        PyObject *object = index_object(i + 1);
        assert(_PyTime_FromSecondsObject(&result, object, _PyTime_ROUND_UP) == -1); expect(i ? PyExc_TypeError : PyExc_RuntimeError);
        assert(_PyTime_FromMillisecondsObject(&result, object, _PyTime_ROUND_UP) == -1); expect(i ? PyExc_TypeError : PyExc_RuntimeError); Py_DECREF(object);
    }
    assert(!PyErr_Occurred()); return PyLong_FromLong(10);
}
static PyMethodDef methods[] = {{"model", model, METH_NOARGS, NULL}, {"errors", errors, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef def = {PyModuleDef_HEAD_INIT, .m_name="time_demo", .m_size=-1, .m_methods=methods};
PyMODINIT_FUNC PyInit_time_demo(void) { if (PyType_Ready(&IndexType)) return NULL; return PyModule_Create(&def); }
