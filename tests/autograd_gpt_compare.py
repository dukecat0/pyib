"""Differential check for examples/autograd_gpt: a GPT trained in pure Python
through its own scalar autograd.

The program runs under CPython, then under pyib's JIT and as a native
executable, each from both frontends. Its outputs must be identical, not
close: the model is plain float64 arithmetic and `math`, done in the same
order everywhere, and the run prints its final loss with every digit.

    python3.12 tests/autograd_gpt_compare.py
    python3.12 tests/autograd_gpt_compare.py --steps 200 --modes cpython,aot

Exits non-zero on any mismatch.
"""

import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROGRAM = ROOT / "examples" / "autograd_gpt" / "autograd_gpt.py"
PYIB = ROOT / "target" / "release" / "pyib"
FRONTENDS = ("bytecode", "source")


def run(command, label, frontend=None):
    env = dict(os.environ)
    if frontend is not None:
        env["PYIB_FRONTEND"] = frontend
    result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, timeout=1800, env=env)
    if result.returncode != 0:
        print(label + ": exited " + str(result.returncode))
        print(result.stderr.rstrip()[-2000:])
        return None
    if "internal error" in result.stderr:
        print(label + ": pyib reported an internal error")
        print(result.stderr.rstrip())
        return None
    return result.stdout


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--modes", default="cpython,jit,aot")
    parser.add_argument("--steps", type=int, default=30)
    parser.add_argument("--python", default=sys.executable)
    args = parser.parse_args()
    modes = args.modes.split(",")
    steps = str(args.steps)

    reference = run([args.python, str(PROGRAM), steps], "cpython")
    if reference is None:
        print("FAIL")
        return 1
    print("cpython: " + str(len(reference.splitlines())) + " lines, " + str(args.steps) + " steps")

    outputs = {}
    for frontend in FRONTENDS:
        if "jit" in modes:
            label = "jit " + frontend
            outputs[label] = run([str(PYIB), "--jit", str(PROGRAM), steps], label, frontend)
        if "aot" in modes:
            label = "aot " + frontend
            with tempfile.TemporaryDirectory() as scratch:
                binary = str(Path(scratch) / "autograd_gpt")
                built = run([str(PYIB), str(PROGRAM), binary], label + " build", frontend)
                outputs[label] = None if built is None else run([binary, steps], label)

    failed = False
    for label, text in outputs.items():
        if text is None:
            failed = True
        elif text != reference:
            failed = True
            print(label + ": output differs")
            for want, got in zip(reference.splitlines(), text.splitlines()):
                if want != got:
                    print("  cpython: " + want)
                    print("  " + label + ": " + got)
                    break
        else:
            print(label + ": identical")
    print("FAIL" if failed else "PASS")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
