# Benchmarks

Run commands from the repository root after `cargo build --release`.
Benchmark inputs live in `tests/cases/`: they remain part of differential and
GC-stress testing, rather than a separate unchecked workload corpus.

| Runner | Measures |
| --- | --- |
| `bench_compare.py` | CPython / pyib / Codon whole-program time, compilation and binary size |
| `bench_memory.py` | Peak RSS using the same workloads |
| `bench_jit.py` | JIT launch-inclusive time separately from execution; optional preserved baseline |
| `bench_goose_memory.py` | RSS-budget capacity and completion with ordinary/packed Rust controls |
| `bench_goose_snapshot.py` | Real IR-body snapshots: indexed size, validation/loading, reconstruction and opcode traversal |
| `bench_goose_layouts.py` | Pinned upstream mixed-record/tree workloads, compact Rust controls, per-process RSS |
| `bench_architecture.py` | Interleaved baseline/current JIT launch and AOT compilation |
| `bench_frontend.py` | Source versus bytecode startup on the same dictionary-literal input |
| `bench_pgo.py` | Profile-guided versus ordinary AOT builds |
| `bench_runtime.py`, `bench_runtime.c` | Individual runtime primitives |
| `bench_numpy_matmul.py`, `bench_numpy_matmul.c` | Native matmul / OpenBLAS / NumPy kernels |
| `numpy/bench.py` | Identical NumPy/native float64 workloads |
| `transformer/bench.py` | `examples/transformer` forward pass at scaled sizes: CPython+NumPy vs pyib per pass, weight load reported apart |
| `gc/bench.py`, `gc/bench.c` | Collector tag scans |
| `list_bulk/bench.py`, `list_bulk/bench.c` | Bulk-list primitives |
| `scalarize/bench.py` | Preserved/current compiler comparison for virtual list updates |
| `sort/bench.py` | Unmodified native list sort versus pinned SIMD/Powersort candidates; benchmark-only adapters |
| `re2/bench.py` | pyib / Google RE2 regex compilation, first-match and warmed matching; see [setup and recorded results](re2/README.md) |
| `bench_summary.py` | Summarizes hyperfine JSON exports |

`_support.py` owns the small shared reporting, Codon-linking, source-hashing,
checked launch and telemetry helpers. Workload selection comes from
`tests/suite_selection.py`; measurement policies stay in their runners.
Different timing boundaries, input setup and BLAS thread policies are deliberate,
not redundant implementations.

## Commands

```sh
make compare
make compare-mem
make bench-jit
make bench-runtime
make bench-numpy
python3.12 benchmarks/bench_compare.py --all --filter dict
python3.12 benchmarks/bench_jit.py --runs 7 --modes cpython,aot,jit
python3.12 benchmarks/scalarize/bench.py --before /path/to/preserved/pyib
```

Default comparison workloads are `tests/cases/benchmark_*.py` plus `fib.py`.
`--all` selects the native test corpus, including package entrypoints, not the
Python harnesses. Stable artifact keys prevent all package programs being
reported or overwritten as `main`.

Generated outputs remain under the existing ignored `tests/.bench*` and
`tests/.pyib_artifacts` locations so preserved compilers and historical samples
are not moved or deleted. `make bench` clears only its own
`tests/.bench/hyperfine/` exports, not other benchmark results.

The standalone RE2 comparison needs no Cargo build. Its pinned C++ dependencies
and build outputs live under `tests/.bench/re2/`; historical samples are kept in
`benchmarks/re2/results/` rather than mixed with new runs.

See [performance methods and records](../DESIGN.md#performance) and
[NumPy matmul measurements](../docs/numpy-benchmarks.md). Check outputs before
accepting timings; do not benchmark while builds or tests are running.
