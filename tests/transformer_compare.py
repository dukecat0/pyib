"""Differential check for examples/transformer/tiny_gpt.py.

Runs the model three ways -- CPython with real NumPy, pyib's JIT, and a pyib
native executable -- and compares their output, once with the text weight file
and once with the same weights as .npy files loaded through np.load. Non-numeric lines must match
exactly. Logits and the probability sum are compared with a tolerance, because
the two float64 paths do not accumulate in the same order: pyib dispatches
large float64 products to its own standalone OpenBLAS and reduces with its own
chunking, while NumPy's wheel carries a different OpenBLAS build
(DESIGN.md#matrix-products is explicit that the last few bits can differ).

A bit-exact comparison would be the wrong check here: it would fail on a
machine where either side picked a different kernel, and it would pass only by
accident. The tolerance below is tight enough that a real defect -- a wrong
axis, a dropped bias, a mask that leaks future tokens -- moves a logit by far
more than it allows.

    python3.12 tests/transformer_compare.py
    python3.12 tests/transformer_compare.py --modes cpython,jit

Exits non-zero on any mismatch, and prints the worst difference it saw either
way so a tightening or loosening of the tolerance is an informed change.
"""

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXAMPLE = ROOT / "examples" / "transformer"
SCRIPT = EXAMPLE / "tiny_gpt.py"
MAKE_WEIGHTS = EXAMPLE / "make_weights.py"
WEIGHTS = EXAMPLE / "weights.txt"
PYIB = ROOT / "target" / "release" / "pyib"

# Absolute tolerance on a logit, and on the probability sum. Logits here are
# order 1, and a float64 reduction over 32 terms through two different BLAS
# builds differs by a few ulp, so 1e-9 is roughly six orders of magnitude of
# headroom over the noise and still far below any real defect.
TOLERANCE = 1e-9


def run(command, label):
    result = subprocess.run(
        command,
        cwd=ROOT,
        capture_output=True,
        text=True,
        timeout=600,
    )
    if result.returncode != 0:
        print(label + ": exited " + str(result.returncode))
        if result.stderr.strip():
            print(result.stderr.rstrip())
        return None
    # pyib writes allocation/safepoint notes to stderr on a successful run.
    # They are diagnostics about the compiled program, not output, so they do
    # not take part in the comparison -- but an "internal error" there means
    # the run is not trustworthy even with a zero exit status.
    if "internal error" in result.stderr:
        print(label + ": pyib reported an internal error")
        print(result.stderr.rstrip())
        return None
    return result.stdout


def parse(text, label):
    """Split output into exact-match lines and (key, float) numeric values."""
    exact = []
    numeric = {}
    for line in text.splitlines():
        fields = line.split()
        if len(fields) == 3 and fields[0] == "logit":
            numeric["logit " + fields[1]] = float(fields[2])
        elif len(fields) == 2 and fields[0] == "prob_sum":
            numeric["prob_sum"] = float(fields[1])
        else:
            exact.append(line)
    if not numeric:
        print(label + ": no numeric output found; the run probably failed early")
        return None
    return (exact, numeric)


def compare(reference, candidate, label):
    """Return (ok, worst_difference)."""
    ref_exact, ref_numeric = reference
    cand_exact, cand_numeric = candidate
    ok = True
    worst = 0.0

    if ref_exact != cand_exact:
        ok = False
        print(label + ": non-numeric output differs")
        for i in range(max(len(ref_exact), len(cand_exact))):
            left = ref_exact[i] if i < len(ref_exact) else "<missing>"
            right = cand_exact[i] if i < len(cand_exact) else "<missing>"
            if left != right:
                print("  cpython: " + left)
                print("  " + label + ": " + right)

    missing = sorted(set(ref_numeric) - set(cand_numeric))
    extra = sorted(set(cand_numeric) - set(ref_numeric))
    if missing or extra:
        ok = False
        print(label + ": numeric keys differ (missing " + str(missing) + ", extra " + str(extra) + ")")

    for key in sorted(set(ref_numeric) & set(cand_numeric)):
        difference = abs(ref_numeric[key] - cand_numeric[key])
        worst = max(worst, difference)
        if difference > TOLERANCE:
            ok = False
            print(
                label
                + ": "
                + key
                + " differs by "
                + repr(difference)
                + " (cpython "
                + repr(ref_numeric[key])
                + ", "
                + label
                + " "
                + repr(cand_numeric[key])
                + ")"
            )
    return (ok, worst)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--modes",
        default="cpython,jit,aot",
        help="comma-separated subset of cpython,jit,aot (cpython is the reference and always runs)",
    )
    args = parser.parse_args()
    modes = [mode.strip() for mode in args.modes.split(",") if mode.strip()]

    if not SCRIPT.exists():
        print("missing " + str(SCRIPT))
        return 1
    if not WEIGHTS.exists():
        print("generating " + str(WEIGHTS))
        if subprocess.run([sys.executable, str(MAKE_WEIGHTS)], cwd=ROOT).returncode != 0:
            print("make_weights.py failed")
            return 1

    reference_text = run([sys.executable, str(SCRIPT), str(WEIGHTS)], "cpython")
    if reference_text is None:
        return 1
    reference = parse(reference_text, "cpython")
    if reference is None:
        return 1
    print("cpython: " + str(len(reference[1])) + " numeric values, " + str(len(reference[0])) + " exact lines")

    failures = []
    if "jit" in modes or "aot" in modes:
        if not PYIB.exists():
            print("missing " + str(PYIB) + "; run cargo build --release")
            return 1

    def check(label, command):
        text = run(command, label)
        candidate = parse(text, label) if text is not None else None
        if candidate is None:
            failures.append(label)
            return
        ok, worst = compare(reference, candidate, label)
        print(label + ": " + ("match" if ok else "MISMATCH") + ", worst difference " + repr(worst))
        if not ok:
            failures.append(label)

    with tempfile.TemporaryDirectory() as scratch:
        # The same weights as one .npy per tensor, loaded through np.load. The
        # tensors are bit-identical to the text file's, so CPython must print
        # exactly what it printed for the text form.
        npy = Path(scratch) / "weights_npy"
        made = subprocess.run([sys.executable, str(MAKE_WEIGHTS), "--npy", str(npy)],
                              cwd=ROOT, capture_output=True, text=True)
        if made.returncode != 0:
            print("make_weights.py --npy failed\n" + made.stderr)
            return 1
        npy_reference = run([sys.executable, str(SCRIPT), str(npy)], "cpython-npy")
        if npy_reference != reference_text:
            print("cpython-npy: output differs from the text-weight run")
            failures.append("cpython-npy")
        else:
            print("cpython-npy: identical to the text-weight run")
        sources = (("", WEIGHTS), ("-npy", npy))

        if "jit" in modes:
            for suffix, weights in sources:
                check("jit" + suffix, [str(PYIB), "--jit", str(SCRIPT), str(weights)])

        if "aot" in modes:
            binary = Path(scratch) / "tiny_gpt"
            build = subprocess.run(
                [str(PYIB), str(SCRIPT), str(binary)],
                cwd=ROOT,
                capture_output=True,
                text=True,
                timeout=600,
            )
            if build.returncode != 0:
                print("aot: compilation failed")
                print(build.stderr.rstrip())
                failures.append("aot")
            else:
                # The weight path is passed explicitly: the script defaults to
                # looking next to sys.argv[0], which for a native executable is
                # wherever the binary was written, not the example directory.
                for suffix, weights in sources:
                    check("aot" + suffix, [str(binary), str(weights)])

    if failures:
        print("FAIL: " + ", ".join(failures))
        return 1
    print("PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
