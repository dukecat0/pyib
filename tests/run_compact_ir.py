#!/usr/bin/env python3
"""Exercise compact IR export and the actual optional Goose analysis backend."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from native_toolchain import compiler_command

ROOT = Path(__file__).resolve().parent.parent
PYIB = ROOT / "target/release/pyib"


class CompactIrTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not os.environ.get("PYIB_GOOSE_SNAPSHOT"):
            raise RuntimeError("Run tools/setup_goose_snapshot.sh and source its activation file")
        cls.env = {**os.environ, "PYIB_FRONTEND": "source-only"}
        for key in ("PYIB_TIMINGS", "PYIB_EMIT_IR", "PYIB_STRICT"):
            cls.env.pop(key, None)

    def run_pyib(self, *args, env=None):
        return subprocess.run([str(PYIB), *map(str, args)], env={**self.env, **(env or {})},
                              capture_output=True, timeout=60)

    def export(self, directory, source="print('must not execute')\n"):
        script = Path(directory) / "input.py"
        output = Path(directory) / "input.pysnap"
        script.write_text(source)
        result = self.run_pyib("--ir-snapshot", script, output)
        self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"", b""))
        self.assertTrue(output.read_bytes().startswith(b"PYIBSNAP"))
        return output

    def test_export_and_analysis_parity(self):
        source = '''
class Box:
    def __init__(self, value):
        self.value = value
def g(n):
    for i in range(n):
        yield i
def divide(n):
    try:
        return 42 // n
    except ZeroDivisionError:
        return 0
print(Box(divide(2)).value, sum(g(10)))
'''
        with tempfile.TemporaryDirectory() as directory:
            path = self.export(directory, source)
            Path(directory, "input.py").unlink()
            for passes in (1, 10):
                results = []
                for backend in ("rust", "goose"):
                    actual = self.run_pyib(f"--ir-analyze={backend}", path, "--passes", passes)
                    self.assertEqual((actual.returncode, actual.stderr), (0, b""))
                    row = json.loads(actual.stdout)
                    self.assertEqual(row.pop("backend"), backend)
                    self.assertGreater(row["instructions"], 0)
                    self.assertEqual(sum(row["histogram"].values()), passes * row["instructions"])
                    results.append(row)
                self.assertEqual(*results)

    def test_default_analysis_uses_rust_without_goose(self):
        with tempfile.TemporaryDirectory() as directory:
            path = self.export(directory)
            result = self.run_pyib("--ir-analyze", path, env={"PYIB_GOOSE_SNAPSHOT": "/absent.so"})
            self.assertEqual((result.returncode, result.stderr), (0, b""))
            self.assertEqual(json.loads(result.stdout)["backend"], "rust")

    def test_missing_library_is_an_error_without_fallback(self):
        with tempfile.TemporaryDirectory() as directory:
            path = self.export(directory)
            result = self.run_pyib("--ir-analyze=goose", path, env={"PYIB_GOOSE_SNAPSHOT": "/absent.so"})
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, b"")
            self.assertIn(b"cannot load Goose snapshot library", result.stderr)

    def test_schema_mismatch_rejected_before_initialization(self):
        with tempfile.TemporaryDirectory() as directory:
            path = self.export(directory)
            source = Path(directory, "wrong.c")
            source.write_text('int pyib_snapshot_abi(void) { return 1; }\n'
                              'const char *pyib_snapshot_schema_fingerprint(void) { return "wrong"; }\n')
            library = Path(directory, "wrong.so")
            subprocess.run([*compiler_command(os.environ.get("PYIB_GOOSE_CC", os.environ.get("CC", "clang"))),
                            "-shared", "-fPIC", source, "-o", library],
                           check=True, capture_output=True, timeout=30)
            result = self.run_pyib("--ir-analyze=goose", path, env={"PYIB_GOOSE_SNAPSHOT": str(library)})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b"ABI/schema mismatch", result.stderr)
            self.assertEqual(result.stdout, b"")

    def test_corrupt_envelopes_fail_before_loading_backend(self):
        with tempfile.TemporaryDirectory() as directory:
            path = self.export(directory)
            original = path.read_bytes()
            for offset, error in ((8, b"Version"), (12, b"Schema"), (44, b"Context"), (95, b"Integrity")):
                changed = bytearray(original)
                changed[offset] ^= 1
                path.write_bytes(changed)
                for backend in ("rust", "goose"):
                    with self.subTest(offset=offset, backend=backend):
                        result = self.run_pyib(f"--ir-analyze={backend}", path, env={"PYIB_GOOSE_SNAPSHOT": "/absent.so"})
                        self.assertNotEqual(result.returncode, 0)
                        self.assertEqual(result.stdout, b"")
                        self.assertIn(error, result.stderr)
            path.write_bytes(original[:-1])
            self.assertNotEqual(self.run_pyib("--ir-analyze", path).returncode, 0)

    def test_oversized_input_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory, "oversized.pysnap")
            with path.open("wb") as stream:
                stream.truncate(96 + 16 * 1024 * 1024 * 5 + 1)
            result = self.run_pyib("--ir-analyze=goose", path, env={"PYIB_GOOSE_SNAPSHOT": "/absent.so"})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b"Limit", result.stderr)

    def test_bad_arguments_and_source_errors(self):
        for args in (("--ir-analyze=bad", "missing"), ("--ir-snapshot",),
                     ("--ir-analyze", "missing", "--passes", "0"),
                     ("--ir-analyze", "missing", "--passes", "10001"),
                     ("--ir-analyze", "missing", "--passes", "NaN"),
                     ("--ir-analyze", "missing", "--passes", "2", "extra")):
            with self.subTest(args=args):
                result = self.run_pyib(*args)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(result.stdout, b"")
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory, "broken.py")
            output = Path(directory, "broken.pysnap")
            source.write_text("def broken(\n")
            self.assertNotEqual(self.run_pyib("--ir-snapshot", source, output).returncode, 0)
            self.assertFalse(output.exists())

    def test_export_never_overwrites_source(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory, "input.py")
            source.write_text("print(42)\n")
            self.assertNotEqual(self.run_pyib("--ir-snapshot", source, source).returncode, 0)
            self.assertEqual(source.read_text(), "print(42)\n")
            alias = Path(directory, "alias.pysnap")
            os.link(source, alias)
            self.assertNotEqual(self.run_pyib("--ir-snapshot", source, alias).returncode, 0)
            self.assertEqual(source.read_text(), "print(42)\n")

    def test_normal_jit_remains_available_without_goose(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory, "input.py")
            source.write_text("print(42)\n")
            result = self.run_pyib("--jit", source, env={"PYIB_GOOSE_SNAPSHOT": "/absent.so"})
            self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"42\n", b""))


if __name__ == "__main__":
    unittest.main()
