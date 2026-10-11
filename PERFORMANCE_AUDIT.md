# Benchmark audit — 2026-10-11

The strongest opportunities are function-local garbage reclamation and native
numeric operations inside container-heavy code. Raising LLVM optimization
levels did not produce a general improvement in this audit.

The initial investigation below used the unmodified compiler. Item 1 has since
been implemented; its results and remaining limits are recorded in the
implementation section. The other findings combine fresh generated LLVM with
diagnostic timing experiments, rather than sampled CPU profiles.

## Measurement context

- Checkout: `d2dba86`, initially clean. Used the existing release compiler;
  compiled fresh benchmark executables, without rebuilding the compiler.
- WSL2 Linux x86-64, AMD Ryzen 5 9600X; Clang 22.1.8, Python 3.12.3,
  Codon 0.19.6. These timings must not replace or be combined with results
  collected on a different machine or compiler build.
- Seven shuffled/interleaved fresh-process samples per configuration, after
  an initial correctness/warmup execution. Compilations were outside timing.
- Default AOT compared with `PYIB_MODULE_OPT=2 PYIB_CLANG_OPT=-O3` and Codon
  release. Other inherited `PYIB_*` variables were cleared.
- Raw wall-time samples, correctness results, compiler/source hashes, and one
  separate peak-RSS observation per executable:
  [results.json](tests/.bench_artifacts/audit-20261011/results.json).
  Driver: [audit.py](tests/.bench_artifacts/audit-20261011/audit.py).
- Separate execution measurements wrap unchanged benchmark bodies with
  `time.time()`, matching the existing benchmark harness's supported clock.
  These exclude process startup and final teardown, but include the script's
  printing. All four wrapped programs matched the original CPython output.
  [Samples](tests/.bench_artifacts/audit-20261011/execution.json),
  [driver](tests/.bench_artifacts/audit-20261011/execution.py).

## 1. Function-local garbage is the most concrete problem

At the audited baseline, `tests/benchmark_gc_scan.py:18` puts the allocation loop inside `main()`,
although its opening comments describe a module-level loop. In
`src/compiler/ir_codegen.rs:3083`, `safepoint_blocks` explicitly refuses every
non-module function. The fresh default benchmark IR contains no collector
safepoint or collection threshold. Escaping lists and slices accumulate.

That baseline row therefore does not measure GC scanning. Optimizing the
collector's SIMD tag scan cannot improve a program that never calls it.

For diagnosis, an isolated copy lifted the same loop body to module scope.
The compiler then emitted collector calls and the output remained identical.

| Default AOT diagnostic | Median wall time | Peak RSS |
|---|---:|---:|
| Original function-scoped loop | 136.45 ms | 468.57 MiB |
| Same body at module scope | 64.12 ms | 31.58 MiB |

That is 2.13x faster and about 15x lower peak memory. This is a source-shape
experiment, not a before/after compiler fix: changing scope also changes
lowering and region behavior, so it does not isolate collection cost alone.

Recommended work:

1. Preserve this function-scoped workload as an allocation/retention test and
   add a genuine collector workload with an assertion that collection occurs.
2. Establish live roots for function frames, including suspended callers,
   before permitting function-loop safepoints. Alternatively, improve escape
   and region ownership enough to reclaim these dead allocations safely.
3. Require flat memory growth, identical checksums, and GC-stress coverage.
   Removing the module-only guard without supplying roots is unsafe.

## 2. Native loop indices and list specialization

The sorting benchmark implements insertion sort; it does not call the
runtime's sorting library. Tuning `pyib_list_sort` will not help this row.

Fresh `sort_base.ll` retains double-valued `i` and `j`, floating-point-to-int
index conversions, negative-index handling, bounds checks, tag loads/stores,
and integer-domain guards. The specialized integer emitter is too narrow:

- `src/compiler/int_loops.rs:160` accepts `ForIter` range loops, not the
  benchmark's nested `while` loops.
- `src/compiler/int_specialize.rs:112` uses whole-function eligibility;
  its accepted instruction set excludes the `len()` call, and its return
  gate only permits int/bool, whereas `insertion_sort` returns a list.

