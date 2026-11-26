"""Differential check for examples/gpt2: a Hugging Face GPT-2 checkpoint run by
CPython + NumPy, pyib's JIT and a pyib executable, and optionally by
transformers itself.

With no --checkpoint it builds a small random checkpoint in the Hub's own file
format (examples/gpt2/make_synthetic.py) twice, once with float64 tensors and
once with float32, so the whole path -- prepare.py, loading model.safetensors,
compiled inference -- is checked at both precisions without a download. Point
--checkpoint at a real GPT-2 directory (config.json, model.safetensors,
vocab.json, merges.txt) to run the 124M model.

    python3.12 tests/gpt2_compare.py
    python3.12 tests/gpt2_compare.py --checkpoint ~/gpt2 --modes cpython,jit,aot,hf

CPython + NumPy running examples/gpt2/gpt2.py is the reference. Lines that are
not numbers must match exactly -- that includes the top-10 token ids and the
greedy continuation. Logit values are compared with a relative tolerance,
because pyib's BLAS and reductions accumulate in a different order from
NumPy's (DESIGN.md#matrix-products). The tolerance follows the checkpoint's
precision: tensors load as stored, so float32 weights run the forward pass in
float32 in every mode.

The `hf` mode runs transformers' GPT2LMHeadModel on the original checkpoint in
float64 -- the most exact answer available, against which float32 runs are
held to the float32 tolerance. It checks what the other modes cannot: that
gpt2.py and prepare.py are GPT-2 and not merely self-consistent. It needs
torch and transformers, and is skipped with a message when they are not
importable.
"""

import argparse
import json
import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

from fuzz_safetensors import REFERENCE as SAFETENSORS_REFERENCE

ROOT = Path(__file__).resolve().parent.parent
EXAMPLE = ROOT / "examples" / "gpt2"
SCRIPT = EXAMPLE / "gpt2.py"
PREPARE = EXAMPLE / "prepare.py"
SYNTHETIC = EXAMPLE / "make_synthetic.py"
PYIB = ROOT / "target" / "release" / "pyib"

# Relative tolerance on a logit, by the precision the weights are stored in.
# Either is far below any real defect: a dropped bias or a mask off by one moves
# logits of magnitude ~100 by whole units, 1e-2 relative.
#
# float64: 12 blocks of 768-wide sums through two BLAS builds differ by a few
# ulp per operation, which compounds to ~1e-13 relative; 1e-9 leaves four
# orders of headroom.
#
# float32: the same pass rounds every operation to a 24-bit significand
# (2**-24 is 6e-8). On GPT-2 124M (2026-11-25) the CPython, JIT and executable
# runs agreed within 2e-7 relative and came within 3.1e-7 of transformers in
# float64; the synthetic F32 checkpoint within 4e-7. 1e-5 leaves 25x headroom
# and stays three orders below a real defect.
TOLERANCES = {"F64": 1e-9, "F32": 1e-5}

PROMPT = "Hello, my dog is cute"


def run(command, label, timeout=1800, env=None):
    result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, timeout=timeout, env=env)
    if result.returncode != 0:
        print(label + ": exited " + str(result.returncode))
        if result.stderr.strip():
            print(result.stderr.rstrip()[-4000:])
        return None
    if "internal error" in result.stderr:
        print(label + ": pyib reported an internal error")
        print(result.stderr.rstrip())
        return None
    return result.stdout


def parse(text, label):
    """Split output into exact lines and {key: float} logit values.

    `top <rank> <id> <value>` contributes its id to the exact lines -- the
    ranking must agree -- and its value to the numeric ones."""
    exact = []
    numeric = {}
    for line in text.splitlines():
        fields = line.split()
        if len(fields) == 4 and fields[0] == "top":
            exact.append("top " + fields[1] + " " + fields[2])
            numeric["top " + fields[1]] = float(fields[3])
        else:
            exact.append(line)
    if not numeric:
        print(label + ": no logits in the output; the run probably failed early")
        return None
    return (exact, numeric)


