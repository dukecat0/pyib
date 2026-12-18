#!/usr/bin/env python3
"""Dictionary mutation through an unsettled object attribute, in native modes.

Run against a preserved compiler with PYIB_TEST_BINARY=/path/to/pyib.
PYIB_TEST_MODES=bitcode narrows the normal AOT/archive/bitcode matrix.
"""
from __future__ import annotations

import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent
PYIB = Path(os.environ.get("PYIB_TEST_BINARY", ROOT / "target/release/pyib"))
SCRATCH = Path(os.environ.get("TMPDIR", ROOT / "tests/.pyib_artifacts"))


class DictionaryObjectUpdateTests(unittest.TestCase):
    def check_native(self, script):
        env = dict(os.environ, PYIB_PYTHON=os.environ.get("PYIB_PYTHON") or sys.executable,
                   PYIB_STRICT="1")
        for key in ("PYIB_FRONTEND", "PYIB_JIT_BITCODE", "PYIB_NO_BITCODE", "PYIB_NO_OPT",
                    "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_EMIT_IR", "PYIB_TIMINGS"):
            env.pop(key, None)
        expected = subprocess.run([sys.executable, str(script)], cwd=ROOT, env=env,
                                  capture_output=True, timeout=120)
        self.assertEqual(expected.returncode, 0, expected.stderr)
        SCRATCH.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="pyib-dict-objects-", dir=SCRATCH) as directory:
            for frontend in ("bytecode", "source-only"):
                for generic in (False, True):
                    for no_opt in (False, True):
                        selected = dict(env, PYIB_FRONTEND=frontend)
                        if generic:
                            selected["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
                        if no_opt:
                            selected["PYIB_NO_OPT"] = "1"
                        # A PYIB_SANITIZE=1 build has no JIT: its runtime is not bitcode.
                        default_modes = "aot" if os.environ.get("PYIB_SANITIZE") == "1" else "aot,archive,bitcode"
                        for mode in os.environ.get("PYIB_TEST_MODES", default_modes).split(","):
                            with self.subTest(frontend=frontend, generic=generic, no_opt=no_opt, mode=mode):
                                settings = dict(selected)
                                if mode == "aot":
                                    binary = Path(directory) / "program"
                                    built = subprocess.run([str(PYIB), str(script), str(binary)],
                                                           cwd=ROOT, env=settings, capture_output=True, timeout=120)
                                    self.assertEqual(built.returncode, 0, built.stderr)
                                    if no_opt and script.name == "dict_updates_objects.py":
                                        llvm = binary.with_suffix(".ll").read_text()
                                        body = re.search(r"^define[^\n]*@py_fn___main___MovingValue___add__\([^\n]*\) \{\n(.*?)^}",
                                                         llvm, re.M | re.S)
                                        self.assertIsNotNone(body, "the mutating operator must be emitted")
                                        assert body is not None
                                        self.assertIn("call void @pyib_dict_remove_at(", body.group(1))
                                        # The class guard must keep the successful
                                        # read's entry out of the later store.
                                        self.assertNotIn("dict_update_id", llvm)
                                    command = [str(binary)]
                                else:
                                    self.assertIn(mode, ("archive", "bitcode"))
                                    settings["PYIB_NO_BITCODE" if mode == "archive" else "PYIB_JIT_BITCODE"] = "1"
                                    command = [str(PYIB), "--jit", str(script)]
                                actual = subprocess.run(command, cwd=ROOT, env=settings,
                                                        capture_output=True, timeout=120)
                                self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                                 (expected.returncode, expected.stdout, expected.stderr))

    def test_operator_mutation_removes_the_entry_before_assignment(self):
        self.check_native(ROOT / "tests/cases/dict_updates_objects.py")

    def test_unknown_pop_dispatches_dictionary_and_list_handles(self):
        self.check_native(ROOT / "tests/cases/dict_pop_dynamic.py")


if __name__ == "__main__":
    unittest.main()
