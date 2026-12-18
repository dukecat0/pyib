/* Owned context bindings for the C source API. Values and variables are keyed
 * by identity, and copies share objects but own independent binding lists.
 * C API object access must still be serialized by the embedding host. */
#include "capi/type_internal.h"
#include <pthread.h>

typedef struct Binding {
    PyObject *variable, *value;
    struct Binding *next;
} Binding;
struct _pycontextobject {
    PyObject_HEAD
    Binding *bindings;
    PyContext *previous;
    int entered, implicit;
};
struct _pycontextvarobject { PyObject_HEAD PyObject *name, *default_value; };
struct _pycontexttokenobject {
    PyObject_HEAD
    PyContext *context;
    PyObject *variable, *old_value;
    int used;
};
typedef struct { PyContext *current; } ContextThread;
static pthread_once_t once = PTHREAD_ONCE_INIT;
static pthread_key_t key;
static int key_error;
static void thread_destroy(void *);
static void context_destroy(PyObject *object) {
    Binding *entry = ((PyContext *)object)->bindings;
    while (entry) {
        Binding *next = entry->next;
        Py_DECREF(entry->variable); Py_DECREF(entry->value); free(entry); entry = next;
    }
    free(object);
}
static void variable_destroy(PyObject *object) {
    PyContextVar *variable = (PyContextVar *)object;
    Py_DECREF(variable->name); Py_XDECREF(variable->default_value); free(object);
}
static void token_destroy(PyObject *object) {
    PyContextToken *token = (PyContextToken *)object;
    Py_XDECREF(token->context); Py_XDECREF(token->variable); Py_XDECREF(token->old_value); free(object);
}
#define CONTEXT_TYPE(symbol, text, layout, destroy) PyTypeObject symbol = { \
    .ob_refcnt = PY_SSIZE_T_MAX, .ob_type = &PyType_Type, .tp_name = text, \
    .tp_basicsize = sizeof(layout), .tp_dealloc = destroy, .tp_flags = Py_TPFLAGS_READY, \
    .tp_base = &PyBaseObject_Type, .tp_free = free }
