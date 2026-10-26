# Goose CFG analysis and object-cache experiments

These experiments test two concrete opportunities after the
[initial uncached executor comparison](goose-jit-results.md): using Goose's
contiguous scratch storage for an IR analysis, and avoiding repeated machine
code generation in a long-lived executor. Equivalent Rust implementations
serve as controls. Both caches are opt-in; the production verifier stays in Rust.

## Reproduce

```bash
bash tools/setup_goose_jit.sh
source target/goose/activate.sh
make test-goose
python3.12 benchmarks/bench_goose_experiments.py --runs 15
```

The runner builds a release Rust test harness before measurement and runs
`goose::experiments::correctness_and_benchmarks` on its own initialization thread.
Results, individual samples, sources' hashes, binary hashes and a diagnostic log
are written to ignored `tests/.bench_artifacts/goose-experiments.{json,log}`.
The test harness keeps compiler APIs internal; no benchmark CLI is added to Pyib.

For correctness checks without the performance runs:

```bash
cargo test --locked --release goose::experiments::correctness_and_benchmarks -- --ignored --exact --test-threads=1
```

## IR analysis prototype

`pyib_goose_reachable` in `executor/jit_executor.goose` computes CFG reachability
with a byte array and a growable stack of 32-bit block IDs. The host constructs
CSR offsets/edges from actual `ir::Func` terminators and exception handlers.
Ordinary branches, generator resume edges and exception edges all count.
The kernel returns the number of valid blocks reached and fills their flags;
out-of-range target IDs are ignored, with verification left to the Rust verifier.

The real corpus contains the lowerable functions from `function.py`,
`nested_functions.py`, `generators.py`, `exceptions_control.py` and
`container_equality.py`, loaded through the native source frontend. Both its
structured HIR and native stack-lowering paths are included. Unsupported units
are skipped, as they have no `Func` to traverse. Source parsing/lowering is
outside measurement. The other inputs are explicitly synthetic 1,000- and
100,000-block cyclic graphs with branches and exception handlers.

The benchmark compares six implementations/boundaries:

- The existing Rust verifier's hash-set traversal over `Func`.
- Dense Rust traversal directly over `Func`, without packing it.
- Rust CSR packing followed by the Rust kernel.
- The same CSR packing followed by Goose's kernel, including FFI and its lock.
- Rust and Goose kernels alone on already packed graphs, each allocating its
  own output flags and scratch stack. Both use 32-bit stack entries; the Rust controls reserve stack capacity from
  the known block count.

All results agree on valid-block flags. Additional deterministic graph tests
cover disconnected blocks, duplicate edges, cycles, terminals, handlers,
resumptions and invalid targets; malformed slice/offset cases are checked too.
No full IR representation, parser or whole-program analysis has been ported.
This does not establish a memory advantage for Goose: peak memory was not measured.

The embedded Goose runtime uses its supported `--stack-reserve 64M` setting.
The default 2 GiB data-stack reservation caused reproducible archive-runtime
`Delta32` relocation failures by separating LLVM allocations too far. The
smaller reservation passed the integration suite and 12 additional archive/GC
repetitions. It caps each Goose scratch region at 64 MiB; it does not allocate
64 MiB of physical memory eagerly. Large-input scratch exhaustion remains a
prototype limit.

## Object reuse

`PYIB_JIT_OBJECT_CACHE=1` enables a single-entry, process-local object cache in
the selected executor. Goose owns lookup, replacement, admission and lifetime
in its implementation. The C bridge only provides LLVM buffer/callback adapters.
`src/jit_cache.rs` implements the equivalent Rust cache independently, so the
comparison can distinguish an architectural improvement from a language effect.

Both implementations:

1. Compare the complete serialized LLVM bitcode after applying the LLJIT target
   triple and layout. There is no hash-collision shortcut.
2. On a miss, copy the module's emitted object before relocation. Only a
   successful materialization and cleanup can admit the object.
3. On a hit, dispose the unneeded input module, copy the cached object into a
   fresh LLVM buffer and submit it to a new LLJIT.
4. Create runtime/archive bindings anew, invoke the new `main`, and dispose the
   JIT after every run. Neither initialized Python globals nor live executable
   memory are cached.