Work toward mixed native/tagged SSA values or broader loop-local integer
lowering, so unsupported surrounding operations do not disqualify native
indices. Preserve homogeneous element facts through aliases; hoist buffer and
length loads only when mutation/effects prove them invariant, and remove
bounds checks only with a range proof. Mixed-type lists, negative indices,
mutation and exception behavior must retain the generic path.

## 3. Objects still allocate and traverse attribute tables

The object benchmark's comment about an attributes dictionary is obsolete:
the implementation already uses slots (`src/compiler/objects.rs:224`).
Fresh IR nevertheless retains `pyib_object_new` inside the loop, handle
conversion, slot-table indirection and field tags. Calls are already inlined
in this artifact, so another method-dispatch tweak is unlikely to address
the main remaining work.

`src/ir/scalarize.rs:10` only eliminates small, block-local sequences. It
does not replace object allocations with scalar fields across loop iterations.
Extend escape/identity analysis to suitable objects and carry their fields
through loop phis; materialize an object when identity or escape requires it.
Use `Point.shifted` as a motivating case, while testing aliases and observable
identity rather than assuming every new object can be eliminated.

The execution-only measurements expose gaps that startup hides:

| Execution-only median | pyib | Codon | pyib / Codon |
|---|---:|---:|---:|
| Insertion sort | 6.723 ms | 0.869 ms | 7.73x |
| Objects | 3.992 ms | 0.499 ms | 8.00x |
| Fibonacci | 284.081 ms | 180.704 ms | 1.57x |
| Dataset | 403.287 ms | 872.991 ms | 0.46x |

These are local diagnostic results, not reproductions of the supplied table.
For example, local sort wall times were 11.91 ms versus 21.70 ms, reversing
the execution-only ranking because startup dominates the Codon process.

## 4. Dataset: propagate types through escaping containers

The supplied dataset gap is about 251 ms. Locally, however, pyib wins this
workload, so the cross-machine ranking is not stable.

There is still visible avoidable work in the generated aggregation loop:
integer remainders use floating division/floor/multiply/subtract; dictionary
values carry tags and generic arithmetic branches, including string-concat
alternatives. `src/ir/dictionary.rs:10` invalidates homogeneous-value facts
when a dictionary escapes. The aggregate function returns its maps in a
tuple, so the existing experiment does not specialize them.

Use program-point-sensitive facts before escape or interprocedural container
summaries, retaining generic behavior after unknown mutations. Combine this
with native integer operations in mixed loops. Duplicate read/store dictionary
lookup removal is already implemented; the hot loop has one lookup per map
update, so proposing that optimization again would not address the gap.

## 5. Fibonacci: checked arithmetic blocks a previous transformation

The fresh recursive i64 function performs two recursive calls followed by
`llvm.sadd.with.overflow.i64` and the supported-integer-domain check. An older
saved artifact has an accumulator loop and one recursive call per iteration;
its addition lacks the current check. The post-addition failure path prevents
that old accumulator transformation from applying directly.

Investigate range proofs or a semantics-preserving checked-recursion
transformation. Do not recover the old speed by deleting overflow checks:
the current numeric contract deliberately rejects out-of-domain arithmetic.
This work is less broadly useful than mixed native/tagged lowering.

## Controls and benchmarking corrections

Using module O2 plus Clang O3 changed default wall-time medians as follows:
dataset 424.54 to 431.86 ms; sort 11.91 to 12.13 ms; objects 9.10 to 9.28 ms;
fib 292.05 to 298.55 ms; function-scoped allocation 136.45 to 129.88 ms.
Small differences should not be interpreted as established regressions, but
this does not support a global optimization-level change. The module-scoped
allocation diagnostic improved more, from 64.12 to 51.61 ms.

The float `!` is an exact-output disagreement in `tests/bench_compare.py`.
Locally CPython and pyib print `-99994980062905.77`; Codon prints `-9.9995e+13`.
Using the existing `bench_jit.py` integer-checksum expression, all three print
`99994 980062905 98`. That check supports a formatting explanation for this
workload; the original exact-stdout mismatch should remain visible.

Prioritize function-local reclamation, then list/native-loop lowering and
object allocation elimination. Use the dataset to test broader type-fact
propagation. Keep correctness gates, execution time and peak memory beside
wall time when judging each change.

## Item 1 implementation and validation

