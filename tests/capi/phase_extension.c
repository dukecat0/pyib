/* The same multi-phase source is built against CPython and pyib. */
#include <Python.h>

int capi_phase_freed;
static PyObject *read_state(PyObject *module, PyObject *unused) {
    (void)unused;
    return PyLong_FromLong(*(long *)PyModule_GetState(module));
}
static PyObject *increment(PyObject *module, PyObject *arg) {
    long amount = PyLong_AsLong(arg);
    if (amount == -1 && PyErr_Occurred()) return NULL;
    long *state = PyModule_GetState(module);
    *state += amount;
    return PyLong_FromLong(*state);
}
static PyMethodDef methods[] = {
    {"read", read_state, METH_NOARGS, NULL},
    {"increment", increment, METH_O, NULL},
    {NULL, NULL, 0, NULL}
};
static int first_exec(PyObject *module) {
    long *state = PyModule_GetState(module);
    if (!state || *state) {
        PyErr_SetString(PyExc_RuntimeError, "module state was not zero-initialized");
        return -1;
    }
    /* Methods and module attributes are available during execution. */
    PyObject *method = PyObject_GetAttrString(module, "read");
    if (!method) return -1;
    PyObject *value = PyObject_CallObject(method, NULL);
    Py_DECREF(method);
    if (!value) return -1;
    long initial = PyLong_AsLong(value); Py_DECREF(value);
    if (initial != 0 || PyErr_Occurred()) return -1;
    *state = 40;
    return PyModule_AddIntConstant(module, "first", 1);
}
static int second_exec(PyObject *module) {
    PyObject *first = PyObject_GetAttrString(module, "first");
    if (!first) return -1;
    long value = PyLong_AsLong(first); Py_DECREF(first);
    if (value != 1 || PyErr_Occurred()) return -1;
    *(long *)PyModule_GetState(module) += 2;
    return 0;
}
static void free_state(void *module) { (void)module; capi_phase_freed++; }
static PyModuleDef_Slot slots[] = {
    {Py_mod_exec, first_exec},
    {Py_mod_exec, second_exec},
    {Py_mod_multiple_interpreters, Py_MOD_PER_INTERPRETER_GIL_SUPPORTED},
    {0, NULL}
};
static PyModuleDef definition = {
    .m_base = PyModuleDef_HEAD_INIT,
    .m_name = "phase_demo",
    .m_doc = "multi-phase test module",
    .m_size = sizeof(long),
    .m_methods = methods,
    .m_slots = slots,
    .m_free = free_state
};
PyMODINIT_FUNC PyInit_phase_demo(void) { return PyModuleDef_Init(&definition); }
