# GPT-2: a real Hugging Face checkpoint compiled to native code

`gpt2.py` runs OpenAI's GPT-2 (124M) from the files the Hugging Face Hub serves
for [`openai-community/gpt2`](https://huggingface.co/openai-community/gpt2) and
compiles to a standalone executable with no Python interpreter in it. Its
next-token logits and greedy continuation are checked against CPython + NumPy
running the same file, and against `transformers`' `GPT2LMHeadModel` itself.

This is phase 0 of Hugging Face support: it runs a real model by moving
everything pyib cannot do yet into a one-time CPython conversion step. It does
not import `transformers`, and nothing here is a step towards that; `transformers`
is built on torch, a prebuilt C++ extension that pyib's native model rules out
(see [What remains](#what-remains)).

## Files

| File | Runs under | Job |
| --- | --- | --- |
| `convert.py` | CPython + NumPy | Reads `config.json`, `model.safetensors`, `vocab.json`, `merges.txt`; writes `config.txt`, `prompt.txt` and one float64 `.npy` per tensor |
| `gpt2.py` | CPython **and** pyib | The model. Prints the top-10 next tokens and a 10-token greedy continuation |
| `make_synthetic.py` | CPython + NumPy | A small random checkpoint in the Hub's exact file format, for testing without the download |
| `../../tests/gpt2_compare.py` | CPython | Converts, runs every mode and diffs them |

`convert.py` needs NumPy and nothing from the Hugging Face stack: a safetensors
file is an 8-byte header length, a JSON header and raw bytes, so it is parsed
with `struct`, `json` and `np.memmap`. The byte-level BPE tokenizer is the
GPT-2 algorithm in plain Python; it uses the `regex` module when installed and
an equivalent stdlib pattern otherwise.

## Run it

```bash
# once: fetch the checkpoint (548 MB of weights)
mkdir -p ~/gpt2 && cd ~/gpt2
for f in config.json vocab.json merges.txt model.safetensors; do
  curl -sSfLO https://huggingface.co/openai-community/gpt2/resolve/main/$f
done
cd -

python3.12 examples/gpt2/convert.py ~/gpt2 ~/gpt2-npy --prompt "Hello, my dog is cute"
python3.12 examples/gpt2/gpt2.py ~/gpt2-npy                     # CPython + NumPy
./target/release/pyib --jit examples/gpt2/gpt2.py ~/gpt2-npy    # pyib JIT
./target/release/pyib examples/gpt2/gpt2.py ~/gpt2-bin && ~/gpt2-bin ~/gpt2-npy
```

The differential check, on a synthetic checkpoint (no download) or the real one:

```bash
python3.12 tests/gpt2_compare.py
python3.12 tests/gpt2_compare.py --checkpoint ~/gpt2
```

Its `hf` mode runs `GPT2LMHeadModel.from_pretrained` in float64 and checks
both the logits and the tokenizer against `GPT2TokenizerFast`; it is skipped
with a message when torch or transformers is not installed.

## What it produced

GPT-2 124M from `openai-community/gpt2`, prompt `"Hello, my dog is cute"`,
2026-11-24, WSL2 on a 12-thread x86-64:

```
prompt 'Hello, my dog is cute' -> 15496 11 616 3290 318 13779
text: "Hello, my dog is cute. I'm not sure if she's a puppy"
hf: tokenizer agrees on 'Hello, my dog is cute'
hf: match, worst relative difference 1.481432838410342e-15
jit: match, worst relative difference 3.248503184707146e-15
aot: match, worst relative difference 2.165668789804764e-15
PASS
```

The reference here is CPython + NumPy running `gpt2.py`. `hf` is transformers'
`GPT2LMHeadModel` in float64 on the original safetensors file, so all four
agree. They have the same top-10 next tokens, the same 10-token greedy
continuation, and logits within a few ulp. The prompt ids are the ones
transformers' own docs give for this sentence.

## Speed

Whole-program wall time, typical of several runs. The script, weights and
binary were copied to ext4 first (see the note in
[../transformer/README.md](../transformer/README.md#timing)). Each run loads
1 GB of float64 weights, does 11 forward passes and does 11 scans over the
50,257-token vocabulary. 2026-11-24, WSL2, 12-thread x86-64.

| Run | Time | Peak RSS |
| --- | ---: | ---: |
| CPython + NumPy 2.5.2, `OPENBLAS_NUM_THREADS=1` | 0.8–1.1 s | 1.01 GB |
| CPython + NumPy 2.5.2, default threads | 0.9–2.1 s | 1.06 GB |
| transformers 5.24 + torch 2.15 CPU, float32 (2.0 s of it is `import`) | 2.8 s | n/a |
| pyib executable | 1.75 s | 1.09 GB |
| pyib executable, before the fixes below | 3.3 s | 1.12 GB |
| pyib executable, before the fixes, with `h @ wte.T` | 5.7 s | 1.42 GB |

pyib is still about 2x slower than CPython here. NumPy brings its own
OpenBLAS, and this machine's only system BLAS is netlib's reference
implementation. pyib now declines that library and runs its native kernels.
Those kernels are competitive below about 256 wide but 10–20x behind OpenBLAS
for large square products (1024: 189 ms native, 19 ms NumPy single-threaded).
Installing OpenBLAS (`apt install libopenblas0-pthread`), which pyib loads
automatically, is the next thing to measure. Loading weights is not the
problem: 0.2 s in pyib, 0.37 s in CPython.

What this example found and fixed in the compiler and runtime, timed at GPT-2's
real shapes:

| Gap | Before | After |
| --- | ---: | ---: |
| `float(row[i])` built a NumPy scalar per element; now read in place (`ir::numpy_fusion::plan_elements`) | 157 ms for 11 scans | 2 ms |
| `h @ wte.T` gathered a 309 MB transposed copy per call; now read in place | 5.7 s whole run | 1.75 s |
| Matrix-vector products ran a scalar edge loop; now a 16-lane dot per row, or `dgemv` | 28 ms per call | 9 ms (NumPy: 14 ms) |
| `libblas.so.3` was netlib's reference BLAS; now used only if it is OpenBLAS, BLIS or MKL | 84 ms head projections per forward | 25 ms |

Multithreaded BLAS also loses at these sizes: NumPy is often faster with one
thread. pyib's BLAS follows the library's own thread settings.

## Where the code is shaped by the compiler

Each workaround below names the gap behind it. Together they are the work
list for running a Hugging Face model without `convert.py`.

**Done in `convert.py`, because the compiled program cannot do it:**

| Step | Missing in pyib |
| --- | --- |
| Parse `config.json` and the safetensors header | `json` and `struct` modules, `int.from_bytes`, `np.frombuffer` |
| Store float32 | the float32 dtype: everything is converted to float64, so the weights take 1 GB |
| Split the fused `c_attn` (768, 2304) weight into per-head q/k/v | slicing a non-leading axis (`w[:, a:b]`), `transpose(0, 2, 1, 3)` |
| Tokenize the prompt (byte-level BPE) | `str.encode`, `bytes(...)`, keyword arguments to built-ins (`min(key=)`; `sorted(key=len)` fails with a misleading "call has too few arguments"), `re` lookahead (`\s+(?!\S)`) |

**In `gpt2.py` itself:**

- **Modules call `.forward(x)`, not `module(x)`.** Calling a callable instance
  stored in an attribute (`self.ln_1(x)`, the `nn.Module` idiom) is refused:
  "calls through instance fields shadowing class methods are not supported".
  When several classes define `__call__` with different arities, a call on a
  list element also fails: "no class's `__call__` takes these arguments".
- **GELU's tanh is built from `exp(-2|z|)` and `z >= 0`.** There is no
  `np.tanh`. The simpler `2 / (1 + exp(-2z)) - 1` used by
  `examples/transformer` overflows on real GPT-2 activations. NumPy returns
  inf with a RuntimeWarning, and the right answer. pyib stops with "floating-point
  warnings from a NumPy ufunc are not supported". A model that works in NumPy
  only because overflow is tolerated will stop here.
- **The causal mask is an assignment loop.** There is no `np.tril` or
  `np.where`.
- **The embedding lookup is `np.stack([wte[t] for t in tokens])`.** There is
  no list-of-ints (fancy) indexing.
- **Top-k is a scan.** There is no `np.argmax` or `np.argsort`.
- **No KV cache.** Each new token recomputes the whole prefix, because
  appending along a non-leading axis is not available.

## What remains

Importing `transformers` itself is not a near-term target. It is built on torch,
and both torch and the `tokenizers`/`safetensors` packages are prebuilt native
extensions. pyib compiles Python source and does not load CPython wheels. The
library also leans on runtime machinery pyib has not reached even for Rich:
lazy modules with `__getattr__`, `importlib`, `getattr`/`setattr`, `**kwargs`
configs and `inspect`.

The reachable target is the one this example starts on: Hugging Face
checkpoints and tokenizers read and run natively, with `convert.py` removed one
row at a time. In order of what it unlocks:

1. Speed: re-time against an installed OpenBLAS. Without one, the native
   GEMM kernel needs cache blocking and packing to approach it at large sizes.
2. `json`, `struct`/`int.from_bytes`, `np.frombuffer` and float32, so the
   program reads `config.json` and `model.safetensors` itself.
3. The NumPy indexing family (other axes, transpose permutations, fancy
   indexing), which also enables a KV cache.
4. `np.tanh`, `np.where`, `np.tril`, `np.argmax`, `np.maximum` and `np.var`.
5. The tokenizer's string and `re` pieces, and calls through module attributes.
