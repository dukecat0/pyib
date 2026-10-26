# JIT executor implemented in Goose

`pyib --jit=goose script.py` uses the JIT **executor written in Goose**.
Both executor implementations consume the same verified LLVM artifact and use
LLVM ORC LLJIT, the existing Python runtime, native helpers and code generation.

```text
Python -> existing frontend / IR / LLVM code generation -> LLVM module
                                                         |
                                      Rust executor OR Goose executor
                                                         |
                                               LLVM ORC LLJIT -> run
```

The implementation in `executor/jit_executor.goose` owns the control flow for
entry validation, target initialization, LLJIT creation, native symbol binding,
archive/process generators, module handoff, lookup, invocation, and cleanup.
It is compiled ahead of time into a shared library and called in-process.
Python programs are compiled to LLVM; they are never translated into Goose.

`executor/llvm_bridge.c` adapts opaque LLVM pointers, error messages, symbol
callbacks and native function-pointer invocation to Goose's scalar C ABI.
`src/goose.rs` loads and initializes the library and transfers the artifact.
The C bridge has one adapter per operation; the executor lifecycle and ownership
decisions remain in Goose.

## Build and use

The prototype requires 64-bit Linux, Pyib's LLVM 22, CMake 3.27+, a C++20
compiler, make and git. Setup pins Goose to
[`a108677d300cb0e8bbb842c35a353abe67a20c6c`](https://github.com/aardappel/goose/tree/a108677d300cb0e8bbb842c35a353abe67a20c6c).

```bash
bash tools/setup_goose_jit.sh
source target/goose/activate.sh
cargo build --locked --release
./target/release/pyib --jit=goose tests/cases/function.py
```

`PYIB_GOOSE_PREFIX` changes the setup directory (default `target/goose`). The activation file sets
`PYIB_GOOSE_EXECUTOR` to the compiled shared library; the Goose compiler and
stdlib paths are needed for rebuilding it. Runtime execution only needs that
library and the existing Pyib/LLVM dependencies. Rust checks the library ABI
and LLVM symbol identity before transferring an LLVM handle.

`--jit` uses the Rust executor by default. To exercise an existing JIT command
or test suite through the Goose implementation, set `PYIB_JIT_EXECUTOR=goose`.
Explicit `--jit=rust` or `--jit=goose` overrides that variable. A missing or
incompatible library is an error; there is no automatic executor fallback.
Both source and bytecode frontends and both archive and bitcode runtime modes
are available. Existing compiler limitations remain visible in both executors.

The compact IR snapshot library and memory benchmarks are separate experiments;
`--jit=goose` does not change IR storage or reduce the LLVM compiler's peak memory.
See [the memory comparison](goose-memory.md) for the measured scope and packed
Rust controls.

## Ownership and runtime lifetime

The Goose entry takes ownership of the ThreadSafeModule on every path. Before
submission it disposes that module on failure. LLVM consumes the module on
both success and failure of `AddLLVMIRModule`; after submission Goose only
disposes LLJIT. Lookup failures and successful returns both clean up LLJIT.
The first bridge error is preserved if cleanup also fails.

The Goose library/runtime remains loaded for the process lifetime. Goose's
exported ABI requires the initialization thread, so the Rust adapter serializes
calls and rejects another owner thread before transferring the artifact.
Sequential calls from the owner thread are supported. This is a prototype
restriction of the Goose export ABI, not a change to the default Rust executor.
As with the Rust executor, a generated program calling `exit` ends the process.

## Validation

```bash
make test-goose
cargo test --locked --release goose::tests::ownership_and_failures -- --ignored --test-threads=1
PYIB_JIT_EXECUTOR=goose python3.12 tests/run_jit.py
```

The dedicated suite compares output, status and diagnostics against Rust and
CPython; it covers both frontends/linkages, arguments, exceptions, classes,
containers, generators, GC stress, native SIMD sorting and NumPy. The optional
Rust ownership test requires the installed library and therefore runs explicitly;
it checks missing/undefined entry points, unresolved symbols, recovery after
failure, sequential invocations, and rejection of a foreign owner thread.
The existing CPython JIT suite continues to report repository correctness bugs.

## Benchmarks

```bash
python3.12 benchmarks/bench_goose_jit.py --runs 15 --warmup 2 --output tests/.bench_artifacts/goose-executor.json
```

Both modes run the same frontend and LLVM compiler with the same runtime
settings. Fresh processes are interleaved in randomized order; each sample's
output is checked against CPython. Generated native code is not cached.
The Goose executor library is built once before timing.

Three timing boundaries are recorded:

- End-to-end wall time includes process startup, frontend, LLVM generation,
  the selected executor, native execution and teardown.
- Executor time includes argument/runtime preparation, initialization/library
  loading, ORC setup, materialization, execution and LLJIT disposal.
- Execution time covers the same generated native `main`, including Python
  runtime initialization, in both implementations.

`PYIB_EXECUTOR_TIMINGS=1` and `PYIB_JIT_EXEC_TIMINGS=1` emit these two internal
timers on stderr. Both are opt-in. JSON stores every sample, source program,
output and hashes of the Pyib binary and Goose executor library. Do not measure
while builds/tests are running. See [the recorded results](goose-jit-results.md).

## Follow-up experiments: CFG analysis and object reuse

[The follow-up experiments](goose-experiments.md) add a Goose CFG reachability
kernel and opt-in single-entry object caches in both executor implementations.
Rebuild the executor library for ABI version 2 before using this checkout.

`PYIB_JIT_OBJECT_CACHE=1` enables the cache for the chosen executor. It retains
at most 32 MiB of the exact LLVM bitcode key and unrelocated object bytes.
Each execution still creates and disposes a fresh LLJIT and runtime, including
mutable globals. A changed module misses; a failed materialization is not
admitted. There is no disk cache or reuse across processes. The normal CLI runs
one program per process, so this flag alone does not improve CLI startup.
The benchmark harness exercises the existing executor API repeatedly in-process.

The CFG kernel is an analysis prototype exported from the optional library and
called by the release benchmark harness. The production IR verifier continues
to use Rust; no additional dependency is imposed on ordinary compilation.
