#!/usr/bin/env python3
"""Check optional CBLAS loading/ABI and allocation debt without a BLAS install."""
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile
import unittest

# This file is also invoked directly, from outside the repository.
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, numpy_runtime_sources, runtime_include_flags

ROOT = Path(__file__).resolve().parents[2]
PROBE = r'''
#include "numpy_blas.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stdbool.h>
void pyib_array_trap(const char *message) { fprintf(stderr, "%s\n", message); exit(2); }
int main(int argc, char **argv) {
    static double a[65536], b[65536], out[65536];
    for (int i = 0; i < 65536; i++) { a[i] = (i % 7 - 3) / 4.0; b[i] = (i % 13 - 6) / 8.0; }
    int64_t rows = 32, columns = 33, k = 34;
    if (argc > 1 && !strcmp(argv[1], "dot")) { rows = columns = 1; k = 32768; }
    /* Dot uses separate larger buffers to exercise the long-vector threshold. */
    if (k == 32768) {
        double *x = calloc(k, sizeof(double)), *y = calloc(k, sizeof(double));
        for (int i = 0; i < k; i++) { x[i] = i % 5 / 4.0; y[i] = i % 7 / 8.0; }
        int used = pyib_numpy_blas_matmul(out, x, y, 1, 1, k, false);
        double expected = 0;
        for (int i = 0; i < k; i++) expected += x[i] * y[i];
        if (used && out[0] != expected) return 3;
        free(x); free(y); printf("%d\n", used); return 0;
    }
    if (argc > 1 && !strcmp(argv[1], "nonfinite")) a[0] = INFINITY;
    if (argc > 1 && !strcmp(argv[1], "overflow")) a[0] = b[0] = 1e300;
    if (argc > 1 && !strcmp(argv[1], "small")) rows = columns = k = 2;
    if (argc > 1 && !strcmp(argv[1], "wide")) rows = INT64_C(2147483648);
    /* Matrix-vector shapes, sized past the work threshold within the buffers. */
    if (argc > 1 && !strcmp(argv[1], "matvec")) { rows = 256; columns = 1; k = 256; }
    if (argc > 1 && !strcmp(argv[1], "vecmat")) { rows = 1; columns = 256; k = 256; }
    if (argc > 1 && !strcmp(argv[1], "vecmat_t")) { rows = 1; columns = 256; k = 256; }
    /* `transposed` passes b as the (columns, k) matrix whose transpose is used. */
    bool transposed = argc > 1 && (!strcmp(argv[1], "transposed") || !strcmp(argv[1], "vecmat_t"));
    int used = pyib_numpy_blas_matmul(out, a, b, rows, columns, k, transposed);
    if (used) for (int i = 0; i < rows; i++) for (int j = 0; j < columns; j++) {
        double expected = 0;
        for (int t = 0; t < k; t++)
            expected += a[i*k+t] * (transposed ? b[j*k+t] : b[t*columns+j]);
        if (out[i*columns+j] != expected) return 3;
    }
    printf("%d\n", used);
}
'''
MOCK = r'''
#include <assert.h>
#include <stdio.h>
void cblas_dgemm(int layout, int ta, int tb, int m, int n, int k,
                 double alpha, const double *a, int lda, const double *b,
                 int ldb, double beta, double *c, int ldc) {
    /* Lets a test tell "BLAS ran and was rejected" from "BLAS never ran". */
    fputs("mock dgemm\n", stderr);
    assert(layout == 101 && ta == 111 && (tb == 111 || tb == 112));
    assert(lda == k && ldb == (tb == 111 ? n : k) && ldc == n && alpha == 1 && beta == 0);
    for (int i = 0; i < m; i++) for (int j = 0; j < n; j++) {
        double total = 0;
        for (int t = 0; t < k; t++) total += a[i*lda+t] * (tb == 111 ? b[t*ldb+j] : b[j*ldb+t]);
        c[i*ldc+j] = total;
    }
}
/* y = op(A) x for a row-major (m, n) A: NoTrans gives m outputs, Trans n. */
void cblas_dgemv(int layout, int trans, int m, int n, double alpha, const double *a,
                 int lda, const double *x, int sx, double beta, double *y, int sy) {
    assert(layout == 101 && (trans == 111 || trans == 112));
    assert(lda == n && sx == 1 && sy == 1 && alpha == 1 && beta == 0);
    int outputs = trans == 111 ? m : n, terms = trans == 111 ? n : m;
    for (int i = 0; i < outputs; i++) {
        double total = 0;
        for (int t = 0; t < terms; t++) total += (trans == 111 ? a[i*lda+t] : a[t*lda+i]) * x[t];
        y[i] = total;
    }
}
double cblas_ddot(int n, const double *a, int sa, const double *b, int sb) {
    assert(sa == 1 && sb == 1);
    double total = 0;
    for (int i = 0; i < n; i++) total += a[i*sa] * b[i*sb];
    return total;
}
'''
DEBT = r'''
#include "arrays.h"
#include <assert.h>
#include <limits.h>
int32_t pyib_gc_allocated;
int main(void) {
    double a = pyib_array_ones(131072);
    assert(pyib_gc_allocated == 257);
    pyib_array_release(a);
    a = pyib_array_ones(131072);
    assert(pyib_gc_allocated == 514);
    double view = pyib_array_slice(a, 0, 131072, 2);
    assert(pyib_gc_allocated == 515);
    pyib_array_release(view);
    pyib_array_release(a);
    /* Debt saturates at the ceiling every writer shares (`gc_debt.h`). */
    pyib_gc_allocated = INT_MAX - 2;
    a = pyib_array_ones(131072);
    assert(pyib_gc_allocated == INT_MAX);
    pyib_array_release(a);
    pyib_array_free_all();
}
'''