5. Retain at most 32 MiB for the combined key and object. A successful new entry
   replaces the old one. Failures leave the previous valid entry available.

Keys and emitted objects are process-local, with the same LLVM/native target
configuration. Archive runtime objects are still loaded and linked on every run;
in bitcode mode their definitions are already part of the keyed LLVM module.
There is no disk persistence, cross-process reuse or retained LLJIT session.
The normal CLI executes once per process, so enabling this flag alone does not
make a fresh CLI launch faster. It is useful for repeated calls to the executor
API, as exercised here, and could support a future long-lived worker.

Tests cover real cache hits, a mutable global that must start fresh on every
run, changes to its initializer, single-entry replacement, unresolved-symbol
failure, recovery and preservation of the previous entry. The standalone Rust
suite also checks fresh globals and distinct IR without requiring Goose.

## Timing boundaries

Fifteen measured samples follow two warmups, with implementation order shuffled
between rounds using fixed seeds. CFG measurements batch small inputs to reduce timer noise and
report time per corpus traversal. Executor measurements are single repetitions.
All four executor rows run in the same process: Rust, Goose, cached Rust and
cached Goose. Each workload/runtime combination starts with empty caches; only
the first cached invocation misses, and all later invocations must hit.

Each executor sample recompiles the same already-loaded source and checks its
assertions. Sources are also executed by CPython before benchmarking. Workloads
are a tiny assertion, a 500k-iteration arithmetic loop, construction/sum of a
50k-element list, construction/lookups of a 20k-entry dictionary, and recursive
Fibonacci(20). These assertion-based inputs differ from the initial
print-based executor benchmark, so their absolute times must not be compared.

The executor timer includes argument/runtime preparation, cache-key generation,
lookup/copying, JIT creation, materialization/linking, native program execution
and cleanup. The broader compile-and-execute timer also includes context
creation, IR analyses, LLVM emission/optimization and context disposal. Neither
includes parsing/loading the frontend or process startup. Goose's library and
LLVM initialization are already warm. Cached timing rows are cache hits; the
first invocation's executor time is preserved separately in the JSON.

Cache hits bypass LLVM machine code generation, while LLVM IR generation and
optimization still run. A large executor-only gain can therefore produce a
much smaller improvement in the broader compilation measurement. These tests
do not show faster Python native execution or faster cold compilation.

## Measured results (2026-10-26)

Machine: AMD EPYC 9V74 80-Core Processor; Linux-6.18.55-x86_64-with-glibc2.41; rustc 1.95.0 (59807616e 2026-04-14); LLVM/Clang 22.1.8; Goose `a108677d300cb0e8bbb842c35a353abe67a20c6c`. Release harness, 15 measured samples and two warmups per implementation/input.

Release test-harness SHA-256: `f0a12ca5f449c1e5c25f047cd4d83a3a013df4192b88913ecbb70334fdf27e92`.

Goose executor library SHA-256: `d15625b81db8c601f0fb6f2e8b6e2a27725ab5b43498f382b630e7e7d20f6192`.

### CFG construction and traversal

Medians in milliseconds; these are analysis times, not whole compiler times.

| Input | Existing Rust | Dense Rust, direct | Rust packing + kernel | Goose packing + kernel |
| --- | ---: | ---: | ---: | ---: |
| Real corpus (69 functions, 279 blocks) | 0.015560 | 0.006713 | 0.009267 | 0.009269 |
| Synthetic (1,000 blocks) | 0.084060 | 0.024673 | 0.027057 | 0.027247 |
| Synthetic (100,000 blocks) | 22.524181 | 14.555066 | 4.240068 | 4.192477 |

Goose packing + analysis is about 1.68× faster than the existing hash-set
traversal on the real corpus, but direct dense Rust is faster still. On the
100k-block synthetic graph, both packed implementations are about 5.3× faster
than the existing traversal. Most of the improvement is representation and
access order, rather than a demonstrated language advantage.

Kernel-only medians and interquartile ranges in milliseconds:

| Input | Rust median [Q1, Q3] | Goose median [Q1, Q3] |
| --- | ---: | ---: |
| Real corpus | 0.002306 [0.002219, 0.002651] | 0.002263 [0.002190, 0.002416] |
| Synthetic 1,000 | 0.003384 [0.003235, 0.003441] | 0.003336 [0.003266, 0.003394] |
| Synthetic 100,000 | 1.871161 [1.839678, 1.928137] | 1.834448 [1.796998, 1.921628] |

