# Goose runtime component experiments

These native prototypes test the actual Pyib C runtime against components written
in Goose. They do not replace Pyib's runtime or add a compiler dispatch path.
The strongest fit here is **phase-owned, compact batch data whose members do not
escape into Python's managed heap**. Ordinary references and whole-runtime
replacement do not get the same demonstrated benefit.

The follow-up [owned string batch integration](owned-batches.md) adds an opt-in
source-compiler path with the existing collector. Its full-program measurements
are separate from the component results below.

## Result, 2026-10-27

At the same workload sizes, the mixed scalar batch goes from 23.68 to 7.41 MiB
peak RSS and 38.43 to 27.29 ms whole-driver time. The non-escaping string batch
goes from 14.66 to 4.18 MiB and 22.11 to 16.48 ms. These are about 3.2× and
3.5× less memory, respectively. The filter/transform batch uses 10.85 rather
than 28.27 MiB and finishes in 23.25 rather than 37.39 ms.

Packed C reaches essentially the same memory sizes. It is faster than Goose on
the owned-string batch (10.00 vs 16.48 ms) and competitive on indexed reads.
Goose wins some other kernels against this C control; that is evidence about
these implementations, not that C cannot express an equally fast layout.
The controls were not exhaustively tuned.

Preserving existing Python object handles changes the result. A batched tracing
hook leaves reference-heavy storage near the current runtime: 14.21 vs 14.66 MiB,
with overlapping time distributions. Individually pinning references is worse:
19.58 MiB. The collector's 24-byte pinned-root records plus the pin-index array
consume more than the packed outer array saves.

Materializing every owned string back into the current Pyib heap raises Goose's
peak to 18.04 MiB, above C's 14.66 MiB, and takes 26.24 vs 21.98 ms. Packing does
not help if the complete managed representation must also be constructed.

For joining, Goose's one-pass owned builder is modestly faster inside the
operation (3.80 vs 4.27 ms across 100 joins), while the whole-driver timing ranges
overlap. Goose's direct-C-buffer variant is slower. CSV uses many fewer direct
allocator calls but does not beat the existing C writer; reusable C scratch is
the strongest tested CSV variant by operation-time median.

## Measurements

All times below are medians in milliseconds; memory is median per-process peak
RSS in MiB. Each variant has 11 measured fresh processes after two warmups, in
seeded randomized order. The final report contains 319 measured jobs plus 58
warmups. Every job completed within the monitor's 1 GiB RSS / 60-second bounds
and matched its CPython oracle. No build, oracle computation or sanitizer run
was concurrent with these measurements.

Host: AMD EPYC 9V74 80-Core Processor; Linux-6.18.55-x86_64-with-glibc2.41.
Clang 22.1.8 compiles **all C and generated Goose C with `-O2 -flto` into the same
executable**. C modes do not initialize Goose. Goose is pinned to
`a108677d300cb0e8bbb842c35a353abe67a20c6c`, runtime `fba599d313fe`.

| Workload | Variant | Operation ms | Whole driver ms | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: |
| Mixed scalars | Current C runtime | 37.075 | 38.434 | 23.68 |
| Mixed scalars | Goose | 25.241 | 27.290 | 7.41 |
| Mixed scalars | Packed C control | 30.343 | 31.858 | 7.27 |
| Integers | Current C runtime | 36.266 | 37.510 | 23.68 |
| Integers | Goose | 27.139 | 29.756 | 18.09 |
| Integers | Packed C control | 35.267 | 36.618 | 17.95 |
| Indexed mixed scalars | Current C runtime | 105.899 | 107.306 | 23.69 |
| Indexed mixed scalars | Goose | 76.563 | 79.054 | 15.05 |
| Indexed mixed scalars | Packed C control | 75.346 | 76.815 | 14.90 |
| Filter/transform | Current C runtime | 36.113 | 37.391 | 28.27 |
| Filter/transform | Goose | 21.628 | 23.252 | 10.85 |
| Filter/transform | Packed C control | 32.032 | 33.360 | 10.70 |
| References | Current C runtime | 19.623 | 21.017 | 14.66 |
| References | Goose / per-value roots | 24.923 | 27.414 | 19.58 |
| References | Goose | 18.889 | 21.091 | 14.21 |
| References | Packed C control | 19.538 | 20.950 | 14.08 |
| Owned strings | Current C runtime | 20.373 | 22.106 | 14.66 |
| Owned strings | Goose | 14.300 | 16.484 | 4.18 |
| Owned strings | Packed C control | 8.271 | 9.998 | 4.04 |
| Owned strings → Pyib heap | Current C runtime | 19.708 | 21.978 | 14.66 |
| Owned strings → Pyib heap | Goose | 23.612 | 26.244 | 18.04 |
| Owned strings → Pyib heap | Packed C control | 21.885 | 23.972 | 17.75 |
| String join | Current C runtime | 4.275 | 14.444 | 1.55 |
| String join | Goose / owned output | 3.799 | 14.334 | 1.72 |
| String join | Goose / C output allocator | 4.984 | 15.411 | 1.65 |
| CSV rows | Current C runtime | 11.718 | 19.693 | 3.00 |
| CSV rows | Goose | 14.299 | 22.506 | 3.36 |
| CSV rows | Goose / reusable scratch | 13.513 | 22.115 | 3.35 |
| CSV rows | C / reusable scratch | 11.166 | 18.747 | 3.20 |

