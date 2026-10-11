# Architecture implementation results — 2026-10-09

Reviewed 2026-10-09 at `d18bd5c3a861a7a25cc6205e1d4061f9b701581d`.
The release binary tested has SHA-256
`44ad173ddeadb2f5238795b7abdb9c1ef1561c43ed543ff264e5de2b3257b448`.
This is a historical implementation and measurement record. The checkpoints
were completed to their initial scope on 2026-10-09. Open follow-ups are tracked
in TODO.md; verification counts and measurements below describe that release.

## Implementation results — 2026-10-09

Work started from `409e294cb34decdd2a00ab1b167142e53e1787ec`, which already
contained checkpoint 1's numeric contract. The results below describe that
implementation. No value-ABI migration or broad compiler rewrite was introduced.

| Checkpoint | Implemented result | Deliberate boundary |
|---|---|---|
| 1: checked numeric contract | Existing checked f64 integer semantics revalidated across both frontends, AOT, archive JIT and bitcode JIT | Exact large constants remain distinguished from unsupported arithmetic beyond 2**53; no universal i64 representation |
| 2: regex lifecycle | Pattern/Match generation-checked rows, begin/trace/sweep hooks, retained string/pattern edges, buffer release and recycling | No regex cache; other private-table audit findings recorded separately |
| 3a: exceptions | Explicit tagged/bool/entry/numeric/void return conventions; pending-exception checks across equality, lookup and mutation callbacks | The subset still distinguishes catchable exceptions from named terminating refusals |
| 3b: in-place intent | Both IR frontends preserve the operator; list += and four set operators mutate aliases; supported object in-place methods precede ordinary fallback | Unsupported list/array operations and operands are named refusals; NotImplemented dispatch is outside the supported subset |
| 4a: verifier | Block-local definition-before-use, edge/handler availability, post-degen and post-scalarization verification | No cross-block SSA without explicit parameters; no dominator-based relaxation |
| 4b: effects | Std-only language contracts, Program access, runtime ABI/private-lifecycle registry, exception classification, retention and lookup-barrier consumers | Remaining duplicate rules migrate incrementally; effects do not create LLVM purity attributes |
| 4c: analysis | Finalized reachable facts, fail-closed caps, whole-program/per-unit counters, phase/analysis telemetry, linear representative-based local alias union | Rescans remain; no unmeasured SCC/worklist or alias-startup speedup claim |
| 5: dictionary experiment | Allocation/alias facts join visible writes; direct scalar reads and Add/Sub/Mul retain missing-key and integer-range checks | Unknown calls, escapes, iteration and unmodeled update/setdefault invalidate proofs; program-wide has_objects reuse exclusion remains |
| 6: startup/metadata | Options snapshot across retries; shared declarations; opt-in phase timings; source dictionary literals; unchanged-source timing and empty-filter refusal | Whole-program source fallback remains; no selective runtime-bitcode prototype without evidence |
| 7: first elimination shape | At most eight block-local list/tuple elements, constant valid reads/len, unobserved identity; exact constructor origins enable direct instance-method calls | Identity, storage, closures, mutation, cross-block uses and generator frames exclude scalarization; no object scalarization/i64/NaN boxing |

Mutable sets and frozensets share a tag/table. In-place set algebra checks
frozenness: mutable rows retain identity; immutable receivers return fresh rows.
Region tracking compares the resulting handle with its receiver so borrowed rows
are not freed twice. Alias/GC regressions and a function-scoped churn ratchet
cover both cases.

The language effect defaults conservatively include arbitrary callback mutation.
Lookup reuse retains its separate program-wide object exclusion, so its arithmetic
exception is restricted to builtin operations. Private lifecycle contracts are
checked against the runtime header and collector hooks.

Regression files are `tests/architecture_contracts.py`,
`tests/architecture_analysis.py`, `tests/source_dict_literals.py` and
`tests/architecture_checks.py`. The latter asserts work removal in emitted IR,
not timing: allocation/dispatch remain in the disabled-optimization control,
and disappear only for the accepted proofs. It also checks a 100-function chain,
uncaught equality, checked dictionary overflow and named mutable-operator refusals.

