/* Owned C-extension objects. No pointers into pyib's moving/collected tables.
 * The bridge copies values, so extension references need no collector roots.
 */
#include "capi/type_internal.h"
#include <stdio.h>
#include <math.h>
#include <stdbool.h>

#define IMMORTAL PY_SSIZE_T_MAX
#define NUMBER_TYPE(name, text, base, number) PyTypeObject name = { .ob_refcnt = IMMORTAL, .ob_type = &PyType_Type, \
    .tp_name = text, .tp_basicsize = sizeof(Object), .tp_dealloc = destroy, .tp_base = base, \
    .tp_flags = Py_TPFLAGS_READY, .tp_free = free, .tp_as_number = number }
#define TYPE(name, text, base) NUMBER_TYPE(name, text, base, NULL)
typedef struct {
    PyObject_HEAD
    union {
        _PyLongValue integer;
        double real;
        struct { char *data; Py_ssize_t size; } text;
        struct { PyObject **items; Py_ssize_t size, capacity; } seq;
        struct { PyObject **keys, **values; Py_ssize_t size; Py_hash_t *hashes; uint64_t keys_version; } dict;
        struct { PyObject *dict; void *state; PyModuleDef *def; } module;
        struct { PyCFunction function; PyObject *self, *module; int flags; } method;
        struct { void *pointer; const char *name; PyCapsule_Destructor destructor; void *context; } capsule;
    } as;
} Object;
static void destroy(PyObject *);
static PyObject *integer_index(PyObject *);
static PyNumberMethods integer_number = {.nb_index = integer_index};
PyTypeObject PyType_Type = {.ob_refcnt = IMMORTAL, .ob_type = &PyType_Type, .tp_name = "type",
    .tp_basicsize = sizeof(PyTypeObject), .tp_dealloc = pyib_capi_type_destroy, .tp_flags = Py_TPFLAGS_READY, .tp_free = free,
    .tp_base = &PyBaseObject_Type};
TYPE(PyBaseObject_Type, "object", NULL);
NUMBER_TYPE(PyLong_Type, "int", &PyBaseObject_Type, &integer_number);
NUMBER_TYPE(PyBool_Type, "bool", &PyLong_Type, &integer_number);
TYPE(PyFloat_Type, "float", &PyBaseObject_Type);
TYPE(PyBytes_Type, "bytes", &PyBaseObject_Type);
TYPE(PyList_Type, "list", &PyBaseObject_Type);
TYPE(PyTuple_Type, "tuple", &PyBaseObject_Type);
TYPE(PyDict_Type, "dict", &PyBaseObject_Type);
TYPE(PyModule_Type, "module", &PyBaseObject_Type);
TYPE(PyModuleDef_Type, "moduledef", &PyBaseObject_Type);
TYPE(PyCFunction_Type, "builtin_function_or_method", &PyBaseObject_Type);
TYPE(PyCapsule_Type, "PyCapsule", &PyBaseObject_Type);
static TYPE(none_type, "NoneType", &PyBaseObject_Type);
PyObject _Py_NoneStruct = {IMMORTAL, &none_type};
PyLongObject _Py_TrueStruct = {.ob_refcnt=IMMORTAL, .ob_type=&PyBool_Type, .long_value={8, {1, 0, 0}}};
PyLongObject _Py_FalseStruct = {.ob_refcnt=IMMORTAL, .ob_type=&PyBool_Type, .long_value={1, {0, 0, 0}}};
static TYPE(notimplemented_type, "NotImplementedType", &PyBaseObject_Type);
static TYPE(ellipsis_type, "ellipsis", &PyBaseObject_Type);
PyObject _Py_NotImplementedStruct = {IMMORTAL, &notimplemented_type};
PyObject _Py_EllipsisObject = {IMMORTAL, &ellipsis_type};
#define EXCEPTION(name, base) static PyTypeObject type_##name = { .ob_refcnt = IMMORTAL, .ob_type = &PyType_Type, \
    .tp_name = #name, .tp_basicsize = sizeof(PyibException), .tp_dealloc = pyib_capi_exception_destroy, .tp_base = base, \
    .tp_flags = Py_TPFLAGS_READY, .tp_free = free, .tp_new = pyib_capi_exception_new, .tp_getset = pyib_capi_exception_properties }; \
    PyObject *PyExc_##name = (PyObject *)&type_##name
EXCEPTION(BaseException, &PyBaseObject_Type);
EXCEPTION(Exception, &type_BaseException);
EXCEPTION(TypeError, &type_Exception);
EXCEPTION(ValueError, &type_Exception);
EXCEPTION(UnicodeError, &type_ValueError);
EXCEPTION(UnicodeEncodeError, &type_UnicodeError);
EXCEPTION(UnicodeDecodeError, &type_UnicodeError);
EXCEPTION(ArithmeticError, &type_Exception);
EXCEPTION(LookupError, &type_Exception);
EXCEPTION(OverflowError, &type_ArithmeticError);
EXCEPTION(ZeroDivisionError, &type_ArithmeticError);
EXCEPTION(IndexError, &type_LookupError);
EXCEPTION(KeyError, &type_LookupError);
EXCEPTION(RuntimeError, &type_Exception);
EXCEPTION(RecursionError, &type_RuntimeError);
EXCEPTION(OSError, &type_Exception);
PyObject *PyExc_IOError = (PyObject *)&type_OSError;
EXCEPTION(EOFError, &type_Exception);
EXCEPTION(MemoryError, &type_Exception);
EXCEPTION(ImportError, &type_Exception);
EXCEPTION(ModuleNotFoundError, &type_ImportError);
EXCEPTION(AttributeError, &type_Exception);
EXCEPTION(NotImplementedError, &type_RuntimeError);
EXCEPTION(BufferError, &type_Exception);
EXCEPTION(SystemError, &type_Exception);
EXCEPTION(Warning, &type_Exception);
EXCEPTION(UserWarning, &type_Warning);
EXCEPTION(RuntimeWarning, &type_Warning);
EXCEPTION(DeprecationWarning, &type_Warning);
EXCEPTION(PendingDeprecationWarning, &type_Warning);
EXCEPTION(FutureWarning, &type_Warning);
EXCEPTION(ImportWarning, &type_Warning);
EXCEPTION(SyntaxWarning, &type_Warning);
EXCEPTION(UnicodeWarning, &type_Warning);
EXCEPTION(BytesWarning, &type_Warning);
EXCEPTION(ResourceWarning, &type_Warning);
EXCEPTION(EncodingWarning, &type_Warning);
EXCEPTION(StopIteration, &type_Exception);
struct _ts {
    PyObject *exception_type, *exception_value, *exception_traceback;
    int detached;
    unsigned int callback_depth;
    PyGILState_STATE callback_states[64];
};
/* Direct C embedding historically starts attached on each calling thread.
 * State never migrates to another OS thread; save/restore do not add a lock. */
static _Thread_local PyThreadState runtime_thread;
#define error_type PyThreadState_Get()->exception_type
#define error_value PyThreadState_Get()->exception_value
#define error_traceback PyThreadState_Get()->exception_traceback
static void thread_misuse(const char *message) {
    fprintf(stderr, "Fatal pyib C API error: %s\n", message); abort();
}
PyThreadState *PyThreadState_Get(void) {
    if (runtime_thread.detached) thread_misuse("PyThreadState_Get requires an attached thread");
    return &runtime_thread;
}
PyThreadState *PyEval_SaveThread(void) {
    PyThreadState *state = PyThreadState_Get();
    state->detached = 1; return state;
}
void PyEval_RestoreThread(PyThreadState *state) {
    if (state != &runtime_thread || !runtime_thread.detached)
        thread_misuse("PyEval_RestoreThread requires this thread's saved state");
    runtime_thread.detached = 0;
}
/* Compatibility callback scopes reattach this thread's existing state. They
 * are deliberately not a global interpreter lock or a concurrency facility. */
