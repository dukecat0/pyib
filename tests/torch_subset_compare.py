"""Differential check for examples/torch_subset: the minitorch shim and the
programs written against it.

Each program runs three ways -- CPython with real NumPy, pyib's JIT, and a
pyib native executable -- and the outputs are compared token by token. Words
must match exactly; numbers must agree within TOLERANCE. The models run in
float32, as PyTorch's default dtype is, and float32 `exp`/`tanh` and
accumulation order can differ in the last bit or two between NumPy and pyib's
kernels, so an exact comparison would test the libm rather than the shim.

    python3.12 tests/torch_subset_compare.py
    python3.12 tests/torch_subset_compare.py --modes cpython,jit

Exits non-zero on any mismatch and prints the worst difference seen.
"""

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXAMPLE = ROOT / "examples" / "torch_subset"
PROGRAMS = ["mlp.py", "tiny_gpt.py"]
PYIB = ROOT / "target" / "release" / "pyib"

# Values here are of order 1. float32 carries about 7 significant digits and
# the printed values 6 decimals, so 1e-5 absolute is a few printed ulps: far
# below anything a wrong axis, a dropped bias or a leaking mask would move.
TOLERANCE = 1e-5


def run(command, label):
    result = subprocess.run(command, cwd=EXAMPLE, capture_output=True, text=True, timeout=900)
    if result.returncode != 0:
        print(label + ": exited " + str(result.returncode))
        print(result.stderr.rstrip()[-2000:])
        return None
    if "internal error" in result.stderr:
        print(label + ": pyib reported an internal error")
        print(result.stderr.rstrip())
        return None
    return result.stdout


def tokens(text):
    out = []
    for line in text.splitlines():
        for token in line.replace(",", " , ").replace("[", " [ ").replace("]", " ] ").split():
            out.append(token)
    return out


def as_number(token):
    try:
        return float(token)
    except ValueError:
        return None


def compare(reference, other, label):
    left = tokens(reference)
    right = tokens(other)
    if len(left) != len(right):
        print(label + ": token count differs (" + str(len(left)) + " vs " + str(len(right)) + ")")
        return None
    worst = 0.0
    for a, b in zip(left, right):
        x = as_number(a)
        y = as_number(b)
        if x is None or y is None:
            if a != b:
                print(label + ": '" + a + "' != '" + b + "'")
                return None
            continue
        difference = abs(x - y)
        if difference > TOLERANCE:
            print(label + ": " + a + " vs " + b + " differs by " + repr(difference))
            return None
        worst = max(worst, difference)
    return worst


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--modes", default="cpython,jit,aot")
    parser.add_argument("--python", default=sys.executable)
    args = parser.parse_args()
    modes = args.modes.split(",")
    failed = False
    for program in PROGRAMS:
        reference = run([args.python, program], program + " cpython")
        if reference is None:
            failed = True
            continue
        print(program + ": cpython, " + str(len(reference.splitlines())) + " lines")
        outputs = {}
        if "jit" in modes:
            outputs["jit"] = run([str(PYIB), "--jit", program], program + " jit")
        if "aot" in modes:
            with tempfile.TemporaryDirectory() as scratch:
                binary = str(Path(scratch) / Path(program).stem)
                built = run([str(PYIB), program, binary], program + " aot build")
                outputs["aot"] = None if built is None else run([binary], program + " aot")
        for mode in outputs:
            text = outputs[mode]
            if text is None:
                failed = True
                continue
            worst = compare(reference, text, program + " " + mode)
            if worst is None:
                failed = True
            else:
                print(program + " " + mode + ": match, worst difference " + repr(worst))
    print("FAIL" if failed else "PASS")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
