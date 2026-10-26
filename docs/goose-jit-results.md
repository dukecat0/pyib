# Goose-written LLVM executor results

This measures the executor **implemented in Goose**, compiled ahead of time
into a shared library. Python frontend, IR, LLVM code generation, runtime,
native helpers and ORC LLJIT are shared with the Rust implementation. Python
programs continue to compile to LLVM.

See also the [follow-up CFG and caching experiment](goose-experiments.md), which
uses different workloads and timing boundaries. The results below are the
original fresh-process, uncached comparison.

## Configuration and methodology

- x86-64 Linux 6.18.55, glibc 2.41; Rust 1.95.0 release; LLVM 22.1.8;
  CPython 3.12.14 reference.
- Executor compiled from `executor/jit_executor.goose` with Goose
  `a108677d300cb0e8bbb842c35a353abe67a20c6c`, then Clang 22 `-O2`.
- Pyib binary SHA-256:
  `4016c5c660fdb4704d3b2e06c78e71743f544362019ebb6414b9ed36abb212ab`.
- Executor library SHA-256:
  `4e310c7eca31738a582bbe68a951fe4b243f49ebe47475054412e9f0c4a93797`.
- 15 measured fresh processes per workload/implementation, after two warmups,
  interleaved in randomized order. Every stdout matched CPython.
- The executor library is built before measurement. There is no subprocess
  executor, Goose compilation, Python-to-Goose translation or native code cache
  in the timed execution path. No builds or tests ran during measurement.

Reproduce after [setup](goose-jit.md):

```bash
python3.12 benchmarks/bench_goose_jit.py --runs 15 --warmup 2 --output tests/.bench_artifacts/goose-executor.json
```

The ignored JSON file stores all individual samples, source programs, output,
environment/platform description and binary hashes. Regenerate it in a fresh
checkout rather than assuming the local artifact is present.

## Executor time

Medians in milliseconds. This timer includes argv/runtime preparation, executor
initialization (including Goose library loading), ORC setup/materialization,
native execution, and LLJIT disposal. It excludes frontend and LLVM generation.

| Workload | Rust executor | Goose executor | Rust interquartile range | Goose interquartile range |
| --- | ---: | ---: | ---: | ---: |
| Tiny script | 16.462 | 17.796 | 16.191–16.941 | 17.174–19.058 |
| Arithmetic, 500k iterations | 72.088 | 73.908 | 71.442–73.641 | 72.183–78.456 |
| List construction/sum, 50k | 21.206 | 22.351 | 20.409–22.223 | 21.118–23.071 |
| Dictionary construction, 20k | 20.357 | 20.257 | 19.615–20.660 | 20.001–21.081 |
| Recursive Fibonacci, n=20 | 17.673 | 18.630 | 17.262–18.111 | 18.186–18.925 |

Goose's executor medians range from about 0.5% lower to 8% higher. The Goose
implementation generally adds modest overhead, including its library load and
initialization. Tiny and Fibonacci intervals separate; the other intervals
overlap. This experiment establishes no speedup from using Goose for the
executor. Most work remains inside LLVM.

## End-to-end and native execution time

Medians in milliseconds. Wall time includes process startup, frontend, shared
LLVM compilation, executor, native execution and teardown. Execution time
covers the same generated native `main`, including Python runtime initialization,
in both implementations.

| Workload | Rust wall | Goose wall | Rust native execution | Goose native execution |
| --- | ---: | ---: | ---: | ---: |
| Tiny | 38.980 | 41.583 | 0.012 | 0.025 |
| Arithmetic 500k | 100.826 | 103.520 | 2.037 | 2.092 |
| List 50k | 48.780 | 50.114 | 0.596 | 0.648 |
| Dictionary 20k | 46.150 | 46.382 | 0.922 | 0.881 |
| Fibonacci 20 | 42.224 | 42.850 | 0.043 | 0.057 |

Microsecond-scale execution differences include timer and initialization noise;
changing the executor language does not change the Python program's compiler
pipeline or runtime representation.

## Validation and limits

The dedicated executor suite passes ten tests, including archive and bitcode
linkage, source and bytecode frontends, arguments/status, classes, containers,
exceptions, generators, GC stress, native SIMD helpers and NumPy comparisons
against Rust. A separate optional Rust test passes missing/undefined entry,
unresolved-symbol cleanup, subsequent recovery, repeated execution, and foreign
thread rejection. The standard Rust suite passes 251 tests, and the 14 tooling
tests pass. The ownership test is ignored in the dependency-free default test
run and was explicitly executed with the installed Goose library.

The prototype requires 64-bit Linux and matching LLVM identity. Goose's export
ABI requires the initialization thread; its library/runtime stays loaded for
the process lifetime. Existing Python/compiler defects remain shared by both
executors. For example, the object-mutating dictionary fixture produces
`42 10 3` rather than CPython's `42 10 2` in bytecode mode; source mode also has
existing failures for that fixture and for `sys.exit` resolution. These are
outside the executor implementation change.

The complete existing JIT suite was also run independently through both
implementations: each passed 26 of 27 test methods, with the same pre-existing
dictionary-mutation mismatch as its only failure.
