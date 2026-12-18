# Tests

Run commands from the repository root.

## Layout

- `cases/`: Python programs compiled and compared against CPython, including
  `benchmark_*.py` workloads and complete `imports*/` package fixtures.
- `run_compare.py`, `bytecode_versions.py`: top-level test suite and bytecode
  parity entrypoints.
- `lib/`: shared test helpers (`suite_selection.py`, `harness.py`,
  `native_toolchain.py`) for case discovery, collision-checked artifact keys,
  and C runtime/toolchain setup.
- `unit/`: fast Python infrastructure unit tests (`test_suite_selection.py`,
  `test_benchmark_support.py`, `test_native_toolchain.py`).
- `fuzz/`: standalone differential and native-runtime fuzz harnesses
  (`fuzz_*.py`).
- `checks/`: standalone checks and runners (`architecture_checks.py`,
  `check_bigint.py`, `core_suite.py`, `cpython_compat.py`, `ir_entry_allocas.py`,
  `memory_growth.py`, `probe_numpy_capi.py`, `run_compact_ir.py`,
  `run_dict_updates_objects.py`, `run_function_targets.py`, `run_jit.py`,
  `source_frontend.py`, `unguarded_errors.py`).
- `compare/`: example and external-compiler comparison runners
  (`autograd_gpt_compare.py`, `codon_compare.py`, `gpt2_compare.py`,
  `torch_subset_compare.py`, `transformer_compare.py`).
- `checks/run_function_targets.py`: direct/small-set function-value dispatch contracts,
  opaque-caller and handler fallbacks, and both frontends in AOT/JIT/GC modes.
  `PYIB_TEST_BINARY=/path/to/pyib` selects a preserved compiler for reproduction.
