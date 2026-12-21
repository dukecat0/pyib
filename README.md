# pyib

Compile Python scripts into standalone native binaries or run them via LLVM JIT.

`pyib` lowers a subset of Python to LLVM IR using a Rust source frontend (with a CPython bytecode fallback) and links against a small native C runtime — no Python interpreter is needed at runtime.

## Quick Start

### Requirements

- Rust (`cargo`)
- LLVM 22 and matching Clang (`LLVM_SYS_221_PREFIX=$(brew --prefix llvm@22)` on Homebrew macOS)
- CPython 3.12–3.15 (only for the bytecode frontend and differential tests)
- Linux, macOS, or WSL (native Windows is not supported)

### Build

```bash
cargo build --release
```

On Windows, build inside WSL:

```bash
wsl -e bash -lc "cd /mnt/c/path/to/pyib && cargo build --release"
```

### Run

Compile to a native executable:

```bash
./target/release/pyib script.py app
./app
```

Omit the output path to place the binary next to the script.

Run directly with LLVM ORC LLJIT (no executable or Clang link step):

```bash
./target/release/pyib --jit script.py arg1 arg2
```

Interactive prompt (no arguments):

```bash
./target/release/pyib
```

### Example

```python
# hello.py
def fib(n):
    return n if n < 2 else fib(n - 1) + fib(n - 2)

print(fib(10))
```

```bash
./target/release/pyib hello.py hello && ./hello
# 55

./target/release/pyib --jit hello.py
# 55
```

For a larger workload, see the LC-3 simulator in [examples/lc3](examples/lc3/README.md):

```bash
./target/release/pyib --jit examples/lc3/main.py
```

## Frontends & Common Options

Select the frontend with `PYIB_FRONTEND`:

| Value | Behavior |
| --- | --- |
| *(unset)* | Auto: Rust source (silent fallback) for `--jit`, bytecode for AOT |
| `source-only` | Rust source parser only; fail instead of falling back |
| `source` | Try Rust source, print diagnostic on fallback to bytecode |
| `bytecode` | Force CPython `dis` extraction |

Other useful flags:

- `PYIB_PYTHON=/path/to/python3.14` — pin the Python interpreter for bytecode extraction
- `PYIB_STRICT=1` — reject unsupported function bodies at compile time instead of stubbing
- `PYIB_STDLIB_PATH=/path/to/Lib` — override pure-Python stdlib fallback path
- `PYIB_JIT_BITCODE=1` — optimize runtime bitcode together with the program in JIT mode
- `PYIB_SORT_SIMD=off|avx2|auto` — control x86-64 Highway SIMD sorting

See [docs/usage.md](docs/usage.md) for the full option list and troubleshooting.

## What's Supported

- **Core language**: ints (with automatic BigInt promotion), floats, bools, strings, lists, tuples, dicts, sets, ranges, slices, comprehensions, exceptions, closures, and generators.
- **OOP**: classes, inheritance, properties, decorators, `@dataclass`, `typing.NamedTuple`, and `typing.overload`.
- **Imports & stdlib**: local modules/packages, selected native stdlib APIs, pure-Python stdlib fallback (including optional `ImportError` accelerator folding), NumPy subset, and Tcl/Tk.
- **Standalone guarantee**: unsupported constructs fail compilation or emit named refusal stubs — never executed via CPython at runtime.

See [docs/python-support.md](docs/python-support.md) for exact limits.

## Tests & Benchmarks

```bash
# Full differential test suite vs CPython
make test

# CPython 3.12–3.15 compatibility check
make python-compat PYTHON=python3.14

# JIT benchmark
make bench-jit

# Optional CPython 3.12.3 compatibility gate
make cpython-gate
```

## Repository Layout

- `src/` — Rust frontends, IR, optimizer, LLVM backend, and embedded Python bridge
- `runtime/` — C runtime, BigInt backend, and x86-64 SIMD sort kernels
- `tests/` — differential test cases (`tests/cases/`), fuzzers, and compatibility audits
- `benchmarks/` — AOT, JIT, memory, and runtime benchmarks
- `examples/` — runnable example programs
- `docs/` — guides and support matrices

## Documentation

- [Usage guide](docs/usage.md) — build, CLI options, and common errors
- [Python support](docs/python-support.md) — language/package coverage and limits
- [Design & roadmap](DESIGN.md) — architecture and contributor notes
- [Docs index](docs/README.md) · [Tests](tests/README.md) · [Benchmarks](benchmarks/README.md) · [Examples](examples/README.md)
