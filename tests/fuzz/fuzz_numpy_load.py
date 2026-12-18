#!/usr/bin/env python3
"""Differential fuzz of `np.load` against NumPy.

A `fuzz_*` harness: it generates its own corpus and reports itself, so
`run_compare.py` runs it rather than collecting it as a test.

NumPy writes a corpus of `.npy` files -- every dtype pyib stores (float64,
float32, float16, int64, int8, bool), ranks 0 to 4 including empty extents, C and
Fortran order, format versions 1.0, 2.0 and 3.0, and special float values --
plus files that must fail: missing, not .npy at all, a truncated body and a
malformed header. One generated program loads them all; CPython with NumPy
runs it for the expected output, then pyib runs it JIT and as an executable in
both frontends. Values are printed one element at a time through
`repr(float(x))`, so array formatting cannot hide a load error or cause a
mismatch of its own.

    python3.12 tests/fuzz_numpy_load.py
    python3.12 tests/fuzz_numpy_load.py --cases 500 --seed 7

Needs numpy importable; skips with a note otherwise, because a missing numpy
is a machine that cannot run this check, not a regression.
"""

from __future__ import annotations

import argparse
import os
import random
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PYIB = ROOT / "target" / "release" / "pyib"

PROGRAM = r'''
import sys
from pathlib import Path
import numpy as np

here = Path(sys.argv[1])
count = int(sys.argv[2])
failures = int(sys.argv[3])
for i in range(count):
    name = "case_" + str(i) + ".npy"
    if i % 2 == 0:
        a = np.load(here / name)
    else:
        a = np.load(str(here / name))
    print(i, a.shape, a.dtype, a.size)
    flat = a.reshape(-1)
    line = []
    for k in range(a.size):
        line.append(repr(float(flat[k])))
    print(" ".join(line))
for i in range(failures):
    try:
        b = np.load(here / ("bad_" + str(i) + ".npy"))
        print("bad", i, "loaded", b.shape)
    except ValueError:
        print("bad", i, "ValueError")
    except OSError:
        print("bad", i, "OSError")
'''

DTYPES = ("<f8", "<f4", "<f2", "<i8", "|i1", "|b1")
SPECIALS = (float("nan"), float("inf"), float("-inf"), -0.0, 0.0, 5e-324, 1.7976931348623157e308)


def make_array(np, rng: random.Random):
    dtype = rng.choice(DTYPES)
    ndim = rng.choice((0, 1, 1, 2, 2, 2, 3, 4))
    shape = tuple(0 if rng.random() < 0.06 else rng.randint(1, 5) for _ in range(ndim))
    size = 1
    for extent in shape:
        size *= extent
    if dtype == "|b1":
        values = [rng.random() < 0.5 for _ in range(size)]
    elif dtype in ("<i8", "|i1"):
        bound = 127 if dtype == "|i1" else 2**40
        values = [rng.randint(-bound - 1, bound) for _ in range(size)]
    else:
        values = [rng.choice(SPECIALS) if rng.random() < 0.08 else rng.gauss(0, 10 ** rng.randint(-3, 3))
                  for _ in range(size)]
        if dtype == "<f2":
            values = [v if abs(v) < 6e4 or v != v else rng.uniform(-100, 100) for v in values]
        if dtype == "<f4":
            values = [v if abs(v) < 3e38 or v != v else rng.uniform(-100, 100) for v in values]
    array = np.array(values, dtype=np.dtype(dtype)).reshape(shape)
    if ndim > 1 and rng.random() < 0.4:
        array = np.asfortranarray(array)
    return array


