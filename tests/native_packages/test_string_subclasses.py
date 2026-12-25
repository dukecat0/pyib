"""Native string marker subclasses: identity, protocols and owned storage."""
import ast
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import unittest

from test_packages import PYIB, ROOT, run_jit, temporary_directory


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class StringSubclasses(unittest.TestCase):
    def test_single_interpolation_preserves_formatted_subclass(self):
        script = ROOT / "tests/cases/string_subclass_format.py"
        expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
        self.assertEqual(expected.returncode, 0, expected.stderr)
        with temporary_directory() as directory:
            for frontend in ("source-only", "bytecode"):
                with self.subTest(frontend=frontend):
                    env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND=frontend,
                               PYIB_PYTHON=sys.executable, PYIB_GC_STRESS="1")
                    binary = Path(directory) / frontend
                    built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                           capture_output=True, timeout=60)
                    self.assertEqual(built.returncode, 0, built.stderr)
                    actual = subprocess.run([str(binary)], env=env, capture_output=True, timeout=15)
                    self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                     (expected.returncode, expected.stdout, expected.stderr))

    def test_native_modes(self):
        script = ROOT / "tests/cases/string_subclasses.py"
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
                        binary = Path(directory) / ("strings-" + linkage + str(optimize))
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

    def test_actual_pygments_marker(self):
        package = importlib.util.find_spec("pygments")
        if package is None:
            self.skipTest("requires installed Pygments source")
        lexer = Path(package.origin).with_name("lexer.py")
        tree = ast.parse(lexer.read_text(encoding="utf-8"))
        include = next(node for node in tree.body if isinstance(node, ast.ClassDef) and node.name == "include")
        source = ast.unparse(include) + '''
value = include("root")
print(value, repr(value), value == "root", isinstance(value, str), isinstance(value, include))
print(value.__class__ is include, isinstance(str(value), include))
'''
        with temporary_directory() as directory:
            script = Path(directory) / "marker.py"
            script.write_text(source, encoding="utf-8")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
            actual = run_jit(script, env)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))

    def test_imported_markers_are_standalone(self):
        with temporary_directory() as directory:
            folder = Path(directory)
            model = folder / "marker_models.py"
            model.write_text("class Marker(str): pass\nclass Child(Marker): pass\n", encoding="utf-8")
            script = folder / "program.py"
            script.write_text('''from marker_models import Marker as Alias, Child
value = Alias("imported")
print(value.upper(), len(value), value.__class__ is Alias)
child = Child("nested")
print(child, isinstance(child, Alias), isinstance(child, Child))
''', encoding="utf-8")
            env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode",
                       PYIB_PYTHON=sys.executable, PYIB_GC_STRESS="1")
            expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
            self.assertEqual(expected.returncode, 0, expected.stderr)
            actual = run_jit(script, env)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))
            binary = folder / "imported-strings"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env, capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            model.unlink()
            script.unlink()
            actual = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent",
                                    PYIB_PYTHON="/nonexistent"), capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                             (expected.returncode, expected.stdout, expected.stderr))

    def test_aliased_builtin_base_has_specific_refusal(self):
        with temporary_directory() as directory:
            for assignments, base in [("Text = str\n", "Text"),
                                      ("Text = str\nAlias = Text\n", "Alias")]:
                with self.subTest(base=base):
                    script = Path(directory) / "aliased.py"
                    script.write_text(assignments + f"class S({base}): pass\nprint(S('x'))\n",
                                      encoding="utf-8")
                    env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode",
                               PYIB_PYTHON=sys.executable)
                    actual = subprocess.run([str(PYIB), str(script), str(Path(directory) / "aliased")],
                                            env=env, capture_output=True, timeout=60)
                    self.assertNotEqual(actual.returncode, 0)
                    self.assertIn(f"aliased native built-in base '{base}'".encode(), actual.stderr)

    def test_customizations_are_refused(self):
        sources = [
            "class S(str):\n def __str__(self): return 'override'\n",
            "class S(str):\n marker = 1\n",
            "class S(str): pass\nclass Child(S):\n def method(self): return 1\n",
            "class Base: pass\nclass S(str, Base): pass\n",
            "str = int\nclass S(str): pass\n",
            "class S(str): pass\nvalue = S('x', 'utf8')\n",
            "class S(str): pass\nvalue = S(object='x')\n",
            "Text = str\nclass S(Text): pass\n",
        ]
        with temporary_directory() as directory:
            for index, source in enumerate(sources):
                with self.subTest(source=source):
                    script = Path(directory) / ("unsupported" + str(index) + ".py")
                    tail = "print(Child('x'))\n" if "class Child" in source else "print(S('x'))\n"
                    script.write_text(source + tail, encoding="utf-8")
                    env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
                    binary = Path(directory) / f"unsupported_{index}"
                    actual = subprocess.run([str(PYIB), str(script), str(binary)], env=env, capture_output=True, timeout=60)
                    self.assertNotEqual(actual.returncode, 0)
                    self.assertTrue(b"str" in actual.stderr.lower() or b"built-in base" in actual.stderr, actual.stderr)


if __name__ == "__main__":
    unittest.main()