Operation time includes batch construction, scans/transforms and release for
container cases. Reference cases also collect with live roots and again after
release. String joins time creation/publication of each output, including the
copy into the C heap where needed. Join input construction, output hashing and
release sit outside that internal timer. CSV times formatting, writing and
collector safepoints; final file hashing is outside it.

Whole-driver time includes process/runtime initialization, all input construction,
verification hashing, cleanup, file closing and reading for CSV, and teardown.
It is not whole-application time: this driver deliberately computes checksums.
Peak RSS includes copied data, collector roots and metadata, allocator slack,
bridge buffers and committed Goose pages. It does not count reserved virtual
address space as resident memory. Each Goose stack reserves 512 MiB virtually;
only touched pages contribute to RSS. The native monitor avoids a Python parent
RSS floor and checks the child's final `wait4` peak as well as polling.

Selected operation-time interquartile ranges, C / Goose:

- Mixed: C 35.120–38.237 ms; Goose 24.287–26.095 ms.
- References with trace hook: C 19.205–21.430 ms; Goose 18.499–21.690 ms.
- Join: C 4.211–4.483 ms; Goose owned 3.569–3.895 ms.

All other quartiles, every sample, binary/source hashes, generated collector
source and exact compiler commands are in the report/build artifacts.

## Workloads and ownership boundaries

- **Mixed:** 2,000,000 values, four full scans. Fifty percent None, 20% bool,
  20% int and 10% float. C uses its existing f64/i32 columns; Goose uses typed
  variable enums with no payload for None/bools (3.4 logical bytes/value).
  The hand-packed C control uses the same variant sizes. Integer values stay
  within the runtime's exactly representable payload domain.
- **Integers:** 2,000,000 ints, four scans. This avoids claiming the
  None/bool-heavy workload's compression applies to all scalar lists.
- **Indexed:** the mixed values plus four-byte offsets, with four full
  `(i * 7919) % N` index permutations. Goose's index contains relative
  references rooted in its global owner, not eight-byte native pointers.
  This tests indexed reads; arbitrary type-changing list mutations are absent.
- **Filter:** retain only values whose exact type is int, compute `x * 3 + 1`,
  and scan the result, four times. The C runtime builds ordinary result lists;
  Goose and packed C reuse packed result storage. Bool values are excluded.
- **References:** 200,000 actual Pyib string objects with unique 16-byte ASCII
  contents, four scans. C keeps an ordinary rooted list. Both Goose and packed
  C retain the original handles and trace them through the existing collector.
  A separate Goose variant uses the existing per-value pin API. All variants
  generate identical decimal digits without `printf` in the hot construction.
- **Owned strings:** the same 200,000 words and scans, owned inline by the
  component. No externally visible Python identities exist in this contract.
  Goose uses typed variable records; packed C uses length-prefixed bytes.
  Both construct decimal text directly. This would need compiler escape/lifetime
  proof before replacing Python objects; that compiler integration is absent.
- **Owned round trip:** construct the owned batch, materialize every member into
  a real Pyib string/list, release packed storage, then scan/release the managed
  result. Peak accounting includes both forms coexisting during conversion.
- **Join:** 8,192 existing strings joined 100 times with a UTF-8 separator.
  Inputs include empty strings, UTF-8, quotes, CR/LF and embedded NUL. Goose's
  owned variant appends in one pass then publishes a copy into the C heap.
  Its direct variant computes lengths and uses C allocator/copy adapters.
  The current C implementation pre-sizes a single output allocation.
- **CSV:** 50,000 identical 12-field string/None rows using comma, double quote,
  QUOTE_MINIMAL and CRLF. Input objects are shared identically. The C baseline
  calls `pyib_csv_write_row`; Goose owns quoting/building and calls the existing
  write/collector primitives. Reusable scratch controls exist in both languages.
  This is not a general replacement for every Python CSV dialect/type.

The generated `collect_hook.c` is a copy of the actual collector with **one
native-root visitor call inserted in `mark_roots`**. It reuses the collector's
existing `mark_retained` callback. The callback is inactive for the C baseline;
Goose/reference controls enumerate real handles before sweeping. No tracked
runtime source is changed. The benchmark has one phase owner on its initialization
thread; multiple concurrent owners, worker threads and sustained services are
not tested. The ordinary collector remains responsible for shared/cyclic objects.

