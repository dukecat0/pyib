/* Link with NumPy's unmodified wrapper and bundled LAPACK companion objects.
 * This tests native kernels and callback attachment without faking _ARRAY_API. */
#include <Python.h>
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
#include "lapack_lite/f2c.h"

PyObject *PyInit_lapack_lite(void);
int dgeqrf_(integer *, integer *, double *, integer *, double *, double *, integer *, integer *);
int dorgqr_(integer *, integer *, integer *, double *, integer *, double *, double *, integer *, integer *);

int main(void) {
    integer m = 3, n = 2, k = 2, lda = 3, lwork = 128, info = 0;
    const double original[] = {1, 2, 3, 4, 5, 7};
    double a[6], tau[2], work[128]; memcpy(a, original, sizeof(a));
    PyThreadState *saved = PyEval_SaveThread();
    assert(dgeqrf_(&m, &n, a, &lda, tau, work, &lwork, &info) == 0 && info == 0);
    double r00 = a[0], r01 = a[3], r11 = a[4];
    assert(dorgqr_(&m, &n, &k, a, &lda, tau, work, &lwork, &info) == 0 && info == 0);
    PyEval_RestoreThread(saved); assert(!PyErr_Occurred());
    for (int i = 0; i < 3; i++) {
        assert(fabs(a[i] * r00 - original[i]) < 1e-12);
        assert(fabs(a[i] * r01 + a[i + 3] * r11 - original[i + 3]) < 1e-12);
    }
    for (int i = 0; i < 2; i++) for (int j = 0; j < 2; j++) {
        double dot = 0;
        for (int row = 0; row < 3; row++) dot += a[row + i * 3] * a[row + j * 3];
        assert(fabs(dot - (i == j)) < 1e-12);
    }
    puts("QR reconstruction and orthogonality passed");

    m = -1; saved = PyEval_SaveThread();
    assert(dgeqrf_(&m, &n, a, &lda, tau, work, &lwork, &info) == 0 && info == -1);
    assert(!PyGILState_Check()); PyEval_RestoreThread(saved);
    assert(PyErr_ExceptionMatches(PyExc_ValueError));
    PyObject *type, *value, *traceback;
    PyErr_Fetch(&type, &value, &traceback);
    const char *message = PyUnicode_AsUTF8(value);
    assert(message && !strcmp(message, "On entry to DGEQRF parameter number 1 had an illegal value"));
    printf("ValueError: %s\n", message);
    Py_DECREF(type); Py_DECREF(value); Py_XDECREF(traceback);

    assert(!PyImport_AppendInittab("lapack_lite", PyInit_lapack_lite));
    assert(!PyImport_ImportModule("lapack_lite"));
    assert(PyErr_ExceptionMatches(PyExc_ImportError));
    PyErr_Fetch(&type, &value, &traceback);
    message = PyUnicode_AsUTF8(value);
    /* NumPy prints the missing-module error and replaces it with ImportError. */
    assert(message && !strcmp(message, "numpy._core.multiarray failed to import"));
    printf("ImportError: %s\n", message);
    Py_DECREF(type); Py_DECREF(value); Py_XDECREF(traceback);
    /* The upstream initializer sets a process-global flag before array import.
     * Its own guard prevents retry, even though pyib discards the failed module. */
    assert(!PyImport_ImportModule("lapack_lite"));
    assert(PyErr_ExceptionMatches(PyExc_ImportError)); PyErr_Clear();
    PyibCAPI_ClearModules(); assert(!PyErr_Occurred());
    puts("LAPACK static linkage and array API refusal passed"); return 0;
}
