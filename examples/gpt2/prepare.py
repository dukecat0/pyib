"""Prepare what gpt2.py cannot yet read from a Hugging Face checkpoint itself.

gpt2.py loads the weights straight from the checkpoint's `model.safetensors`.
Two things remain that the compiled program cannot do yet, and this script
does them once, under CPython:

    config.txt        pyib-gpt2 1 and the six numbers gpt2.py needs, from
                      config.json -- pyib has no `json` module
    prompt.txt        the prompt as token ids, from vocab.json + merges.txt --
                      byte-level BPE needs `str.encode`, `bytes`, keyword
                      arguments to `min` and `re` lookahead, none of which
                      pyib has yet

It needs nothing beyond the standard library: no NumPy, torch, transformers
or tokenizers package. A checkpoint without vocab.json/merges.txt (the
synthetic one tests use) gets a fixed list of in-range ids instead.

    python3.12 examples/gpt2/prepare.py <checkpoint dir> <out dir> [--prompt TEXT]
"""

import argparse
import json
import re
from pathlib import Path

FORMAT = "pyib-gpt2"
VERSION = "1"
DEFAULT_PROMPT = "Hello, my dog is cute"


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
    parser.add_argument("out", type=Path, help="directory to write config.txt and prompt.txt")
    parser.add_argument("--prompt", default=DEFAULT_PROMPT,
                        help="prompt text, tokenized with vocab.json + merges.txt when the checkpoint has them")
    args = parser.parse_args()

    config = json.loads((args.checkpoint / "config.json").read_text())
    if config.get("model_type", "gpt2") != "gpt2":
        raise SystemExit("not a GPT-2 checkpoint: model_type " + str(config.get("model_type")))
    activation = config.get("activation_function", "gelu_new")
    if activation not in ("gelu_new", "gelu_pytorch_tanh"):
        raise SystemExit("gpt2.py implements the tanh GELU only, not " + activation)
    if not config.get("tie_word_embeddings", True):
        raise SystemExit("gpt2.py implements a tied output head only")
    if config["n_embd"] % config["n_head"] != 0:
        raise SystemExit("n_embd is not a multiple of n_head")
    n_ctx = config.get("n_positions", config.get("n_ctx"))
    vocab = config["vocab_size"]

    if (args.checkpoint / "vocab.json").exists() and (args.checkpoint / "merges.txt").exists():
        prompt = tokenize(args.prompt, args.checkpoint)
        source = repr(args.prompt)
    else:
        # A synthetic checkpoint has no tokenizer; any in-range ids will do.
        prompt = [(7 * i + 3) % vocab for i in range(6)]
        source = "fixed ids (no tokenizer files)"
    if not prompt:
        raise SystemExit("the prompt tokenized to nothing")

    args.out.mkdir(parents=True, exist_ok=True)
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
    print("wrote config.txt and prompt.txt to " + str(args.out))
    print("prompt " + source + " -> " + " ".join(str(i) for i in prompt))


if __name__ == "__main__":
    main()
