"""Convert a Hugging Face GPT-2 checkpoint into the directory gpt2.py loads.

Reads a checkpoint directory as the Hub serves it -- `config.json`,
`model.safetensors` and, optionally, `vocab.json` + `merges.txt` -- and writes:

    config.txt        pyib-gpt2 1 and the six numbers gpt2.py needs
    prompt.txt        the prompt as token ids
    <name>.npy        one float64 array per tensor, named after the HF tensor

CPython only. It needs NumPy and nothing from the Hugging Face stack: no torch,
transformers, safetensors or tokenizers package. A safetensors file is an
8-byte header length, a JSON header and raw little-endian bytes, so it is
read with struct, json and np.memmap.

This script exists because pyib cannot yet do any of it itself, and each step
names the gap it stands in for (examples/gpt2/README.md has the full list):

- reading config.json and the safetensors header: no `json` or `struct`
  module, no `int.from_bytes`, no `np.frombuffer`;
- storing float32: there is no float32 dtype, so everything becomes float64;
- splitting the fused `c_attn` (n_embd, 3 * n_embd) weight into q/k/v and then
  per head: slicing selects the leading axis only, so `w[:, a:b]` is
  unavailable in the compiled program and the split happens here instead;
- tokenizing the prompt: `str.encode`, `bytes`, keyword arguments to `min`
  and `re` lookahead are all missing, so byte-level BPE runs here.

    python3.12 examples/gpt2/convert.py <checkpoint dir> <out dir> [--prompt TEXT]
"""

import argparse
import json
import re
import struct
from pathlib import Path

import numpy as np

FORMAT = "pyib-gpt2"
VERSION = "1"
DEFAULT_PROMPT = "Hello, my dog is cute"

# Safetensors dtype codes this converter accepts. BF16 has no NumPy dtype and
# is widened by hand below.
DTYPES = {"F64": "<f8", "F32": "<f4", "F16": "<f2"}


def read_safetensors(path):
    """Return {name: array} for every tensor in a .safetensors file.

    The arrays are views into a read-only memory map, so a 548 MB checkpoint
    is not read into memory twice.
    """
    with open(path, "rb") as handle:
        (header_len,) = struct.unpack("<Q", handle.read(8))
        header = json.loads(handle.read(header_len))
    base = 8 + header_len
    data = np.memmap(path, dtype=np.uint8, mode="r")
    tensors = {}
    for name, info in header.items():
        if name == "__metadata__":
            continue
        start, end = info["data_offsets"]
        raw = data[base + start:base + end]
        code = info["dtype"]
        if code == "BF16":
            array = (raw.view("<u2").astype(np.uint32) << 16).view(np.float32)
        elif code in DTYPES:
            array = raw.view(DTYPES[code])
        else:
            raise SystemExit("unsupported safetensors dtype " + code + " for " + name)
        tensors[name] = array.reshape(info["shape"])
    return tensors


def normalise_names(tensors):
    """Strip the `transformer.` prefix that GPT2LMHeadModel checkpoints carry,
    drop the causal-mask buffers, and check the output head is tied."""
    out = {}
    for name, array in tensors.items():
        if name.startswith("transformer."):
            name = name[len("transformer."):]
        if name.endswith(".attn.bias") or name.endswith(".attn.masked_bias"):
            continue  # registered buffers (the causal mask), not parameters
        out[name] = array
    head = out.pop("lm_head.weight", None)
    if head is not None and not np.array_equal(head, out["wte.weight"]):
        raise SystemExit("lm_head.weight differs from wte.weight; only tied heads are supported")
    return out


def save(out, name, array):
    np.save(out / (name + ".npy"), np.ascontiguousarray(array, dtype=np.float64))


def convert(tensors, config, out):
    n_layer = config["n_layer"]
    n_head = config["n_head"]
    n_embd = config["n_embd"]
    d_head = n_embd // n_head
    written = 0

    for name in ("wte.weight", "wpe.weight", "ln_f.weight", "ln_f.bias"):
        save(out, name, tensors.pop(name))
        written += 1

    for i in range(n_layer):
        p = "h." + str(i) + "."
        for name in ("ln_1.weight", "ln_1.bias", "ln_2.weight", "ln_2.bias",
                     "attn.c_proj.weight", "attn.c_proj.bias",
                     "mlp.c_fc.weight", "mlp.c_fc.bias",
                     "mlp.c_proj.weight", "mlp.c_proj.bias"):
            save(out, p + name, tensors.pop(p + name))
            written += 1
        # HF GPT-2 uses Conv1D, whose weight is (in, out): x @ W + b. c_attn's
        # output columns are q, then k, then v, each n_embd wide and each made
        # of n_head consecutive d_head-wide blocks.
        weight = tensors.pop(p + "attn.c_attn.weight")
        bias = tensors.pop(p + "attn.c_attn.bias")
        for part, which in enumerate(("q", "k", "v")):
            for head in range(n_head):
                lo = part * n_embd + head * d_head
                hi = lo + d_head
                stem = p + "attn." + which + "." + str(head)
                save(out, stem + ".weight", weight[:, lo:hi])
                save(out, stem + ".bias", bias[lo:hi])
                written += 2

    if tensors:
        raise SystemExit("unrecognised tensors left over: " + ", ".join(sorted(tensors)))
    return written


