#!/usr/bin/env python3
"""Differential check of the opt-in `PYIB_FAST_MATH=1` float64 `np.exp`.

A `fuzz_*` harness: it generates its own corpus and reports itself, so
`run_compare.py` runs it rather than collecting it as a test.

The same generated program runs under CPython + NumPy and under pyib compiled
twice, without and with `PYIB_FAST_MATH=1`, as an executable and through the
JIT. It prints every element of `np.exp` over dense, strided and transposed
arrays spanning the softmax/GELU range, the overflow edge, -inf and NaN.

* Without the flag every value must be bit-identical to NumPy: the default
  must not move.
* With the flag every value must be within one ulp of NumPy, and on a platform
  with a vector exp (Accelerate on macOS) at least one must actually differ --
  otherwise the fast path silently never ran and this check proves nothing.
* In both modes an input that overflows still stops the program with pyib's
  floating-point-warning refusal, where NumPy warns: the fast path may not
  turn a refusal into an inf.

    python3.12 tests/fuzz_numpy_fast_math.py
"""

from __future__ import annotations

import math
import os
import platform
import random
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PYIB = ROOT / "target" / "release" / "pyib"

PROGRAM = r'''
import sys
from pathlib import Path
import numpy as np

def show(label, values):
    flat = np.array(values).reshape(-1)
    line = []
    for k in range(flat.size):
        line.append(repr(float(flat[k])))
    print(label + " " + " ".join(line))

here = Path(sys.argv[1])
base = np.load(here / "base.npy")
show("dense", np.exp(base))
show("strided", np.exp(base[::3]))
grid = np.load(here / "grid.npy")
show("transposed", np.exp(grid.T))
show("matrix", np.exp(grid))
show("edge", np.exp(np.load(here / "edge.npy")))
show("neginf", np.exp(np.array([float("-inf"), 1.0, 2.0])))
show("nan", np.exp(np.array([float("nan"), 1.0])))
show("small", np.exp(np.array([0.5])))
show("empty", np.exp(np.zeros(0)))
show("overflow", np.exp(np.array([1.0, 710.0])))
'''

RANDOM = r'''
import sys
import numpy as np
values = np.load(sys.argv[1])
flat = np.exp(values).reshape(-1)
line = []
for k in range(flat.size):
    line.append(repr(float(flat[k])))
print(" ".join(line))
'''


def ulps(a: float, b: float) -> int:
    if math.isnan(a) and math.isnan(b):
        return 0
    if a == b:
        return 0
    x = struct.unpack("<q", struct.pack("<d", a))[0]
    y = struct.unpack("<q", struct.pack("<d", b))[0]
    if x < 0:
        x = -(2**63) - x
    if y < 0:
        y = -(2**63) - y
    return abs(x - y)


def lines(text: str) -> dict[str, list[float]]:
    out = {}
    for line in text.splitlines():
        label, *values = line.split()
        out[label] = [float(v) for v in values]
    return out


