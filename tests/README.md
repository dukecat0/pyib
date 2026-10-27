# Tests

Run commands from the repository root.

## Layout

- `cases/`: Python programs compiled and compared against CPython, including
  `benchmark_*.py` workloads and complete `imports*/` package fixtures.
- Top-level `run_*.py`, `source_frontend.py`, `fuzz_*.py`, and other harnesses:
  Python orchestration, not compiler input programs.
- `suite_selection.py`: shared case discovery, explicit fixture resolution and
  collision-checked artifact identities for tests and benchmarks.
- `test_suite_selection.py`, `test_benchmark_support.py`: fast infrastructure tests.
- `native_packages/`, `native_rich/`, `cpython_audit/`: package/integration audits.
- `gc/`, `list_bulk/`, `namedtuples/`, `thread_local/`, `lc3_support/`,
  `numpy_support/`, `tk_support/`: feature-specific drivers and helpers.
- `.pyib_artifacts/`, `.bench*`, `.codon/`: ignored generated artifacts and caches.

Performance runners live in [benchmarks/](../benchmarks/README.md). Benchmark
input programs remain in `cases/` because they also carry correctness and
GC-stress coverage.

## Commands

```sh
make test-tools                         # corpus/layout and benchmark helper tests
cargo test                              # Rust and runtime unit tests
make test                               # full differential suite and harnesses
python3.12 tests/run_jit.py              # native AOT/JIT/linkage/GC checks
make test-goose-snapshot                # optional complete IR snapshot conformance
make test-compact-ir                    # optional snapshot CLI and Goose loader ownership
make test-owned-batches                 # optional C/Goose join storage, collector lifetimes and JIT sessions
python3.12 tests/source_frontend.py      # source-only coverage and output checks
make python-compat PYTHON=python3.14
make cpython-audit                       # pinned upstream corpus; downloads data
```

`core_suite.py` is an incomplete deterministic-gate prototype, not a working
replacement for `make test`. It remains available for development and is not
mistakenly compiled as a native case. Existing compiler/integration failures
must still be reported by their actual checks, not reclassified as passes.

## Adding a native program

Place single-file inputs directly in `cases/`. For a package scenario, create
`cases/<scenario>/main.py` and keep its imported modules beside it. Discovery
includes only `cases/*.py` and `cases/*/main.py`, never package helpers or test
orchestration. Programs must have distinct artifact keys: `function.py` uses
`function`; `imports/main.py` uses `imports`.

```sh
python3.12 tests/suite_selection.py             # absolute source paths
python3.12 tests/suite_selection.py --records   # ID, source, artifact key (TSV)
python3.12 tests/suite_selection.py --benchmarks
```

Source coverage and benchmark `--all` now use the same intended native corpus
as the differential runner. Older counts included orchestration files and/or
omitted package entrypoints; compare identities, not just those denominators.
Keep deliberate JIT/core subsets explicit and use `resolve_case` so a missing
regression cannot silently reduce coverage.

## Numeric sort dispatch

The direct driver below requires Linux/WSL.

```sh
CC=clang-22 CXX=clang++-22 python3.12 tests/fuzz_sort_simd.py
CC=clang-22 CXX=clang++-22 PYIB_SANITIZE=1 python3.12 tests/fuzz_sort_simd.py
# Separately, using a compiler built with PYIB_SANITIZE=1 (not the normal one):
python3.12 tests/sort_simd/check_production.py --pyib /path/to/sanitized/pyib
```

The direct driver exercises guarded native buffers and the real list-sort API,
including 4096-element boundaries, held-out input shapes, mixed numeric tags,
NaN payloads, signed zero and thread-local kernel use. The runner launches
`auto`, `off` and AVX2-capped modes in separate processes because selection is
cached. Unsupported CPUs must retain the stable fallback, never force AVX2.

`cases/sort_simd_numeric.py` adds large native inputs to the differential corpus.
Keep it in the explicit JIT fixture list as well; both archive/bitcode and
normal/stress GC must match CPython, including keyed equal-record order.
