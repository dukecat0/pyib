"""Native method decorator evaluation, retained closures and binding."""
from pathlib import Path
import subprocess
import sys
import unittest

import test_dataclasses as dataclass_tests
from test_packages import PYIB, ROOT, temporary_directory


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class MethodDecorators(unittest.TestCase):
    maxDiff = None

    def environment(self):
        return dataclass_tests.Dataclasses.environment(self)

    def test_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/method_decorators.py")

    def test_imported_decorators_remain_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            library = folder / "decorators.py"
            library.write_text('''def decorate(method):
 print("decorator applied")
 captured = ["retained"]
 def wrapped(self, value):
  captured.append(value)
  return method(self, captured)
 return wrapped
class C:
 @decorate
 def method(self, values): return values
''', encoding="utf-8")
            script = folder / "program.py"
            script.write_text("from decorators import C\nprint(C().method(3))\nprint(C().method(4))\n", encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            self.assertNotIn(b"decorator applied", built.stdout)
            library.unlink()
            script.unlink()
            actual = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                    capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr), (0, reference.stdout, reference.stderr))

    def test_unsupported_descriptor_layouts_are_named(self):
        bodies = [
            " @decorate\n def __init__(self): pass\n",
            " @property\n @decorate\n def value(self): return 1\n",
            " @decorate\n @staticmethod\n def value(): return 1\n",
            " @decorate\n def value(self): return 1\n def value(self): return 2\n",
            " @decorate\n def __private(self): return 1\n",
            " @decorate\n async def value(self): return 1\n",
        ]
        for body in bodies:
            with self.subTest(body=body), temporary_directory() as directory:
                script = Path(directory) / "unsupported.py"
                script.write_text("def decorate(method): return method\nclass C:\n" + body + "C()\n", encoding="utf-8")
                actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(actual.returncode, 0)
                self.assertIn(b"method decorators", actual.stderr)

    def test_non_function_results_are_explicitly_refused(self):
        with temporary_directory() as directory:
            script = Path(directory) / "result.py"
            script.write_text("def decorate(method): return 1\nclass C:\n @decorate\n def value(self): return 1\nC()\n", encoding="utf-8")
            native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
            self.assertNotEqual(native.returncode, 0)
            self.assertIn(b"method decorators must return", native.stderr)
