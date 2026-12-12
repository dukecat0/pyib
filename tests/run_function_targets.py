#!/usr/bin/env python3
"""Proven function-value targets remove dispatch without changing call semantics."""
from __future__ import annotations

import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent
PYIB = Path(os.environ.get("PYIB_TEST_BINARY", ROOT / "target/release/pyib")).resolve()
ARTIFACTS = ROOT / "tests/.pyib_artifacts/function_targets"


class FunctionTargetTests(unittest.TestCase):
    def setUp(self):
        ARTIFACTS.mkdir(parents=True, exist_ok=True)
        temporary = tempfile.TemporaryDirectory(prefix="targets-", dir=ARTIFACTS)
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.env = dict(os.environ, PYIB_STRICT="1", PYIB_PYTHON=sys.executable)
        for key in ("PYIB_FRONTEND", "PYIB_NO_OPT", "PYIB_EMIT_IR", "PYIB_TIMINGS",
                    "PYIB_JIT_BITCODE", "PYIB_NO_BITCODE", "PYIB_GC_STRESS",
                    "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_PGO"):
            self.env.pop(key, None)

    def run_command(self, command, env):
        return subprocess.run(command, cwd=ROOT, env=env, capture_output=True, timeout=120)

    def emitted(self, source, frontend, *, generic=False):
        script = self.directory / "program.py"
        script.write_text(source)
        expected = self.run_command([sys.executable, str(script)], self.env)
        self.assertEqual(expected.returncode, 0, expected.stderr)
        env = dict(self.env, PYIB_FRONTEND=frontend, PYIB_NO_OPT="1", PYIB_NO_BITCODE="1")
        if generic:
            env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
        binary = self.directory / (frontend + ("-generic" if generic else "-specialized"))
        built = self.run_command([str(PYIB), str(script), str(binary)], env)
        self.assertEqual(built.returncode, 0, built.stderr)
        actual = self.run_command([str(binary)], env)
        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                         (expected.returncode, expected.stdout, expected.stderr))
        return binary.with_suffix(".ll").read_text()

    def function_body(self, llvm, name):
        found = re.search(r"^define[^\n]*@py_fn___main___" + re.escape(name)
                          + r"\([^\n]*\{\n(.*?)^}", llvm, re.M | re.S)
        self.assertIsNotNone(found, f"missing emitted function {name}")
        # A call the compiler cannot settle goes through a shared per-shape
        # helper (compiler/outline.rs), so what the function dispatches to is
        # in the helpers it calls as well as in its own body.
        body = found.group(1)
        seen = set()
        pending = re.findall(r"@(pyib_call_shape_\d+)\(", body)
        while pending:
            helper = pending.pop()
            if helper in seen:
                continue
            seen.add(helper)
            shared = re.search(r"^define[^\n]*@" + re.escape(helper) + r"\([^\n]*\{\n(.*?)^}",
                               llvm, re.M | re.S)
            self.assertIsNotNone(shared, f"missing call-shape helper {helper}")
            body += shared.group(1)
            pending.extend(re.findall(r"@(pyib_call_shape_\d+)\(", shared.group(1)))
        return body

    def test_singleton_target_calls_directly(self):
        source = """def increase(value):
    return value + 1

def unrelated(value):
    return value * 3

def apply(function, value):
    return function(value)

print(apply(increase, 7), unrelated(3))
"""
        for frontend in ("source-only", "bytecode"):
            with self.subTest(frontend=frontend):
                llvm = self.emitted(source, frontend)
                body = self.function_body(llvm, "apply")
                self.assertIn("@py_fn___main___increase(", body)
                self.assertNotIn("switch i32", body, "a proven singleton must not build function dispatch")
                self.assertNotIn("@py_fn___main___unrelated(", body)
                generic = self.function_body(self.emitted(source, frontend, generic=True), "apply")
                self.assertIn("switch i32", generic, "the disabled control must retain generic dispatch")
                self.assertIn("@py_fn___main___unrelated(", generic)

    def test_escaped_wrapper_does_not_claim_all_callers_are_static(self):
        source = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def apply(function, value):
    return function(value)

