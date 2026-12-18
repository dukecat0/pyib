#!/usr/bin/env python3
"""LC-3 semantic checks against CPython, strict native AOT and JIT.

Run after cargo build --release. Uses temporary files; no external dependencies.
"""
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def check_host_cli(directory, env):
    sys.path.insert(0, str(ROOT / "examples/lc3"))
    spec = importlib.util.spec_from_file_location("lc3_host", ROOT / "examples/lc3/run.py")
    host = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(host)
    image = Path(directory) / "hello.obj"
    words = [0x3000, 0xE002, 0xF022, 0xF025, 72, 105, 10, 0]
    image.write_bytes(b"".join(word.to_bytes(2, "big") for word in words))
    origin, loaded = host.read_object(image)
    assert origin == 0x3000 and loaded == words[1:]
    assert run([sys.executable, str(ROOT / "examples/lc3/run.py"), str(image)], env) == "Hi\n"
    for data in [b"", b"\x30", b"\x30\x00\x12", b"\xff\xff\x00\x00\x00\x00"]:
        image.write_bytes(data)
        try:
            host.read_object(image)
        except ValueError:
            pass
        else:
            raise AssertionError("malformed object accepted")
    # Input trap and CLI option handling.
    image.write_bytes(bytes.fromhex("3000 f020 f021 f025"))
    assert run([sys.executable, str(ROOT / "examples/lc3/run.py"),
                str(image), "--input", "Q", "--max-steps", "3"], env) == "Q"
    result = subprocess.run([sys.executable, str(ROOT / "examples/lc3/run.py"), str(image)],
                            capture_output=True, text=True, timeout=10)
    assert result.returncode == 1 and "input exhausted" in result.stderr
    print("CPython object loader and CLI passed")

# A PYIB_SANITIZE=1 build has no JIT (its runtime is not bitcode), so the JIT
# runs are left to the other builds.
JIT = os.environ.get("PYIB_SANITIZE") != "1"


def run(args, env):
    result = subprocess.run(args, cwd=ROOT, env=env, capture_output=True,
                            text=True, timeout=180)
    if result.returncode:
        raise AssertionError(f"{args}: exit {result.returncode}\n"
                             f"{result.stdout}\n{result.stderr}")
    return result.stdout


def main():
    vm_source = (ROOT / "examples/lc3/vm.py").read_text()
    cases = (ROOT / "tests/lc3_support/cases.py").read_text()
    cases = cases.replace("from vm import LC3, sext\n", "")
    env = dict(os.environ, PYIB_STRICT="1")
    compiler = str(ROOT / "target/release/pyib")
    sys.path[:0] = [str(ROOT / "examples/lc3"), str(ROOT / "tests/lc3_support")]
    from tools_checks import check_tools
    check_tools(ROOT)
    with tempfile.TemporaryDirectory(prefix="pyib-lc3-") as directory:
        check_host_cli(directory, env)
        source = Path(directory) / "checks.py"
        binary = Path(directory) / "checks"
        source.write_text(vm_source + "\n" + cases)
        expected = run([sys.executable, str(source)], env)
        for frontend in ["bytecode", "source-only"]:
            current = dict(env, PYIB_FRONTEND=frontend)
            run([compiler, str(source), str(binary)], current)
            assert run([str(binary)], current) == expected, frontend + " AOT mismatch"
            if JIT:
                assert run([compiler, "--jit", str(source)], current) == expected, frontend + " JIT mismatch"
            print(frontend + ": native AOT and JIT passed")
        fixture = Path(directory) / "binary.dat"
        fixture.write_bytes(bytes(range(256)))
        features = Path(directory) / "features.py"
        features.write_text((ROOT / "tests/lc3_support/native_features.py").read_text()
                            .replace("BINARY_FIXTURE", str(fixture))
                            .replace("MISSING_FIXTURE", str(fixture) + ".missing"))
        expected_features = run([sys.executable, str(features)], env)
        for frontend in ["bytecode", "source-only"]:
            current = dict(env, PYIB_FRONTEND=frontend)
            if frontend == "source-only":
                current["PYIB_PYTHON"] = "/nonexistent/pyib-native-source-only"
            run([compiler, str(features), str(binary)], current)
            assert run([str(binary)], current) == expected_features
            if JIT:
                assert run([compiler, "--jit", str(features)], current) == expected_features
        print("Native binary files and runtime type checks passed")
        package = Path(directory) / "shapes"
        package.mkdir()
        (package / "__init__.py").write_text("from .counter import Counter, double\n")
        (package / "counter.py").write_text(
            "FACTOR = 2\nclass Counter:\n    def __init__(self, start=3):\n        self.value = start\n"
            "    def add(self, amount):\n        self.value += amount\n        return self.value\n"
            "def double(value):\n    return value * FACTOR\n")
        package_main = Path(directory) / "packages.py"
        package_main.write_text("from shapes import Counter as C, double as twice\nc = C()\nprint(c.add(4), c.value, twice(5))\n")
        expected_package = run([sys.executable, str(package_main)], env)
        for frontend in ["bytecode", "source-only"]:
            current = dict(env, PYIB_FRONTEND=frontend)
            if frontend == "source-only":
                current["PYIB_PYTHON"] = "/nonexistent/pyib-native-source-only"
            run([compiler, str(package_main), str(binary)], current)
            assert run([str(binary)], current) == expected_package
            if JIT:
                assert run([compiler, "--jit", str(package_main)], current) == expected_package
        print("Package imports, class/function aliases and class defaults passed")
        demo = str(ROOT / "examples/lc3/main.py")
        expected_demo = run([sys.executable, demo], env)
        run([compiler, demo, str(binary)], env)
        assert run([str(binary)], env) == expected_demo
        if JIT:
            assert run([compiler, "--jit", demo], env) == expected_demo
        print("Multi-module demo AOT and JIT passed")
        image = Path(directory) / "echo.obj"
        image.write_bytes(bytes.fromhex("3000 f020 f021 f025"))
        cli = str(ROOT / "examples/lc3/run.py")
        for frontend in ["bytecode", "source-only"]:
            current = dict(env, PYIB_FRONTEND=frontend)
            run([compiler, cli, str(binary)], current)
            options = [str(image), "--input", "Q", "--max-steps", "3"]
            assert run([str(binary)] + options, current) == "Q"
            if JIT:
                assert run([compiler, "--jit", cli] + options, current) == "Q"
        print("Native .obj CLI AOT and JIT passed")
    print(expected, end="")


if __name__ == "__main__":
    main()
