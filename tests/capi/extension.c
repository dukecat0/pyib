/* The same source is built against CPython and pyib's compatibility header. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <pymem.h>
#include <pycapsule.h>
#include <stdint.h>
#include <limits.h>
#include <structmember.h>
#include <assert.h>

static void allocator_family(void *(*allocate)(size_t), void *(*zeroed)(size_t, size_t),
                             void *(*resize)(void *, size_t), void (*release)(void *)) {
    release(NULL);
    unsigned char *p = (unsigned char *)allocate(0); assert(p); p[0] = 19;
    p = (unsigned char *)resize(p, 32); assert(p && p[0] == 19);
    for (int i = 0; i < 32; i++) p[i] = (unsigned char)i;
    p = (unsigned char *)resize(p, 4); assert(p);
    for (int i = 0; i < 4; i++) assert(p[i] == i);
    p = (unsigned char *)resize(p, 0); assert(p); release(p);
    p = (unsigned char *)resize(NULL, 0); assert(p); release(p);
    p = (unsigned char *)resize(NULL, 16); assert(p); release(p);
    p = (unsigned char *)zeroed(4, 8); assert(p);
    for (int i = 0; i < 32; i++) assert(p[i] == 0);
    release(p);
    const size_t empty[][2] = {{0, 0}, {0, 16}, {16, 0}, {0, SIZE_MAX}, {SIZE_MAX, 0}};
    for (size_t i = 0; i < sizeof(empty) / sizeof(empty[0]); i++) {
        p = (unsigned char *)zeroed(empty[i][0], empty[i][1]); assert(p && p[0] == 0); release(p);
    }
    assert(!allocate(SIZE_MAX) && !allocate((size_t)PY_SSIZE_T_MAX + 1));
    assert(!zeroed(SIZE_MAX, 2) && !zeroed((size_t)PY_SSIZE_T_MAX / 2 + 1, 2));
    assert(!zeroed(1, SIZE_MAX));
    p = (unsigned char *)allocate(4); assert(p); memcpy(p, "keep", 4);
    assert(!resize(p, SIZE_MAX) && !resize(p, (size_t)PY_SSIZE_T_MAX + 1));
    assert(!memcmp(p, "keep", 4)); release(p);
}
static PyObject *allocator_roundtrip(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyErr_SetString(PyExc_ValueError, "preserved across allocation");
    allocator_family(PyMem_RawMalloc, PyMem_RawCalloc, PyMem_RawRealloc, PyMem_RawFree);
    allocator_family(PyMem_Malloc, PyMem_Calloc, PyMem_Realloc, PyMem_Free);
    allocator_family(PyObject_Malloc, PyObject_Calloc, PyObject_Realloc, PyObject_Free);
    PyThreadState *saved = PyEval_SaveThread();
    allocator_family(PyMem_RawMalloc, PyMem_RawCalloc, PyMem_RawRealloc, PyMem_RawFree);
    PyEval_RestoreThread(saved);
    assert(PyErr_ExceptionMatches(PyExc_ValueError)); PyErr_Clear();
    int *values = PyMem_New(int, 2); assert(values); values[0] = 42;
    PyMem_Resize(values, int, 8); assert(values && values[0] == 42);
    int *original = values;
    PyMem_Resize(values, int, SIZE_MAX); assert(!values && original[0] == 42); PyMem_Del(original);
    assert(!PyMem_New(int, SIZE_MAX) && !PyMem_NEW(int, -1));
    values = PyMem_NEW(int, 0); assert(values); PyMem_RESIZE(values, int, 0); assert(values); PyMem_DEL(values);
    void *pointer = PyMem_MALLOC(8); assert(pointer);
    pointer = PyMem_REALLOC(pointer, 16); assert(pointer); PyMem_FREE(pointer);
    pointer = PyObject_MALLOC(8); assert(pointer);
    pointer = PyObject_REALLOC(pointer, 16); assert(pointer); PyObject_FREE(pointer);
    void (*object_free)(void *) = PyObject_DEL; object_free(NULL);
    assert(!PyErr_Occurred()); Py_RETURN_TRUE;
}

static PyObject *add(PyObject *self, PyObject *args) {
    (void)self;
    long a, b;
    if (!PyArg_ParseTuple(args, "ll:add", &a, &b)) return NULL;
    if ((b > 0 && a > LONG_MAX - b) || (b < 0 && a < LONG_MIN - b)) {
        PyErr_SetString(PyExc_OverflowError, "addition overflow"); return NULL;
    }
    return PyLong_FromLong(a + b);
}
static PyObject *echo(PyObject *self, PyObject *arg) { (void)self; return Py_NewRef(arg); }
static PyObject *describe(PyObject *self, PyObject *args) {
    (void)self;
    const char *s; Py_ssize_t n; double scale = 2;
    if (!PyArg_ParseTuple(args, "s#|d:describe", &s, &n, &scale)) return NULL;
    PyObject *text = PyUnicode_FromStringAndSize(s, n); if (!text) return NULL;
    Py_ssize_t chars = PyUnicode_GetLength(text); Py_DECREF(text);
    return Py_BuildValue("(nnd)", n, chars, scale);
}
static PyObject *tick(PyObject *self, PyObject *unused) {
    (void)unused;
    long *counter = (long *)PyModule_GetState(self);
    return PyLong_FromLong(++*counter);
}
static PyObject *buffer_sum(PyObject *self, PyObject *arg) {
    (void)self;
    Py_buffer view;
    if (PyObject_GetBuffer(arg, &view, PyBUF_FULL_RO)) return NULL;
    long total = 0;
    for (Py_ssize_t i = 0; i < view.len; i++) total += ((unsigned char *)view.buf)[i];
    PyBuffer_Release(&view); return PyLong_FromLong(total);
}
static PyObject *make_bytes(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    return PyBytes_FromStringAndSize("a\0b\xff", 4);
}
static PyObject *store(PyObject *self, PyObject *arg) {
    if (PyObject_SetAttrString(self, "saved", arg)) return NULL;
    Py_RETURN_NONE;
}
static PyObject *load(PyObject *self, PyObject *unused) {
    (void)unused;
    return PyObject_GetAttrString(self, "saved");
}
static PyObject *record(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    return Py_BuildValue("{s:i,s:[iii],s:O}", "answer", 42, "items", 1, 2, 3, "ready", Py_True);
}
static PyObject *raises(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyErr_SetString(PyExc_ValueError, "extension failure"); return NULL;
}
static PyObject *bad_null(PyObject *self, PyObject *unused) { (void)self; (void)unused; return NULL; }
static PyObject *bad_result(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyErr_SetString(PyExc_ValueError, "left pending"); Py_RETURN_NONE;
}
static PyObject *exception_model(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyObject *dict = Py_BuildValue("{s:s,s:i}", "__doc__", "custom exception", "code", 17);
    if (!dict) return NULL;
    PyObject *parent = PyErr_NewException("capi_demo.ParentError", NULL, dict); Py_DECREF(dict);
    if (!parent) return NULL;
    PyObject *child = PyErr_NewException("capi_demo.ChildError", parent, NULL);
    PyObject *args = Py_BuildValue("(is)", 42, "details");
    PyObject *instance = child && args ? PyObject_CallObject(child, args) : NULL;
    Py_XDECREF(args);
    PyObject *name = NULL, *module = NULL, *doc = NULL, *code = NULL, *values = NULL, *result = NULL;
    int matches = 0;
    if (!instance) goto done;
    name = PyObject_GetAttrString(child, "__name__");
    module = PyObject_GetAttrString(child, "__module__");
    doc = PyObject_GetAttrString(parent, "__doc__");
    code = PyObject_GetAttrString(child, "code");
    values = PyObject_GetAttrString(instance, "args");
    if (!name || !module || !doc || !code || !values) goto done;
    PyErr_SetString(child, "test matching");
    matches = PyErr_ExceptionMatches(parent) && PyErr_ExceptionMatches(PyExc_Exception) &&
                  !PyErr_ExceptionMatches(PyExc_ImportError);
    PyErr_Clear();
    result = Py_BuildValue("(OOOOOi)", name, module, doc, code, values, matches);
done:
    Py_XDECREF(name); Py_XDECREF(module); Py_XDECREF(doc); Py_XDECREF(code); Py_XDECREF(values);
    Py_XDECREF(instance); Py_XDECREF(child); Py_DECREF(parent); return result;
}
static PyObject *custom_raise(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyObject *type = PyErr_NewException("capi_demo.CustomError", NULL, NULL);
    if (!type) return NULL;
    PyErr_SetString(type, "custom extension failure"); Py_DECREF(type); return NULL;
}
static PyObject *thread_roundtrip(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyThreadState *before = PyThreadState_Get();
    volatile long value = 6;
    Py_BEGIN_ALLOW_THREADS
        value *= 7;
    Py_END_ALLOW_THREADS
    return Py_BuildValue("(li)", (long)value, before == PyThreadState_Get());
}
static PyObject *callback_roundtrip(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyThreadState *saved = PyEval_SaveThread();
    int detached = PyGILState_Check();
    PyGILState_STATE outer = PyGILState_Ensure(), inner = PyGILState_Ensure();
    char buffer[8]; int length = PyOS_snprintf(buffer, sizeof(buffer), "%.*s:%d", 3, "abcdef", 42);
    PyGILState_Release(inner); PyGILState_Release(outer);
    int after_release = PyGILState_Check();
    PyEval_RestoreThread(saved);
    return Py_BuildValue("(siiii)", buffer, length, detached, after_release, PyGILState_Check());
}
static PyObject *callback_raises(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyThreadState *saved = PyEval_SaveThread();
    PyGILState_STATE scope = PyGILState_Ensure();
    char buffer[64];
    PyOS_snprintf(buffer, sizeof(buffer), "parameter %d is invalid in %.*s", 3, 6, "DGEQRF");
    PyErr_SetString(PyExc_ValueError, buffer);
    PyGILState_Release(scope); PyEval_RestoreThread(saved); return NULL;
}

static int parse_keyword_va(PyObject *args, PyObject *kwargs, const char *format, char **names, ...) {
    va_list ap; va_start(ap, names);
    int result = PyArg_VaParseTupleAndKeywords(args, kwargs, format, names, ap);
    va_end(ap); return result;
}
static PyObject *summarize(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    static char *names[] = {(char *)"values", (char *)"factor", (char *)"enabled", (char *)"label", NULL};
    PyObject *values; double factor = 2.0; int enabled = 1; const char *label = "result";
    if (!parse_keyword_va(args, kwargs, "O!|d$ps:summarize", names,
                          &PyList_Type, &values, &factor, &enabled, &label)) return NULL;
    double total = 0;
    for (Py_ssize_t i = 0; i < PyList_Size(values); i++) {
        double value = PyFloat_AsDouble(PyList_GetItem(values, i));
        if (PyErr_Occurred()) return NULL;
        total += value;
    }
    return Py_BuildValue("{s:d,s:s,s:O}", "total", enabled ? total * factor : 0.0,
                         "label", label, "enabled", enabled ? Py_True : Py_False);
}
static PyObject *positional(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    static char *names[] = {(char *)"", (char *)"offset", (char *)"label", NULL};
    int value, offset = 5; const char *label = "default";
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "i|is:positional", names, &value, &offset, &label)) return NULL;
    return Py_BuildValue("(iis)", value, offset, label);
}
int capi_converter_live;
static int copy_converter(PyObject *object, void *address) {
    char **copy = (char **)address;
    if (!object) {
        if (*copy) { PyMem_Free(*copy); *copy = NULL; capi_converter_live--; }
        return 1;
    }
    Py_ssize_t size; const char *text = PyUnicode_AsUTF8AndSize(object, &size);
    if (!text) return 0;
    *copy = (char *)PyMem_Malloc((size_t)size + 1);
    if (!*copy) { PyErr_NoMemory(); return 0; }
    memcpy(*copy, text, (size_t)size + 1); capi_converter_live++;
    return Py_CLEANUP_SUPPORTED;
}
static PyObject *converted_label(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    static char *names[] = {(char *)"label", (char *)"count", NULL};
    char *copy = NULL; int count = 1;
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "O&|i:converted_label", names, copy_converter, &copy, &count)) return NULL;
    PyObject *result = Py_BuildValue("(si)", copy, count);
    copy_converter(NULL, &copy); return result;
}
static PyObject *typed_options(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    static char *names[] = {(char *)"value", (char *)"items", (char *)"label", (char *)"converted", (char *)"enabled", NULL};
    PyObject *value, *items = Py_None;
    const char *label = ""; Py_ssize_t size = 0; char *copy = NULL; int enabled = 1;
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "O|O!s#O&$p:typed_options", names,
                                    &value, &PyList_Type, &items, &label, &size, copy_converter, &copy, &enabled)) return NULL;
    PyObject *result = Py_BuildValue("(OOs#sO)", value, items, label, size, copy ? copy : "none", enabled ? Py_True : Py_False);
    copy_converter(NULL, &copy); return result;
}
static PyObject *capture(PyObject *self, PyObject *args, PyObject *kwargs) {
    (void)self;
    return Py_BuildValue("(OO)", args, kwargs ? kwargs : Py_None);
}
static PyObject *converter_live(PyObject *self, PyObject *unused) {
    (void)self; (void)unused; return PyLong_FromLong(capi_converter_live);
}

static PyObject *buffer_info(PyObject *self, PyObject *object) {
    (void)self; Py_buffer view;
    if (PyObject_GetBuffer(object, &view, PyBUF_FULL_RO)) return NULL;
    PyObject *shape = PyTuple_New(view.ndim), *strides = PyTuple_New(view.ndim);
    if (!shape || !strides) { Py_XDECREF(shape); Py_XDECREF(strides); PyBuffer_Release(&view); return NULL; }
    for (int i = 0; i < view.ndim; i++) {
        PyObject *extent = PyLong_FromSsize_t(view.shape[i]), *step = PyLong_FromSsize_t(view.strides[i]);
        if (!extent || !step) { Py_XDECREF(extent); Py_XDECREF(step); Py_DECREF(shape); Py_DECREF(strides); PyBuffer_Release(&view); return NULL; }
        PyTuple_SET_ITEM(shape, i, extent); PyTuple_SET_ITEM(strides, i, step);
    }
    PyObject *result = Py_BuildValue("(snniOOiii)", view.format, view.len, view.itemsize, view.ndim, shape, strides,
        PyBuffer_IsContiguous(&view, 'C'), PyBuffer_IsContiguous(&view, 'F'), view.readonly);
    Py_DECREF(shape); Py_DECREF(strides); PyBuffer_Release(&view); return result;
}
static PyObject *buffer_bytes(PyObject *self, PyObject *object) {
    (void)self; Py_buffer view;
    if (PyObject_GetBuffer(object, &view, PyBUF_FULL_RO)) return NULL;
    PyObject *result = PyBytes_FromStringAndSize(NULL, view.len);
    if (result && PyBuffer_ToContiguous(PyBytes_AsString(result), &view, view.len, 'C')) Py_CLEAR(result);
    PyBuffer_Release(&view); return result;
}
static PyObject *buffer_view(PyObject *self, PyObject *object) { (void)self; return PyMemoryView_FromObject(object); }
static PyObject *zero_array(PyObject *self, PyObject *unused) {
    (void)self; (void)unused; static double zero = 0;
    Py_ssize_t shape = 1; Py_buffer view; memset(&view, 0, sizeof(view));
    view.buf = &zero; view.len = view.itemsize = sizeof(double); view.ndim = 1;
    view.shape = &shape; view.format = (char *)"d";
    return PyMemoryView_FromBuffer(&view);
}
static PyObject *parse_buffer(PyObject *self, PyObject *args) {
    (void)self; Py_buffer view; int count = 1;
    if (!PyArg_ParseTuple(args, "y*|i:parse_buffer", &view, &count)) return NULL;
    PyObject *result = Py_BuildValue("(ni)", view.len, count); PyBuffer_Release(&view); return result;
}
static PyObject *parse_text_buffer(PyObject *self, PyObject *args) {
    (void)self; Py_buffer view;
    if (!PyArg_ParseTuple(args, "z*:parse_text_buffer", &view)) return NULL;
    PyObject *result = PyBytes_FromStringAndSize((const char *)view.buf, view.len); PyBuffer_Release(&view); return result;
}
static PyObject *writable_buffer(PyObject *self, PyObject *args) {
    (void)self; Py_buffer view; int mask = 1;
    if (!PyArg_ParseTuple(args, "w*|i:writable_buffer", &view, &mask)) return NULL;
    if (view.len) ((unsigned char *)view.buf)[0] ^= (unsigned char)mask;
    PyObject *result = PyMemoryView_FromObject(view.obj); PyBuffer_Release(&view); return result;
}
static PyObject *strided_info(PyObject *self, PyObject *unused) {
    (void)unused;
    static signed char data[8] = {0,1,2,3,4,5,6,7};
    Py_ssize_t shape[2] = {2,2}, strides[2] = {4,-2};
    Py_buffer view; memset(&view, 0, sizeof(view)); view.buf = data + 2;
    view.len = 4; view.itemsize = 1; view.ndim = 2; view.shape = shape; view.strides = strides; view.format = (char *)"b";
    PyObject *memory = PyMemoryView_FromBuffer(&view); if (!memory) return NULL;
    PyObject *info = buffer_info(self, memory), *bytes = info ? buffer_bytes(self, memory) : NULL;
    PyObject *result = info && bytes ? Py_BuildValue("(OO)", info, bytes) : NULL;
    Py_XDECREF(info); Py_XDECREF(bytes); Py_DECREF(memory); return result;
}

typedef struct {
    PyObject_HEAD
    long count;
    PyObject *label;
    double measure, sample;
    int marker, exports;
    char active;
    Py_ssize_t shape, stride;
} Counter;
static long counter_created, counter_freed, counter_buffers, counter_releases;
static PyObject *counter_new(PyTypeObject *type, PyObject *args, PyObject *kwargs) {
    (void)args; (void)kwargs;
    Counter *c = (Counter *)type->tp_alloc(type, 0); if (!c) return NULL;
    c->label = Py_NewRef(Py_None); c->marker = 123; c->measure = 1.25;
    c->shape = 1; c->stride = sizeof(double); c->active = 1; counter_created++;
    return (PyObject *)c;
}
static int counter_init(PyObject *object, PyObject *args, PyObject *kwargs) {
    Counter *c = (Counter *)object;
    static char *names[] = {(char *)"value", (char *)"label", NULL};
    long value = 0; PyObject *label = Py_None;
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "|lO:Counter", names, &value, &label)) return -1;
    c->count = value; c->sample = (double)value;
    PyObject *old = c->label; c->label = Py_NewRef(label); Py_XDECREF(old); return 0;
}
static void counter_dealloc(PyObject *object) {
    Counter *c = (Counter *)object; assert(c->exports == 0);
    Py_XDECREF(c->label); counter_freed++; Py_TYPE(object)->tp_free(object);
}
static PyObject *counter_increment(PyObject *object, PyObject *args) {
    Counter *c = (Counter *)object; long delta = 1;
    if (!PyArg_ParseTuple(args, "|l:increment", &delta)) return NULL;
    if ((delta > 0 && c->count > LONG_MAX - delta) || (delta < 0 && c->count < LONG_MIN - delta)) {
        PyErr_SetString(PyExc_OverflowError, "counter overflow"); return NULL;
    }
    c->count += delta; c->sample = (double)c->count; return PyLong_FromLong(c->count);
}
static PyObject *counter_call(PyObject *object, PyObject *args, PyObject *kwargs) {
    static char *names[] = {(char *)"factor", NULL}; double factor = 1;
    if (!PyArg_ParseTupleAndKeywords(args, kwargs, "|d", names, &factor)) return NULL;
    return PyFloat_FromDouble(((Counter *)object)->count * factor);
}
static PyObject *counter_double(PyObject *object, void *closure) {
    (void)closure; return PyFloat_FromDouble(((Counter *)object)->count * 2.0);
}
static int counter_set_double(PyObject *object, PyObject *value, void *closure) {
    (void)closure;
    if (!value) { PyErr_SetString(PyExc_TypeError, "cannot delete doubled"); return -1; }
    long n = PyLong_AsLong(value); if (PyErr_Occurred()) return -1;
    if (n % 2) { PyErr_SetString(PyExc_ValueError, "doubled must be even"); return -1; }
    ((Counter *)object)->count = n / 2; return 0;
}
static int counter_getbuffer(PyObject *object, Py_buffer *view, int flags) {
    Counter *c = (Counter *)object; c->sample = (double)c->count;
    if (PyBuffer_FillInfo(view, object, &c->sample, sizeof(double), 0, flags)) return -1;
    view->itemsize = sizeof(double);
    if (flags & PyBUF_FORMAT) view->format = (char *)"d";
    if (flags & PyBUF_ND) view->shape = &c->shape;
    if ((flags & PyBUF_STRIDES) == PyBUF_STRIDES) view->strides = &c->stride;
    c->exports++; counter_buffers++; return 0;
}
static void counter_releasebuffer(PyObject *object, Py_buffer *view) {
    assert(view->obj == object); Counter *c = (Counter *)object;
    assert(c->exports > 0); c->exports--; counter_releases++;
}
static PyMethodDef counter_methods[] = {
    {"increment", counter_increment, METH_VARARGS, "Increment the counter"}, {NULL, NULL, 0, NULL}
};
static PyMemberDef counter_members[] = {
    {"count", T_LONG, offsetof(Counter, count), 0, "Counter value"},
    {"label", T_OBJECT_EX, offsetof(Counter, label), 0, "Owned object member"},
    {"measure", T_DOUBLE, offsetof(Counter, measure), 0, "Double member"},
    {"marker", T_INT, offsetof(Counter, marker), READONLY, "Read-only member"},
    {"active", T_BOOL, offsetof(Counter, active), 0, "Boolean member"},
    {NULL, 0, 0, 0, NULL}
};
static PyGetSetDef counter_getset[] = {
    {"doubled", counter_double, counter_set_double, "Computed property", NULL},
    {"readonly", counter_double, NULL, "Read-only property", NULL}, {NULL, NULL, NULL, NULL, NULL}
};
static PyBufferProcs counter_buffer = {counter_getbuffer, counter_releasebuffer};
static PyTypeObject CounterType = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "capi_demo.Counter", .tp_basicsize = sizeof(Counter), .tp_dealloc = counter_dealloc,
    .tp_call = counter_call, .tp_as_buffer = &counter_buffer,
    .tp_flags = Py_TPFLAGS_DEFAULT | Py_TPFLAGS_BASETYPE, .tp_doc = "Native counter",
    .tp_methods = counter_methods, .tp_members = counter_members, .tp_getset = counter_getset,
    .tp_init = counter_init, .tp_new = counter_new
};
static int add_counter_types(PyObject *module) {
    if (PyType_Ready(&CounterType)) return -1;
    Py_INCREF(&CounterType);
    if (PyModule_AddObject(module, "Counter", (PyObject *)&CounterType)) { Py_DECREF(&CounterType); return -1; }
    PyType_Slot slots[] = {{0, NULL}};
    PyType_Spec spec = {"capi_demo.HeapCounter", sizeof(Counter), 0, Py_TPFLAGS_DEFAULT, slots};
    PyObject *bases = PyTuple_Pack(1, (PyObject *)&CounterType); if (!bases) return -1;
    PyObject *heap = PyType_FromSpecWithBases(&spec, bases); Py_DECREF(bases); if (!heap) return -1;
    int status = PyModule_AddObject(module, "HeapCounter", heap); if (status) Py_DECREF(heap); return status;
}
static PyObject *make_counter(PyObject *module, const char *name, long value) {
    PyObject *type = PyObject_GetAttrString(module, name); if (!type) return NULL;
    PyObject *args = Py_BuildValue("(l)", value); PyObject *result = args ? PyObject_CallObject(type, args) : NULL;
    Py_XDECREF(args); Py_DECREF(type); return result;
}
static PyObject *counter_model(PyObject *module, PyObject *args) {
    const char *name = "Counter"; long initial = 3, delta = 2;
    if (!PyArg_ParseTuple(args, "|sll", &name, &initial, &delta)) return NULL;
    PyObject *object = make_counter(module, name, initial); if (!object) return NULL;
    PyObject *method = PyObject_GetAttrString(object, "increment"); Py_DECREF(object); if (!method) return NULL;
    /* A bound method owns its receiver after the creating reference is gone. */
    object = PyCFunction_GetSelf(method); assert(object && PyCallable_Check(object));
    PyObject *callargs = Py_BuildValue("(l)", delta), *incremented = callargs ? PyObject_CallObject(method, callargs) : NULL;
    Py_XDECREF(callargs); if (!incremented) { Py_DECREF(method); return NULL; }
    PyObject *doubled = PyObject_GetAttrString(object, "doubled"), *marker = PyObject_GetAttrString(object, "marker");
    callargs = Py_BuildValue("(d)", 1.5);
    PyObject *called = callargs ? PyObject_CallObject(object, callargs) : NULL; Py_XDECREF(callargs);
    PyObject *result = doubled && marker && called ? Py_BuildValue("(OOOO)", incremented, doubled, marker, called) : NULL;
    Py_DECREF(incremented); Py_XDECREF(doubled); Py_XDECREF(marker); Py_XDECREF(called); Py_DECREF(method); return result;
}
static PyObject *counter_attribute(PyObject *module, PyObject *args) {
    const char *type_name, *name, *operation = "get"; PyObject *value = Py_None;
    if (!PyArg_ParseTuple(args, "ss|sO", &type_name, &name, &operation, &value)) return NULL;
    PyObject *o = make_counter(module, type_name, 7); if (!o) return NULL;
    int status = 0;
    if (!strcmp(operation, "set")) status = PyObject_SetAttrString(o, name, value);
    else if (!strcmp(operation, "delete")) status = PyObject_DelAttrString(o, name);
    PyObject *result = status ? NULL : PyObject_GetAttrString(o, name); Py_DECREF(o); return result;
}
static PyObject *counter_stats(PyObject *module, PyObject *unused) {
    (void)module; (void)unused;
    return Py_BuildValue("(llll)", counter_created - counter_freed, counter_buffers - counter_releases, counter_created, counter_freed);
}
static void collect_call(PyObject *out, PyObject *value) {
    assert(value && !PyList_Append(out, value)); Py_DECREF(value);
}
static PyObject *build_va(const char *format, ...) {
    va_list ap; va_start(ap, format);
    PyObject *value = Py_VaBuildValue(format, ap); va_end(ap); return value;
}
static PyObject *call_model(PyObject *module, PyObject *unused) {
    (void)unused;
    PyObject *out = PyList_New(0), *capture_method = PyObject_GetAttrString(module, "capture");
    PyObject *name = PyUnicode_FromString("capture"), *pair = Py_BuildValue("(ii)", 11, 22);
    assert(out && capture_method && name && pair);
    collect_call(out, PyObject_CallFunction(capture_method, NULL));
    collect_call(out, PyObject_CallFunction(capture_method, ""));
    collect_call(out, PyObject_CallFunction(capture_method, " \t,:"));
    collect_call(out, PyObject_CallFunction(capture_method, "i", 7));
    collect_call(out, PyObject_CallFunction(capture_method, "(ii)", 3, 4));
    collect_call(out, PyObject_CallFunction(capture_method, "O", pair));
    collect_call(out, PyObject_CallFunction(capture_method, "(O)", pair));
    collect_call(out, PyObject_CallFunction(capture_method, "s#", "a\0b", (Py_ssize_t)3));
    collect_call(out, PyObject_CallFunctionObjArgs(capture_method, pair, (PyObject *)NULL));
    collect_call(out, PyObject_CallFunctionObjArgs(capture_method, (PyObject *)NULL));
    collect_call(out, PyObject_CallNoArgs(capture_method));
    collect_call(out, PyObject_CallOneArg(capture_method, pair));
    collect_call(out, PyObject_CallMethod(module, "capture", "is", 4, "hello"));
    collect_call(out, PyObject_CallMethod(module, "capture", NULL));
    collect_call(out, PyObject_CallMethod(module, "capture", ""));
    collect_call(out, PyObject_CallMethod(module, "capture", "O", pair));
    collect_call(out, PyObject_CallMethodObjArgs(module, name, pair, Py_None, (PyObject *)NULL));
    collect_call(out, PyObject_CallMethodObjArgs(module, name, (PyObject *)NULL));
    collect_call(out, PyObject_CallMethodNoArgs(module, name));
    collect_call(out, PyObject_CallMethodOneArg(module, name, pair));
    collect_call(out, build_va("n[y#]", (Py_ssize_t)7, "a\0b", (Py_ssize_t)3));
    PyObject *counter = make_counter(module, "Counter", 3), *increment = PyUnicode_FromString("increment");
    PyObject *number = PyLong_FromLong(4); assert(counter && increment && number);
    collect_call(out, PyObject_CallMethod(counter, "increment", "i", 2));
    collect_call(out, PyObject_CallMethodNoArgs(counter, increment));
    collect_call(out, PyObject_CallMethodOneArg(counter, increment, number));
    collect_call(out, PyObject_CallMethodObjArgs(counter, increment, number, (PyObject *)NULL));
    collect_call(out, PyObject_CallFunction(counter, "i", 3));
    collect_call(out, PyObject_CallOneArg(counter, number));
    Py_DECREF(number); Py_DECREF(increment); Py_DECREF(counter);
    Py_DECREF(pair); Py_DECREF(name); Py_DECREF(capture_method); return out;
}
static int call_capsules_freed;
static void call_capsule_free(PyObject *capsule) { (void)capsule; call_capsules_freed++; }
static PyObject *call_capsule(void) { return PyCapsule_New(&call_capsules_freed, "call argument", call_capsule_free); }
static void call_expected(PyObject *type) { assert(PyErr_ExceptionMatches(type)); PyErr_Clear(); }
static PyObject *call_ownership(PyObject *module, PyObject *unused) {
    (void)unused; call_capsules_freed = 0;
    PyObject *echo_method = PyObject_GetAttrString(module, "echo"), *raises_method = PyObject_GetAttrString(module, "raises_args");
    PyObject *capsule = call_capsule(); assert(echo_method && raises_method && capsule);
    PyObject *value = PyObject_CallFunction(echo_method, "N", capsule); assert(value == capsule);
    Py_DECREF(value); assert(call_capsules_freed == 1);
    capsule = call_capsule(); assert(capsule);
    assert(!PyObject_CallFunction(raises_method, "N", capsule)); call_expected(PyExc_ValueError);
    assert(call_capsules_freed == 2);
    capsule = call_capsule(); assert(capsule);
    assert(!PyObject_CallMethod(module, "absent_method", "N", capsule)); call_expected(PyExc_AttributeError);
    assert(call_capsules_freed == 2); Py_DECREF(capsule); assert(call_capsules_freed == 3);
    capsule = call_capsule(); assert(capsule);
    value = PyObject_CallFunctionObjArgs(echo_method, capsule, (PyObject *)NULL); assert(value == capsule);
    Py_DECREF(value); assert(Py_REFCNT(capsule) == 1);
    assert(!PyObject_CallFunctionObjArgs(raises_method, capsule, (PyObject *)NULL)); call_expected(PyExc_ValueError);
    assert(Py_REFCNT(capsule) == 1); Py_DECREF(capsule); assert(call_capsules_freed == 4);
    /* Record whether a non-callable method consumes N before rejecting it. */
    assert(!PyObject_SetAttrString(module, "not_callable", Py_None));
    capsule = call_capsule(); assert(capsule); Py_INCREF(capsule);
    assert(!PyObject_CallMethod(module, "not_callable", "N", capsule)); call_expected(PyExc_TypeError);
    Py_ssize_t method_refs = Py_REFCNT(capsule); assert(method_refs == 1 || method_refs == 2);
    if (method_refs == 2) Py_DECREF(capsule);
    Py_DECREF(capsule);
    capsule = call_capsule(); assert(capsule); Py_INCREF(capsule);
    assert(!PyObject_CallFunction(Py_None, "N", capsule)); call_expected(PyExc_TypeError);
    Py_ssize_t function_refs = Py_REFCNT(capsule); assert(function_refs == 1 || function_refs == 2);
    if (function_refs == 2) Py_DECREF(capsule);
    Py_DECREF(capsule);
    Py_DECREF(echo_method); Py_DECREF(raises_method); assert(call_capsules_freed == 6);
    return Py_BuildValue("(nni)", method_refs, function_refs, call_capsules_freed);
}
static PyObject *call_bad(PyObject *module, PyObject *args) {
    int code; if (!PyArg_ParseTuple(args, "i", &code)) return NULL;
    PyObject *method = PyObject_GetAttrString(module, code == 5 ? "add" : code == 6 ? "raises" :
        code == 8 ? "bad_null" : code == 9 ? "bad_result" : "record");
    PyObject *name = PyUnicode_FromString("record"), *value = NULL; assert(method && name);
    switch (code) {
    case 0: value = PyObject_CallMethod(module, "absent_method", NULL); break;
    case 1: value = PyObject_CallNoArgs(Py_None); break;
    case 2: value = PyObject_CallFunctionObjArgs(Py_None, Py_None, (PyObject *)NULL); break;
    case 3: value = PyObject_CallOneArg(method, Py_None); break;
    case 4: value = PyObject_CallMethodOneArg(module, name, Py_None); break;
    case 5: value = PyObject_CallFunction(method, "i", 1); break;
    case 6: value = PyObject_CallNoArgs(method); break;
    case 8: case 9: value = PyObject_CallNoArgs(method); break;
    default: value = PyObject_CallMethodObjArgs(module, Py_None, (PyObject *)NULL); break;
    }
    Py_DECREF(name); Py_DECREF(method); return value;
}
typedef struct { int version; long (*sum)(long, long); } CapsuleAPI;
static long capsule_sum(long left, long right) { return left + right; }
static CapsuleAPI capsule_api = {1, capsule_sum};
typedef struct { int old_calls, new_calls, payload; } CapsuleState;
static void capsule_old_destroy(PyObject *capsule) {
    CapsuleState *state = (CapsuleState *)PyCapsule_GetContext(capsule); assert(state); state->old_calls++;
}
static void capsule_new_destroy(PyObject *capsule) {
    CapsuleState *state = (CapsuleState *)PyCapsule_GetContext(capsule);
    const char *name = PyCapsule_GetName(capsule);
    assert(state && name && !strcmp(name, "capsule.updated"));
    assert(PyCapsule_GetPointer(capsule, name) == &state->payload);
    assert(PyCapsule_GetDestructor(capsule) == capsule_new_destroy);
    state->new_calls++;
    assert(!PyCapsule_SetContext(capsule, NULL) && !PyCapsule_SetName(capsule, NULL));
    assert(!PyCapsule_SetDestructor(capsule, NULL)); PyMem_RawFree((void *)name);
}
static PyObject *capsule_model(PyObject *module, PyObject *unused) {
    (void)module; (void)unused;
    int first = 7; CapsuleState state = {0, 0, 42};
    static const char original_name[] = "capsule.original";
    PyObject *capsule = PyCapsule_New(&first, original_name, capsule_old_destroy); assert(capsule);
    assert(PyCapsule_CheckExact(capsule) && PyCapsule_GetName(capsule) == original_name);
    assert(!PyCapsule_GetContext(capsule) && !PyErr_Occurred());
    PyObject *resource = PyBytes_FromString("borrowed capsule context"); assert(resource);
    Py_ssize_t refs = Py_REFCNT(resource);
    assert(!PyCapsule_SetContext(capsule, resource) && PyCapsule_GetContext(capsule) == resource);
    assert(Py_REFCNT(resource) == refs);
    assert(!PyCapsule_SetContext(capsule, NULL) && Py_REFCNT(resource) == refs); Py_DECREF(resource);
    assert(PyCapsule_SetPointer(capsule, NULL) == -1); call_expected(PyExc_ValueError);
    assert(PyCapsule_GetPointer(capsule, original_name) == &first);
    char *name = (char *)PyMem_RawMalloc(sizeof("capsule.updated")); assert(name);
    memcpy(name, "capsule.updated", sizeof("capsule.updated"));
    assert(!PyCapsule_SetPointer(capsule, &state.payload) && !PyCapsule_SetName(capsule, name));
    assert(PyCapsule_GetName(capsule) == name && PyCapsule_IsValid(capsule, "capsule.updated"));
    assert(!PyCapsule_IsValid(capsule, original_name));
    assert(!PyCapsule_SetContext(capsule, &state) && !PyCapsule_SetDestructor(capsule, capsule_new_destroy));
    assert(!state.old_calls && !state.new_calls);
    PyErr_SetString(PyExc_ValueError, "preserved capsule error");
    assert(PyCapsule_GetPointer(capsule, "capsule.updated") == &state.payload);
    assert(PyCapsule_GetContext(capsule) == &state && PyCapsule_GetName(capsule) == name);
    assert(!PyCapsule_IsValid(capsule, "wrong") && !PyCapsule_IsValid(Py_None, NULL));
    assert(PyErr_ExceptionMatches(PyExc_ValueError));
    Py_DECREF(capsule); call_expected(PyExc_ValueError);
    assert(!state.old_calls && state.new_calls == 1);
    capsule = PyCapsule_New(&first, NULL, NULL); assert(capsule);
    assert(!PyCapsule_GetName(capsule) && !PyCapsule_GetContext(capsule) && !PyCapsule_GetDestructor(capsule));
    assert(!PyErr_Occurred() && PyCapsule_IsValid(capsule, NULL));
    assert(!PyCapsule_SetName(capsule, "") && PyCapsule_IsValid(capsule, "") && !PyCapsule_IsValid(capsule, NULL));
    assert(!PyCapsule_SetName(capsule, NULL) && PyCapsule_GetPointer(capsule, NULL) == &first);
    assert(!PyCapsule_SetContext(capsule, &state) && !PyCapsule_SetDestructor(capsule, capsule_old_destroy));
    assert(!PyCapsule_SetDestructor(capsule, NULL)); Py_DECREF(capsule); assert(!state.old_calls);
    CapsuleAPI *direct = (CapsuleAPI *)PyCapsule_Import("capi_demo._C_API", 0);
    CapsuleAPI *nested = (CapsuleAPI *)PyCapsule_Import("capi_demo.nested._C_API", 1);
    assert(direct == &capsule_api && nested == direct && direct->version == 1);
    return Py_BuildValue("(iill)", state.old_calls, state.new_calls, direct->sum(12, 30), nested->sum(17, 25));
}
static PyObject *capsule_bad(PyObject *self, PyObject *args) {
    (void)self; int code, status = -1;
    if (!PyArg_ParseTuple(args, "i", &code)) return NULL;
    switch (code) {
    case 0: (void)PyCapsule_GetContext(Py_None); break;
    case 1: (void)PyCapsule_GetName(Py_None); break;
    case 2: (void)PyCapsule_GetDestructor(Py_None); break;
    case 3: status = PyCapsule_SetContext(Py_None, NULL); break;
    case 4: status = PyCapsule_SetName(Py_None, NULL); break;
    case 5: status = PyCapsule_SetPointer(Py_None, &capsule_api); break;
    case 6: status = PyCapsule_SetDestructor(Py_None, NULL); break;
    case 7: return PyCapsule_New(NULL, "invalid", NULL);
    case 8: {
        PyObject *capsule = PyCapsule_New(&capsule_api, "valid", NULL); if (!capsule) return NULL;
        status = PyCapsule_SetPointer(capsule, NULL);
        assert(PyCapsule_GetPointer(capsule, "valid") == &capsule_api); Py_DECREF(capsule); break;
    }
    case 9: (void)PyCapsule_Import("pyib_missing_capsule_fixture.api", 0); break;
    case 10: (void)PyCapsule_Import("capi_demo.no_capsule", 0); break;
    case 11: (void)PyCapsule_Import("capi_demo._WRONG_API", 0); break;
    case 12: (void)PyCapsule_Import("capi_demo.describe", 0); break;
    case 13: (void)PyCapsule_Import("capi_demo.nested.absent", 0); break;
    case 14: (void)PyCapsule_Import("", 0); break;
    case 15: (void)PyCapsule_Import("pyib_missing_capsule_fixture.api", 1); break;
    default: (void)PyCapsule_Import("capi_demo.nested", 0); break;
    }
    if (PyErr_Occurred()) return NULL;
    return PyLong_FromLong(status);
}
static PyObject *invoke(PyObject *module, PyObject *args) {
    const char *name; PyObject *positional, *kwargs = Py_None;
    if (!PyArg_ParseTuple(args, "sO|O", &name, &positional, &kwargs)) return NULL;
    PyObject *method = PyObject_GetAttrString(module, name); if (!method) return NULL;
    PyObject *result = PyObject_Call(method, positional, kwargs == Py_None ? NULL : kwargs); Py_DECREF(method); return result;
}
#define KEYWORD_METHOD(function) (PyCFunction)(void (*)(void))(function)
static PyMethodDef methods[] = {
    {"allocator_roundtrip", allocator_roundtrip, METH_NOARGS, NULL},
    {"call_model", call_model, METH_NOARGS, NULL}, {"call_ownership", call_ownership, METH_NOARGS, NULL},
    {"call_bad", call_bad, METH_VARARGS, NULL},
    {"capsule_model", capsule_model, METH_NOARGS, NULL}, {"capsule_bad", capsule_bad, METH_VARARGS, NULL},
    {"add", add, METH_VARARGS, NULL}, {"echo", echo, METH_O, NULL},
    {"describe", describe, METH_VARARGS, NULL}, {"tick", tick, METH_NOARGS, NULL},
    {"buffer_sum", buffer_sum, METH_O, NULL}, {"record", record, METH_NOARGS, NULL},
    {"make_bytes", make_bytes, METH_NOARGS, NULL},
    {"store", store, METH_O, NULL}, {"load", load, METH_NOARGS, NULL},
    {"summarize", KEYWORD_METHOD(summarize), METH_VARARGS | METH_KEYWORDS, NULL},
    {"positional", KEYWORD_METHOD(positional), METH_VARARGS | METH_KEYWORDS, NULL},
    {"converted_label", KEYWORD_METHOD(converted_label), METH_VARARGS | METH_KEYWORDS, NULL},
    {"typed_options", KEYWORD_METHOD(typed_options), METH_VARARGS | METH_KEYWORDS, NULL},
    {"capture", KEYWORD_METHOD(capture), METH_VARARGS | METH_KEYWORDS, NULL},
    {"converter_live", converter_live, METH_NOARGS, NULL},
    {"buffer_info", buffer_info, METH_O, NULL}, {"buffer_bytes", buffer_bytes, METH_O, NULL},
    {"buffer_view", buffer_view, METH_O, NULL}, {"parse_buffer", parse_buffer, METH_VARARGS, NULL},
    {"zero_array", zero_array, METH_NOARGS, NULL},
    {"parse_text_buffer", parse_text_buffer, METH_VARARGS, NULL}, {"writable_buffer", writable_buffer, METH_VARARGS, NULL},
    {"strided_info", strided_info, METH_NOARGS, NULL},
    {"counter_model", counter_model, METH_VARARGS, NULL},
    {"counter_attribute", counter_attribute, METH_VARARGS, NULL}, {"counter_stats", counter_stats, METH_NOARGS, NULL},
    {"invoke", invoke, METH_VARARGS, NULL},
    {"exception_model", exception_model, METH_NOARGS, NULL}, {"custom_raise", custom_raise, METH_NOARGS, NULL},
    {"thread_roundtrip", thread_roundtrip, METH_NOARGS, NULL},
    {"callback_roundtrip", callback_roundtrip, METH_NOARGS, NULL}, {"callback_raises", callback_raises, METH_NOARGS, NULL},
    {"raises", raises, METH_NOARGS, NULL}, {"bad_null", bad_null, METH_NOARGS, NULL},
    {"raises_args", raises, METH_VARARGS, NULL},
    {"bad_result", bad_result, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}
};
int capi_fixture_freed;
static void free_state(void *module) {
    if (PyModule_GetState((PyObject *)module)) capi_fixture_freed++;
}
static struct PyModuleDef definition = {
    PyModuleDef_HEAD_INIT, "capi_demo", "C API conformance fixture", sizeof(long), methods,
    NULL, NULL, NULL, free_state
};
static PyModuleDef nested_definition = {PyModuleDef_HEAD_INIT, "capi_demo.nested", NULL, -1, NULL, NULL, NULL, NULL, NULL};
static int add_capsule_exports(PyObject *module) {
    PyObject *direct = PyCapsule_New(&capsule_api, "capi_demo._C_API", NULL);
    PyObject *nested = PyModule_Create(&nested_definition);
    PyObject *table = PyCapsule_New(&capsule_api, "capi_demo.nested._C_API", NULL);
    PyObject *wrong = PyCapsule_New(&capsule_api, "different.name", NULL);
    int failed = !direct || !nested || !table || !wrong;
    if (!failed) failed = PyModule_AddObjectRef(module, "_C_API", direct) ||
        PyModule_AddObjectRef(nested, "_C_API", table) || PyModule_AddObjectRef(module, "nested", nested) ||
        PyModule_AddObjectRef(module, "_WRONG_API", wrong);
    Py_XDECREF(direct); Py_XDECREF(nested); Py_XDECREF(table); Py_XDECREF(wrong); return failed ? -1 : 0;
}
PyMODINIT_FUNC PyInit_capi_demo(void) {
    PyObject *module = PyModule_Create(&definition); if (!module) return NULL;
    if (add_counter_types(module) || add_capsule_exports(module)) { Py_DECREF(module); return NULL; }
    return module;
}
