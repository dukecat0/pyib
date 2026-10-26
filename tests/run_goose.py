#!/usr/bin/env python3
"""Test the Goose-written LLVM executor against the Rust executor and CPython."""
from __future__ import annotations
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent
PYIB = ROOT / "target/release/pyib"

class GooseExecutorTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not os.environ.get("PYIB_GOOSE_EXECUTOR"):
            raise RuntimeError("Build tools/setup_goose_jit.sh and source its activate.sh")
        cls.env = {**os.environ, "PYIB_JIT_EXECUTOR": "rust"}
        for key in ("PYIB_TIMINGS", "PYIB_JIT_OBJECT_CACHE", "PYIB_JIT_EXEC_TIMINGS", "PYIB_EXECUTOR_TIMINGS", "PYIB_JIT_BITCODE", "PYIB_NO_BITCODE"):
            cls.env.pop(key, None)

    def execute(self, path, mode="goose", args=(), overrides=None):
        return subprocess.run([str(PYIB), "--jit=goose" if mode == "goose" else "--jit", str(path), *args],
                              env={**self.env, **(overrides or {})}, capture_output=True, timeout=90)

    def parity(self, source, args=(), overrides=None):
        with tempfile.TemporaryDirectory(prefix="pyib-goose-executor-") as directory:
            path = Path(directory) / "input.py"
            path.write_text(source, encoding="utf-8")
            expected = subprocess.run([sys.executable, str(path), *args], capture_output=True, timeout=30)
            actual = self.execute(path, args=args, overrides=overrides)
        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                         (expected.returncode, expected.stdout, expected.stderr))

    def test_functions_floats_containers_and_classes(self):
        self.parity('''
class Box:
    def __init__(self, value):
        self.value = value
def twice(x):
    return x * 2
values = [twice(i) for i in range(5)]
print(values, Box(42).value, 1.5 + 2.5)
''')

    def test_arguments_and_exit_status(self):
        self.parity('import sys\nprint(sys.argv[1:])\nexit(7)\n', ("a b", "台北"))

    def test_catchable_exceptions(self):
        self.parity('''
def divide(x):
    try:
        return 10 // x
    except ZeroDivisionError:
        return 42
print(divide(2), divide(0))
''')

    def test_both_frontends_and_runtime_linkages(self):
        for frontend in ("source-only", "bytecode"):
            for bitcode in (False, True):
                with self.subTest(frontend=frontend, bitcode=bitcode):
                    self.parity("def add(a, b):\n    return a + b\nprint(add(40, 2))\n", overrides={
                        "PYIB_FRONTEND": frontend,
                        "PYIB_JIT_BITCODE" if bitcode else "PYIB_NO_BITCODE": "1"})

    def test_existing_runtime_fixtures_match_rust(self):
        # The executor must preserve existing compiler behavior. The separate
        # CPython JIT suite continues to expose the known dictionary defect.
        fixtures = ("container_equality.py", "nested_functions.py", "generators.py",
                    "exceptions_control.py", "collector_roots.py", "strings_utf8.py",
                    "sort_simd_numeric.py", "numpy_arrays.py", "dict_updates_objects.py")
        for name in fixtures:
            path = ROOT / "tests/cases" / name
            for bitcode in (False, True):
                with self.subTest(name=name, bitcode=bitcode):
                    env = {"PYIB_JIT_BITCODE" if bitcode else "PYIB_NO_BITCODE": "1", "PYIB_GC_STRESS": "1",
                           "PYIB_FRONTEND": "bytecode"}
                    expected = self.execute(path, "rust", overrides=env)
                    self.assertEqual(expected.returncode, 0, expected.stderr)
                    actual = self.execute(path, overrides=env)
                    self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                     (expected.returncode, expected.stdout, expected.stderr))

    def test_frontend_refusal_matches_rust(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "input.py"
            path.write_text("def broken(\n")
            env = {"PYIB_FRONTEND": "source-only"}
            expected = self.execute(path, "rust", overrides=env)
            actual = self.execute(path, overrides=env)
            self.assertNotEqual(expected.returncode, 0)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))

    def test_no_goose_compiler_or_clang_needed_at_execution(self):
        self.parity("print(40 + 2)\n", overrides={"PYIB_FRONTEND": "source-only",
                    "PYIB_GOOSE": "/no/such/goose", "PYIB_CLANG": "/no/such/clang", "PYIB_PYTHON": "/no/such/python"})

    def test_missing_library_does_not_fall_back(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "input.py"
            path.write_text('print("must not run")\n')
            result = self.execute(path, overrides={"PYIB_GOOSE_EXECUTOR": "/no/such/executor.so"})
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, b"")
        self.assertIn(b"cannot load Goose executor", result.stderr)

    def test_llvm_identity_checked_before_initialization(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "input.py"
            path.write_text('print("must not run")\n')
            bridge = Path(directory) / "wrong_llvm.c"
            bridge.write_text("#include <stdint.h>\n"
                              "int32_t pyib_goose_bridge_abi(void) { return 2; }\n"
                              "uint64_t pyib_goose_bridge_llvm_identity(void) { return 0; }\n")
            library = Path(directory) / "wrong_llvm.so"
            subprocess.run([os.environ.get("PYIB_GOOSE_CC", "clang"), "-shared", "-fPIC",
                            str(bridge), "-o", str(library)], check=True, capture_output=True, timeout=30)
            result = self.execute(path, overrides={"PYIB_GOOSE_EXECUTOR": str(library)})
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, b"")
        self.assertIn(b"ABI/LLVM identity mismatch", result.stderr)

    def test_opt_in_object_cache_preserves_results(self):
        for backend in ("rust", "goose"):
            for bitcode in (False, True):
                with self.subTest(backend=backend, bitcode=bitcode), tempfile.TemporaryDirectory() as directory:
                    path = Path(directory) / "input.py"
                    path.write_text("values = [1, 2, 3]\nprint(sum(values))\n")
                    result = self.execute(path, backend, overrides={"PYIB_JIT_OBJECT_CACHE": "1",
                        "PYIB_JIT_BITCODE" if bitcode else "PYIB_NO_BITCODE": "1"})
                    self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"6\n", b""))

    def test_execution_and_executor_timings_are_opt_in(self):
        for backend in ("rust", "goose"):
            with self.subTest(backend=backend), tempfile.TemporaryDirectory() as directory:
                path = Path(directory) / "input.py"
                path.write_text("print(42)\n")
                result = self.execute(path, backend, overrides={"PYIB_JIT_EXEC_TIMINGS": "1", "PYIB_EXECUTOR_TIMINGS": "1"})
                self.assertEqual((result.returncode, result.stdout), (0, b"42\n"))
                self.assertRegex(result.stderr, rb"^_PYIB_JIT_EXEC_NS_ [1-9][0-9]*\n_PYIB_EXECUTOR_NS_ [1-9][0-9]*\n$")

    def test_env_selection_and_explicit_selection(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "input.py"
            path.write_text("print(42)\n")
            result = self.execute(path, "rust", overrides={"PYIB_JIT_EXECUTOR": "goose"})
            self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"42\n", b""))
            result = self.execute(path, "rust", overrides={"PYIB_JIT_EXECUTOR": "invalid"})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b"must be rust or goose", result.stderr)
            result = self.execute(path, overrides={"PYIB_JIT_EXECUTOR": "invalid"})
            self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"42\n", b""))
            result = subprocess.run([str(PYIB), "--jit=rust", str(path)], capture_output=True,
                                    env={**self.env, "PYIB_JIT_EXECUTOR": "goose",
                                         "PYIB_GOOSE_EXECUTOR": "/no/such/executor.so"}, timeout=90)
            self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"42\n", b""))
            result = self.execute(path, "rust", overrides={"PYIB_GOOSE_EXECUTOR": "/no/such/executor.so"})
            self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"42\n", b""))

    def test_unknown_executor_is_reported_before_reading_script(self):
        result = subprocess.run([str(PYIB), "--jit=unknown", "/no/such/script.py"],
                                env=self.env, capture_output=True, timeout=30)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"--jit executor must be rust or goose", result.stderr)

if __name__ == "__main__":
    unittest.main()
