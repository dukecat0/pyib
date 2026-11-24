# Tiny GPT: a transformer forward pass compiled to a native binary

A decoder-only transformer that compiles to a standalone executable with no
Python interpreter in it. Two layers, four heads, `d_model` 32, a 16-token
vocabulary, 18,176 float64 parameters loaded from a text file at run time.

The same `tiny_gpt.py` is both the implementation and its own reference: run it
under CPython and it uses real NumPy; compile it with pyib and it uses pyib's
ndarray descriptors and native kernels. `tests/transformer_compare.py` runs both
and diffs the output.

## Run it

```bash
python3.12 examples/transformer/make_weights.py        # writes weights.txt
python3.12 examples/transformer/tiny_gpt.py            # CPython + NumPy
./target/release/pyib --jit examples/transformer/tiny_gpt.py
```

The same weights in binary form, one `.npy` per tensor plus `layout.txt`, load
through `np.load` instead of a text parse. Pass the directory instead of the
file; the output is identical:

```bash
python3.12 examples/transformer/make_weights.py --npy /tmp/weights_npy
./target/release/pyib --jit examples/transformer/tiny_gpt.py /tmp/weights_npy
```

Executable mode, which is the point of the exercise:

```bash
./target/release/pyib examples/transformer/tiny_gpt.py /tmp/tiny_gpt
/tmp/tiny_gpt examples/transformer/weights.txt
```

The differential check across all three:

```bash
python3.12 tests/transformer_compare.py
```

`weights.txt` is generated and git-ignored; `make_weights.py` reproduces it
exactly from a fixed LCG, so it needs no third-party package and does not
depend on a NumPy version.

## What it produced

```
cpython: 17 numeric values, 5 exact lines
jit: match, worst difference 5.551115123125783e-16
aot: match, worst difference 6.661338147750939e-16
PASS
```

