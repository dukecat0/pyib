# GPT-2: a real Hugging Face checkpoint compiled to native code

`gpt2.py` runs OpenAI's GPT-2 (124M) from the files the Hugging Face Hub serves
for [`openai-community/gpt2`](https://huggingface.co/openai-community/gpt2) and
compiles to a standalone executable with no Python interpreter in it. Its
next-token logits and greedy continuation are checked against CPython + NumPy
running the same file, and against `transformers`' `GPT2LMHeadModel` itself.

The compiled program reads the Hub's four files as they are and needs nothing
prepared ahead of time. It loads the weights straight from
`model.safetensors` through `safetensors.numpy.load_file`, which is native in
pyib. It reads the hyperparameters from `config.json` through `json.load`, and
tokenizes the prompt and decodes the continuation with GPT-2's byte-level BPE
from `vocab.json` and `merges.txt` (`gpt2_tokenizer.py`). It splits the fused
attention projection per head with `qkv[:, a:b]`, as transformers does. It
does not import `transformers`, and nothing here is a step towards that;
`transformers`
is built on torch, a prebuilt C++ extension that pyib's native model rules out
(see [What remains](#what-remains)).

## Files

| File | Runs under | Job |
| --- | --- | --- |
| `gpt2.py` | CPython **and** pyib | The model. Reads `config.json`, tokenizes the prompt, loads `model.safetensors`, prints the top-10 next tokens, a greedy continuation (10 tokens, or the optional third argument) generated through a KV cache, and the decoded text |
| `gpt2_tokenizer.py` | CPython **and** pyib | GPT-2's byte-level BPE: `encode` and `decode` from `vocab.json` and `merges.txt` |
| `make_synthetic.py` | CPython + NumPy | A small random checkpoint in the Hub's exact file format, tokenizer files included, for testing without the download |
| `../../tests/gpt2_compare.py` | CPython | Runs every mode and diffs them |
| `../../tests/fuzz_gpt2_tokenizer.py` | CPython | The tokenizer under pyib against CPython, and against transformers' `GPT2TokenizerFast` when installed |

The tokenizer is the GPT-2 algorithm in plain Python. Its split pattern spells
GPT-2's `\p{L}` and `\p{N}` with the stdlib's Unicode classes (`[^\W\d_]`,
`\d`), since `\p{...}` needs the third-party `regex` module. The two agree on
ordinary text. They differ on characters such as `²` or `Ⅻ`, which are
`\p{N}` but not decimal digits.

Under CPython, `gpt2.py` needs NumPy and the `safetensors` package.
`gpt2_compare.py` gives the CPython run the pure-Python reader that
`tests/fuzz_safetensors.py` holds pyib's `load_file` to instead, so it needs
only NumPy. Tensors load in their stored dtype in every runtime: the Hub's
GPT-2 is float32, and so is the whole forward pass.

## Run it

```bash
# once: fetch the checkpoint (548 MB of weights)
mkdir -p ~/gpt2 && cd ~/gpt2
for f in config.json vocab.json merges.txt model.safetensors; do
  curl -sSfLO https://huggingface.co/openai-community/gpt2/resolve/main/$f
done
cd -

python3.12 examples/gpt2/gpt2.py ~/gpt2 "Hello, my dog is cute"                   # CPython + NumPy
./target/release/pyib --jit examples/gpt2/gpt2.py ~/gpt2 "Hello, my dog is cute"  # pyib JIT
./target/release/pyib examples/gpt2/gpt2.py ~/gpt2-bin && ~/gpt2-bin ~/gpt2 "Hello, my dog is cute"
```

The differential check, on a synthetic checkpoint (no download) or the real one:

```bash
python3.12 tests/gpt2_compare.py
python3.12 tests/gpt2_compare.py --checkpoint ~/gpt2
```

Its `hf` mode runs `GPT2LMHeadModel.from_pretrained` in float64 and checks
both the logits and the tokenizer against `GPT2TokenizerFast`; it is skipped
with a message when torch or transformers is not installed. The tolerance
follows the checkpoint: 1e-9 relative for float64 weights, 1e-5 for float32.
With no `--checkpoint` it checks a synthetic model stored both ways.

## What it produced

GPT-2 124M from `openai-community/gpt2`, prompt `"Hello, my dog is cute"`,
2026-11-25, WSL2 on a 12-thread x86-64, float32 weights read from
`model.safetensors`:

```
== /home/jason/gpt2work/gpt2: F32 weights, relative tolerance 1e-05
prompt 'Hello, my dog is cute' -> 15496 11 616 3290 318 13779
text: "Hello, my dog is cute. I'm not sure if she's a puppy"
hf: tokenizer agrees on 'Hello, my dog is cute'
hf: match, worst relative difference 3.081481832313347e-07
jit: match, worst relative difference 1.9883455116182012e-07
aot: match, worst relative difference 1.9128508957593816e-07
PASS
```

The reference here is CPython + NumPy running `gpt2.py` in float32. `hf` is
transformers' `GPT2LMHeadModel` in float64 on the same file. All four have the
same top-10 next tokens and the same 10-token greedy continuation, and their
logits agree to float32 precision (2**-24 is 6e-8). Run in float64 -- the
synthetic F64 checkpoint, or the earlier version of this example that widened
every tensor -- they agree to a few float64 ulp, 5e-16. The prompt ids are the
ones transformers' own docs give for this sentence.

## Speed

**Generation with the KV cache.** Each layer keeps every head's keys and
values, so after the prompt each new token runs one position through the
model instead of the whole sequence. Best of 3, single-threaded, float32,
2026-11-25; the cached and recomputing runs produce the same tokens:

| New tokens | pyib, cached | pyib, recomputing | CPython, cached | CPython, recomputing |
| ---: | ---: | ---: | ---: | ---: |
| 10 | 0.22 s | 0.54 s | 0.29 s | 0.54 s |
| 100 | 1.41 s | 12.68 s | 1.76 s | 7.54 s |

pyib is 1.25x faster than CPython on cached generation. Recomputing, it fell
behind as the sequence grew -- 12.7 s against 7.5 s at 100 tokens -- and the
prompt pass did the same; see below.

**Long prompts.** The prompt pass (load, prompt, no new tokens), single
threaded, float32, one run each, 2026-11-25:

| Prompt tokens | pyib before | pyib now | CPython |
| ---: | ---: | ---: | ---: |
| 64 | 0.30 s, 0.80 GB | 0.29 s, 0.61 GB | 0.20 s, 1.10 GB |
| 256 | 1.01 s, 1.75 GB | 0.47 s, 0.86 GB | 0.38 s, 1.10 GB |
| 512 | 2.03 s, 3.40 GB | 0.92 s, 1.34 GB | 0.65 s, 1.10 GB |

Two pyib problems made the pass grow faster than NumPy's:

- **No array temporary was ever freed during the pass.** A function more
  than one call below module level never collects, and array temporaries were
  not region allocations, so every layer's intermediates stayed alive until
  the program ended -- 3.4 GB at 512 tokens, and a page fault for every 4 KB of
  each new temporary. They are region allocations now (DESIGN.md#memory),
  freed when the function that made them returns.
- **Mixed-dtype operations took a per-element loop.** `np.multiply(z >= 0,
  two)` in GELU -- a float comparison, then bool times float32 -- ran at 100x
  NumPy's time. Both now take dense kernels (21x faster).

Then float32 `exp`, which softmax and GELU call on every layer, some 57
million elements a pass: a scalar `expf` call per element was 4.6x NumPy's
SIMD `exp`. It is now glibc's own algorithm written as a loop the compiler
vectorizes -- same table, same constants, same rounding, checked against
both of glibc's builds over all 2^32 floats with no difference -- so results
stay bit-identical to libm at 0.9-1.1x NumPy's time (DESIGN.md#numpy). At
512 tokens the whole run now takes 0.46-0.67 s against CPython's 0.63-0.75 s
(best three of six each; this machine varies run to run by up to 3x), from
0.76 s against 0.67 s before.

What is left: plain elementwise kernels are at NumPy's speed once their
temporaries reuse memory -- an earlier version of this section blamed vector
width, wrongly; executables are built with `-march=native`. A row
`max(axis=1)` is 2.3x NumPy's time, and other libm-backed ufuncs (`sqrt`,
`log`, `sin`, ...) are still a scalar call per element, about 4x. And a value
a function returns is not freed by its caller, so peak memory still grows
with the prompt (1.36 GB against CPython's 1.10 GB at 512 tokens).

**Before the cache**, float32 as the Hub ships the weights, the prompt plus
10 recomputed tokens: 9 alternating single-threaded pairs on an idle machine,
2026-11-25.

| Run | Time | Peak RSS |
| --- | ---: | ---: |
| CPython + NumPy 2.5.2 + safetensors 0.8 | 0.58 s | 1.07 GB |
| pyib executable, system OpenBLAS 0.3.26 | 0.56 s | 0.55 GB |

Level on time (median per-pair ratio 1.00) at half the memory: pyib loads the
0.5 GB of weights in 0.06 s and holds them once, while CPython peaks with the
file both mapped and copied. Getting there took two fixes beyond pyib's
float32 support. In `gpt2.py`, the causal mask (`np.zeros`, float64) and
GELU's sign (bool times a Python float, float64) promoted every activation to
float64, so each product with a float32 weight converted the weight first --
CPython ran at 2.6 s and pyib at 4.7 s until both kept the activations'
dtype. In pyib, a float32 `v @ wte.T` gathered the transposed table through
the generic element accessor, 260 ms a call; it now reads it in place
(`sgemv`, `sgemm` with a transposed operand, or a single-precision dot per
cell), 3.5 ms a call against NumPy's 3 ms.

**float64**, from before pyib stored float32 (every tensor widened on load).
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

Reading `model.safetensors` directly, with the fused `c_attn` product sliced
per head, the pyib executable takes **0.89 s**. The committed
`.npy`/per-head version of the script under CPython also takes 0.89 s (median
per-pair ratio 0.97, 9 alternating single-threaded pairs on an idle machine,
2026-11-25). Loading costs 0.13 s from safetensors against 0.11 s from
per-tensor `.npy` files, and peak memory is 1.2 GB. The two runs do slightly
different work: pyib does one (T, 768) @ (768, 2304) product per layer and
slices it, where the `.npy` version does 36 per-head products. Under CPython,
the pure-Python reader `gpt2_compare.py` uses copies the whole file (2.5 GB
peak, 1.29 s), so it is a correctness reference, not a speed one.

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
list for running a Hugging Face model with nothing but the compiled program.

**No longer workarounds.** The prompt was tokenized by a CPython step,
`prepare.py`, which is gone. Tokenizing in the compiled program needed:

- `re` on characters rather than bytes. The engine (`runtime/regex.c`) stepped
  over UTF-8 bytes with ASCII-only `\w`/`\d`/`\s`, so on non-ASCII text it
  answered differently from CPython without any error: `re.findall(r"\w+",
  "años")` was `['a', 'os']`, and `.` split a character in two. It now steps
  over code points with Unicode classes and character positions, and supports
  lookahead (`\s+(?!\S)` is in GPT-2's pattern), `\x`/`\u` escapes and
  `re.ASCII`. Scanning (`findall`, `sub`, `split`) also follows Python 3.7's
  rule for empty matches now. `tests/fuzz_re.py` checks all of it.
- `str.encode`, `bytes(...)` and `bytes.decode` with CPython's UTF-8 error
  handling (`tests/fuzz_utf8_decode.py`), `dict(pairs)`, `min`/`max` with
  `key=`, and `Path.read_text`.
- Four compiler fixes. `"".join(<generator>)` and `xs.extend(<generator>)`
  read the generator's id as a list's ("list id 0 is out of range"). A
  generator expression over a zero-argument method call (`c for c in
  s.split()`) bound the generator as the method's receiver in the bytecode
  frontend. `piece.encode(...)` on a str of unproven type called the
  tokenizer class's own `encode` and recursed until the stack overflowed;
  `encode` and `decode` now dispatch on the runtime tag, as `get` does. And a
  method returning a cached tuple (`self.bpe(token)`) had its result freed at
  the end of the caller's loop iteration, because a method call with a tuple
  result was taken for a builtin allocation
  (`tests/cases/cached_method_result.py`).

`gpt2_tokenizer.py` itself still bends in one place: `encode` and `decode`
use list comprehensions where a generator expression is the obvious
spelling. A generator expression in a method closes over `self`, and the
bytecode frontend, which AOT builds use by default, refuses that ("a closure
with no function index"). The source frontend compiles it.

`config.json` was read by `prepare.py` and handed
over as a `config.txt` of six numbers, because pyib had no `json` module. It
has `json.loads` and `json.load` now (`runtime/json.c`, CPython 3.12's
decoder: same values, same error messages), and `gpt2.py` reads the file
itself, refusing the variants it does not implement -- another `model_type`,
a non-tanh activation, an untied head. Doing so
found one compiler gap: a decoded document has no compile-time type, so
`config.get("n_ctx", 1024)` was bound to the one class with a `get`
(`Loader.get(self, name)`) and refused for its arity. Dict readers on an
unsettled receiver now dispatch on the runtime tag
(`tests/cases/unsettled_dict_get.py`).

Earlier versions converted the checkpoint to one
`.npy` per tensor and split `c_attn` into per-head matrices on the CPython
side. Neither was needed. `load_file` was already native (the first version of
this README wrongly listed it as a gap), and slicing a non-leading axis --
`qkv[:, a:b]` -- now compiles to a view (`Inst::IndexTuple`). Slicing an
untyped value such as a `load_file` tensor (`wpe[0:T]`) now takes the array
path too; before, it reached the list machinery.

**No longer converted:** float32 tensors load as float32 since pyib stores
float32, and the pass stays float32 throughout (see [Speed](#speed)).

**In `gpt2.py` itself:**

- **Modules call `.forward(x)`, not `module(x)`.** Calling a callable instance
  stored in an attribute (`self.ln_1(x)`, the `nn.Module` idiom) is refused:
  "calls through instance fields shadowing class methods are not supported".
  When several classes define `__call__` with different arities, a call on a
  list element also fails: "no class's `__call__` takes these arguments".
- **GELU, the causal mask and the greedy step use NumPy directly** --
  `np.tanh`, `np.tril` with `np.where`, `np.argmax`. Earlier versions built
  tanh from `exp(-2|z|)` (a plain `exp(-2z)` overflows on real activations, and
  pyib stops on a floating-point warning where NumPy only warns), filled the
  mask in a loop, and scanned for the best token, because none of those
  functions existed. float32 `np.tanh` can differ from NumPy's by one ulp:
  NumPy uses its own SIMD kernel on x86 (DESIGN.md#numpy).
- **The embedding lookup is `np.stack([wte[t] for t in tokens])`.** There is
  no list-of-ints (fancy) indexing.
- **Top-10 is a scan.** There is no `np.argsort`.
- **The KV cache grows by `np.concatenate`.** Each head's keys and values
  are a (T, d_head) array that gains a row per token, copied each time --
  O(T) per token, which is small beside the projections at GPT-2's sizes.
  transformers preallocates or concatenates along a head axis; slice
  assignment into a preallocated cache is not available.
- **Model methods are named for the compiler too.** Writing the cache exposed
  a compiler bug: `block.step(x)`, on a receiver whose class the compiler
  could not prove, sent the array `x` into every class's `step` parameter --
  including the model's own `step(token)` -- and the real call site, passing a
  list element of unproven type, was skipped instead of widening the
  parameter. `token` was typed as an array. In a smaller program
  (`tests/cases/unsettled_argument_param.py`) the same thing turned
  `count + 1` on the int 3 into array arithmetic on an unrelated array. Fixed
  in `infer_param_tags`; nothing in `gpt2.py` works around it. Typing such
  parameters soundly then exposed a second bug: a range iterated without a
  compile-time type counted from 0 by 1 to its stop, ignoring its start and
  step (`tests/cases/untyped_range_iteration.py`). Also fixed.
- **Heads are a loop with `np.concatenate`.** transformers reshapes to
  (T, heads, d_head) and transposes; `transpose(0, 2, 1, 3)` is not
  available, so each head's columns are sliced and the results joined.

## What remains

Importing `transformers` itself is not a near-term target. It is built on torch,
and both torch and the `tokenizers`/`safetensors` packages are prebuilt native
extensions. pyib compiles Python source and does not load CPython wheels. The
library also leans on runtime machinery pyib has not reached even for Rich:
lazy modules with `__getattr__`, `importlib`, `getattr`/`setattr`, `**kwargs`
configs and `inspect`.

The reachable target is the one this example works towards: Hugging Face
checkpoints and tokenizers read and run natively. In order of what it unlocks:

1. ~~The `json` module, so the program reads `config.json` itself.~~ Done;
   `json.dumps` is still missing.
2. The rest of the NumPy indexing family: transpose permutations, fancy
   indexing (`wte[ids]`), and slice assignment for a preallocated KV cache.
   Free returned arrays in the caller, and speed up the row `max(axis=1)`,
   which are what is left of the long-prompt gap.
3. ~~`np.tanh`, `np.where`, `np.tril`, `np.argmax`, `np.maximum` and
   `np.var`.~~ Done, with `np.argmin` and `np.minimum`; `np.argsort` and
   `np.nan` remain.
4. ~~The tokenizer's string and `re` pieces.~~ Done. Calls through module
   attributes (`self.ln_1(x)`) remain, and so do builtins passed as values
   (`sorted(xs, key=len)`, now refused with that reason rather than "call has
   too few arguments").
5. Speed: re-time on an idle machine. Check that the output-check guard is
   safe on Accelerate, BLIS and MKL before extending it to them. Without a
   system BLAS, the native GEMM kernel needs cache blocking and packing to
   approach OpenBLAS at large sizes.