def weight_dtype(checkpoint):
    """The narrowest float dtype in a checkpoint's safetensors header, which is
    the precision its forward pass runs at."""
    with open(checkpoint / "model.safetensors", "rb") as handle:
        (length,) = struct.unpack("<Q", handle.read(8))
        header = json.loads(handle.read(length))
    dtypes = {entry["dtype"] for name, entry in header.items() if name != "__metadata__"}
    if dtypes <= {"F64"}:
        return "F64"
    if dtypes <= {"F64", "F32"}:
        return "F32"
    raise SystemExit("gpt2_compare: no tolerance for tensor dtypes " + ", ".join(sorted(dtypes)))


def compare(reference, candidate, label, tolerance):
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
                print("  reference: " + left)
                print("  " + label + ": " + right)
    if set(ref_numeric) != set(cand_numeric):
        ok = False
        print(label + ": logit keys differ")
    for key in sorted(set(ref_numeric) & set(cand_numeric)):
        ref = ref_numeric[key]
        difference = abs(ref - cand_numeric[key]) / max(1.0, abs(ref))
        worst = max(worst, difference)
        if difference > tolerance:
            ok = False
            print(label + ": " + key + " differs by " + repr(difference) + " relative (reference "
                  + repr(ref) + ", " + label + " " + repr(cand_numeric[key]) + ")")
    return (ok, worst)


def hf_reference(checkpoint, prepared):
    """Run transformers' GPT2LMHeadModel in float64, whatever the checkpoint
    stores, and print the same lines as gpt2.py. Returns None when torch or
    transformers is missing."""
    try:
        import torch
        from transformers import GPT2LMHeadModel
    except ImportError as error:
        print("hf: skipped (" + str(error) + ")")
        return None
    config = json.loads((checkpoint / "config.json").read_text())
    prompt = [int(i) for i in (prepared / "prompt.txt").read_text().split()]
    if (checkpoint / "vocab.json").exists() and (checkpoint / "merges.txt").exists():
        from transformers import GPT2TokenizerFast

        expected = GPT2TokenizerFast.from_pretrained(str(checkpoint))(PROMPT)["input_ids"]
        if expected != prompt:
            print("hf: prepare.py tokenized the prompt as " + str(prompt) + ", transformers as " + str(expected))
            return "tokenizer mismatch\n"
        print("hf: tokenizer agrees on " + repr(PROMPT))
    model = GPT2LMHeadModel.from_pretrained(str(checkpoint), torch_dtype=torch.float64)
    model.eval()
    n_ctx = config.get("n_positions", config.get("n_ctx", 1024))
    lines = [
        "config " + str(config["n_layer"]) + "L " + str(config["n_head"]) + "H n_embd="
        + str(config["n_embd"]) + " vocab=" + str(config["vocab_size"]),
        "tensors " + str(4 + config["n_layer"] * 12),
        "prompt " + " ".join(str(i) for i in prompt),
    ]
    with torch.no_grad():
        last = model(torch.tensor([prompt])).logits[0, -1]
        # Stable descending order with ties to the lower id, like gpt2.py's scan.
        order = sorted(range(last.shape[0]), key=lambda i: (-float(last[i]), i))[:10]
        for rank, token in enumerate(order):
            lines.append("top " + str(rank) + " " + str(token) + " " + repr(float(last[token])))
        tokens = list(prompt)
        for _ in range(10):
            if len(tokens) >= n_ctx:
                break
            tokens.append(int(torch.argmax(model(torch.tensor([tokens])).logits[0, -1])))
    lines.append("greedy " + " ".join(str(i) for i in tokens[len(prompt):]))
    return "\n".join(lines) + "\n"


def decode(checkpoint, text):
    """Render the prompt and greedy ids as text when the checkpoint has a
    vocabulary; for people reading the log, not part of the comparison."""
    vocab_path = checkpoint / "vocab.json"
    if not vocab_path.exists():
        return
    inverse = {v: k for k, v in json.loads(vocab_path.read_text(encoding="utf-8")).items()}
    printable = (list(range(ord("!"), ord("~") + 1)) + list(range(0xA1, 0xAD)) + list(range(0xAE, 0x100)))
    chars = printable[:]
    extra = 0
    for b in range(256):
        if b not in printable:
            printable.append(b)
            chars.append(256 + extra)
            extra += 1
    byte_of = {chr(c): b for b, c in zip(printable, chars)}
    ids = {}
    for line in text.splitlines():
        fields = line.split()
        if fields and fields[0] in ("prompt", "greedy"):
            ids[fields[0]] = [int(i) for i in fields[1:]]

    def render(seq):
        return bytes(byte_of[ch] for i in seq for ch in inverse[i]).decode("utf-8", errors="replace")

    print("text: " + repr(render(ids.get("prompt", [])) + render(ids.get("greedy", []))))


