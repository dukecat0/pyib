"""Repository layout and corpus-selection contracts (not native programs)."""
import importlib
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tests/lib"))


class SuiteSelectionTests(unittest.TestCase):
    def test_native_programs_are_separate_from_harnesses(self):
        self.assertTrue((ROOT / "tests/cases").is_dir(), "native programs need their own directory")
        self.assertFalse((ROOT / "tests/function.py").exists())
        selection = importlib.import_module("suite_selection")
        programs = selection.discover_programs()
        self.assertIn(selection.resolve_case("function.py"), programs)
        self.assertIn(selection.resolve_case("imports_package/main.py"), programs)
        self.assertIn(selection.resolve_case("benchmark_string_keys.py"), programs)
        self.assertNotIn(ROOT / "tests/checks/core_suite.py", programs)
        self.assertTrue(all(p.is_relative_to(selection.CASES_DIR) for p in programs))

    def test_discovery_excludes_package_helpers_and_has_unique_artifact_keys(self):
        selection = importlib.import_module("suite_selection")
        artifacts = ROOT / "tests/.pyib_artifacts"
        artifacts.mkdir(exist_ok=True)
        with tempfile.TemporaryDirectory(dir=artifacts) as directory:
            cases = Path(directory)
            (cases / "plain.py").write_text("print(1)\n")
            (cases / "package").mkdir()
            (cases / "package/main.py").write_text("print(2)\n")
            (cases / "package/helper.py").write_text("value = 2\n")
            programs = selection.discover_programs(cases)
            self.assertEqual([p.relative_to(cases).as_posix() for p in programs],
                             ["plain.py", "package/main.py"])
            self.assertEqual([selection.artifact_key(p, cases) for p in programs], ["plain", "package"])
            (cases / "package.py").write_text("print(3)\n")
            with self.assertRaisesRegex(ValueError, "artifact"):
                selection.discover_programs(cases)

    def test_missing_explicit_case_fails_instead_of_reducing_coverage(self):
        selection = importlib.import_module("suite_selection")
        with self.assertRaises(FileNotFoundError):
            selection.resolve_case("missing-regression.py")
        with self.assertRaises(FileNotFoundError):
            selection.discover_programs(ROOT / "tests/missing-corpus")

    def test_default_benchmarks_preserve_workloads_and_filtering(self):
        selection = importlib.import_module("suite_selection")
        expected = sorted(selection.CASES_DIR.glob("benchmark_*.py")) + [selection.resolve_case("fib.py")]
        self.assertEqual(selection.benchmark_programs(), expected)
        self.assertEqual(selection.benchmark_programs(pattern="string_keys"),
                         [selection.resolve_case("benchmark_string_keys.py")])
        self.assertEqual(selection.benchmark_programs(use_all=True), selection.discover_programs())

    def test_existing_fixture_and_package_artifact_names_are_stable(self):
        selection = importlib.import_module("suite_selection")
        self.assertEqual(selection.artifact_key(selection.resolve_case("function.py")), "function")
        self.assertEqual(selection.artifact_key(selection.resolve_case("imports/main.py")), "imports")
        programs = selection.discover_programs()
        keys = [selection.artifact_key(p) for p in programs]
        self.assertEqual(len(keys), len(set(keys)))

    def test_documentation_and_runner_directories_have_indexes(self):
        for directory in ("docs", "tests", "benchmarks", "examples"):
            with self.subTest(directory=directory):
                self.assertTrue((ROOT / directory / "README.md").is_file(), directory)


if __name__ == "__main__":
    unittest.main()
