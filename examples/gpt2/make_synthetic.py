"""Write a small random checkpoint in Hugging Face's GPT-2 file format.

Produces `config.json`, `model.safetensors`, `vocab.json` and `merges.txt`
exactly as a GPT-2 checkpoint on the Hub lays them out -- tensor names,
Conv1D (in, out) weight shapes, the fused `c_attn` projection, the
`attn.bias` causal-mask buffer, a byte-level BPE vocabulary -- but at a size
that loads and runs in well under a second. It exists so that `gpt2.py` and
its tokenizer can be checked end to end, by `tests/gpt2_compare.py`, on a
machine that has not downloaded the real 548 MB checkpoint.

The vocabulary is GPT-2's in miniature: the 256 byte tokens in GPT-2's order,
then merges learned by plain BPE from `SAMPLE`, then `<|endoftext|>` as the
last id. The weights are random, so what the model writes is noise; the point
is that every id the tokenizer produces has an embedding.

CPython only, and it needs NumPy but nothing else: the safetensors file is
written by hand (an 8-byte little-endian header length, a JSON header, then
the raw little-endian tensor bytes), which is the whole format.

    python3.12 examples/gpt2/make_synthetic.py /tmp/gpt2-synthetic
"""

import argparse
import json
import struct
from pathlib import Path

import numpy as np

SAMPLE = """Hello, my dog is cute. The quick brown fox jumps over the lazy dog.
It's a test of the tokenizer: numbers 1234 and 56, punctuation -- "quotes" --
and text in other scripts: café, naïve, años, 中文, emoji 🙂. The end."""


def bytes_to_unicode():
    """GPT-2's byte -> character table (examples/gpt2/gpt2_tokenizer.py)."""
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


def train_bpe(vocab_size):
    """vocab.json and merges.txt contents: byte tokens, then the most frequent
    adjacent pair of SAMPLE's GPT-2 pieces merged repeatedly (ties to the
    first pair seen), then <|endoftext|>."""
    import re
    split = re.compile(r"""'s|'t|'re|'ve|'m|'ll|'d| ?[^\W\d_]+| ?\d+| ?(?:[^\s\w]|_)+|\s+(?!\S)|\s+""")
    byte_map = bytes_to_unicode()
    words = [[byte_map[b] for b in piece.encode("utf-8")] for piece in split.findall(SAMPLE)]
    # The table's own order is GPT-2's: printable bytes, then the shifted ones.
    vocab = {char: i for i, char in enumerate(byte_map.values())}
    merges = []
    while len(vocab) < vocab_size - 1:
        counts = {}
        for word in words:
            for pair in zip(word, word[1:]):
                counts[pair] = counts.get(pair, 0) + 1
        if not counts:
            break
        best = max(counts, key=lambda pair: counts[pair])
        merges.append(best)
        vocab[best[0] + best[1]] = len(vocab)
        for k, word in enumerate(words):
            merged = []
            i = 0
            while i < len(word):
                if i < len(word) - 1 and (word[i], word[i + 1]) == best:
                    merged.append(word[i] + word[i + 1])
                    i += 2
                else:
                    merged.append(word[i])
                    i += 1
            words[k] = merged
    vocab["<|endoftext|>"] = len(vocab)
    lines = "#version: 0.2\n" + "".join(a + " " + b + "\n" for a, b in merges)
    return vocab, lines