Every logit agrees with CPython to within 7e-16 absolute, on logits of order 1.
That is float64 accumulation-order noise, which is expected and documented:
pyib dispatches large float64 products to its own standalone OpenBLAS and
reduces with its own chunking, while NumPy's wheel carries a different OpenBLAS
build ([DESIGN.md#matrix-products](../../DESIGN.md#matrix-products)). `argmax`
and the greedy continuation are identical.

The model is untrained, so the greedy continuation degenerates to a repeated
character. That is the expected behaviour of random weights, not a defect --
the example exists to check that the arithmetic matches, not that the output
means anything.

`PYIB_STRICT=1` and `PYIB_FRONTEND=source-only` both pass, so nothing here is a
deferred stub and the whole file compiles through the Rust source frontend
without starting a Python helper.

## Timing

WSL2 on an AMD Ryzen 5 9600X, best of 9 fresh processes, whole-program wall
time including weight loading.

**Measure this on ext4, not on `/mnt/c`.** The checkout lives on a 9P mount and
the script, the 364 KB weight file and `sys.path[0]` all sit on it, which adds
roughly 70 ms to the CPython run and 4 ms to the native one -- enough to double
the apparent gap. The numbers below were taken with the script, the weights and
the binary copied to `/tmp`. Running the same comparison in place inflates both
sides unevenly and flatters pyib.

| Mode | Best | Median |
| --- | ---: | ---: |
| CPython 3.12 + NumPy 2.5.2, `.py` | 77.3 ms | 85.3 ms |
| CPython, precompiled `.pyc` | 70.9 ms | 93.9 ms |
| pyib executable | 4.0 ms | 4.2 ms |

19x, and the headline ratio is the least interesting number here. On the same
machine `python3.12 -c "import numpy"` costs 58.3 ms and `/bin/true` costs
0.34 ms, so about 19 ms of CPython's time and 3.7 ms of pyib's is actual work.
That is roughly **5x on the work itself**; the rest of the 19x is interpreter
and NumPy import startup that a native binary never pays.

Nor is the 5x a matmul speedup. The matrices here are 8x32 by 32x8; pyib's
tiled native kernel handles them and BLAS never gets a look in. The time goes
to the weight parse (18,176 `float()` calls) and to per-operation dispatch
across a few hundred small array operations -- exactly the glue an interpreter
pays for and compiled code does not. At sizes where a real transformer lives,
GEMM dominates and both sides call the same kind of library:
`docs/numpy-benchmarks.md` records 512x512 float64 products at 2.26 ms for pyib
against 2.59 ms for NumPy. Parity, not an order of magnitude.

The precompiled-`.pyc` row is there to bound what a faster Python *compiler*
could contribute to this workload: nothing measurable. Compiling the source to
bytecode costs 1.08 ms of the 77.3 ms, and the saving is inside the run-to-run
noise -- the medians invert. Bytecode is not where the time goes.

### What compilation costs

| Step | Time |
| --- | ---: |
| CPython source -> `.pyc` (in-process) | 1.08 ms |
| pyib source -> in-memory native (`--jit`, minus the 4 ms run) | ~304 ms |
| pyib source -> native executable (LLVM + `clang -O2` + link) | 3687 ms |

Three orders of magnitude, and that is the trade, not a defect: pyib does type
inference, escape and allocation analysis, LLVM optimisation and a link, to
produce something that then runs 19x faster every time. `--jit` pays the
compile on every run and is the wrong mode for this workload; executable mode
pays it once.

## Where the code is shaped by the compiler rather than by taste

Each of these is a workaround. They are listed in the order a reader will hit
them, with what it would take to remove each one.

**Attention heads are separate matrices in the weight file.** The usual
implementation keeps one `(D_MODEL, D_MODEL)` block per projection and splits
it with `w[:, h*D_HEAD:(h+1)*D_HEAD]`, then moves the head axis with
`transpose(0, 2, 1, 3)`. Slicing selects the leading axis only, and custom
transpose permutations are refused -- only full axis reversal (`.T`) exists --
so neither is available. The example loops over heads with 2-D projections and
joins with `np.concatenate(..., axis=1)`. Removing this needs tuple slicing and
transpose permutations, both listed under
[NumPy breadth](../../DESIGN.md#numpy-breadth).

**The causal mask is an element-assignment loop.** No `np.tril`, `np.triu` or
`np.where`, and no boolean-index assignment; single-element `m[i, j] = v` is
supported, so the mask is filled with two nested loops. It is built once per
forward pass and the attention arithmetic stays vectorised, so this costs
little, but it is three lines where one would do.

**`tanh` is built from `exp`, and `argmax` is a loop.** `tanh(z) = 2 / (1 +
exp(-2z)) - 1` is exact in real arithmetic and uses only implemented ufuncs.
`np.argmax` does not exist, so greedy decoding scans with `float()` extraction
-- which is native code here, not an interpreted loop, so it is cheap.

**Matrix products are `np.matmul(a, b)`, not `a @ b`.** `@` is lowered only
when the compiler can already prove an operand is an array. A function
parameter carries no such proof, so `@` inside a helper is refused by name
while the registered `np.matmul` compiles. This one is a tag-inference gap
rather than a missing operation: `BinOp::MatMul` maps to `Tag::Top` in
`src/ir/tags.rs`, where the elementwise operators above it map an array operand
through to an array result.

**Reductions use `np.mean` / `np.max` / `np.sum`, and some locals are re-wrapped
in `np.array(...)`.** Same root cause: method and attribute lookup needs a
statically known array tag, which function parameters do not carry, so
`x.mean(axis=1)` inside a helper fails with `'mean' is not a method of any
class here` while `np.mean(x, axis=1)` compiles. The `np.array(...)` wraps are
tag pins that buy `.T` and integer indexing inside a function, at the cost of a
copy that is negligible at this size. Note that operators are fine once one
operand is proven: `x - mu` compiles because `mu` came from `np.mean`, which is
why the bodies still read like arithmetic.

**Weights are addressed by integer index, not by name.** A dict of name ->
array was the first thing tried, and it found a compiler bug — since fixed, so
this one is no longer a constraint. See below.

**One local is pre-bound before a `with`.** `text = ""` ahead of
`with path.open() as handle:` is not stylistic. A local first assigned inside a
`with` and read after it compiles to `LOAD_FAST_CHECK`, which the bytecode
frontend does not lower, so executable mode would otherwise require
`PYIB_FRONTEND=source`.

## A defect this example found, since fixed

Writing the weight loader turned up a miscompile: a dict whose string keys were
built at run time lost them. `len(d)` was right, because the rows were all
still there, while any lookup or key iteration trapped inside the runtime with
`string id 22 is out of range (24 live)` -- a message that names the index and
the watermark and so reads as a range problem, when 22 is plainly below 24. The
failing half of that check was the generation compare beside it: the row had
been handed to someone else.

The cause was in the escape analysis. `Inst::SetSubscript { container, index,
value }` was destructured as `{ container, value, .. }` in both
`escaping_values_with_aliases` and `escapes_body`, so `d[k] = v` recorded that
the dict retains `v` and said nothing about `k`. For a list that is correct --
the index is a number and owns no row -- but for a dict the index *is* the key.
A key the frame had allocated therefore looked like a frame temporary, and the
region freed it at exit while the dict kept pointing at it. `BuildMap` had
always retained both halves, so `{k: v}` was right and `d[k] = v` was not.

Both sites now retain the index. `tests/cases/dict_runtime_string_keys.py` is
the regression test, and it covers the shapes that made the first diagnosis too
narrow: the defect needed neither a loop, nor concatenation, nor a function
boundary.

**The integer indexing below is kept anyway.** It is a little faster than
hashing 72 names on every lookup, and the weight file's tensor order is a
contract worth stating explicitly. It is no longer a workaround -- the dict
version compiles correctly now -- so treat it as a choice rather than a
constraint.

## Benchmark

`benchmarks/transformer/bench.py` times `forward()` at three sizes derived from
this same source -- it rewrites only the size constants at the top of
`tiny_gpt.py` and `make_weights.py` -- and checks every sample's logits against
NumPy within 1e-9:

```bash
python3.12 benchmarks/transformer/bench.py
python3.12 benchmarks/transformer/bench.py --configs medium --baseline /path/to/old/pyib
```

On an Apple M1 (NumPy 2.5.2, both sides on Accelerate BLAS), median milliseconds
per forward pass over a full context with `.npy` weights, 2026-11-24:

| Config | Shape | CPython + NumPy | pyib | pyib vs NumPy | Load: NumPy / pyib |
| --- | --- | ---: | ---: | ---: | ---: |
| tiny | 2L 4H d32 ff64 T16 | 0.252 | 0.101 | 2.49x faster | 4.8 / 2.1 |
| small | 4L 4H d128 ff512 T64 | 3.259 | 3.069 | 1.06x faster | 10.5 / 4.6 |
| medium | 2L 8H d256 ff1024 T128 | 7.173 | 7.523 | 0.95x | 8.4 / 4.0 |

At the toy size pyib wins on per-call overhead. At the larger sizes the time is
BLAS, scalar `exp` (as fast as NumPy's on arm64) and elementwise temporaries;
the profile of the remaining gap shows about 6% of the pass in collector
safepoints (array temporaries wait for a collection, where NumPy's reference
counting frees them at once) and a slower BLAS dispatch (`matmul_256` in
`benchmarks/numpy/bench.py`: 0.135 ms against NumPy's 0.105 ms). Weight
loading is about 2x faster than CPython in both formats; `--weights txt` times
the text file instead (191 ms against 471 ms for medium).

Compiling with `PYIB_FAST_MATH=1` lets `np.exp` (softmax and GELU) use the
platform's vector exp, within one ulp of NumPy instead of bit-identical; in the
same batch it took the forward pass from 4.33 to 3.28 ms (small) and from 10.91
to 8.67 ms (medium), 1.3x NumPy at both sizes. The logits stay well inside the
compare harness's 1e-9 tolerance:

```bash
PYIB_FAST_MATH=1 python3.12 benchmarks/transformer/bench.py
```

## What this says about bigger models

Nothing here is near a real model, and three gaps stand between this and one:

- **No float32.** Only bool, int8, int64, float16 and float64 are stored.
  float64 doubles the memory and the BLAS time against the fp32 a real model
  would use, and float16 kernels compute in float32 and round every operation.
  A 1.5B-parameter model in float64 is 12 GB of weights.
- **Binary weights are one `.npy` per tensor.** `np.load` reads each file
  straight into the array buffer, which takes the medium benchmark config from
  191 ms of text parsing to 4 ms. There is still no `.npz`, `np.frombuffer` or
  memory mapping, so a large model's weights are loaded fully into float64.
- **No KV cache without non-leading-axis slicing.** This example recomputes the
  whole prefix each step, which is O(T^2) and acceptable at T=16 only.

The forward pass itself -- attention, LayerNorm, GELU, a tied output head,
batched matmul up to 64 dimensions, broadcasting -- is here and matches CPython
to the last few bits.
