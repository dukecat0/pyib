"""The compatibility adapter must never turn a failed assertion into a pass."""
import ast
from contextlib import redirect_stdout
import io
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "checks"))
from cpython_compat import Ineligible, adapt, native_status


def script(body, extras=""):
    tree = ast.parse("class Case:\n    def test_case(self):\n" +
                     "\n".join("        " + line for line in body.splitlines()) + "\n" + extras)
    return adapt(tree.body[0].body[0], tree.body[0], tree)


class AdapterTests(unittest.TestCase):
    def test_equality_failure_survives(self):
        with self.assertRaises(AssertionError):
            exec(script("self.assertEqual(1, 2)"), {})

    def test_exception_is_required(self):
        with self.assertRaises(AssertionError):
            exec(script("with self.assertRaises(ValueError):\n    pass"), {})

    def test_wrong_exception_propagates(self):
        with self.assertRaises(TypeError):
            exec(script("with self.assertRaises(ValueError):\n    raise TypeError()"), {})

    def test_expected_subclass_is_caught(self):
        output = io.StringIO()
        with redirect_stdout(output):
            exec(script("with self.assertRaises(Exception):\n    raise ValueError()"), {})
        self.assertEqual(output.getvalue(), "PYIB_CPYTHON_OK 1\n")

    def test_assert_raises_argument_errors_are_not_caught(self):
        with self.assertRaises(ValueError):
            exec(script("self.assertRaises(ValueError, int, int('bad'))"), {})

    def test_context_exception_expression_runs_before_body(self):
        body = """events = []
def expected():
    events.append('expected')
    return ValueError
with self.assertRaises(expected()):
    events.append('body')
    raise ValueError()
self.assertEqual(events, ['expected', 'body'])"""
        with redirect_stdout(io.StringIO()):
            exec(script(body), {})

    def test_evaluation_happens_once_and_in_order(self):
        body = """values = []
def record(value):
    values.append(value)
    return value
self.assertNotEqual(record(1), record(2))
self.assertEqual(values, [1, 2])"""
        with redirect_stdout(io.StringIO()):
            exec(script(body), {})

    def test_fixture_is_excluded(self):
        with self.assertRaises(Ineligible):
            script("self.assertEqual(self.expected, 2)")

    def test_decorator_is_excluded(self):
        tree = ast.parse("class Case:\n    @skip\n    def test_case(self):\n        self.assertTrue(True)")
        with self.assertRaises(Ineligible):
            adapt(tree.body[0].body[0], tree.body[0], tree)

    def test_inherited_fixture_is_excluded(self):
        tree = ast.parse("class Base:\n    def setUp(self):\n        pass\n"
                         "class Case(Base):\n    def test_case(self):\n        self.assertTrue(True)")
        with self.assertRaises(Ineligible):
            adapt(tree.body[1].body[0], tree.body[1], tree)

    def test_message_regex_is_excluded(self):
        with self.assertRaises(Ineligible):
            script("with self.assertRaisesRegex(ValueError, 'message'):\n    raise ValueError('message')")

    def test_zero_executed_checks_is_visible(self):
        output = io.StringIO()
        with redirect_stdout(output):
            exec(script("if False:\n    self.assertTrue(True)"), {})
        self.assertEqual(output.getvalue(), "PYIB_CPYTHON_OK 0\n")

    def test_runtime_internal_error_is_not_compile_rejection(self):
        reference = {"returncode": 0, "stdout": "PYIB_CPYTHON_OK 1\n", "stderr": ""}
        actual = {"returncode": 1, "stdout": "", "stderr": "pyib: internal error: list id 0 is out of range\n"}
        self.assertEqual(native_status(reference, actual), "internal_error")

    def test_multiple_imports_of_same_root_are_preserved(self):
        tree = ast.parse("import collections\nimport collections.abc\n"
                         "class Case:\n    def test_case(self):\n"
                         "        self.assertTrue(collections.abc.Mapping)\n")
        source = adapt(tree.body[2].body[0], tree.body[2], tree)
        self.assertIn("import collections.abc", source)

    def test_scaffold_overrides_stdlib_and_falls_back_when_removed(self):
        import importlib.util
        import os
        import tempfile
        from unittest.mock import patch

        root = Path(__file__).resolve().parents[2]
        spec = importlib.util.spec_from_file_location(
            "python_packages", root / "src/python_bridge/python_packages.py"
        )
        packages = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(packages)

        with tempfile.TemporaryDirectory() as directory:
            base = Path(directory)
            local = base / "local"
            scaffold = base / "scaffold"
            stdlib = base / "stdlib"
            local.mkdir()
            for rel, text in (
                ("unittest/__init__.py", "SOURCE = 'scaffold'\n"),
                ("test/__init__.py", ""),
                ("test/support/__init__.py", "SOURCE = 'scaffold'\n"),
            ):
                p = scaffold / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(text, encoding="utf-8")
            for rel, text in (
                ("unittest/__init__.py", "SOURCE = 'stdlib'\n"),
                ("test/__init__.py", ""),
                ("test/support/__init__.py", "SOURCE = 'stdlib'\n"),
            ):
                p = stdlib / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(text, encoding="utf-8")

            env = {"PYIB_PACKAGE_PATH": str(scaffold), "PYIB_STDLIB_PATH": str(stdlib)}
            with patch.dict(os.environ, env):
                resolver = packages.PackageResolver(str(local), [])
                self.assertEqual(resolver.find("unittest"), (str(scaffold / "unittest/__init__.py"), True))
                self.assertEqual(
                    resolver.find("test.support"),
                    (str(scaffold / "test/support/__init__.py"), True),
                )
                # Removing the scaffold files falls back directly to upstream stdlib.
                (scaffold / "unittest/__init__.py").unlink()
                (scaffold / "unittest").rmdir()
                (scaffold / "test/support/__init__.py").unlink()
                (scaffold / "test/support").rmdir()
                (scaffold / "test/__init__.py").unlink()
                (scaffold / "test").rmdir()
                fallback = packages.PackageResolver(str(local), [])
                self.assertEqual(fallback.find("unittest"), (str(stdlib / "unittest/__init__.py"), True))
                self.assertEqual(
                    fallback.find("test.support"),
                    (str(stdlib / "test/support/__init__.py"), True),
                )


if __name__ == "__main__":
    unittest.main()
