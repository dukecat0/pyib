#!/usr/bin/env python3
"""Actual AOT/JIT, source eligibility, collector lifetime and plugin checks."""

import os
import re
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

NOTES = re.compile(
    rb"note: [^\n]+ allocated in [^\n]+ \(offset [0-9]+\) escapes the enclosing loop\n      requires a collection safepoint to avoid memory growth\n"
)
ROOT = Path(__file__).resolve().parent.parent
PYIB = ROOT / "target/release/pyib"


class OwnedBatchTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not os.environ.get("PYIB_GOOSE_BATCH_LIBRARY"):
            raise RuntimeError("source tools/setup_goose_batches.sh activation")
        cls.temp = tempfile.TemporaryDirectory(prefix="pyib-owned-batches-")
        cls.root = Path(cls.temp.name)
        cls.native = cls.root / "native"
        cls.env = {**os.environ, "PYIB_FRONTEND": "source-only"}
        for flag in (
            "PYIB_TIMINGS",
            "PYIB_EMIT_IR",
            "PYIB_OWNED_BATCHES",
            "PYIB_GC_STRESS",
            "PYIB_JIT_BITCODE",
            "PYIB_NO_BITCODE",
            "PYIB_NO_OPT",
            "PYIB_DISABLE_NEW_OPTIMIZATIONS",
        ):
            cls.env.pop(flag, None)
        sources = sorted((ROOT / "runtime").glob("*.c"))
        cls.native_env = {}
        compiler = ["clang", "-O2", "-flto"]
        if os.environ.get("PYIB_OWNED_BATCH_SANITIZE") == "1":
            compiler = [
                "gcc",
                "-O1",
                "-g",
                "-fsanitize=address,undefined",
                "-fno-omit-frame-pointer",
            ]
            generated = Path(os.environ["PYIB_GOOSE_BATCH_LIBRARY"]).resolve().parent
            sanitized = cls.root / "sanitized-goose.so"
            subprocess.run(
                [
                    *compiler,
                    "-fPIC",
                    "-shared",
                    str(generated / "owned_batches.c"),
                    str(ROOT / "runtime/goose/owned_batches_abi.c"),
                    "-I",
                    str(generated),
                    "-lm",
                    "-ldl",
                    "-pthread",
                    "-o",
                    str(sanitized),
                ],
                capture_output=True,
                check=True,
                timeout=120,
            )
            cls.native_env = {
                "PYIB_GOOSE_BATCH_LIBRARY": str(sanitized),
                "ASAN_OPTIONS": "detect_leaks=0:abort_on_error=1",
                "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
            }
        subprocess.run(
            [
                *compiler,
                "-I",
                str(ROOT / "runtime"),
                str(ROOT / "tests/owned_batch_runtime.c"),
                *map(str, sources),
                "-lm",
                "-ldl",
                "-pthread",
                "-o",
                str(cls.native),
            ],
            capture_output=True,
            check=True,
            timeout=120,
        )

    @classmethod
    def tearDownClass(cls):
        cls.temp.cleanup()

    def command(self, args, env=None):
        return subprocess.run(
            list(map(str, args)),
            env={**self.env, **(env or {})},
            capture_output=True,
            timeout=90,
        )

    def parity(self, source, backends=("c", "goose"), modes=("aot", "jit"), flags=None):
        with tempfile.TemporaryDirectory(dir=self.root) as directory:
            path = Path(directory) / "input.py"
            path.write_text(source)
            expected = self.command([sys.executable, path])
            self.assertEqual(expected.returncode, 0, expected.stderr)
            for backend in backends:
                for mode in modes:
                    with self.subTest(backend=backend, mode=mode):
                        env = {"PYIB_OWNED_BATCHES": backend, **(flags or {})}
                        if mode == "jit":
                            actual = self.command([PYIB, "--jit", path], env)
                        else:
                            binary = Path(directory) / "native"
                            built = self.command([PYIB, path, binary], env)
                            self.assertEqual(built.returncode, 0, built.stderr)
                            actual = self.command([binary], env)
                        self.assertEqual(
                            (
                                actual.returncode,
                                actual.stdout,
                                NOTES.sub(b"", actual.stderr),
                            ),
                            (expected.returncode, expected.stdout, expected.stderr),
                        )

    def test_formatted_strings_unicode_nul_and_empty(self):
        self.parity("""
def make(n):
    return 'é|'.join([f'item{i:012d}🙂\\0' for i in range(n)])
for n in [-1,0,1,30,1000]:
    result=make(n)
    print(len(result),repr(result[:35]),repr(result[-35:]))
""")

    def test_nested_batches_and_filter_order(self):
        self.parity("""
seen=[]
def mark(i):
    seen.append(i)
    return i
result='|'.join([f'x{",".join([f"y{j}" for j in range(i)])}' for i in range(8) if mark(i)%2==0])
print(result,seen)
print('é'.join([f'x{i}:{j}' for i in range(5) for j in range(i) if j%2==0]))
""")

    def test_aliases_and_comp_scope(self):
        self.parity("""
i=99
shared=[42]
def read(i):
    shared.append(i)
    return shared[0]
print('|'.join([f'x{read(i)}' for i in range(5)]))
print(i,shared)
""")

    def test_exception_during_build_and_following_batches(self):
        self.parity(
            """
for r in range(40):
    try:
        text='|'.join([f'x{10//i}' for i in [2,1,0,3]])
    except ZeroDivisionError:
        pass
print('|'.join([f'ok{i}' for i in range(10)]))
""",
            flags={"PYIB_GC_STRESS": "1"},
        )

    def test_gc_stress_both_runtime_linkages(self):
        for env in ({"PYIB_NO_BITCODE": "1"}, {"PYIB_JIT_BITCODE": "1"}):
            self.parity(
                "print(len('|'.join([f'item{i:08d}' for i in range(3000)])))\n",
                flags={**env, "PYIB_GC_STRESS": "1"},
            )

    def test_non_candidates_keep_ordinary_lists(self):
        self.parity(
            """
class Joiner:
    def join(self,values):
        values.append('added')
        return len(values)
print(Joiner().join([f'x{i}' for i in range(3)]))
items=[f'x{i}' for i in range(3)]
print('|'.join(items),items)
print('|'.join([f'{i}' for i in range(3)]))
""",
            flags={"PYIB_GOOSE_BATCH_LIBRARY": "/no/such/library.so"},
        )

    def test_bytecode_frontend_keeps_default_path(self):
        self.parity(
            "print('|'.join([f'x{i}' for i in range(4)]))\n",
            flags={
                "PYIB_FRONTEND": "bytecode",
                "PYIB_GOOSE_BATCH_LIBRARY": "/no/such/library.so",
            },
        )

    def test_c_backend_needs_no_goose(self):
        self.parity(
            "print('|'.join([f'x{i}' for i in range(4)]))\n",
            backends=("c",),
            flags={"PYIB_GOOSE_BATCH_LIBRARY": "/no/such/library.so"},
        )

    def test_missing_goose_is_an_error(self):
        path = self.root / "missing.py"
        path.write_text("print('|'.join([f'x{i}' for i in range(3)]))\n")
        result = self.command(
            [PYIB, "--jit", path],
            {
                "PYIB_OWNED_BATCHES": "goose",
                "PYIB_GOOSE_BATCH_LIBRARY": "/no/such/library.so",
            },
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"cannot load Goose library", result.stderr)
        self.assertEqual(result.stdout, b"")

    def test_wrong_abi_rejected_before_initialization(self):
        source = self.root / "abi.c"
        source.write_text("int pyib_owned_batch_abi(void){return 0;}\n")
        library = self.root / "wrong.so"
        subprocess.run(
            ["clang", "-shared", "-fPIC", str(source), "-o", str(library)],
            check=True,
            capture_output=True,
        )
        path = self.root / "abi.py"
        path.write_text("print('|'.join([f'x{i}' for i in range(3)]))\n")
        result = self.command(
            [PYIB, "--jit", path],
            {"PYIB_OWNED_BATCHES": "goose", "PYIB_GOOSE_BATCH_LIBRARY": str(library)},
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"ABI mismatch", result.stderr)
        self.assertEqual(result.stdout, b"")

    def test_collector_owns_buffers_and_copies(self):
        for backend in ("0", "1"):
            result = self.command([self.native, backend], self.native_env)
            self.assertEqual(
                (result.returncode, result.stdout, result.stderr),
                (0, b"owned batch lifetimes ok\n", b""),
            )

    def test_foreign_thread_is_rejected(self):
        result = self.command([self.native, "1", "thread"], self.native_env)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"initialization thread", result.stderr)

    def test_optimization_levels(self):
        self.parity(
            "print('|'.join([f'x{i}' for i in range(30)]))\n",
            flags={"PYIB_NO_OPT": "1", "PYIB_DISABLE_NEW_OPTIMIZATIONS": "1"},
        )

    def test_ir_records_only_eligible_specialization(self):
        for eligible, body in ((True, "f'x{i}'"), (False, "f'{i}'")):
            path = self.root / "ir.py"
            path.write_text(f"print('|'.join([{body} for i in range(3)]))\n")
            binary = self.root / "ir-program"
            result = self.command(
                [PYIB, path, binary], {"PYIB_OWNED_BATCHES": "c", "PYIB_EMIT_IR": "1"}
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(
                "$pyib.owned_append" in binary.with_suffix(".ir").read_text(), eligible
            )

    def test_invalid_backend(self):
        result = self.command([PYIB, "--help"], {"PYIB_OWNED_BATCHES": "invalid"})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"PYIB_OWNED_BATCHES", result.stderr)


if __name__ == "__main__":
    unittest.main()
