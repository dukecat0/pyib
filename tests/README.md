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

## Staged BigInt support

Build first; these runners execute the actual native compiler/backend, with
CPython only as an external expected-output oracle.

```sh
cargo build --release --locked --jobs 1
python3.12 tests/check_bigint.py --phase literals
python3.12 tests/check_bigint.py --phase divmod
python3.12 tests/check_bigint.py --phase all
python3.12 tests/bigint/check_refusals.py
python3.12 tests/bigint/check_refusals.py --matrix
python3.12 tests/bigint/check_promotion_memory.py
python3.12 tests/bigint/check_promotion_memory.py --operation divmod
python3.12 tests/bigint/check_emitted_debt.py
CC=clang-22 python3.12 tests/bigint/check_runtime.py --sanitize
CC=clang-22 python3.12 tests/fuzz_bigint.py --stage 3 --linkage archive
CC=clang-22 PYIB_SANITIZE=1 python3.12 tests/fuzz_bigint.py --stage 3 --linkage archive
CC=clang-22 python3.12 tests/fuzz_bigint.py --stage 3 --linkage bitcode
# Instrument the actual production runtime archive, not only the direct driver:
PYIB_SANITIZE=1 cargo build --release --locked --jobs 1
ASAN_OPTIONS=detect_leaks=0 python3.12 tests/check_bigint.py --phase all --aot-only --require-sanitizer --output tests/.pyib_artifacts/bigint/production-sanitized
# Restore the ordinary compiler; sanitizer builds intentionally have no JIT.
cargo build --release --locked --jobs 1
```

`check_bigint.py` covers exact literals, supported storage/GC lifetimes and
checked arithmetic, exact floor/modulo/divmod and catchable zero/type errors
through AOT/JIT, archive/bitcode and normal/stress GC.
Literal/arithmetic fixtures use both frontends; the generator/class GC fixture
uses bytecode. A complete ordinary run has 72 exact checks. Sanitizer mode has
18 AOT archive checks and requires real ASan symbols in each generated binary.
Manifests include compiler, fixture and implementation-snapshot hashes, explicit
expected counts and a completion status. Emitted IR proves actual linkage;
missing bitcode must not silently count as bitcode coverage. Artifacts stay
under the existing ignored `.pyib_artifacts`.

`bigint/check_refusals.py` tests heap values in consumers not implemented by
this increment, including slices, method indices/limits, complex powers,
compiled-regex numeric arguments, `len(BigInt)` and BigInt exit status.
It also checks exact cross-numeric equality and preservation of BigInt value
arguments in builtin/user methods. `--matrix` covers both frontends, actual
archive/bitcode and new-optimization on/off paths. Existing unsupported affix
bound call forms have separately counted exact compile refusals, not claimed
runtime-guard coverage.
Known and unsettled BigInt `str()`/default-f-string rendering have positive
regressions, including direct literal-fixture coverage.

The memory regression (`--operation mul|floordiv|modulo|divmod`) compares discarded promotions on the proven integer
path in nested calls at two iteration counts, not every unsettled numeric
profile (see the conservative GC limit in DESIGN.md). The real-runtime C driver tests saturating debt at
`INT32_MAX`/`SIZE_MAX` and bounded private `sum` accumulators without freeing
borrowed input values. The emitted-debt check verifies generator/exception
constructors use the same saturating hook.

`fuzz_bigint.py` separately checks native storage, malformed
and stale handles, reuse/teardown, and arithmetic/comparison/hash helpers; its
internal helper coverage does not imply language-level ordering/hash support.
The direct backend supports `--stage 1` and `--linkage bitcode` as separate
storage and linkage gates. See [the integration contract](bigint/README.md)
and [supported scope](../docs/python-support.md#staged-arbitrary-precision-integers).
