/* Warning/error diagnostics for rebuilt extensions. There are no interpreter
 * frames or Python warnings/sys hooks here. Unsupported filter specifications
 * and registries are refused instead of being silently ignored. */
#include "capi/type_internal.h"

typedef struct WarningSeen {
    PyObject *category;
    char *message;
    struct WarningSeen *next;
} WarningSeen;
static WarningSeen *seen;

void pyib_capi_clear_warnings(void) {
    while (seen) {
        WarningSeen *entry = seen; seen = entry->next;
        Py_DECREF(entry->category); free(entry->message); free(entry);
    }
}
static int failure(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static const char *short_name(PyObject *category) {
    const char *name = ((PyTypeObject *)category)->tp_name, *dot = strrchr(name, '.');
    return dot ? dot + 1 : name;
}
static int warn(PyObject *category, const char *message, const char *filename,
                int lineno, const char *module, int registry) {
    (void)PyThreadState_Get();
    if (!category) category = PyExc_RuntimeWarning;
    if (!PyExceptionClass_Check(category) ||
        !PyType_IsSubtype((PyTypeObject *)category, (PyTypeObject *)PyExc_Warning))
        return failure(PyExc_TypeError, "warning category must derive from Warning");
    if (!message || !filename) return failure(PyExc_SystemError, "NULL warning message or filename");
    /* Validate strings even when the selected action suppresses the warning. */
    PyObject *text = PyUnicode_FromString(message), *file = text ? PyUnicode_FromString(filename) : NULL;
    Py_XDECREF(text); Py_XDECREF(file); if (PyErr_Occurred()) return -1;
    const char *action = getenv("PYTHONWARNINGS");
    int configured = action && *action;
    if (!configured) action = "default";
    if (strcmp(action, "default") && strcmp(action, "always") && strcmp(action, "ignore") && strcmp(action, "error"))
        return failure(PyExc_NotImplementedError, "pyib C API supports only global default/always/ignore/error PYTHONWARNINGS actions");
    if (!strcmp(action, "ignore")) return 0;
    if (!strcmp(action, "error")) { PyErr_SetString(category, message); return -1; }
    if (!module && !strcmp(filename, "__main__.py")) module = "__main__";
    if (!configured &&
        ((PyType_IsSubtype((PyTypeObject *)category, (PyTypeObject *)PyExc_DeprecationWarning) &&
          (!module || strcmp(module, "__main__"))) ||
         PyType_IsSubtype((PyTypeObject *)category, (PyTypeObject *)PyExc_PendingDeprecationWarning) ||
         PyType_IsSubtype((PyTypeObject *)category, (PyTypeObject *)PyExc_ImportWarning) ||
         PyType_IsSubtype((PyTypeObject *)category, (PyTypeObject *)PyExc_ResourceWarning))) return 0;
    if (registry && !strcmp(action, "default")) {
        for (WarningSeen *entry = seen; entry; entry = entry->next)
            if (entry->category == category && !strcmp(entry->message, message)) return 0;
        WarningSeen *entry = calloc(1, sizeof(*entry));
        if (!entry) { PyErr_NoMemory(); return -1; }
        size_t length = strlen(message);
        entry->message = malloc(length + 1);
        if (!entry->message) { free(entry); PyErr_NoMemory(); return -1; }
        memcpy(entry->message, message, length + 1); entry->category = Py_NewRef(category);
        entry->next = seen; seen = entry;
    }
    if (fprintf(stderr, "%s:%d: %s: %s\n", filename, lineno, short_name(category), message) < 0)
        return failure(PyExc_RuntimeError, "cannot write C API warning to stderr");
    return 0;
}
int PyErr_WarnEx(PyObject *category, const char *message, Py_ssize_t stacklevel) {
    if (stacklevel > 1) return failure(PyExc_NotImplementedError, "pyib C API warning stack frames are unavailable");
    return warn(category, message, "<pyib-capi>", 1, "pyib_capi", 1);
}
int PyErr_WarnExplicit(PyObject *category, const char *message, const char *filename,
                       int lineno, const char *module, PyObject *registry) {
    if (registry) return failure(PyExc_NotImplementedError, "pyib C API explicit warning registries are unavailable");
    return warn(category, message, filename, lineno, module, 0);
}
/* Print without executing arbitrary Python code. String contexts use a quoted
 * representation; other contexts identify their type. No traceback is stored. */
static void quoted(const char *text, Py_ssize_t length) {
    fputc('\'', stderr);
    for (Py_ssize_t i = 0; i < length; i++) {
        unsigned char byte = (unsigned char)text[i];
        if (byte == '\'' || byte == '\\') { fputc('\\', stderr); fputc(byte, stderr); }
        else if (byte == '\n') fputs("\\n", stderr);
        else if (byte == '\r') fputs("\\r", stderr);
        else if (byte == '\t') fputs("\\t", stderr);
        else if (byte < 32 || byte == 127) fprintf(stderr, "\\x%02x", byte);
        else fputc(byte, stderr);
    }
    fputc('\'', stderr);
}
void PyErr_WriteUnraisable(PyObject *context) {
    PyObject *type, *value, *traceback; PyErr_Fetch(&type, &value, &traceback);
    if (context && context != Py_None) {
        fputs("Exception ignored in: ", stderr);
        if (PyUnicode_Check(context)) {
            Py_ssize_t length; const char *text = PyUnicode_AsUTF8AndSize(context, &length);
            if (text) quoted(text, length);
        } else fprintf(stderr, "<%s object>", Py_TYPE(context)->tp_name);
        fputc('\n', stderr);
    }
    if (!type) { Py_XDECREF(value); Py_XDECREF(traceback); PyErr_Clear(); return; }
    fprintf(stderr, "%s", PyType_Check(type) ? ((PyTypeObject *)type)->tp_name : Py_TYPE(type)->tp_name);
    PyObject *message = value && PyUnicode_Check(value) ? Py_NewRef(value) : NULL;
    if (!message && value && PyObject_TypeCheck(value, (PyTypeObject *)PyExc_BaseException)) {
        PyObject *args = PyObject_GetAttrString(value, "args");
        if (args && PyTuple_Check(args) && PyTuple_Size(args) == 1) {
            PyObject *first = PyTuple_GetItem(args, 0);
            if (PyUnicode_Check(first)) message = Py_NewRef(first);
        }
        Py_XDECREF(args);
    }
    if (message) {
        Py_ssize_t length; const char *text = PyUnicode_AsUTF8AndSize(message, &length);
        if (text && length) { fputs(": ", stderr); fwrite(text, 1, (size_t)length, stderr); }
    } else if (value) fputs(": <exception str() unavailable>", stderr);
    fputc('\n', stderr);
    Py_XDECREF(message);
    Py_XDECREF(type); Py_XDECREF(value); Py_XDECREF(traceback);
    /* Destructor and stream failures must not leak an error to the caller. */
    PyErr_Clear();
}
