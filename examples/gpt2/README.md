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
| CPython + NumPy 2.5.2, `OPENBLAS_NUM_THREADS=1` | 0.80 s | 0.99 GB |
| CPython + NumPy 2.5.2, default threads | 1.02 s | 1.03 GB |
| transformers 5.24 + torch 2.15 CPU, float32 (2.0 s of it is `import`) | 2.8 s | n/a |
| pyib executable, system OpenBLAS 0.3.26, `OPENBLAS_NUM_THREADS=1`, input scan | 0.92 s | 1.07 GB |
| pyib executable, system OpenBLAS 0.3.26, default threads, input scan | 1.10 s | 1.09 GB |
| pyib executable, no system BLAS (`PYIB_NUMPY_BACKEND=native`) | 1.71 s | 1.06 GB |
| pyib executable, before the fixes below | 3.3 s | 1.12 GB |
| pyib executable, before the fixes, with `h @ wte.T` | 5.7 s | 1.42 GB |

Medians of 5 runs on an otherwise idle machine. pyib loads OpenBLAS by
itself once it is installed (`apt install libopenblas0-pthread`). Single
threaded and piece by piece, with the input scan described below:

| Piece | pyib | NumPy |
| --- | ---: | ---: |
| 1024 x 1024 product | 17 ms | 18 ms |
| Weight loading | 0.11 s | 0.20 s |
| 11 scans of the 50,257 logits | 1 ms | 22 ms |
| 432 head projections (one forward) | 11 ms | 7 ms |
| 12 MLPs (one forward) | 62 ms | 38 ms |
| 11 vocabulary products, (50257, 768) @ (768,) | 147 ms | 78 ms |

pyib was at parity on large products and faster on loading and scalar loops,
and lost only on BLAS calls whose cost is reading the weights. Before every
BLAS call, `pyib_numpy_blas_matmul` scanned both inputs for their largest
magnitude. That is the overflow guard which keeps floating-point warnings
observable when BLAS worker threads cannot report them. For the vocabulary
product it read the 309 MB table a second time.

For OpenBLAS, the guard now checks the output instead: any NaN or inf there
sends the product back to the native kernel, which recomputes it and raises
the same refusal as before. That only holds for a library that carries NaN and
inf through zero terms as IEEE arithmetic does, which netlib's reference
`dgemv` does not. It was verified for OpenBLAS 0.3.26 before relying on it,
and other libraries keep the input scan. NaN, inf, `inf * 0` and overflowing
inputs give the same results and the same refusals on OpenBLAS (1 and 12
threads) as on the native kernel.

After the change, 15 alternating pyib/CPython pairs, single-threaded, put pyib
at **0.93x CPython's time** (median per-pair ratio). Before, it was 1.15x.
Those pairs ran while a game was using the machine. The ratio within each pair
holds up, but the absolute times (about 1.0 s each) do not, so they are not in
the table. The vocabulary products, measured the same way, went from 1.9x
NumPy's time to parity (110–117 ms against 112–113 ms).

Without a system BLAS, the native kernels are competitive below about 256
wide and 10x behind OpenBLAS on large products (1024: 189 ms).

What this example found and fixed in the compiler and runtime, timed at GPT-2's
real shapes:

| Gap | Before | After |
| --- | ---: | ---: |
| `float(row[i])` built a NumPy scalar per element; now read in place (`ir::numpy_fusion::plan_elements`) | 157 ms for 11 scans | 2 ms |
| `h @ wte.T` gathered a 309 MB transposed copy per call; now read in place | 5.7 s whole run | 1.75 s |
| Matrix-vector products ran a scalar edge loop; now a 16-lane dot per row, or `dgemv` | 28 ms per call | 9 ms (NumPy: 14 ms) |
| `libblas.so.3` was netlib's reference BLAS; now used only if it is OpenBLAS, BLIS or MKL | 84 ms head projections per forward | 25 ms |
| BLAS calls scanned both inputs first; OpenBLAS's output is checked instead | 1.15x CPython whole run | 0.93x |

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

1. Speed: re-time on an idle machine. Check that the output-check guard is
   safe on Accelerate, BLIS and MKL before extending it to them. Without a
   system BLAS, the native GEMM kernel needs cache blocking and packing to
   approach OpenBLAS at large sizes.
2. `json`, `struct`/`int.from_bytes`, `np.frombuffer` and float32, so the
   program reads `config.json` and `model.safetensors` itself.
3. The NumPy indexing family (other axes, transpose permutations, fancy
   indexing), which also enables a KV cache.
4. `np.tanh`, `np.where`, `np.tril`, `np.argmax`, `np.maximum` and `np.var`.
5. The tokenizer's string and `re` pieces, and calls through module attributes.
