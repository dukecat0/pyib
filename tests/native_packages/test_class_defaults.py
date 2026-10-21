"""Class namespace captures, default ordering, and standalone execution."""
import ast
import importlib.util
from pathlib import Path
import subprocess
import sys
import unittest

import test_dataclasses as dataclass_tests
from test_packages import PYIB, ROOT, temporary_directory


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class ClassDefaults(unittest.TestCase):
    maxDiff = None

    def environment(self):
        return dataclass_tests.Dataclasses.environment(self)

    def test_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/class_defaults.py")

    def test_imported_class_data_remains_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            library = folder / "settings.py"
            library.write_text('''def initialize():
 print("class initialized")
 return []
class Settings:
 values = initialize()
 def read(self, *, value=values): return value
''', encoding="utf-8")
            script = folder / "program.py"
            script.write_text('''from settings import Settings
Settings.values.append("value")
print(Settings.values, Settings().values, Settings().read() is Settings.values)
''', encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            self.assertNotIn(b"class initialized", built.stdout)
            library.unlink()
            script.unlink()
            actual = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                    capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr), (0, reference.stdout, reference.stderr))

    def test_runtime_namespace_scopes_remain_refused(self):
        bodies = [
            " value = locals()\n def get(self, *, value=1): return value\n",
            " value = [n for n in range(2)]\n def get(self, *, value=1): return value\n",
            " def previous(self): return 1\n def get(self, *, value=previous): return value\n",
            " value = (other := 3)\n def get(self, *, value=1): return value\n",
            " if True:\n  value = 1\n def get(self, *, value=1): return value\n",
            " __hash__ = decorate(None)\n def get(self, *, value=1): return value\n",
            " def previous(self): return 1\n previous: int\n def get(self, *, value=previous): return value\n",
        ]
        for body in bodies:
            with self.subTest(body=body), temporary_directory() as directory:
                script = Path(directory) / "unsupported.py"
                script.write_text("def decorate(f): return f\nclass C:\n" + body + "print(C().get())\n", encoding="utf-8")
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertIn(b"runtime class namespace", native.stderr)

    def test_captured_runtime_descriptors_are_refused(self):
        prefix = '''def function(self): return 1
def closure():
 def inner(self): return 1
 return inner
class Descriptor:
 def __get__(self, instance, owner): return 9
class Naming:
 def __set_name__(self, owner, name): pass
class Inherits(Descriptor): pass
'''
        for expression in ("function", "closure()", "Descriptor()", "Naming()", "Inherits()"):
            with self.subTest(expression=expression), temporary_directory() as directory:
                script = Path(directory) / "descriptor.py"
                script.write_text(prefix + "class C:\n value = " + expression +
                                  "\n def get(self, *, value=1): return value\nprint(C().get())\n", encoding="utf-8")
                env = self.environment()
                for mode in ("jit", "aot"):
                    binary = Path(directory) / "descriptor"
                    command = [str(PYIB), "--jit", str(script)] if mode == "jit" else [str(PYIB), str(script), str(binary)]
                    native = subprocess.run(command, env=env, capture_output=True, timeout=60)
                    if mode == "aot":
                        self.assertEqual(native.returncode, 0, native.stderr)
                        native = subprocess.run([str(binary)], env=env, capture_output=True, timeout=15)
                    self.assertNotEqual(native.returncode, 0)
                    self.assertIn(b"runtime descriptors", native.stderr)

    def test_installed_rich_console_default_recipe(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "console.py").read_text(encoding="utf-8")
        console = next(n for n in ast.parse(source).body if isinstance(n, ast.ClassDef) and n.name == "Console")
        initializer = next(n for n in console.body if isinstance(n, ast.FunctionDef) and n.name == "__init__")
        # Keep the installed signature/default expressions and class assignment;
        # isolate them from Console's remaining rendering/runtime dependencies.
        initializer.body = ast.parse("self.highlighter = highlighter\nself.color_system = color_system\nself.width = width").body
        console.body = [n for n in console.body if isinstance(n, (ast.Assign, ast.AnnAssign))] + [initializer]
        with temporary_directory() as directory:
            script = Path(directory) / "rich_defaults.py"
            script.write_text('''from __future__ import annotations
import os
class ReprHighlighter:
 pass
''' + ast.unparse(ast.fix_missing_locations(console)) + '''
a = Console()
b = Console(width=23, color_system=None)
print(a.highlighter is b.highlighter, a.color_system, a.width, b.color_system, b.width)
print(Console._environ is os.environ, a._environ is Console._environ)
''', encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)