def check_checkpoint(checkpoint, work, scratch, modes):
    """Prepare, run every mode on one checkpoint and diff them. Returns the
    labels that failed."""
    dtype = weight_dtype(checkpoint)
    tolerance = TOLERANCES[dtype]
    print("== " + str(checkpoint) + ": " + dtype + " weights, relative tolerance " + repr(tolerance))
    prepared = work / "prepared"
    made = run([sys.executable, str(PREPARE), str(checkpoint), str(prepared), "--prompt", PROMPT],
               "prepare")
    if made is None:
        return [dtype + " prepare"]
    print(made.rstrip())

    # The CPython run reads model.safetensors through the pure-Python reader
    # fuzz_safetensors.py holds pyib's load_file to, so it needs NumPy and not
    # the safetensors package, and loads exactly what pyib is checked to load.
    shim = scratch / "shim" / "safetensors"
    shim.mkdir(parents=True, exist_ok=True)
    (shim / "__init__.py").write_text("")
    (shim / "numpy.py").write_text(SAFETENSORS_REFERENCE)
    reference_env = dict(os.environ, PYTHONPATH=str(scratch / "shim"))
    reference_text = run([sys.executable, str(SCRIPT), str(checkpoint), str(prepared)], "cpython",
                         env=reference_env)
    if reference_text is None:
        return [dtype + " cpython"]
    reference = parse(reference_text, "cpython")
    if reference is None:
        return [dtype + " cpython"]
    print("cpython: " + str(len(reference[1])) + " logits, " + str(len(reference[0])) + " exact lines")
    decode(checkpoint, reference_text)

    failures = []

    def check(label, text):
        candidate = parse(text, label) if text is not None else None
        if candidate is None:
            failures.append(label)
            return
        ok, worst = compare(reference, candidate, label, tolerance)
        print(label + ": " + ("match" if ok else "MISMATCH") + ", worst relative difference " + repr(worst))
        if not ok:
            failures.append(label)

    if "hf" in modes:
        hf_text = hf_reference(checkpoint, prepared)
        if hf_text is not None:
            check("hf", hf_text)
    if "jit" in modes:
        check("jit", run([str(PYIB), "--jit", str(SCRIPT), str(checkpoint), str(prepared)], "jit"))
    if "aot" in modes:
        # One executable serves every checkpoint: the weights are read at run time.
        binary = scratch / "gpt2"
        if not binary.exists() and run([str(PYIB), str(SCRIPT), str(binary)], "aot build") is None:
            failures.append("aot")
        else:
            check("aot", run([str(binary), str(checkpoint), str(prepared)], "aot"))
    return [dtype + " " + label for label in failures]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--checkpoint", type=Path,
                        help="a Hugging Face GPT-2 directory; default builds small synthetic ones")
    parser.add_argument("--modes", default="cpython,jit,aot,hf",
                        help="comma-separated subset of cpython,jit,aot,hf (cpython always runs)")
    parser.add_argument("--work", type=Path,
                        help="keep prepared files here instead of a temporary directory")
    args = parser.parse_args()
    modes = [m.strip() for m in args.modes.split(",") if m.strip()]
    if ("jit" in modes or "aot" in modes) and not PYIB.exists():
        print("missing " + str(PYIB) + "; run cargo build --release")
        return 1

    failures = []
    with tempfile.TemporaryDirectory() as scratch_name:
        scratch = Path(scratch_name)
        work = args.work if args.work else scratch
        if args.checkpoint is not None:
            failures += check_checkpoint(args.checkpoint, work, scratch, modes)
        else:
            for dtype in ("F64", "F32"):
                checkpoint = work / ("synthetic-" + dtype.lower())
                if run([sys.executable, str(SYNTHETIC), str(checkpoint), "--dtype", dtype],
                       "make_synthetic") is None:
                    return 1
                failures += check_checkpoint(checkpoint, work / dtype.lower(), scratch, modes)

    if failures:
        print("FAIL: " + ", ".join(failures))
        return 1
    print("PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
