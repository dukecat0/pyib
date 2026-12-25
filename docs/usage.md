# Using pyib

pyib compiles a Python script to native code: run it now (JIT) or build a
standalone executable. No Python is needed to run the executable.

## 1. Build

Needs Rust, LLVM 22 with its clang, and Python 3.12–3.15 (used only while
compiling).

```bash
cargo build --release
```

The compiler is `./target/release/pyib`.

## 2. Run a script

Run directly (JIT):

```bash
./target/release/pyib --jit hello.py arg1 arg2
```

Run or build with the OS sandbox (Linux: `seccomp-bpf` + Landlock; macOS: Seatbelt):

```bash
./target/release/pyib --safe --jit hello.py arg1 arg2
./target/release/pyib-safe --jit hello.py arg1 arg2
./target/release/pyib --safe --no-exec --allow-read ./in --allow-write ./out hello.py hello
./hello arg1 arg2
```

Build an executable:

```bash
./target/release/pyib hello.py hello
./hello arg1 arg2
```

Leave out the output name and the executable lands next to the script,
named after it (`hello.py` → `hello`).

## 3. Options

Set these when compiling, e.g. `PYIB_STRICT=1 ./target/release/pyib app.py app`.

| Variable | Effect |
| --- | --- |
| `PYIB_SAFE=1` | Same as `--safe`: install an OS no-network sandbox before user code runs (Linux `seccomp-bpf` returning `EPERM` on socket/network syscalls and `io_uring_setup`, or macOS Seatbelt `(deny network*)`; baked into AOT binaries) |
| `PYIB_SAFE_NO_EXEC=1` | Same as `--no-exec`: also block process exec/fork (Linux: `execve`, `execveat`, `fork`, `vfork`, `clone`, `clone3`; macOS: `process-exec*`, `process-fork`; implies `--safe`) |
| `PYIB_ALLOW_READ=/a:/b` | Same as repeatable `--allow-read PATH`: enable a filesystem allowlist permitting reads only beneath listed paths (Linux Landlock / macOS Seatbelt; implies `--safe`) |
| `PYIB_ALLOW_WRITE=/c:/d` | Same as repeatable `--allow-write PATH`: permit writes (excluding socket creation / exec) only beneath listed paths (Linux Landlock / macOS Seatbelt; implies `--safe`) |
| `PYIB_STRICT=1` | Fail the build on any unsupported function, instead of compiling it to an error stub |
| `PYIB_FRONTEND=source` | Parse Python source in Rust; falls back to bytecode when needed. `source-only` fails instead of falling back |
| `PYIB_PYTHON=/path/to/python3.12` | Which Python (3.12–3.15) pyib uses to extract bytecode and locate pure-Python stdlib/site-packages source |
| `PYIB_PACKAGE_PATH=/dir1:/dir2` | Extra build-time source search directories (takes precedence over pure-Python stdlib fallback and `site-packages`) |
| `PYIB_STDLIB_PATH=/path/to/Lib` | Override the pure-Python stdlib source directory (keeps `source-only` builds offline with no host Python lookup) |
| `PYIB_OFFLINE=1` / `PYIB_STDLIB_PACK=1` | Prefer the cached pinned CPython 3.12.3 stdlib pack installed by `make stdlib-pack` without invoking host Python |
| `PYIB_CACHE_DIR=/path` | Override the on-disk stdlib `CodeUnit` cache directory (default: `$XDG_CACHE_HOME/pyib/stdlib_v1`) |
| `PYIB_NO_CACHE=1` | Disable the on-disk stdlib `CodeUnit` cache |
| `PYIB_NO_TREE_SHAKE=1` | Disable pre-LLVM reachability pruning of unreachable functions and generators |
| `PYIB_FAST_MATH=1` | Faster `np.exp` (macOS). Results may differ from NumPy in the last digit |
| `PYIB_PGO=1` | Executable mode: run the program once to collect a profile, then rebuild with it. Only use with programs that are safe to run |
| `PYIB_TIMINGS=1` | Print compile-phase timings to stderr |

## 4. NumPy

`import numpy as np` compiles to pyib's own arrays. NumPy does not need to be
installed, to compile or to run. Supported: array creation, arithmetic and broadcasting,
`matmul`, reductions, the common ufuncs, `concatenate`/`stack`, `np.load`, and
slicing views on any axes (`a[1:3]`, `w[:, 2:4]`, `x[i, ::2]`; positive steps).

Load data saved by real NumPy:

```python
# under CPython, once
np.save("weights.npy", weights)

# in the pyib program
weights = np.load("weights.npy")
```

`np.load` reads `.npy` files with dtype float64, float32, float16, int64, int8
or bool.
`.npz` archives are not supported.

Hugging Face style weights load with the usual API:

```python
from safetensors.numpy import load_file
weights = load_file("model.safetensors")       # dict: name -> array
wte = weights["wte"]
print(wte.shape, (wte @ wte.T).sum())          # operators, .T, methods work
mask = np.array(wte) > 0                       # comparisons: wrap in np.array(...)
```

float32 tensors load as float32. bfloat16 is not supported yet.

Full list and limits: [python-support.md](python-support.md) and
[DESIGN.md#numpy](../DESIGN.md#numpy).

## 5. Try the transformer example

```bash
python3.12 examples/transformer/make_weights.py --npy /tmp/weights_npy
./target/release/pyib --jit examples/transformer/tiny_gpt.py /tmp/weights_npy
```

More in [examples/transformer](../examples/transformer/README.md).

## 6. Benchmark

```bash
make compare                                      # pyib vs CPython (and Codon, if installed); needs hyperfine
python3.12 benchmarks/transformer/bench.py        # transformer vs NumPy
python3.12 benchmarks/numpy/bench.py              # NumPy kernels
```

The two NumPy comparisons need NumPy installed in `python3.12`. Details:
[benchmarks/README.md](../benchmarks/README.md).

## 7. Troubleshooting

**`... is not supported` or `... is not lowered to IR yet`.** pyib compiles a
subset of Python. By default an unsupported function still compiles and stops
with that message only if called; `PYIB_STRICT=1` reports it at compile time
instead. See [python-support.md](python-support.md).

**macOS build fails with `Undefined symbols: _mp_set_double`.** Build with:

```bash
CFLAGS=-D__GCC_IEC_559=1 cargo build --release
```

**`pyib needs CPython 3.12–3.15` or `python3 failed to extract bytecode`.**
Your `python3` is too old. Point pyib at a newer one:
`PYIB_PYTHON=$(which python3.12)`.

**Windows.** Build and run inside WSL; see the [README](../README.md).
