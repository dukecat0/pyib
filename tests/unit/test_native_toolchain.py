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

TESTS = Path(__file__).resolve().parents[1]
for _subdir in ("lib", "fuzz", "checks"):
    sys.path.insert(0, str(TESTS / _subdir))
import native_toolchain

NATIVE_HARNESSES = (
    "fuzz/fuzz_gc.py", "fuzz/fuzz_list_bulk.py", "fuzz/fuzz_namedtuples.py", "fuzz/fuzz_thread_local.py",
    "fuzz/fuzz_string_simd.py", "fuzz/fuzz_capi.py", "fuzz/fuzz_capi_context.py",
    "fuzz/fuzz_capi_diagnostics.py", "fuzz/fuzz_capi_index.py", "fuzz/fuzz_capi_protocol.py",
    "fuzz/fuzz_numpy_capi.py", "fuzz/fuzz_numpy_arrays.py", "fuzz/fuzz_numpy_repr.py",
    "checks/probe_numpy_capi.py", "fuzz/fuzz_sort_simd.py",
    "numpy_support/check_backend.py", "tk_support/check_runtime.py",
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
                patch.object(fuzz_sort_simd, "__file__", str(Path(directory) / "tests/fuzz/fuzz_sort_simd.py")), \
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


class RuntimeDependenciesTests(unittest.TestCase):
    def test_runtime_dependencies_supply_sorted_ltm_sources_and_config(self):
        with tempfile.TemporaryDirectory(prefix="pyib runtime deps ") as directory:
            root = Path(directory)
            ltm = root / "third_party/libtommath"
            ltm.mkdir(parents=True)
            for name in ("bn_z.c", "tommath.h", "bn_a.c", "pyib_ltm_config.h"):
                (ltm / name).touch()
            flags, sources = native_toolchain.runtime_dependencies(root)
            self.assertEqual(flags, ["-I", str(ltm), "-include", str(ltm / "pyib_ltm_config.h")])
            self.assertEqual(sources, [ltm / "bn_a.c", ltm / "bn_z.c"])
            # Dependency flags belong to runtime C builds, not SDK/compiler selection
            # (which is also used for CPython extensions and C++ dispatch objects).
            with patch.object(native_toolchain.sys, "platform", "linux"):
                self.assertEqual(native_toolchain.compiler_command(env={"CC": "clang -g"}),
                                 ["clang", "-g"])

    def test_full_runtime_commands_include_dependencies_without_changing_source_filters(self):
        import importlib
        import runpy

        class CompileCaptured(Exception):
            pass

        harnesses = ("fuzz/fuzz_capi.py", "fuzz/fuzz_capi_context.py", "fuzz/fuzz_capi_diagnostics.py",
                     "fuzz/fuzz_capi_index.py", "fuzz/fuzz_capi_protocol.py", "fuzz/fuzz_gc.py",
                     "fuzz/fuzz_list_bulk.py", "fuzz/fuzz_namedtuples.py", "fuzz/fuzz_thread_local.py",
                     "fuzz/fuzz_string_simd.py", "tk_support/check_runtime.py")
        with tempfile.TemporaryDirectory(prefix="pyib runtime drivers ") as directory:
            root = Path(directory)
            ltm = root / "third_party/libtommath"
            ltm.mkdir(parents=True)
            for name in ("bn_z.c", "bn_a.c", "tommath.h", "pyib_ltm_config.h"):
                (ltm / name).touch()
            (root / "runtime/core").mkdir(parents=True)
            for name in ("bigint.c", "collect.c", "strings.c"):
                (root / "runtime/core" / name).touch()
            override = root / "custom_strings.c"
            for relative in harnesses:
                with self.subTest(harness=relative):
                    scope = (vars(importlib.import_module(Path(relative).stem))
                             if relative.startswith("fuzz/") else runpy.run_path(str(TESTS / relative)))
                    scope = scope["main"].__globals__
                    compiled = []

                    def run(command, **kwargs):
                        command = list(map(str, command))
                        if command[0] == "test-cc":
                            compiled.extend(command)
                            raise CompileCaptured
                        return subprocess.CompletedProcess(command, 0,
                            stdout='{"include_dir": "unused"}' if "--capi-config" in command else "", stderr="")

                    args = [relative]
                    if relative == "fuzz/fuzz_string_simd.py":
                        args += ["--semantics-only", "--strings-source", str(override)]
                    with patch.dict(scope, {"ROOT": root, "__file__": str(root / "tests" / relative)}), \
                            patch.dict(os.environ, {"CC": "test-cc", "PYIB_SANITIZE": "1"}), \
                            patch.object(native_toolchain.sys, "platform", "linux"), \
                            patch("sys.argv", args), patch("shutil.which", return_value="pkg-config"), \
                            patch("subprocess.run", side_effect=run):
                        with self.assertRaises(CompileCaptured):
                            scope["main"]()
                    flags, sources = native_toolchain.runtime_dependencies(root)
                    self.assertIn(shlex.join(flags), shlex.join(compiled))
                    for source in sources:
                        self.assertIn(str(source), compiled)
                    self.assertIn(str(root / "runtime/core/bigint.c"), compiled)
                    self.assertIn("-fno-sanitize-recover=all", compiled)
                    if relative in ("fuzz/fuzz_gc.py", "tk_support/check_runtime.py"):
                        self.assertNotIn(str(root / "runtime/core/collect.c"), compiled)
                    else:
                        self.assertIn(str(root / "runtime/core/collect.c"), compiled)
                    if relative == "fuzz/fuzz_string_simd.py":
                        self.assertIn(str(override), compiled)
                        self.assertNotIn(str(root / "runtime/core/strings.c"), compiled)

    def test_sort_runtime_dependencies_are_c_only_and_hashed(self):
        import fuzz_sort_simd
        import json

        class LinkCaptured(Exception):
            pass

        with tempfile.TemporaryDirectory(prefix="pyib sort deps ") as directory:
            root = Path(directory)
            inputs = ("tests/fuzz/fuzz_sort_simd.py", "tests/sort_simd/check.c", "runtime/core/bigint.c",
                      "runtime/core/sort_simd.cpp", "third_party/highway/hwy/os_rng.cc",
                      "third_party/libtommath/bn_a.c", "third_party/libtommath/bn_z.c",
                      "third_party/libtommath/tommath.h", "third_party/libtommath/pyib_ltm_config.h")
            for name in inputs:
                source = root / name
                source.parent.mkdir(parents=True, exist_ok=True)
                source.touch()
            commands = []

            def run(command, **kwargs):
                commands.append(command)
                if "--version" not in command and "-c" not in command:
                    raise LinkCaptured
                return subprocess.CompletedProcess(command, 0, stdout="test compiler", stderr="")

            with patch.object(fuzz_sort_simd, "__file__", str(root / "tests/fuzz/fuzz_sort_simd.py")), \
                    patch.object(fuzz_sort_simd.sys, "platform", "linux"), \
                    patch("platform.machine", return_value="x86_64"), \
                    patch("sys.argv", ["fuzz_sort_simd.py", "--cc", "test-cc", "--cxx", "test-cxx"]), \
                    patch.dict(os.environ, {"PYIB_SANITIZE": "1"}), \
                    patch("subprocess.run", side_effect=run):
                with self.assertRaises(LinkCaptured):
                    fuzz_sort_simd.main()
            flags, sources = native_toolchain.runtime_dependencies(root)
            c_commands = [command for command in commands if command[0] == "test-cc" and "-c" in command]
            compiled = [command[command.index("-c") + 1] for command in c_commands]
            for source in sources:
                self.assertIn(str(source), compiled)
            for command in c_commands:
                self.assertIn(shlex.join(flags), shlex.join(command))
                self.assertIn("-fsanitize=address,undefined,float-cast-overflow", command)
            cpp_commands = [command for command in commands if command[0] == "test-cxx" and "-c" in command]
            self.assertEqual(len(cpp_commands), 2)
            for command in [*cpp_commands, commands[-1]]:
                self.assertNotIn("-include", command)
                self.assertNotIn(flags[1], command)
            manifest = json.loads((root / "tests/.pyib_artifacts/sort_simd/sanitized/results.json").read_text())
            for relative in inputs:
                self.assertIn(relative, manifest["source_sha256"])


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
            script = (f"import sys; sys.path.insert(0, {str(TESTS / 'lib')!r}); "
                      "from native_toolchain import compiler_command; import subprocess; "
                      f"subprocess.run([*compiler_command(), {str(source)!r}, '-o', {str(binary)!r}], check=True)")
            result = subprocess.run([sys.executable, "-c", script], cwd=directory,
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            result = subprocess.run([str(binary)], capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout, "native-sdk-ok\n")


if __name__ == "__main__":
    unittest.main()
