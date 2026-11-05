#!/usr/bin/env python3
"""Generated generator/exception allocations must use saturating runtime debt."""
import os
from pathlib import Path
import re
import subprocess
import sys


def main():
    root = Path(__file__).resolve().parents[2]
    compiler = Path(os.environ.get("PYIB_TEST_COMPILER", root / "target/release/pyib"))
    out = root / "tests/.pyib_artifacts/bigint/debt-emitted"
    out.mkdir(parents=True, exist_ok=True)
    source = out / "constructors.py"
    source.write_text("def numbers():\n    yield 1\ng=numbers()\nprint(next(g))\ntry:\n    raise ValueError('x')\nexcept ValueError:\n    print('caught')\n")
    binary = out / "constructors"
    env = {**os.environ, "PYIB_FRONTEND": "bytecode", "PYIB_NO_BITCODE": "1",
           "PYIB_NO_OPT": "1", "PYIB_PYTHON": sys.executable}
    subprocess.run([str(compiler), str(source), str(binary)], env=env, check=True,
                   capture_output=True, timeout=90)
    llvm = binary.with_suffix(".ll").read_text()
    calls = re.findall(r"call\b[^@\n]*@pyib_gc_note_object_allocation\(\)", llvm)
    assert len(calls) >= 2, "generator and exception constructors must both use saturating debt"
    assert "gc_allocated_next = add" not in llvm, "unchecked generated debt increment remains"
    expected = subprocess.run([sys.executable, str(source)], capture_output=True, check=True)
    actual = subprocess.run([str(binary)], env=env, capture_output=True, check=True)
    assert (actual.stdout, actual.stderr) == (expected.stdout, expected.stderr)
    print("generated generator/exception debt: shared saturating hook and execution passed")


if __name__ == "__main__":
    main()