@unittest.skipUnless(sys.platform == "darwin" or sys.platform.startswith("linux"), "POSIX backend")
class BackendTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.tmp.cleanup)
        cls.directory = Path(cls.tmp.name)
        cls.env = {k: v for k, v in os.environ.items()
                   if k not in ("PYIB_NUMPY_BACKEND", "PYIB_BLAS_LIBRARY")}
        cls.probe = cls.compile("probe", PROBE, [ROOT / "runtime/numpy/numpy_blas.c"])
        cls.debt = cls.compile("debt", DEBT, numpy_runtime_sources(ROOT))
        cls.mock = cls.compile("mock", MOCK, shared=True)
        cls.ilp64 = cls.compile("ilp64", MOCK + '\nconst char *openblas_get_config(void) { return "OpenBLAS USE64BITINT"; }', shared=True)
        # Identifies as LP64 OpenBLAS, so its output is checked instead of its inputs scanned.
        cls.openblas = cls.compile("openblas", MOCK + '\nconst char *openblas_get_config(void) { return "OpenBLAS mock"; }', shared=True)
        cls.missing = cls.compile("missing", "void unrelated(void) {}", shared=True)

    @classmethod
    def compile(cls, name, source, sources=(), shared=False):
        path = cls.directory / (name + ".c")
        path.write_text(source)
        output = cls.directory / (name + (".so" if shared else ""))
        args = [*compiler_command(default="cc"), "-std=c11", "-O2", "-Wall", "-Wextra", "-Werror",
                *shlex.split(os.environ.get("CFLAGS", "")), *runtime_include_flags(ROOT), str(path)]
        args += [str(item) for item in sources]
        if shared:
            args += ["-dynamiclib"] if sys.platform == "darwin" else ["-shared", "-fPIC"]
        args += ["-lm", *(["-ldl"] if sys.platform.startswith("linux") else []), "-o", str(output)]
        result = subprocess.run(args, capture_output=True, text=True)
        if result.returncode:
            raise RuntimeError(result.stderr)
        return output

    def probe_result(self, argument="finite", library=None, **settings):
        env = dict(self.env, PYIB_BLAS_LIBRARY=str(library or self.mock), **settings)
        return subprocess.run([str(self.probe), argument], env=env, capture_output=True, text=True, timeout=30)

    def test_matrix_and_dot_abi(self):
        for library in (self.mock, self.openblas):
            for argument in ("finite", "dot", "transposed", "matvec", "vecmat", "vecmat_t"):
                result = self.probe_result(argument, library)
                self.assertEqual((result.returncode, result.stdout), (0, "1\n"), result.stderr)

    def test_native_and_small_products(self):
        for library in (self.mock, self.openblas):
            for argument, settings in [("finite", {"PYIB_NUMPY_BACKEND": "native"}),
                                       ("small", {}), ("wide", {}), ("nonfinite", {}), ("overflow", {})]:
                result = self.probe_result(argument, library, **settings)
                self.assertEqual((result.returncode, result.stdout), (0, "0\n"), result.stderr)

    def test_nonfinite_guard_by_library(self):
        """An unverified library never sees non-finite or overflowing inputs:
        they are scanned for first. OpenBLAS runs, and its non-finite output
        sends the product back to the native kernel."""
        for argument in ("nonfinite", "overflow"):
            scanned = self.probe_result(argument, self.mock)
            self.assertNotIn("mock dgemm", scanned.stderr)
            checked = self.probe_result(argument, self.openblas)
            self.assertIn("mock dgemm", checked.stderr)
            self.assertEqual(checked.stdout, "0\n")

    def test_invalid_configuration(self):
        for library in (self.missing, self.ilp64, self.directory / "absent.so"):
            result = subprocess.run([str(self.probe)], env=dict(self.env, PYIB_BLAS_LIBRARY=str(library)), capture_output=True, text=True)
            self.assertEqual(result.returncode, 2)
            self.assertIn("LP64 cblas_dgemm", result.stderr)
        result = self.probe_result(PYIB_NUMPY_BACKEND="typo")
        self.assertEqual(result.returncode, 2)
        self.assertIn("auto or native", result.stderr)

    def test_array_allocation_debt(self):
        subprocess.run([str(self.debt)], check=True, capture_output=True)


if __name__ == "__main__":
    unittest.main()