- `native_packages/`, `native_rich/`, `cpython_audit/`: package/integration audits.
- `capi/`: C extension source shared with CPython and native ownership/buffer checks;
  `fuzz_capi.py` tests rebuilt extension linkage, copied-value calls, keyword
  binding, typed/converter formats, buffer leases, memoryview ownership, and
  native array copies against CPython/NumPy. `type_check.c` checks custom type,
  base, bound-method and buffer-export lifetimes and malformed type metadata.
  Allocator checks exercise all three public families against CPython, including
  zero sizes, calloc/typed-size overflow, failed realloc ownership, detached RAW
  calls and C/C++ linkage; MEM/OBJ attachment misuse is checked in subprocesses.
  The same fixture covers formatted/object-vararg and no/one-argument call
  helpers, `Py_VaBuildValue`, tuple unpacking, bound methods, nested errors and
  `N` argument ownership through successful and failed calls.
  Capsule cases cover context/name/pointer/destructor access and mutation,
  borrowed references, pending-error preservation, finalization and named
  imports through direct and nested module attributes. NumPy allocator probes
  also check handler capsule metadata and lifetime across copied contexts.
  `fuzz_capi_diagnostics.py` compares C warning emission, default suppression,
  global warning policies and unraisable cleanup with CPython in both frontends.
  `diagnostics_check.c` checks warning-cache ownership, cleanup, error references
  and custom exception messages. `PYIB_SANITIZE=1` instruments that native checker.
  `fuzz_capi_context.py` compares C context defaults, copies, token resets,
  thread isolation and disabled tracing with CPython. `context_check.c` checks
  owned bindings, tokens, implicit-root cleanup and the entered-context guard;
  `PYIB_SANITIZE=1` instruments that native checker. The upstream probe's
  `--require-alloc-link` runs unchanged NumPy allocation and context-aware
  handler paths in both frontends, without providing an ndarray type/capsule.
  `fuzz_capi_index.py` compares signed/unsigned integer boundaries, overflow
  flags, ssize clipping, callback errors and static/heap/inherited index slots
  with CPython. `index_check.c` checks owned numeric tables, unsupported-slot
  refusal and pending-error preservation; `PYIB_SANITIZE=1` instruments it.
  `fuzz_capi_protocol.py` builds ten identical CPython/pyib fixtures for object
  protocols, owned sequence/mapping/iterator slots, exception normalization and
  chaining, file descriptors, 486 extreme slice combinations, rich comparisons,
  custom/tuple dictionary keys and FASTCALL/vectorcall dispatch. It compares both
  frontends under stress GC. `core_protocol_check.c` additionally checks copied
  table ownership and retained iterator sources; `PYIB_SANITIZE=1` instruments
  the native checker. `storage_extension.c` adds typed Unicode storage, raw
  integer digits, bounded writers, UTF-8/wide conversions, surrogate cases and
  contended/non-owner native locks. Native checks cover detached lock calls,
  preserved errors, stable UTF-8 pointers and malformed/oversized integer data.
  `format_extension.c` compares Unicode builder ownership/promotion, repr/str
  callbacks, recursive containers and object-aware formats with CPython.
  `bytes_extension.c` compares buffer/iterator construction, strided copies,
  join export cleanup, resize/concat ownership and the distinct byte-format
  grammar. Native checks also cover destructive resize failure and precision
  overflow. `dict_extension.c` compares borrowed setdefault and owned pop results,
  hash/comparison callback counts, dictionary/mapping/pair updates, overwrite
  policy, partial failures and reentrant hash/destructor callbacks. Both
  frontends execute all ten fixtures under stress GC. `time_extension.c`
  compares 1,481 timestamp/arithmetic/clock results and ten explicit conversion
  errors, including every rounding mode, signed limits, float/index input,
  clamping, metadata, deadline intervals and detached reads.
  `format_check.c` additionally checks failed-growth atomicity and explicit
  format refusals in a native sanitizer run. The same C-only program also links
  directly against the shipped archive without section GC or generated-program
  globals. The source ABI is version 3;
  rebuild older C objects.
  `module_check.c` and `phase_extension.c` cover multi-phase execution, state,
  failed-import cleanup and retries. `probe_numpy_capi.py` builds an unchanged
  upstream module and records larger compilation gaps; see the
  [NumPy source build assessment](../docs/numpy-capi-build.md) for setup.
  Its `--audit-core` option builds NumPy's full real CPython core control and
  audits configured module and linked-library sources from Ninja's dependency
  graph. `--require-core-objects` fails on any blocked compilation. The report
  keeps module linking, initialization and runtime support as separate stages.
  `--require-string-link` executes selected unchanged upstream packed-string
  storage paths through `numpy_string_probe.c`, including arena/heap transitions,
  copies, missing data, UTF-8/NUL storage and cleanup against CPython.
  `error_check.c` checks custom exception ownership, inherited matching and
  thread-state attachment. Invalid thread-state operations run in subprocesses
  and must abort with a diagnostic.
  The optional upstream link probe builds NumPy's full bundled LAPACK source
  set, checks native QR and callback errors against CPython, and verifies
  missing-array-API diagnostics through both compiler frontends.
  `ndarray_check.c` covers owned source API buffers and refusal cases.
  `fuzz_numpy_capi.py` compares the explicit NumPy source header and copied
  positional/keyword outputs with real NumPy; the upstream probe's
  `--require-lapack-bridge` also runs the unchanged LAPACK wrapper through it.
  Checked int32 overrides and widening are exercised with both positional and
  keyword arguments. Complex128 pair encodings cover strided/scalar/empty
  buffers and mutation; the upstream probe verifies complex QR reconstruction,
  conjugate orthogonality and workspace queries. Array metadata accessors are
  compared with NumPy for copied, converted, scalar and empty buffers. It also
  checks real/complex least-squares solves with multiple right-hand sides,
  nonzero residuals, rank deficiency and underdetermined inputs. Complex solves
  cover query-sized mixed workspaces, zero rank and empty systems.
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
python3.15 tests/checks/run_jit.py        # native AOT/JIT/linkage/GC checks
make test-compact-ir                      # optional snapshot CLI and analysis
python3.15 tests/fuzz/fuzz_capi.py        # C extension source/object linkage vs CPython
python3.15 tests/fuzz/fuzz_numpy_capi.py  # NumPy source API and copied mutation outputs
python3.15 tests/checks/source_frontend.py # source-only coverage and output checks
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
python3.15 tests/lib/suite_selection.py             # absolute source paths
python3.15 tests/lib/suite_selection.py --records   # ID, source, artifact key (TSV)
python3.15 tests/lib/suite_selection.py --benchmarks
```

Source coverage and benchmark `--all` now use the same intended native corpus
as the differential runner. Older counts included orchestration files and/or
omitted package entrypoints; compare identities, not just those denominators.
Keep deliberate JIT/core subsets explicit and use `resolve_case` so a missing
regression cannot silently reduce coverage.

## Numeric sort dispatch

The direct driver below requires Linux/WSL.

```sh
CC=clang-22 CXX=clang++-22 python3.15 tests/fuzz/fuzz_sort_simd.py
CC=clang-22 CXX=clang++-22 PYIB_SANITIZE=1 python3.15 tests/fuzz/fuzz_sort_simd.py
# Separately, using a compiler built with PYIB_SANITIZE=1 (not the normal one):
python3.15 tests/sort_simd/check_production.py --pyib /path/to/sanitized/pyib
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
python3.15 tests/checks/check_bigint.py --phase literals
python3.15 tests/checks/check_bigint.py --phase divmod
python3.15 tests/checks/check_bigint.py --phase all
python3.15 tests/bigint/check_refusals.py
python3.15 tests/bigint/check_refusals.py --matrix
python3.15 tests/bigint/check_promotion_memory.py
python3.15 tests/bigint/check_promotion_memory.py --operation divmod
python3.15 tests/bigint/check_emitted_debt.py
CC=clang-22 python3.12 tests/bigint/check_runtime.py --sanitize
CC=clang-22 python3.12 tests/fuzz/fuzz_bigint.py --stage 3 --linkage archive
CC=clang-22 PYIB_SANITIZE=1 python3.12 tests/fuzz/fuzz_bigint.py --stage 3 --linkage archive
CC=clang-22 python3.12 tests/fuzz/fuzz_bigint.py --stage 3 --linkage bitcode
# Instrument the actual production runtime archive, not only the direct driver:
PYIB_SANITIZE=1 cargo build --release --locked --jobs 1
ASAN_OPTIONS=detect_leaks=0 python3.12 tests/checks/check_bigint.py --phase all --aot-only --require-sanitizer --output tests/.pyib_artifacts/bigint/production-sanitized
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