### Verification record

Release verification uses LLVM/clang 22.1.8 in WSL Linux, Python 3.12,
NumPy 2.5.2, Tcl/Tk headers and readline. The final transcript is
`target/architecture-compare-final.log`; direct sanitizer output is in
`target/architecture-gc-sanitizer.log`. Runtime tests share global tables and
therefore run with `--test-threads=1`.

The first full comparison run matched all 180 fixed fixtures, exercised NumPy
(80,705 array observations over 3,006 programs and 30,033 repr cases), and
matched 117/120 generated programs with three explicit refusals. Regex churn
and one retained match stayed flat through 1.6M iterations. A real-display WSLg
Tk run failed the headless memory ceiling at 75.6 B/widget. The test now explicitly
clears DISPLAY for its documented headless shape: that rerun passed all 25 shapes,
with Tk at 12.0 B/widget. The real-window result has not been relabeled or discarded.

The current Rust suite passes 215 tests. Direct ASan/UBSan runtime checks pass
normally and under GC stress, including regex retained strings, row recycling,
stale handles, cycles and allocation failure. JIT, source-only differential,
error-path and emitted-IR checks are rerun by the full comparison harness.
The external Codon corpus matches 12/13 programs; `go` is explicitly refused
because its integer constant is outside the exact payload contract. This is
recorded coverage, rather than a silently skipped or rounded result.

The final complete comparison run exits 0: 180/180 fixed fixtures, 42 architecture
checks (all four optional NumPy refusal cases exercised), 26/26 allocation shapes,
13 JIT regression groups, 117/120 generated programs with three refusals,
and 29/180 source-only programs with 151 placed refusals. Final regex slopes
were 0.1 B/iteration against 5 B ceilings; function-scoped frozen-set rebinding
was flat. Headless Tk was 12.4 B/widget. `git diff --check`, Python syntax checks
and formatting of the new Rust modules pass. Two final Rust changes after this
suite corrected comments only; the measured release was rebuilt afterward.

### Measurement protocol and follow-up decisions

`PYIB_TIMINGS=1` writes JSON records prefixed `pyib-timing ` to stderr.
Records include frontend/fallback, target/options/counts, IR construction,
individual analyses and their iterations/caps, LLVM emission/optimization,
runtime linking and ORC materialization. Nested phases are cumulative and must
not be added together as process wall time. Loading before main and shutdown
remain part of launch wall time, not attributed compilation phases.

`PYIB_DISABLE_NEW_OPTIMIZATIONS=1` disables the new dictionary/scalar/method
experiments while preserving all correctness fixes. This provides a same-binary,
correctness-fixed control. It is not the pre-fix release baseline. The benchmark
records binary and compiler-source hashes (including uncommitted files), workload
hashes, expected output, flags, platform and every compiler timing sample.

Reproduce the paired batches with:

```sh
python3.12 tests/bench_jit.py --modes jit,jit-generic --runs 7 --warmup 1 --compiler-timings --output tests/.bench_artifacts/architecture-review/paired.json
python3.12 tests/bench_jit.py --modes jit,jit-generic --runs 7 --warmup 1 --compiler-timings --unmodified --output tests/.bench_artifacts/architecture-review/unchanged.json
python3.12 tests/bench_frontend.py
```

Builds and correctness gates run outside the final timed batches. Commands are
shuffled/interleaved; every accepted sample matches CPython stdout. The unchanged
batch measures complete launch only. A timer wrapper imports time and selects
bytecode fallback, so it must not stand in for native-source startup.

The initial safe dictionary scope does not specialize the dataset's returned
maps or the integer benchmark's iterated map. Its generic result is retained;
no broader escape relaxation is justified by those timings. Allocation
elimination is observable in the accepted sequence benchmark. Detailed final
medians and compilation phases are recorded with the benchmark artifacts below.

### Final seven-sample medians

