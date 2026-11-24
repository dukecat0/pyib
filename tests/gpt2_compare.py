"""Differential check for examples/gpt2: a Hugging Face GPT-2 checkpoint run by
CPython + NumPy, pyib's JIT and a pyib executable, and optionally by
transformers itself.

With no --checkpoint it builds a small random checkpoint in the Hub's own file
format (examples/gpt2/make_synthetic.py), so the whole path -- prepare.py,
loading model.safetensors, compiled inference -- is checked without a
download. Point
--checkpoint at a real GPT-2 directory (config.json, model.safetensors,
vocab.json, merges.txt) to run the 124M model.

    python3.12 tests/gpt2_compare.py
    python3.12 tests/gpt2_compare.py --checkpoint ~/gpt2 --modes cpython,jit,aot,hf

CPython + NumPy running examples/gpt2/gpt2.py is the reference. Lines that are
not numbers must match exactly -- that includes the top-10 token ids and the
greedy continuation. Logit values are compared with a relative tolerance,
because pyib's BLAS and reductions accumulate in a different order from
NumPy's (DESIGN.md#matrix-products).

The `hf` mode runs transformers' GPT2LMHeadModel on the original checkpoint,
in float64 so it is held to the same tolerance. It checks what the other modes
cannot: that gpt2.py and prepare.py are GPT-2 and not merely self-consistent.
It needs torch and transformers, and is skipped with a message when they are
not importable.
"""

import argparse
import json
import os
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

# Relative tolerance on a logit. GPT-2's logits run to magnitude ~100 and pass
# through 12 blocks of 768-wide float64 sums; the two BLAS builds differ there
# by a few ulp per operation, which compounds to ~1e-13 relative. 1e-9 leaves
# four orders of headroom and is far below any real defect (a dropped bias or
# a mask off by one moves logits by whole units).
TOLERANCE = 1e-9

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


def compare(reference, candidate, label):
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
        if difference > TOLERANCE:
            ok = False
            print(label + ": " + key + " differs by " + repr(difference) + " relative (reference "
                  + repr(ref) + ", " + label + " " + repr(cand_numeric[key]) + ")")
    return (ok, worst)


def hf_reference(checkpoint, prepared):
    """Run transformers' GPT2LMHeadModel in float64 and print the same lines as
    gpt2.py. Returns None when torch or transformers is missing."""
    try:
        import torch
        from transformers import GPT2LMHeadModel
    except ImportError as error:
        print("hf: skipped (" + str(error) + ")")
        return None
    fields = (prepared / "config.txt").read_text().split()
    prompt = [int(i) for i in (prepared / "prompt.txt").read_text().split()]
    if (checkpoint / "vocab.json").exists() and (checkpoint / "merges.txt").exists():
        from transformers import GPT2TokenizerFast

        expected = GPT2TokenizerFast.from_pretrained(str(checkpoint))(PROMPT)["input_ids"]
        if expected != prompt:
            print("hf: prepare.py tokenized the prompt as " + str(prompt) + ", transformers as " + str(expected))
            return "tokenizer mismatch\n"
        print("hf: tokenizer agrees on " + repr(PROMPT))
    model =GPT2LMHeadModel.from_pretrained(str(checkpoint), torch_dtype=torch.float64)
    model.eval()
    n_ctx = int(fields[11])
    lines = [
        "config " + fields[3] + "L " + fields[5] + "H n_embd=" + fields[7] + " vocab=" + fields[9],
        "tensors " + str(4 + int(fields[3]) * 12),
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


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--checkpoint", type=Path,
                        help="a Hugging Face GPT-2 directory; default builds a small synthetic one")
    parser.add_argument("--modes", default="cpython,jit,aot,hf",
                        help="comma-separated subset of cpython,jit,aot,hf (cpython always runs)")
    parser.add_argument("--work", type=Path,
                        help="keep prepared files here instead of a temporary directory")
    args = parser.parse_args()
    modes = [m.strip() for m in args.modes.split(",") if m.strip()]
    if ("jit" in modes or "aot" in modes) and not PYIB.exists():
        print("missing " + str(PYIB) + "; run cargo build --release")
        return 1

    with tempfile.TemporaryDirectory() as scratch_name:
        scratch = Path(scratch_name)
        work = args.work if args.work else scratch
        checkpoint = args.checkpoint
        if checkpoint is None:
            checkpoint = work / "synthetic"
            if run([sys.executable, str(SYNTHETIC), str(checkpoint)], "make_synthetic") is None:
                return 1
        prepared = work / "prepared"
        made = run([sys.executable, str(PREPARE), str(checkpoint), str(prepared), "--prompt", PROMPT],
                   "prepare")
        if made is None:
            return 1
        print(made.rstrip())

        # The CPython run reads model.safetensors through the pure-Python
        # reader fuzz_safetensors.py checks pyib against, not the installed
        # package: the package hands back float32 for F32 tensors, so the
        # reference would compute in float32 while pyib -- which has no float32
        # -- computes in float64, and they would differ by far more than the
        # tolerance. The reader widens F32 exactly as pyib does.
        shim = scratch / "shim" / "safetensors"
        shim.mkdir(parents=True)
        (shim / "__init__.py").write_text("")
        (shim / "numpy.py").write_text(SAFETENSORS_REFERENCE)
        reference_env = dict(os.environ, PYTHONPATH=str(scratch / "shim"))
        reference_text = run([sys.executable, str(SCRIPT), str(checkpoint), str(prepared)], "cpython",
                             env=reference_env)
        if reference_text is None:
            return 1
        reference = parse(reference_text, "cpython")
        if reference is None:
            return 1
        print("cpython: " + str(len(reference[1])) + " logits, " + str(len(reference[0])) + " exact lines")
        decode(checkpoint, reference_text)

        failures = []

        def check(label, text):
            candidate = parse(text, label) if text is not None else None
            if candidate is None:
                failures.append(label)
                return
            ok, worst = compare(reference, candidate, label)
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
            binary = scratch / "gpt2"
            if run([str(PYIB), str(SCRIPT), str(binary)], "aot build") is None:
                failures.append("aot")
            else:
                check("aot", run([str(binary), str(checkpoint), str(prepared)], "aot"))

    if failures:
        print("FAIL: " + ", ".join(failures))
        return 1
    print("PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
