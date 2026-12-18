"""Proven overload declarations retain defaults and singleton dummy bindings."""
import ast
import importlib.util
from pathlib import Path
import subprocess
import sys
import unittest

import test_dataclasses as dataclass_tests
from test_packages import PYIB, ROOT, temporary_directory

spec = importlib.util.spec_from_file_location("python_overloads", ROOT / "src/python_bridge/python_overloads.py")
overloads = importlib.util.module_from_spec(spec)
spec.loader.exec_module(overloads)


class Recognition(unittest.TestCase):
    def test_shadowed_or_unproven_aliases_are_unchanged(self):
        sources = [
            "def overload(f): return f\n@overload\ndef f(): pass\ndef f(): pass\n",
            "from typing import overload\noverload = custom\n@overload\ndef f(): pass\ndef f(): pass\n",
            "from typing import overload\ndef other(overload): pass\n@overload\ndef f(): pass\ndef f(): pass\n",
            "from typing import overload\nfrom custom import *\n@overload\ndef f(): pass\ndef f(): pass\n",
            "import typing as t\nt.overload = custom\n@t.overload\ndef f(): pass\ndef f(): pass\n",
            "@overload\ndef f(): pass\ndef f(): pass\nfrom typing import overload\n",
            "from typing import overload\nclass C:\n overload = custom\n @overload\n def f(self): pass\n def f(self): pass\n",
        ]
        for source in sources:
            with self.subTest(source=source):
                tree = ast.parse(source)
                expected = ast.dump(tree)
                lowered, used = overloads.lower_overloads(tree)
                self.assertFalse(used)
                self.assertEqual(ast.dump(lowered), expected)

    def test_nonstandard_typing_source_is_not_recognized(self):
        source = "from typing import overload\n@overload\ndef f(): pass\ndef f(): pass\n"
        for resolution in (("/custom/typing.py", False), (None, True)):
            tree = ast.parse(source)
            expected = ast.dump(tree)
            lowered, used = overloads.lower_overloads(tree, lambda _: resolution)
            self.assertFalse(used)
            self.assertEqual(ast.dump(lowered), expected)

    def test_async_stubs_keep_the_async_implementation(self):
        source = "from typing import overload\n@overload\nasync def f(x: int): ...\nasync def f(x): return x\n"
        tree, used = overloads.lower_overloads(ast.parse(source))
        self.assertTrue(used)
        self.assertIsInstance(tree.body[-1], ast.AsyncFunctionDef)
        helpers = [n for n in tree.body if getattr(n, "_pyib_overload_stub", False)]
        self.assertEqual(len(helpers), 1)
        self.assertIsInstance(helpers[0], ast.FunctionDef)


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class NativeOverloads(unittest.TestCase):
    maxDiff = None

    def environment(self):
        return dataclass_tests.Dataclasses.environment(self)

    def test_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/overloads.py")

    def test_cross_module_dummy_identity_and_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            source = '''from typing import overload
@overload
def saved(value: int): ...
def saved(value=saved): return value
'''
            for name in ("left", "right"):
                (folder / (name + ".py")).write_text(source, encoding="utf-8")
            script = folder / "program.py"
            script.write_text("from left import saved as a\nfrom right import saved as b\nprint(a() is b())\n", encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            for name in ("left.py", "right.py", "program.py"):
                (folder / name).unlink()
            native = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                    capture_output=True, timeout=15)
            self.assertEqual((native.returncode, native.stdout, native.stderr), (0, reference.stdout, reference.stderr))

    def test_unsupported_groups_are_explicit(self):
        sources = [
            "@overload\ndef f(value): ...\n",
            "@overload\ndef f(value): ...\nprint(1)\ndef f(value): return value\n",
            "@decorate\n@overload\ndef f(value): ...\ndef f(value): return value\n",
            "def outer():\n @overload\n def f(value): ...\n def f(value): return value\n return f\n",
            "for n in range(1):\n @overload\n def f(value): ...\n def f(value): return value\n",
            "class C:\n class D:\n  @overload\n  def f(self): ...\n  def f(self): return 1\n",
            "@staticmethod\n@overload\ndef f(value): ...\ndef f(value): return value\n",
            "class C:\n @staticmethod\n @overload\n def f(value): ...\n def f(value=f): return value\n",
            "class C:\n @classmethod\n @overload\n def f(cls): ...\n @overload\n def f(cls, value=f): ...\n def f(cls): return 1\n",
        ]
        for source in sources:
            with self.subTest(source=source), temporary_directory() as directory:
                script = Path(directory) / "unsupported.py"
                script.write_text("from typing import overload\ndef decorate(f): return f\n" + source, encoding="utf-8")
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertIn(b"native overload", native.stderr)

    def test_default_failure_stops_definition_at_runtime(self):
        for scope in ("module", "class"):
            with self.subTest(scope=scope), temporary_directory() as directory:
                folder = Path(directory)
                body = '''@overload
def f(value=fail()): ...
def f(value=later()): return value
'''
                if scope == "class":
                    body = "class C:\n" + "".join(" " + line for line in body.splitlines(True))
                script = folder / "failure.py"
                script.write_text('''from typing import overload
def fail():
 print("stub default")
 raise ValueError("default stopped")
def later():
 print("implementation default")
 return 1
''' + body + 'print("definition finished")\n', encoding="utf-8")
                reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
                self.assertNotEqual(reference.returncode, 0)
                binary = folder / "failure"
                built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(), capture_output=True, timeout=60)
                self.assertEqual(built.returncode, 0, built.stderr)
                self.assertNotIn(b"stub default", built.stdout)
                native = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                        capture_output=True, timeout=15)
                self.assertNotEqual(native.returncode, 0)
                self.assertEqual(native.stdout, reference.stdout)
                self.assertIn(b"default stopped", native.stderr)

    def test_registry_introspection_remains_refused(self):
        for action in ("get_overloads(f)", "clear_overloads()"):
            with self.subTest(action=action), temporary_directory() as directory:
                script = Path(directory) / "registry.py"
                member = action.split("(")[0]
                script.write_text("from typing import overload, " + member + "\n@overload\ndef f(x: int): ...\ndef f(x): return x\n" + action + "\n", encoding="utf-8")
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertIn(member.encode(), native.stderr)

    def test_installed_rich_lines_overload_recipe(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "containers.py").read_text(encoding="utf-8")
        lines = next(n for n in ast.parse(source).body if isinstance(n, ast.ClassDef) and n.name == "Lines")
        lines.body = [n for n in lines.body if isinstance(n, ast.FunctionDef) and n.name in {"__init__", "__repr__", "__getitem__"}]
        with temporary_directory() as directory:
            script = Path(directory) / "rich_lines.py"
            script.write_text("from __future__ import annotations\nfrom typing import overload\n" + ast.unparse(lines) +
                              "\na=Lines([\"first\",\"second\"])\nprint(a, a.__getitem__(1), a.__getitem__(0))\n", encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)
