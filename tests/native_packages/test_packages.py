"""Package discovery and native execution; no package code runs at build time."""
import ast
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location("python_packages", ROOT / "src/python_bridge/python_packages.py")
packages = importlib.util.module_from_spec(spec)
spec.loader.exec_module(packages)
PYIB = ROOT / "target/release/pyib"
ARTIFACTS = ROOT / "tests/.pyib_artifacts/native_packages"


def temporary_directory():
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    return tempfile.TemporaryDirectory(prefix="case-", dir=ARTIFACTS)


# A PYIB_SANITIZE=1 build has no JIT: its runtime is an instrumented archive,
# not bitcode ORC can load.
JIT = os.environ.get("PYIB_SANITIZE") != "1"


def run_jit(script, env, *, cwd=None, timeout=60, text=False, compiler=None):
    """`pyib --jit script`; under PYIB_SANITIZE=1, the same program built as an
    executable and run, so a JIT-only check still runs the instrumented
    runtime. The compile's notes lead stderr either way, as the JIT prints
    them before the program runs."""
    compiler = str(compiler or PYIB)
    if JIT:
        return subprocess.run([compiler, "--jit", str(script)], cwd=cwd, env=env,
                              capture_output=True, timeout=timeout, text=text)
    with temporary_directory() as directory:
        binary = Path(directory) / "jit-stand-in"
        built = subprocess.run([compiler, str(script), str(binary)], cwd=cwd, env=env,
                               capture_output=True, timeout=timeout, text=text)
        if built.returncode:
            return built
        ran = subprocess.run([str(binary)], cwd=cwd, env=env, capture_output=True,
                             timeout=timeout, text=text)
        return subprocess.CompletedProcess(ran.args, ran.returncode, ran.stdout,
                                           built.stderr + ran.stderr)


