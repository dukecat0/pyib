"""Differential native keyword-only binding and definition-time defaults."""
import os
from pathlib import Path
import subprocess
import sys
import unittest

from test_packages import PYIB, ROOT, temporary_directory


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class KeywordDefaults(unittest.TestCase):
    maxDiff = None

    def test_native_modes(self):
        script = ROOT / "tests/cases/keyword_defaults.py"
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
                        binary = Path(directory) / ("keywords-" + linkage + str(optimize))
                        built = subprocess.run([str(PYIB), str(script), str(binary)], env=env, capture_output=True, timeout=60)
                        self.assertEqual(built.returncode, 0, built.stderr)
                        actual = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                                capture_output=True, timeout=15)
                        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                         (expected.returncode, expected.stdout, expected.stderr))
                        if not os.environ.get("PYIB_SANITIZE"):
                            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=env, capture_output=True, timeout=60)
                            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                             (expected.returncode, expected.stdout, built.stderr + expected.stderr))

    def test_invalid_bindings_raise_type_error(self):
        # Compiled, then raised when the call runs: CPython's TypeError and
        # message, as the last line of what CPython prints.
        for source in [
            "def f(*, x=1): return x\nprint(f(2))\n",
            "def f(*, x): return x\nprint(f())\n",
            "def f(x, /, *, y=1): return x+y\nprint(f(x=2))\n",
            "def f(x, *, y=1): return x+y\nprint(f(1, x=2))\n",
        ]:
            with self.subTest(source=source), temporary_directory() as directory:
                script = Path(directory) / "invalid.py"
                script.write_text(source, encoding="utf-8")
                reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
                self.assertNotEqual(reference.returncode, 0)
                env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
                binary = Path(directory) / "invalid"
                built = subprocess.run([str(PYIB), str(script), str(binary)], env=env, capture_output=True, timeout=120)
                self.assertEqual(built.returncode, 0, built.stderr)
                native = subprocess.run([str(binary)], env=env, capture_output=True, timeout=15)
                self.assertEqual(native.returncode, 1, native.stderr)
                self.assertEqual(native.stdout, reference.stdout)
                self.assertEqual(native.stderr.splitlines()[-1:], reference.stderr.splitlines()[-1:])

    def test_unsupported_default_scopes_are_refused(self):
        sources = [
            "def outer(value):\n def inner(*, x=value): return x\n return inner\nprint(outer(1)())\n",
            "for value in range(2):\n def f(*, x=value): return x\nprint(f())\n",
            "class C:\n def method(self, *, value=1): return value\n class D:\n  def method(self, *, value=1): return value\nprint(C.D().method())\n",
        ]
        for source in sources:
            with self.subTest(source=source), temporary_directory() as directory:
                script = Path(directory) / "unsupported.py"
                script.write_text(source, encoding="utf-8")
                env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=env, capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertTrue(
                    b"not supported" in native.stderr or b"is not a method" in native.stderr,
                    native.stderr,
                )

    def test_imported_defaults_run_once_and_remain_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            library = folder / "defaults_library.py"
            library.write_text('''def evaluate(label):
 print(label)
 return []
def function(*, values=evaluate("function")):
 return values
class C:
 def method(self, *, values=evaluate("method")):
  return values
''', encoding="utf-8")
            script = folder / "program.py"
            script.write_text('''from defaults_library import function, C
a = function()
b = C().method()
a.append(1)
b.append(2)
print(function() is a, C().method() is b, a, b)
''', encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable, PYIB_GC_STRESS="1")
            binary = folder / "default-program"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env, capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            self.assertNotIn(b"function", built.stdout.splitlines())
            self.assertNotIn(b"method", built.stdout.splitlines())
            library.unlink()
            script.unlink()
            native = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                    capture_output=True, timeout=15)
            self.assertEqual((native.returncode, native.stdout, native.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))


if __name__ == "__main__":
    unittest.main()