escaped = [apply]
print(apply(increase, 4), escaped[0](double, 4))
"""
        for frontend in ("source-only", "bytecode"):
            with self.subTest(frontend=frontend):
                body = self.function_body(self.emitted(source, frontend), "apply")
                self.assertIn("switch i32", body)
                self.assertIn("@py_fn___main___double(", body)

    def test_bottom_argument_does_not_publish_an_incomplete_target_set(self):
        # Dictionary subscripts can stay lattice Bottom even on reachable paths.
        # They must count as unknown callers, not disappear from the target set.
        common = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def apply(callback, value):
    return callback(value)

"""
        cases = {
            "singleton": "print(apply(increase, 4), apply({'callback': double}['callback'], 4))\n",
            "union": """def decrease(value):
    return value - 1

print(apply(increase, 4), apply(decrease, 4), apply({'callback': double}['callback'], 4))
""",
            "forwarded": """def forward(callback, value):
    return apply(callback, value)

print(apply(increase, 4), forward(increase, 4), forward({'callback': double}['callback'], 4))
""",
        }
        for case, calls in cases.items():
            for frontend in ("source-only", "bytecode"):
                # Run the disabled control independently, even when optimized
                # execution fails, so a setup error cannot masquerade as RED.
                for generic in (True, False):
                    with self.subTest(case=case, frontend=frontend, generic=generic):
                        body = self.function_body(
                            self.emitted(common + calls, frontend, generic=generic), "apply")
                        self.assertIn("switch i32", body)
                        self.assertIn("@py_fn___main___double(", body)

    def test_complete_forwarded_targets_can_settle_after_early_unknown_rounds(self):
        common = """def increase(value):
    return value + 1

def decrease(value):
    return value - 1

def unrelated(value):
    return value * 3

def apply(callback, value):
    return callback(value)

def forward(callback, value):
    return apply(callback, value)

"""
        cases = {
            "singleton": ("print(forward(increase, 7), unrelated(3))\n", {"increase"}),
            "union": ("print(forward(increase, 7), forward(decrease, 7), unrelated(3))\n",
                      {"increase", "decrease"}),
        }
        for case, (calls, targets) in cases.items():
            for frontend in ("source-only", "bytecode"):
                with self.subTest(case=case, frontend=frontend):
                    body = self.function_body(self.emitted(common + calls, frontend), "apply")
                    self.assertEqual(set(re.findall(r"@py_fn___main___([\w]+)\(", body)), targets)
                    self.assertEqual("switch i32" in body, len(targets) > 1)

    def test_star_call_preserves_vararg_callback_dispatch(self):
        source = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def apply(*arguments):
    function, value = arguments
    return function(value)

print(apply(increase, 4), apply(*(double, 4)))
"""
        for frontend in ("source-only", "bytecode"):
            with self.subTest(frontend=frontend):
                body = self.function_body(self.emitted(source, frontend), "apply")
                self.assertIn("switch i32", body)
                self.assertIn("@py_fn___main___double(", body)

    def test_handler_does_not_use_a_normal_exit_target(self):
        source = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def fail():
    raise ValueError('stop before rebinding')

def run():
    callback = increase
    try:
        fail()
        callback = double
    except ValueError:
        return callback(4)
    return callback(4)

print(run())
"""
        for frontend in ("source-only", "bytecode"):
            with self.subTest(frontend=frontend):
                self.emitted(source, frontend)

    def test_complete_target_union_limits_dispatch(self):
        source = """def increase(value):
    return value + 1

def decrease(value):
    return value - 1

def unrelated(value):
    return value * 3

def apply(function, value):
    return function(value)

print(apply(increase, 7), apply(decrease, 7), unrelated(3))
"""
        for frontend in ("source-only", "bytecode"):
            with self.subTest(frontend=frontend):
                body = self.function_body(self.emitted(source, frontend), "apply")
                calls = set(re.findall(r"@py_fn___main___([\w]+)\(", body))
                self.assertEqual(calls, {"increase", "decrease"})
                self.assertIn("switch i32", body, "two possible targets still need dispatch")
                generic = self.function_body(self.emitted(source, frontend, generic=True), "apply")
                self.assertIn("@py_fn___main___unrelated(", generic)

    def test_unknown_join_retains_generic_dispatch(self):
        source = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def choose(flag, functions, value):
    callback = increase
    if flag:
        callback = functions[0]
    return callback(value)

print(choose(False, [double], 4), choose(True, [double], 4))
"""
        for frontend in ("source-only", "bytecode"):
            with self.subTest(frontend=frontend):
                body = self.function_body(self.emitted(source, frontend), "choose")
                self.assertIn("switch i32", body)
                self.assertIn("@py_fn___main___double(", body)

    def test_qualified_targets_do_not_collide(self):
        (self.directory / "left.py").write_text("def choose(value): return value + 1\n")
        (self.directory / "right.py").write_text("def choose(value): return value * 2\n")
        source = """from left import choose as first
from right import choose as second

def unrelated(value):
    return value * 3

def apply(callback, value):
    return callback(value)

