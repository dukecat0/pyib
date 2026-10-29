/* pyib's source compatibility API. Recompile extensions against this header.
 * This is deliberately not the CPython binary ABI. Unsupported APIs are absent.
 */
#ifndef PYIB_PYTHON_H
#define PYIB_PYTHON_H
/* Match CPython's Linux feature selection before any libc headers. */
#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <limits.h>
#include <stdio.h>
#include <assert.h>
#include <wchar.h>
#include <time.h>
#ifdef __cplusplus
extern "C" {
#endif
#define PYIB_CAPI_VERSION 3
#define PyAPI_FUNC(type) type
#define PyAPI_DATA(type) extern type
#define Py_GCC_ATTRIBUTE(attributes) __attribute__(attributes)
#define Py_NO_RETURN __attribute__((noreturn))
#define Py_NO_INLINE __attribute__((noinline))
#define Py_ALWAYS_INLINE inline __attribute__((always_inline))
#define Py_UNUSED(name) name __attribute__((unused))
#define Py_DEPRECATED(version) __attribute__((deprecated))
#define PyDoc_STR(text) text
#define PyDoc_STRVAR(name, text) static const char name[] = text
#define Py_STRINGIFY_INNER(value) #value
#define Py_STRINGIFY(value) Py_STRINGIFY_INNER(value)
/* Source-level feature selection only; pyib does not embed this interpreter. */
#define PY_VERSION_HEX 0x030c00f0
#define PY_MAJOR_VERSION 3
#define PY_MINOR_VERSION 12
#define PY_MICRO_VERSION 0
#define Py_USING_UNICODE 1
#define PY_SSIZE_T_MAX PTRDIFF_MAX
#define PY_SSIZE_T_MIN PTRDIFF_MIN
typedef ptrdiff_t Py_ssize_t;
typedef intptr_t Py_intptr_t;
typedef uintptr_t Py_uintptr_t;
typedef Py_ssize_t Py_hash_t;
typedef struct _object PyObject;
typedef struct _typeobject PyTypeObject;
#define PyObject_HEAD Py_ssize_t ob_refcnt; PyTypeObject *ob_type;
struct _object { PyObject_HEAD };
typedef struct PyMethodDef PyMethodDef;
typedef struct PyMemberDef PyMemberDef;
typedef struct PyGetSetDef PyGetSetDef;
typedef struct Py_buffer Py_buffer;
typedef void (*destructor)(PyObject *);
typedef void (*freefunc)(void *);
typedef PyObject *(*newfunc)(PyTypeObject *, PyObject *, PyObject *);
typedef PyObject *(*allocfunc)(PyTypeObject *, Py_ssize_t);
typedef int (*initproc)(PyObject *, PyObject *, PyObject *);
typedef PyObject *(*ternaryfunc)(PyObject *, PyObject *, PyObject *);
typedef PyObject *(*unaryfunc)(PyObject *);
typedef PyObject *(*binaryfunc)(PyObject *, PyObject *);
typedef PyObject *(*getattrofunc)(PyObject *, PyObject *);
typedef int (*setattrofunc)(PyObject *, PyObject *, PyObject *);
typedef int (*visitproc)(PyObject *, void *);
typedef int (*traverseproc)(PyObject *, visitproc, void *);
typedef int (*inquiry)(PyObject *);
#define Py_VISIT(o) do { if (o) { int _pyib_visit_status = visit((PyObject *)(o), arg); if (_pyib_visit_status) return _pyib_visit_status; } } while (0)
typedef Py_ssize_t (*lenfunc)(PyObject *);
typedef PyObject *(*ssizeargfunc)(PyObject *, Py_ssize_t);
typedef PyObject *(*ssizessizeargfunc)(PyObject *, Py_ssize_t, Py_ssize_t);
typedef int (*ssizeobjargproc)(PyObject *, Py_ssize_t, PyObject *);
typedef int (*objobjargproc)(PyObject *, PyObject *, PyObject *);
typedef int (*objobjproc)(PyObject *, PyObject *);
typedef PyObject *(*getiterfunc)(PyObject *);
typedef PyObject *(*iternextfunc)(PyObject *);
typedef struct {
    lenfunc sq_length;
    binaryfunc sq_concat;
    ssizeargfunc sq_repeat, sq_item;
    void *was_sq_slice;
    ssizeobjargproc sq_ass_item;
    void *was_sq_ass_slice;
    objobjproc sq_contains;
    binaryfunc sq_inplace_concat;
    ssizeargfunc sq_inplace_repeat;
} PySequenceMethods;
typedef struct { lenfunc mp_length; binaryfunc mp_subscript; objobjargproc mp_ass_subscript; } PyMappingMethods;
/* Numeric table storage follows the public source shape. nb_index and nb_bool are
 * implemented; custom types with other non-NULL numeric slots are refused. */
typedef struct {
    binaryfunc nb_add, nb_subtract, nb_multiply, nb_remainder, nb_divmod;
    ternaryfunc nb_power;
    unaryfunc nb_negative, nb_positive, nb_absolute;
    inquiry nb_bool;
    unaryfunc nb_invert;
    binaryfunc nb_lshift, nb_rshift, nb_and, nb_xor, nb_or;
    unaryfunc nb_int;
    void *nb_reserved;
    unaryfunc nb_float;
    binaryfunc nb_inplace_add, nb_inplace_subtract, nb_inplace_multiply, nb_inplace_remainder;
    ternaryfunc nb_inplace_power;
    binaryfunc nb_inplace_lshift, nb_inplace_rshift, nb_inplace_and, nb_inplace_xor, nb_inplace_or;
    binaryfunc nb_floor_divide, nb_true_divide, nb_inplace_floor_divide, nb_inplace_true_divide;
    unaryfunc nb_index;
    binaryfunc nb_matrix_multiply, nb_inplace_matrix_multiply;
} PyNumberMethods;
typedef PyObject *(*reprfunc)(PyObject *);
typedef PyObject *(*richcmpfunc)(PyObject *, PyObject *, int);
typedef Py_hash_t (*hashfunc)(PyObject *);
typedef int (*getbufferproc)(PyObject *, Py_buffer *, int);
typedef void (*releasebufferproc)(PyObject *, Py_buffer *);
typedef struct { getbufferproc bf_getbuffer; releasebufferproc bf_releasebuffer; } PyBufferProcs;
#define PyObject_VAR_HEAD PyObject_HEAD Py_ssize_t ob_size;
typedef struct { PyObject_VAR_HEAD } PyVarObject;
typedef uint32_t digit;
#define PyLong_SHIFT 30
#define PyLong_BASE ((digit)1 << PyLong_SHIFT)
#define PyLong_MASK (PyLong_BASE - 1)
#define SIZEOF_LONG __SIZEOF_LONG__
#if __BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__
#define PY_LITTLE_ENDIAN 1
#else
#define PY_LITTLE_ENDIAN 0
#endif
/* Tagged sign/count and genuine least-significant-first base-2^30 digits.
 * Storage remains bounded to a 64-bit magnitude, at most three digits. */
typedef struct { uintptr_t lv_tag; digit ob_digit[3]; } _PyLongValue;
typedef struct { PyObject_HEAD _PyLongValue long_value; } PyLongObject;
struct _typeobject {
    PyObject_VAR_HEAD
    const char *tp_name;
    Py_ssize_t tp_basicsize, tp_itemsize;
    destructor tp_dealloc;
    reprfunc tp_repr;
    ternaryfunc tp_call;
    reprfunc tp_str;
    getattrofunc tp_getattro;
    setattrofunc tp_setattro;
    PyBufferProcs *tp_as_buffer;
    PyNumberMethods *tp_as_number;
    PySequenceMethods *tp_as_sequence;
    PyMappingMethods *tp_as_mapping;
    getiterfunc tp_iter;
    iternextfunc tp_iternext;
    richcmpfunc tp_richcompare;
    hashfunc tp_hash;
    unsigned long tp_flags;
    const char *tp_doc;
    traverseproc tp_traverse;
    inquiry tp_clear;
    Py_ssize_t tp_weaklistoffset;
    PyMethodDef *tp_methods;
    PyMemberDef *tp_members;
    PyGetSetDef *tp_getset;
    PyTypeObject *tp_base;
    PyObject *tp_dict;
    Py_ssize_t tp_dictoffset;
    initproc tp_init;
    allocfunc tp_alloc;
    newfunc tp_new;
    freefunc tp_free;
    PyObject *tp_bases;
    void *_pyib_state;
};
/* pyib heap types have the same supported header as PyTypeObject. CPython's
 * additional inline protocol tables and private heap fields are not exposed. */
typedef struct { PyTypeObject ht_type; } PyHeapTypeObject;
#define PyObject_HEAD_INIT(type) PY_SSIZE_T_MAX, (type),
#define PyVarObject_HEAD_INIT(type, size) PyObject_HEAD_INIT(type) (size),
#define Py_SIZE(o) (((PyVarObject *)(o))->ob_size)
#define Py_SET_TYPE(o, t) (Py_TYPE(o) = (t))
#define Py_SET_REFCNT(o, n) (Py_REFCNT(o) = (n))
#define Py_SET_SIZE(o, n) (Py_SIZE(o) = (n))
#define Py_TPFLAGS_DEFAULT 0UL
#define Py_TPFLAGS_IMMUTABLETYPE (1UL << 8)
#define Py_TPFLAGS_HEAPTYPE (1UL << 9)
#define Py_TPFLAGS_BASETYPE (1UL << 10)
#define Py_TPFLAGS_READY (1UL << 12)
#define Py_TPFLAGS_READYING (1UL << 13)
#define Py_TPFLAGS_HAVE_GC (1UL << 14)
#define PyType_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyType_Type)
#define PyType_HasFeature(t, f) (((t)->tp_flags & (f)) != 0)
typedef PyObject *(*getter)(PyObject *, void *);
typedef int (*setter)(PyObject *, PyObject *, void *);
struct PyGetSetDef { const char *name; getter get; setter set; const char *doc; void *closure; };
struct PyMemberDef { const char *name; int type; Py_ssize_t offset; int flags; const char *doc; };
#define Py_T_INT 1
#define Py_T_LONG 2
#define Py_T_DOUBLE 4
#define Py_T_OBJECT 6
#define Py_T_BOOL 14
#define Py_T_OBJECT_EX 16
#define Py_T_LONGLONG 17
#define Py_T_PYSSIZET 19
#define Py_READONLY 1
int PyType_Ready(PyTypeObject *);
int PyType_IsSubtype(PyTypeObject *, PyTypeObject *);
PyObject *PyType_GenericAlloc(PyTypeObject *, Py_ssize_t);
PyObject *PyType_GenericNew(PyTypeObject *, PyObject *, PyObject *);
PyObject *PyObject_Init(PyObject *, PyTypeObject *);
PyVarObject *PyObject_InitVar(PyVarObject *, PyTypeObject *, Py_ssize_t);
PyObject *_PyObject_New(PyTypeObject *);
#define PyObject_New(T, type) ((T *)_PyObject_New(type))
#define PyObject_INIT PyObject_Init
#define PyObject_INIT_VAR PyObject_InitVar
PyObject *PyObject_GenericGetAttr(PyObject *, PyObject *);
int PyObject_GenericSetAttr(PyObject *, PyObject *, PyObject *);
PyObject *PyObject_GetAttr(PyObject *, PyObject *);
int PyObject_SetAttr(PyObject *, PyObject *, PyObject *);
int PyObject_DelAttrString(PyObject *, const char *);
int PyCallable_Check(PyObject *);
typedef struct { int slot; void *pfunc; } PyType_Slot;
typedef struct { const char *name; int basicsize, itemsize; unsigned int flags; PyType_Slot *slots; } PyType_Spec;
#define Py_bf_getbuffer 1
#define Py_bf_releasebuffer 2
#define Py_nb_index 13
#define Py_nb_bool 9
#define Py_mp_ass_subscript 3
#define Py_mp_length 4
#define Py_mp_subscript 5
#define Py_sq_ass_item 39
#define Py_sq_contains 41
#define Py_sq_item 44
#define Py_sq_length 45
#define Py_tp_alloc 47
#define Py_tp_base 48
#define Py_tp_bases 49
#define Py_tp_call 50
#define Py_tp_clear 51
#define Py_tp_dealloc 52
#define Py_tp_doc 56
#define Py_tp_getattro 58
#define Py_tp_hash 59
#define Py_tp_init 60
#define Py_tp_iter 62
#define Py_tp_iternext 63
#define Py_tp_methods 64
#define Py_tp_new 65
#define Py_tp_repr 66
#define Py_tp_richcompare 67
#define Py_tp_setattro 69
#define Py_tp_str 70
#define Py_tp_traverse 71
#define Py_tp_members 72
#define Py_tp_getset 73
#define Py_tp_free 74
PyObject *PyType_FromSpec(PyType_Spec *);
PyObject *PyType_FromSpecWithBases(PyType_Spec *, PyObject *);
void *PyType_GetSlot(PyTypeObject *, int);
#define Py_TYPE(o) (((PyObject *)(o))->ob_type)
#define Py_REFCNT(o) (((PyObject *)(o))->ob_refcnt)
#define Py_IS_TYPE(o, t) (Py_TYPE(o) == (t))
extern PyTypeObject PyType_Type, PyBaseObject_Type, PyLong_Type, PyBool_Type,
    PyFloat_Type, PyUnicode_Type, PyBytes_Type, PyList_Type, PyTuple_Type,
    PyDict_Type, PyModule_Type, PyCFunction_Type, PyCapsule_Type, PyMemoryView_Type;
extern PyObject _Py_NoneStruct;
extern PyLongObject _Py_TrueStruct, _Py_FalseStruct;
extern PyObject _Py_NotImplementedStruct, _Py_EllipsisObject;
#define Py_NotImplemented (&_Py_NotImplementedStruct)
#define Py_Ellipsis (&_Py_EllipsisObject)
#define Py_RETURN_NOTIMPLEMENTED return Py_NewRef(Py_NotImplemented)
#define Py_None (&_Py_NoneStruct)
#define Py_True ((PyObject *)&_Py_TrueStruct)
#define Py_False ((PyObject *)&_Py_FalseStruct)
int PyObject_TypeCheck(PyObject *, PyTypeObject *);
#define PyObject_TypeCheck(o, t) PyObject_TypeCheck((PyObject *)(o), (t))
#define PyLong_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyLong_Type)
#define PyLong_CheckExact(o) Py_IS_TYPE((o), &PyLong_Type)
#define PyFloat_CheckExact(o) Py_IS_TYPE((o), &PyFloat_Type)
#define PyUnicode_CheckExact(o) Py_IS_TYPE((o), &PyUnicode_Type)
#define PyBytes_CheckExact(o) Py_IS_TYPE((o), &PyBytes_Type)
#define PyList_CheckExact(o) Py_IS_TYPE((o), &PyList_Type)
#define PyTuple_CheckExact(o) Py_IS_TYPE((o), &PyTuple_Type)
#define PyDict_CheckExact(o) Py_IS_TYPE((o), &PyDict_Type)
#define PyFloat_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyFloat_Type)
#define PyUnicode_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyUnicode_Type)
#define PyBytes_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyBytes_Type)
#define PyList_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyList_Type)
#define PyTuple_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyTuple_Type)
#define PyDict_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyDict_Type)
#define PyModule_Check(o) PyObject_TypeCheck((PyObject *)(o), &PyModule_Type)
#define PyBool_Check(o) Py_IS_TYPE((o), &PyBool_Type)
void Py_IncRef(PyObject *);
void Py_DecRef(PyObject *);
#define Py_INCREF(o) Py_IncRef((PyObject *)(o))
#define Py_DECREF(o) Py_DecRef((PyObject *)(o))
#define Py_XINCREF(o) Py_IncRef((PyObject *)(o))
#define Py_XDECREF(o) Py_DecRef((PyObject *)(o))
#define Py_CLEAR(o) do { PyObject *_pyib_old = (PyObject *)(o); (o) = NULL; Py_XDECREF(_pyib_old); } while (0)
#define Py_SETREF(o, value) do { PyObject *_pyib_old = (PyObject *)(o); (o) = (value); Py_DECREF(_pyib_old); } while (0)
#define Py_XSETREF(o, value) do { PyObject *_pyib_old = (PyObject *)(o); (o) = (value); Py_XDECREF(_pyib_old); } while (0)
PyObject *Py_NewRef(PyObject *);
PyObject *Py_XNewRef(PyObject *);
#define Py_RETURN_NONE return Py_NewRef(Py_None)
#define Py_RETURN_TRUE return Py_NewRef(Py_True)
#define Py_RETURN_FALSE return Py_NewRef(Py_False)
typedef enum { PYMEM_DOMAIN_RAW, PYMEM_DOMAIN_MEM, PYMEM_DOMAIN_OBJ } PyMemAllocatorDomain;
void *PyMem_RawMalloc(size_t);
void *PyMem_RawCalloc(size_t, size_t);
void *PyMem_RawRealloc(void *, size_t);
void PyMem_RawFree(void *);
void *PyMem_Malloc(size_t);
void *PyMem_Calloc(size_t, size_t);
void *PyMem_Realloc(void *, size_t);
void PyMem_Free(void *);
void *PyObject_Malloc(size_t);
void *PyObject_Calloc(size_t, size_t);
void *PyObject_Realloc(void *, size_t);
void PyObject_Free(void *);
int PyTraceMalloc_Track(unsigned int, uintptr_t, size_t);
int PyTraceMalloc_Untrack(unsigned int, uintptr_t);
static inline void *_PyibMem_New(size_t count, size_t itemsize) {
    if (itemsize && count > (size_t)PY_SSIZE_T_MAX / itemsize) return NULL;
    return PyMem_Malloc(count * itemsize);
}
static inline void *_PyibMem_Resize(void *pointer, size_t count, size_t itemsize) {
    if (itemsize && count > (size_t)PY_SSIZE_T_MAX / itemsize) return NULL;
    return PyMem_Realloc(pointer, count * itemsize);
}
#define PyMem_New(type, count) ((type *)_PyibMem_New((size_t)(count), sizeof(type)))
/* Like CPython, Resize overwrites p even on failure; save the old pointer. */
#define PyMem_Resize(p, type, count) ((p) = (type *)_PyibMem_Resize((p), (size_t)(count), sizeof(type)))
#define PyMem_MALLOC PyMem_Malloc
#define PyMem_REALLOC PyMem_Realloc
#define PyMem_FREE PyMem_Free
#define PyMem_Del PyMem_Free
#define PyMem_DEL PyMem_Free
#define PyMem_NEW PyMem_New
#define PyMem_RESIZE PyMem_Resize
#define PyObject_MALLOC PyObject_Malloc
#define PyObject_REALLOC PyObject_Realloc
#define PyObject_FREE PyObject_Free
#define PyObject_Del PyObject_Free
#define PyObject_DEL PyObject_Free
extern PyObject *PyExc_BaseException, *PyExc_Exception, *PyExc_TypeError,
    *PyExc_ValueError, *PyExc_OverflowError, *PyExc_IndexError, *PyExc_KeyError,
    *PyExc_RuntimeError, *PyExc_MemoryError, *PyExc_ImportError, *PyExc_ModuleNotFoundError,
    *PyExc_AttributeError, *PyExc_NotImplementedError, *PyExc_BufferError,
    *PyExc_SystemError, *PyExc_Warning, *PyExc_UserWarning, *PyExc_RuntimeWarning,
    *PyExc_DeprecationWarning, *PyExc_PendingDeprecationWarning, *PyExc_FutureWarning,
    *PyExc_ImportWarning, *PyExc_SyntaxWarning, *PyExc_UnicodeWarning, *PyExc_BytesWarning,
    *PyExc_ResourceWarning, *PyExc_EncodingWarning, *PyExc_StopIteration,
    *PyExc_ArithmeticError, *PyExc_LookupError, *PyExc_ZeroDivisionError,
    *PyExc_OSError, *PyExc_IOError, *PyExc_EOFError, *PyExc_RecursionError,
    *PyExc_UnicodeError, *PyExc_UnicodeEncodeError, *PyExc_UnicodeDecodeError;
void PyErr_SetString(PyObject *, const char *);
void PyErr_BadInternalCall(void);
void _PyErr_BadInternalCall(const char *, int);
#define PyErr_BadInternalCall() _PyErr_BadInternalCall(__FILE__, __LINE__)
void PyErr_SetObject(PyObject *, PyObject *);
int PyErr_GivenExceptionMatches(PyObject *, PyObject *);
void PyErr_NormalizeException(PyObject **, PyObject **, PyObject **);
int PyException_SetTraceback(PyObject *, PyObject *);
PyObject *PyException_GetTraceback(PyObject *);
void PyException_SetContext(PyObject *, PyObject *);
PyObject *PyException_GetContext(PyObject *);
void PyException_SetCause(PyObject *, PyObject *);
PyObject *PyException_GetCause(PyObject *);
PyObject *PyErr_Format(PyObject *, const char *, ...);
PyObject *PyErr_Occurred(void);
void PyErr_Clear(void);
int PyErr_ExceptionMatches(PyObject *);
void PyErr_Fetch(PyObject **, PyObject **, PyObject **);
void PyErr_Restore(PyObject *, PyObject *, PyObject *);
PyObject *PyErr_NoMemory(void);
void PyErr_Print(void);
int PyErr_WarnEx(PyObject *, const char *, Py_ssize_t);
int PyErr_WarnExplicit(PyObject *, const char *, const char *, int, const char *, PyObject *);
void PyErr_WriteUnraisable(PyObject *);
PyObject *PyErr_NewException(const char *, PyObject *, PyObject *);
typedef struct _pycontextobject PyContext;
typedef struct _pycontextvarobject PyContextVar;
typedef struct _pycontexttokenobject PyContextToken;
extern PyTypeObject PyContext_Type, PyContextVar_Type, PyContextToken_Type;
#define PyContext_CheckExact(o) Py_IS_TYPE((o), &PyContext_Type)
#define PyContextVar_CheckExact(o) Py_IS_TYPE((o), &PyContextVar_Type)
#define PyContextToken_CheckExact(o) Py_IS_TYPE((o), &PyContextToken_Type)
PyObject *PyContext_New(void);
PyObject *PyContext_Copy(PyObject *);
PyObject *PyContext_CopyCurrent(void);
int PyContext_Enter(PyObject *);
int PyContext_Exit(PyObject *);
PyObject *PyContextVar_New(const char *, PyObject *);
int PyContextVar_Get(PyObject *, PyObject *, PyObject **);
PyObject *PyContextVar_Set(PyObject *, PyObject *);
int PyContextVar_Reset(PyObject *, PyObject *);
#define PyExceptionClass_Check(o) (PyType_Check(o) && PyType_IsSubtype((PyTypeObject *)(o), (PyTypeObject *)PyExc_BaseException))
#define PyExceptionInstance_Check(o) PyObject_TypeCheck((PyObject *)(o), (PyTypeObject *)PyExc_BaseException)
/* Attachment markers for the single-runtime C API. These do not supply a GIL
 * or authorize concurrent access to objects or the tagged-value runtime. */
typedef struct _ts PyThreadState;
PyThreadState *PyThreadState_Get(void);
PyThreadState *PyEval_SaveThread(void);
void PyEval_RestoreThread(PyThreadState *);
typedef enum { PyGILState_LOCKED, PyGILState_UNLOCKED } PyGILState_STATE;
PyGILState_STATE PyGILState_Ensure(void);
void PyGILState_Release(PyGILState_STATE);
int PyGILState_Check(void);
/* Non-owner binary locks for native extension data. No interpreter lock. */
typedef void *PyThread_type_lock;
#define WAIT_LOCK 1
#define NOWAIT_LOCK 0
PyThread_type_lock PyThread_allocate_lock(void);
void PyThread_free_lock(PyThread_type_lock);
int PyThread_acquire_lock(PyThread_type_lock, int);
void PyThread_release_lock(PyThread_type_lock);
typedef int64_t _PyTime_t;
#define _PyTime_MIN INT64_MIN
#define _PyTime_MAX INT64_MAX
#define _SIZEOF_PYTIME_T 8
#define _PYTIME_FROMSECONDS(seconds) ((_PyTime_t)(seconds) * 1000000000)
typedef enum {
    _PyTime_ROUND_FLOOR=0, _PyTime_ROUND_CEILING=1,
    _PyTime_ROUND_HALF_EVEN=2, _PyTime_ROUND_UP=3,
    _PyTime_ROUND_TIMEOUT=_PyTime_ROUND_UP
} _PyTime_round_t;
typedef struct {
    const char *implementation;
    int monotonic, adjustable;
    double resolution;
} _Py_clock_info_t;
_PyTime_t _PyTime_FromSeconds(int);
_PyTime_t _PyTime_FromNanoseconds(_PyTime_t);
_PyTime_t _PyTime_FromMicrosecondsClamp(_PyTime_t);
int _PyTime_FromNanosecondsObject(_PyTime_t *, PyObject *);
int _PyTime_FromSecondsObject(_PyTime_t *, PyObject *, _PyTime_round_t);
int _PyTime_FromMillisecondsObject(_PyTime_t *, PyObject *, _PyTime_round_t);
double _PyTime_AsSecondsDouble(_PyTime_t);
_PyTime_t _PyTime_AsMilliseconds(_PyTime_t, _PyTime_round_t);
_PyTime_t _PyTime_AsMicroseconds(_PyTime_t, _PyTime_round_t);
_PyTime_t _PyTime_AsNanoseconds(_PyTime_t);
PyObject *_PyTime_AsNanosecondsObject(_PyTime_t);
_PyTime_t _PyTime_Add(_PyTime_t, _PyTime_t);
_PyTime_t _PyTime_MulDiv(_PyTime_t, _PyTime_t, _PyTime_t);
_PyTime_t _PyTime_GetSystemClock(void);
_PyTime_t _PyTime_GetMonotonicClock(void);
_PyTime_t _PyTime_GetPerfCounter(void);
int _PyTime_GetSystemClockWithInfo(_PyTime_t *, _Py_clock_info_t *);
int _PyTime_GetMonotonicClockWithInfo(_PyTime_t *, _Py_clock_info_t *);
int _PyTime_GetPerfCounterWithInfo(_PyTime_t *, _Py_clock_info_t *);
_PyTime_t _PyDeadline_Init(_PyTime_t);
_PyTime_t _PyDeadline_Get(_PyTime_t);
#define Py_BEGIN_ALLOW_THREADS { PyThreadState *_save = PyEval_SaveThread();
#define Py_END_ALLOW_THREADS PyEval_RestoreThread(_save); }
#define Py_BLOCK_THREADS PyEval_RestoreThread(_save);
#define Py_UNBLOCK_THREADS _save = PyEval_SaveThread();
int PyOS_snprintf(char *, size_t, const char *, ...);
int PyOS_vsnprintf(char *, size_t, const char *, va_list);
PyObject *PyLong_FromLong(long);
PyLongObject *_PyLong_New(Py_ssize_t);
int _PyLong_Sign(PyObject *);
int _PyLong_AsInt(PyObject *);
PyObject *PyLong_FromLongLong(long long);
PyObject *PyLong_FromUnsignedLong(unsigned long);
PyObject *PyLong_FromUnsignedLongLong(unsigned long long);
PyObject *PyLong_FromDouble(double);
PyObject *PyLong_FromSsize_t(Py_ssize_t);
long PyLong_AsLong(PyObject *);
long long PyLong_AsLongLong(PyObject *);
long PyLong_AsLongAndOverflow(PyObject *, int *);
long long PyLong_AsLongLongAndOverflow(PyObject *, int *);
unsigned long PyLong_AsUnsignedLong(PyObject *);
unsigned long long PyLong_AsUnsignedLongLong(PyObject *);
Py_ssize_t PyLong_AsSsize_t(PyObject *);
int PyIndex_Check(PyObject *);
PyObject *PyNumber_Index(PyObject *);
Py_ssize_t PyNumber_AsSsize_t(PyObject *, PyObject *);
PyObject *PyFloat_FromDouble(double);
double PyFloat_AsDouble(PyObject *);
PyObject *PyBool_FromLong(long);
typedef uint8_t Py_UCS1;
typedef uint16_t Py_UCS2;
typedef uint32_t Py_UCS4;
/* Genuine pyib-owned character storage, not CPython's compact object ABI. */
typedef struct {
    PyObject_HEAD
    Py_ssize_t length;
    Py_hash_t hash;
    Py_UCS4 maxchar;
    int kind;
    void *data;
    char *utf8;
    Py_ssize_t utf8_length;
} PyUnicodeObject;
typedef PyUnicodeObject PyASCIIObject;
#define PyUnicode_1BYTE_KIND 1
#define PyUnicode_2BYTE_KIND 2
#define PyUnicode_4BYTE_KIND 4
#define PyUnicode_KIND(o) (((PyUnicodeObject *)(o))->kind)
#define PyUnicode_DATA(o) (((PyUnicodeObject *)(o))->data)
#define PyUnicode_1BYTE_DATA(o) ((Py_UCS1 *)PyUnicode_DATA(o))
#define PyUnicode_2BYTE_DATA(o) ((Py_UCS2 *)PyUnicode_DATA(o))
#define PyUnicode_4BYTE_DATA(o) ((Py_UCS4 *)PyUnicode_DATA(o))
#define PyUnicode_GET_LENGTH(o) (((PyUnicodeObject *)(o))->length)
#define PyUnicode_MAX_CHAR_VALUE(o) (((PyUnicodeObject *)(o))->maxchar)
#define PyUnicode_IS_ASCII(o) (PyUnicode_MAX_CHAR_VALUE(o) == 127)
static inline Py_UCS4 PyUnicode_READ(int kind, const void *data, Py_ssize_t index) {
    if (kind == 1) return ((const Py_UCS1 *)data)[index];
    if (kind == 2) { Py_UCS2 value; memcpy(&value, (const char *)data + index * 2, 2); return value; }
    Py_UCS4 value; memcpy(&value, (const char *)data + index * 4, 4); return value;
}
static inline void PyUnicode_WRITE(int kind, void *data, Py_ssize_t index, Py_UCS4 value) {
    if (kind == 1) ((Py_UCS1 *)data)[index] = (Py_UCS1)value;
    else if (kind == 2) { Py_UCS2 unit = (Py_UCS2)value; memcpy((char *)data + index * 2, &unit, 2); }
    else memcpy((char *)data + index * 4, &value, 4);
}
#define PyUnicode_READ_CHAR(o, index) PyUnicode_READ(PyUnicode_KIND(o), PyUnicode_DATA(o), (index))
int PyUnicode_READY(PyObject *);
PyObject *PyUnicode_New(Py_ssize_t, Py_UCS4);
PyObject *PyUnicode_FromKindAndData(int, const void *, Py_ssize_t);
PyObject *PyUnicode_FromOrdinal(int);
PyObject *PyUnicode_FromWideChar(const wchar_t *, Py_ssize_t);
Py_UCS4 PyUnicode_ReadChar(PyObject *, Py_ssize_t);
int PyUnicode_WriteChar(PyObject *, Py_ssize_t, Py_UCS4);
Py_UCS4 *PyUnicode_AsUCS4(PyObject *, Py_UCS4 *, Py_ssize_t, int);
Py_UCS4 *PyUnicode_AsUCS4Copy(PyObject *);
PyObject *PyUnicode_FromString(const char *);
PyObject *PyUnicode_FromStringAndSize(const char *, Py_ssize_t);
const char *PyUnicode_AsUTF8(PyObject *);
const char *PyUnicode_AsUTF8AndSize(PyObject *, Py_ssize_t *);
Py_ssize_t PyUnicode_GetLength(PyObject *);
PyObject *PyUnicode_DecodeUTF8(const char *, Py_ssize_t, const char *);
PyObject *PyUnicode_AsUTF8String(PyObject *);
PyObject *PyUnicode_AsASCIIString(PyObject *);
PyObject *PyUnicode_AsLatin1String(PyObject *);
PyObject *PyUnicode_Substring(PyObject *, Py_ssize_t, Py_ssize_t);
PyObject *PyUnicode_Concat(PyObject *, PyObject *);
void PyUnicode_Append(PyObject **, PyObject *);
void PyUnicode_AppendAndDel(PyObject **, PyObject *);
PyObject *PyUnicode_Join(PyObject *, PyObject *);
typedef struct {
    PyObject *buffer;
    void *data;
    int kind;
    Py_UCS4 maxchar;
    Py_ssize_t size, pos, min_length;
    Py_UCS4 min_char;
    unsigned char overallocate, readonly;
} _PyUnicodeWriter;
void _PyUnicodeWriter_Init(_PyUnicodeWriter *);
int _PyUnicodeWriter_Prepare(_PyUnicodeWriter *, Py_ssize_t, Py_UCS4);
int _PyUnicodeWriter_PrepareInternal(_PyUnicodeWriter *, Py_ssize_t, Py_UCS4);
int _PyUnicodeWriter_WriteChar(_PyUnicodeWriter *, Py_UCS4);
int _PyUnicodeWriter_WriteStr(_PyUnicodeWriter *, PyObject *);
int _PyUnicodeWriter_WriteSubstring(_PyUnicodeWriter *, PyObject *, Py_ssize_t, Py_ssize_t);
int _PyUnicodeWriter_WriteASCIIString(_PyUnicodeWriter *, const char *, Py_ssize_t);
int _PyUnicodeWriter_WriteLatin1String(_PyUnicodeWriter *, const char *, Py_ssize_t);
PyObject *_PyUnicodeWriter_Finish(_PyUnicodeWriter *);
void _PyUnicodeWriter_Dealloc(_PyUnicodeWriter *);
PyObject *PyUnicode_FromFormat(const char *, ...);
PyObject *PyUnicode_FromFormatV(const char *, va_list);
int PyUnicode_Compare(PyObject *, PyObject *);
int PyUnicode_CompareWithASCIIString(PyObject *, const char *);
int _PyUnicode_EQ(PyObject *, PyObject *);
PyObject *PyBytes_FromString(const char *);
PyObject *PyBytes_FromStringAndSize(const char *, Py_ssize_t);
PyObject *PyBytes_FromObject(PyObject *);
PyObject *PyBytes_FromFormat(const char *, ...);
PyObject *PyBytes_FromFormatV(const char *, va_list);
PyObject *_PyBytes_Join(PyObject *, PyObject *);
int _PyBytes_Resize(PyObject **, Py_ssize_t);
void PyBytes_Concat(PyObject **, PyObject *);
void PyBytes_ConcatAndDel(PyObject **, PyObject *);
char *PyBytes_AsString(PyObject *);
Py_ssize_t PyBytes_Size(PyObject *);
int PyBytes_AsStringAndSize(PyObject *, char **, Py_ssize_t *);
#define PyBytes_AS_STRING PyBytes_AsString
#define PyBytes_GET_SIZE PyBytes_Size
PyObject *PyList_New(Py_ssize_t);
Py_ssize_t PyList_Size(PyObject *);
PyObject *PyList_GetItem(PyObject *, Py_ssize_t);
int PyList_SetItem(PyObject *, Py_ssize_t, PyObject *);
int PyList_Append(PyObject *, PyObject *);
PyObject *PyList_GetSlice(PyObject *, Py_ssize_t, Py_ssize_t);
int PyList_SetSlice(PyObject *, Py_ssize_t, Py_ssize_t, PyObject *);
PyObject *PyList_AsTuple(PyObject *);
#define PyList_GET_SIZE PyList_Size
#define PyList_GET_ITEM PyList_GetItem
/* Like CPython's macros, these unchecked stores steal the incoming reference
 * without releasing any prior occupant. Only use to fill new containers. */
void PyibCAPI_SequenceSetItem(PyObject *, Py_ssize_t, PyObject *);
#define PyList_SET_ITEM(o, i, v) PyibCAPI_SequenceSetItem((PyObject *)(o), (i), (PyObject *)(v))
PyObject *PyTuple_New(Py_ssize_t);
PyObject *PyTuple_Pack(Py_ssize_t, ...);
Py_ssize_t PyTuple_Size(PyObject *);
PyObject *PyTuple_GetItem(PyObject *, Py_ssize_t);
int PyTuple_SetItem(PyObject *, Py_ssize_t, PyObject *);
#define PyTuple_GET_SIZE PyTuple_Size
#define PyTuple_GET_ITEM PyTuple_GetItem
#define PyTuple_SET_ITEM(o, i, v) PyibCAPI_SequenceSetItem((PyObject *)(o), (i), (PyObject *)(v))
PyObject *PyDict_New(void);
Py_ssize_t PyDict_Size(PyObject *);
int PyDict_SetItem(PyObject *, PyObject *, PyObject *);
int PyDict_SetItemString(PyObject *, const char *, PyObject *);
PyObject *PyDict_GetItemWithError(PyObject *, PyObject *);
PyObject *PyDict_GetItem(PyObject *, PyObject *);
int PyDict_Contains(PyObject *, PyObject *);
int PyDict_DelItem(PyObject *, PyObject *);
int PyDict_DelItemString(PyObject *, const char *);
void PyDict_Clear(PyObject *);
PyObject *PyDict_Copy(PyObject *);
PyObject *PyDict_SetDefault(PyObject *, PyObject *, PyObject *);
PyObject *_PyDict_Pop(PyObject *, PyObject *, PyObject *);
int PyDict_Merge(PyObject *, PyObject *, int);
int PyDict_Update(PyObject *, PyObject *);
int PyDict_MergeFromSeq2(PyObject *, PyObject *, int);
#define PyDict_GET_SIZE PyDict_Size
PyObject *PyDict_Keys(PyObject *);
PyObject *PyDict_Values(PyObject *);
PyObject *PyDict_Items(PyObject *);
PyObject *PyDict_GetItemString(PyObject *, const char *);
int PyDict_Next(PyObject *, Py_ssize_t *, PyObject **, PyObject **);
Py_ssize_t PyObject_Size(PyObject *);
#define PyObject_Length PyObject_Size
int PyObject_IsTrue(PyObject *);
int PyObject_Not(PyObject *);
PyObject *PyObject_Type(PyObject *);
PyObject *PyObject_Str(PyObject *);
PyObject *PyObject_Repr(PyObject *);
PyObject *PyObject_ASCII(PyObject *);
int Py_ReprEnter(PyObject *);
void Py_ReprLeave(PyObject *);
int PyObject_IsInstance(PyObject *, PyObject *);
int PyObject_IsSubclass(PyObject *, PyObject *);
int PyObject_AsFileDescriptor(PyObject *);
PyObject *PyObject_GetItem(PyObject *, PyObject *);
int PyObject_SetItem(PyObject *, PyObject *, PyObject *);
int PyObject_DelItem(PyObject *, PyObject *);
int PyMapping_Check(PyObject *);
Py_ssize_t PyMapping_Size(PyObject *);
#define PyMapping_Length PyMapping_Size
PyObject *PyMapping_GetItemString(PyObject *, const char *);
int PyMapping_SetItemString(PyObject *, const char *, PyObject *);
int PySequence_Check(PyObject *);
Py_ssize_t PySequence_Size(PyObject *);
#define PySequence_Length PySequence_Size
PyObject *PySequence_GetItem(PyObject *, Py_ssize_t);
int PySequence_SetItem(PyObject *, Py_ssize_t, PyObject *);
int PySequence_DelItem(PyObject *, Py_ssize_t);
PyObject *PySequence_GetSlice(PyObject *, Py_ssize_t, Py_ssize_t);
int PySequence_SetSlice(PyObject *, Py_ssize_t, Py_ssize_t, PyObject *);
int PySequence_DelSlice(PyObject *, Py_ssize_t, Py_ssize_t);
int PySequence_Contains(PyObject *, PyObject *);
#define PySequence_In PySequence_Contains
PyObject *PySequence_List(PyObject *);
PyObject *PySequence_Tuple(PyObject *);
PyObject *PySequence_Fast(PyObject *, const char *);
PyObject **PyibCAPI_SequenceItems(PyObject *);
#define PySequence_Fast_GET_SIZE(o) (PyList_Check(o) ? PyList_GET_SIZE(o) : PyTuple_GET_SIZE(o))
#define PySequence_Fast_GET_ITEM(o, i) (PyList_Check(o) ? PyList_GET_ITEM(o, i) : PyTuple_GET_ITEM(o, i))
#define PySequence_Fast_ITEMS PyibCAPI_SequenceItems
PyObject *PyObject_GetIter(PyObject *);
PyObject *PyIter_Next(PyObject *);
int PyIter_Check(PyObject *);
PyObject *PySeqIter_New(PyObject *);
PyObject *PyObject_SelfIter(PyObject *);
int _PyObject_LookupAttr(PyObject *, PyObject *, PyObject **);
int PyObject_HasAttr(PyObject *, PyObject *);
int PyObject_HasAttrString(PyObject *, const char *);
typedef struct { PyObject_HEAD PyObject *start, *stop, *step; } PySliceObject;
extern PyTypeObject PySlice_Type;
#define PySlice_Check(o) Py_IS_TYPE((o), &PySlice_Type)
PyObject *PySlice_New(PyObject *, PyObject *, PyObject *);
int PySlice_Unpack(PyObject *, Py_ssize_t *, Py_ssize_t *, Py_ssize_t *);
Py_ssize_t PySlice_AdjustIndices(Py_ssize_t, Py_ssize_t *, Py_ssize_t *, Py_ssize_t);
int PySlice_GetIndicesEx(PyObject *, Py_ssize_t, Py_ssize_t *, Py_ssize_t *, Py_ssize_t *, Py_ssize_t *);
PyObject *PyObject_GetAttrString(PyObject *, const char *);
int PyObject_SetAttrString(PyObject *, const char *, PyObject *);
#define Py_LT 0
#define Py_LE 1
#define Py_EQ 2
#define Py_NE 3
#define Py_GT 4
#define Py_GE 5
PyObject *PyObject_RichCompare(PyObject *, PyObject *, int);
Py_hash_t PyObject_Hash(PyObject *);
Py_hash_t PyObject_HashNotImplemented(PyObject *);
Py_hash_t _Py_HashPointer(const void *);
Py_hash_t _Py_HashBytes(const void *, Py_ssize_t);
Py_hash_t _Py_HashDouble(PyObject *, double);
int PyObject_RichCompareBool(PyObject *, PyObject *, int);
typedef PyObject *(*PyCFunction)(PyObject *, PyObject *);
typedef PyObject *(*PyCFunctionWithKeywords)(PyObject *, PyObject *, PyObject *);
typedef PyObject *(*_PyCFunctionFast)(PyObject *, PyObject *const *, Py_ssize_t);
typedef PyObject *(*_PyCFunctionFastWithKeywords)(PyObject *, PyObject *const *, Py_ssize_t, PyObject *);
typedef PyObject *(*vectorcallfunc)(PyObject *, PyObject *const *, size_t, PyObject *);
#define PY_VECTORCALL_ARGUMENTS_OFFSET ((size_t)1 << (8 * sizeof(size_t) - 1))
static inline Py_ssize_t PyVectorcall_NARGS(size_t n) { return (Py_ssize_t)(n & ~PY_VECTORCALL_ARGUMENTS_OFFSET); }
PyObject *PyCFunction_NewEx(PyMethodDef *, PyObject *, PyObject *);
#define PyCFunction_New(method, self) PyCFunction_NewEx((method), (self), NULL)
PyObject *PyCFunction_GetSelf(PyObject *);
PyCFunction PyCFunction_GetFunction(PyObject *);
int PyCFunction_GetFlags(PyObject *);
struct PyMethodDef {
    const char *ml_name;
    PyCFunction ml_meth;
    int ml_flags;
    const char *ml_doc;
};
#define METH_VARARGS 0x0001
#define METH_KEYWORDS 0x0002
#define METH_NOARGS 0x0004
#define METH_O 0x0008
#define METH_FASTCALL 0x0080
typedef struct { PyObject_HEAD PyObject *(*m_init)(void); Py_ssize_t m_index; PyObject *m_copy; } PyModuleDef_Base;
#define PyModuleDef_HEAD_INIT {PY_SSIZE_T_MAX, NULL, NULL, 0, NULL}
typedef struct PyModuleDef_Slot { int slot; void *value; } PyModuleDef_Slot;
#define Py_mod_create 1
#define Py_mod_exec 2
#define Py_mod_multiple_interpreters 3
#define Py_MOD_MULTIPLE_INTERPRETERS_NOT_SUPPORTED ((void *)0)
#define Py_MOD_MULTIPLE_INTERPRETERS_SUPPORTED ((void *)1)
#define Py_MOD_PER_INTERPRETER_GIL_SUPPORTED ((void *)2)
typedef struct PyModuleDef {
    PyModuleDef_Base m_base;
    const char *m_name;
    const char *m_doc;
    Py_ssize_t m_size;
    PyMethodDef *m_methods;
    PyModuleDef_Slot *m_slots;
    void *m_traverse;
    void *m_clear;
    void (*m_free)(void *);
} PyModuleDef;
#ifdef __cplusplus
#define PyMODINIT_FUNC extern "C" PyObject *
#else
#define PyMODINIT_FUNC PyObject *
#endif
PyObject *PyModule_Create(PyModuleDef *);
extern PyTypeObject PyModuleDef_Type;
PyObject *PyModuleDef_Init(PyModuleDef *);
PyObject *PyModule_GetDict(PyObject *);
void *PyModule_GetState(PyObject *);
int PyModule_AddObject(PyObject *, const char *, PyObject *);
int PyModule_AddObjectRef(PyObject *, const char *, PyObject *);
int PyModule_AddIntConstant(PyObject *, const char *, long);
int PyModule_AddStringConstant(PyObject *, const char *, const char *);
int PyImport_AppendInittab(const char *, PyObject *(*)(void));
PyObject *PyImport_ImportModule(const char *);
PyObject *PyObject_CallObject(PyObject *, PyObject *);
PyObject *PyObject_Call(PyObject *, PyObject *, PyObject *);
PyObject *PyObject_CallFunction(PyObject *, const char *, ...);
PyObject *PyObject_CallMethod(PyObject *, const char *, const char *, ...);
PyObject *PyObject_CallFunctionObjArgs(PyObject *, ...);
PyObject *PyObject_CallMethodObjArgs(PyObject *, PyObject *, ...);
PyObject *PyObject_CallNoArgs(PyObject *);
PyObject *PyObject_CallOneArg(PyObject *, PyObject *);
PyObject *PyObject_CallMethodNoArgs(PyObject *, PyObject *);
PyObject *PyObject_CallMethodOneArg(PyObject *, PyObject *, PyObject *);
PyObject *PyObject_Vectorcall(PyObject *, PyObject *const *, size_t, PyObject *);
PyObject *PyObject_VectorcallDict(PyObject *, PyObject *const *, size_t, PyObject *);
PyObject *PyObject_VectorcallMethod(PyObject *, PyObject *const *, size_t, PyObject *);
#define Py_CLEANUP_SUPPORTED 0x20000
int PyArg_ParseTuple(PyObject *, const char *, ...);
int PyArg_ParseTupleAndKeywords(PyObject *, PyObject *, const char *, char **, ...);
int PyArg_VaParse(PyObject *, const char *, va_list);
int PyArg_VaParseTupleAndKeywords(PyObject *, PyObject *, const char *, char **, va_list);
PyObject *Py_BuildValue(const char *, ...);
PyObject *Py_VaBuildValue(const char *, va_list);
struct Py_buffer {
    void *buf;
    PyObject *obj;
    Py_ssize_t len, itemsize;
    int readonly, ndim;
    char *format;
    Py_ssize_t *shape, *strides, *suboffsets;
    void *internal;
};
#define PyBUF_SIMPLE 0
#define PyBUF_MAX_NDIM 64
#define PyBUF_READ 0x100
#define PyBUF_WRITE 0x200
#define PyBUF_WRITABLE 0x0001
#define PyBUF_FORMAT 0x0004
#define PyBUF_ND 0x0008
#define PyBUF_STRIDES (0x0010 | PyBUF_ND)
#define PyBUF_C_CONTIGUOUS (0x0020 | PyBUF_STRIDES)
#define PyBUF_F_CONTIGUOUS (0x0040 | PyBUF_STRIDES)
#define PyBUF_ANY_CONTIGUOUS (0x0080 | PyBUF_STRIDES)
#define PyBUF_INDIRECT (0x0100 | PyBUF_STRIDES)
#define PyBUF_FULL_RO (PyBUF_INDIRECT | PyBUF_FORMAT)
#define PyBUF_FULL (PyBUF_FULL_RO | PyBUF_WRITABLE)
#define PyBUF_CONTIG_RO PyBUF_ND
#define PyBUF_CONTIG (PyBUF_ND | PyBUF_WRITABLE)
#define PyBUF_STRIDED_RO PyBUF_STRIDES
#define PyBUF_STRIDED (PyBUF_STRIDES | PyBUF_WRITABLE)
#define PyBUF_RECORDS_RO (PyBUF_STRIDES | PyBUF_FORMAT)
#define PyBUF_RECORDS (PyBUF_RECORDS_RO | PyBUF_WRITABLE)
int PyObject_CheckBuffer(PyObject *);
int PyObject_GetBuffer(PyObject *, Py_buffer *, int);
void PyBuffer_Release(Py_buffer *);
int PyBuffer_FillInfo(Py_buffer *, PyObject *, void *, Py_ssize_t, int, int);
int PyBuffer_IsContiguous(const Py_buffer *, char);
int PyBuffer_ToContiguous(void *, const Py_buffer *, Py_ssize_t, char);
int PyBuffer_FromContiguous(const Py_buffer *, const void *, Py_ssize_t, char);
void *PyBuffer_GetPointer(const Py_buffer *, const Py_ssize_t *);
PyObject *PyMemoryView_FromObject(PyObject *);
PyObject *PyMemoryView_FromMemory(char *, Py_ssize_t, int);
PyObject *PyMemoryView_FromBuffer(const Py_buffer *);
#define PyMemoryView_Check(o) Py_IS_TYPE((o), &PyMemoryView_Type)
Py_buffer *PyibCAPI_MemoryViewBuffer(PyObject *);
PyObject *PyibCAPI_MemoryViewBase(PyObject *);
#define PyMemoryView_GET_BUFFER PyibCAPI_MemoryViewBuffer
#define PyMemoryView_GET_BASE PyibCAPI_MemoryViewBase
typedef void (*PyCapsule_Destructor)(PyObject *);
#define PyCapsule_CheckExact(o) Py_IS_TYPE((o), &PyCapsule_Type)
PyObject *PyCapsule_New(void *, const char *, PyCapsule_Destructor);
void *PyCapsule_GetPointer(PyObject *, const char *);
const char *PyCapsule_GetName(PyObject *);
void *PyCapsule_GetContext(PyObject *);
PyCapsule_Destructor PyCapsule_GetDestructor(PyObject *);
int PyCapsule_SetPointer(PyObject *, void *);
int PyCapsule_SetName(PyObject *, const char *);
int PyCapsule_SetContext(PyObject *, void *);
int PyCapsule_SetDestructor(PyObject *, PyCapsule_Destructor);
void *PyCapsule_Import(const char *, int);
int PyCapsule_IsValid(PyObject *, const char *);
/* Explicitly release the native module cache; no Python interpreter is started. */
void PyibCAPI_ClearModules(void);
#ifdef __cplusplus
}
#endif
#endif
