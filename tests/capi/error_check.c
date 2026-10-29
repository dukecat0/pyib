#include <Python.h>
#include <assert.h>
#include <pthread.h>
#include <string.h>

static void expected(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *get(PyObject *o, const char *name) {
    PyObject *value = PyObject_GetAttrString(o, name); assert(value); return value;
}
static int format_va(char *buffer, size_t size, const char *format, ...) {
    va_list args; va_start(args, format);
    int result = PyOS_vsnprintf(buffer, size, format, args); va_end(args); return result;
}
static void callback_checks(void) {
    PyThreadState *state = PyThreadState_Get(); assert(PyGILState_Check());
    PyGILState_STATE attached = PyGILState_Ensure(); assert(attached == PyGILState_LOCKED);
    PyGILState_Release(attached); assert(PyGILState_Check());
    PyErr_SetString(PyExc_RuntimeError, "before callback");
    assert(PyEval_SaveThread() == state && !PyGILState_Check());
    PyGILState_STATE outer = PyGILState_Ensure();
    assert(outer == PyGILState_UNLOCKED && PyThreadState_Get() == state && PyGILState_Check());
    assert(PyErr_ExceptionMatches(PyExc_RuntimeError));
    PyGILState_STATE inner = PyGILState_Ensure(); assert(inner == PyGILState_LOCKED);
    Py_BEGIN_ALLOW_THREADS
        volatile long native = 6; native *= 7; assert(native == 42);
    Py_END_ALLOW_THREADS
    PyErr_SetString(PyExc_ValueError, "callback error");
    PyGILState_Release(inner); assert(PyGILState_Check());
    PyGILState_Release(outer); assert(!PyGILState_Check());
    PyEval_RestoreThread(state); assert(PyGILState_Check());
    PyObject *type, *value, *traceback; PyErr_Fetch(&type, &value, &traceback);
    assert(type == PyExc_ValueError && !strcmp(PyUnicode_AsUTF8(value), "callback error"));
    Py_DECREF(type); Py_DECREF(value); Py_XDECREF(traceback);
    char buffer[8]; memset(buffer, 'x', sizeof(buffer));
    assert(PyOS_snprintf(buffer, sizeof(buffer), "%.*s:%d", 3, "abcdef", 42) == 6);
    assert(!strcmp(buffer, "abc:42"));
    assert(format_va(buffer, 4, "%s", "abcdef") == 6 && !strcmp(buffer, "abc"));
    assert(PyOS_snprintf(buffer, 1, "%s", "abcdef") == 6 && !buffer[0]);
    assert(PyOS_snprintf(buffer, (size_t)INT_MAX, "%s", "large") == -666 && !buffer[0]);
}
static void *worker(void *main_state) {
    PyThreadState *state = PyThreadState_Get(); assert(state != main_state);
    PyErr_SetString(PyExc_TypeError, "worker error");
    assert(PyEval_SaveThread() == state);
    PyEval_RestoreThread(state);
    assert(PyErr_ExceptionMatches(PyExc_TypeError)); PyErr_Clear(); return NULL;
}
void capi_error_checks(void) {
    callback_checks();
    assert(sizeof(PyHeapTypeObject) == sizeof(PyTypeObject));
    assert(sizeof(Py_hash_t) == sizeof(Py_ssize_t));
    assert(sizeof(Py_intptr_t) == sizeof(void *));
    PyThreadState *state = PyThreadState_Get();
    PyErr_SetString(PyExc_ValueError, "main error");
    assert(PyEval_SaveThread() == state);
    volatile long native = 6; native *= 7; assert(native == 42);
    PyEval_RestoreThread(state); assert(PyThreadState_Get() == state);
    pthread_t thread; assert(!pthread_create(&thread, NULL, worker, state));
    assert(!pthread_join(thread, NULL)); expected(PyExc_ValueError);
    Py_BEGIN_ALLOW_THREADS
        native += 1;
        Py_BLOCK_THREADS
        assert(PyThreadState_Get() == state);
        Py_UNBLOCK_THREADS
        native -= 1;
    Py_END_ALLOW_THREADS
    assert(native == 42 && PyThreadState_Get() == state);

    PyObject *dict = Py_BuildValue("{s:s,s:i}", "__doc__", "owned documentation", "code", 17);
    PyObject *base = PyErr_NewException("test.ParentError", NULL, dict); assert(base);
    assert(PyExceptionClass_Check(base));
    assert(!strcmp(PyUnicode_AsUTF8(PyDict_GetItemString(dict, "__module__")), "test"));
    Py_DECREF(dict);
    PyObject *value = get(base, "__name__"); assert(!strcmp(PyUnicode_AsUTF8(value), "ParentError")); Py_DECREF(value);
    value = get(base, "__doc__"); assert(!strcmp(PyUnicode_AsUTF8(value), "owned documentation")); Py_DECREF(value);
    value = get(base, "code"); assert(PyLong_AsLong(value) == 17); Py_DECREF(value);
    assert(!strcmp(((PyHeapTypeObject *)base)->ht_type.tp_name, "test.ParentError"));
    PyObject *bases = PyTuple_Pack(1, base);
    PyObject *child = PyErr_NewException("test.ChildError", bases, NULL); assert(child);
    Py_DECREF(bases); assert(Py_REFCNT(base) == 2);
    PyObject *args = Py_BuildValue("(is)", 42, "details");
    PyObject *instance = PyObject_CallObject(child, args); assert(instance);
    assert(Py_REFCNT(child) == 2 && Py_REFCNT(args) == 2);
    value = get(instance, "args"); assert(value == args); Py_DECREF(value); Py_DECREF(args);
    value = Py_BuildValue("[is]", 7, "changed");
    assert(!PyObject_SetAttrString(instance, "args", value)); Py_DECREF(value);
    value = get(instance, "args"); assert(PyTuple_Check(value));
    assert(PyLong_AsLong(PyTuple_GetItem(value, 0)) == 7); Py_DECREF(value);
    assert(PyObject_DelAttrString(instance, "args") == -1); expected(PyExc_TypeError);
    assert(PyObject_SetAttrString(instance, "args", Py_None) == -1); expected(PyExc_TypeError);
    Py_DECREF(instance); assert(Py_REFCNT(child) == 1);
    PyErr_SetString(child, "owned error class");
    assert(Py_REFCNT(child) == 2 && PyErr_ExceptionMatches(base));
    assert(PyErr_ExceptionMatches(PyExc_Exception) && !PyErr_ExceptionMatches(PyExc_ImportError));
    Py_DECREF(child); PyErr_Clear(); assert(Py_REFCNT(base) == 1); Py_DECREF(base);

    assert(!PyErr_NewException("MissingModule", NULL, NULL)); expected(PyExc_SystemError);
    assert(!PyErr_NewException("test.Bad", Py_None, NULL)); expected(PyExc_TypeError);
    assert(!PyErr_NewException("test.Bad", NULL, Py_None)); expected(PyExc_TypeError);
    bases = PyTuple_Pack(2, PyExc_ValueError, PyExc_TypeError);
    assert(!PyErr_NewException("test.Bad", bases, NULL)); expected(PyExc_NotImplementedError); Py_DECREF(bases);
    dict = Py_BuildValue("{s:O}", "__new__", Py_None);
    assert(!PyErr_NewException("test.Bad", NULL, dict)); expected(PyExc_NotImplementedError); Py_DECREF(dict);
    base = PyErr_NewException("test.ImportFailure", PyExc_ImportError, NULL); assert(base);
    PyErr_SetString(base, "inherits builtin"); assert(PyErr_ExceptionMatches(PyExc_ImportError)); PyErr_Clear(); Py_DECREF(base);
    assert(!PyImport_ImportModule("test.not_registered"));
    assert(PyErr_ExceptionMatches(PyExc_ImportError)); expected(PyExc_ModuleNotFoundError);
    PyObject *capsule = PyCapsule_New(&state, NULL, NULL); assert(capsule);
    assert(PyCapsule_CheckExact(capsule) && !PyCapsule_CheckExact(Py_None)); Py_DECREF(capsule);
    assert(!PyErr_Occurred());
}

static void *wrong_thread(void *state) { PyEval_RestoreThread(state); return NULL; }
void capi_thread_misuse(const char *which) {
    if (!strcmp(which, "null")) PyEval_RestoreThread(NULL);
    else if (!strcmp(which, "attached")) PyEval_RestoreThread(PyThreadState_Get());
    else if (!strcmp(which, "callback_unbalanced")) PyGILState_Release(PyGILState_LOCKED);
    else if (!strcmp(which, "callback_double_release")) {
        PyGILState_STATE scope = PyGILState_Ensure(); PyGILState_Release(scope); PyGILState_Release(scope);
    } else if (!strcmp(which, "callback_detached_release")) {
        PyGILState_STATE scope = PyGILState_Ensure(); (void)PyEval_SaveThread(); PyGILState_Release(scope);
    } else if (!strcmp(which, "callback_overflow")) {
        for (int i = 0; i <= 64; i++) (void)PyGILState_Ensure();
    } else if (!strcmp(which, "format_zero")) {
        char buffer[1]; (void)PyOS_snprintf(buffer, 0, "%s", "bad");
    } else if (!strcmp(which, "format_null")) (void)PyOS_snprintf(NULL, 1, "%s", "bad");
    else {
        PyThreadState *state = PyEval_SaveThread();
        if (!strcmp(which, "save_twice")) (void)PyEval_SaveThread();
        else if (!strcmp(which, "get_detached")) (void)PyThreadState_Get();
        else if (!strcmp(which, "error_detached")) (void)PyErr_Occurred();
        else if (!strcmp(which, "warn_detached")) (void)PyErr_WarnEx(PyExc_RuntimeWarning, "detached", 1);
        else if (!strcmp(which, "unraisable_detached")) PyErr_WriteUnraisable(Py_None);
        else if (!strcmp(which, "context_new_detached")) (void)PyContext_New();
        else if (!strcmp(which, "context_get_detached")) {
            PyObject *value = NULL; (void)PyContextVar_Get(Py_None, NULL, &value);
        }
        else if (!strcmp(which, "mem_malloc_detached")) (void)PyMem_Malloc(1);
        else if (!strcmp(which, "mem_calloc_detached")) (void)PyMem_Calloc(1, 1);
        else if (!strcmp(which, "mem_realloc_detached")) (void)PyMem_Realloc(NULL, 1);
        else if (!strcmp(which, "mem_free_detached")) PyMem_Free(NULL);
        else if (!strcmp(which, "obj_malloc_detached")) (void)PyObject_Malloc(1);
        else if (!strcmp(which, "obj_calloc_detached")) (void)PyObject_Calloc(1, 1);
        else if (!strcmp(which, "obj_realloc_detached")) (void)PyObject_Realloc(NULL, 1);
        else if (!strcmp(which, "obj_free_detached")) PyObject_Free(NULL);
        else if (!strcmp(which, "callback_mismatch")) {
            (void)PyGILState_Ensure(); PyGILState_Release(PyGILState_LOCKED);
        }
        else if (!strcmp(which, "wrong_thread")) {
            pthread_t thread; assert(!pthread_create(&thread, NULL, wrong_thread, state));
            assert(!pthread_join(thread, NULL));
        } else if (!strcmp(which, "restore_twice")) {
            PyEval_RestoreThread(state); PyEval_RestoreThread(state);
        }
    }
    assert(!"thread misuse must abort");
}
