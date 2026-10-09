#!/usr/bin/env python3
"""Handoff contracts, emitted work removal and finalized-analysis regressions."""
from __future__ import annotations
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PYIB = ROOT / "target/release/pyib"
ARTIFACTS = ROOT / "tests/.pyib_artifacts/architecture_checks"

def run(args, env):
    return subprocess.run(args, cwd=ROOT, env=env, capture_output=True, timeout=120)

def body(ir, name):
    found = re.search(r"^define[^\n]*@py_fn___main___" + name + r"\([^\n]*\{\n(.*?)^}", ir, re.M | re.S)
    if not found:
        # sanitize_ident replaces the ':' with '_', without adding a separator.
        found = re.search(r"^define[^\n]*@py_fn___main___?" + name + r"\([^\n]*\{\n(.*?)^}", ir, re.M | re.S)
    assert found, f"missing emitted function {name}"
    return found.group(1)

def main():
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    for key in ("PYIB_NO_OPT", "PYIB_EMIT_IR", "PYIB_TIMINGS", "PYIB_JIT_BITCODE", "PYIB_NO_BITCODE", "PYIB_DISABLE_NEW_OPTIMIZATIONS"):
        env.pop(key, None)
    checks = 0
    for fixture in ("architecture_contracts.py", "architecture_analysis.py", "source_dict_literals.py"):
        script = ROOT / "tests" / fixture
        expected = run([sys.executable, str(script)], env)
        assert expected.returncode == 0, expected.stderr
        for bitcode in (False, True):
            selected = {**env, "PYIB_FRONTEND": "bytecode", "PYIB_GC_STRESS": "1"}
            selected["PYIB_JIT_BITCODE" if bitcode else "PYIB_NO_BITCODE"] = "1"
            for generic in (False, True):
                settings = {**selected, **({"PYIB_DISABLE_NEW_OPTIMIZATIONS": "1"} if generic else {})}
                actual = run([str(PYIB), "--jit", str(script)], settings)
                assert (actual.returncode, actual.stdout) == (0, expected.stdout), (fixture, actual.stderr, actual.stdout, expected.stdout)
                checks += 1
            binary = ARTIFACTS / (script.stem + ("_bitcode" if bitcode else "_archive"))
            built = run([str(PYIB), str(script), str(binary)], selected)
            assert built.returncode == 0, built.stderr
            actual = run([str(binary)], selected)
            assert (actual.returncode, actual.stdout) == (0, expected.stdout), (fixture, actual.stderr, actual.stdout)
            checks += 1
    script = ROOT / "tests/source_dict_literals.py"
    expected = run([sys.executable, str(script)], env)
    actual = run([str(PYIB), "--jit", str(script)], {**env, "PYIB_FRONTEND": "source-only"})
    assert (actual.returncode, actual.stdout) == (0, expected.stdout), actual.stderr
    checks += 1
    # Narrow IR assertions use unoptimized archive IR, before LLVM can hide
    # the compiler's decision by inlining or deleting an entire function.
    shapes = ARTIFACTS / "shapes.py"
    shapes.write_text('''def scalar(n):
    xs = [n, n + 1]
    alias = xs
    return alias[0] + xs[-1] + len(alias)
def counts(n):
    d = {"x": 1}
    return d["x"] + n
class A:
    def method(self):
        return 3
class B:
    def method(self):
        return 4
def mono():
    a = A()
    return a.method()
print(scalar(2), counts(2), mono())
''')
    ir = {}
    for generic in (False, True):
        settings = {**env, "PYIB_FRONTEND": "bytecode", "PYIB_NO_OPT": "1", "PYIB_NO_BITCODE": "1"}
        if generic: settings["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
        actual = run([str(PYIB), "--jit", str(shapes)], settings)
        assert (actual.returncode, actual.stdout) == (0, b"7 3 3\n"), (actual.stderr, actual.stdout)
        # JIT serialization is only performed when explicitly requested.
        binary = ARTIFACTS / ("shapes_generic" if generic else "shapes_specialized")
        built = run([str(PYIB), str(shapes), str(binary)], settings)
        assert built.returncode == 0, built.stderr
        ir[generic] = binary.with_suffix(".ll").read_text()
    assert "call double @pyib_list_new" not in body(ir[False], "scalar")
    assert "call double @pyib_list_new" in body(ir[True], "scalar")
    assert "scalar_add" in body(ir[False], "counts")
    assert "add_concat" not in body(ir[False], "counts")
    assert "add_concat" in body(ir[True], "counts")
    assert "dispatch_hit" not in body(ir[False], "mono")
    assert "dispatch_hit" in body(ir[True], "mono")
    checks += 6
    chain = ARTIFACTS / "long_chain.py"
    chain.write_text("def f0(n):\n    return n + 1\n" + "".join(
        f"def f{i}(n):\n    return f{i-1}(n)\n" for i in range(1, 100)) + "print(f99(2))\n")
    actual = run([str(PYIB), "--jit", str(chain)], {**env, "PYIB_FRONTEND": "source-only", "PYIB_TIMINGS": "1"})
    assert (actual.returncode, actual.stdout) == (0, b"3\n"), actual.stderr
    records = [json.loads(line.removeprefix(b"pyib-timing ")) for line in actual.stderr.splitlines() if line.startswith(b"pyib-timing ")]
    assert any(r.get("converged") and r.get("unit_caps") == 0 for r in records), records
    assert all(r.get("caps", 0) == 0 for r in records), records
    checks += 1
    error_cases = [
        ("uncaught_eq", "class Bomb:\n    def __eq__(self, other):\n        raise ValueError('boom')\nx = Bomb()\ny = Bomb()\nprint(x == y)\nprint('after')\n", b"ValueError"),
        ("dict_range", "def f():\n    d = {'x': 9007199254740991}\n    return d['x'] + 2\nprint(f())\n", b"2**53"),
        ("unsupported_list", "a=[1]\na *= 2\nprint(a)\n", b"list *= is not supported"),
    ]
    import importlib.util
    if importlib.util.find_spec("numpy") is not None:
        error_cases.append(("unsupported_array", "import numpy as np\ndef add(v):\n    v += 1\n    return v\nfunctions = [add]\nprint(functions[0](np.array([1,2])))\nprint('after')\n", b"array += is not supported"))
    else:
        print("note: 4 array-refusal checks skipped -- numpy unavailable")
    for name, text, message in error_cases:
        path = ARTIFACTS / (name + ".py"); path.write_text(text)
        for bitcode in (False, True):
            settings = {**env, "PYIB_FRONTEND": "bytecode", ("PYIB_JIT_BITCODE" if bitcode else "PYIB_NO_BITCODE"): "1"}
            actual = run([str(PYIB), "--jit", str(path)], settings)
            assert actual.returncode == 1 and message in actual.stderr and b"after" not in actual.stdout, (name, actual.stderr, actual.stdout)
            binary = ARTIFACTS / (name + str(bitcode))
            built = run([str(PYIB), str(path), str(binary)], settings)
            assert built.returncode == 0, built.stderr
            actual = run([str(binary)], settings)
            assert actual.returncode == 1 and message in actual.stderr, (name, actual.stderr)
            checks += 2
    print(f"{checks} architecture contract and emitted-IR checks passed")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