The compiler now emits collection safepoints in eligible allocating function
loops. A direct static module call preserves the caller's live expressions,
successor edge arguments and local slots; the callee spills its local slots
and loop-header values when collection is due. Persistent caller roots survive
multiple collections. Normal returns, exceptional returns and handler landing
pads restore the root scope; generic functions and native i64 variants restore
function depth. Programs without eligible function loops avoid this machinery.

Nested calls, generator steps, dynamic calls without a rooted direct caller,
and optimized `enumerate`/`zip` frames remain excluded from function collection.
The latter retain source lists outside ordinary SSA values and need a separate
rooting proof. This is a conservative first implementation, not full stack-root
enumeration. Existing regions and registered runtime roots remain protected.

List constructors now count recycled rows toward the collection trigger too.
A recycled id still needs element buffers. Counting only fresh ids caused
the list-table watermark to grow between collections with a constant live
set; the first implementation reduced memory substantially but still failed
the new growth ceiling. Other tables retain their existing fresh-row counters.

Validation passed:

- 183 differential programs, normally and with GC stress; the million-entry
  string-key workload runs at full size normally and at 2,000 entries under
  stress, where scanning a growing map every iteration would otherwise be
  quadratic.
- 215 Rust compiler/runtime unit tests, the complete fuzz and architecture
  suites, and AOT/native-archive JIT/bitcode JIT parity checks.
- Collector C regressions with ASan/UBSan normally and under GC stress,
  including persistent roots, nesting, root restoration and recycled-list
  accounting. Native equality callbacks also drop the last ordinary owners
  of comparison lists held in C registers; collection must stay suppressed.
- An emitted-IR regression proves that the original function-scoped GC
  benchmark contains collector calls with the optimization enabled and
  contains none with `PYIB_DISABLE_NEW_OPTIMIZATIONS=1`.
- All 27 memory-growth shapes meet their existing ceilings plus the new
  5.0 B/iteration ceiling for conditional list retention in a function.
  Its peaks are 2,548, 2,520, 2,444, 2,540, 2,472 and 2,548 KiB at 50k,
  100k, 200k, 400k, 800k and 1.6M iterations: effectively a plateau.

Final timing uses seven shuffled/interleaved fresh-process samples per mode,
after correctness/warmup, with three separate peak-RSS runs per executable.
The benchmark bodies and default optimization levels are unchanged. The
preserved original compiler and the new compiler both compile fresh binaries;
the new compiler also supplies an optimization-disabled control for the GC
benchmark. Raw samples, hashes and checksums are in
[results.json](tests/.bench_artifacts/audit-implementation/results.json);
the reproducible driver is [measure.py](tests/.bench_artifacts/audit-implementation/measure.py).

| Unchanged GC benchmark | Median wall time | Median peak RSS |
|---|---:|---:|
| Original compiler | 122.58 ms | 467.93 MiB |
| New compiler | 54.23 ms | 3.05 MiB |
| New compiler, new optimizations disabled | 119.12 ms | 468.31 MiB |

The implemented change is **2.26x faster with 153x lower peak RSS** on this
machine. All modes print `512 940009 2021734400`. Unlike the earlier diagnostic,
this comparison preserves the original function-scoped benchmark body.

| Other benchmark | Before (ms) | After (ms) |
|---|---:|---:|
| Allocation | 4.35 | 4.61 |
| Dataset | 425.62 | 417.98 |
| Dictionary | 10.47 | 10.86 |
| Float | 30.39 | 30.49 |
| Generators | 11.54 | 11.70 |
| Knapsack | 6.10 | 6.02 |
| N queens | 13.54 | 13.89 |
| Objects | 9.06 | 9.02 |
| Sort | 11.72 | 11.70 |
| String keys | 247.00 | 242.17 |
| Strings | 11.18 | 11.37 |
| Fibonacci | 289.38 | 288.18 |

These samples establish the GC improvement, not a broad speedup. Small changes
in other workloads include increases as well as decreases; fresh-process timing
contains startup and teardown, especially for the shortest rows. The additional
frame/eligibility checks deserve monitoring in allocation-heavy programs with
nested calls. Items 2–5 remain open; mixed native/tagged list-loop lowering is
the next performance task.
