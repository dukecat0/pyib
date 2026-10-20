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
- Invokes `clang -O2` to emit an executable.
- With `--jit`, hands the verified LLVM module directly to ORC LLJIT to execute
  native code in memory. Runtime bitcode is loaded from embedded bytes. See
  [DESIGN.md](DESIGN.md#current-compilerbackend-boundary) for module ownership.

## Documentation

[DESIGN.md](DESIGN.md) is the single reference for architecture, ownership,
library APIs, contributor procedures, verification, the open roadmap and dated
performance measurements.

## Supported Features

NumPy's native subset and the shared ufunc implementation are described in
[the NumPy reference](DESIGN.md#numpy).
Large `float64` matrix products can use standalone OpenBLAS kernels in AOT and
JIT modes, with automatic scalar fallback. No Python runtime is needed by the
generated executable. See [NUMPY_BENCHMARK.md](NUMPY_BENCHMARK.md) for measurements
and [backend setup](DESIGN.md#numpy).

- **Values**: integers, floats (CPython-matching repr), strings, lists, dicts,
  sets, tuples, ranges, `None`, booleans; structural equality for containers,
  and `repr()`/`str()` with recursion markers for cyclic lists, tuples and dicts.
- **Strings**: f-strings, `str()`, concatenation, comparison, common methods
  (`lower`, `upper`, `strip`, `split`, `join`, `replace`, ...), Unicode case
  mapping (including `casefold`), `isidentifier`, `expandtabs`, and exact
  `removeprefix`/`removesuffix`. `find`/`rfind`, `index`/`rindex` and `count`
  accept optional start/end bounds measured in Unicode code points.
  `split`/`rsplit` accept `sep` and `maxsplit` (including keywords), recognize
  Unicode whitespace, and preserve the unsplit remainder. `replace` accepts a
  count and supports empty-pattern insertion between characters.
- **Control flow**: `if`/`elif`/`else`, `while`, `for` over lists/dicts/sets/
  strings, comprehensions, unpacking (`a, *rest, b = seq`). Direct dict loops
  detect size changes; iterable builtins consume insertion-ordered dict keys.
- **Functions**: nested defs, closures with `nonlocal`, functions as values,
  positional-only and keyword-only parameters, native runtime defaults,
  keyword calls through function values, decorators. Default-scope limitations
  are listed in [RICH_SUPPORT.md](RICH_SUPPORT.md).
  Proven `typing.overload` groups compile their final implementation natively,
  retaining stub-default evaluation and a shared dummy that raises `NotImplementedError`.
- **Generators**: `yield` and `yield from`, driven by iteration only.
- **Classes**: `__init__`, attributes, methods with `self`, single/multiple
  inheritance, `@property` with direct same-class setters and deleters,
  `super()`, `@staticmethod`/`@classmethod`.
  Classes with lowered method defaults capture straight-line class data and
  defaults in source order, including reads of earlier class-local values.
  Custom method decorators can return native functions or closures, with
  retained captures, inheritance, `super()`, and outer static/class binding.
  Statically described mutable dataclasses generate native constructors,
  inherited fields and per-instance default factories, display methods, and field equality;
  supported forms and remaining gaps are
  listed in [RICH_SUPPORT.md](RICH_SUPPORT.md).
  String marker subclasses with a single base and no custom members retain
  native string behavior and class identity.
  Native `tuple` type values support aliases, `isinstance`, callable factories,
  exact-tuple constructor identity, and shared empty constructor/literal results.
  Module-level class decorators receive native class values and bind their
  returned values at runtime. Dynamic bases and runtime class mutation remain unfinished.
  Plain `typing.NamedTuple` declarations use immutable native tuple storage,
  with named fields, constructor defaults, tuple equality/hashing, and class identity.
  Ordinary methods, generator methods, static/class methods, and read-only
  properties use native dispatch. `__repr__` and `__bool__` overrides also run
  natively, including nested rendering and `any`/`all`. Other special methods, class decorators,
  runtime metadata APIs, and named-tuple subclasses remain unfinished.
  Single-inheritance `threading.local` subclasses use per-thread native storage
  and retain constructor arguments. Native thread creation and locks remain
  unfinished; see [Rich status](RICH_SUPPORT.md).
- **Built-in type values**: `str`, `int`, `float`, and `bool` can be stored,
  passed, used as keys or callbacks, and called with zero or one positional
  argument using native conversions. `isinstance` supports these types, user
  and exception classes, and nested tuples. Broader type-object support remains
  incomplete; see [RICH_SUPPORT.md](RICH_SUPPORT.md).
- **Exceptions**: full `try`/`except`/`else`/`finally`, typed and bare clauses,
  user subclasses of `Exception`, `raise X from Y`, `assert`, and bare re-raise
  with nested handler state restored on exit.
- **Imports**: local and installed pure-Python modules and packages compiled
  into one binary, with aliases, transitive imports, and namespace packages.
  `PYIB_PACKAGE_PATH` adds build-time source search directories. Packages must
  stay within the supported Python subset; see [Rich status](RICH_SUPPORT.md).
- **Standard library** ([extension guide](DESIGN.md#standard-library)): selected `os`/`os.path`/
  `sys`/`string` members, `os.environ`, `pathlib.Path` (construction, `/`,
  `.name`, `.parent`, `mkdir`, `exists`, `open`), `readline` behind `input()`,
  `statistics` (exact rational arithmetic, matching CPython to the last
  digit), and `re` (a Thompson NFA: linear in the subject, so no pattern makes
  it blow up -- backreferences and lookaround are refused by name rather than
  approximated).
- **Context managers**: `with` over files opened via `Path.open()`.
- **Terminal output**: `sys.stdout`/`sys.stderr` and their original-stream
  aliases, with `write`, `writelines`, `flush`, `fileno`, and `isatty` on POSIX.
  `time.monotonic()` and `time.perf_counter()` use the OS monotonic clock.

Unsupported constructs are rejected with an error naming them, or lowered to a
stub that writes a line to stderr and exits if called (`PYIB_STRICT=1` makes
them fail the compile instead). See DESIGN.md for details on each area.

Integers use an f64 payload. Integer arithmetic requires results strictly
between `-2**53` and `2**53`, with overflow checked in native specializations
too. Literals and integer strings are accepted only when the original i64 is
exactly representable, including some wider powers of two. `int(float)`
truncates finite values within `[-2**53, 2**53]`; NaN, infinity and larger values
receive an explicit unsupported-domain diagnostic. Conversion hooks such as
`__int__` are unsupported, and nonnumeric handles cannot be converted to numbers.

Integer shifts handle counts beyond the machine word width; negative counts
raise `ValueError`, and left-shift results retain the arithmetic domain limit.
The source frontend also supports `<<`, `>>`, `<<=`, and `>>=` through the same
checked IR path.
Its native subset also includes list/set/dict comprehensions, f-strings with
literal format specs, generators and `yield from`, generator expressions with
captured locals, nested functions and lambdas, `nonlocal`, function decorators,
variadic parameters, starred unpacking, supported method decorators, file context
managers, exception cleanup and chaining, ordinary slice assignment, assignment
expressions outside comprehensions, constant tuple repetition, and `global` declarations.
The source-only coverage audit currently compiles 195 of 205 corpus programs;
see [the frontend worklist](DESIGN.md#frontends) for remaining gaps.
`round()` raises the appropriate numeric errors for non-finite integer results
and decimal rounding overflow, and preserves non-finite floats and signed zero
when `ndigits` is supplied. See `tests/numeric_edges.py` for the covered cases.

## LC-3 example

[examples/lc3](examples/lc3/README.md) contains an LC-3 simulator with a native
VM and object-file runner, supervisor/interrupt support, an assembler,
disassembler, debugger, terminal adapter, a small guest OS and regression checks.
The VM and batch runner also compile in source-only mode.
Run `python3.12 examples/lc3/main.py` or, after building,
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

* The Python the test harnesses shell out to is **WSL's** `python3.12`, not the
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
PYIB_SANITIZE=1 ASAN_OPTIONS=detect_leaks=0 python3.12 tests/run_compare.py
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
`python3.12 tests/run_jit.py` (also included in `tests/run_compare.py`).

Audit native compatibility against the complete pinned CPython 3.12.3 test
corpus with `make cpython-audit`. The runner separates suite import blockers,
isolated native passes, unsupported behavior and correctness defects. See
[the compatibility audit](DESIGN.md#compatibility-audit) for the measured scope,
results and remaining work.

Benchmark JIT against CPython and executable mode with `make bench-jit`.
`tests/bench_jit.py` reports launch-inclusive wall time and program execution
separately, checks output, and saves repeated samples as JSON. For example:

```bash
python3.12 tests/bench_jit.py --runs 7 --modes cpython,aot,jit,jit-bitcode
# Compare with Codon, including recursion, sorting, GC and fresh string keys:
python3.12 tests/bench_jit.py --all-benchmarks --runs 7 --modes jit,jit-o2,jit-bitcode,jit-bitcode-o2,aot,codon
# Interleave a preserved baseline binary with the current JIT:
python3.12 tests/bench_jit.py --compare-pyib /path/to/previous/pyib --modes jit,jit-bitcode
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

Bytecode is normalized to pyib's internal instruction dialect before analysis
and lowering. This supports the existing Python subset on newer interpreters;
new language features such as template strings and lazy imports remain outside
that subset. Native stdlib implementations and diagnostics still follow the
project's CPython 3.12 baseline, so interpreter compatibility does not imply
complete parity with every newer stdlib behavior.

Check native executable and JIT parity with a specific interpreter:

```bash
make python-compat PYTHON=python3.14
make python-compat PYTHON=python3.15
```

`tests/run_compare.py` uses its running interpreter (or `PYIB_PYTHON`) for both
bytecode extraction and the reference output. The complete corpus and upstream
compatibility audit retain their CPython 3.12 baseline; CI additionally runs the
native compatibility cases on 3.13, 3.14 and 3.15.


`list.index(value[, start[, stop]])` and `tuple.index` accept negative
bounds and return original sequence positions. A missing item raises
`ValueError`; the scan stops at the first match and supports user equality
methods, including exceptions and list mutation during comparison.

String Unicode tables follow CPython 3.12 / Unicode 15.0. `isidentifier()`
checks XID rules, including underscore; Python keywords also return true, as
in CPython. String search bounds accept integers, booleans and `None`.
Sequence index bounds and split/replacement limits accept integers and
booleans; custom `__index__` objects remain unsupported. `expandtabs()` accepts an integer or
boolean tab size (also as `tabsize=`), within the signed 32-bit C integer
range. Results must fit the runtime’s 32-bit string buffers; oversized
results stop with a named size error.

Tk support includes display-free `tkinter.Tcl()`, explicit StringVar masters,
and Variable trace registration, inspection and removal. Traces retain captured
callbacks across collection and deliver the Tcl name/index/operation arguments.
See [the Tkinter reference](DESIGN.md#tkinter) for tested call forms and remaining boundaries.

## Example Script

```python
a = 40
b = 2
print(a + b)
```

This compiles to an executable that prints `42`.
