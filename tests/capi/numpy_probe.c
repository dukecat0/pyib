/* Test adapter only: NumPy's dummymodule.c is compiled without source edits. */
#include <Python.h>

static PyObject *inspect_dummy(PyObject *self, PyObject *unused) {
    (void)self; (void)unused;
    PyObject *module = PyImport_ImportModule("_dummy");
    if (!module) return NULL;
    PyObject *again = PyImport_ImportModule("_dummy");
    if (!again) { Py_DECREF(module); return NULL; }
    int cached = module == again;
    Py_DECREF(again);
    PyObject *name = PyObject_GetAttrString(module, "__name__");
    PyObject *doc = PyObject_GetAttrString(module, "__doc__");
    PyObject *result = name && doc ? Py_BuildValue("(OOi)", name, doc, cached) : NULL;
    Py_XDECREF(name); Py_XDECREF(doc); Py_DECREF(module);
    return result;
}
static PyMethodDef methods[] = {
    {"inspect", inspect_dummy, METH_NOARGS, NULL},
    {NULL, NULL, 0, NULL}
};
static PyModuleDef definition = {
    .m_base = PyModuleDef_HEAD_INIT, .m_name = "numpy_probe",
    .m_size = -1, .m_methods = methods
};
PyMODINIT_FUNC PyInit_numpy_probe(void) { return PyModule_Create(&definition); }
