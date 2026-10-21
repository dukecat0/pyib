"""Native local subclasses: zero-argument construction and real per-thread storage."""
import ast
import importlib.util
from pathlib import Path
import shutil
import subprocess
import sys
import unittest

import test_dataclasses as dataclass_tests
from test_packages import PYIB, ROOT, temporary_directory


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class ThreadLocal(unittest.TestCase):
    maxDiff = None

    def environment(self):
        return dataclass_tests.Dataclasses.environment(self)

    def test_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/thread_local.py")

    def test_source_package_remains_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            package = folder / "states"
            package.mkdir()
            (package / "__init__.py").write_text("from .model import State\n", encoding="utf-8")
            (package / "model.py").write_text('''from threading import local
from dataclasses import dataclass, field
@dataclass
class State(local):
 values: list = field(default_factory=list)
''', encoding="utf-8")
            script = folder / "program.py"
            script.write_text("from states import State\na=State()\nb=State()\na.values.append(7)\nprint(a,b)\n", encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            script.unlink()
            shutil.rmtree(package)
            actual = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                    capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr), (0, reference.stdout, reference.stderr))

    def test_unsupported_constructors_and_layouts(self):
        programs = [
            "class C(local): pass\nC(1)\n",
            "class C(local): pass\nC(value=1)\n",
            "class C(local):\n def __init__(self,value): self.value=value\nC()\n",
            "class C(local):\n __slots__=('value',)\nC()\n",
            "class C(local):\n def __getattribute__(self,name): return 1\nC()\n",
            "class Plain: pass\nclass C(local, Plain): pass\nC()\n",
            "local()\n",
            "import threading\nthreading.Thread()\n",
        ]
        for source in programs:
            with self.subTest(source=source), temporary_directory() as directory:
                script = Path(directory) / "unsupported.py"
                script.write_text("from threading import local\n" + source, encoding="utf-8")
                actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(actual.returncode, 0, actual.stdout)
                self.assertTrue(b"thread-local" in actual.stderr or b"threading" in actual.stderr or b"__init__" in actual.stderr, actual.stderr)

    def test_installed_rich_local_field_recipe(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "console.py").read_text(encoding="utf-8")
        tree = ast.parse(source)
        recipe = next(n for n in tree.body if isinstance(n, ast.ClassDef) and n.name == "ConsoleThreadLocals")
        # Use the installed class unchanged, independently of ThemeStack's
        # remaining dependencies. Python annotations do not constrain values.
        with temporary_directory() as directory:
            script = Path(directory) / "rich_locals.py"
            script.write_text("from __future__ import annotations\nimport threading\nfrom dataclasses import dataclass, field\n" +
                              ast.unparse(recipe) + '''
a = ConsoleThreadLocals(theme_stack="first")
b = ConsoleThreadLocals("second")
a.buffer.append("segment")
print(a, b, a.buffer is b.buffer, a.buffer_index)
class Bad(threading.local):
 def __init__(self): return 1
try:
 Bad()
except TypeError:
 print("invalid initializer return")
''', encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr), (0, reference.stdout, reference.stderr))
