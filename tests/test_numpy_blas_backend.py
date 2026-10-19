"""Loader failures must be explicit, and incompatible CBLAS ABIs never called."""
from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from fuzz_numpy_arrays import build

PROGRAM = "arange 0 64 1 0\nreshape_nd 0 2 8 8\nmatmul 1 1 -1 -1 3\nvalues 2\n"


@unittest.skipUnless(sys.platform.startswith("linux") or sys.platform == "darwin", "POSIX OpenBLAS loader")
class BlasBackendTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        cls.folder = Path(cls.temp.name)
        cls.binary = build(cls.folder)

    @classmethod
    def tearDownClass(cls):
        cls.temp.cleanup()

    def run_backend(self, program=PROGRAM, **options):
        env = dict(os.environ)
        for key in ("PYIB_BLAS", "PYIB_BLAS_LIBRARY", "PYIB_BLAS_VERBOSE"):
            env.pop(key, None)
        env.update(options)
        return subprocess.run([str(self.binary)], input=program, env=env,
                              text=True, capture_output=True, timeout=30)

    def test_disabled_ignores_library_override(self):
        result = self.run_backend(PYIB_BLAS="0", PYIB_BLAS_LIBRARY="/not/an/openblas/library")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(result.stdout.startswith("values: "))

    def test_default_matches_disabled(self):
        before = self.run_backend(PYIB_BLAS="0")
        automatic = self.run_backend()
        self.assertEqual((automatic.returncode, automatic.stdout, automatic.stderr),
                         (before.returncode, before.stdout, before.stderr))

    def test_auto_defers_cold_load_for_small_product(self):
        result = self.run_backend(PYIB_BLAS="auto", PYIB_BLAS_LIBRARY="/not/an/openblas/library")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, self.run_backend(PYIB_BLAS="0").stdout)

    def test_auto_loads_large_product_then_reuses_for_small(self):
        library = os.environ.get("PYIB_BLAS_LIBRARY")
        if not library: self.skipTest("set PYIB_BLAS_LIBRARY to exercise an actual OpenBLAS")
        large = ("ones 65536\nreshape_nd 0 2 256 256\nmatmul 1 1 -1 -1 3\nvalues 2\n"
                 "ones 64\nreshape_nd 3 2 8 8\nmatmul 4 4 -1 -1 3\nvalues 5\n")
        options = dict(PYIB_BLAS="auto", PYIB_BLAS_LIBRARY=library, PYIB_BLAS_VERBOSE="1")
        result = self.run_backend(large, **options)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr.count("matmul BLAS:"), 1)
        self.assertEqual(result.stdout, self.run_backend(large, PYIB_BLAS="0").stdout)

    def test_auto_eventually_loads_for_repeated_small_products(self):
        setup = "ones 4096\nreshape_nd 0 2 64 64\n"
        options = dict(PYIB_BLAS="auto", PYIB_BLAS_LIBRARY="/not/an/openblas/library")
        before_threshold = self.run_backend(setup + "matmul 1 1 -1 -1 3\n" * 63, **options)
        self.assertEqual(before_threshold.returncode, 0, before_threshold.stderr)
        at_threshold = self.run_backend(setup + "matmul 1 1 -1 -1 3\n" * 64, **options)
        self.assertEqual(at_threshold.returncode, 1, at_threshold.stderr)
        self.assertIn("could not load LP64 OpenBLAS", at_threshold.stderr)

    def test_explicit_missing_library_is_named_error(self):
        result = self.run_backend(PYIB_BLAS="1", PYIB_BLAS_LIBRARY="/not/an/openblas/library")
        self.assertEqual(result.returncode, 1)
        self.assertIn("could not load LP64 OpenBLAS", result.stderr)

    def test_invalid_mode_is_named_error(self):
        result = self.run_backend(PYIB_BLAS="typo")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PYIB_BLAS must be", result.stderr)

    def test_incompatible_or_missing_symbols_are_never_called(self):
        for name, body in [
            ("ilp64", 'const char *openblas_get_config(void) {return "OpenBLAS USE64BITINT";}\nvoid cblas_dgemm(void) {abort();}'),
            ("no_config", 'void cblas_dgemm(void) {abort();}'),
            ("no_dgemm", 'const char *openblas_get_config(void) {return "OpenBLAS LP64";}'),
        ]:
            with self.subTest(name=name):
                source, library = self.folder / f"{name}.c", self.folder / f"{name}.so"
                source.write_text("#include <stdlib.h>\n" + body + "\n")
                subprocess.run([os.environ.get("CC", "cc"), "-shared", "-fPIC", str(source),
                                "-o", str(library)], check=True, capture_output=True)
                result = self.run_backend(PYIB_BLAS="1", PYIB_BLAS_LIBRARY=str(library))
                self.assertEqual(result.returncode, 1, result.stderr)
                self.assertIn("could not load LP64 OpenBLAS", result.stderr)

    def test_configured_openblas_matches_reference_kernel(self):
        library = os.environ.get("PYIB_BLAS_LIBRARY")
        before = self.run_backend(PYIB_BLAS="0")
        options = dict(PYIB_BLAS="1", PYIB_BLAS_VERBOSE="1")
        if library: options["PYIB_BLAS_LIBRARY"] = library
        accelerated = self.run_backend(**options)
        if not library and "could not load LP64 OpenBLAS" in accelerated.stderr:
            self.skipTest("no standalone LP64 OpenBLAS available")
        self.assertEqual(accelerated.returncode, 0, accelerated.stderr)
        self.assertIn("matmul BLAS:", accelerated.stderr)
        self.assertEqual(accelerated.stdout, before.stdout)

    def test_overflow_keeps_named_refusal(self):
        program = "fromlist 0 512 " + " ".join(["1e308"] * 512) + "\nones 512\nmatmul 0 1 -1 -1 3\n"
        options = {}
        library = os.environ.get("PYIB_BLAS_LIBRARY")
        if library: options.update(PYIB_BLAS="1", PYIB_BLAS_LIBRARY=library)
        result = self.run_backend(program, **options)
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("floating-point warnings from matmul", result.stderr)


if __name__ == "__main__":
    unittest.main()
