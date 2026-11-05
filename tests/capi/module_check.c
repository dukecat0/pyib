#include <Python.h>
#include <assert.h>
#include <string.h>

PyObject *PyInit_phase_demo(void);
extern int capi_phase_freed;
static int executions, failures_freed, capsules_freed;
static int failure_mode;
static void expect_error(PyObject *type) {
    assert(PyErr_ExceptionMatches(type)); PyErr_Clear();
}
static PyObject *read(PyObject *module) {
    PyObject *method = PyObject_GetAttrString(module, "read"); assert(method);
    PyObject *value = PyObject_CallObject(method, NULL); Py_DECREF(method);
    return value;
}
static void capsule_free(PyObject *capsule) { (void)capsule; capsules_freed++; }
static void failed_free(void *module) {
    assert(PyModule_GetState(module)); failures_freed++;
    /* Cleanup must preserve the original initialization failure. */
    PyErr_SetString(PyExc_TypeError, "error from destructor");
}
static int fail_exec(PyObject *module) {
    executions++;
    assert(*(long *)PyModule_GetState(module) == 0);
    *(long *)PyModule_GetState(module) = 99;
    PyObject *capsule = PyCapsule_New(&executions, "failure", capsule_free);
    assert(capsule && !PyModule_AddObject(module, "owned", capsule));
    if (failure_mode == 3) {
        assert(!PyImport_ImportModule("failing")); return -1;
    }
    if (failure_mode != 1) PyErr_SetString(PyExc_ValueError, "execution failed");
    return failure_mode == 2 ? 0 : -1;
}
static PyObject *read_method(PyObject *module, PyObject *unused) {
    (void)unused;
    return PyLong_FromLong(*(long *)PyModule_GetState(module));
}
static PyMethodDef methods[] = {{"read", read_method, METH_NOARGS, NULL}, {NULL, NULL, 0, NULL}};
static PyModuleDef_Slot fail_slots[] = {{Py_mod_exec, fail_exec}, {0, NULL}};
static PyModuleDef failure_def = {
    .m_base = PyModuleDef_HEAD_INIT, .m_name = "failing", .m_size = sizeof(long),
    .m_methods = methods, .m_slots = fail_slots, .m_free = failed_free
};
static PyObject *failure_init(void) { return PyModuleDef_Init(&failure_def); }
static PyModuleDef_Slot invalid_slots[] = {{12345, NULL}, {0, NULL}};
static PyModuleDef invalid_def = {
    .m_base = PyModuleDef_HEAD_INIT, .m_name = "invalid", .m_slots = invalid_slots
};
static PyObject *invalid_init(void) { return PyModuleDef_Init(&invalid_def); }
static PyObject *null_init(void) { return NULL; }
static PyObject *bad_init(void) { return PyLong_FromLong(42); }
static PyObject *error_init(void) {
    PyErr_SetString(PyExc_ValueError, "bad initializer");
    return PyModuleDef_Init(&invalid_def);
}
void capi_module_checks(void) {
    PyObject *definition = PyInit_phase_demo();
    assert(definition == PyInit_phase_demo());
    assert(Py_IS_TYPE(definition, &PyModuleDef_Type));
    assert(!PyModule_Create((PyModuleDef *)definition)); expect_error(PyExc_SystemError);
    assert(!PyModuleDef_Init(NULL)); expect_error(PyExc_SystemError);
    assert(!PyImport_AppendInittab("phase_demo", PyInit_phase_demo));
    PyObject *module = PyImport_ImportModule("phase_demo"); assert(module);
    PyObject *again = PyImport_ImportModule("phase_demo"); assert(again == module);
    Py_DECREF(again);
    PyObject *value = read(module); assert(value && PyLong_AsLong(value) == 42); Py_DECREF(value);
    PyObject *name = PyObject_GetAttrString(module, "__name__"); assert(name);
    assert(!strcmp(PyUnicode_AsUTF8(name), "phase_demo")); Py_DECREF(name);
    Py_DECREF(module);
    assert(!capi_phase_freed);

    assert(!PyImport_AppendInittab("failing", failure_init));
    for (failure_mode = 0; failure_mode < 4; failure_mode++) {
        assert(!PyImport_ImportModule("failing"));
        expect_error(failure_mode == 0 ? PyExc_ValueError :
                     failure_mode == 3 ? PyExc_ImportError : PyExc_SystemError);
        assert(executions == failure_mode + 1);
        assert(failures_freed == executions && capsules_freed == executions);
    }
    assert(!PyImport_AppendInittab("invalid", invalid_init));
    assert(!PyImport_ImportModule("invalid")); expect_error(PyExc_NotImplementedError);
    invalid_slots[0].slot = Py_mod_create;
    assert(!PyImport_ImportModule("invalid")); expect_error(PyExc_NotImplementedError);
    invalid_slots[0].slot = Py_mod_exec;
    assert(!PyImport_ImportModule("invalid")); expect_error(PyExc_SystemError);
    invalid_slots[0].slot = Py_mod_multiple_interpreters;
    invalid_slots[0].value = (void *)99;
    assert(!PyImport_ImportModule("invalid")); expect_error(PyExc_SystemError);
    invalid_slots[0].value = Py_MOD_MULTIPLE_INTERPRETERS_SUPPORTED;
    invalid_def.m_size = -1;
    assert(!PyImport_ImportModule("invalid")); expect_error(PyExc_SystemError);
    invalid_def.m_size = 0;
    /* Definition name differs from registered name: multi-phase uses the latter. */
    invalid_def.m_name = "unused_definition_name";
    module = PyImport_ImportModule("invalid"); assert(module);
    name = PyObject_GetAttrString(module, "__name__"); assert(name);
    assert(!strcmp(PyUnicode_AsUTF8(name), "invalid")); Py_DECREF(name); Py_DECREF(module);
    assert(!PyImport_AppendInittab("null_init", null_init));
    assert(!PyImport_ImportModule("null_init")); expect_error(PyExc_SystemError);
    assert(!PyImport_AppendInittab("bad_init", bad_init));
    assert(!PyImport_ImportModule("bad_init")); expect_error(PyExc_SystemError);
    assert(!PyImport_AppendInittab("error_init", error_init));
    assert(!PyImport_ImportModule("error_init")); expect_error(PyExc_SystemError);
    assert(!PyErr_Occurred());
}
