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