Release SHA-256: `597bb3db58814e858a2a745568236212807f35f1ba6bfd1d5d79098e80a6fdc3`.
Compiler-source SHA-256: `d674357cdc1ddc6e6c3bef3f8b751cb17cccfc162d946068434177769cb1026d`.
All columns below are milliseconds; the execution timer excludes compilation.
Codon is a prebuilt release executable; its build seconds are saved separately.
The float control uses the harness's recorded integer-checksum rewrite with
Codon, preserving the arithmetic loop.

| Workload | Disabled execution | Enabled execution | Codon execution | Disabled launch | Enabled launch |
|---|---:|---:|---:|---:|---:|
| Integer dictionaries | 7.692 | 7.377 | 1.483 | 494.489 | 485.446 |
| Sequence allocation | 5.246 | 0.254 | 0.036 | 485.148 | 463.220 |
| Strings | 10.330 | 10.276 | 18.912 | 477.898 | 477.098 |
| Objects | 5.941 | 5.667 | 0.516 | 488.783 | 481.246 |
| Generators | 10.561 | 9.699 | 2.181 | 482.367 | 481.930 |
| Dataset | 578.395 | 566.063 | 986.743 | 1092.236 | 1085.427 |
| Fresh string keys | 483.585 | 484.169 | 743.041 | 955.979 | 983.799 |
| Sorting | 6.537 | 6.841 | 0.912 | 480.693 | 482.460 |

Sequence elimination removes the allocation calls in emitted IR and cuts this
accepted shape's execution about 20.7x. Codon's loop is also an elimination
case, so this is not an allocator throughput comparison. Fresh-key and sorting
controls show no improvement (sorting execution is about 4.7% slower in this
batch). No broader optimization was attempted to turn those controls into wins.
An eleven-sample sorting repeat measured 6.949 ms disabled versus 6.684 ms
enabled (launch 515.195 versus 507.080 ms). The direction reversed, so no
reliable sorting improvement or regression is established; both batches remain
in the artifacts.

Unchanged source launch differs from the timer wrapper. Dataset launch was
1088.811 ms disabled versus 1095.480 ms enabled; the two dataset batches disagree
on the sign of a small launch change. There is no overall dataset launch-speedup
claim. Integer-dictionary unchanged launch was 475.376 versus 484.165 ms;
unchanged sequence-allocation launch was 212.142 versus 206.585 ms.

The newly accepted unchanged dictionary-literal fixture measured 214.813 ms
source-only versus 455.556 ms forced bytecode, on the same binary: a 52.8% launch
reduction for that small frontend slice. This does not show a speedup from moving
declaration scans alone, and the full dataset still selects bytecode fallback.
`dictionary-startup.json` saves all samples and compiler records.

Compilation is reported separately. In the unchanged dataset, enabled medians
were: frontend 316.504 ms, IR plus analyses 7.242 ms, LLVM emission 6.562 ms,
LLVM optimization 34.592 ms, ORC runtime linking 25.029 ms and materialization
29.651 ms. Dictionary-value analysis itself was 0.029 ms. The remaining wall
time includes execution, uninstrumented driver work, loading and shutdown.
No residual is labeled as an analysis or compiler phase.

`paired.json`, `unchanged.json`, `string-keys.json`, `sorting.json`, `sorting-repeat.json` and
`dictionary-startup.json` under `tests/.bench_artifacts/architecture-review/`
preserve validated raw samples, flags, hashes and build times. Keep these negative
controls and the conservative invalidations. Selective bitcode and broader
dictionary escape proofs have not been justified by this experiment.

### Recorded follow-ups, outside this staged implementation

Readline's retained completer/startup/pre-input callbacks need registered roots
and replacement/removal lifecycle tests. Tcl callback closures currently lose
their environment when reduced to a function index. These findings are in
TODO.md/MEMORY.md, as checkpoint 2 explicitly required an audit without silently
widening the regex patch. Investigate real-display Tk memory against the same
CPython/library control separately from the passing headless ratchet.

Selective bitcode, SCC scheduling, broader scalarization, exact i64 temporaries
and NaN boxing were deferred beyond this implementation. Revisit them only from
new measurements and conservative proofs; retain negative benchmark results.
