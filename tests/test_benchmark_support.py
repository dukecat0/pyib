"""Contracts for helpers shared by benchmark entry points."""
import importlib
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "benchmarks"))


class BenchmarkSupportTests(unittest.TestCase):
    def support(self):
        self.assertTrue((ROOT / "benchmarks/_support.py").is_file(), "share benchmark infrastructure")
        return importlib.import_module("_support")

    def test_summary_matches_stable_command_names_in_either_order(self):
        summary = importlib.import_module("bench_summary")
        # Synthetic hyperfine JSON: these are not measured benchmark results.
        results = [{"command": "CPython", "mean": 2.0},
                   {"command": "pyib", "mean": 0.5}]
        with tempfile.TemporaryDirectory() as directory:
            export = Path(directory) / "synthetic.json"
            for reverse in (False, True):
                with self.subTest(reverse=reverse):
                    export.write_text(json.dumps({"results": results[::-1] if reverse else results}),
                                      encoding="utf-8")
                    self.assertEqual(summary.read_export(export), summary.Row("synthetic", 2.0, 0.5))

    def test_summary_retains_unnamed_python3_exports_in_either_order(self):
        summary = importlib.import_module("bench_summary")
        with tempfile.TemporaryDirectory() as directory:
            export = Path(directory) / "synthetic.json"
            for python in ("python3.12", "python3.14"):
                # Synthetic legacy exports, not measured benchmark results.
                results = [{"command": f"{python} 'tests/cases/example.py'", "mean": 2.0},
                           {"command": "tests/.pyib_artifacts/example", "mean": 0.5}]
                for reverse in (False, True):
                    with self.subTest(python=python, reverse=reverse):
                        export.write_text(json.dumps({"results": results[::-1] if reverse else results}),
                                          encoding="utf-8")
                        self.assertEqual(summary.read_export(export), summary.Row("synthetic", 2.0, 0.5))

    def test_table_retains_existing_alignment(self):
        self.assertEqual(self.support().table([["a", "1"], ["long", "22"]], ["case", "ms"]),
                         "case  ms\n----  --\na      1\nlong  22")

    def test_time_format_and_geomean_match_existing_reports(self):
        shared = self.support()
        self.assertEqual([shared.fmt_time(v) for v in (None, 0, .000123, .0123, 1.23)],
                         ["-", "0us", "123us", "12.3ms", "1.23s"])
        self.assertEqual(shared.geomean([]), 0.0)
        self.assertEqual(shared.geomean([2, 8]), 4.0)

    def test_telemetry_parser_ignores_other_stderr(self):
        shared = self.support()
        self.assertEqual(shared.timing_records(b"ordinary stderr\n"), [])
        self.assertEqual(shared.timing_records(b'noise\npyib-timing {"phase":"parse"}\n'),
                         [{"phase": "parse"}])

    def test_command_checks_exit_and_keeps_seconds(self):
        shared = self.support()
        completed, elapsed = shared.command([sys.executable, "-c", "print(42)"], dict(os.environ))
        self.assertEqual(completed.stdout, b"42\n")
        self.assertGreaterEqual(elapsed, 0)
        with self.assertRaisesRegex(RuntimeError, "exited 1"):
            shared.command([sys.executable, "-c", "raise SystemExit(1)"], dict(os.environ))

    def test_source_hash_and_root_are_independent_of_current_directory(self):
        shared = self.support()
        self.assertEqual(shared.ROOT, ROOT)
        self.assertRegex(shared.compiler_source_hash(), r"^[0-9a-f]{64}$")

    def test_codon_override_validation_and_runtime_link(self):
        shared = self.support()
        artifacts = ROOT / "tests/.pyib_artifacts"
        artifacts.mkdir(exist_ok=True)
        with tempfile.TemporaryDirectory(dir=artifacts) as directory:
            root = Path(directory)
            codon = root / "bin/codon"
            codon.parent.mkdir()
            codon.touch()
            with patch.dict(os.environ, {"CODON": str(codon)}):
                self.assertEqual(shared.find_codon(), codon)
            with patch.dict(os.environ, {"CODON": str(root / "missing")}):
                self.assertIsNone(shared.find_codon())
            output = root / "output"
            output.mkdir()
            shared.link_codon_runtime(codon, output)
            self.assertFalse((output / "libomp.dylib").exists())
            runtime = root / "lib/codon/libomp.dylib"
            runtime.parent.mkdir(parents=True)
            runtime.touch()
            shared.link_codon_runtime(codon, output)
            shared.link_codon_runtime(codon, output)
            self.assertEqual((output / "libomp.dylib").resolve(), runtime.resolve())


if __name__ == "__main__":
    unittest.main()
