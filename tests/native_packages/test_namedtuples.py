"""Native immutable tuple layouts, source ownership, and standalone execution."""
import ast
import importlib.util
from pathlib import Path
import subprocess
import sys
import unittest

import test_dataclasses as dataclass_tests
from test_packages import PYIB, ROOT, temporary_directory

spec = importlib.util.spec_from_file_location("python_namedtuples", ROOT / "src/python_bridge/python_namedtuples.py")
namedtuples = importlib.util.module_from_spec(spec)
spec.loader.exec_module(namedtuples)


class Recognition(unittest.TestCase):
    def test_unproven_and_shadowed_typing_keeps_ownership(self):
        sources = [
            "class NamedTuple: pass\nclass C(NamedTuple):\n x: int\n",
            "from typing import NamedTuple\nNamedTuple = custom\nclass C(NamedTuple):\n x: int\n",
            "import typing as t\nt.NamedTuple = custom\nclass C(t.NamedTuple):\n x: int\n",
            "from typing import NamedTuple\nfrom custom import *\nclass C(NamedTuple):\n x: int\n",
            "from typing import NamedTuple\ndef f(NamedTuple): pass\nclass C(NamedTuple):\n x: int\n",
        ]
        for source in sources:
            with self.subTest(source=source):
                tree = ast.parse(source)
                expected = ast.dump(tree)
                self.assertEqual(ast.dump(namedtuples.lower_namedtuples(tree)), expected)

    def test_local_typing_and_namespaces_are_not_intrinsics(self):
        source = "from typing import NamedTuple\nclass C(NamedTuple):\n x: int\n"
        for found in (("/custom/typing.py", False), (None, True)):
            tree = ast.parse(source)
            expected = ast.dump(tree)
            self.assertEqual(ast.dump(namedtuples.lower_namedtuples(tree, lambda _: found)), expected)


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires native Linux/macOS compiler")
class NativeNamedTuples(unittest.TestCase):
    maxDiff = None

    def environment(self):
        return dataclass_tests.Dataclasses.environment(self)

    def test_tuple_repetition_in_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/tuple_repetition.py")

    def test_tuple_repetition_size_limit(self):
        with temporary_directory() as directory:
            script = Path(directory) / "repeat_limit.py"
            script.write_text("def repeat(v, n): return v*n\ntry:\n print(repeat((1,), 4294967296))\nexcept OverflowError:\n print('native size limit')\n", encoding="utf-8")
            actual = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr), (0, b"native size limit\n", b""))

    def test_actual_rich_live_cursor_tuple_repetition(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        folder = Path(next(iter(spec.submodule_search_locations)))
        live = ast.parse((folder / "live_render.py").read_text(encoding="utf-8"))
        owner = next(n for n in live.body if isinstance(n, ast.ClassDef) and n.name == "LiveRender")
        methods = [n for n in owner.body if isinstance(n, ast.FunctionDef) and n.name in {"position_cursor", "restore_cursor"}]
        controls = ast.parse((folder / "segment.py").read_text(encoding="utf-8"))
        control_type = next(n for n in controls.body if isinstance(n, ast.ClassDef) and n.name == "ControlType")
        # Keep the two upstream method bodies unchanged; capture their Control
        # arguments instead of claiming the unrelated renderer is implemented.
        recipe = ast.ClassDef(name="LiveRender", bases=[], keywords=[], decorator_list=[], body=[
            ast.parse("def __init__(self, shape): self._shape = shape").body[0], *methods])
        ast.fix_missing_locations(recipe)
        source = ("from __future__ import annotations\nfrom enum import IntEnum\n" + ast.unparse(control_type) +
                  "\ndef Control(*codes): return codes\n" + ast.unparse(recipe) +
                  "\nfor shape in [None, (2, 0), (2, 1), (2, 4)]:\n value = LiveRender(shape)\n print(value.position_cursor(), value.restore_cursor())\n")
        with temporary_directory() as directory:
            script = Path(directory) / "live_cursor.py"
            script.write_text(source, encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)

    def test_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/named_tuples.py")

    def test_methods_and_properties_in_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/namedtuple_methods.py")

    def test_special_methods_in_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/namedtuple_protocols.py")

    def test_protocol_mutation_in_native_modes(self):
        dataclass_tests.Dataclasses.check_native_modes(self, ROOT / "tests/cases/namedtuple_protocol_mutation.py")

    def test_tuple_class_identity_is_independent_of_object_descriptors(self):
        with temporary_directory() as directory:
            script = Path(directory) / "identity.py"
            script.write_text('''from typing import NamedTuple
class Point(NamedTuple):
 x: int
class Ordinary:
 @property
 def __class__(self): return "descriptor"
print(Point(2).__class__ is Point, Ordinary().__class__)
''', encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)

    def test_unproven_typing_bases_cannot_become_ordinary_objects(self):
        sources = [
            "from typing import NamedTuple\ndef unrelated(NamedTuple): pass\nclass Empty(NamedTuple): pass\n",
            "import typing as t\ndef unrelated(t): pass\nclass Empty(t.NamedTuple): pass\n",
        ]
        for source in sources:
            with self.subTest(source=source), temporary_directory() as directory:
                script = Path(directory) / "unproven.py"
                script.write_text(source + "print(Empty())\n", encoding="utf-8")
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertIn(b"NamedTuple bases are not supported", native.stderr)

    def test_tuple_fields_do_not_inherit_unrelated_object_type_facts(self):
        with temporary_directory() as directory:
            script = Path(directory) / "field_types.py"
            script.write_text('''from typing import NamedTuple
class Record(NamedTuple):
 amount: list
class Ordinary:
 def __init__(self): self.amount = 13
def read(value): return value.amount
a = Record([3, 5])
print(read(a), read(Ordinary()), a.amount)
''', encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)

    def test_local_typing_class_keeps_native_ownership(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            (folder / "typing.py").write_text("class NamedTuple: pass\n", encoding="utf-8")
            script = folder / "custom.py"
            script.write_text("from typing import NamedTuple\nclass C(NamedTuple):\n value=3\nprint(C().value)\n", encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual((native.returncode, native.stdout, native.stderr), (0, reference.stdout, reference.stderr))

    def test_metadata_and_method_values_are_not_reported_as_missing(self):
        for member in ("_fields", "_field_defaults", "count", "index", "__repr__"):
            with self.subTest(member=member), temporary_directory() as directory:
                script = Path(directory) / "metadata.py"
                script.write_text("from typing import NamedTuple\nclass C(NamedTuple):\n x: int\ntry:\n print(C(1)." + member +
                                  ")\nexcept AttributeError:\n print('incorrect missing attribute')\n", encoding="utf-8")
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertIn(b"not supported", native.stderr)
                self.assertNotIn(b"incorrect missing attribute", native.stdout)

    def test_imported_layouts_remain_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            library = folder / "records.py"
            library.write_text("from typing import NamedTuple\nclass Item(NamedTuple):\n name: str\n count: int = 3\n", encoding="utf-8")
            script = folder / "program.py"
            script.write_text("from records import Item as Entry\na=Entry('native')\nprint(a, a.name, a.count, list(a), a.__class__ is Entry, isinstance(a, Entry))\n", encoding="utf-8")
            reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(reference.returncode, 0, reference.stderr)
            binary = folder / "standalone"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=self.environment(), capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            script.unlink()
            library.unlink()
            native = subprocess.run([str(binary)], env=dict(self.environment(), PATH="/nonexistent", PYIB_PYTHON="/nonexistent"), capture_output=True, timeout=15)
            self.assertEqual((native.returncode, native.stdout, native.stderr), (0, reference.stdout, reference.stderr))

    def test_unsupported_shapes_have_named_diagnostics(self):
        bodies = [
            "class C(NamedTuple):\n x: int\n def __str__(self): return 'custom'\n",
            "class C(NamedTuple):\n x: int\n def __len__(self): return 13\n",
            "class C(NamedTuple):\n x: int\n @staticmethod\n def __bool__(): return True\n",
            "class C(NamedTuple):\n x: int\n def __bool__(self, value=1): return True\n",
            "class C(NamedTuple):\n x: int\n def __repr__(self): yield 'custom'\n",
            "class C(NamedTuple):\n x: int\n def _asdict(self): return {}\n",
            "class C(NamedTuple):\n x: int\n @property\n def x(self): return 3\n",
            "class C(NamedTuple):\n x: int\n @decorate\n def method(self): return self.x\n",
            "class C(NamedTuple):\n x: int\n @property\n def value(self): return self.x\n @value.setter\n def value(self,v): pass\n",
            "class C(NamedTuple):\n x: int\n async def method(self): return self.x\n",
            "class C(NamedTuple):\n x: int\n def count(self,v): return v\n",
            "class C(NamedTuple):\n x: int\n def method(self): return __class__\n",
            "class C(NamedTuple):\n x: int = locals()\n",
            "class C(NamedTuple):\n x: int = (value:=1)\n",
            "class C(NamedTuple):\n _x: int\n",
            "class C(NamedTuple):\n x: int\n x: str\n",
            "class C(NamedTuple):\n x: int = 1\n y: int\n",
            "class C(NamedTuple):\n x: int = 1\n y: int = x\n",
            "class C(NamedTuple[int]):\n x: int\n",
            "class C(NamedTuple, object):\n x: int\n",
            "def outer():\n class C(NamedTuple):\n  x: int\n return C\n",
            "class C(NamedTuple):\n x: int\nclass C(NamedTuple):\n y: int\n",
            "class C(NamedTuple):\n x: int\nclass Child(C): pass\n",
            "class C(NamedTuple):\n x: int\nfrom dataclasses import dataclass\n@dataclass\nclass Child(C):\n y: int = 3\n",
            "class C(NamedTuple):\n count: int\nprint(C(1).count(1))\n",
            "class C(NamedTuple):\n index: int\ndef call(v): return v.index(1)\nprint(call(C(1)))\n",
            "class C(NamedTuple):\n x: int\ndef call(v): return v.__init__(1)\nprint(call(C(1)))\n",
        ]
        for body in bodies:
            with self.subTest(body=body), temporary_directory() as directory:
                script = Path(directory) / "unsupported.py"
                script.write_text("from typing import NamedTuple\ndef decorate(cls): return cls\n" + body, encoding="utf-8")
                native = subprocess.run([str(PYIB), "--jit", str(script)], env=self.environment(), capture_output=True, timeout=60)
                self.assertNotEqual(native.returncode, 0)
                self.assertIn(b"NamedTuple", native.stderr)
                self.assertIn(b"not supported", native.stderr)

    def test_actual_rich_color_triplet_fields(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "color_triplet.py").read_text(encoding="utf-8")
        recipe = next(n for n in ast.parse(source).body if isinstance(n, ast.ClassDef) and n.name == "ColorTriplet")
        recipe.body = [n for n in recipe.body if isinstance(n, ast.AnnAssign)]
        recipe.decorator_list = []
        with temporary_directory() as directory:
            script = Path(directory) / "triplet.py"
            script.write_text("from __future__ import annotations\nfrom typing import NamedTuple\n" + ast.unparse(recipe) +
                              "\na=ColorTriplet(23, green=45, blue=67)\nprint(a,a.red,a.green,a.blue,tuple(a),a==(23,45,67))\n", encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)

    def test_actual_rich_representation_generators(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        root = Path(next(iter(spec.submodule_search_locations)))
        recipes = []
        for filename, name in (("segment.py", "Segment"), ("color.py", "Color")):
            recipe = next(n for n in ast.parse((root / filename).read_text(encoding="utf-8")).body
                          if isinstance(n, ast.ClassDef) and n.name == name)
            # Exercise the real field recipes and generator bodies independently
            # of class decorators, caching and runtime class-name metadata.
            recipe.decorator_list = []
            recipe.body = [n for n in recipe.body if isinstance(n, ast.AnnAssign) or
                           isinstance(n, ast.FunctionDef) and n.name == "__rich_repr__"]
            recipes.append(ast.unparse(recipe))
        with temporary_directory() as directory:
            script = Path(directory) / "rich_repr_arguments.py"
            script.write_text("from __future__ import annotations\nfrom typing import NamedTuple\n" +
                              "\n".join(recipes) + '''
def render(value, name, tuple_type=tuple):
    parts = []
    for argument in value.__rich_repr__():
        if isinstance(argument, tuple_type):
            if len(argument) == 1:
                parts.append(repr(argument[0]))
            else:
                key, item, *default = argument
                if key is None:
                    parts.append(repr(item))
                else:
                    if default and default[0] == item:
                        continue
                    parts.append(f"{key}={item!r}")
        else:
            parts.append(repr(argument))
    return name + "(" + ", ".join(parts) + ")"
for name, value in [("Segment", Segment("hello")), ("Segment", Segment("hello", "bold")),
                    ("Segment", Segment("", None, [1,2])), ("Color", Color("red", "standard")),
                    ("Color", Color("red", "standard", 1)),
                    ("Color", Color("rgb", "truecolor", triplet=(2,4,6)))]:
    print(render(value, name), list(value.__rich_repr__()), tuple(value))
''', encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)

    def test_actual_rich_color_triplet_properties(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "color_triplet.py").read_text(encoding="utf-8")
        recipe = next(n for n in ast.parse(source).body if isinstance(n, ast.ClassDef) and n.name == "ColorTriplet")
        with temporary_directory() as directory:
            script = Path(directory) / "triplet_properties.py"
            script.write_text("from __future__ import annotations\nfrom typing import NamedTuple\n" + ast.unparse(recipe) +
                              "\na=ColorTriplet(23,45,67)\nprint(a,a.hex,a.rgb,a.normalized,tuple(a),a.red)\n", encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)

    def test_actual_rich_span_complete_class(self):
        spec = importlib.util.find_spec("rich")
        if spec is None or not spec.submodule_search_locations:
            self.skipTest("Rich source is not installed")
        source = (Path(next(iter(spec.submodule_search_locations))) / "text.py").read_text(encoding="utf-8")
        recipe = next(n for n in ast.parse(source).body if isinstance(n, ast.ClassDef) and n.name == "Span")
        with temporary_directory() as directory:
            script = Path(directory) / "span_methods.py"
            script.write_text("from __future__ import annotations\nfrom typing import NamedTuple\n" + ast.unparse(recipe) + '''
a=Span(2,8,"bold")
print(a,a.move(3),a.right_crop(5),a.right_crop(20) is a,a.extend(4),a.extend(0) is a)
print(a.split(5),a.split(0),a.split(10))
empty=Span(5,5,"dim")
print(a,repr(a),str(a),f"{a!r}",[a,empty],bool(a),bool(empty),not empty)
print(any([empty,a]),all([a,empty]),a.__repr__(),a.__bool__())
if empty: print("incorrect truth")
else: print("empty span")
''', encoding="utf-8")
            dataclass_tests.Dataclasses.check_native_modes(self, script)
