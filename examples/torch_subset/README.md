# minitorch: a PyTorch subset in Python, compiled by pyib

`minitorch` is a small slice of the PyTorch API written in plain Python over
NumPy. CPython runs it as ordinary Python, and pyib compiles the same source
to native code. A program written against it reads like PyTorch code:

```python
import minitorch as torch
from minitorch import nn
import minitorch.functional as F

class Block(nn.Module):
    def __init__(self, width):
        super().__init__()
        self.ln = nn.LayerNorm(width)
        self.mlp = nn.Sequential(nn.Linear(width, 4 * width), nn.GELU(), nn.Linear(4 * width, width))

    def forward(self, x):
        return x + self.mlp(self.ln(x))
```

Real PyTorch can't be compiled: its operators are C++ behind a Python front
end. This package goes the other way. The API surface is Python, every
operation is one NumPy call, and pyib turns the whole package and the program
using it into one native binary with no interpreter.

## Run it

```bash
python3.12 examples/torch_subset/mlp.py                 # CPython + NumPy
./target/release/pyib --jit examples/torch_subset/mlp.py
./target/release/pyib examples/torch_subset/tiny_gpt.py /tmp/tiny_gpt && /tmp/tiny_gpt
python3.12 tests/torch_subset_compare.py                # CPython vs JIT vs executable
```

Run from the repository root or from this directory. The programs import
`minitorch` and `weights` from beside themselves.

- `mlp.py`: a classifier. It uses `nn.Sequential`, `Linear`, `ReLU`, `GELU`,
  `LayerNorm`, softmax, cross-entropy, `max(dim=...)`, and a `state_dict()` /
  `load_state_dict()` round trip.
- `tiny_gpt.py`: a two-layer GPT. Multi-head attention goes through
  `view`/`transpose`, the causal mask is a registered buffer applied with
  `masked_fill(mask == 0, -inf)`, blocks live in a `ModuleList`, and greedy
  decoding uses `argmax` and `cat`.

Weights come from `weights.py`: a 31-bit LCG loaded with `copy_` under
`no_grad()`. It depends on no framework's random generator, so the same
numbers reach every run. Swap the imports in the three files for `torch`, and
the same programs should run on PyTorch itself. That hasn't been checked: this
environment can't download PyTorch.

## What it produced

```
mlp.py jit: match, worst difference 0.0
mlp.py aot: match, worst difference 1.0e-06
tiny_gpt.py jit: match, worst difference 0.0
tiny_gpt.py aot: match, worst difference 1.0e-06
PASS
```

The JIT output is identical to CPython's. In the executables, one printed
float32 digit in the sixth decimal place moves: `clang -O2` contracts a
multiply-add differently. The harness tolerance is 1e-5.

Timings, best of five, whole process:

| Program | Compile to executable | Executable | CPython + NumPy |
| --- | ---: | ---: | ---: |
| `mlp.py` | 31.5 s | 4.8 ms | 157 ms |
| `tiny_gpt.py` | 36.9 s | 70 ms | 196 ms |

Most of CPython's time is interpreter and NumPy startup. Compilation is slow
for the reason described under "Compile time" below.

## What is covered

- **Tensor**: arithmetic (reflected forms too), `@`, comparisons and `==`
  returning bool tensors, indexing with ints, slices, tuples and `None`,
  `__setitem__`.
- **Shape**: `view`/`reshape` (with `-1` and tuple forms), `flatten`,
  `unsqueeze`/`squeeze`, `transpose`, `permute`, `expand`, `split`/`chunk`,
  `.T`.
- **Reductions and elementwise**: `sum`/`mean`/`var`/`std`/`max`/`min`
  (with `dim`/`keepdim`, and `(values, indices)` for `max`/`min`),
  `argmax`/`argmin`, `softmax`/`log_softmax`, `exp`/`log`/`sqrt`/`tanh`/
  `sigmoid`/`relu`/`clamp`, `masked_fill`.
- **Conversions**: `item`, `tolist`, `numpy`, `to(dtype)`,
  `float`/`double`/`long`, `clone`, `detach`, `copy_`, `fill_`.
- **Creation**: `tensor`, `zeros`, `ones`, `full`, `*_like`, `arange`,
  `linspace`, `eye`, `tril`/`triu`, `cat`, `stack`, `where`, `narrow`,
  `manual_seed`/`rand`/`randn`/`randint`. The random functions use the LCG,
  not torch's generator.