class Discovery(unittest.TestCase):
    def setUp(self):
        self.tmp = temporary_directory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.local = self.root / "local"
        self.external = self.root / "external"
        self.local.mkdir()
        self.external.mkdir()
        self.environment = patch.dict(os.environ, {"PYIB_PACKAGE_PATH": str(self.external)})
        self.environment.start()
        self.addCleanup(self.environment.stop)

    def write(self, path, source):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(source, encoding="utf-8")

    def test_discovery_never_executes_package_initializers(self):
        self.write(self.external / "pkg/__init__.py", 'raise RuntimeError("executed")\n')
        self.write(self.external / "pkg/child.py", "value = 7\n")
        resolver = packages.PackageResolver(str(self.local), [])
        self.assertEqual(resolver.find("pkg.child"), (str(self.external / "pkg/child.py"), False))
        self.assertNotIn("pkg", sys.modules)

    def test_local_package_keeps_ownership_of_submodules(self):
        self.write(self.local / "pkg/__init__.py", "")
        self.write(self.external / "pkg/__init__.py", "")
        self.write(self.external / "pkg/child.py", "value = 7\n")
        resolver = packages.PackageResolver(str(self.local), [])
        self.assertEqual(resolver.find("pkg"), (str(self.local / "pkg/__init__.py"), True))
        self.assertIsNone(resolver.find("pkg.child"))

    def test_nested_namespace_packages(self):
        self.write(self.external / "ns/inner/leaf.py", "value = 7\n")
        resolver = packages.PackageResolver(str(self.local), [])
        self.assertEqual(resolver.find("ns.inner"), (None, True))
        self.assertEqual(resolver.find("ns.inner.leaf"), (str(self.external / "ns/inner/leaf.py"), False))

    def test_namespace_packages_span_roots(self):
        self.write(self.local / "ns/one.py", "value = 1\n")
        self.write(self.external / "ns/two.py", "value = 2\n")
        resolver = packages.PackageResolver(str(self.local), [])
        self.assertEqual(resolver.find("ns.one"), (str(self.local / "ns/one.py"), False))
        self.assertEqual(resolver.find("ns.two"), (str(self.external / "ns/two.py"), False))

    def test_regular_package_wins_over_earlier_namespace(self):
        self.write(self.local / "pkg/local.py", "")
        self.write(self.external / "pkg/__init__.py", "")
        resolver = packages.PackageResolver(str(self.local), [])
        self.assertEqual(resolver.find("pkg"), (str(self.external / "pkg/__init__.py"), True))
        self.assertIsNone(resolver.find("pkg.local"))

    def test_native_modules_are_not_replaced_with_installed_sources(self):
        self.write(self.external / "numpy/__init__.py", 'raise RuntimeError("wrong implementation")\n')
        resolver = packages.PackageResolver(str(self.local), ["numpy", "os.path"])
        self.assertIsNone(resolver.find("numpy"))
        self.assertIsNone(resolver.find("os.path"))

    def test_partially_native_package_allows_unregistered_submodules(self):
        stdlib = self.root / "stdlib"
        self.write(stdlib / "collections/__init__.py", 'raise RuntimeError("native parent")\n')
        self.write(stdlib / "collections/abc.py", "value = 1\n")
        self.write(stdlib / "urllib/__init__.py", 'raise RuntimeError("native parent")\n')
        self.write(stdlib / "urllib/parse.py", 'raise RuntimeError("native child")\n')
        self.write(stdlib / "urllib/request.py", "value = 2\n")
        self.write(self.local / "math.py", "value = 99\n")
        with patch.dict(os.environ, {"PYIB_STDLIB_PATH": str(stdlib)}):
            resolver = packages.PackageResolver(
                str(self.local), ["collections", "urllib", "urllib.parse", "math"]
            )
            self.assertIsNone(resolver.find("collections"))
            self.assertEqual(resolver.find("collections.abc"), (str(stdlib / "collections/abc.py"), False))
            self.assertIsNone(resolver.find("urllib"))
            self.assertIsNone(resolver.find("urllib.parse"))
            self.assertEqual(resolver.find("urllib.request"), (str(stdlib / "urllib/request.py"), False))
            self.assertEqual(resolver.find("math"), (str(self.local / "math.py"), False))

    def test_stdlib_fallback_and_precedence(self):
        stdlib = self.root / "stdlib"
        site_dir = self.root / "site"
        self.write(stdlib / "pure_mod.py", "source = 'stdlib'\n")
        self.write(stdlib / "override_mod.py", "source = 'stdlib'\n")
        self.write(self.external / "override_mod.py", "source = 'package_path'\n")
        self.write(site_dir / "pure_mod.py", "source = 'site'\n")
        with patch.dict(os.environ, {"PYIB_STDLIB_PATH": str(stdlib)}), \
             patch.object(packages, "package_install_paths", return_value=([str(site_dir)], False)):
            resolver = packages.PackageResolver(str(self.local), [])
            self.assertEqual(resolver.find("override_mod"), (str(self.external / "override_mod.py"), False))
            self.assertEqual(resolver.find("pure_mod"), (str(stdlib / "pure_mod.py"), False))
            self.assertTrue(resolver.is_stdlib_source(str(stdlib / "pure_mod.py")))
            self.assertFalse(resolver.is_stdlib_source(str(self.external / "override_mod.py")))
            (self.external / "override_mod.py").unlink()
            fallback = packages.PackageResolver(str(self.local), [])
            self.assertEqual(fallback.find("override_mod"), (str(stdlib / "override_mod.py"), False))

    def test_default_stdlib_fallback_finds_host_pure_python_module(self):
        with patch.dict(os.environ, {"PYIB_STDLIB_PATH": ""}):
            resolver = packages.PackageResolver(str(self.local), ["math"])
            found = resolver.find("colorsys")
            self.assertIsNotNone(found)
            self.assertTrue(found[0].endswith("colorsys.py"))
            self.assertFalse(found[1])
            self.assertTrue(resolver.is_stdlib_source(found[0]))

    def test_declarative_pth_without_executable_lines(self):
        self.write(self.external / "paths.pth", "extra\nimport sys; raise RuntimeError('executed')\n")
        self.write(self.external / "extra/pkg/__init__.py", "")
        resolver = packages.PackageResolver(str(self.local), [])
        self.assertEqual(resolver.find("pkg"), (str(self.external / "extra/pkg/__init__.py"), True))

    def test_sourceless_bytecode_is_explicitly_refused(self):
        import py_compile
        source = self.external / "only_bytecode.py"
        self.write(source, "value = 1\n")
        py_compile.compile(str(source), cfile=str(source.with_suffix(".pyc")), doraise=True)
        source.unlink()
        resolver = packages.PackageResolver(str(self.local), [])
        with self.assertRaisesRegex(ValueError, "sourceless bytecode"):
            resolver.find("only_bytecode")

    def test_virtual_environment_does_not_search_global_packages(self):
        import site
        prefix = self.root / "venv"
        self.write(prefix / "pyvenv.cfg", "include-system-site-packages = false\n")
        with patch.object(sys, "executable", str(prefix / "bin/python3")):
            paths, allow_user = packages.package_install_paths()
        self.assertFalse(allow_user)
        self.assertTrue(paths)
        self.assertTrue(all(Path(path).is_relative_to(prefix) for path in paths), paths)
        self.assertFalse(set(paths).intersection(site.getsitepackages()))

    def test_virtual_environment_can_explicitly_include_system_packages(self):
        import site
        prefix = self.root / "venv"
        self.write(prefix / "pyvenv.cfg", "include-system-site-packages = true\n")
        with patch.object(sys, "executable", str(prefix / "bin/python3")):
            paths, allow_user = packages.package_install_paths()
        self.assertTrue(allow_user)
        self.assertTrue(set(site.getsitepackages([sys.base_prefix])).issubset(paths))