def main() -> int:
    try:
        import numpy as np
    except ImportError:
        print("fuzz_numpy_fast_math: numpy not importable; skipped")
        return 0
    if not PYIB.exists():
        print(f"fuzz_numpy_fast_math: {PYIB} not built")
        return 1
    vector_exp_expected = platform.system() == "Darwin"
    failures = []
    with tempfile.TemporaryDirectory(prefix="pyib-fastmath-") as temp:
        directory = Path(temp)
        script = directory / "exp_all.py"
        script.write_text(PROGRAM)
        # Inputs come from NumPy through .npy files, so the comparison is of
        # exp alone -- not of how either side computes a linspace.
        np.save(directory / "base.npy", np.linspace(-30.0, 30.0, 4001))
        np.save(directory / "grid.npy", np.linspace(-8.0, 8.0, 1200).reshape(30, 40))
        np.save(directory / "edge.npy", np.array([708.9, 709.0, -745.0, -746.0, -1000.0,
                                                  0.0, -0.0, 1e-300, -1e-300]))
        # NumPy warns on the overflow and keeps going; pyib refuses there, so
        # the reference is everything before the "overflow" line.
        reference = subprocess.run([sys.executable, "-W", "ignore", str(script), str(directory)],
                                   capture_output=True, text=True, timeout=300)
        if reference.returncode:
            print("fuzz_numpy_fast_math: CPython run failed\n" + reference.stderr)
            return 1
        expected = lines(reference.stdout)
        expected.pop("overflow", None)

        rng = random.Random(20261124)
        sample = np.array([rng.uniform(-40.0, 40.0) for _ in range(20000)])
        np.save(directory / "random.npy", sample)
        random_script = directory / "exp_random.py"
        random_script.write_text(RANDOM)
        random_expected = [float(x) for x in np.exp(sample)]

        differing = 0
        for fast in ("0", "1"):
            env = dict(os.environ, PYIB_PYTHON=sys.executable, PYIB_FAST_MATH=fast)
            binary = directory / f"exp_all_{fast}"
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                   capture_output=True, text=True, timeout=600)
            if built.returncode:
                print(f"fuzz_numpy_fast_math: compile failed (fast={fast})\n{built.stderr}")
                return 1
            for mode, command in (("aot", [str(binary), str(directory)]),
                                  ("jit", [str(PYIB), "--jit", str(script), str(directory)])):
                run = subprocess.run(command, env=env, capture_output=True, text=True, timeout=300)
                label = f"fast={fast}/{mode}"
                if run.returncode == 0 or "floating-point warnings" not in run.stderr:
                    failures.append(f"{label}: overflow was not refused (exit {run.returncode})")
                got = lines(run.stdout)
                got.pop("overflow", None)
                if set(got) != set(expected):
                    failures.append(f"{label}: printed sections {sorted(got)} != {sorted(expected)}")
                    continue
                for section, want in expected.items():
                    have = got[section]
                    if len(have) != len(want):
                        failures.append(f"{label}/{section}: {len(have)} values, expected {len(want)}")
                        continue
                    worst = max((ulps(a, b) for a, b in zip(have, want)), default=0)
                    if fast == "1" and mode == "aot":
                        differing += sum(1 for a, b in zip(have, want) if ulps(a, b))
                    if worst > (1 if fast == "1" else 0):
                        failures.append(f"{label}/{section}: worst difference {worst} ulp")
            random_binary = directory / f"exp_random_{fast}"
            built = subprocess.run([str(PYIB), str(random_script), str(random_binary)], env=env,
                                   capture_output=True, text=True, timeout=600)
            if built.returncode:
                failures.append(f"fast={fast}/random: compile failed\n{built.stderr}")
                continue
            run = subprocess.run([str(random_binary), str(directory / "random.npy")],
                                 capture_output=True, text=True, timeout=300)
            if run.returncode:
                failures.append(f"fast={fast}/random: exited {run.returncode} {run.stderr}")
            else:
                have = [float(v) for v in run.stdout.split()]
                worst = max(ulps(a, b) for a, b in zip(have, random_expected))
                if worst > (1 if fast == "1" else 0) or len(have) != len(random_expected):
                    failures.append(f"fast={fast}/random: worst difference {worst} ulp")
                if fast == "1":
                    differing += sum(1 for a, b in zip(have, random_expected) if ulps(a, b))

        if vector_exp_expected and differing == 0:
            failures.append("fast=1: no value differed from libm, so the vector path never ran")

    if failures:
        for failure in failures:
            print("fuzz_numpy_fast_math: " + failure)
        return 1
    print(f"fuzz_numpy_fast_math: default bit-identical to numpy {np.__version__}; "
          f"PYIB_FAST_MATH=1 within 1 ulp ({differing} values took the vector path's "
          "1-ulp difference); overflow still refused in both modes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
