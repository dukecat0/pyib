"""End-to-end tests for cpython-gate, cpython-audit, and pyib across all 4 configs."""
from __future__ import annotations

import json
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / "tests/checks/cpython_compat.py"
PYIB = Path(os.environ.get("PYIB_TEST_BINARY", str(ROOT / "target/release/pyib")))


def _build_synthetic_corpus(corpus: Path) -> None:
    (corpus / "Lib/test").mkdir(parents=True)
    (corpus / "Lib/unittest").mkdir(parents=True)
    (corpus / "Lib/test/support").mkdir(parents=True)
    (corpus / ".pyib-corpus-sha256").write_text("synthetic-corpus-v1\n", encoding="utf-8")

    # Minimal upstream framework files for framework-readiness testing:
    # one compiles strictly ("ready"), one uses an unsupported feature ("blocked").
    (corpus / "Lib/unittest/__init__.py").write_text("READY = 1\n", encoding="utf-8")
    (corpus / "Lib/unittest/blocked_mod.py").write_text(
        "class Meta(type):\n    pass\nclass Bad(metaclass=(lambda: Meta)()):\n    pass\n",
        encoding="utf-8",
    )
    (corpus / "Lib/test/support/__init__.py").write_text("SUPPORT_READY = 1\n", encoding="utf-8")

    # 1. Whole-module test file covering:
    #    - native pass with normalized stdout/stderr (memory addr, path, timing)
    #    - out_of_scope via check_impl_detail() (works in both bytecode and source-only)
    #    - non-implementation unexpected skip under pyib (gap!)
    #    - platform skip via disabled regrtest resource (support.requires('network'))
    #    - non-strict trap isolation (eval() traps in one sibling test without blocking others)
    (corpus / "Lib/test/test_whole.py").write_text(
        "import sys\n"
        "import unittest\n"
        "from test import support\n"
        "\n"
        "class WholeCases(unittest.TestCase):\n"
        "    def setUp(self):\n"
        "        self.base = 40\n"
        "\n"
        "    def test_native_pass(self):\n"
        "        print('ok', self.base + 2, 'at 0x1234abcd in 0.42s')\n"
        "        self.assertEqual(self.base + 2, 42)\n"
        "\n"
        "    def test_impl_name_guard(self):\n"
        "        if not support.check_impl_detail():\n"
        "            self.skipTest('implementation detail specific to cpython')\n"
        "        self.assertEqual(sys.implementation.name, 'cpython')\n"
        "\n"
        "    def test_unexpected_pyib_skip(self):\n"
        "        if sys.implementation.name == 'pyib':\n"
        "            self.skipTest('non-implementation skip must be a gap')\n"
        "        self.assertEqual(1, 1)\n"
        "\n"
        "    def test_disabled_resource(self):\n"
        "        support.requires('network')\n"
        "        self.assertEqual(1, 1)\n"
        "\n"
        "    def test_trapping_sibling(self):\n"
        "        self.assertEqual(eval('2 + 2'), 4)\n"
        "\n"
        "    def test_after_trap(self):\n"
        "        self.assertEqual(self.base, 40)\n"
        "\n"
        "    def test_output_mismatch(self):\n"
        "        print(sys.implementation.name)\n"
        "        self.assertTrue(True)\n",
        encoding="utf-8",
    )

    # 2. Bytecode-only whole-module file with a construct source-only still refuses
    #    (nested class inside a function), so bytecode runs whole-module while
    #    source-only falls back to strict probe!
    (corpus / "Lib/test/test_mixed.py").write_text(
        "import sys\n"
        "import unittest\n"
        "from test.support import cpython_only\n"
        "\n"
        "def _nested_class_helper():\n"
        "    class Inner:\n"
        "        pass\n"
        "    return Inner\n"
        "\n"
        "class MixedCases(unittest.TestCase):\n"
        "    def test_probe_eligible(self):\n"
        "        self.assertEqual(2 + 3, 5)\n"
        "\n"
        "    @cpython_only\n"
        "    def test_decorated_oos(self):\n"
        "        self.assertEqual(sys.implementation.name, 'cpython')\n",
        encoding="utf-8",
    )

    # 3. File whose whole-module compilation fails in BOTH frontends (module-level unsupported
    #    construct), so strict probe fallback handles eligible methods.
    (corpus / "Lib/test/test_probe_only.py").write_text(
        "import unittest\n"
        "\n"
        "class Meta(type):\n"
        "    pass\n"
        "class Helper(metaclass=(lambda: Meta)()):\n"
        "    pass\n"
        "\n"
        "class ProbeOnlyCases(unittest.TestCase):\n"
        "    def test_simple_probe(self):\n"
        "        self.assertEqual(6 * 7, 42)\n",
        encoding="utf-8",
    )