class TypingGuards(unittest.TestCase):
    def folded(self, source):
        tree = packages.erase_type_checking(ast.parse(source))
        return ast.unparse(ast.fix_missing_locations(tree))

    def test_alias_and_else(self):
        source = "from typing import TYPE_CHECKING as TC\nif TC:\n import missing\nelse:\n value = 3\n"
        result = self.folded(source)
        self.assertNotIn("missing", result)
        self.assertIn("value = 3", result)

    def test_module_alias_and_negation(self):
        source = "import typing as t\nif not t.TYPE_CHECKING:\n value = 3\nelse:\n import missing\n"
        self.assertNotIn("missing", self.folded(source))

    def test_nested_shadowing_is_preserved(self):
        source = "from typing import TYPE_CHECKING\ndef f(TYPE_CHECKING):\n if TYPE_CHECKING:\n  return 7\n return 9\n"
        self.assertIn("if TYPE_CHECKING:", self.folded(source))

    def test_rebinding_is_preserved(self):
        source = "from typing import TYPE_CHECKING\nTYPE_CHECKING = True\nif TYPE_CHECKING:\n value = 7\n"
        self.assertIn("if TYPE_CHECKING:", self.folded(source))

    def test_guards_before_import_are_preserved(self):
        source = "if TYPE_CHECKING:\n value = 7\nfrom typing import TYPE_CHECKING\n"
        self.assertIn("if TYPE_CHECKING:", self.folded(source))

    def test_false_only_suites_stay_valid(self):
        source = "from typing import TYPE_CHECKING\nclass C:\n if TYPE_CHECKING:\n  import missing\n"
        compile(self.folded(source), "<folded>", "exec")

    def test_imported_module_demo_is_removed_before_import_discovery(self):
        tree = ast.parse('if __name__ == "__main__":\n from missing import Demo\nelse:\n value = 7\n')
        result = ast.unparse(packages.erase_type_checking(tree, "library"))
        self.assertNotIn("missing", result)
        self.assertIn("value = 7", result)

    def test_main_guard_and_reversed_comparison(self):
        tree = ast.parse('if "__main__" == __name__:\n value = 7\n')
        self.assertIn("value = 7", ast.unparse(packages.erase_type_checking(tree, "__main__")))

    def test_module_name_shadowing_is_not_folded(self):
        tree = ast.parse('__name__ = "__main__"\nif __name__ == "__main__":\n value = 7\n')
        self.assertIn("if __name__", ast.unparse(packages.erase_type_checking(tree, "library")))


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires a Linux/macOS pyib build")
class NativePackages(unittest.TestCase):
    def test_source_only_package_reexport_aliases(self):
        compiler = os.environ.get("PYIB_TEST_BINARY", str(PYIB))
        env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="source-only",
                   PYIB_PYTHON="/nonexistent/source-reexports-must-not-use-python")
        for key in ("PYIB_JIT_BITCODE", "PYIB_NO_BITCODE", "PYIB_EMIT_IR", "PYIB_TIMINGS"):
            env.pop(key, None)
        for layout in ("file", "package"):
            for member in ("Counter", "double"):
                with tempfile.TemporaryDirectory(prefix="pyib-source-reexports-") as directory:
                    root = Path(directory)
                    package = root / "shapes"
                    package.mkdir()
                    # These names differ only in case from the re-export. On
                    # case-insensitive filesystems they must not be discovered
                    # again as phantom shapes.Counter / shapes.double modules.
                    module = "counter" if member == "Counter" else "DOUBLE"
                    if layout == "file":
                        implementation = package / (module + ".py")
                    else:
                        implementation = package / module / "__init__.py"
                        implementation.parent.mkdir()
                    implementation.write_text(
                        "FACTOR = 2\nclass Counter:\n"
                        "    def __init__(self, start=3):\n        self.value = start\n"
                        "    def add(self, amount):\n        self.value += amount\n"
                        "        return self.value\n"
                        "def double(value):\n    return value * FACTOR\n")
                    (package / "__init__.py").write_text(
                        f"from .{module} import Counter, double\n")
                    script = root / "packages.py"
                    script.write_text(
                        "from shapes import Counter as C, double as twice\n"
                        "c = C()\nprint(c.add(4), c.value, twice(5))\n")
                    reference = subprocess.run([sys.executable, str(script)], env=env,
                                               capture_output=True, text=True, timeout=30)
                    self.assertEqual((reference.returncode, reference.stdout, reference.stderr),
                                     (0, "7 7 10\n", ""))
                    for bare in (False, True):
                        source = script.name if bare else str(script)
                        for mode in ("aot", "jit"):
                            with self.subTest(layout=layout, member=member, mode=mode, bare=bare):
                                if mode == "aot":
                                    binary = root / "native"
                                    built = subprocess.run([compiler, source, str(binary)], cwd=root,
                                                           env=env, capture_output=True, text=True, timeout=120)
                                    self.assertEqual(built.returncode, 0, built.stderr)
                                    actual = subprocess.run([str(binary)], cwd=root, env=env,
                                                            capture_output=True, text=True, timeout=120)
                                else:
                                    actual = run_jit(source, env, cwd=root, timeout=120, text=True,
                                                     compiler=compiler)
                                self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                                 (0, reference.stdout, ""))

    def test_build_interpreter_virtual_environment_is_used_with_no_site(self):
        import venv
        with temporary_directory() as directory:
            root = Path(directory)
            prefix = root / "venv"
            venv.EnvBuilder(with_pip=False, symlinks=True).create(prefix)
            interpreter = prefix / "bin/python"
            location = subprocess.run([str(interpreter), "-c",
                                       "import sysconfig; print(sysconfig.get_paths()['purelib'])"],
                                      capture_output=True, text=True, timeout=30)
            self.assertEqual(location.returncode, 0, location.stderr)
            (Path(location.stdout.strip()) / "env_only.py").write_text("def answer():\n return 42\n")
            script = root / "program.py"
            script.write_text("from env_only import answer\nprint(answer())\n")
            env = dict(os.environ, PYIB_PYTHON=str(interpreter), PYIB_STRICT="1", PYIB_FRONTEND="bytecode")
            env.pop("PYIB_PACKAGE_PATH", None)
            binary = root / "program"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            actual = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent",
                                    PYIB_PYTHON="/nonexistent"), capture_output=True, timeout=15)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr), (0, b"42\n", b""))

    def test_external_packages_compile_to_standalone_program(self):
        with temporary_directory() as directory:
            root = Path(directory)
            libraries = root / "libraries"
            package = libraries / "sample"
            package.mkdir(parents=True)
            (package / "__init__.py").write_text('from . import child\nprint("init")\n')
            (package / "child.py").write_text('from .math import double\nvalue = double(21)\n')
            (package / "math.py").write_bytes(b'# coding: latin-1\nword = "caf\xe9"\ndef double(n):\n return n * 2\nif __name__ == "__main__":\n import unavailable_demo_dependency\n')
            namespace = libraries / "ns/inner"
            namespace.mkdir(parents=True)
            (namespace / "leaf.py").write_text("value = 7\n")
            script = root / "main.py"
            script.write_text(
                'from typing import TYPE_CHECKING\n'
                'if TYPE_CHECKING:\n from sample import Missing\n'
                'from sample import child\nfrom ns.inner import leaf\n'
                'from sample.math import word\nprint(child.value, leaf.value, word)\n'
            )
            env = dict(os.environ, PYIB_PACKAGE_PATH=str(libraries), PYIB_PYTHON=sys.executable,
                       PYIB_STRICT="1", PYIB_FRONTEND="bytecode")
            expected = "init\n42 7 café\n"
            for runtime in ("archive", "bitcode"):
                with self.subTest(runtime=runtime):
                    env.pop("PYIB_NO_BITCODE", None)
                    env.pop("PYIB_JIT_BITCODE", None)
                    if runtime == "archive":
                        env["PYIB_NO_BITCODE"] = "1"
                    else:
                        env["PYIB_JIT_BITCODE"] = "1"
                    if not os.environ.get("PYIB_SANITIZE"):
                        jit = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                             capture_output=True, text=True, timeout=60)
                        self.assertEqual((jit.returncode, jit.stdout, jit.stderr), (0, expected, ""))
                    binary = root / ("native-" + runtime)
                    built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                           capture_output=True, text=True, timeout=60)
                    self.assertEqual(built.returncode, 0, built.stderr)
                    hidden = root / "hidden-libraries"
                    libraries.rename(hidden)
                    try:
                        # No Python executable, package source, or original script.
                        script.rename(root / "hidden-main.py")
                        standalone = dict(os.environ, PATH="/nonexistent", PYIB_PYTHON="/nonexistent",
                                          PYIB_PACKAGE_PATH="/nonexistent", PYTHONPATH="/nonexistent")
                        ran = subprocess.run([str(binary)], env=standalone,
                                             capture_output=True, text=True, timeout=10)
                        self.assertEqual((ran.returncode, ran.stdout, ran.stderr), (0, expected, ""))
                    finally:
                        hidden.rename(libraries)
                        (root / "hidden-main.py").rename(script)


if __name__ == "__main__":
    unittest.main()