## Allocation accounting

Allocation counts come from a **separate untimed binary**, wrapping direct
`malloc`, `calloc`, `realloc`, `free`, `mmap` and `munmap` calls. They include
initialization, construction and cleanup. They exclude glibc-internal allocations
and Goose arena suballocations; Pyib's pool also serves many logical objects
without calling malloc per object. These counts are not Python object counts.

For 50,000 CSV rows the malloc/calloc/realloc totals are 100,083 for the current C
writer, 89 for either Goose variant, and 88 for reusable C scratch. C currently
reallocates its temporary row buffer; it also creates temporary empty strings
for None fields. Goose and the C control avoid the latter. The much smaller
allocation count does not imply a speedup: byte copying, bookkeeping and scans
still cost time.

The report's container-buffer byte count excludes C child object tables and
collector pin storage; use measured RSS for the complete process comparison.

## Correctness and the pinned compiler's alignment issue

164 small edge-case variant runs compare with independent CPython oracles before
timing. Full-size oracles also validate every counting and measured job. Native
ownership tests exercise an ordinary rooted list, per-value Goose pins, batched
Goose tracing and packed C tracing. A shared child/self-cycle survives collection,
mutation through one alias is visible through the other, and releasing the owner
allows the cycle to be collected. Numeric checks preserve None/bool tags,
negative-zero bits and a NaN payload. CSV byte comparisons include zero fields,
one empty/None field, UTF-8, doubled quotes, CR/LF and embedded NUL.

A separate GCC 14 ASan/UBSan build passes 59 process checks: the ownership test
and all 29 variants at empty/11-element inputs. Leak checking is disabled because
these drivers intentionally retain process-lifetime runtime tables/arenas;
address and undefined-behavior checks remain enabled and halt on error.

The initial sanitizer run found a reproducible **unaligned f64 store in generated
C for a direct literal push into a packed enum array**. The generated expression
casts a pointer one byte past the enum tag to `double *` and writes through it.
The Goose runtime header mentions unaligned scalar access, but UBSan diagnoses
this C expression. x86-64 checksum success alone did not detect it.

The measured filter uses a fixed-value copy helper, causing payload copying via
`memcpy`; this avoids the failing expression and passes the tested sanitizers.
No sanitizer check was suppressed for the workaround. A minimal failing source
is retained at `benchmarks/goose_runtime/unaligned_push.goose`:

```bash
"$PYIB_GOOSE" -q --standalone -o /tmp/unaligned_push.c benchmarks/goose_runtime/unaligned_push.goose
gcc -O1 -g -fsanitize=undefined /tmp/unaligned_push.c -lm -ldl -pthread -o /tmp/unaligned_push
UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 /tmp/unaligned_push
# Expected failure: store to misaligned address ... for type 'double'.
```

The isolated reproducer was confirmed separately. This study does not establish
sanitizer-clean code generation for arbitrary Goose programs or portability to
architectures with strict alignment.

## Reproduce

Activate the ordinary Pyib toolchain (LLVM/Clang 22 and Python 3.12). The optional
setup already used for compact IR prepares the pinned Goose compiler:

```bash
bash tools/setup_goose_snapshot.sh
source target/goose/activate.sh
python3.12 benchmarks/bench_goose_runtime.py --runs 11 --warmup 2 --sanitize
```

`PYIB_GOOSE_PREFIX` selects another setup directory. `--sanitize` additionally
needs GCC with its ASan/UBSan libraries. Without it, the runtime/CPython correctness
checks still run; the report distinguishes whether sanitizer checks ran.
`--filter` selects workloads. Counts, sizes, passes and output location have
explicit flags; see `--help`. All builds/checks finish before timing begins.
`PYIB_GC_STRESS` is cleared for these subprocesses; explicit collection tests
exercise retention instead. File outputs use the ignored build directory.

The final ignored report is `tests/.bench_artifacts/goose-runtime.json` with an
incremental `.samples.json` checkpoint. Binaries, generated C, the collector copy
and the failing alignment diagnostic are under `goose-runtime-build/`.
Preliminary implementations/samples are retained separately in
`goose-runtime-initial/`, `goose-runtime-controls/` and
`goose-runtime-sanitized-controls/`. The tables above use only the final run;
they do not mix measurements across source versions. Artifacts are local and
are not guaranteed to exist in a fresh checkout.

These results support trying a bounded packed batch component where values stay
inside it for most of their lifetime. Keeping the current collector and object
identity machinery avoids a wholesale heap redesign. A production migration
would need compiler dispatch, escape/identity proofs, full semantics and
application-level measurements; none of those are claimed here. Pyib's existing
optimizer may already remove some intermediate allocations in real programs.