@unittest.skipUnless(
    PYIB.exists() and sys.version_info[:2] == (3, 12) and os.name == "posix",
    "requires a built pyib binary and CPython 3.12 on POSIX",
)
class EndToEndGateAndAuditTests(unittest.TestCase):
    def test_sys_implementation_identity_all_four_configs(self):
        with tempfile.TemporaryDirectory(prefix="pyib-sys-impl-") as td:
            root = Path(td)
            script = root / "check_impl.py"
            script.write_text(
                "import sys\n"
                "print(sys.implementation.name)\n"
                "print(sys.implementation.cache_tag)\n"
                "print(sys.implementation.version)\n"
                "print(sys.implementation.hexversion)\n",
                encoding="utf-8",
            )
            expected = "pyib\nNone\n(3, 12, 3, 'final', 0)\n51119088\n"
            for frontend in ("bytecode", "source-only"):
                env = dict(
                    os.environ,
                    PYIB_FRONTEND=frontend,
                    PYIB_STRICT="1",
                    PYIB_PYTHON=sys.executable,
                )
                with self.subTest(frontend=frontend):
                    binary = root / f"impl_{frontend}"
                    built = subprocess.run(
                        [str(PYIB), str(script), str(binary)],
                        env=env,
                        capture_output=True,
                        text=True,
                        timeout=60,
                    )
                    self.assertEqual(built.returncode, 0, built.stderr)
                    aot = subprocess.run([str(binary)], capture_output=True, text=True, timeout=15)
                    self.assertEqual((aot.returncode, aot.stdout, aot.stderr), (0, expected, ""))
                    if os.environ.get("PYIB_SANITIZE") != "1":
                        jit = subprocess.run(
                            [str(PYIB), "--jit", str(script)],
                            env=env,
                            capture_output=True,
                            text=True,
                            timeout=60,
                        )
                        self.assertEqual((jit.returncode, jit.stdout, jit.stderr), (0, expected, ""))

    def test_missing_cache_guidance_and_non_312_rejection(self):
        with tempfile.TemporaryDirectory(prefix="pyib-gate-errors-") as td:
            root = Path(td)
            missing = root / "no_such_corpus"
            proc = subprocess.run(
                [sys.executable, str(CLI), "gate", "--corpus", str(missing)],
                capture_output=True,
                text=True,
                timeout=30,
            )
            self.assertNotEqual(proc.returncode, 0)
            self.assertIn("cpython-fetch", proc.stderr)

            # Simulate non-3.12 interpreter check via require_cpython_312 in a subprocess.
            non312 = subprocess.run(
                [
                    sys.executable,
                    "-c",
                    (
                        "import sys; sys.path.insert(0, "
                        f"{str(ROOT)!r}); "
                        "from tests.cpython_audit import corpus; "
                        "sys.version_info = (3, 13, 0, 'final', 0); "
                        "corpus.require_cpython_312()"
                    ),
                ],
                capture_output=True,
                text=True,
                timeout=15,
            )
            self.assertNotEqual(non312.returncode, 0)
            self.assertIn("CPython 3.12", non312.stderr)

    @unittest.skipIf(os.environ.get("PYIB_SANITIZE") == "1", "JIT unavailable under PYIB_SANITIZE=1")
    def test_gate_audit_classification_ratchet_and_regression(self):
        with tempfile.TemporaryDirectory(prefix="pyib-e2e-audit-") as td:
            root = Path(td)
            corpus = root / "corpus"
            cache_dir = root / "cache"
            baseline_dir = root / "baselines"
            baseline_dir.mkdir()
            _build_synthetic_corpus(corpus)

            # 1. Run audit across all 4 configs + framework readiness.
            summary_path = root / "audit_summary.json"
            audit_proc = subprocess.run(
                [
                    sys.executable,
                    str(CLI),
                    "audit",
                    "--corpus",
                    str(corpus),
                    "--pyib",
                    str(PYIB),
                    "--cache-dir",
                    str(cache_dir),
                    "--summary",
                    str(summary_path),
                    "--modules",
                    "all",
                    "--jobs",
                    "2",
                ],
                capture_output=True,
                text=True,
                timeout=180,
            )
            self.assertEqual(audit_proc.returncode, 0, audit_proc.stderr)
            summary = json.loads(summary_path.read_text(encoding="utf-8"))
            audit_tests = json.loads((cache_dir / "audit_tests.json").read_text(encoding="utf-8"))

            # Verify whole-module native passes + trap isolation recovery (test_after_trap passed!).
            self.assertIn("Lib.test.test_whole.WholeCases.test_native_pass", summary["eligible_for_baseline"]["bytecode"])
            self.assertIn("Lib.test.test_whole.WholeCases.test_native_pass", summary["eligible_for_baseline"]["source"])
            self.assertIn("Lib.test.test_whole.WholeCases.test_after_trap", summary["eligible_for_baseline"]["bytecode"])
            self.assertIn("Lib.test.test_whole.WholeCases.test_after_trap", summary["eligible_for_baseline"]["source"])

            # Verify trapping sibling was isolated as runtime_unsupported, NOT a pass.
            trap_rec = audit_tests["Lib.test.test_whole.WholeCases.test_trapping_sibling"]
            for cfg in ("bytecode_aot", "bytecode_jit", "source_aot", "source_jit"):
                self.assertEqual(trap_rec["configs"][cfg]["status"], "runtime_unsupported")
                self.assertEqual(trap_rec["configs"][cfg]["source"], "whole_module")

            # Verify out_of_scope classification for both check_impl_detail and @cpython_only.
            self.assertIn("Lib.test.test_whole.WholeCases.test_impl_name_guard", summary["out_of_scope"])
            self.assertEqual(
                audit_tests["Lib.test.test_mixed.MixedCases.test_decorated_oos"]["configs"]["bytecode_aot"]["status"],
                "out_of_scope",
            )

            # Verify non-impl skip under pyib is a gap, NOT a pass or out_of_scope.
            gap_rec = audit_tests["Lib.test.test_whole.WholeCases.test_unexpected_pyib_skip"]
            for cfg in ("bytecode_aot", "bytecode_jit", "source_aot", "source_jit"):
                self.assertEqual(gap_rec["configs"][cfg]["status"], "gap_unexpected_skip")

            # Verify disabled regrtest resource is platform_skip (excluded from native passes).
            res_rec = audit_tests["Lib.test.test_whole.WholeCases.test_disabled_resource"]
            self.assertEqual(res_rec["configs"]["bytecode_aot"]["status"], "platform_skip")
            self.assertNotIn("Lib.test.test_whole.WholeCases.test_disabled_resource", summary["eligible_for_baseline"]["bytecode"])

            # Verify real output mismatch fails (not masked by global normalizer).
            mismatch_rec = audit_tests["Lib.test.test_whole.WholeCases.test_output_mismatch"]
            self.assertEqual(mismatch_rec["configs"]["bytecode_aot"]["status"], "behavior_mismatch")

            # Verify strict probe fallback for test_probe_only (where whole-module failed).
            probe_rec = audit_tests["Lib.test.test_probe_only.ProbeOnlyCases.test_simple_probe"]
            self.assertEqual(probe_rec["configs"]["bytecode_aot"]["status"], "native_pass")
            self.assertEqual(probe_rec["configs"]["bytecode_aot"]["source"], "probe")
            self.assertEqual(probe_rec["configs"]["source_aot"]["status"], "native_pass")
            self.assertEqual(probe_rec["configs"]["source_aot"]["source"], "probe")

            # Verify whole-module precedence: test_mixed ran whole-module in bytecode (source=whole_module),
            # while falling back to probe in source-only (source=probe).
            mixed_rec = audit_tests["Lib.test.test_mixed.MixedCases.test_probe_eligible"]
            self.assertEqual(mixed_rec["configs"]["bytecode_aot"]["source"], "whole_module")
            self.assertEqual(mixed_rec["configs"]["source_aot"]["source"], "probe")

            # Verify framework readiness distinguishes ready vs blocked upstream modules.
            fw_by_mod = {item["module"]: item for item in summary["framework_readiness"]}
            self.assertEqual(fw_by_mod["unittest"]["status"], "ready")
            self.assertEqual(fw_by_mod["test.support"]["status"], "ready")
            self.assertEqual(fw_by_mod["unittest.blocked_mod"]["status"], "blocked")
            self.assertTrue(fw_by_mod["unittest.blocked_mod"]["frontends"]["bytecode"]["reason"])

            # 2. Gate without --update-baseline succeeds while listing new passes, without writing files.
            gate_json = root / "gate1.json"
            gate1 = subprocess.run(
                [
                    sys.executable,
                    str(CLI),
                    "gate",
                    "--corpus",
                    str(corpus),
                    "--pyib",
                    str(PYIB),
                    "--baseline-dir",
                    str(baseline_dir),
                    "--cache-dir",
                    str(cache_dir),
                    "--modules",
                    "test_whole,test_probe_only",
                    "--json",
                    str(gate_json),
                    "--jobs",
                    "2",
                ],
                capture_output=True,
                text=True,
                timeout=120,
            )
            self.assertEqual(gate1.returncode, 0, gate1.stderr)
            self.assertFalse((baseline_dir / "baseline_bytecode.txt").exists())
            self.assertIn("new bytecode native passes", gate1.stdout)

            # 3. Gate WITH --update-baseline writes sorted plain-text baselines.
            gate2 = subprocess.run(
                [
                    sys.executable,
                    str(CLI),
                    "gate",
                    "--corpus",
                    str(corpus),
                    "--pyib",
                    str(PYIB),
                    "--baseline-dir",
                    str(baseline_dir),
                    "--cache-dir",
                    str(cache_dir),
                    "--modules",
                    "test_whole,test_probe_only",
                    "--update-baseline",
                    "--jobs",
                    "2",
                ],
                capture_output=True,
                text=True,
                timeout=120,
            )
            self.assertEqual(gate2.returncode, 0, gate2.stderr)
            bc_lines = (baseline_dir / "baseline_bytecode.txt").read_text(encoding="utf-8").splitlines()
            src_lines = (baseline_dir / "baseline_source.txt").read_text(encoding="utf-8").splitlines()
            self.assertEqual(bc_lines, sorted(bc_lines))
            self.assertEqual(src_lines, sorted(src_lines))
            self.assertIn("Lib.test.test_whole.WholeCases.test_native_pass", bc_lines)
            self.assertIn("Lib.test.test_whole.WholeCases.test_after_trap", src_lines)

            # 4. Platform-skip in baseline is ignored by gate (still exits 0).
            (baseline_dir / "baseline_bytecode.txt").write_text(
                "\n".join(sorted([*bc_lines, "Lib.test.test_whole.WholeCases.test_disabled_resource"])) + "\n",
                encoding="utf-8",
            )
            gate_skip = subprocess.run(
                [
                    sys.executable,
                    str(CLI),
                    "gate",
                    "--corpus",
                    str(corpus),
                    "--pyib",
                    str(PYIB),
                    "--baseline-dir",
                    str(baseline_dir),
                    "--cache-dir",
                    str(cache_dir),
                    "--jobs",
                    "2",
                ],
                capture_output=True,
                text=True,
                timeout=120,
            )
            self.assertEqual(gate_skip.returncode, 0, gate_skip.stderr)

            # 5. Baseline regression (adding trapping sibling or mismatch to baseline) fails gate!
            (baseline_dir / "baseline_bytecode.txt").write_text(
                "\n".join(sorted([*bc_lines, "Lib.test.test_whole.WholeCases.test_trapping_sibling"])) + "\n",
                encoding="utf-8",
            )
            gate_reg = subprocess.run(
                [
                    sys.executable,
                    str(CLI),
                    "gate",
                    "--corpus",
                    str(corpus),
                    "--pyib",
                    str(PYIB),
                    "--baseline-dir",
                    str(baseline_dir),
                    "--cache-dir",
                    str(cache_dir),
                    "--jobs",
                    "2",
                ],
                capture_output=True,
                text=True,
                timeout=120,
            )
            self.assertEqual(gate_reg.returncode, 1)
            self.assertIn("REGRESSIONS in bytecode", gate_reg.stderr)
            self.assertIn("test_trapping_sibling", gate_reg.stderr)


if __name__ == "__main__":
    unittest.main()