print(apply(first, 4), apply(second, 4), unrelated(2))
"""
        for frontend in ("source-only", "bytecode"):
            with self.subTest(frontend=frontend):
                body = self.function_body(self.emitted(source, frontend), "apply")
                self.assertIn("@py_fn_left_choose(", body)
                self.assertIn("@py_fn_right_choose(", body)
                self.assertNotIn("@py_fn___main___unrelated(", body)

    def test_varargs_do_not_seed_keyword_only_callback_identity(self):
        # The source frontend deliberately refuses keyword-only parameters.
        source = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def apply(*ignored, callback):
    return callback(4)

print(apply(increase, callback=double))
"""
        self.emitted(source, "bytecode", generic=True)
        body = self.function_body(self.emitted(source, "bytecode"), "apply")
        self.assertIn("switch i32", body)

    def test_varargs_after_positional_do_not_seed_keyword_only_callback_identity(self):
        # Keep the ordinary positional slot precise without consuming *args.
        source = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def apply(value, *ignored, callback):
    return callback(value)

print(apply(4, increase, callback=double))
"""
        self.emitted(source, "bytecode", generic=True)
        body = self.function_body(self.emitted(source, "bytecode"), "apply")
        self.assertIn("switch i32", body)
        self.assertIn("@py_fn___main___double(", body)

    def test_varargs_do_not_seed_defaulted_keyword_only_callback_identity(self):
        # Both omitted defaults and explicit keywords must stay unknown here.
        source = """def increase(value):
    return value + 1

def double(value):
    return value * 2

def apply(*ignored, callback=double):
    return callback(4)

print(apply(increase), apply(increase, callback=increase))
"""
        self.emitted(source, "bytecode", generic=True)
        body = self.function_body(self.emitted(source, "bytecode"), "apply")
        self.assertIn("switch i32", body)
        self.assertIn("@py_fn___main___double(", body)

    def test_bad_binding_remains_a_runtime_failure(self):
        script = self.directory / "bad_binding.py"
        script.write_text("""def increase(value):
    return value + 1

def invoke(callback):
    return callback()

print('before')
invoke(increase)
print('after')
""")
        reference = self.run_command([sys.executable, str(script)], self.env)
        self.assertNotEqual(reference.returncode, 0)
        self.assertIn(b"TypeError", reference.stderr)
        for frontend in ("source-only", "bytecode"):
            results = []
            for generic in (False, True):
                with self.subTest(frontend=frontend, generic=generic):
                    env = dict(self.env, PYIB_FRONTEND=frontend)
                    if generic:
                        env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
                    binary = self.directory / (frontend + str(generic))
                    built = self.run_command([str(PYIB), str(script), str(binary)], env)
                    self.assertEqual(built.returncode, 0, built.stderr)
                    actual = self.run_command([str(binary)], env)
                    self.assertEqual(actual.returncode, 1)
                    # CPython's TypeError, raised when the call runs; pyib
                    # prints its last traceback line and no frames.
                    self.assertEqual(actual.stderr.splitlines()[-1:], reference.stderr.splitlines()[-1:])
                    self.assertEqual(actual.stdout, reference.stdout)
                    results.append((actual.returncode, actual.stdout, actual.stderr))
            self.assertEqual(len(results), 2)
            self.assertEqual(results[0], results[1])

    def test_semantics_across_native_modes(self):
        script = ROOT / "tests/cases/function_target_dispatch.py"
        expected = self.run_command([sys.executable, str(script)], self.env)
        self.assertEqual(expected.returncode, 0, expected.stderr)
        probe = self.directory / "jit_probe.py"
        probe.write_text("print(42)\n")
        supported = self.run_command([str(PYIB), "--jit", str(probe)], self.env)
        if supported.returncode == 1 and b"JIT is unavailable in a PYIB_SANITIZE=1 build" in supported.stderr:
            modes = ("aot",)
            print("note: sanitizer build -- function target checks use AOT; JIT unavailable")
        else:
            self.assertEqual((supported.returncode, supported.stdout, supported.stderr), (0, b"42\n", b""))
            modes = ("aot", "archive", "bitcode")
        for frontend in ("source-only", "bytecode"):
            for generic in (False, True):
                for mode in modes:
                    with self.subTest(frontend=frontend, generic=generic, mode=mode):
                        env = dict(self.env, PYIB_FRONTEND=frontend, PYIB_GC_STRESS="1")
                        if generic:
                            env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
                        if mode == "aot":
                            binary = self.directory / (frontend + str(generic))
                            built = self.run_command([str(PYIB), str(script), str(binary)], env)
                            self.assertEqual(built.returncode, 0, built.stderr)
                            command = [str(binary)]
                        else:
                            env["PYIB_NO_BITCODE" if mode == "archive" else "PYIB_JIT_BITCODE"] = "1"
                            command = [str(PYIB), "--jit", str(script)]
                        actual = self.run_command(command, env)
                        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                         (expected.returncode, expected.stdout, expected.stderr))


if __name__ == "__main__":
    unittest.main()