def build(n_layer, n_head, n_embd, vocab, n_ctx, seed):
    """Return an ordered dict of HF GPT-2 tensor name -> float32 array.

    Scales are chosen so activations stay order 1 through the stack, the way a
    trained model's do, rather than collapsing or blowing up: a model whose
    logits are all equal checks nothing.
    """
    rng = np.random.default_rng(seed)

    def normal(shape, scale):
        return (rng.standard_normal(shape) * scale).astype(np.float32)

    tensors = {}
    tensors["wte.weight"] = normal((vocab, n_embd), 0.5)
    tensors["wpe.weight"] = normal((n_ctx, n_embd), 0.1)
    mask = np.tril(np.ones((n_ctx, n_ctx), dtype=np.float32)).reshape(1, 1, n_ctx, n_ctx)
    for i in range(n_layer):
        p = "h." + str(i) + "."
        tensors[p + "ln_1.weight"] = (1.0 + normal((n_embd,), 0.1)).astype(np.float32)
        tensors[p + "ln_1.bias"] = normal((n_embd,), 0.1)
        tensors[p + "attn.bias"] = mask
        tensors[p + "attn.c_attn.weight"] = normal((n_embd, 3 * n_embd), 1.0 / np.sqrt(n_embd))
        tensors[p + "attn.c_attn.bias"] = normal((3 * n_embd,), 0.1)
        tensors[p + "attn.c_proj.weight"] = normal((n_embd, n_embd), 0.5 / np.sqrt(n_embd))
        tensors[p + "attn.c_proj.bias"] = normal((n_embd,), 0.05)
        tensors[p + "ln_2.weight"] = (1.0 + normal((n_embd,), 0.1)).astype(np.float32)
        tensors[p + "ln_2.bias"] = normal((n_embd,), 0.1)
        tensors[p + "mlp.c_fc.weight"] = normal((n_embd, 4 * n_embd), 1.0 / np.sqrt(n_embd))
        tensors[p + "mlp.c_fc.bias"] = normal((4 * n_embd,), 0.1)
        tensors[p + "mlp.c_proj.weight"] = normal((4 * n_embd, n_embd), 0.5 / np.sqrt(4 * n_embd))
        tensors[p + "mlp.c_proj.bias"] = normal((n_embd,), 0.05)
    tensors["ln_f.weight"] = (1.0 + normal((n_embd,), 0.1)).astype(np.float32)
    tensors["ln_f.bias"] = normal((n_embd,), 0.1)
    return tensors


CODES = {"F32": "<f4", "F64": "<f8"}


def write_safetensors(path, tensors, dtype):
    header = {"__metadata__": {"format": "pt"}}
    offset = 0
    blobs = []
    for name, array in tensors.items():
        # The values are float32 either way; F64 stores them widened, exactly,
        # so both files describe the same model at two precisions.
        blob = np.ascontiguousarray(array, dtype=CODES[dtype]).tobytes()
        header[name] = {
            "dtype": dtype,
            "shape": list(array.shape),
            "data_offsets": [offset, offset + len(blob)],
        }
        offset += len(blob)
        blobs.append(blob)
    encoded = json.dumps(header, separators=(",", ":")).encode("utf-8")
    # The format pads the header with spaces to an 8-byte boundary.
    encoded += b" " * ((8 - len(encoded) % 8) % 8)
    with open(path, "wb") as handle:
        handle.write(struct.pack("<Q", len(encoded)))
        handle.write(encoded)
        for blob in blobs:
            handle.write(blob)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("out", type=Path, help="directory to write config.json and model.safetensors into")
    parser.add_argument("--layers", type=int, default=2)
    parser.add_argument("--heads", type=int, default=4)
    parser.add_argument("--embd", type=int, default=64)
    parser.add_argument("--vocab", type=int, default=320,
                        help="vocabulary size: 256 byte tokens, merges, and <|endoftext|>")
    parser.add_argument("--ctx", type=int, default=64)
    parser.add_argument("--seed", type=int, default=20261124)
    parser.add_argument("--dtype", choices=sorted(CODES), default="F32",
                        help="tensor storage: F32 as checkpoints on the Hub ship, or F64")
    args = parser.parse_args()
    if args.embd % args.heads != 0:
        parser.error("--embd must be a multiple of --heads")
    if args.vocab < 257:
        parser.error("--vocab must leave room for the 256 byte tokens and <|endoftext|>")

    args.out.mkdir(parents=True, exist_ok=True)
    config = {
        "architectures": ["GPT2LMHeadModel"],
        "model_type": "gpt2",
        "activation_function": "gelu_new",
        "layer_norm_epsilon": 1e-05,
        "n_ctx": args.ctx,
        "n_embd": args.embd,
        "n_head": args.heads,
        "n_layer": args.layers,
        "n_positions": args.ctx,
        "vocab_size": args.vocab,
        "tie_word_embeddings": True,
        # GPT-2 uses its last id as both; transformers warns when they fall
        # outside the vocabulary.
        "bos_token_id": args.vocab - 1,
        "eos_token_id": args.vocab - 1,
    }
    (args.out / "config.json").write_text(json.dumps(config, indent=2) + "\n")
    vocab, merges = train_bpe(args.vocab)
    if len(vocab) != args.vocab:
        parser.error("SAMPLE only supports " + str(len(vocab)) + " tokens; lower --vocab")
    (args.out / "vocab.json").write_text(json.dumps(vocab, ensure_ascii=False), encoding="utf-8")
    (args.out / "merges.txt").write_text(merges, encoding="utf-8")
    write_safetensors(args.out / "model.safetensors",
                      build(args.layers, args.heads, args.embd, args.vocab, args.ctx, args.seed),
                      args.dtype)
    print("wrote " + str(args.out))


if __name__ == "__main__":
    main()
