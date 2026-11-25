"""Write a small random checkpoint in Hugging Face's GPT-2 file format.

Produces `config.json` and `model.safetensors` exactly as a GPT-2 checkpoint
on the Hub lays them out -- tensor names, Conv1D (in, out) weight shapes, the
fused `c_attn` projection, the `attn.bias` causal-mask buffer -- but at a size
that loads and runs in well under a second. It exists so that `prepare.py`
and `gpt2.py` can be checked end to end, by `tests/gpt2_compare.py`, on a
machine that has not downloaded the real 548 MB checkpoint.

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
    parser.add_argument("--vocab", type=int, default=256)
    parser.add_argument("--ctx", type=int, default=64)
    parser.add_argument("--seed", type=int, default=20261124)
    parser.add_argument("--dtype", choices=sorted(CODES), default="F32",
                        help="tensor storage: F32 as checkpoints on the Hub ship, or F64")
    args = parser.parse_args()
    if args.embd % args.heads != 0:
        parser.error("--embd must be a multiple of --heads")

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
    write_safetensors(args.out / "model.safetensors",
                      build(args.layers, args.heads, args.embd, args.vocab, args.ctx, args.seed),
                      args.dtype)
    print("wrote " + str(args.out))


if __name__ == "__main__":
    main()
