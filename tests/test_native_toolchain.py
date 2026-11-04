#!/usr/bin/env python3
"""Focused native compiler command regressions; no Rust build required."""
import os
from contextlib import redirect_stdout
import io
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tempfile
import unittest

from unittest.mock import patch

import native_toolchain

TESTS = Path(__file__).resolve().parent
NATIVE_HARNESSES = (
    "fuzz_gc.py", "fuzz_list_bulk.py", "fuzz_namedtuples.py", "fuzz_thread_local.py",
    "fuzz_string_simd.py", "fuzz_capi.py", "fuzz_capi_context.py",
    "fuzz_capi_diagnostics.py", "fuzz_capi_index.py", "fuzz_capi_protocol.py",
    "fuzz_numpy_capi.py", "fuzz_numpy_arrays.py", "fuzz_numpy_repr.py",
    "probe_numpy_capi.py", "run_compact_ir.py", "fuzz_sort_simd.py",
    "numpy_support/check_backend.py", "tk_support/check_runtime.py", "test_memory_budget.py",
)


class CompilerCommandTests(unittest.TestCase):
    def test_linux_preserves_cc_wrapper_and_quoted_arguments(self):
        with patch.object(native_toolchain.sys, "platform", "linux"), \
                patch.object(native_toolchain.subprocess, "run") as discover:
            self.assertEqual(native_toolchain.compiler_command(env={"CC": 'ccache clang -DNAME="two words"'}),
                             ["ccache", "clang", "-DNAME=two words"])
            self.assertEqual(native_toolchain.compiler_command(default="cc", env={}), ["cc"])
            discover.assert_not_called()

    def test_darwin_valid_sdkroot_is_explicit_and_environment_is_unchanged(self):
        with tempfile.TemporaryDirectory(prefix="pyib sdk ") as sdk, \
                patch.object(native_toolchain.sys, "platform", "darwin"), \
                patch.object(native_toolchain.subprocess, "run") as discover:
            env = {"CC": "wrapper clang -O1", "SDKROOT": sdk}
            original = dict(env)
            self.assertEqual(native_toolchain.compiler_command(env=env),
                             ["wrapper", "clang", "-O1", "-isysroot", sdk])
            self.assertEqual(env, original)
            discover.assert_not_called()

    def test_darwin_invalid_sdkroot_falls_back_to_xcrun(self):
        with tempfile.TemporaryDirectory() as sdk, \
                patch.object(native_toolchain.sys, "platform", "darwin"), \
                patch.object(native_toolchain.subprocess, "run") as discover:
            discover.return_value.stdout = sdk + "\n"
            env = {"SDKROOT": sdk + "/missing"}
            self.assertEqual(native_toolchain.compiler_command(["clang", "-g"], env=env),
                             ["clang", "-g", "-isysroot", sdk])
            discover.assert_called_once_with(["xcrun", "--sdk", "macosx", "--show-sdk-path"],
                                             env=env, check=True, capture_output=True, text=True)

    def test_darwin_explicit_sysroot_is_not_replaced(self):
        with patch.object(native_toolchain.sys, "platform", "darwin"), \
                patch.object(native_toolchain.subprocess, "run") as discover:
            for flags in (["-isysroot", "/explicit sdk"], ["--sysroot=/explicit"],
                          ["--sysroot", "/explicit"], ["-isysroot/explicit"]):
                command = ["clang", *flags]
                self.assertEqual(native_toolchain.compiler_command(command, env={}), command)
            discover.assert_not_called()

    def test_discovery_errors_are_not_suppressed(self):
        with patch.object(native_toolchain.sys, "platform", "darwin"), \
                patch.object(native_toolchain.subprocess, "run") as discover:
            discover.side_effect = subprocess.CalledProcessError(1, ["xcrun"], stderr="SDK unavailable")
            with self.assertRaises(subprocess.CalledProcessError):
                native_toolchain.compiler_command(env={})
            discover.side_effect = None
            discover.return_value.stdout = "/nonexistent/pyib-sdk\n"
            with self.assertRaisesRegex(RuntimeError, "no valid macOS SDK"):
                native_toolchain.compiler_command(env={})

    def test_empty_compiler_is_an_error(self):
        with self.assertRaisesRegex(ValueError, "compiler command is empty"):
            native_toolchain.compiler_command(env={"CC": ""})

    def test_linux_x86_sort_harness_reports_unsupported_hosts_as_skips(self):
        import fuzz_sort_simd
        for system, machine in (("darwin", "arm64"), ("linux", "aarch64")):
            with self.subTest(system=system, machine=machine), \
                    patch.object(fuzz_sort_simd.sys, "platform", system), \
                    patch("platform.machine", return_value=machine), \
                    patch("sys.argv", ["fuzz_sort_simd.py"]), \
                    patch.object(fuzz_sort_simd, "compiler_command") as compile_command, \
                    redirect_stdout(io.StringIO()) as output:
                fuzz_sort_simd.main()
                compile_command.assert_not_called()
                self.assertIn("SKIP", output.getvalue())

    def test_linux_x86_sort_harness_still_reaches_native_checks(self):
        import fuzz_sort_simd
        with tempfile.TemporaryDirectory() as directory, \
                patch.object(fuzz_sort_simd.sys, "platform", "linux"), \
                patch("platform.machine", return_value="x86_64"), \
                patch("sys.argv", ["fuzz_sort_simd.py"]), \
                patch.object(fuzz_sort_simd, "__file__", str(Path(directory) / "tests/fuzz_sort_simd.py")), \
                patch.dict(os.environ), \
                patch.object(fuzz_sort_simd, "compiler_command",
                             side_effect=RuntimeError("native checks reached")) as compile_command:
            with self.assertRaisesRegex(RuntimeError, "native checks reached"):
                fuzz_sort_simd.main()
            compile_command.assert_called_once()

    def test_configured_numpy_compiler_commands_also_get_explicit_sdk(self):
        from probe_numpy_capi import configured_command
        with tempfile.TemporaryDirectory() as sdk, \
                patch.object(native_toolchain.sys, "platform", "darwin"), \
                patch.dict(os.environ, {"SDKROOT": sdk, "CC": "must-not-replace-configured-cc"}):
            command = ["configured-cc", "-c", "probe.c", "-o", "probe.o"]
            for entry in ({"arguments": command}, {"command": shlex.join(command)}):
                self.assertEqual(configured_command(entry), [*command, "-isysroot", sdk])

    def test_native_siblings_use_shared_compiler_command(self):
        import ast
        for relative in NATIVE_HARNESSES:
            with self.subTest(harness=relative):
                tree = ast.parse((TESTS / relative).read_text())
                self.assertTrue(any(isinstance(node, ast.Call) and
                                    isinstance(node.func, ast.Name) and
                                    node.func.id == "compiler_command" for node in ast.walk(tree)),
                                f"{relative} bypasses shared SDK/compiler selection")

    def test_subdirectory_entrypoints_import_helper_outside_repository(self):
        with tempfile.TemporaryDirectory() as directory:
            for relative in ("numpy_support/check_backend.py", "tk_support/check_runtime.py"):
                with self.subTest(harness=relative):
                    script = ("import runpy; scope = runpy.run_path(" + repr(str(TESTS / relative)) +
                              "); assert callable(scope['compiler_command'])")
                    result = subprocess.run([sys.executable, "-I", "-c", script], cwd=directory,
                                            capture_output=True, text=True)
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


class NativeCompileTests(unittest.TestCase):
    @unittest.skipUnless(sys.platform == "darwin", "Darwin SDK regression")
    def test_standard_headers_compile_with_selected_compiler(self):
        compiler = os.environ.get("CC", "clang")
        if not shutil.which(shlex.split(compiler)[0]):
            self.skipTest("selected native compiler is unavailable")
        with tempfile.TemporaryDirectory(prefix="pyib-sdk-test-") as directory:
            source = Path(directory) / "probe.c"
            binary = Path(directory) / "probe"
            source.write_text('#include <stdio.h>\n#include <stdlib.h>\n'
                              'int main(void) { puts("native-sdk-ok"); return EXIT_SUCCESS; }\n')
            # A fresh process also proves the helper does not rely on test-runner imports/cwd.
            script = (f"import sys; sys.path.insert(0, {str(TESTS)!r}); "
                      "from native_toolchain import compiler_command; import subprocess; "
                      f"subprocess.run([*compiler_command(), {str(source)!r}, '-o', {str(binary)!r}], check=True)")
            result = subprocess.run([sys.executable, "-c", script], cwd=directory,
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            result = subprocess.run([str(binary)], capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout, "native-sdk-ok\n")


if __name__ == "__main__":
    unittest.main()
