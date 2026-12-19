# pyib

Python script, but in binary

`pyib` translates a subset of Python into LLVM IR, then builds a native executable or JIT-compiles and runs it in memory.

## What It Does

- Prompts for a Python script path when no CLI argument is provided.
- JIT first parses source in Rust for its supported subset, silently falling
  back to Python's `dis` module where needed. Executable mode defaults to
  bytecode. Set `PYIB_FRONTEND=bytecode` to force bytecode,
  `PYIB_FRONTEND=source` to try source with a diagnostic on fallback,
  or `source-only` to fail instead of falling back. Both
  frontends produce the same IR, and everything downstream is shared. See
  [DESIGN.md](DESIGN.md#frontends).
- Lowers supported bytecode ops into LLVM IR via the Inkwell API.
- Produces native code without a runtime Python dependency. Unsupported
  constructs fail compilation or produce named refusal stubs; they do not
  fall back to executing the script with Python.
- Reports unsupported module-level constructs by name. Unsupported function
  bodies can become terminating runtime stubs; `PYIB_STRICT=1` rejects them
  during compilation.
- Optimizes the module once at `O2`, then invokes clang to generate code and
  link an executable.
- With `--jit`, hands the verified LLVM module directly to ORC LLJIT to execute
  native code in memory. Runtime bitcode is loaded from embedded bytes. See
  [DESIGN.md](DESIGN.md#current-compilerbackend-boundary) for module ownership.

## Documentation

- [Usage guide](docs/usage.md): build, run, options and common errors, on one page.
- [Documentation index](docs/README.md): canonical references and maintenance boundaries.
- [Design and roadmap](DESIGN.md): architecture, runtime ownership and contributor procedures.
- [Python support](docs/python-support.md): language/package behavior and exact limits.
- [Tests](tests/README.md), [benchmarks](benchmarks/README.md), and [examples](examples/README.md): commands and directory guides.

## Repository layout

- `src/`: Rust frontends, IR, compiler and backends; embedded Python extraction helpers.
- `runtime/`: native C runtime, generated tables and isolated x86 SIMD sort kernels.
- `tests/cases/`: native input programs and complete import/package fixtures.
- `tests/`: test runners, fuzzers, integration audits and feature-specific support.
- `benchmarks/`: performance runners, paired C drivers and shared reporting helpers.
- `docs/`: detailed support notes, benchmark records and the illustrated overview.
- `examples/`: runnable workloads and their own guides.

## Supported Features

- Native numeric values, strings, containers, ranges and structural equality.
- Exact arbitrary-size integer literals and integer `+`, `-`, `*`, `//`, `%`
  and `divmod()` with automatic heap promotion, decimal output and GC-traced storage.
  Other BigInt operations remain staged; see the [integer limits](docs/python-support.md#staged-arbitrary-precision-integers).
- Branches, loops, comprehensions, functions, closures and iteration-driven generators.
- Classes, inheritance, properties, decorators, dataclasses and named tuples within the supported subset.
- Exceptions, local/pure-Python package imports, selected native standard-library
  APIs with default-on pure-Python stdlib fallback (including static folding of
  optional `ImportError` C-accelerator guards and `PYIB_STDLIB_PATH` override in
  both frontends), native NumPy and Tcl/Tk.
- Opt-in source compatibility for rebuilt C extensions through
  [`pyib_capi.call`](DESIGN.md#c-api-compatibility); the full upstream NumPy
  core and prebuilt CPython wheels remain unsupported. Rebuilt LAPACK real/complex QR and least-squares calls
  work through the opt-in [NumPy source API](docs/numpy-capi-build.md).
  Selected NumPy allocator and context-aware handler paths also compile and run.
- Standalone output: unsupported features are refused or explicitly stubbed, never executed by a CPython fallback.

See [Python support and exact limits](docs/python-support.md),
[NumPy](DESIGN.md#numpy), and [Tkinter](DESIGN.md#tkinter).
Full Rich compatibility remains unfinished; primitive terminal support is not
proof that the package compiles.

## LC-3 example

[examples/lc3](examples/lc3/README.md) contains an LC-3 simulator with a native
VM and object-file runner, supervisor/interrupt support, an assembler,
disassembler, debugger, terminal adapter, a small guest OS and regression checks.
The VM and batch runner also compile in source-only mode.
Run `python3.15 examples/lc3/main.py` or, after building,
`./target/release/pyib --jit examples/lc3/main.py`.

## Build

```bash
cargo build --release
```

### Windows: build under WSL

**pyib does not build natively on Windows.** It is not ambiguous and it is not
a matter of having the right tools installed: `llvm-sys`, which `inkwell` links
LLVM through, does not configure against an MSVC toolchain here, and the MSVC
target additionally needs `link.exe` from the Visual C++ build tools before
even the proc-macro crates compile. Nothing in the tree works around either.

The supported way to build and run pyib on a Windows machine is WSL, where it
is an ordinary Linux build:

```bash
wsl -e bash -lc "cd /mnt/c/path/to/pyib && cargo build --release"
```

Two things to know about that arrangement, both of which have cost time:

* The Python the test harnesses shell out to is **WSL's** `python3.15`, not the
  Windows one. `tests/run_compare.py` compares against the interpreter it runs
  under, so running it from Windows would compare pyib's output against a
  different CPython than the one the binaries were built beside.
* The repository lives on `/mnt/c`, which is a filesystem WSL reaches over
  9P. Builds and test runs are slower than the same tree inside the WSL
  filesystem; if that matters more than sharing the checkout with Windows
  tools, clone it under `~` instead.

macOS and Linux need none of this.

`PYIB_SANITIZE=1` builds the C runtime with AddressSanitizer and
UndefinedBehaviorSanitizer, and every program that build compiles links the
instrumented copy — so an out-of-bounds table index or a use-after-free inside
`runtime/` aborts the program that provoked it, with a stack:

```bash
PYIB_SANITIZE=1 ASAN_OPTIONS=detect_leaks=0 python3.15 tests/run_compare.py
```

The harness builds the compiler itself, so that one command is the whole
procedure. What it covers is the runtime's own memory accesses; code pyib
emits is not instrumented, since it is generated LLVM IR rather than compiled
C. A sanitized build links the runtime as an archive rather than as bitcode
(instrumented bitcode linked into the generated module loses ASan's module
constructor — `build.rs` has the account), so it is slower by design and is not
what any benchmark should be timed under. Leak detection is off in CI for a
reason recorded in `.github/workflows/ci.yml`.

## Run

Prompt mode:

```bash
cargo run --release
```

Argument mode:

```bash
cargo run --release -- path/to/script.py path/to/output_executable
```

If output path is omitted, the executable is placed next to the script (with `.exe` on Windows).

JIT mode:

```bash
cargo run --release -- --jit path/to/script.py arg1 arg2
# Or, after building:
./target/release/pyib --jit path/to/script.py arg1 arg2
```

JIT mode compiles the whole script before running it, using the same supported
features and frontends as executable mode. Its automatic source frontend avoids
starting a Python helper for supported scripts. The bytecode helper skips site
initialization and uses only Python's standard library. JIT requires no Clang invocation and
writes no executable or `.ll` file. `sys.argv` contains the script path followed
by its arguments; script output and exit status pass through to the caller.
JIT links the embedded native runtime archive by default to reduce launch time.
`PYIB_JIT_BITCODE=1` instead optimizes runtime bitcode with the program, trading
longer compilation for cross-module inlining on long runs. `PYIB_NO_BITCODE=1`
overrides that choice, and builds without bitcode use the archive in either
case. `PYIB_EMIT_IR=1` prints its report to stderr in JIT mode.
JIT is unavailable in `PYIB_SANITIZE=1` builds; use executable mode for sanitizer
checks. `PYIB_CLANG_OPT` and `PYIB_PGO` apply only to executable mode, while
`PYIB_MODULE_OPT` and `PYIB_NO_OPT` also apply to JIT compilation.

Run the JIT regression checks after building with
`python3.15 tests/run_jit.py` (also included in `tests/run_compare.py`).

An optional compact IR backend exports lowered-body snapshots and analyzes
their instruction mix in packed Rust, without rebuilding native Rust IR.
Build it with `cargo build --release --features compact-ir`, then use
`pyib --ir-snapshot script.py output.pysnap` and
`pyib --ir-analyze output.pysnap`. Ordinary compilation and JIT execution do
not use it.

Fetch the pinned CPython 3.12.3 upstream test corpus with `make cpython-fetch`,
run the offline 4-configuration ratcheting baseline gate (`bytecode` /
`source-only` × `AOT` / `JIT`) with `make cpython-gate` (or ratchet new native
passes with `python3.12 tests/checks/cpython_compat.py gate --update-baseline`),
and run the full compatibility audit and framework readiness report with
`make cpython-audit`. See [the compatibility audit](DESIGN.md#compatibility-audit)
for the measured scope, results and remaining work.

Benchmark JIT against CPython and executable mode with `make bench-jit`.
`benchmarks/bench_jit.py` reports launch-inclusive wall time and program execution
separately, checks output, and saves repeated samples as JSON. For example:

```bash
python3.15 benchmarks/bench_jit.py --runs 7 --modes cpython,aot,jit,jit-bitcode
# Compare with Codon, including recursion, sorting, GC and fresh string keys:
python3.15 benchmarks/bench_jit.py --all-benchmarks --runs 7 --modes jit,jit-o2,jit-bitcode,jit-bitcode-o2,aot,codon
# Interleave a preserved baseline binary with the current JIT:
python3.15 benchmarks/bench_jit.py --compare-pyib /path/to/previous/pyib --modes jit,jit-bitcode
```

## Requirements

- Rust toolchain (`cargo`)
- CPython 3.12–3.15 for the bytecode frontend, including native compatibility
  checks on released 3.15.0. The Rust source frontend's supported subset requires
  no interpreter.
  Set `PYIB_PYTHON=/path/to/python3.14` to choose an interpreter explicitly.
  Otherwise pyib tries `python3`, `python`, `py`, then versioned executables
  from 3.15 down to 3.12. Unsupported versions are skipped during discovery;
  an explicit `PYIB_PYTHON` is never replaced with another interpreter.
- LLVM 22 and a matching Clang. `llvm-sys` finds LLVM through `llvm-config` on
  PATH, or through `LLVM_SYS_221_PREFIX` when the machine has more than one --
  Homebrew's `llvm@22` is keg-only, so `LLVM_SYS_221_PREFIX=$(brew --prefix
  llvm@22)` is the reliable spelling there. The build also wants a `clang` on
  that same LLVM, which it finds by itself (`clang-22`, or the one beside
  `llvm-config`); without one it warns, drops the runtime bitcode, and links the
  runtime as an archive instead.
- Linux, macOS, or WSL. Not native Windows — see *Build* above.
- x86-64 builds also need C++17 standard-library headers for the vendored
  Highway numeric-sort kernels. They add no C++ standard-library dependency
  to generated executables. Non-x86 builds retain the stable C sorter.

### Numeric sorting

On x86-64, large disordered homogeneous numeric lists can use CPU-dispatched
VQSort (AVX2 or AVX-512). Small/ordered inputs and lists containing NaNs,
negative zero or mixed numeric tags retain the stable sorter; keyed, string
and object sorting are unchanged. Dispatch checks CPU features and OS vector
state support, not merely the compiler's build machine.

`PYIB_SORT_SIMD=off` disables the specialization; `PYIB_SORT_SIMD=avx2` caps it
at AVX2 without forcing unsupported instructions. Default is `auto`; unknown
values disable it. The setting is read once per process. See
[sorting tests](tests/README.md#numeric-sort-dispatch) and
[sorting evaluation](benchmarks/sort/README.md).

Bytecode is normalized to pyib's internal instruction dialect before analysis
and lowering. This supports the existing Python subset on newer interpreters;
new language features such as template strings and lazy imports remain outside
that subset. Native stdlib implementations and diagnostics still follow the
project's CPython 3.15 baseline, so an older interpreter's stdlib may print
or word an error differently from the compiled program.

Check native executable and JIT parity with a specific interpreter:

```bash
make python-compat PYTHON=python3.14
make python-compat PYTHON=python3.15
```

`tests/run_compare.py` uses its running interpreter (or `PYIB_PYTHON`) for both
bytecode extraction and the reference output. CI runs the complete corpus on
CPython 3.15, and the native compatibility cases (`tests/bytecode_versions.py`)
on 3.12, 3.13, 3.14 and 3.15. The upstream compatibility audit keeps its pinned
CPython 3.12.3 test corpus.


## Example Script

```python
a = 40
b = 2
print(a + b)
```

This compiles to an executable that prints `42`.