After reserving Rust queue capacity and randomizing measurement order, kernel
medians are within about 2% and their interquartile ranges overlap. The earlier
pilot used geometrically growing Rust queues and a fixed rotating order; its
larger apparent Goose kernel advantage is not supported by this final control.
No CFG implementation change is enabled in the production verifier.

### Repeated executor calls

Medians in milliseconds. Cache rows are warm hits in the same process.
Archive is the normal JIT linkage; bitcode also includes the C runtime in the
LLVM module. All four columns include fresh JIT creation and disposal.

| Workload / runtime | Rust | Goose | Cached Rust | Cached Goose |
| --- | ---: | ---: | ---: | ---: |
| tiny / Archive | 19.114 | 19.103 | 12.989 | 12.465 |
| tiny / Bitcode | 6.801 | 6.662 | 1.333 | 1.280 |
| arithmetic_500k / Archive | 24.811 | 25.790 | 18.151 | 17.779 |
| arithmetic_500k / Bitcode | 17.328 | 17.372 | 5.815 | 5.787 |
| list_50k / Archive | 22.577 | 23.549 | 13.614 | 14.569 |
| list_50k / Bitcode | 73.821 | 76.139 | 3.231 | 3.136 |
| dict_20k / Archive | 24.813 | 24.080 | 14.280 | 14.838 |
| dict_20k / Bitcode | 85.551 | 86.405 | 3.581 | 3.873 |
| fib20 / Archive | 23.606 | 22.736 | 13.583 | 13.840 |
| fib20 / Bitcode | 28.915 | 28.575 | 2.155 | 2.178 |

For archive linkage, cached Goose is roughly 1.4–1.7× faster than uncached Rust
on the executor timing boundary. Cached Rust achieves comparable improvements;
these results do not establish Goose as the faster executor language.

Broader compile-and-execute medians in milliseconds, with the same four modes:

| Workload / runtime | Rust | Goose | Cached Rust | Cached Goose |
| --- | ---: | ---: | ---: | ---: |
| tiny / Archive | 25.052 | 25.108 | 19.117 | 18.475 |
| tiny / Bitcode | 205.253 | 203.010 | 197.343 | 199.928 |
| arithmetic_500k / Archive | 36.060 | 36.913 | 29.103 | 28.495 |
| arithmetic_500k / Bitcode | 228.098 | 232.127 | 213.030 | 214.404 |
| list_50k / Archive | 33.776 | 35.105 | 25.258 | 25.543 |
| list_50k / Bitcode | 365.430 | 375.856 | 292.679 | 286.226 |
| dict_20k / Archive | 35.657 | 35.132 | 24.956 | 25.786 |
| dict_20k / Bitcode | 384.196 | 382.690 | 296.820 | 309.745 |
| fib20 / Archive | 32.980 | 31.619 | 22.282 | 22.607 |
| fib20 / Bitcode | 258.886 | 268.578 | 249.818 | 246.486 |

For example, bitcode list execution falls from 73.8 ms with uncached Rust to
3.14 ms with cached Goose, while compile-and-execute falls from 365 ms to
286 ms because LLVM IR optimization still runs. This is object reuse, not a
speedup in executing the generated Python program. The fresh-process startup
cost measured in the original experiment has not been improved by this cache.

### Validation

- Rust release suite: 252 passed, two optional Goose tests ignored by default.
- Both optional Goose tests were explicitly exercised: ownership/error handling
  and the CFG/cache correctness plus benchmark harness.
- Dedicated executor integration suite: 11 passed, covering both frontends and
  runtime linkages, containers, classes, exceptions, generators, GC stress,
  Unicode, NumPy, helper binding, and opt-in cache misses.
- 12 additional archive/GC repetitions passed after the reservation fix.
- Tooling suite: 14 passed.

The complete 27-method JIT suite was not rerun for this follow-up. Its previously
reported shared dictionary-mutation defect remains outside this change. The
measured prototypes justify object caching for repeated execution and dense CFG
layouts; they do not justify replacing Rust with Goose for performance.
