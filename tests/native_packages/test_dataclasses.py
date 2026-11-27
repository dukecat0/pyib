"""Native dataclass initialization without running decorators at build time."""
import ast
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import unittest

from test_packages import PYIB, ROOT, temporary_directory


class DecoratorResolution(unittest.TestCase):
    def test_shadowed_imports_and_module_attributes_keep_python_semantics(self):
        spec = importlib.util.spec_from_file_location("python_dataclasses", ROOT / "src/python_dataclasses.py")
        helper = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(helper)
        sources = [
            "from dataclasses import dataclass\nfrom other import dataclass\n@dataclass\nclass C:\n x: int\n",
            "import dataclasses as dc\ndc.dataclass = custom\n@dc.dataclass\nclass C:\n x: int\n",
            "from other import dataclass\n@dataclass\nclass C:\n x: int\n",
            "@dataclass\nclass C:\n x: int\nfrom dataclasses import dataclass\n",
            "from dataclasses import dataclass\ndel dataclass\n@dataclass\nclass C:\n x: int\n",
            "from dataclasses import dataclass\nfrom other import *\n@dataclass\nclass C:\n x: int\n",
        ]
        for source in sources:
            with self.subTest(source=source):
                original = ast.parse(source)
                expected = ast.dump(original)
                lowered, errors = helper.lower_dataclasses(original)
                self.assertEqual(errors, {})
                self.assertEqual(ast.dump(lowered), expected)


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class Dataclasses(unittest.TestCase):
    maxDiff = None

    def environment(self):
        return dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable,
                    PYIB_GC_STRESS="1")

    def test_native_modes(self):
        self.check_native_modes(ROOT / "tests/cases/dataclass_init.py")

    def test_factory_native_modes(self):
        self.check_native_modes(ROOT / "tests/cases/dataclass_factories.py")

    def test_inherited_native_modes(self):
        self.check_native_modes(ROOT / "tests/cases/dataclass_inheritance.py")

    def check_native_modes(self, script):
        reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
        self.assertEqual(reference.returncode, 0, reference.stderr)
        with temporary_directory() as directory:
            for optimize in (True, False):
                for linkage in ("archive", "bitcode"):
                    with self.subTest(optimize=optimize, linkage=linkage):
                        env = self.environment()
                        for name in ("PYIB_NO_OPT", "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE"):
                            env.pop(name, None)
                        if not optimize:
                            env["PYIB_NO_OPT"] = "1"
                        env["PYIB_NO_BITCODE" if linkage == "archive" else "PYIB_JIT_BITCODE"] = "1"
                        binary = Path(directory) / (linkage + str(optimize))
                        built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                               capture_output=True, timeout=60)
                        self.assertEqual(built.returncode, 0, built.stderr)
                        actual = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                                capture_output=True, timeout=15)
                        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                         (0, reference.stdout, reference.stderr))
                        if not os.environ.get("PYIB_SANITIZE"):
                            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                                    capture_output=True, timeout=60)
                            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                             (0, reference.stdout, built.stderr + reference.stderr))

    def test_imported_aliases_and_standalone_binary(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            library = folder / "models.py"
            library.write_text('''import dataclasses as dc
from dataclasses import dataclass as record, field as option
print("models initialized")
def make():
 print("factory called")
 return []
@dc.dataclass
class A:
 value: int = -3
 flag: bool = True
 values: list = option(default_factory=make)
@record(kw_only=True)
class B:
 value: str = option(default="native")
 missing: int = None
''', encoding="utf-8")
            script = folder / "program.py"
            script.write_text('''from models import A, B
print(A(), B(), A(7) == A(value=7))
''', encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(),
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            self.assertNotIn(b"models initialized", built.stdout)
            self.assertNotIn(b"factory called\n", built.stdout)
            library.unlink()
            script.unlink()
            actual = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                    capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (0, expected.stdout, expected.stderr))

    def test_unsupported_shapes_are_named(self):
        bodies = [
            # A frozen dataclass compiles; assigning one of its fields cannot be
            # intercepted, so a program that does is refused.
            "@dataclass(frozen=True)\nclass C:\n x: int = 1\nC().x = 2\n",
            "@dataclass(order=True)\nclass C:\n x: int = 1\n",
            "@dataclass(slots=True)\nclass C:\n x: int = 1\n",
            "@dataclass(unsafe_hash=True)\nclass C:\n x: int = 1\n",
            "@dataclass\nclass C:\n x: list = field(default=[], default_factory=list)\n",
            "@dataclass\nclass C:\n source = 1\n x: list = field(default_factory=source)\n",
            "list = lambda: []\n@dataclass\nclass C:\n x: list = field(default_factory=list)\n",
            "@dataclass\nclass C:\n x: list = []\n",
            "@dataclass\nclass C:\n x: int = evaluate()\n",
            "class Base:\n def __init_subclass__(cls): pass\n@dataclass\nclass C(Base):\n x: int = 1\n",
            "class Base:\n @property\n def x(self): return 1\n@dataclass\nclass C(Base):\n x: int\n",
            "class Base: pass\nAlias = Base\n@dataclass\nclass C(Alias):\n x: int = 1\n",
            "class Base: pass\n@dataclass\nclass C(Base, Base):\n x: int = 1\n",
            "class Base: pass\n@dataclass\nclass C(object, Base):\n x: int = 1\n",
            "class Base: pass\nclass Base: pass\n@dataclass\nclass C(Base):\n x: int = 1\n",
            "@dataclass\nclass C:\n x: int = 1\n y: int\n",
            "@dataclass\nclass C:\n x: int = 1\n x = 2\n",
            "@dataclass\nclass C:\n x: int = 1\n x: int\n",
            "from typing import ClassVar as CV\n@dataclass\nclass C:\n x: CV[int] = 1\n",
            "from dataclasses import InitVar\n@dataclass\nclass C:\n x: InitVar[int] = 1\n",
            "def outer():\n @dataclass\n class C:\n  x: int = 1\n return C\nC = outer()\n",
        ]
        for body in bodies:
            with self.subTest(body=body), temporary_directory() as directory:
                script = Path(directory) / "unsupported.py"
                script.write_text('''from dataclasses import dataclass, field
def evaluate():
 print("default executed during compilation")
 return 1
''' + body + "print(C())\n", encoding="utf-8")
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(),
                                        capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertIn(b"native dataclass:", native.stderr)
                self.assertIn(b"not supported", native.stderr)
                self.assertNotIn(b"default executed during compilation\n", native.stdout)

    def test_imported_inherited_factories_are_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            package = folder / "models"
            package.mkdir()
            (package / "__init__.py").write_text("from .base import Root as Exported\n", encoding="utf-8")
            (package / "base.py").write_text('''from dataclasses import dataclass, field
events = []
def create():
 events.append("factory")
 return []
def choose():
 print("factory selected")
 return create
@dataclass
class Root:
 value: int = 1
 values: list = field(default_factory=choose(), kw_only=True)
 def __post_init__(self):
  events.append("post")
''', encoding="utf-8")
            (package / "middle.py").write_text('''from dataclasses import dataclass
from . import Exported as Parent
@dataclass
class Middle(Parent):
 label: str = "middle"
''', encoding="utf-8")
            script = folder / "program.py"
            script.write_text('''from dataclasses import dataclass
import models.middle as models
from models.base import events
@dataclass
class Leaf(models.Middle):
 extra: int = 3
a = Leaf()
b = Leaf(value=2, values=None)
a.values.append(7)
print(a, b, events)
print(Leaf(), events)
''', encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(),
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            self.assertNotIn(b"factory selected\n", built.stdout)
            script.unlink()
            import shutil
            shutil.rmtree(package)
            actual = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"),
                                    capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (0, reference.stdout, reference.stderr))

    def test_invalid_constructor_bindings(self):
        calls = ["C()", "C(1, 2)", "C(1, width=3, value=4)", "C(1, unknown=2)"]
        for call in calls:
            with self.subTest(call=call), temporary_directory() as directory:
                script = Path(directory) / "invalid.py"
                script.write_text('''from dataclasses import dataclass, field
@dataclass
class C:
 value: int
 width: int = field(kw_only=True)
''' + call + "\n", encoding="utf-8")
                reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
                self.assertNotEqual(reference.returncode, 0)
                actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(),
                                        capture_output=True, timeout=60)
                self.assertNotEqual(actual.returncode, 0)
                self.assertIn(b"__init__", actual.stderr)

    def test_local_dataclasses_module_keeps_ownership(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            (folder / "dataclasses.py").write_text("def dataclass(cls):\n return cls\n", encoding="utf-8")
            script = folder / "program.py"
            script.write_text("from dataclasses import dataclass\n@dataclass\nclass C:\n value: int\nprint(C(3).value)\n", encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertNotEqual(reference.returncode, 0)
            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(),
                                    capture_output=True, timeout=60)
            self.assertNotEqual(actual.returncode, 0)
            self.assertIn(b"class this program can construct", actual.stderr)

    def test_installed_rich_console_options_field_recipe(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "console.py").read_text(encoding="utf-8")
        tree = ast.parse(source)
        options = next(n for n in tree.body if isinstance(n, ast.ClassDef) and n.name == "ConsoleOptions")
        # Test the actual annotated fields and property, independently of Rich's
        # still unsupported copy/__dict__, typing, namedtuple and threading APIs.
        options.body = [n for n in options.body if not isinstance(n, ast.FunctionDef) or n.name == "ascii_only"]
        with temporary_directory() as directory:
            script = Path(directory) / "rich_fields.py"
            script.write_text("from __future__ import annotations\nfrom dataclasses import dataclass\n" + ast.unparse(options) + '''
options = ConsoleOptions((80, 24), False, 1, 80, True, "utf-8", 24)
print(options, options.ascii_only)
options.encoding = "ascii"
print(options.ascii_only, options.max_width, options.height)
''', encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(),
                                    capture_output=True, timeout=60)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (0, expected.stdout, expected.stderr))

    def test_installed_rich_column_factories(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "table.py").read_text(encoding="utf-8")
        tree = ast.parse(source)
        column = next(n for n in tree.body if isinstance(n, ast.ClassDef) and n.name == "Column")
        # Isolate the installed field recipe and scalar property from the
        # replace(), generator-property and other pending Rich dependencies.
        column.body = [n for n in column.body if not isinstance(n, ast.FunctionDef) or n.name == "flexible"]
        with temporary_directory() as directory:
            script = Path(directory) / "rich_column.py"
            script.write_text("from __future__ import annotations\nfrom dataclasses import dataclass, field\n" + ast.unparse(column) + '''
left = Column("A")
right = Column(header="B")
left._cells.append("cell")
print(left, right, left._cells is right._cells, left.flexible)
''', encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(),
                                    capture_output=True, timeout=60)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (0, expected.stdout, expected.stderr))


if __name__ == "__main__":
    unittest.main()