CONTEXT_TYPE(PyContext_Type, "_contextvars.Context", PyContext, context_destroy);
CONTEXT_TYPE(PyContextVar_Type, "_contextvars.ContextVar", PyContextVar, variable_destroy);
CONTEXT_TYPE(PyContextToken_Type, "_contextvars.Token", PyContextToken, token_destroy);
static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static void setup(void) { key_error = pthread_key_create(&key, thread_destroy); }
static ContextThread *thread_state(int create, int *failed) {
    (void)PyThreadState_Get();
    if (failed) *failed = 0;
    if (pthread_once(&once, setup) || key_error) {
        if (failed) *failed = 1;
        error(PyExc_RuntimeError, "cannot initialize C API context storage"); return NULL;
    }
    ContextThread *thread = pthread_getspecific(key);
    if (!thread && create) {
        thread = calloc(1, sizeof(*thread));
        if (!thread) { if (failed) *failed = 1; PyErr_NoMemory(); return NULL; }
        thread->current = (PyContext *)PyContext_New();
        if (!thread->current) { if (failed) *failed = 1; free(thread); return NULL; }
        thread->current->entered = thread->current->implicit = 1;
        if (pthread_setspecific(key, thread)) {
            if (failed) *failed = 1;
            context_destroy((PyObject *)thread->current); free(thread);
            error(PyExc_RuntimeError, "cannot store C API context"); return NULL;
        }
    }
    return thread;
}
static void thread_destroy(void *pointer) {
    ContextThread *thread = pointer;
    PyGILState_STATE scope = PyGILState_Ensure();
    while (thread->current) {
        PyContext *current = thread->current;
        thread->current = current->previous; current->previous = NULL;
        current->entered = 0; Py_DECREF(current);
    }
    free(thread); PyGILState_Release(scope);
}
int pyib_capi_clear_context(void) {
    int failed; ContextThread *thread = thread_state(0, &failed);
    if (!thread) return failed ? -1 : 0;
    if (!thread->current->implicit)
        return error(PyExc_RuntimeError, "exit entered C API contexts before clearing modules");
    if (pthread_setspecific(key, NULL)) return error(PyExc_RuntimeError, "cannot clear C API context storage");
    thread_destroy(thread); return 0;
}
PyObject *PyContext_New(void) {
    (void)PyThreadState_Get();
    PyContext *context = calloc(1, sizeof(*context));
    if (!context) return PyErr_NoMemory();
    context->ob_refcnt = 1; context->ob_type = &PyContext_Type; return (PyObject *)context;
}
static Binding **find(PyContext *context, PyObject *variable) {
    Binding **entry = &context->bindings;
    while (*entry && (*entry)->variable != variable) entry = &(*entry)->next;
    return entry;
}
PyObject *PyContext_Copy(PyObject *object) {
    (void)PyThreadState_Get();
    if (!object || !PyContext_CheckExact(object)) { error(PyExc_TypeError, "expected a Context"); return NULL; }
    PyObject *copy = PyContext_New(); if (!copy) return NULL;
    Binding **at = &((PyContext *)copy)->bindings;
    for (Binding *entry = ((PyContext *)object)->bindings; entry; entry = entry->next) {
        Binding *next = calloc(1, sizeof(*next));
        if (!next) { Py_DECREF(copy); return PyErr_NoMemory(); }
        next->variable = Py_NewRef(entry->variable); next->value = Py_NewRef(entry->value);
        *at = next; at = &next->next;
    }
    return copy;
}
PyObject *PyContext_CopyCurrent(void) {
    int failed; ContextThread *thread = thread_state(0, &failed);
    if (!thread) return failed ? NULL : PyContext_New();
    return PyContext_Copy((PyObject *)thread->current);
}
int PyContext_Enter(PyObject *object) {
    (void)PyThreadState_Get();
    if (!object || !PyContext_CheckExact(object)) return error(PyExc_TypeError, "expected a Context");
    PyContext *context = (PyContext *)object;
    if (context->entered) return error(PyExc_RuntimeError, "Context is already entered");
    ContextThread *thread = thread_state(1, NULL); if (!thread) return -1;
    context->previous = thread->current; context->entered = 1;
    thread->current = (PyContext *)Py_NewRef(object); return 0;
}
int PyContext_Exit(PyObject *object) {
    (void)PyThreadState_Get();
    if (!object || !PyContext_CheckExact(object)) return error(PyExc_TypeError, "expected a Context");
    ContextThread *thread = thread_state(0, NULL);
    if (!thread || thread->current != (PyContext *)object)
        return error(PyExc_RuntimeError, "Context is not the current entered context");
    PyContext *context = (PyContext *)object;
    if (context->implicit) return error(PyExc_RuntimeError, "cannot exit the implicit Context");
    thread->current = context->previous; context->previous = NULL; context->entered = 0;
    Py_DECREF(context); return 0;
}
PyObject *PyContextVar_New(const char *name, PyObject *default_value) {
    (void)PyThreadState_Get();
    if (!name) { error(PyExc_SystemError, "NULL ContextVar name"); return NULL; }
    PyObject *text = PyUnicode_FromString(name); if (!text) return NULL;
    PyContextVar *variable = calloc(1, sizeof(*variable));
    if (!variable) { Py_DECREF(text); return PyErr_NoMemory(); }
    variable->ob_refcnt = 1; variable->ob_type = &PyContextVar_Type;
    variable->name = text; variable->default_value = Py_XNewRef(default_value); return (PyObject *)variable;
}
int PyContextVar_Get(PyObject *variable, PyObject *default_value, PyObject **value) {
    (void)PyThreadState_Get();
    if (!value) return error(PyExc_SystemError, "NULL ContextVar output");
    *value = NULL;
    if (!variable || !PyContextVar_CheckExact(variable)) return error(PyExc_TypeError, "expected a ContextVar");
    int failed; ContextThread *thread = thread_state(0, &failed); if (failed) return -1;
    Binding *entry = thread ? *find(thread->current, variable) : NULL;
    PyObject *result = entry ? entry->value : default_value ? default_value : ((PyContextVar *)variable)->default_value;
    *value = Py_XNewRef(result); return 0;
}
PyObject *PyContextVar_Set(PyObject *variable, PyObject *value) {
    (void)PyThreadState_Get();
    if (!variable || !PyContextVar_CheckExact(variable)) { error(PyExc_TypeError, "expected a ContextVar"); return NULL; }
    if (!value) { error(PyExc_SystemError, "NULL ContextVar value"); return NULL; }
    ContextThread *thread = thread_state(1, NULL); if (!thread) return NULL;
    Binding **slot = find(thread->current, variable);
    PyContextToken *token = calloc(1, sizeof(*token)); if (!token) return PyErr_NoMemory();
    token->ob_refcnt = 1; token->ob_type = &PyContextToken_Type;
    token->context = (PyContext *)Py_NewRef((PyObject *)thread->current);
    token->variable = Py_NewRef(variable); token->old_value = *slot ? Py_NewRef((*slot)->value) : NULL;
    if (!*slot) {
        Binding *entry = calloc(1, sizeof(*entry));
        if (!entry) { Py_DECREF(token); return PyErr_NoMemory(); }
        entry->variable = Py_NewRef(variable); *slot = entry;
    }
    PyObject *old = (*slot)->value; (*slot)->value = Py_NewRef(value); Py_XDECREF(old);
    return (PyObject *)token;
}
int PyContextVar_Reset(PyObject *variable, PyObject *object) {
    (void)PyThreadState_Get();
    if (!variable || !PyContextVar_CheckExact(variable)) return error(PyExc_TypeError, "expected a ContextVar");
    if (!object || !PyContextToken_CheckExact(object)) return error(PyExc_TypeError, "expected a Token");
    PyContextToken *token = (PyContextToken *)object;
    if (token->used) return error(PyExc_RuntimeError, "Token has already been used");
    if (token->variable != variable) return error(PyExc_ValueError, "Token belongs to a different ContextVar");
    ContextThread *thread = thread_state(0, NULL);
    if (!thread || token->context != thread->current) return error(PyExc_ValueError, "Token belongs to a different Context");
    Binding **slot = find(thread->current, variable);
    if (token->old_value) {
        if (!*slot) {
            Binding *entry = calloc(1, sizeof(*entry)); if (!entry) { PyErr_NoMemory(); return -1; }
            entry->variable = Py_NewRef(variable); *slot = entry;
        }
        PyObject *old = (*slot)->value; (*slot)->value = Py_NewRef(token->old_value);
        token->used = 1; Py_XDECREF(old);
    } else {
        Binding *entry = *slot;
        if (entry) *slot = entry->next;
        token->used = 1;
        if (entry) { Py_DECREF(entry->variable); Py_DECREF(entry->value); free(entry); }
    }
    return 0;
}
