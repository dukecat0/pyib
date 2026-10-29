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
python3.12 tests/run_jit.py              # native AOT/JIT/linkage/GC checks
make test-goose-snapshot                # optional complete IR snapshot conformance
make test-compact-ir                    # optional snapshot CLI and Goose loader ownership
python3.12 tests/fuzz_capi.py            # C extension source/object linkage vs CPython
python3.12 tests/fuzz_numpy_capi.py      # NumPy source API and copied mutation outputs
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
