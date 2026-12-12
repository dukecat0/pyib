# A GPT trained in pure Python, with its own autograd

`autograd_gpt.py` trains a small GPT from scratch with no NumPy and no import
beyond `math` and `sys`. Every number in the model is a `Value`: a scalar that
records the inputs it was computed from and its derivative with respect to
each, so `backward()` can walk the graph in reverse and apply the chain rule.

The model is one decoder-only transformer layer: token and position
embeddings, RMSNorm, causal four-head attention with a key/value cache, a ReLU
MLP and a language-model head, 4,064 parameters in all. It learns to spell 24
short words one character at a time with Adam, then samples new ones. Every
random number comes from a small LCG in the file, so CPython and a compiled
build start from the same weights and draw the same samples.

Unlike [the NumPy transformer](../transformer/README.md), this exercises the
object side of the compiler rather than array kernels. Each training step
builds a graph of tens of thousands of `Value` instances through operator
overloads (`__add__`, `__radd__`, `__mul__`, `__pow__`, `__truediv__`, ...),
sorts it with an explicit stack and drops it, so a step is mostly object
allocation, attribute access and the collector reclaiming the last graph.

## Run it

```bash
python3.12 examples/autograd_gpt/autograd_gpt.py        # CPython, 200 steps
```

```bash
./target/release/pyib --jit examples/autograd_gpt/autograd_gpt.py
```

```bash
./target/release/pyib examples/autograd_gpt/autograd_gpt.py /tmp/autograd_gpt
```

```bash
/tmp/autograd_gpt 200
```

The optional argument is the number of training steps. The differential check
runs a shorter training under CPython, the JIT and an executable, each from
both frontends, and requires identical output:

```bash
python3.12 tests/autograd_gpt_compare.py
```

## What it produced

The default 200 steps, from CPython and from both compiled builds, byte for
byte:

```
vocab 26 params 4064
step 0 delta 3.202768
step 20 ember 1.949793
...
step 199 jasper 1.194508
mean loss 1.001875
mean loss repr 1.0018751007858315
samples rable memma celve vemma iliver amber bemma sable ledar sable dasil ember
known words 4 of 12
```

Equality, not closeness, is the expected result here: the model is float64
arithmetic and `math` calls done in the same order in every runtime.

| Run | Time | Peak RSS |
| --- | ---: | ---: |
| CPython 3.12 | 29.3 s | 38 MB |
| Executable, bytecode frontend | 15.1 s | 112 MB |
| Executable, source frontend | 14.7 s | 112 MB |

About twice CPython's speed. In a `perf` profile of the executable, `backward`
is about a third of the time, `pyib_list_new_reserved` a quarter and
`pyib_list_release` a seventh: each `Value` holds two small tuples, and a
tuple is a list row. Inside `pyib_list_new_reserved` nearly all the samples
land on popping the pool allocator's free lists, which is what a cache miss on
a recycled block looks like. Prefetching the next free block did not change
the time measurably, so that is a lead rather than a diagnosis.

## What it took

Two compiler fixes, both covered by tests of their own:

- **Tuple defaults.** `def __init__(self, data, children=(), local_grads=())`
  failed to compile from bytecode ("constant type is not supported") and the
  source frontend left the parameters unfilled. Constant tuple defaults now
  bind in both, and a plain function returns the very tuple its `def` stored,
  as in CPython. `tests/cases/tuple_defaults.py`.
- **Collection in a function with an `enumerate` loop.** The source frontend
  compiles `{ch: i for i, ch in enumerate(chars)}` inline as an index loop,
  and any index loop in a function removed every collector safepoint in it.
  `main`'s training loop never collected, and the source-frontend executable
  peaked at 6.4 GB. Only loops that contain or sit inside an index loop give
  up their safepoint now. `objects_after_enumerate_in_fn` in
  `tests/memory_growth.py`.

`tests/cases/autograd_scalar.py` is the same autograd at test-suite size: a
two-layer MLP trained on XOR.
