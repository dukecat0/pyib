"""Accessor preservation plus native descriptor effects and GC rooting."""
import ast
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import unittest

from test_packages import PYIB, ROOT, temporary_directory

spec = importlib.util.spec_from_file_location("python_descriptors", ROOT / "src/python_bridge/python_descriptors.py")
descriptors = importlib.util.module_from_spec(spec)
spec.loader.exec_module(descriptors)


class AccessorUnits(unittest.TestCase):
    def test_accessors_have_distinct_units(self):
        tree = ast.parse('class C:\n @property\n def x(self): return 1\n @x.setter\n def x(self, value): pass\n @x.deleter\n def x(self): pass\n')
        tree = ast.fix_missing_locations(descriptors.lower_property_accessors(tree))
        code = compile(tree, "<accessors>", "exec")
        body = next(c for c in code.co_consts if hasattr(c, "co_name") and c.co_name == "C")
        self.assertEqual([c.co_name for c in body.co_consts if hasattr(c, "co_name")],
                         ["x", "$pyib$set$x", "$pyib$del$x"])

    def test_unresolved_descriptor_expressions_are_not_rewritten(self):
        tree = ast.parse('class C:\n @other.setter\n def x(self, value): pass\n')
        transformed = descriptors.lower_property_accessors(tree)
        self.assertEqual(transformed.body[0].body[0].name, "x")
        self.assertEqual(len(transformed.body[0].body[0].decorator_list), 1)

    def test_ordinary_redefinition_still_shadows(self):
        tree = ast.parse('class C:\n @property\n def x(self): return 1\n def x(self): return 2\n @x.setter\n def x(self, value): pass\n')
        transformed = descriptors.lower_property_accessors(tree)
        self.assertEqual([node.name for node in transformed.body[0].body], ["x", "x", "x"])


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires Linux/macOS pyib")
class NativeDescriptors(unittest.TestCase):
    def test_runtime_descriptor_copy_is_explicitly_refused(self):
        source = '''class Base:
    @property
    def value(self):
        return 1

class Derived(Base):
    @Base.value.setter
    def value(self, new):
        pass

print(Derived().value)
'''
        with temporary_directory() as directory:
            script = Path(directory) / "descriptor_copy.py"
            script.write_text(source, encoding="utf-8")
            env = dict(os.environ, PYIB_STRICT="1", PYIB_PYTHON=sys.executable,
                       PYIB_FRONTEND="bytecode")
            for mode in ("jit", "aot"):
                with self.subTest(mode=mode):
                    command = [str(PYIB), "--jit", str(script)] if mode == "jit" else [
                        str(PYIB), str(script), str(Path(directory) / "descriptor-copy")]
                    result = subprocess.run(command, env=env, capture_output=True, timeout=60)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(b"unresolved property setter", result.stderr)

    def test_accessors_match_python_in_native_modes(self):
        script = ROOT / "tests/cases/property_setters.py"
        reference = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=15)
        self.assertEqual(reference.returncode, 0, reference.stderr)
        with temporary_directory() as directory:
            for optimize in (True, False):
                for linkage in ("archive", "bitcode"):
                    with self.subTest(optimize=optimize, linkage=linkage):
                        env = dict(os.environ, PYIB_STRICT="1", PYIB_PYTHON=sys.executable,
                                   PYIB_FRONTEND="bytecode", PYIB_GC_STRESS="1")
                        for name in ("PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_NO_OPT"):
                            env.pop(name, None)
                        if linkage == "archive":
                            env["PYIB_NO_BITCODE"] = "1"
                        else:
                            env["PYIB_JIT_BITCODE"] = "1"
                        if not optimize:
                            env["PYIB_NO_OPT"] = "1"
                        binary = Path(directory) / ("descriptors-" + linkage + str(optimize))
                        built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                               capture_output=True, timeout=60)
                        self.assertEqual(built.returncode, 0, built.stderr)
                        actual = subprocess.run([str(binary)], env=dict(env, PATH="/nonexistent",
                                                PYIB_PYTHON="/nonexistent"), capture_output=True, timeout=15)
                        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                         (reference.returncode, reference.stdout, reference.stderr))
                        if not os.environ.get("PYIB_SANITIZE"):
                            jit = subprocess.run([str(PYIB), "--jit", str(script)], env=env,
                                                 capture_output=True, timeout=60)
                            self.assertEqual((jit.returncode, jit.stdout, jit.stderr),
                                             (reference.returncode, reference.stdout, built.stderr + reference.stderr))


if __name__ == "__main__":
    unittest.main()
