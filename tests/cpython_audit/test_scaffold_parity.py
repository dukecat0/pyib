"""Cross-check the pyib unittest/test.support scaffold against upstream CPython 3.12 unittest."""
from __future__ import annotations

import json
import os
from pathlib import Path
import secrets
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from tests.cpython_audit.corpus import discover_file_tests, run_reference_file
from tests.cpython_audit.runner import SCAFFOLD_DIR, generate_driver_source, split_marked_stream

PARITY_SAMPLE = """\
import sys
import unittest
from test import support


class ParityCases(unittest.TestCase):
    log = []

    @classmethod
    def setUpClass(cls):
        cls.cls_ready = True

    @classmethod
    def tearDownClass(cls):
        cls.cls_ready = False

    def setUp(self):
        self.value = 10
        self.addCleanup(self._cleanup_marker)

    def _cleanup_marker(self):
        ParityCases.log.append("cleanup")

    def tearDown(self):
        ParityCases.log.append("teardown")

    def test_pass_and_output(self):
        print("stdout from pass")
        sys.stderr.write("stderr from pass\\n")
        self.assertTrue(self.cls_ready)
        self.assertEqual(self.value, 10)
        self.assertNotEqual(self.value, 11)
        self.assertIsNone(None)
        self.assertIsNotNone(1)
        self.assertIn(2, [1, 2, 3])
        self.assertNotIn(4, [1, 2, 3])
        self.assertIsInstance("abc", str)
        self.assertNotIsInstance("abc", int)
        self.assertGreater(5, 2)
        self.assertGreaterEqual(5, 5)
        self.assertLess(2, 5)
        self.assertLessEqual(5, 5)
        self.assertAlmostEqual(1.0, 1.00000001)
        self.assertNotAlmostEqual(1.0, 2.0)
        self.assertRegex("hello world", "wor")
        self.assertNotRegex("hello world", "xyz")
        self.assertCountEqual([1, 2, 2], [2, 1, 2])
        with self.assertRaises(ValueError):
            int("bad")
        with self.assertRaisesRegex(ValueError, "invalid literal"):
            int("bad")
        with self.subTest(i=1):
            self.assertEqual(1 + 1, 2)

    def test_fail(self):
        print("before fail")
        self.assertEqual(1, 2)

    def test_fail_raises_missing(self):
        with self.assertRaises(ValueError):
            int("42")

    def test_error(self):
        sys.stderr.write("before error\\n")
        raise RuntimeError("boom")

    @unittest.skip("explicit skip")
    def test_skip_decorator(self):
        self.fail("must not run")

    def test_skip_method(self):
        self.skipTest("runtime skip")

    @unittest.expectedFailure
    def test_expected_failure(self):
        self.assertEqual(1, 2)

    @unittest.expectedFailure
    def test_unexpected_success(self):
        self.assertEqual(1, 1)

    @support.cpython_only
    def test_cpython_only(self):
        print("running on cpython")
        self.assertEqual(sys.implementation.name, "cpython")

    def test_requires_network(self):
        support.requires("network")
        self.fail("must not run")
"""


class ScaffoldParityTests(unittest.TestCase):
    @unittest.skipUnless(
        sys.version_info[:2] == (3, 12) and os.name == "posix",
        "requires CPython 3.12 on POSIX",
    )
    def test_scaffold_matches_upstream_cpython_unittest(self):
        with tempfile.TemporaryDirectory(prefix="pyib-scaffold-parity-") as td:
            root = Path(td)
            corpus = root / "corpus"
            test_dir = corpus / "Lib/test"
            test_dir.mkdir(parents=True)
            (corpus / ".pyib-corpus-sha256").write_text("parity-fixture\n", encoding="utf-8")
            sample = test_dir / "test_parity_sample.py"
            sample.write_text(PARITY_SAMPLE, encoding="utf-8")

            meta = discover_file_tests(sample, corpus)
            test_ids = [e["id"] for e in meta["entries"]]

            # 1. Run via upstream CPython 3.12 unittest.
            upstream = run_reference_file(
                sample, corpus, "parity-fixture", test_ids, cache_root=root / "cache"
            )

            # 2. Run the exact same unmodified file via our scaffold under CPython 3.12.
            driver_src = generate_driver_source(sample, corpus, meta)
            driver = root / "driver.py"
            driver.write_text(driver_src, encoding="utf-8")
            nonce = secrets.token_hex(6)
            res_file = root / "scaffold_res.jsonl"
            env = {
                k: v
                for k, v in os.environ.items()
                if not k.startswith("PYIB_") and k not in ("PYTHONPATH", "PYTHONHOME", "PYTHONSTARTUP")
            }
            # Put scaffold ahead of stdlib on sys.path via -I? No, PYTHONPATH precedes stdlib under CPython.
            # Run with explicit sys.path prepend so scaffold unittest/test.support win cleanly.
            runner_snippet = (
                f"import sys; sys.path[:0] = [{str(SCAFFOLD_DIR)!r}, {str(test_dir)!r}]; "
                f"import runpy; runpy.run_path({str(driver)!r}, run_name='__main__')"
            )
            env.update(
                PYIB_AUDIT_NONCE=nonce,
                PYIB_AUDIT_RESULT_FILE=str(res_file),
                PYTHONHASHSEED="0",
            )
            proc = subprocess.run(
                [sys.executable, "-c", runner_snippet],
                env=env,
                capture_output=True,
                text=True,
                timeout=30,
            )
            self.assertEqual(proc.returncode, 0, proc.stderr)
            self.assertTrue(res_file.is_file())

            scaffold_records = {}
            for line in res_file.read_text(encoding="utf-8").splitlines():
                rec = json.loads(line)
                scaffold_records[rec["id"]] = rec
            out_by_id, unfinished_out = split_marked_stream(proc.stdout, nonce)
            err_by_id, unfinished_err = split_marked_stream(proc.stderr, nonce)
            self.assertIsNone(unfinished_out)
            self.assertIsNone(unfinished_err)

            self.assertEqual(set(scaffold_records.keys()), set(upstream.keys()))
            for tid in test_ids:
                with self.subTest(test_id=tid):
                    self.assertEqual(scaffold_records[tid]["outcome"], upstream[tid]["outcome"])
                    self.assertEqual(out_by_id.get(tid, ""), upstream[tid]["stdout"])
                    self.assertEqual(err_by_id.get(tid, ""), upstream[tid]["stderr"])


if __name__ == "__main__":
    unittest.main()