- **nn**: `Module` (parameter, buffer and submodule registry through
  `__setattr__`/`__getattr__`, `named_parameters`, `named_modules`,
  `state_dict`, `load_state_dict`, `train`/`eval`, a torch-style `repr`),
  `Parameter`, `Linear`, `ReLU`, `GELU` (exact and tanh), `SiLU`, `Tanh`,
  `Sigmoid`, `Softmax`, `Dropout`, `Flatten`, `Identity`, `Embedding`,
  `LayerNorm`, `Sequential`, `ModuleList`.
- **functional**: `relu`, `gelu`, `silu`, `softmax`, `log_softmax`,
  `linear`, `layer_norm`, `embedding`, `dropout`, `one_hot`,
  `cross_entropy`, `mse_loss`, `scaled_dot_product_attention`.
- **dtypes**: `float32` (the default, as in torch), `float64`, `int64`,
  `bool`.

There is no autograd. `requires_grad` is stored and `no_grad()` sets a flag,
which covers inference: load weights, call `eval()`, run the model. GELU's
exact form uses an erf approximation with error under 1.5e-7, because NumPy
has no `erf`.

## What writing it changed in the compiler

The package was written as ordinary Python first. Every place pyib refused it
or got it wrong was fixed in the compiler rather than worked around, except
the ones listed under the next heading:

- Operators on user classes: `@`, unary `-`/`~`, `abs`, orderings and `==`
  that return a tensor instead of a bool, bitwise operators, and `with` on
  user context managers.
- `__getitem__` receiving slice objects and tuples (`t[:, 0]`), and an
  ndarray indexed by a key held in a variable.
- A wrapper reusing ndarray names (`shape`, `sum`, `mean`, `max`, `T`). Inside
  the class, `self.data` is untyped, so `self.data.sum(axis=1)` asks the
  run-time tag whether it has an array or an instance.
- `nn.ReLU()(x)`: calling an instance built from another module's class.
- Call-site size. `self.fc(x)` through a `__getattr__` registry dispatches
  over everything callable. The dispatch was emitted once per class arm, which
  made a three-line `forward` 570,000 lines of LLVM IR and the MLP's JIT
  compile take 58 s. It is now emitted once per call *shape*, as a shared
  internal function every site with that shape calls, and the raise paths of
  fallible runtime calls are shared the same way. The MLP's JIT run takes
  4.6 s.

## Where the package is shaped by the compiler

Each item is a gap that remains, and how the code avoids it:

- **Keyword-only parameters** (`def zeros(*size, dtype=None)`) are not
  lowered by the source frontend, so the bytecode frontend compiles the
  package and needs `PYIB_PYTHON` or a `python3.12` on the path. Internal
  callers use `rand_shape(shape)` rather than `rand(*shape)`, because a star
  call into such a function is refused.
- **NumPy breadth**: `np.expand_dims`, `np.squeeze`, `np.broadcast_to`,
  `np.allclose` and `np.array2string` don't exist in pyib, so they are written
  with `reshape`, `+ zeros` and `abs`/`all`.
- **`slice()` and `id()`** builtins are missing: `narrow` uses `swapaxes` and
  a basic slice, and `Tensor` is unhashable (it defines `__eq__`, as torch's
  does, without torch's `__hash__`).
- **Explicit base calls** like `Tensor.__repr__(self)` are refused; use
  `super()`.
- **Modules as values**: a module can't be passed to a function, so
  `weights.py` imports `minitorch` itself.
- **Submodules are stored twice.** `Module.__setattr__` registers a
  parameter or submodule and also stores it as an ordinary attribute.
  PyTorch keeps them only in the registry and finds them with `__getattr__`;
  the double store reads the same and saves a `__getattr__` round trip.

## Compile time

Building an executable takes 15–16 seconds. Almost all of it is LLVM
optimising and clang compiling the module: about 130,000 lines of IR from the
program and 90,000 from the runtime functions it uses. A program printing one
line builds in under a second, so the cost scales with the code.

Most of the program's IR is now ordinary code. Call dispatch the compiler
can't settle is emitted once per call shape (see
[DESIGN.md](../../DESIGN.md#call-dispatch-per-call-shape)), so a `forward`
full of `self.fc(x)` calls is a few calls into shared helpers.
