#!/usr/bin/env python3
"""JIT execution parity, runtime linking, CLI arguments and exit behavior.

Run after cargo build --release. Also run by the differential harness. Every
program gets its own process: runtime tables and exit() belong to that process.
"""
from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from suite_selection import resolve_case

ROOT = Path(__file__).resolve().parents[2]
PYIB = ROOT / "target" / "release" / "pyib"
FIXTURES = (
    "architecture_contracts.py",
    "architecture_analysis.py",
    "numeric_edges.py",
    "bigint_literals.py",
    "bigint_gc.py",
    "bigint_arithmetic.py",
    "bigint_divmod.py",
    "bigint_divmod_errors.py",
    "dict_iteration_edges.py",
    "source_dict_literals.py",
    "function.py",
    "nested_functions.py",
    "generators.py",
    "container_equality.py",
    "dict_updates.py",
    "dict_updates_objects.py",
    "strings_utf8.py",
    "string_affixes.py",
    "string_features.py",
    "string_limits.py",
    "list_index_bounds.py",
    "string_feature_dispatch.py",
    "inheritance.py",
    "exceptions_custom.py",
    "exceptions_control.py",
    "recursive_repr.py",
    "range_repr.py",
    "reraise_state.py",
    "collector_roots.py",
    "function_gc.py",
    "function_gc_native.py",
    "native_list_loops.py",
    "sort_simd_numeric.py",
    "enum_simple.py",
    "complex_numbers.py",
    "stdlib_statistics.py",
    "stdlib_readline.py",
    "numpy_arrays.py",
    "numpy_ufuncs.py",
    "numpy_options.py",
    "numpy_dtypes.py",
    "numpy_binary.py",
    "numpy_reductions.py",
    "numpy_ndim.py",
    "numpy_join.py",
    "numpy_matmul.py",
    "numpy_blas.py",
    "numpy_allocation_gc.py",
    "numpy_fusion.py",
    "re_module.py",
    "sys_argv_time.py",
    "terminal_streams.py",
    "property_setters.py",
    "builtin_type_values.py",
    "string_subclasses.py",
    "keyword_defaults.py",
    "class_defaults.py",
    "method_decorators.py",
    "overloads.py",
    "named_tuples.py",
    "namedtuple_methods.py",
    "namedtuple_protocols.py",
    "namedtuple_protocol_mutation.py",
    "dataclass_init.py",
    "dataclass_factories.py",
    "dataclass_inheritance.py",
    "thread_local.py",
    "test_argparse.py",
    "imports/main.py",
    "imports_package/main.py",
    "exit_function.py",
)


def run(args, cwd=ROOT, env=None, input=None):
    return subprocess.run(
        args, cwd=cwd, env=env, input=input, capture_output=True, timeout=60,
    )


def result(proc):
    return proc.returncode, proc.stdout, proc.stderr


class JitTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not PYIB.exists():
            raise RuntimeError("Run cargo build --release first")
        cls.env = dict(os.environ)
        for key in ("PYIB_EMIT_IR", "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_GC_STRESS"):
            cls.env.pop(key, None)
        cls.env.update(PYIB_FRONTEND="bytecode", PYIB_CLANG="/no/such/clang",
                       PYIB_PYTHON=os.environ.get("PYIB_PYTHON") or sys.executable)
        with tempfile.TemporaryDirectory(prefix="pyib-jit-") as directory:
            script = Path(directory) / "probe.py"
            script.write_text("print(42)\n", encoding="utf-8")
            probe = run([str(PYIB), "--jit", str(script)], env=cls.env)
        if b"JIT is unavailable in a PYIB_SANITIZE=1 build" in probe.stderr:
            raise unittest.SkipTest("sanitizer builds use executable mode")
        if result(probe) != (0, b"42\n", b""):
            raise AssertionError(f"JIT probe failed: {result(probe)!r}")

    def test_runtime_linking_and_gc(self):
        for name in FIXTURES:
            script = resolve_case(name)
            expected = run([sys.executable, str(script)], cwd=script.parent)
            # Compilation notes (for example escaping allocations) also appear
            # on the JIT command's stderr. Compare them against executable mode
            # so runtime diagnostics still have to match exactly.
            compile_env = dict(self.env)
            compile_env.pop("PYIB_CLANG", None)
            with tempfile.TemporaryDirectory(prefix="pyib-jit-aot-") as directory:
                binary = Path(directory) / "program"
                compiled = run([str(PYIB), str(script), str(binary)], env=compile_env)
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                self.assertEqual(result(run([str(binary)])), result(expected))
            combined = expected.returncode, expected.stdout, compiled.stderr + expected.stderr
            for archive in (False, True):
                for stress in (False, True):
                    with self.subTest(script=name, archive=archive, gc_stress=stress):
                        env = dict(self.env)
                        if not archive:
                            env["PYIB_JIT_BITCODE"] = "1"
                        if stress:
                            env["PYIB_GC_STRESS"] = "1"
                        actual = run([str(PYIB), "--jit", str(script)], env=env)
                        self.assertEqual(result(actual), combined)

    def test_numpy_expression_fusion_is_emitted(self):
        setup = "import numpy as np\na = np.ones(1024)\nb = np.ones(1024)\n"
        cases = [
            ("print((a * 2.0 + b).sum())\n", True),
            ("temporary = a * 2.0\nprint((temporary + b).sum(), temporary[0])\n", False),
            ("def change(a):\n    a[0] = 9.0\n    return a\nprint((a * 2.0 + change(a)).sum())\n", False),
            ("try:\n    print((a * 2.0 + b).sum())\nexcept ValueError:\n    print('error')\n", False),
        ]
        with tempfile.TemporaryDirectory(prefix="pyib-numpy-fusion-") as directory:
            for index, (body, eligible) in enumerate(cases):
                script = Path(directory) / f"case{index}.py"
                script.write_text(setup + body)
                expected = run([sys.executable, str(script)])
                for enabled in (False, True):
                    binary = Path(directory) / f"case{index}_{enabled}"
                    env = {**self.env, "PYIB_NO_BITCODE": "1", "PYIB_NO_OPT": "1", "PYIB_STRICT": "1"}
                    env.pop("PYIB_CLANG", None)
                    if enabled:
                        env.pop("PYIB_DISABLE_NEW_OPTIMIZATIONS", None)
                    else:
                        env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
                    compiled = run([str(PYIB), str(script), str(binary)], env=env)
                    self.assertEqual(compiled.returncode, 0, compiled.stderr)
                    llvm = binary.with_suffix(".ll").read_text()
                    self.assertEqual("call double @pyib_array_scale_add" in llvm, enabled and eligible)
                    self.assertEqual(result(run([str(binary)], env=env)), result(expected))

    def test_function_loop_collection_is_emitted(self):
        with tempfile.TemporaryDirectory(prefix="pyib-function-gc-") as directory:
            for enabled in (False, True):
                binary = Path(directory) / ("rooted" if enabled else "control")
                env = {**self.env, "PYIB_NO_BITCODE": "1", "PYIB_NO_OPT": "1"}
                env.pop("PYIB_CLANG", None)
                if enabled:
                    env.pop("PYIB_DISABLE_NEW_OPTIMIZATIONS", None)
                else:
                    env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
                compiled = run([str(PYIB), str(ROOT / "tests/cases/benchmark_gc_scan.py"), str(binary)], env=env)
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                llvm = binary.with_suffix(".ll").read_text()
                # This fixture has no module loop: a collector call therefore
                # proves function collection was emitted, rather than merely
                # that running with a stress environment happened to pass.
                self.assertEqual("call void @pyib_gc_safepoint(" in llvm, enabled)
                if enabled:
                    self.assertIn("call void @pyib_gc_roots_preserve(", llvm)
                    self.assertIn("call i1 @pyib_gc_can_collect(i1 false)", llvm)

    @unittest.skipUnless(sys.platform == "darwin" and
                         Path("/opt/homebrew/opt/tcl-tk/lib/libtcl8.6.dylib").is_file(),
                         "requires Homebrew Tcl/Tk on macOS")
    def test_archive_link_finds_tcl_without_package_tools(self):
        with tempfile.TemporaryDirectory(prefix="pyib-tcl-link-") as directory:
            script = Path(directory) / "program.py"
            script.write_text("print(42)\n", encoding="utf-8")
            binary = Path(directory) / "program"
            env = dict(self.env, PATH="/usr/bin:/bin", PYIB_NO_BITCODE="1", PYIB_NO_OPT="1")
            env.pop("PYIB_CLANG", None)
            compiled = run([str(PYIB), str(script), str(binary)], env=env)
            self.assertEqual(compiled.returncode, 0, compiled.stderr)
            self.assertEqual(result(run([str(binary)], env=env)), (0, b"42\n", b""))

    def test_native_list_sort_is_emitted(self):
        with tempfile.TemporaryDirectory(prefix="pyib-native-sort-") as directory:
            for enabled in (False, True):
                binary = Path(directory) / ("native" if enabled else "control")
                env = {**self.env, "PYIB_NO_BITCODE": "1", "PYIB_NO_OPT": "1"}
                env.pop("PYIB_CLANG", None)
                if enabled:
                    env.pop("PYIB_DISABLE_NEW_OPTIMIZATIONS", None)
                else:
                    env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
                compiled = run([str(PYIB), str(ROOT / "tests/cases/benchmark_sort.py"), str(binary)], env=env)
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                llvm = binary.with_suffix(".ll").read_text()
                signature = "define internal i64 @py_fn___main___insertion_sort_i64("
                # An i64-only function cannot preserve a promoted result.
                # Until a whole-body range proof exists it must use the tagged
                # function, with checked operations and per-operation fallback.
                self.assertNotIn(signature, llvm)
                if enabled:
                    signature = "define internal { double, i32 } @py_fn___main___insertion_sort("
                    body = llvm.split(signature, 1)[1].split("\n}", 1)[0]
                    self.assertIn("llvm.sadd.with.overflow.i64", body)
                    self.assertIn("llvm.ssub.with.overflow.i64", body)
                    self.assertIn("call double @pyib_int_binary(", body)
                actual = run([str(binary)])
                self.assertEqual(result(actual), (0, b"0 4505 9993\n", b""))

    def test_native_list_indices_do_not_wrap(self):
        for operation in ("return values[index]", "values[index] = 7\n    return values"):
            for index in (4294967296, -4294967296, 2147483648, -2147483649,
                          1152921504606846976, -9223372036854775808):
                source = f"def access(values, index):\n    {operation}\nprint(access([1], {index}))\n"
                for generic in (False, True):
                    for (frontend, mode), actual in self.numeric_modes(source, generic=generic):
                        with self.subTest(operation=operation, index=index, generic=generic,
                                          frontend=frontend, mode=mode):
                            self.assertNotEqual(actual.returncode, 0, actual.stdout)
                            self.assertIn(b"list", actual.stderr)
                            self.assertIn(b"index", actual.stderr)
                            self.assertEqual(actual.stdout, b"")

    def test_list_loop_exceptions_remain_catchable(self):
        source = '''
def access(values, index):
    values[index] = 7
    return values[index]
for index in [0, -1, 1, -2, 4294967296, -4294967296, 2147483648, -2147483649,
              1152921504606846976, -9223372036854775808]:
    try:
        print(access([1], index))
    except IndexError:
        print("bad index")
'''
        for generic in (False, True):
            for (frontend, mode), actual in self.numeric_modes(source, generic=generic):
                with self.subTest(frontend=frontend, mode=mode, generic=generic):
                    self.assertEqual(actual.returncode, 0, actual.stderr)
                    self.assertEqual(actual.stdout, b"7\n7\n" + b"bad index\n" * 8)

    def test_dictionary_update_reuses_the_checked_lookup(self):
        with tempfile.TemporaryDirectory(prefix="pyib-dict-update-") as directory:
            script = Path(directory) / "update.py"
            script.write_text(
                "def update():\n"
                "    d = {1: 10}\n"
                "    key = 1\n"
                "    d[key] = d[key] + 1\n"
                "    print(d)\n"
                "update()\n", encoding="utf-8",
            )
            binary = Path(directory) / "program"
            env = {**self.env, "PYIB_NO_BITCODE": "1", "PYIB_NO_OPT": "1"}
            env.pop("PYIB_CLANG", None)
            compiled = run([str(PYIB), str(script), str(binary)], env=env)
            self.assertEqual(compiled.returncode, 0, compiled.stderr)
            self.assertEqual(result(run([str(binary)])), result(run([sys.executable, str(script)])))
            llvm = binary.with_suffix(".ll").read_text()
            # The initializer inserts once; the update writes the entry found
            # by its read directly. A second store would rehash and probe it.
            self.assertEqual(llvm.count("call void @pyib_dict_store("), 1)
            self.assertEqual(llvm.count("call i32 @pyib_dict_find("), 1)

    def numeric_modes(self, source, frontends=("bytecode", "source-only"), *, generic=False):
        """Exercise the numeric contract before and after LLVM optimization/linking."""
        with tempfile.TemporaryDirectory(prefix="pyib-numeric-") as directory:
            script = Path(directory) / "numeric.py"
            script.write_text(source)
            for frontend in frontends:
                env = {**self.env, "PYIB_FRONTEND": frontend}
                if generic:
                    env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
                else:
                    env.pop("PYIB_DISABLE_NEW_OPTIMIZATIONS", None)
                for mode in ("aot", "archive", "bitcode"):
                    if mode == "aot":
                        env.pop("PYIB_CLANG", None)
                        binary = Path(directory) / "program"
                        compiled = run([str(PYIB), str(script), str(binary)], env=env)
                        actual = compiled if compiled.returncode else run([str(binary)])
                    else:
                        env["PYIB_CLANG"] = "/no/such/clang"
                        if mode == "bitcode":
                            env["PYIB_JIT_BITCODE"] = "1"
                        actual = run([str(PYIB), "--jit", str(script)], env=env)
                    yield (frontend, mode), actual

    def test_string_affixes_and_argument_checks(self):
        source = '''
def clean(text, prefix, suffix):
    return text.removeprefix(prefix).removesuffix(suffix)
for text in ["", "aaa", "台北🙂台北", "a\\0b\\0a"]:
    for affix in ["", "a", "aa", "台北", "🙂", "a\\0", "\\0a", "longer"]:
        print(repr(text.removeprefix(affix)), repr(text.removesuffix(affix)))
print(clean("pre-body-end", "pre-", "-end").upper())
'''
        with tempfile.TemporaryDirectory() as directory:
            script = Path(directory) / "expected.py"
            script.write_text(source, encoding="utf-8")
            expected = run([sys.executable, str(script)])
        self.assertEqual(expected.returncode, 0, expected.stderr)
        # Method calls currently use the bytecode frontend. The default JIT
        # frontend tries source and falls back to bytecode for these calls.
        for (frontend, mode), actual in self.numeric_modes(source, ("bytecode", "source")):
            with self.subTest(frontend=frontend, mode=mode):
                self.assertEqual(actual.returncode, expected.returncode, actual.stderr)
                self.assertEqual(actual.stdout, expected.stdout)
                if frontend == "bytecode":
                    self.assertEqual(actual.stderr, expected.stderr)

        cases = (
            ('print("abc".removeprefix(42))\n', b"argument must be str"),
            ('print("abc".removesuffix(None))\n', b"argument must be str"),
            ('def strip(text):\n    return text.removeprefix("a")\nprint(strip(42))\n',
             b"removeprefix"),
            ('def strip(text):\n    return text.removesuffix("a")\nprint(strip(None))\n',
             b"removesuffix"),
            ('print("abc".removeprefix())\n', b"expects 1 argument"),
            ('print("abc".removesuffix("a", "b"))\n', b"expects 1 argument"),
            ('print("abc".removeprefix(prefix="a"))\n', b"keyword"),
            ('print("abc".removesuffix(suffix="c"))\n', b"keyword"),
        )
        for source, diagnostic in cases:
            for (frontend, mode), actual in self.numeric_modes(source, ("bytecode",)):
                with self.subTest(source=source, frontend=frontend, mode=mode):
                    self.assertNotEqual(actual.returncode, 0, actual.stdout)
                    self.assertIn(diagnostic, actual.stderr)
                    self.assertEqual(actual.stdout, b"")

    def test_embedded_nul_literals(self):
        source = '''
for text in ["\\0", "a\\0b", "a\\0b\\0a", "台\\0🙂", ""]:
    print(repr(text), len(text), repr(text + "!"))
'''
        with tempfile.TemporaryDirectory() as directory:
            script = Path(directory) / "expected.py"
            script.write_text(source, encoding="utf-8")
            expected = run([sys.executable, str(script)])
        self.assertEqual(expected.returncode, 0, expected.stderr)
        for (frontend, mode), actual in self.numeric_modes(source):
            with self.subTest(frontend=frontend, mode=mode):
                self.assertEqual(result(actual), result(expected))

    def test_source_and_bytecode_integer_shifts(self):
        source = """
def shifted(x, n):
    return x >> n
x = 17
x <<= 4
x >>= 2
print(x, shifted(-17, 3), shifted(5, 1000), 0 << 1000)
"""
        expected = run([sys.executable, "-c", source])
        for (frontend, mode), actual in self.numeric_modes(source):
            with self.subTest(frontend=frontend, mode=mode):
                self.assertEqual(result(actual), result(expected))

    def test_dict_iteration_growth_stops_in_native_modes(self):
        source = "d = {1: 10}\nfor key in d:\n    d[2] = 20\nprint('unreachable')\n"
        for (frontend, mode), actual in self.numeric_modes(source, ("bytecode",)):
            with self.subTest(frontend=frontend, mode=mode):
                self.assertEqual(actual.returncode, 1)
                self.assertEqual(actual.stdout, b'')
                self.assertIn(b'dictionary changed size during iteration', actual.stderr)

    def test_dict_reverse_materialization_both_frontends(self):
        source = "print(list(reversed({})))\nd = {3: 30, 1: 10, 2: 20}\nprint(list(d), tuple(d), list(reversed(d)))\n"
        expected = run([sys.executable, '-c', source])
        for (frontend, mode), actual in self.numeric_modes(source):
            with self.subTest(frontend=frontend, mode=mode):
                self.assertEqual(result(actual), result(expected))

    def test_numpy_ufunc_contract_refusals(self):
        sources = [
            ("np.sin()", b'takes between 1 and 2 arguments'),
            ("np.negative([True, False])", b'not supported on a bool array'),
            ("np.positive(True)", b'not supported on a bool array'),
            ("np.sin([1.0], out=np.zeros(1, dtype='int64'))", b'same_kind'),
            ("np.sin([1.0, 2.0], out=np.zeros(3))", b'broadcast'),
            ("np.sin([1.0], where=np.array([1]), out=None)", b'bool dtype'),
            ("np.sin([1.0], out=(np.zeros(1), np.zeros(1)))", b'exactly one entry'),
            ("np.sin([1.0], out=[0.0])", b'out must be'),
            ("np.sin([1.0], np.zeros(1), out=np.zeros(1))", b'multiple values'),
            ("np.array(1.0).reshape(2)", b'sizes differ'),
            ("len(np.array(1.0))", b'unsized'),
            ("np.array([128], dtype='int8')", b'out of bounds'),
            ("np.array([float('nan')], dtype='int64')", b'int64 dtype range'),
            ("np.log([0.0])", b'floating-point warnings'),
            ("np.sqrt([-1.0])", b'floating-point warnings'),
            ("np.sin(['bad'])", b'list of numbers'),
            # float32 is stored now; int32 is still a named refusal.
            ("np.dtype('int32')", b'unsupported dtype'),
            ("np.dtype('>f8')", b'byte order'),
            ("np.dtype('float64')(1)", b'not callable'),
            ("np.array([[1], [2, 3]])", b'ragged'),
            ("np.ones((1,)*65)", b'rank exceeds'),
            ("np.arange(6).reshape(2, -1, -1)", b'one reshape dimension'),
            ("np.add(np.array([1], dtype=np.int8), 128)", b'out of bounds'),
            ("np.add([1.0], [2.0], out=np.zeros(1, dtype=np.int8))", b'same_kind'),
            ("np.subtract(True, False)", b'boolean subtraction'),
            ("np.mean(np.array(3), axis=0)", b'axis is out of bounds'),
            ("np.sum(np.array(3), axis=(0,))", b'axis is out of bounds'),
            ("np.sum(np.ones((2, 3, 4)), axis=3)", b'axis is out of bounds'),
            ("np.sum(np.ones((2, 3, 4)), axis=(1, 1))", b'duplicate reduction axis'),
            ("np.sum(np.ones((2, 3, 4)), axis=1, out=np.zeros((2, 3)))", b'out shape'),
            ("np.min(np.zeros((2, 0, 3)), axis=1)", b'zero-size'),
        ]
        for expression, diagnostic in sources:
            source = 'import numpy as np\nprint(' + expression + ')\n'
            for (frontend, mode), actual in self.numeric_modes(source, ("bytecode",)):
                with self.subTest(expression=expression, mode=mode):
                    self.assertNotEqual(actual.returncode, 0)
                    self.assertIn(diagnostic, actual.stderr.lower())
                    self.assertNotIn(b'internal error', actual.stderr)

    def test_numpy_join_contract_refusals(self):
        sources = [
            ("np.concatenate([])", b'at least one array'),
            ("np.stack(1)", b'sequence of arrays'),
            ("np.stack(np.array(1))", b'cannot iterate a 0-d'),
            ("np.concatenate([1, 2])", b'zero-dimensional'),
            ("np.stack([[1, 2], [3]])", b'shapes must match'),
            ("np.concatenate([np.zeros((2, 3)), np.zeros(3)])", b'number of dimensions'),
            ("np.concatenate([np.zeros((2, 3)), np.zeros((2, 4))])", b'shapes must match'),
            ("np.stack([[1], [2]], axis=None)", b'axis needs an integer'),
            ("np.stack([[1], [2]], axis=2)", b'axis is out of bounds'),
            ("np.concatenate([[1], [2]], axis=True)", b'axis needs an integer'),
            ("np.stack([[1], [2]], out=np.zeros(3))", b'out shape'),
            ("np.concatenate([[1], [2]], out=(np.zeros(2),))", b'out needs an ndarray'),
            ("np.concatenate([[1], [2]], out=np.zeros(2), dtype=np.float64)", b'dtype and out'),
            ("np.concatenate([[1.0]], dtype=np.int64)", b'casting rule'),
            ("np.stack([[1]], dtype=np.float64, casting='no')", b'casting rule'),
            ("np.stack([[1]], casting='sometimes')", b'invalid casting'),
            ("np.stack([[1]], casting=None)", b'casting needs'),
            ("np.stack([[1]], 0, axis=0)", b'multiple values'),
            ("np.stack([np.ones((1,)*64)])", b'rank exceeds'),
        ]
        for expression, diagnostic in sources:
            source = 'import numpy as np\nprint(' + expression + ')\n'
            for (frontend, mode), actual in self.numeric_modes(source, ("bytecode",)):
                with self.subTest(expression=expression, mode=mode):
                    self.assertNotEqual(actual.returncode, 0)
                    self.assertIn(diagnostic, actual.stderr.lower())
                    self.assertNotIn(b'internal error', actual.stderr)

    def test_numpy_matmul_contract_refusals(self):
        sources = [
            ("np.matmul()", b'takes between 2 and 3 arguments'),
            ("np.matmul(1, [1])", b'at least one dimension'),
            ("np.array(1) @ np.array([1])", b'at least one dimension'),
            ("np.matmul([1, 2], [1])", b'contraction dimensions'),
            ("np.ones((2, 3, 4)) @ np.ones((3, 4, 2))", b'batch dimensions'),
            ("np.matmul(np.ones((2, 3)), np.ones((3, 4)), out=np.zeros((2, 3)))", b'out core shape'),
            ("np.matmul(np.ones((2, 3, 4)), np.ones((4, 2)), out=np.zeros((3, 2)))", b'out shape'),
            ("np.matmul(np.ones((2, 3, 4)), np.ones((4, 2)), out=np.zeros((3, 3, 2)))", b'out batch shape'),
            ("np.matmul([1.0], [1.0], out=np.zeros((), dtype=np.int64))", b'casting rule'),
            ("np.matmul([1.0], [1.0], dtype=np.int8)", b'casting rule'),
            ("np.matmul([1], [1], dtype=np.float64, casting='no')", b'casting rule'),
            ("np.matmul([1], [1], casting='bad')", b'invalid casting'),
            ("np.matmul([1], [1], casting=None)", b'casting needs'),
            ("np.matmul([1], [1], out=(None, None))", b'exactly one entry'),
            ("np.matmul([1], [1], out=[0])", b'out must be'),
            ("np.matmul([1], [1], out=np.int64(0))", b'out must be an ndarray'),
            ("np.matmul([1], [1], None, out=None)", b'multiple values'),
            ("np.matmul([1], [1], where=True)", b'where'),
            ("np.matmul([1], [1], dtype=np.dtype('int32'))", b'unsupported dtype'),
            ("np.matmul([float('inf')], [0.0])", b'floating-point warnings'),
            ("np.matmul([1e300], [1e300])", b'floating-point warnings'),
            ("(np.ones((32, 32)) * float('inf')) @ np.zeros((32, 32))", b'floating-point warnings'),
            ("(np.ones((32, 32)) * 1e300) @ (np.ones((32, 32)) * 1e300)", b'floating-point warnings'),
            ("(np.ones(32768) * float('inf')) @ np.zeros(32768)", b'floating-point warnings'),
            ("(np.ones(32768) * 1e300) @ (np.ones(32768) * 1e300)", b'floating-point warnings'),
            ("2 @ 3", b'@'),
        ]
        for expression, diagnostic in sources:
            source = 'import numpy as np\nprint(' + expression + ')\n'
            for (frontend, mode), actual in self.numeric_modes(source, ("bytecode",)):
                with self.subTest(expression=expression, mode=mode):
                    self.assertNotEqual(actual.returncode, 0)
                    self.assertIn(diagnostic, actual.stderr.lower())
                    self.assertNotIn(b'internal error', actual.stderr)

    def test_checked_numeric_conversions(self):
        sources = [("""
def convert(x):
    return int(x)
x = 4294967295.75
print(int(2147483648.0), int(x), convert(-2147483648.75))
print(convert([4294967295.75][0]), convert((True,)[0]))
print(int(9007199254740992.0), int(-9007199254740992.0))
print(int(-0.0), int(-0.75), int(0.75))
print(int("9007199254740992"), int("-9007199254740992"))
print(float(True) == 1.0, float("inf") > 1e300)
print(1e300 * 2.0, 9007199254740992 / 3)
print(1152921504606846976)
print(int(1152921504606846976), convert(1152921504606846976))
""", ("bytecode", "source-only")), ("""
class Box:
    def __init__(self):
        self.x = 4294967295.75
b = Box()
d = {"x": 2147483648.75, "large": 1e300}
print(int(b.x), int(d["x"]), d["large"] * 2.0)
def f(x=9007199254740992):
    print(x)
f()
""", ("bytecode",))]
        for source, frontends in sources:
            with tempfile.TemporaryDirectory() as directory:
                script = Path(directory) / "expected.py"
                script.write_text(source)
                expected = run([sys.executable, str(script)])
            self.assertEqual(expected.returncode, 0, expected.stderr)
            for (frontend, mode), actual in self.numeric_modes(source, frontends):
                with self.subTest(source=source, frontend=frontend, mode=mode):
                    self.assertEqual(actual.returncode, 0, actual.stderr)
                    self.assertEqual(actual.stdout, expected.stdout)

    def test_promoting_integer_values(self):
        cases = (
            ('def f(a,b):\n    return a//b\nprint(f(-9223372036854775808,-1))\n', ('bytecode', 'source-only')),
            ('print(9007199254740993)\n', ('bytecode', 'source-only')),
            ('print((1, (9007199254740993,)))\n', ('bytecode', 'source-only')),
            ('def f(x=9007199254740993):\n    print(x)\nf()\n', ('bytecode',)),
            ('def f(a,b):\n    return a+b\nprint(f(9007199254740991,2))\n', ('bytecode', 'source-only')),
            ('def f(a,b):\n    return a*b\nprint(f(4294967296,4294967296))\n', ('bytecode', 'source-only')),
            ('def f(a,b):\n    return a+b\nprint(f(9223372036854774784,9223372036854774784))\n', ('bytecode', 'source-only')),
            ('def f(a,b):\n    return a+b\nprint(f(4503599627370496,4503599627370496))\n', ('bytecode', 'source-only')),
            ('x=4294967296\nfor i in range(2):\n    x=x*x\nprint(x)\n', ('bytecode', 'source-only')),
            ('d={"x":9007199254740991}\nd["x"]=d["x"]+2\nprint(d["x"])\n', ('bytecode',)),
            ('xs=[9007199254740991]\nprint(xs[0]+2)\n', ('bytecode', 'source-only')),
            ('class Box:\n    def __init__(self):\n        self.x=9007199254740991\nb=Box()\nprint(b.x+2)\n', ('bytecode',)),
        )
        for source, frontends in cases:
            with tempfile.TemporaryDirectory() as directory:
                script = Path(directory) / "expected.py"
                script.write_text(source)
                expected = run([sys.executable, str(script)])
            self.assertEqual(expected.returncode, 0, expected.stderr)
            for (frontend, mode), actual in self.numeric_modes(source, frontends):
                with self.subTest(source=source, frontend=frontend, mode=mode):
                    self.assertEqual(actual.returncode, 0, actual.stderr)
                    self.assertEqual(actual.stdout, expected.stdout)

    def test_checked_numeric_refusals(self):
        cases = (









            ("print(int([]))\n", b"unsupported operand type", ("bytecode", "source-only")),
            ("def f(x):\n    return int(x)\nprint(f([]))\n", b"unsupported operand type", ("bytecode", "source-only")),
            ("print(float([[]][0]))\n", b"unsupported operand type", ("bytecode", "source-only")),
            ("print(int(None))\n", b"unsupported operand type", ("bytecode", "source-only")),
            ("class Box:\n    def __int__(self):\n        return 42\nprint(int(Box()))\n", b"unsupported operand type", ("bytecode",)),
            ("print(int(float('nan')))\n", b"int()", ("bytecode", "source-only")),
            ("print(int(float('inf')))\n", b"int()", ("bytecode", "source-only")),
            ("print(int(float('-inf')))\n", b"int()", ("bytecode", "source-only")),
            ("print(int(1e300))\n", b"2**53", ("bytecode", "source-only")),
            ("print(int('9007199254740993'))\n", b"integer", ("bytecode", "source-only")),
            ("print(int('999999999999999999999999999999'))\n", b"integer", ("bytecode", "source-only")),



            ("class Box:\n    def __init__(self):\n        self.x=[]\nb=Box()\nprint(int(b.x))\n", b"unsupported operand type", ("bytecode",)),
        )
        for source, diagnostic, frontends in cases:
            for (frontend, mode), actual in self.numeric_modes(source, frontends):
                with self.subTest(source=source, frontend=frontend, mode=mode):
                    self.assertNotEqual(actual.returncode, 0, actual.stdout)
                    self.assertIn(diagnostic, actual.stderr)
                    self.assertEqual(actual.stdout, b"")

    def test_arguments_frontends_and_no_artifacts(self):
        programs = {
            "bytecode": 'import sys\nprint(sys.argv)\n',
            "source-only": "def add(a, b):\n    return a + b\nprint(add(19, 23))\n",
        }
        for frontend, program in programs.items():
            for archive in (False, True):
                with self.subTest(frontend=frontend, archive=archive):
                    with tempfile.TemporaryDirectory(prefix="pyib-jit-") as directory:
                        script = Path(directory) / "script with spaces.py"
                        script.write_text(program, encoding="utf-8")
                        args = [str(script), "hello world", "", "--flag", "台北"]
                        env = {**self.env, "PYIB_FRONTEND": frontend, "PYIB_EMIT_IR": "1"}
                        if not archive:
                            env["PYIB_JIT_BITCODE"] = "1"
                        expected = run([sys.executable, *args])
                        actual = run([str(PYIB), "--jit", *args], env=env)
                        self.assertEqual(actual.returncode, expected.returncode)
                        self.assertEqual(actual.stdout, expected.stdout)
                        self.assertIn(b"ir:", actual.stderr)
                        self.assertEqual(list(Path(directory).iterdir()), [script])

    def test_failures_and_exit_codes(self):
        cases = (
            ("exit(7)\n", 7, b""),
            ('print("before")\nexit(3)\nprint("after")\n', 3, b""),
            ('xs = []\nprint(xs.pop())\n', 1, b"pyib: pop from empty list"),
        )
        for program, status, error in cases:
            for archive in (False, True):
                with self.subTest(program=program, archive=archive):
                    with tempfile.TemporaryDirectory(prefix="pyib-jit-") as directory:
                        script = Path(directory) / "script.py"
                        script.write_text(program, encoding="utf-8")
                        env = dict(self.env)
                        if not archive:
                            env["PYIB_JIT_BITCODE"] = "1"
                        actual = run([str(PYIB), "--jit", str(script)], env=env)
                        self.assertEqual(actual.returncode, status)
                        self.assertIn(error, actual.stderr)
                        if 'print("before")' in program:
                            self.assertEqual(actual.stdout, b"before\n")

    def test_default_frontend_uses_source_without_a_python_helper(self):
        with tempfile.TemporaryDirectory(prefix="pyib-jit-source-") as directory:
            root = Path(directory)
            # If the default launch falls back to Python, its ast import fails.
            # A source-supported script must run without that subprocess.
            (root / "ast.py").write_text('raise RuntimeError("unexpected bytecode extraction")\n')
            script = root / "program.py"
            script.write_text("def add(a, b):\n    return a + b\nprint(add(19, 23))\n")
            env = {**self.env, "PYTHONPATH": directory}
            env.pop("PYIB_FRONTEND", None)
            actual = run([str(PYIB), "--jit", str(script)], env=env)
            self.assertEqual(result(actual), (0, b"42\n", b""))

    def test_default_frontend_falls_back_silently(self):
        env = dict(self.env)
        env.pop("PYIB_FRONTEND", None)
        with tempfile.TemporaryDirectory(prefix="pyib-jit-fallback-") as directory:
            script = Path(directory) / "literal_match.py"
            # Literal match lowers to supported bytecode comparisons, but is
            # outside the native source subset. Former fixtures now supported
            # by source cannot prove fallback and have different note offsets.
            script.write_text("value = 2\nmatch value:\n    case 1:\n        print('one')\n"
                              "    case 2:\n        print('two')\n    case _:\n        print('other')\n")
            source = run([str(PYIB), "--jit", str(script)],
                         env={**env, "PYIB_FRONTEND": "source-only"})
            self.assertNotEqual(source.returncode, 0)
            self.assertIn(b"outside the native source subset", source.stderr)
            expected = run([str(PYIB), "--jit", str(script)], env=self.env)
            actual = run([str(PYIB), "--jit", str(script)], env=env)
            self.assertEqual(result(expected), (0, b"two\n", b""))
            self.assertEqual(result(actual), result(expected))

    def test_bytecode_helper_skips_site_startup_hooks(self):
        with tempfile.TemporaryDirectory(prefix="pyib-jit-site-") as directory:
            root = Path(directory)
            (root / "sitecustomize.py").write_text('raise SystemExit("unexpected site initialization")\n')
            script = root / "program.py"
            script.write_text('print(42)\n')
            actual = run([str(PYIB), "--jit", str(script)], env={**self.env, "PYTHONPATH": directory})
            self.assertEqual(result(actual), (0, b"42\n", b""))

    def test_standard_input(self):
        with tempfile.TemporaryDirectory(prefix="pyib-jit-") as directory:
            script = Path(directory) / "input.py"
            script.write_text(
                'try:\n    print(input("name: "))\nexcept EOFError:\n    print("EOF")\n',
                encoding="utf-8",
            )
            binary = Path(directory) / "program"
            compile_env = dict(self.env)
            compile_env.pop("PYIB_CLANG", None)
            compiled = run([str(PYIB), str(script), str(binary)], env=compile_env)
            self.assertEqual(compiled.returncode, 0, compiled.stderr)
            for data in (b"Alice\n", b""):
                expected = run([sys.executable, str(script)], input=data)
                self.assertEqual(result(run([str(binary)], input=data)), result(expected))
                for archive in (False, True):
                    with self.subTest(archive=archive, input=data):
                        env = dict(self.env)
                        if not archive:
                            env["PYIB_JIT_BITCODE"] = "1"
                        actual = run([str(PYIB), "--jit", str(script)], env=env, input=data)
                        self.assertEqual(result(actual), result(expected))

    def test_cli_errors(self):
        missing = run([str(PYIB), "--jit"], env=self.env)
        self.assertEqual(missing.returncode, 1)
        self.assertIn(b"Usage: pyib --jit", missing.stderr)
        missing_file = run([str(PYIB), "--jit", "/no/such/script.py"], env=self.env)
        self.assertEqual(missing_file.returncode, 1)
        self.assertIn(b"Python script not found", missing_file.stderr)

    def test_embedded_bitcode_needs_no_temporary_files(self):
        with tempfile.TemporaryDirectory(prefix="pyib-jit-bitcode-") as directory:
            root = Path(directory)
            script = root / "program.py"
            script.write_text("print(42)\n", encoding="utf-8")
            env = {**self.env, "TMPDIR": directory, "PYIB_JIT_BITCODE": "1"}
            actual = run([str(PYIB), "--jit", str(script)], env=env)
            self.assertEqual(result(actual), (0, b"42\n", b""))
            # A build without bitcode falls back to its native archive. No
            # build needs temporary .bc files or generated program artifacts.
            remaining = [path for path in root.iterdir() if path != script]
            self.assertTrue(all(path.name.startswith("pyib-rt-") and path.suffix == ".a"
                                for path in remaining), remaining)

    def test_archive_override_takes_precedence(self):
        script = ROOT / "tests/cases/inheritance.py"
        expected = run([sys.executable, str(script)])
        env = {**self.env, "PYIB_JIT_BITCODE": "1", "PYIB_NO_BITCODE": "1"}
        actual = run([str(PYIB), "--jit", str(script)], env=env)
        self.assertEqual(result(actual), result(expected))


if __name__ == "__main__":
    unittest.main()
