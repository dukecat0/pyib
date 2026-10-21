"""Differential coverage of native built-in class values and dispatch."""
import os
import importlib.util
from pathlib import Path
import subprocess
import sys
import unittest

from test_packages import PYIB, ROOT, temporary_directory
import test_dataclasses as dataclass_tests


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class BuiltinTypeValues(unittest.TestCase):
    def environment(self):
        return dataclass_tests.Dataclasses.environment(self)

    def test_tuple_values_and_factories_in_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/tuple_type_values.py")

    def test_generator_error_paths_in_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/generator_errors.py")

    def test_empty_tuple_identity_across_modules_and_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            library = folder / "tuple_library.py"
            library.write_text("EMPTY = ()\ndef make(): return tuple()\n", encoding="utf-8")
            script = folder / "program.py"
            script.write_text("from tuple_library import EMPTY, make\nLOCAL = ()\nprint(EMPTY is LOCAL, make() is LOCAL, EMPTY is make())\n",
                              encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(),
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            script.unlink()
            library.unlink()
            actual = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent",
                                    PYIB_PYTHON="/nonexistent"), capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))

    def test_source_only_tuple_values(self):
        source = '''EMPTY = ()
factory = tuple
def convert(value, cls=tuple): return cls(value)
original = (1, 2)
print(factory.__name__, factory.__module__, factory() is EMPTY)
print(convert(original) is original, convert([3, 4]))
print(isinstance(original, factory), original.__class__ is factory)
print(convert((x + 1 for x in range(3))))
'''
        with temporary_directory() as directory:
            script = Path(directory) / "source_tuple.py"
            script.write_text(source, encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            env = dict(self.environment(), PYIB_FRONTEND="source-only", PYIB_PYTHON="/nonexistent")
            binary = Path(directory) / "source-tuple"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            for command in ([str(binary)], [str(PYIB), "--jit", str(script)]):
                with self.subTest(command=command):
                    actual = subprocess.run(command, env=env, capture_output=True, timeout=60)
                    self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                     (expected.returncode, expected.stdout, expected.stderr))

    def test_native_enum_inheritance(self):
        source = '''from enum import Enum, IntEnum, IntFlag, StrEnum
class Plain(Enum):
    A = 1
class Integer(IntEnum):
    A = 1
class Bits(IntFlag):
    A = 1
class Text(StrEnum):
    A = "one"
for value in [Plain.A, Integer.A, Bits.A, Text.A]:
    print(isinstance(value, int), isinstance(value, str), isinstance(value, bool),
          isinstance(value, Plain), isinstance(value, Integer), isinstance(value, Text))
'''
        with temporary_directory() as directory:
            script = Path(directory) / "enum_types.py"
            script.write_text(source, encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                    capture_output=True, timeout=60)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))

    def test_builtin_subclass_is_explicitly_refused(self):
        with temporary_directory() as directory:
            script = Path(directory) / "builtin_subclass.py"
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
            for base in ("int", "tuple"):
                with self.subTest(base=base):
                    script.write_text("class Derived(" + base + "):\n pass\nprint(Derived())\n", encoding="utf-8")
                    actual = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                            capture_output=True, timeout=60)
                    self.assertNotEqual(actual.returncode, 0)
                    self.assertIn(b"inheritance from native built-in type", actual.stderr)

    def test_string_constructor_preserves_identity(self):
        source = '''def empty(factory):
    return factory()
def convert(factory, value):
    return factory(value)
blank = ""
text = "value" + str(2)
print(empty(str) is blank, convert(str, text) is text)
print(text.__class__("class callback"), (3).__class__("4"))
'''
        with temporary_directory() as directory:
            script = Path(directory) / "string_identity.py"
            script.write_text(source, encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                    capture_output=True, timeout=60)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))

    def test_unsupported_string_conversion_is_explicit(self):
        source = '''def convert(value, factory=str):
    return factory(value)
print(convert(str))
print(convert(convert))
'''
        with temporary_directory() as directory:
            script = Path(directory) / "unsupported_string.py"
            script.write_text(source, encoding="utf-8")
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
            binary = Path(directory) / "unsupported-string"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            actual = subprocess.run([str(binary)], capture_output=True, timeout=15)
            self.assertEqual(actual.returncode, 1)
            self.assertEqual(actual.stdout, b"<class 'str'>\n")
            self.assertIn(b"str() of this native value is not supported", actual.stderr)

    @unittest.skipUnless(importlib.util.find_spec("numpy"), "requires NumPy reference")
    def test_numpy_scalar_inheritance(self):
        source = '''import numpy as np
for value in [np.float64(3), np.int64(2), np.bool_(True), np.array(3.0), np.float16(2)]:
    print(isinstance(value, float), isinstance(value, int), isinstance(value, bool))
'''
        with temporary_directory() as directory:
            script = Path(directory) / "numpy_types.py"
            script.write_text(source, encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
            binary = Path(directory) / "numpy-types"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            actual = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent",
                                    PYIB_PYTHON="/nonexistent"), capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))
            if not os.environ.get("PYIB_SANITIZE"):
                actual = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                        capture_output=True, timeout=60)
                self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                 (expected.returncode, expected.stdout, built.stderr + expected.stderr))

    def test_values_match_python_in_native_modes(self):
        script = ROOT / "tests/cases/builtin_type_values.py"
        expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
        self.assertEqual(expected.returncode, 0, expected.stderr)
        with temporary_directory() as directory:
            for optimize in (True, False):
                for linkage in ("archive", "bitcode"):
                    with self.subTest(optimize=optimize, linkage=linkage):
                        env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode",
                                   PYIB_PYTHON=sys.executable, PYIB_GC_STRESS="1")
                        for name in ("PYIB_NO_OPT", "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE"):
                            env.pop(name, None)
                        if not optimize:
                            env["PYIB_NO_OPT"] = "1"
                        if linkage == "archive":
                            env["PYIB_NO_BITCODE"] = "1"
                        else:
                            env["PYIB_JIT_BITCODE"] = "1"
                        binary = Path(directory) / ("types-" + linkage + str(optimize))
                        built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                               capture_output=True, timeout=60)
                        self.assertEqual(built.returncode, 0, built.stderr)
                        actual = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent",
                                                PYIB_PYTHON="/nonexistent"), capture_output=True, timeout=15)
                        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                         (expected.returncode, expected.stdout, expected.stderr))
                        if not os.environ.get("PYIB_SANITIZE"):
                            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                                    capture_output=True, timeout=60)
                            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                             (expected.returncode, expected.stdout, built.stderr + expected.stderr))


if __name__ == "__main__":
    unittest.main()