# --- byte-level BPE, as GPT-2's tokenizer does it ------------------------------

# GPT-2's split pattern uses \p{L} and \p{N}, which need the third-party `regex`
# module. Without it, the stdlib spelling below is used: [^\W\d_] is "a word
# character that is not a digit or underscore", \d is decimal digits, and the
# punctuation class adds `_` back. It agrees with \p{L}/\p{N} on ordinary text
# and can differ on rare Unicode categories (letter-like numerals, for one).
try:
    import regex as _regex

    SPLIT = _regex.compile(r"""'s|'t|'re|'ve|'m|'ll|'d| ?\p{L}+| ?\p{N}+| ?[^\s\p{L}\p{N}]+|\s+(?!\S)|\s+""")
except ImportError:
    SPLIT = re.compile(r"""'s|'t|'re|'ve|'m|'ll|'d| ?[^\W\d_]+| ?\d+| ?(?:[^\s\w]|_)+|\s+(?!\S)|\s+""")


def bytes_to_unicode():
    printable = (list(range(ord("!"), ord("~") + 1)) + list(range(ord("\xa1"), ord("\xac") + 1))
                 + list(range(ord("\xae"), ord("\xff") + 1)))
    chars = printable[:]
    extra = 0
    for b in range(256):
        if b not in printable:
            printable.append(b)
            chars.append(256 + extra)
            extra += 1
    return dict(zip(printable, [chr(c) for c in chars]))


def bpe(token, ranks):
    word = tuple(token)
    while len(word) > 1:
        pairs = {(word[i], word[i + 1]) for i in range(len(word) - 1)}
        best = min(pairs, key=lambda pair: ranks.get(pair, float("inf")))
        if best not in ranks:
            break
        merged = []
        i = 0
        while i < len(word):
            if i < len(word) - 1 and (word[i], word[i + 1]) == best:
                merged.append(word[i] + word[i + 1])
                i += 2
            else:
                merged.append(word[i])
                i += 1
        word = tuple(merged)
    return word


def tokenize(text, checkpoint):
    vocab = json.loads((checkpoint / "vocab.json").read_text(encoding="utf-8"))
    lines = (checkpoint / "merges.txt").read_text(encoding="utf-8").splitlines()
    merges = [tuple(line.split()) for line in lines if line and not line.startswith("#version")]
    ranks = {pair: rank for rank, pair in enumerate(merges)}
    byte_map = bytes_to_unicode()
    ids = []
    for piece in SPLIT.findall(text):
        mapped = "".join(byte_map[b] for b in piece.encode("utf-8"))
        ids.extend(vocab[part] for part in bpe(mapped, ranks))
    return ids


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("checkpoint", type=Path, help="directory with config.json and model.safetensors")
    parser.add_argument("out", type=Path, help="directory to write config.txt, prompt.txt and the .npy files")
    parser.add_argument("--prompt", default=DEFAULT_PROMPT,
                        help="prompt text, tokenized with vocab.json + merges.txt when the checkpoint has them")
    args = parser.parse_args()

    config = json.loads((args.checkpoint / "config.json").read_text())
    if config.get("model_type", "gpt2") != "gpt2":
        raise SystemExit("not a GPT-2 checkpoint: model_type " + str(config.get("model_type")))
    activation = config.get("activation_function", "gelu_new")
    if activation not in ("gelu_new", "gelu_pytorch_tanh"):
        raise SystemExit("gpt2.py implements the tanh GELU only, not " + activation)
    if config["n_embd"] % config["n_head"] != 0:
        raise SystemExit("n_embd is not a multiple of n_head")
    n_ctx = config.get("n_positions", config.get("n_ctx"))

    args.out.mkdir(parents=True, exist_ok=True)
    tensors = normalise_names(read_safetensors(args.checkpoint / "model.safetensors"))
    vocab = tensors["wte.weight"].shape[0]
    written = convert(tensors, config, args.out)

    if (args.checkpoint / "vocab.json").exists() and (args.checkpoint / "merges.txt").exists():
        prompt = tokenize(args.prompt, args.checkpoint)
        source = repr(args.prompt)
    else:
        # A synthetic checkpoint has no tokenizer; any in-range ids will do.
        prompt = [(7 * i + 3) % vocab for i in range(6)]
        source = "fixed ids (no tokenizer files)"
    if not prompt:
        raise SystemExit("the prompt tokenized to nothing")

    (args.out / "config.txt").write_text(" ".join([
        FORMAT, VERSION,
        "n_layer", str(config["n_layer"]),
        "n_head", str(config["n_head"]),
        "n_embd", str(config["n_embd"]),
        "vocab", str(vocab),
        "n_ctx", str(n_ctx),
        "eps", repr(float(config.get("layer_norm_epsilon", 1e-5))),
    ]) + "\n")
    (args.out / "prompt.txt").write_text(" ".join(str(i) for i in prompt) + "\n")
    print("wrote " + str(written) + " tensors to " + str(args.out))
    print("prompt " + source + " -> " + " ".join(str(i) for i in prompt))


if __name__ == "__main__":
    main()