def write_corpus(np, directory: Path, cases: int, seed: int) -> int:
    rng = random.Random(seed)
    versions = ((1, 0), (2, 0), (3, 0))
    for index in range(cases):
        array = make_array(np, rng)
        with open(directory / f"case_{index}.npy", "wb") as handle:
            np.lib.format.write_array(handle, array, version=rng.choice(versions))
    bad = []
    # Not a .npy file at all: NumPy treats it as a pickle and refuses it.
    bad.append(b"this is not a numpy file\n" * 4)
    # The right magic with a body shorter than the header promises.
    whole = np.arange(64.0)
    with open(directory / "whole.tmp", "wb") as handle:
        np.lib.format.write_array(handle, whole, version=(1, 0))
    data = (directory / "whole.tmp").read_bytes()
    bad.append(data[: len(data) - 40])
    # Magic and version, then a header that is not a dict NumPy can parse.
    header = b"{'descr': '<f8', 'shape': oops}".ljust(118) + b"\n"
    bad.append(b"\x93NUMPY\x01\x00" + len(header).to_bytes(2, "little") + header)
    # An unknown format version.
    bad.append(b"\x93NUMPY\x09\x00" + data[8:])
    for index, payload in enumerate(bad):
        (directory / f"bad_{index}.npy").write_bytes(payload)
    # One file that does not exist: bad_<len(bad)>.npy is never written.
    return len(bad) + 1


def run(command, env=None):
    return subprocess.run(command, capture_output=True, text=True, timeout=600, env=env)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--cases", type=int, default=240)
    parser.add_argument("--seed", type=int, default=20261124)
    options = parser.parse_args()
    try:
        import numpy as np
    except ImportError:
        print("fuzz_numpy_load: numpy not importable; skipped")
        return 0
    if not PYIB.exists():
        print(f"fuzz_numpy_load: {PYIB} not built")
        return 1
    with tempfile.TemporaryDirectory(prefix="pyib-npy-") as temp:
        directory = Path(temp)
        failures = write_corpus(np, directory, options.cases, options.seed)
        script = directory / "load_all.py"
        script.write_text(PROGRAM)
        arguments = [str(directory), str(options.cases), str(failures)]
        expected = run([sys.executable, str(script), *arguments])
        if expected.returncode:
            print("fuzz_numpy_load: CPython run failed\n" + expected.stderr)
            return 1
        env = dict(os.environ, PYIB_PYTHON=sys.executable)
        mismatches = 0
        for frontend in ("bytecode", "source"):
            frontend_env = dict(env, PYIB_FRONTEND=frontend)
            binary = directory / f"load_all_{frontend}"
            built = run([str(PYIB), str(script), str(binary)], env=frontend_env)
            if built.returncode:
                print(f"fuzz_numpy_load: {frontend} compile failed\n{built.stderr}")
                return 1
            modes = [("aot", [str(binary), *arguments])]
            # A PYIB_SANITIZE=1 build has no JIT (its runtime is not bitcode).
            if os.environ.get("PYIB_SANITIZE") != "1":
                modes.append(("jit", [str(PYIB), "--jit", str(script), *arguments]))
            for mode, command in modes:
                actual = run(command, env=frontend_env)
                if actual.returncode or actual.stdout != expected.stdout:
                    mismatches += 1
                    want = expected.stdout.splitlines()
                    got = actual.stdout.splitlines()
                    first = next((i for i, (w, g) in enumerate(zip(want, got)) if w != g), min(len(want), len(got)))
                    print(f"fuzz_numpy_load: {frontend}/{mode} differs at line {first + 1} "
                          f"(exit {actual.returncode})")
                    print("  expected: " + (want[first] if first < len(want) else "<end>")[:200])
                    print("  actual:   " + (got[first] if first < len(got) else "<end>")[:200])
                    if actual.stderr.strip():
                        print("  stderr:   " + actual.stderr.strip().splitlines()[-1][:200])
        lines = len(expected.stdout.splitlines())
        if mismatches:
            print(f"fuzz_numpy_load: {mismatches} of 4 runs differ from numpy {np.__version__}")
            return 1
        print(f"fuzz_numpy_load: {options.cases} arrays and {failures} failure cases, "
              f"{lines} lines match numpy {np.__version__} in 4 runs")
        return 0


if __name__ == "__main__":
    sys.exit(main())