PyGILState_STATE PyGILState_Ensure(void) {
    if (runtime_thread.callback_depth == 64) thread_misuse("C callback nesting exceeds 64 scopes");
    PyGILState_STATE previous = runtime_thread.detached ? PyGILState_UNLOCKED : PyGILState_LOCKED;
    runtime_thread.callback_states[runtime_thread.callback_depth++] = previous;
    runtime_thread.detached = 0; return previous;
}
void PyGILState_Release(PyGILState_STATE previous) {
    if (runtime_thread.detached || !runtime_thread.callback_depth ||
        runtime_thread.callback_states[runtime_thread.callback_depth - 1] != previous)
        thread_misuse("PyGILState_Release requires the matching active callback scope");
    runtime_thread.callback_depth--;
    runtime_thread.detached = previous == PyGILState_UNLOCKED;
}
int PyGILState_Check(void) { return !runtime_thread.detached; }
int PyOS_vsnprintf(char *buffer, size_t size, const char *format, va_list args) {
    if (!buffer || !format || !size)
        thread_misuse("PyOS_vsnprintf requires a buffer, format and positive size");
    if (size > INT_MAX - 1) { buffer[0] = '\0'; return -666; }
    int result = vsnprintf(buffer, size, format, args);
    buffer[size - 1] = '\0'; return result;
}
int PyOS_snprintf(char *buffer, size_t size, const char *format, ...) {
    va_list args; va_start(args, format);
    int result = PyOS_vsnprintf(buffer, size, format, args); va_end(args); return result;
}
static int fail(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static Object *alloc_object(PyTypeObject *type) {
    Object *o = calloc(1, sizeof(*o));
    if (!o) { PyErr_NoMemory(); return NULL; }
    o->ob_refcnt = 1; o->ob_type = type; return o;
}
int (PyObject_TypeCheck)(PyObject *o, PyTypeObject *type) {
    if (!o) return 0;
    for (PyTypeObject *t = Py_TYPE(o); t; t = t->tp_base) if (t == type) return 1;
    return 0;
}
void Py_IncRef(PyObject *o) { if (o && o->ob_refcnt != IMMORTAL) o->ob_refcnt++; }
void Py_DecRef(PyObject *o) {
    if (o && o->ob_refcnt != IMMORTAL && --o->ob_refcnt == 0) Py_TYPE(o)->tp_dealloc(o);
}
PyObject *Py_NewRef(PyObject *o) { Py_XINCREF(o); return o; }
PyObject *Py_XNewRef(PyObject *o) { return Py_NewRef(o); }
static void destroy(PyObject *value) {
    Object *o = (Object *)value;
    if (PyBytes_Check(value)) free(o->as.text.data);
    else if (PyList_Check(value) || PyTuple_Check(value)) {
        for (Py_ssize_t i = 0; i < o->as.seq.size; i++) Py_XDECREF(o->as.seq.items[i]);
        free(o->as.seq.items);
    } else if (PyDict_Check(value)) {
        for (Py_ssize_t i = 0; i < o->as.dict.size; i++) {
            Py_DECREF(o->as.dict.keys[i]); Py_DECREF(o->as.dict.values[i]);
        }
        free(o->as.dict.keys); free(o->as.dict.values); free(o->as.dict.hashes);
    } else if (PyModule_Check(value)) {
        if (o->as.module.def && o->as.module.def->m_free) o->as.module.def->m_free(value);
        Py_XDECREF(o->as.module.dict); free(o->as.module.state);
    } else if (Py_IS_TYPE(value, &PyCFunction_Type)) {
        Py_XDECREF(o->as.method.self); Py_XDECREF(o->as.method.module);
    }
    else if (Py_IS_TYPE(value, &PyCapsule_Type) && o->as.capsule.destructor) o->as.capsule.destructor(value);
    free(o);
}
PyObject *PyErr_Occurred(void) { return error_type; }
void PyErr_Clear(void) {
    PyObject *t = error_type, *v = error_value, *tb = error_traceback;
    error_type = error_value = error_traceback = NULL;
    Py_XDECREF(t); Py_XDECREF(v); Py_XDECREF(tb);
}
PyObject *PyErr_NoMemory(void) {
    PyErr_Clear(); error_type = Py_NewRef(PyExc_MemoryError); return NULL;
}
void PyErr_SetString(PyObject *type, const char *message) {
    PyObject *v = PyUnicode_FromString(message);
    if (!v) return;
    PyErr_Clear(); error_type = Py_NewRef(type); error_value = v;
}
PyObject *PyErr_Format(PyObject *type, const char *format, ...) {
    /* Conversion callbacks must run with the previous error indicator clear. */
    PyErr_Clear(); va_list ap; va_start(ap, format);
    PyObject *text = pyib_capi_unicode_format(format, ap, 1); va_end(ap);
    if (text) { PyErr_Clear(); error_type = Py_NewRef(type); error_value = text; }
    return NULL;
}
int PyErr_ExceptionMatches(PyObject *type) { return PyErr_GivenExceptionMatches(error_type, type); }
void _PyErr_BadInternalCall(const char *file, int line) {
    PyErr_Format(PyExc_SystemError, "%s:%d: bad argument to internal function", file ? file : "<unknown>", line);
}
void (PyErr_BadInternalCall)(void) { PyErr_SetString(PyExc_SystemError, "bad argument to internal function"); }
void PyErr_Fetch(PyObject **t, PyObject **v, PyObject **tb) {
    *t = error_type; *v = error_value; *tb = error_traceback;
    error_type = error_value = error_traceback = NULL;
}
void PyErr_Restore(PyObject *t, PyObject *v, PyObject *tb) {
    PyErr_Clear(); error_type = t; error_value = v; error_traceback = tb;
}
void PyErr_Print(void) {
    PyObject *type, *value, *traceback; PyErr_Fetch(&type, &value, &traceback);
    if (type) {
        const char *message = value && PyUnicode_Check(value) ? PyUnicode_AsUTF8(value) : NULL;
        fprintf(stderr, "%s: %s\n", ((PyTypeObject *)type)->tp_name, message ? message : "");
    }
    Py_XDECREF(type); Py_XDECREF(value); Py_XDECREF(traceback); PyErr_Clear();
}
static int integer_valid(PyObject *o) {
    const _PyLongValue *value = &((PyLongObject *)o)->long_value;
    uintptr_t n = value->lv_tag >> 3;
    if (n > 3) return fail(PyExc_OverflowError, "C API integer magnitude exceeds 64 bits");
    if ((value->lv_tag & 3) == 3) return fail(PyExc_SystemError, "invalid C API integer sign");
    for (uintptr_t i = 0; i < n; i++) if (value->ob_digit[i] > PyLong_MASK)
        return fail(PyExc_ValueError, "invalid C API integer digit");
    if (n == 3 && value->ob_digit[2] > 15) return fail(PyExc_OverflowError, "C API integer magnitude exceeds 64 bits");
    return 0;
}
static PyObject *integer_new(uint64_t magnitude, int negative) {
    Object *o = alloc_object(&PyLong_Type); if (!o) return NULL;
    uintptr_t n = 0; uint64_t rest = magnitude;
    while (rest) { o->as.integer.ob_digit[n++] = (digit)(rest & PyLong_MASK); rest >>= PyLong_SHIFT; }
    o->as.integer.lv_tag = (n << 3) | (!n ? 1 : negative ? 2 : 0);
    return (PyObject *)o;
}
static uint64_t integer_magnitude(PyObject *o) {
    const _PyLongValue *value = &((PyLongObject *)o)->long_value;
    uintptr_t n = value->lv_tag >> 3; uint64_t magnitude = 0;
    for (uintptr_t i = 0; i < n; i++) magnitude |= (uint64_t)value->ob_digit[i] << (i * PyLong_SHIFT);
    return magnitude;
}
static int integer_negative(PyObject *o) { return (((PyLongObject *)o)->long_value.lv_tag & 3) == 2 && integer_magnitude(o); }
PyObject *pyib_capi_integer_text(PyObject *o) {
    if (integer_valid(o)) return NULL;
    char text[32];
    int n = snprintf(text, sizeof(text), "%s%llu", integer_negative(o) ? "-" : "", (unsigned long long)integer_magnitude(o));
    return PyUnicode_FromStringAndSize(text, n);
}
PyLongObject *_PyLong_New(Py_ssize_t digits) {
    if (digits < 0) { fail(PyExc_SystemError, "negative integer digit count"); return NULL; }
    if (digits > 3) { fail(PyExc_OverflowError, "C API integer storage supports at most three digits"); return NULL; }
    PyLongObject *o = (PyLongObject *)integer_new(0, 0);
    if (o && digits) o->long_value.lv_tag = (uintptr_t)digits << 3;
    return o;
}
int _PyLong_Sign(PyObject *o) {
    if (!o || !PyLong_Check(o)) return fail(PyExc_TypeError, "expected an integer");
    if (integer_valid(o)) return -1;
    return integer_magnitude(o) ? integer_negative(o) ? -1 : 1 : 0;
}
int _PyLong_AsInt(PyObject *o) {
    long value = PyLong_AsLong(o);
    if (value == -1 && PyErr_Occurred()) return -1;
    if (value < INT_MIN || value > INT_MAX) return fail(PyExc_OverflowError, "integer does not fit a C int");
    return (int)value;
}
PyObject *PyLong_FromLongLong(long long v) {
    return integer_new(v < 0 ? (uint64_t)(-(v + 1)) + 1 : (uint64_t)v, v < 0);
}
PyObject *PyLong_FromLong(long v) { return PyLong_FromLongLong(v); }
PyObject *PyLong_FromSsize_t(Py_ssize_t v) { return PyLong_FromLongLong(v); }
PyObject *PyLong_FromUnsignedLongLong(unsigned long long v) { return integer_new(v, 0); }
PyObject *PyLong_FromUnsignedLong(unsigned long v) { return PyLong_FromUnsignedLongLong(v); }
PyObject *PyLong_FromDouble(double v) {
    if (isnan(v)) { fail(PyExc_ValueError, "cannot convert NaN to integer"); return NULL; }
    if (!isfinite(v) || v <= -0x1p64 || v >= 0x1p64) {
        fail(PyExc_OverflowError, "C API integer magnitude exceeds 64 bits"); return NULL;
    }
    return integer_new((uint64_t)fabs(trunc(v)), v < 0);
}
int PyIndex_Check(PyObject *o) {
    return o && (PyLong_Check(o) || (Py_TYPE(o)->tp_as_number && Py_TYPE(o)->tp_as_number->nb_index));
}
static PyObject *integer_index(PyObject *o) {
    if (!o || !PyLong_Check(o)) { fail(PyExc_TypeError, "expected an integer"); return NULL; }
    if (integer_valid(o)) return NULL;
    if (Py_IS_TYPE(o, &PyLong_Type)) return Py_NewRef(o);
    return integer_new(integer_magnitude(o), integer_negative(o));
}
PyObject *PyNumber_Index(PyObject *o) {
    if (o && PyLong_Check(o)) return integer_index(o);
    if (!PyIndex_Check(o)) { fail(PyExc_TypeError, "object cannot be interpreted as an integer"); return NULL; }
    PyObject *result = pyib_capi_checked_result(Py_TYPE(o)->tp_as_number->nb_index(o));
    if (!result) return NULL;
    if (!PyLong_Check(result)) { Py_DECREF(result); fail(PyExc_TypeError, "__index__ returned a non-integer"); return NULL; }
    if (integer_valid(result)) { Py_DECREF(result); return NULL; }
    if (!Py_IS_TYPE(result, &PyLong_Type)) {
        if (PyErr_WarnEx(PyExc_DeprecationWarning, "__index__ returned an int subclass", 1)) { Py_DECREF(result); return NULL; }
        PyObject *exact = integer_index(result); Py_DECREF(result); return exact;
    }
    return result;
}
static long long integer_signed(PyObject *o, uint64_t positive_limit, uint64_t negative_limit, int *overflow) {
    if (!overflow) return fail(PyExc_SystemError, "NULL overflow output");
    *overflow = 0;
    PyObject *index = PyNumber_Index(o); if (!index) return -1;
    uint64_t magnitude = integer_magnitude(index); int negative = integer_negative(index); Py_DECREF(index);
    if (magnitude > (negative ? negative_limit : positive_limit)) { *overflow = negative ? -1 : 1; return -1; }
    return negative && magnitude ? -(long long)(magnitude - 1) - 1 : (long long)magnitude;
}
long long PyLong_AsLongLongAndOverflow(PyObject *o, int *overflow) {
    return integer_signed(o, LLONG_MAX, (uint64_t)(-(LLONG_MIN + 1)) + 1, overflow);
}
long PyLong_AsLongAndOverflow(PyObject *o, int *overflow) {
    return (long)integer_signed(o, LONG_MAX, (uint64_t)(-(LONG_MIN + 1)) + 1, overflow);
}
long long PyLong_AsLongLong(PyObject *o) {
    int overflow; long long value = PyLong_AsLongLongAndOverflow(o, &overflow);
    return overflow ? fail(PyExc_OverflowError, "integer does not fit C long long") : value;
}
long PyLong_AsLong(PyObject *o) {
    int overflow; long value = PyLong_AsLongAndOverflow(o, &overflow);
    return overflow ? fail(PyExc_OverflowError, "integer does not fit C long") : value;
}
Py_ssize_t PyLong_AsSsize_t(PyObject *o) {
    if (!o || !PyLong_Check(o)) return fail(PyExc_TypeError, "expected an integer");
    int overflow;
    long long value = integer_signed(o, PY_SSIZE_T_MAX, (uint64_t)(-(PY_SSIZE_T_MIN + 1)) + 1, &overflow);
    return overflow ? fail(PyExc_OverflowError, "integer does not fit Py_ssize_t") : (Py_ssize_t)value;
}
static unsigned long long integer_unsigned(PyObject *o, uint64_t limit) {
    if (!o || !PyLong_Check(o)) { fail(PyExc_TypeError, "expected an integer"); return ULLONG_MAX; }
    if (integer_valid(o)) return ULLONG_MAX;
    if (integer_negative(o) || integer_magnitude(o) > limit) {
        fail(PyExc_OverflowError, "integer does not fit unsigned target"); return ULLONG_MAX;
    }
    return integer_magnitude(o);
}
unsigned long long PyLong_AsUnsignedLongLong(PyObject *o) { return integer_unsigned(o, ULLONG_MAX); }
unsigned long PyLong_AsUnsignedLong(PyObject *o) { return (unsigned long)integer_unsigned(o, ULONG_MAX); }
Py_ssize_t PyNumber_AsSsize_t(PyObject *o, PyObject *exception) {
    if (exception && !PyExceptionClass_Check(exception)) return fail(PyExc_TypeError, "overflow exception must be an exception class");
    PyObject *index = PyNumber_Index(o); if (!index) return -1;
    int negative = integer_negative(index), overflow;
    long long value = integer_signed(index, PY_SSIZE_T_MAX, (uint64_t)(-(PY_SSIZE_T_MIN + 1)) + 1, &overflow);
    Py_DECREF(index);
    if (!overflow) return (Py_ssize_t)value;
    if (exception) return fail(exception, "integer does not fit Py_ssize_t");
    return negative ? PY_SSIZE_T_MIN : PY_SSIZE_T_MAX;
}
PyObject *PyFloat_FromDouble(double v) {
    Object *o = alloc_object(&PyFloat_Type); if (o) o->as.real = v; return (PyObject *)o;
}
double PyFloat_AsDouble(PyObject *o) {
    if (PyFloat_Check(o)) return ((Object *)o)->as.real;
    if (PyLong_Check(o)) { if (integer_valid(o)) return -1; double v = (double)integer_magnitude(o); return integer_negative(o) ? -v : v; }
    if (PyIndex_Check(o)) {
        PyObject *index = PyNumber_Index(o); if (!index) return -1;
        double value = (double)integer_magnitude(index); if (integer_negative(index)) value = -value;
        Py_DECREF(index); return value;
    }
    return fail(PyExc_TypeError, "expected a real number");
}
PyObject *PyBool_FromLong(long v) { return Py_NewRef(v ? Py_True : Py_False); }
static PyObject *text_new(PyTypeObject *type, const char *s, Py_ssize_t n) {
    if (n < 0 || n == PY_SSIZE_T_MAX) { fail(PyExc_OverflowError, "invalid string size"); return NULL; }
    Object *o = alloc_object(type); if (!o) return NULL;
    o->as.text.data = calloc((size_t)n + 1, 1);
    if (!o->as.text.data) { Py_DECREF(o); return PyErr_NoMemory(); }
    if (s) memcpy(o->as.text.data, s, (size_t)n);
    o->as.text.size = n; return (PyObject *)o;
}
PyObject *PyBytes_FromStringAndSize(const char *s, Py_ssize_t n) { return text_new(&PyBytes_Type, s, n); }
PyObject *PyBytes_FromString(const char *s) {
    if (!s) { fail(PyExc_SystemError, "NULL bytes input"); return NULL; }
    return PyBytes_FromStringAndSize(s, (Py_ssize_t)strlen(s));
}
char *PyBytes_AsString(PyObject *o) {
    if (!PyBytes_Check(o)) { fail(PyExc_TypeError, "expected bytes"); return NULL; }
    return ((Object *)o)->as.text.data;
}
Py_ssize_t PyBytes_Size(PyObject *o) {
    if (!PyBytes_Check(o)) return fail(PyExc_TypeError, "expected bytes");
    return ((Object *)o)->as.text.size;
}
int PyBytes_AsStringAndSize(PyObject *o, char **s, Py_ssize_t *n) {
    *s = PyBytes_AsString(o); if (!*s) return -1;
    Py_ssize_t size = PyBytes_Size(o);
    if (n) *n = size;
    else if (memchr(*s, 0, (size_t)size)) return fail(PyExc_ValueError, "embedded null byte");
    return 0;
}
int _PyBytes_Resize(PyObject **address, Py_ssize_t size) {
    if (!address) return fail(PyExc_SystemError, "NULL bytes address");
    PyObject *value = *address;
    if (!value || !PyBytes_Check(value) || size < 0) {
        Py_CLEAR(*address); return fail(PyExc_SystemError, "invalid bytes resize");
    }
    Object *o = (Object *)value;
    /* CPython permits no-op resizes and resizing shared empty bytes. */
    if (o->as.text.size == size) return 0;
    if (!o->as.text.size) {
        *address = PyBytes_FromStringAndSize(NULL, size); Py_DECREF(value);
        if (!*address && PyErr_ExceptionMatches(PyExc_OverflowError)) PyErr_NoMemory();
        return *address ? 0 : -1;
    }
    if (Py_REFCNT(value) != 1) {
        Py_CLEAR(*address); return fail(PyExc_SystemError, "bytes resize requires a unique reference");
    }
    /* On every failure the caller loses its old reference, as in CPython. */
    char *data = size == PY_SSIZE_T_MAX ? NULL : realloc(o->as.text.data, (size_t)size + 1);
    if (!data) { Py_CLEAR(*address); PyErr_NoMemory(); return -1; }
    data[size] = '\0'; o->as.text.data = data; o->as.text.size = size;
    return 0;
}
static PyObject *sequence_new(PyTypeObject *type, Py_ssize_t n) {
    if (n < 0 || (size_t)n > SIZE_MAX / sizeof(PyObject *)) { fail(PyExc_OverflowError, "invalid sequence size"); return NULL; }
    Object *o = alloc_object(type); if (!o) return NULL;
    if (n) o->as.seq.items = calloc((size_t)n, sizeof(PyObject *));
    if (n && !o->as.seq.items) { Py_DECREF(o); return PyErr_NoMemory(); }
    o->as.seq.size = o->as.seq.capacity = n; return (PyObject *)o;
}
PyObject *PyList_New(Py_ssize_t n) { return sequence_new(&PyList_Type, n); }
PyObject *PyTuple_New(Py_ssize_t n) { return sequence_new(&PyTuple_Type, n); }
static int sequence_check(PyObject *o, PyTypeObject *t) {
    if (!o || Py_TYPE(o) != t) return fail(PyExc_TypeError, "incorrect sequence type");
    return 0;
}
static PyObject *sequence_get(PyObject *o, Py_ssize_t i, PyTypeObject *t) {
    if (sequence_check(o, t)) return NULL;
    Object *s = (Object *)o;
    if (i < 0 || i >= s->as.seq.size) { fail(PyExc_IndexError, "sequence index out of range"); return NULL; }
    return s->as.seq.items[i];
}
static int sequence_set(PyObject *o, Py_ssize_t i, PyObject *item, PyTypeObject *t) {
    if (sequence_check(o, t)) { Py_XDECREF(item); return -1; }
    Object *s = (Object *)o;
    if (i < 0 || i >= s->as.seq.size) { Py_XDECREF(item); return fail(PyExc_IndexError, "sequence index out of range"); }
    if (t == &PyTuple_Type && Py_REFCNT(o) != 1) { Py_XDECREF(item); return fail(PyExc_SystemError, "cannot modify a shared tuple"); }
    PyObject *old = s->as.seq.items[i]; s->as.seq.items[i] = item; Py_XDECREF(old); return 0;
}
Py_ssize_t PyList_Size(PyObject *o) { return sequence_check(o, &PyList_Type) ? -1 : ((Object *)o)->as.seq.size; }
Py_ssize_t PyTuple_Size(PyObject *o) { return sequence_check(o, &PyTuple_Type) ? -1 : ((Object *)o)->as.seq.size; }
PyObject *PyList_GetItem(PyObject *o, Py_ssize_t i) { return sequence_get(o, i, &PyList_Type); }
PyObject *PyTuple_GetItem(PyObject *o, Py_ssize_t i) { return sequence_get(o, i, &PyTuple_Type); }
int PyList_SetItem(PyObject *o, Py_ssize_t i, PyObject *v) { return sequence_set(o, i, v, &PyList_Type); }
int PyTuple_SetItem(PyObject *o, Py_ssize_t i, PyObject *v) { return sequence_set(o, i, v, &PyTuple_Type); }
void PyibCAPI_SequenceSetItem(PyObject *o, Py_ssize_t i, PyObject *v) { ((Object *)o)->as.seq.items[i] = v; }
PyObject **PyibCAPI_SequenceItems(PyObject *o) { return ((Object *)o)->as.seq.items; }
int pyib_capi_list_delitem(PyObject *o, Py_ssize_t i) {
    Object *s = (Object *)o;
    if (i < 0 || i >= s->as.seq.size) return fail(PyExc_IndexError, "list index out of range");
    PyObject *old = s->as.seq.items[i];
    memmove(s->as.seq.items + i, s->as.seq.items + i + 1, (size_t)(s->as.seq.size - i - 1) * sizeof(PyObject *));
    s->as.seq.size--; s->as.seq.items[s->as.seq.size] = NULL; Py_DECREF(old); return 0;
}
int pyib_capi_list_setslice(PyObject *o, Py_ssize_t start, Py_ssize_t stop,
                          Py_ssize_t step, Py_ssize_t count, PyObject *value) {
    /* Snapshot the input before mutation, including self-assignment and custom
     * iterators that mutate the target while being consumed. */
    PyObject *items = value ? PySequence_Tuple(value) : NULL;
    if (value && !items) return -1;
    Object *list = (Object *)o; Py_ssize_t size = list->as.seq.size;
    /* Unpacked bounds from general subscripting are normalized only after
     * consuming the replacement iterator, which can resize the target. */
    if (count < 0) {
        count = PySlice_AdjustIndices(size, &start, &stop, step);
        if (count < 0) { Py_XDECREF(items); return -1; }
        if (step == 1 && stop < start) stop = start;
    } else if (step == 1) {
        if (start > size) start = size;
        if (stop > size) stop = size;
        if (stop < start) stop = start;
        count = stop - start;
    }
    Py_ssize_t added = items ? PyTuple_Size(items) : 0;
    if (step != 1 && items && added != count) {
        Py_DECREF(items); return fail(PyExc_ValueError, "extended slice replacement has the wrong length");
    }
    if (added > PY_SSIZE_T_MAX - (size - count) ||
        (size_t)(size - count + added) > SIZE_MAX / sizeof(PyObject *)) {
        Py_XDECREF(items); PyErr_NoMemory(); return -1;
    }
    Py_ssize_t n = size - count + added;
    PyObject **updated = n ? malloc((size_t)n * sizeof(PyObject *)) : NULL;
    if (n && !updated) { Py_XDECREF(items); PyErr_NoMemory(); return -1; }
    PyObject **old = list->as.seq.items;
    if (step == 1) {
        if (start) memcpy(updated, old, (size_t)start * sizeof(PyObject *));
        for (Py_ssize_t i = 0; i < added; i++) updated[start + i] = Py_NewRef(PyTuple_GET_ITEM(items, i));
        if (size > stop) memcpy(updated + start + added, old + stop, (size_t)(size - stop) * sizeof(PyObject *));
    } else if (items) {
        if (size) memcpy(updated, old, (size_t)size * sizeof(PyObject *));
        Py_ssize_t pos = start;
        for (Py_ssize_t i = 0; i < count; i++) { updated[pos] = Py_NewRef(PyTuple_GET_ITEM(items, i)); if (i + 1 < count) pos += step; }
    } else {
        Py_ssize_t low = step > 0 || !count ? start : start + (count - 1) * step;
        Py_ssize_t stride = step > 0 ? step : -step;
        Py_ssize_t high = !count ? low : step > 0 ? start + (count - 1) * step : start;
        for (Py_ssize_t i = 0, j = 0; i < size; i++)
            if (!count || i < low || i > high || (i - low) % stride) updated[j++] = old[i];
    }
    /* Publish a complete valid container before releasing replaced items,
     * whose destructors can reenter and inspect or mutate this list. */
    list->as.seq.items = updated; list->as.seq.size = list->as.seq.capacity = n;
    Py_ssize_t pos = start;
    for (Py_ssize_t i = 0; i < count; i++) { Py_DECREF(old[pos]); if (i + 1 < count) pos += step; }
    free(old); Py_XDECREF(items); return 0;
}
int PyList_Append(PyObject *o, PyObject *item) {
    if (sequence_check(o, &PyList_Type)) return -1;
    if (!item) return fail(PyExc_SystemError, "NULL list item");
    Object *s = (Object *)o;
    if (s->as.seq.size == s->as.seq.capacity) {
        if (s->as.seq.capacity > (PY_SSIZE_T_MAX / (Py_ssize_t)sizeof(PyObject *) - 8) / 2) return (PyErr_NoMemory(), -1);
        Py_ssize_t cap = s->as.seq.capacity * 2 + 8;
        void *items = realloc(s->as.seq.items, (size_t)cap * sizeof(PyObject *));
        if (!items) return (PyErr_NoMemory(), -1);
        s->as.seq.items = items; s->as.seq.capacity = cap;
    }
    s->as.seq.items[s->as.seq.size++] = Py_NewRef(item); return 0;
}
PyObject *PyTuple_Pack(Py_ssize_t n, ...) {
    PyObject *o = PyTuple_New(n); if (!o) return NULL;
    va_list ap; va_start(ap, n);
    for (Py_ssize_t i = 0; i < n; i++) {
        PyObject *v = va_arg(ap, PyObject *);
        if (!v) { va_end(ap); Py_DECREF(o); fail(PyExc_SystemError, "NULL tuple item"); return NULL; }
        ((Object *)o)->as.seq.items[i] = Py_NewRef(v);
    }
    va_end(ap); return o;
}
/* Compare an exact bounded integer to a float without rounding the integer. */
static int integer_float_compare(PyObject *integer, double real) {
    int negative = integer_negative(integer); uint64_t magnitude = integer_magnitude(integer);
    if (real < 0 && !negative) return 1;
    if (real >= 0 && negative) return -1;
    double absolute = fabs(real); int order;
    if (absolute >= 0x1p64 || isinf(absolute)) order = -1;
    else {
        uint64_t whole = (uint64_t)absolute;
        order = magnitude < whole ? -1 : magnitude > whole ? 1 : trunc(absolute) != absolute ? -1 : 0;
    }
    return negative ? -order : order;
}
static int ordered_result(int order, int op) {
    switch (op) {
    case Py_LT: return order < 0; case Py_LE: return order <= 0;
    case Py_EQ: return order == 0; case Py_NE: return order != 0;
    case Py_GT: return order > 0; default: return order >= 0;
    }
}
static _Thread_local int comparison_depth;
static PyObject *builtin_compare(PyObject *a, PyObject *b, int op) {
    int order = 0;
    if ((PyLong_Check(a) && integer_valid(a)) || (PyLong_Check(b) && integer_valid(b))) return NULL;
    if ((PyLong_Check(a) || PyFloat_Check(a)) && (PyLong_Check(b) || PyFloat_Check(b))) {
        if ((PyFloat_Check(a) && isnan(PyFloat_AsDouble(a))) || (PyFloat_Check(b) && isnan(PyFloat_AsDouble(b))))
            return PyBool_FromLong(op == Py_NE);
        if (PyLong_Check(a) && PyLong_Check(b)) {
            int x = integer_negative(a), y = integer_negative(b);
            uint64_t u = integer_magnitude(a), v = integer_magnitude(b);
            order = x != y ? (x ? -1 : 1) : (u < v ? -1 : u > v ? 1 : 0) * (x ? -1 : 1);
        } else if (PyLong_Check(a)) order = integer_float_compare(a, PyFloat_AsDouble(b));
        else if (PyLong_Check(b)) order = -integer_float_compare(b, PyFloat_AsDouble(a));
        else { double x = PyFloat_AsDouble(a), y = PyFloat_AsDouble(b); order = x < y ? -1 : x > y ? 1 : 0; }
    } else if (PyUnicode_Check(a) && PyUnicode_Check(b)) {
        order = PyUnicode_Compare(a, b);
    } else if (PyBytes_Check(a) && PyBytes_Check(b)) {
        Object *x = (Object *)a, *y = (Object *)b;
        Py_ssize_t n = x->as.text.size < y->as.text.size ? x->as.text.size : y->as.text.size;
        order = memcmp(x->as.text.data, y->as.text.data, (size_t)n);
        if (!order) order = x->as.text.size < y->as.text.size ? -1 : x->as.text.size > y->as.text.size ? 1 : 0;
    } else if ((PyList_Check(a) && PyList_Check(b)) || (PyTuple_Check(a) && PyTuple_Check(b))) {
        Object *x = (Object *)a, *y = (Object *)b;
        Py_ssize_t n = x->as.seq.size < y->as.seq.size ? x->as.seq.size : y->as.seq.size;
        for (Py_ssize_t i = 0; i < n; i++) {
            PyObject *left = Py_NewRef(x->as.seq.items[i]), *right = Py_NewRef(y->as.seq.items[i]);
            int eq = PyObject_RichCompareBool(left, right, Py_EQ);
            if (eq < 0) { Py_DECREF(left); Py_DECREF(right); return NULL; }
            if (!eq) {
                PyObject *result = op == Py_EQ || op == Py_NE ? PyBool_FromLong(op == Py_NE) : PyObject_RichCompare(left, right, op);
                Py_DECREF(left); Py_DECREF(right); return result;
            }
            Py_DECREF(left); Py_DECREF(right);
            /* A comparison callback can shrink either container. */
            n = x->as.seq.size < y->as.seq.size ? x->as.seq.size : y->as.seq.size;
        }
        order = x->as.seq.size < y->as.seq.size ? -1 : x->as.seq.size > y->as.seq.size ? 1 : 0;
    } else if (PyDict_Check(a) && PyDict_Check(b) && (op == Py_EQ || op == Py_NE)) {
        int eq = a == b || PyDict_Size(a) == PyDict_Size(b);
        Py_ssize_t pos = 0; PyObject *key, *value;
        while (eq && a != b && PyDict_Next(a, &pos, &key, &value)) {
            Py_INCREF(key); Py_INCREF(value);
            PyObject *other = PyDict_GetItemWithError(b, key); Py_XINCREF(other);
            eq = other ? PyObject_RichCompareBool(value, other, Py_EQ) : 0;
            Py_XDECREF(other); Py_DECREF(key); Py_DECREF(value);
            if (eq < 0 || PyErr_Occurred()) return NULL;
        }
        return PyBool_FromLong(op == Py_EQ ? eq : !eq);
    } else {
        if (op == Py_EQ || op == Py_NE) return PyBool_FromLong(op == Py_EQ ? a == b : a != b);
        fail(PyExc_TypeError, "objects do not support ordering"); return NULL;
    }
    return PyBool_FromLong(ordered_result(order, op));
}
PyObject *PyObject_RichCompare(PyObject *a, PyObject *b, int op) {
    if (!a || !b || op < Py_LT || op > Py_GE) { fail(PyExc_SystemError, "invalid comparison operands or operation"); return NULL; }
    if (comparison_depth >= 128) { fail(PyExc_RecursionError, "maximum C API comparison depth exceeded"); return NULL; }
    comparison_depth++;
    richcmpfunc left = Py_TYPE(a)->tp_richcompare, right = Py_TYPE(b)->tp_richcompare;
    const int swapped[] = {Py_GT, Py_GE, Py_EQ, Py_NE, Py_LT, Py_LE};
    int tried_right = right && Py_TYPE(a) != Py_TYPE(b) && PyType_IsSubtype(Py_TYPE(b), Py_TYPE(a));
    PyObject *result = NULL;
    if (tried_right) {
        result = pyib_capi_checked_result(right(b, a, swapped[op]));
        if (!result || result != Py_NotImplemented) goto done;
        Py_CLEAR(result);
    }
    if (left) {
        result = pyib_capi_checked_result(left(a, b, op));
        if (!result || result != Py_NotImplemented) goto done;
        Py_CLEAR(result);
    }
    if (right && !tried_right) {
        result = pyib_capi_checked_result(right(b, a, swapped[op]));
        if (!result || result != Py_NotImplemented) goto done;
        Py_CLEAR(result);
    }
    result = builtin_compare(a, b, op);
 done:
    comparison_depth--; return result;
}
int PyObject_RichCompareBool(PyObject *a, PyObject *b, int op) {
    if (a && a == b && (op == Py_EQ || op == Py_NE)) return op == Py_EQ;
    PyObject *result = PyObject_RichCompare(a, b, op); if (!result) return -1;
    int truth = PyObject_IsTrue(result); Py_DECREF(result); return truth;
}
static _Thread_local int hash_depth;
Py_hash_t PyObject_Hash(PyObject *o) {
    if (!o) return fail(PyExc_SystemError, "NULL hash operand");
    if (Py_TYPE(o)->tp_hash) {
        Py_hash_t result = Py_TYPE(o)->tp_hash(o);
        if (result == -1 && !PyErr_Occurred()) fail(PyExc_SystemError, "hash callback failed without an exception");
        return result;
    }
    if (PyLong_Check(o)) {
        if (integer_valid(o)) return -1;
        const uint64_t modulus = sizeof(Py_hash_t) >= 8 ? ((UINT64_C(1) << 61) - 1) : ((UINT64_C(1) << 31) - 1);
        Py_hash_t hash = (Py_hash_t)(integer_magnitude(o) % modulus); if (integer_negative(o)) hash = -hash;
        return hash == -1 ? -2 : hash;
    }
    if (PyFloat_Check(o)) return _Py_HashDouble(o, PyFloat_AsDouble(o));
    if (PyUnicode_Check(o)) return pyib_capi_unicode_hash(o);
    if (PyBytes_Check(o)) return _Py_HashBytes(((Object *)o)->as.text.data, ((Object *)o)->as.text.size);
    if (PyTuple_Check(o)) {
        if (hash_depth >= 128) return fail(PyExc_RecursionError, "maximum C API hash depth exceeded");
        hash_depth++; uint64_t hash = UINT64_C(0x345678);
        for (Py_ssize_t i = 0; i < PyTuple_Size(o); i++) {
            Py_hash_t part = PyObject_Hash(PyTuple_GET_ITEM(o, i));
            if (part == -1) { hash_depth--; return -1; }
            hash = (hash ^ (uint64_t)part) * UINT64_C(1000003);
        }
        hash ^= (uint64_t)PyTuple_Size(o); hash_depth--;
        Py_hash_t result = (Py_hash_t)hash; return result == -1 ? -2 : result;
    }
    if (PyList_Check(o) || PyDict_Check(o) || PyMemoryView_Check(o)) return PyObject_HashNotImplemented(o);
    return _Py_HashPointer(o);
}
PyObject *PyDict_New(void) { return (PyObject *)alloc_object(&PyDict_Type); }
Py_ssize_t PyDict_Size(PyObject *o) {
    if (!PyDict_Check(o)) return fail(PyExc_TypeError, "expected dict");
    return ((Object *)o)->as.dict.size;
}
static Py_ssize_t dict_find_hash(PyObject *o, PyObject *key, Py_hash_t hash) {
    Object *d = (Object *)o;
    for (Py_ssize_t i = 0; i < d->as.dict.size; i++) {
        if (d->as.dict.hashes[i] != hash) continue;
        PyObject *candidate = Py_NewRef(d->as.dict.keys[i]);
        int eq = PyObject_RichCompareBool(candidate, key, Py_EQ);
        int unchanged = i < d->as.dict.size && d->as.dict.keys[i] == candidate;
        Py_DECREF(candidate);
        if (eq < 0) return -2;
        if (!unchanged) { i = -1; continue; }
        if (eq) return i;
    }
    return -1;
}
static Py_ssize_t dict_find(PyObject *o, PyObject *key) {
    if (!o || !PyDict_Check(o)) { fail(PyExc_TypeError, "expected dict"); return -2; }
    Py_hash_t hash = PyObject_Hash(key); if (hash == -1) return -2;
    return dict_find_hash(o, key, hash);
}
static PyObject *dict_set_hash(PyObject *o, PyObject *key, PyObject *value, Py_hash_t hash, int replace) {
    Py_ssize_t i = dict_find_hash(o, key, hash);
    if (i == -2) return NULL;
    Object *d = (Object *)o;
    if (i >= 0) {
        if (!replace) return d->as.dict.values[i];
        PyObject *old = d->as.dict.values[i]; d->as.dict.values[i] = Py_NewRef(value); Py_DECREF(old); return value;
    }
    Py_ssize_t n = d->as.dict.size;
    if ((size_t)n >= SIZE_MAX / sizeof(PyObject *) - 1) return PyErr_NoMemory();
    void *keys = realloc(d->as.dict.keys, ((size_t)n + 1) * sizeof(PyObject *));
    if (!keys) return PyErr_NoMemory();
    d->as.dict.keys = keys;
    void *values = realloc(d->as.dict.values, ((size_t)n + 1) * sizeof(PyObject *));
    if (!values) return PyErr_NoMemory();
    d->as.dict.values = values;
    void *hashes = realloc(d->as.dict.hashes, ((size_t)n + 1) * sizeof(Py_hash_t));
    if (!hashes) return PyErr_NoMemory();
    d->as.dict.hashes = hashes; d->as.dict.hashes[n] = hash;
    d->as.dict.keys[n] = Py_NewRef(key); d->as.dict.values[n] = Py_NewRef(value);
    d->as.dict.size++; d->as.dict.keys_version++; return value;
}
static PyObject *dict_set(PyObject *o, PyObject *key, PyObject *value, int replace) {
    if (!key || !value) { fail(PyExc_SystemError, "NULL dictionary key or value"); return NULL; }
    if (!o || !PyDict_Check(o)) { fail(PyExc_TypeError, "expected dict"); return NULL; }
    /* Callbacks may clear the container from which borrowed operands came. */
    Py_INCREF(key); Py_INCREF(value);
    Py_hash_t hash = PyObject_Hash(key);
    PyObject *result = hash == -1 ? NULL : dict_set_hash(o, key, value, hash, replace);
    Py_DECREF(key); Py_DECREF(value); return result;
}
int PyDict_SetItem(PyObject *o, PyObject *key, PyObject *value) { return dict_set(o, key, value, 1) ? 0 : -1; }
PyObject *PyDict_SetDefault(PyObject *o, PyObject *key, PyObject *value) { return dict_set(o, key, value, 0); }
/* The exact-dict path reuses stored hashes; it must not invoke tp_hash again. */
int pyib_capi_dict_merge(PyObject *target, PyObject *source, int replace) {
    if (target == source) return 0;
    Object *from = (Object *)source, *to = (Object *)target;
    if (!from->as.dict.size) return 0;
    if (!to->as.dict.size) {
        /* No key equality callbacks run when cloning into an empty target. */
        PyObject *copy = PyDict_Copy(source); if (!copy) return -1;
        uint64_t version = to->as.dict.keys_version + 1;
        free(to->as.dict.keys); free(to->as.dict.values); free(to->as.dict.hashes);
        to->as.dict = ((Object *)copy)->as.dict; to->as.dict.keys_version = version;
        memset(&((Object *)copy)->as.dict, 0, sizeof(to->as.dict)); Py_DECREF(copy); return 0;
    }
    uint64_t version = from->as.dict.keys_version;
    for (Py_ssize_t i = 0; i < from->as.dict.size; i++) {
        PyObject *key = Py_NewRef(from->as.dict.keys[i]), *value = Py_NewRef(from->as.dict.values[i]);
        Py_hash_t hash = from->as.dict.hashes[i];
        int success = dict_set_hash(target, key, value, hash, replace) != NULL;
        Py_DECREF(key); Py_DECREF(value);
        if (!success) return -1;
        if (from->as.dict.keys_version != version) return fail(PyExc_RuntimeError, "dictionary keys changed during update");
    }
    return 0;
}
PyObject *PyDict_GetItemWithError(PyObject *o, PyObject *key) {
    Py_ssize_t i = dict_find(o, key); return i < 0 ? NULL : ((Object *)o)->as.dict.values[i];
}
PyObject *PyDict_GetItem(PyObject *o, PyObject *key) {
    if (!o || !PyDict_Check(o)) return NULL;
    /* The legacy API suppresses hashing errors before saving the caller's
     * error indicator. CPython also loses a pending error in this path. */
    Py_hash_t hash = PyObject_Hash(key);
    if (hash == -1) { PyErr_Clear(); return NULL; }
    PyObject *t, *v, *tb; PyErr_Fetch(&t, &v, &tb);
    Py_ssize_t i = dict_find_hash(o, key, hash);
    PyObject *result = i < 0 ? NULL : ((Object *)o)->as.dict.values[i];
    PyErr_Restore(t, v, tb); return result;
}
int PyDict_Contains(PyObject *o, PyObject *key) {
    Py_ssize_t i = dict_find(o, key); return i == -2 ? -1 : i >= 0;
}
static PyObject *dict_remove(PyObject *o, Py_ssize_t i) {
    Object *d = (Object *)o; PyObject *old_key = d->as.dict.keys[i], *old_value = d->as.dict.values[i];
    size_t tail = (size_t)(d->as.dict.size - i - 1) * sizeof(PyObject *);
    memmove(d->as.dict.keys + i, d->as.dict.keys + i + 1, tail);
    memmove(d->as.dict.values + i, d->as.dict.values + i + 1, tail);
    memmove(d->as.dict.hashes + i, d->as.dict.hashes + i + 1, (size_t)(d->as.dict.size - i - 1) * sizeof(Py_hash_t));
    d->as.dict.size--; d->as.dict.keys_version++; Py_DECREF(old_key); return old_value;
}
int PyDict_DelItem(PyObject *o, PyObject *key) {
    Py_ssize_t i = dict_find(o, key);
    if (i < 0) return i == -2 ? -1 : (PyErr_SetObject(PyExc_KeyError, key), -1);
    Py_DECREF(dict_remove(o, i)); return 0;
}
PyObject *_PyDict_Pop(PyObject *o, PyObject *key, PyObject *fallback) {
    if (!o || !PyDict_Check(o) || !key) { PyErr_BadInternalCall(); return NULL; }
    /* Empty dictionaries do not hash the requested key in CPython. */
    if (!((Object *)o)->as.dict.size) {
        if (fallback) return Py_NewRef(fallback);
        PyErr_SetObject(PyExc_KeyError, key); return NULL;
    }
    Py_INCREF(key);
    Py_ssize_t i = dict_find(o, key);
    PyObject *result = i >= 0 ? dict_remove(o, i) : NULL;
    if (i == -1) {
        if (fallback) result = Py_NewRef(fallback);
        else PyErr_SetObject(PyExc_KeyError, key);
    }
    Py_DECREF(key); return result;
}
int PyDict_DelItemString(PyObject *o, const char *text) {
    PyObject *key = PyUnicode_FromString(text); if (!key) return -1;
    int result = PyDict_DelItem(o, key); Py_DECREF(key); return result;
}
void PyDict_Clear(PyObject *o) {
    if (!o || !PyDict_Check(o)) return;
    Object *d = (Object *)o;
    PyObject **keys = d->as.dict.keys, **values = d->as.dict.values; Py_ssize_t n = d->as.dict.size;
    Py_hash_t *hashes = d->as.dict.hashes;
    uint64_t version = d->as.dict.keys_version + 1;
    memset(&d->as.dict, 0, sizeof(d->as.dict)); d->as.dict.keys_version = version;
    for (Py_ssize_t i = 0; i < n; i++) { Py_DECREF(keys[i]); Py_DECREF(values[i]); }
    free(keys); free(values); free(hashes);
}
PyObject *PyDict_Copy(PyObject *o) {
    if (!o || !PyDict_Check(o)) { fail(PyExc_TypeError, "expected dict"); return NULL; }
    PyObject *copy = PyDict_New(); if (!copy) return NULL;
    Object *from = (Object *)o, *to = (Object *)copy; Py_ssize_t n = from->as.dict.size;
    if (n) {
        to->as.dict.keys = malloc((size_t)n * sizeof(PyObject *));
        to->as.dict.values = malloc((size_t)n * sizeof(PyObject *));
        to->as.dict.hashes = malloc((size_t)n * sizeof(Py_hash_t));
        if (!to->as.dict.keys || !to->as.dict.values || !to->as.dict.hashes) { Py_DECREF(copy); return PyErr_NoMemory(); }
        for (Py_ssize_t i = 0; i < n; i++) {
            to->as.dict.keys[i] = Py_NewRef(from->as.dict.keys[i]); to->as.dict.values[i] = Py_NewRef(from->as.dict.values[i]);
            to->as.dict.hashes[i] = from->as.dict.hashes[i];
        }
        to->as.dict.size = n;
    }
    return copy;
}
static PyObject *dict_list(PyObject *o, int kind) {
    Py_ssize_t n = PyDict_Size(o); if (n < 0) return NULL;
    PyObject *result = PyList_New(n); if (!result) return NULL;
    Object *d = (Object *)o;
    for (Py_ssize_t i = 0; i < n; i++) {
        PyObject *item = kind == 2 ? PyTuple_Pack(2, d->as.dict.keys[i], d->as.dict.values[i]) :
            Py_NewRef(kind ? d->as.dict.values[i] : d->as.dict.keys[i]);
        if (!item) { Py_DECREF(result); return NULL; }
        PyList_SET_ITEM(result, i, item);
    }
    return result;
}
PyObject *PyDict_Keys(PyObject *o) { return dict_list(o, 0); }
PyObject *PyDict_Values(PyObject *o) { return dict_list(o, 1); }
PyObject *PyDict_Items(PyObject *o) { return dict_list(o, 2); }
int PyDict_SetItemString(PyObject *o, const char *s, PyObject *v) {
    PyObject *key = PyUnicode_FromString(s); if (!key) return -1;
    int result = PyDict_SetItem(o, key, v); Py_DECREF(key); return result;
}
PyObject *PyDict_GetItemString(PyObject *o, const char *s) {
    PyObject *t, *v, *tb; PyErr_Fetch(&t, &v, &tb);
    PyObject *key = PyUnicode_FromString(s);
    PyObject *result = key ? PyDict_GetItemWithError(o, key) : NULL;
    Py_XDECREF(key); PyErr_Restore(t, v, tb); return result;
}
int PyDict_Next(PyObject *o, Py_ssize_t *pos, PyObject **key, PyObject **value) {
    if (!PyDict_Check(o) || *pos < 0 || *pos >= ((Object *)o)->as.dict.size) return 0;
    Object *d = (Object *)o;
    if (key) *key = d->as.dict.keys[*pos];
    if (value) *value = d->as.dict.values[*pos];
    (*pos)++; return 1;
}
Py_ssize_t PyObject_Size(PyObject *o) {
    if (o && PyMemoryView_Check(o)) {
        Py_buffer *v = PyMemoryView_GET_BUFFER(o);
        if (!v->ndim) return fail(PyExc_TypeError, "0-d memoryview has no length");
        return v->shape[0];
    }
    if (PyList_Check(o) || PyTuple_Check(o)) return ((Object *)o)->as.seq.size;
    if (PyDict_Check(o)) return PyDict_Size(o);
    if (PyUnicode_Check(o)) return PyUnicode_GetLength(o);
    if (PyBytes_Check(o)) return PyBytes_Size(o);
    if (o && Py_TYPE(o)->tp_as_sequence && Py_TYPE(o)->tp_as_sequence->sq_length)
        return pyib_capi_checked_length(o, Py_TYPE(o)->tp_as_sequence->sq_length);
    if (o && Py_TYPE(o)->tp_as_mapping && Py_TYPE(o)->tp_as_mapping->mp_length)
        return pyib_capi_checked_length(o, Py_TYPE(o)->tp_as_mapping->mp_length);
    return fail(PyExc_TypeError, "object has no length");
}
int PyObject_IsTrue(PyObject *o) {
    if (!o) return fail(PyExc_SystemError, "NULL truth operand");
    if (o == Py_None || o == Py_False) return 0;
    if (PyLong_Check(o)) return integer_valid(o) ? -1 : integer_magnitude(o) != 0;
    if (PyFloat_Check(o)) return PyFloat_AsDouble(o) != 0;
    if (Py_TYPE(o)->tp_as_number && Py_TYPE(o)->tp_as_number->nb_bool) {
        int result = Py_TYPE(o)->tp_as_number->nb_bool(o);
        if (result < 0) { if (!PyErr_Occurred()) fail(PyExc_SystemError, "truth callback failed without an exception"); return -1; }
        if (PyErr_Occurred()) return fail(PyExc_SystemError, "truth callback returned with an exception");
        return result != 0;
    }
    if (PyList_Check(o) || PyTuple_Check(o) || PyDict_Check(o) || PyUnicode_Check(o) || PyBytes_Check(o) || PyMemoryView_Check(o)) {
        Py_ssize_t n = PyObject_Size(o); return n < 0 ? -1 : n != 0;
    }
    lenfunc length = Py_TYPE(o)->tp_as_mapping ? Py_TYPE(o)->tp_as_mapping->mp_length : NULL;
    if (!length && Py_TYPE(o)->tp_as_sequence) length = Py_TYPE(o)->tp_as_sequence->sq_length;
    if (length) { Py_ssize_t n = pyib_capi_checked_length(o, length); return n < 0 ? -1 : n != 0; }
    return 1;
}
PyObject *PyModule_GetDict(PyObject *o) {
    if (!PyModule_Check(o)) { fail(PyExc_TypeError, "expected module"); return NULL; }
    return ((Object *)o)->as.module.dict;
}
void *PyModule_GetState(PyObject *o) {
    if (!PyModule_Check(o)) { fail(PyExc_TypeError, "expected module"); return NULL; }
    return ((Object *)o)->as.module.state;
}
PyObject *PyObject_GetAttr(PyObject *o, PyObject *name) {
    if (!o) { fail(PyExc_SystemError, "NULL attribute receiver"); return NULL; }
    if (PyModule_Check(o)) {
        Py_ssize_t size; const char *text = PyUnicode_AsUTF8AndSize(name, &size); if (!text) return NULL;
        if (memchr(text, 0, (size_t)size)) { fail(PyExc_AttributeError, "attribute name contains NUL"); return NULL; }
        PyObject *value = PyDict_GetItemString(PyModule_GetDict(o), text);
        if (!value) { PyErr_Format(PyExc_AttributeError, "module has no attribute '%s'", text); return NULL; }
        return Py_NewRef(value);
    }
    getattrofunc get = Py_TYPE(o)->tp_getattro;
    return pyib_capi_checked_result(get ? get(o, name) : PyObject_GenericGetAttr(o, name));
}
int PyObject_SetAttr(PyObject *o, PyObject *name, PyObject *value) {
    if (!o) return fail(PyExc_SystemError, "NULL attribute receiver");
    if (PyModule_Check(o)) {
        if (!value) return fail(PyExc_NotImplementedError, "module attribute deletion is not supported");
        if (!PyUnicode_Check(name)) return fail(PyExc_TypeError, "attribute name must be str");
        return PyDict_SetItem(PyModule_GetDict(o), name, value);
    }
    setattrofunc set = Py_TYPE(o)->tp_setattro;
    return set ? set(o, name, value) : PyObject_GenericSetAttr(o, name, value);
}
PyObject *PyObject_GetAttrString(PyObject *o, const char *text) {
    PyObject *name = PyUnicode_FromString(text); if (!name) return NULL;
    PyObject *result = PyObject_GetAttr(o, name); Py_DECREF(name); return result;
}
int PyObject_SetAttrString(PyObject *o, const char *text, PyObject *value) {
    PyObject *name = PyUnicode_FromString(text); if (!name) return -1;
    int result = PyObject_SetAttr(o, name, value); Py_DECREF(name); return result;
}
int PyObject_DelAttrString(PyObject *o, const char *text) { return PyObject_SetAttrString(o, text, NULL); }
int PyModule_AddObjectRef(PyObject *o, const char *name, PyObject *v) { return PyObject_SetAttrString(o, name, v); }
int PyModule_AddObject(PyObject *o, const char *name, PyObject *v) {
    int result = PyModule_AddObjectRef(o, name, v); if (!result) Py_DECREF(v); return result;
}
int PyModule_AddIntConstant(PyObject *o, const char *name, long v) {
    PyObject *item = PyLong_FromLong(v); if (!item) return -1;
    int result = PyModule_AddObjectRef(o, name, item); Py_DECREF(item); return result;
}
int PyModule_AddStringConstant(PyObject *o, const char *name, const char *v) {
    PyObject *item = PyUnicode_FromString(v); if (!item) return -1;
    int result = PyModule_AddObjectRef(o, name, item); Py_DECREF(item); return result;
}
static int validate_module_def(PyModuleDef *def, int multiphase) {
    if (!def || !def->m_name) return fail(PyExc_SystemError, "invalid module definition");
    if (def->m_traverse || def->m_clear)
        return fail(PyExc_NotImplementedError, "pyib C API does not support module GC callbacks");
    if (!multiphase && def->m_slots)
        return fail(PyExc_SystemError, "PyModule_Create cannot use module slots");
    if (multiphase && def->m_size < 0)
        return fail(PyExc_SystemError, "multi-phase modules require nonnegative state size");
    for (PyModuleDef_Slot *slot = def->m_slots; slot && slot->slot; slot++) {
        if (slot->slot == Py_mod_create)
            return fail(PyExc_NotImplementedError, "custom module creation is not supported");
        if (slot->slot == Py_mod_exec) {
            if (!slot->value) return fail(PyExc_SystemError, "NULL module execution callback");
        } else if (slot->slot == Py_mod_multiple_interpreters) {
            /* Declarations are accepted as metadata in our single runtime.
             * They do not enable CPython interpreters or a GIL. */
            if (slot->value != Py_MOD_MULTIPLE_INTERPRETERS_NOT_SUPPORTED &&
                slot->value != Py_MOD_MULTIPLE_INTERPRETERS_SUPPORTED &&
                slot->value != Py_MOD_PER_INTERPRETER_GIL_SUPPORTED)
                return fail(PyExc_SystemError, "invalid multiple-interpreter declaration");
        } else return fail(PyExc_NotImplementedError, "unsupported module slot");
    }
    for (PyMethodDef *m = def->m_methods; m && m->ml_name; m++)
        if (!pyib_capi_valid_method(m)) return -1;
    return 0;
}
PyObject *PyModuleDef_Init(PyModuleDef *def) {
    if (!def) { fail(PyExc_SystemError, "NULL module definition"); return NULL; }
    /* Definitions and their method/slot tables have static storage duration. */
    Py_SET_REFCNT(def, IMMORTAL); Py_SET_TYPE(def, &PyModuleDef_Type);
    return (PyObject *)def;
}
static void discard_module(PyObject *module) {
    PyObject *type, *value, *traceback;
    PyErr_Fetch(&type, &value, &traceback);
    Py_CLEAR(((Object *)module)->as.module.dict);
    Py_DECREF(module);
    PyErr_Restore(type, value, traceback);
}
static PyObject *create_module(PyModuleDef *def, const char *name) {
    Object *o = alloc_object(&PyModule_Type); if (!o) return NULL;
    o->as.module.def = def; o->as.module.dict = PyDict_New();
    if (!o->as.module.dict) { Py_DECREF(o); return NULL; }
    if (def->m_size > 0) {
        o->as.module.state = calloc(1, (size_t)def->m_size);
        if (!o->as.module.state) { Py_DECREF(o); return PyErr_NoMemory(); }
    }
    if (PyModule_AddStringConstant((PyObject *)o, "__name__", name) ||
        (def->m_doc ? PyModule_AddStringConstant((PyObject *)o, "__doc__", def->m_doc) :
                         PyModule_AddObjectRef((PyObject *)o, "__doc__", Py_None))) {
        discard_module((PyObject *)o); return NULL;
    }
    for (PyMethodDef *m = def->m_methods; m && m->ml_name; m++) {
        PyObject *method = PyCFunction_NewEx(m, (PyObject *)o, NULL);
        if (!method) { discard_module((PyObject *)o); return NULL; }
        int status = PyModule_AddObjectRef((PyObject *)o, m->ml_name, method); Py_DECREF(method);
        if (status) {
            discard_module((PyObject *)o); return NULL;
        }
    }
    return (PyObject *)o;
}
PyObject *PyModule_Create(PyModuleDef *def) {
    if (validate_module_def(def, 0)) return NULL;
    return create_module(def, def->m_name);
}
static PyObject *initialize_module(PyObject *initialized, const char *name) {
    if (!initialized) return NULL;
    if (PyModule_Check(initialized)) return initialized;
    if (!Py_IS_TYPE(initialized, &PyModuleDef_Type)) {
        Py_DECREF(initialized);
        fail(PyExc_SystemError, "native initializer must return a module or initialized definition");
        return NULL;
    }
    PyModuleDef *def = (PyModuleDef *)initialized;
    if (validate_module_def(def, 1)) return NULL;
    PyObject *module = create_module(def, name);
    if (!module) return NULL;
    for (PyModuleDef_Slot *slot = def->m_slots; slot && slot->slot; slot++) {
        if (slot->slot != Py_mod_exec) continue;
        int (*execute)(PyObject *) = (int (*)(PyObject *))slot->value;
        int status = execute(module);
        if (status || PyErr_Occurred()) {
            if (!status || !PyErr_Occurred())
                PyErr_SetString(PyExc_SystemError, "inconsistent module execution result and exception");
            discard_module(module); return NULL;
        }
    }
    return module;
}
PyObject *pyib_capi_checked_result(PyObject *result) {
    if (!result && !PyErr_Occurred()) PyErr_SetString(PyExc_SystemError, "C extension returned NULL without an exception");
    else if (result && PyErr_Occurred()) { Py_DECREF(result); result = NULL; PyErr_SetString(PyExc_SystemError, "C extension returned a value with an exception set"); }
    return result;
}
PyObject *PyObject_CallObject(PyObject *o, PyObject *args) {
    return PyObject_Call(o, args, NULL);
}
PyObject *PyObject_Call(PyObject *o, PyObject *args, PyObject *kwargs) {
    if (!o) { fail(PyExc_TypeError, "NULL callable"); return NULL; }
    if (kwargs) {
        if (!PyDict_Check(kwargs)) { fail(PyExc_TypeError, "call keywords must be a dictionary"); return NULL; }
        Py_ssize_t position = 0; PyObject *key;
        while (PyDict_Next(kwargs, &position, &key, NULL)) {
            if (!PyUnicode_Check(key)) { fail(PyExc_TypeError, "keywords must be strings"); return NULL; }
        }
    }
    PyObject *empty = NULL;
    if (!args) { empty = PyTuple_New(0); args = empty; if (!args) return NULL; }
    if (!PyTuple_Check(args)) { Py_XDECREF(empty); fail(PyExc_TypeError, "call arguments must be a tuple"); return NULL; }
    if (PyType_Check(o) || Py_TYPE(o)->tp_call) {
        PyObject *result = PyType_Check(o) ? pyib_capi_type_call((PyTypeObject *)o, args, kwargs) : Py_TYPE(o)->tp_call(o, args, kwargs);
        Py_XDECREF(empty); return pyib_capi_checked_result(result);
    }
    if (!Py_IS_TYPE(o, &PyCFunction_Type)) { Py_XDECREF(empty); fail(PyExc_TypeError, "object is not callable"); return NULL; }
    Object *m = (Object *)o; Py_ssize_t n = PyTuple_Size(args);
    PyObject *result = NULL;
    if (m->as.method.flags & METH_FASTCALL) {
        result = pyib_capi_fast_call(m->as.method.function, m->as.method.self, args, kwargs, m->as.method.flags & METH_KEYWORDS);
    } else if (m->as.method.flags == (METH_VARARGS | METH_KEYWORDS)) {
        PyCFunctionWithKeywords function = (PyCFunctionWithKeywords)(void (*)(void))m->as.method.function;
        result = function(m->as.method.self, args, kwargs);
    } else if (kwargs && PyDict_Size(kwargs)) {
        fail(PyExc_TypeError, "function takes no keyword arguments");
    } else if (m->as.method.flags == METH_NOARGS) {
        if (n) fail(PyExc_TypeError, "function takes no arguments");
        else result = m->as.method.function(m->as.method.self, NULL);
    } else if (m->as.method.flags == METH_O) {
        if (n != 1) fail(PyExc_TypeError, "function takes one argument");
        else result = m->as.method.function(m->as.method.self, PyTuple_GetItem(args, 0));
    } else result = m->as.method.function(m->as.method.self, args);
    Py_XDECREF(empty); return pyib_capi_checked_result(result);
}
typedef struct ModuleEntry { char *name; PyObject *(*init)(void); PyObject *module; int initializing; struct ModuleEntry *next; } ModuleEntry;
static ModuleEntry *modules;
int PyImport_AppendInittab(const char *name, PyObject *(*init)(void)) {
    if (!name || !*name || !init) return fail(PyExc_ValueError, "invalid native module registration");
    for (ModuleEntry *e = modules; e; e = e->next) if (!strcmp(e->name, name)) return fail(PyExc_ValueError, "native module is already registered");
    ModuleEntry *e = calloc(1, sizeof(*e)); if (!e) return (PyErr_NoMemory(), -1);
    e->name = malloc(strlen(name) + 1); if (!e->name) { free(e); return (PyErr_NoMemory(), -1); }
    strcpy(e->name, name); e->init = init; e->next = modules; modules = e; return 0;
}
PyObject *PyImport_ImportModule(const char *name) {
    for (ModuleEntry *e = modules; e; e = e->next) if (!strcmp(e->name, name)) {
        if (e->initializing) { fail(PyExc_ImportError, "recursive native module initialization"); return NULL; }
        if (!e->module) {
            e->initializing = 1;
            PyObject *module = initialize_module(pyib_capi_checked_result(e->init()), e->name);
            e->initializing = 0;
            if (!module) return NULL;
            e->module = module;
        }
        return Py_NewRef(e->module);
    }
    PyErr_Format(PyExc_ModuleNotFoundError, "native module '%s' is not registered", name); return NULL;
}
void PyibCAPI_ClearModules(void) {
    /* External references to modules/callables must be released first. */
    if (pyib_capi_clear_context()) return;
    pyib_capi_clear_warnings();
    while (modules) {
        ModuleEntry *e = modules; modules = e->next;
        if (e->module) { Py_CLEAR(((Object *)e->module)->as.module.dict); Py_DECREF(e->module); }
        free(e->name); free(e);
    }
}
PyObject *PyCapsule_New(void *pointer, const char *name, PyCapsule_Destructor destructor) {
    if (!pointer) { fail(PyExc_ValueError, "capsule pointer must not be NULL"); return NULL; }
    Object *o = alloc_object(&PyCapsule_Type); if (!o) return NULL;
    o->as.capsule.pointer = pointer; o->as.capsule.name = name; o->as.capsule.destructor = destructor; return (PyObject *)o;
}
int PyCapsule_IsValid(PyObject *o, const char *name) {
    if (!o || !Py_IS_TYPE(o, &PyCapsule_Type)) return 0;
    const char *n = ((Object *)o)->as.capsule.name;
    return ((Object *)o)->as.capsule.pointer && (n == name || (n && name && !strcmp(n, name)));
}
void *PyCapsule_GetPointer(PyObject *o, const char *name) {
    if (!PyCapsule_IsValid(o, name)) { fail(PyExc_ValueError, "invalid capsule or name"); return NULL; }
    return ((Object *)o)->as.capsule.pointer;
}
static Object *checked_capsule(PyObject *o) {
    if (!o || !PyCapsule_CheckExact(o)) { fail(PyExc_ValueError, "invalid capsule object"); return NULL; }
    return (Object *)o;
}
const char *PyCapsule_GetName(PyObject *o) {
    Object *capsule = checked_capsule(o); return capsule ? capsule->as.capsule.name : NULL;
}
void *PyCapsule_GetContext(PyObject *o) {
    Object *capsule = checked_capsule(o); return capsule ? capsule->as.capsule.context : NULL;
}
PyCapsule_Destructor PyCapsule_GetDestructor(PyObject *o) {
    Object *capsule = checked_capsule(o); return capsule ? capsule->as.capsule.destructor : NULL;
}
int PyCapsule_SetPointer(PyObject *o, void *pointer) {
    Object *capsule = checked_capsule(o); if (!capsule) return -1;
    if (!pointer) return fail(PyExc_ValueError, "capsule pointer must not be NULL");
    capsule->as.capsule.pointer = pointer; return 0;
}
int PyCapsule_SetName(PyObject *o, const char *name) {
    Object *capsule = checked_capsule(o); if (!capsule) return -1;
    capsule->as.capsule.name = name; return 0;
}
int PyCapsule_SetContext(PyObject *o, void *context) {
    Object *capsule = checked_capsule(o); if (!capsule) return -1;
    capsule->as.capsule.context = context; return 0;
}
int PyCapsule_SetDestructor(PyObject *o, PyCapsule_Destructor destructor) {
    Object *capsule = checked_capsule(o); if (!capsule) return -1;
    capsule->as.capsule.destructor = destructor; return 0;
}
void *PyCapsule_Import(const char *name, int no_block) {
    /* Modern CPython also ignores no_block. The registered module loader
     * retains its existing caching and recursive-initialization rules. */
    (void)no_block;
    if (!name) { fail(PyExc_ValueError, "NULL capsule import name"); return NULL; }
    size_t length = strlen(name);
    char *path = malloc(length + 1); if (!path) return PyErr_NoMemory();
    memcpy(path, name, length + 1);
    char *part = path, *dot = strchr(part, '.'); if (dot) *dot = '\0';
    PyObject *object = PyImport_ImportModule(part);
    if (!object) {
        PyErr_Format(PyExc_ImportError, "PyCapsule_Import could not import module '%s'", part);
        free(path); return NULL;
    }
    while (object && dot) {
        part = dot + 1; dot = strchr(part, '.'); if (dot) *dot = '\0';
        PyObject *next = PyObject_GetAttrString(object, part); Py_DECREF(object); object = next;
    }
    free(path); if (!object) return NULL;
    void *pointer = NULL;
    if (PyCapsule_IsValid(object, name)) pointer = ((Object *)object)->as.capsule.pointer;
    else fail(PyExc_AttributeError, "capsule import did not resolve to a capsule with the requested name");
    Py_DECREF(object); return pointer;
}

int pyib_capi_valid_method(const PyMethodDef *m) {
    if (!m || !m->ml_name || !m->ml_meth || (m->ml_flags != METH_VARARGS && m->ml_flags != METH_NOARGS &&
        m->ml_flags != METH_O && m->ml_flags != (METH_VARARGS | METH_KEYWORDS) &&
        m->ml_flags != METH_FASTCALL && m->ml_flags != (METH_FASTCALL | METH_KEYWORDS))) {
        fail(PyExc_NotImplementedError, "unsupported pyib C API method convention"); return 0;
    }
    return 1;
}
PyObject *PyCFunction_NewEx(PyMethodDef *definition, PyObject *self, PyObject *module) {
    if (!pyib_capi_valid_method(definition)) return NULL;
    Object *method = alloc_object(&PyCFunction_Type); if (!method) return NULL;
    method->as.method.self = Py_XNewRef(self); method->as.method.module = Py_XNewRef(module);
    method->as.method.function = definition->ml_meth; method->as.method.flags = definition->ml_flags;
    return (PyObject *)method;
}
PyObject *PyCFunction_GetSelf(PyObject *o) {
    if (!o || !Py_IS_TYPE(o, &PyCFunction_Type)) { fail(PyExc_TypeError, "expected native C function"); return NULL; }
    return ((Object *)o)->as.method.self;
}
PyCFunction PyCFunction_GetFunction(PyObject *o) {
    if (!o || !Py_IS_TYPE(o, &PyCFunction_Type)) { fail(PyExc_TypeError, "expected native C function"); return NULL; }
    return ((Object *)o)->as.method.function;
}
int PyCFunction_GetFlags(PyObject *o) {
    if (!o || !Py_IS_TYPE(o, &PyCFunction_Type)) return fail(PyExc_TypeError, "expected native C function");
    return ((Object *)o)->as.method.flags;
}
int PyCallable_Check(PyObject *o) { return o && (PyType_Check(o) || Py_IS_TYPE(o, &PyCFunction_Type) || Py_TYPE(o)->tp_call); }
