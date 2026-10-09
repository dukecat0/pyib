# Architecture review and implementation handoff

Reviewed 2026-10-09 at `d18bd5c3a861a7a25cc6205e1d4061f9b701581d`.
The release binary tested has SHA-256
`44ad173ddeadb2f5238795b7abdb9c1ef1561c43ed543ff264e5de2b3257b448`.
The original review changed documentation only. The observations and reproductions
below preserve that review's baseline. The numbered implementation checkpoints
have now been completed to their specified initial scope; current results follow.

## Implementation results — 2026-10-09

Work started from `409e294cb34decdd2a00ab1b167142e53e1787ec`, which already
contained checkpoint 1's numeric contract. The remaining changes are in the
working tree. No value-ABI migration or broad compiler rewrite was introduced.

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
and NaN boxing remain conditional/later decisions in the original plan. They are
not remaining acceptance work for this initial sequence. Continue only from
new measurements and conservative proofs; retain negative benchmark results.

## Recommendation

Preserve the shared IR, C runtime and LLVM/ORC backend. Improve the contracts
between them: checked numeric operations, explicit retained references, typed
exception returns, and one authoritative set of analysis facts. Then specialize
dictionary values and eliminate allocations whose identity cannot be observed.

Start with the reproduced correctness failures below. They affect the same
interfaces that the next performance changes would rely on. A broad rewrite,
crate split or value-ABI migration would make these failures harder to isolate.

## Architecture at the original review

```text
Native source frontend ─┐
                       ├─ Program: shared IR + type/ownership analyses
CPython bytecode helper┘          │
                                 ▼
                      LLVM emission, verification, optimization
                                 │
                      Compiled(module, runtime linkage)
                         ┌───────┴────────┐
                         ▼                ▼
                     ORC JIT         .ll → clang → AOT
```

Useful existing modules to retain:

- `src/ir/program.rs`: one owner of whole-program lowering and inferred facts.
- `src/backend.rs`: LLVM context/module ownership and transfer into ORC.
- `src/runtime_api.rs`: shared runtime signatures, table declarations and ABI checks.
- `src/runtime.rs`: archive/bitcode selection carried with the compiled artifact.
- `src/ir/dict_updates.rs`: a narrow, conservative proof for reusing a lookup.
- Regions, generation-checked handles and the collector: complementary memory
  mechanisms, already covered by differential tests and memory ratchets.

The seams still expose too much implementation knowledge:

| Area | Evidence at the original review | Architectural consequence |
|---|---|---|
| Numeric semantics | `RuntimeValue` carries an f64 payload plus tag; `emit_numeric_conversion` casts to i32; integer guards also depend on bytecode-offset facts | A numeric tag does not establish exact representation or a valid conversion |
| Operator semantics | `BinOp::from_symbol` strips the in-place suffix; aliased list `+=` behaves like ordinary `+` | IR normalization loses an observable mutation before optimization begins |
| Retention and tracing | `escape.rs` assumes stdlib calls do not retain arguments; regex matches store their subjects in private C tables | Lifetime facts disagree across IR, regions and GC |
| Exception returns | `emit_exc_return` always constructs a tagged pair, but equality dispatch returns i1 | Generic propagation cannot safely serve every generated function |
| Effects | `Inst::can_raise`, mutation inference, ownership rules and codegen each maintain operation knowledge | An optimization cannot ask one reliable question about observable effects |
| Verification | `verify_func` checks definition existence, but explicitly lacks ordinary definition-before-use/dominance checks | Invalid facts may fail much later in codegen or LLVM |
| Analysis | Several separate fixed-point loops; outer program inference has an eight-round cap, tag inference a 64-round cap | Convergence status and invalidation need explicit contracts before adding more facts |
| Codegen | `ir_codegen.rs` is 8,394 lines and still routes many operations through a scratch operand stack | Type proofs and checked emission are repeatedly reconstructed |
| Frontends | `Loaded` contains bytecode-oriented `CodeUnit`s plus optional `SourceProgram` metadata | Both paths share IR but do not yet share all program declarations |

These are source observations, not measured costs in every case. In particular,
the analysis caps and verifier gaps are risks to address, not demonstrated
miscompilations from this review.

## Reproduced failures at the original review

The following were run against CPython 3.12 and the current release JIT.
Archive and bitcode JIT reproduce the first five rows and the in-place case;
`int([])` was tested with bytecode and source-only frontends. AOT also reproduces
the first six rows. The source frontend appropriately
refuses the dictionary/class/regex cases outside its subset.

| Case | CPython result | Current pyib result |
|---|---|---|
| `print(9007199254740993)` | `9007199254740993` | `9007199254740992`, successful exit, including source-only |
| `print(int(2147483648.0)); print(int(4294967295.0))` | The two integers unchanged | `0` and `0`, successful exit, including source-only |
| `d={"x":9007199254740991}; d["x"]=d["x"]+2; print(d["x"])` | `9007199254740993` | `9007199254740992`, successful exit |
| Raising `__eq__`, caught by its caller | `caught`, then `done` | LLVM verification failure: tagged-pair return inside an i1 function |
| Regex match retaining a temporary subject across a module loop | `a` | Stale/out-of-range string-handle error, normally and under GC stress |
| `print(int([]))` | `TypeError` | `0`, successful exit |
| `a=[1]; b=a; a += [2]; print(a,b)` | `[1, 2] [1, 2]` | `[1, 2] [1]`, in both JIT modes and source-only |

Exception reproduction:

```python
class Bomb:
    def __eq__(self, other):
        raise ValueError("boom")
x = Bomb()
y = Bomb()
try:
    z = x == y
except ValueError:
    print("caught")
print("done")
```

Retention reproduction:

```python
import re
m = re.search("a+", "a" + str(1))
for i in range(3):
    junk = str(i)
print(m.group())
```

The regex example succeeds if the loop is removed, or if its subject is also
kept in a module global. That supports a missing retained-reference/root edge.
`ReMatch.subject` holds a string handle, but `collect.c` has no MATCH/PATTERN
trace cases. The collector deliberately runs on its first eligible safepoint.
Separately, the stdlib retention assumption can also permit premature region
release; both mechanisms need regression coverage.

A raising `__add__` control was caught correctly. Do not generalize the equality
failure to every operator. Accessing `p.pattern` was refused during compilation,
so that attempted probe is not evidence of a dangling pattern-source read.

Evidence and reproducible probe sources are saved locally under
`tests/.bench_artifacts/architecture-review/`: `probes.json`, `gc-probes.json`,
`gc-controls.json`, `conversion-probe.json`, `inplace-probe.json`, and
`aot-probes.json`. These files
are ignored by Git; the examples above preserve the essential reproductions.

## Implementation order

Each numbered item is a reviewable checkpoint. Item 4 should be split into its
three substeps. Fixes in items 1–3 should remain narrow; introduce only the
contract needed by the bug, then consolidate those contracts in item 4.

### 1. Establish one checked numeric contract — first implementation task

**Files:** `src/compiler/calls.rs::emit_numeric_conversion`,
`src/compiler/ir_codegen.rs::emit_const`, `src/compiler/analysis.rs`,
`src/compiler/ops.rs`, `src/compiler/exceptions.rs::emit_integer_range_check`,
and both frontend constant-lowering paths.

1. Add regressions for the four numeric failures above before changing emission.
2. Validate the operand tag before unboxing it. A heap handle must never become
   a number just because its payload uses the same LLVM type. Unsupported
   conversion hooks must produce a named refusal, not a fabricated result.
3. Replace the i32 round trip in `int(float)` with checked truncation under the
   supported numeric domain. Exactly representable values above 2**31 must work.
   Handle NaN, infinities, negative values and signed zero explicitly.
4. Reject integer literals that cannot survive conversion to the current
   representation exactly. Check before narrowing, including nested constants
   and defaults; an already-rounded f64 cannot reveal the original integer.
5. Apply integer-result range checks when integral operands are established at
   runtime as well as statically. Dictionary/list reads must not bypass them.
   Do not confuse an `Int` type proof with a value-range proof.
6. Document and test the supported boundary at ±2**53. Keeping the existing
   conservative arithmetic limit is acceptable for this patch. Unsupported
   large-int operations may fail clearly; silently rounding them is not allowed.
   This patch does not promise arbitrary-precision Python integers.

**Exit criteria:** the integer-conversion examples match CPython; invalid types
raise appropriately or receive an explicit unsupported-operation diagnostic;
inexact large integers are rejected before a successful wrong result. Cover
constant, local, parameter, container and attribute operands; both frontends
where supported; AOT and both JIT linkage modes. Preserve ordinary float behavior.

### 2. Make retained references an explicit ownership contract

**Files:** `src/ir/escape.rs` around `CallStdlib`, `src/compiler/re_builtins.rs`,
`runtime/regex.c`, `runtime/collect.c`, `runtime/regions.c`,
`runtime/pyib_rt.h`, `src/runtime_api.rs`, `tests/memory_growth.py`.

1. Introduce semantic call metadata that can express “result retains argument
   N,” “result aliases argument N,” and “argument escapes to external storage.”
   Start with regex compilation/search and preserve conservative defaults for
   calls without a proven contract.
2. Make an escaping match keep its subject and pattern alive in escape analysis.
   Make tracing a live match visit both, and tracing a live pattern visit any
   retained source. Keeping everything globally rooted forever is not a fix.
3. Give private regex rows a complete lifecycle: trace, release, safe row reuse
   and stale-handle validation consistent with the existing runtime tables.
   Add region ownership only where the result and retained references are proven
   safe; keep the collector's current safepoint restrictions.
4. Extend the memory ratchet with discarded patterns/matches and with one live
   match amid churn. Audit other private stdlib tables for the same missing
   lifecycle, recording findings instead of silently widening this patch.

**Exit criteria:** temporary subjects survive through module loops, returns,
containers and GC stress; unused rows/buffers are reclaimed; retained matches
still work after other rows are recycled. Run direct runtime sanitizers as well
as compiler differential tests. Preserve lazy regex error timing. Add bounded
regex caching only after ownership is correct; a cache does not solve retention.

### 3. Preserve operator semantics and exception contracts

**3a — Make exception propagation respect the generated function's ABI.**

**Files:** `src/compiler/dunder.rs::emit_object_eq_function`,
`src/compiler/exceptions.rs::emit_exc_return` and `emit_propagation_check`,
`src/compiler/calls.rs`, `src/compiler/equality.rs`, `runtime/equal.c`,
and dictionary/set callers of equality.

1. Make the return convention explicit for generated helpers: tagged Python
   value, bool callback, integer entry status, and any other existing convention.
   The exception path must produce a value of that convention's LLVM type.
2. Keep the exception in flight across C callbacks. A bool failure sentinel is
   not a successful `False`: the caller must check the exception before using it.
3. Audit equality inside container comparisons and lookup operations. Once a
   callback raises, stop the operation before further comparisons or mutation;
   propagate to the caller's handler exactly once.
4. Audit `Inst::can_raise` against actual operator dispatch. Preserve the
   already-working `__add__` control while adding raising equality, nested
   containers, handler cleanup, and uncaught-error cases.

**Exit criteria:** the equality reproduction prints `caught` and `done`; LLVM
verification passes; an unhandled exception exits correctly; side effects after
the failing operation do not execute. Validate AOT and both JIT modes.

**3b — Preserve in-place operations in the IR.**
`src/ir/types.rs::BinOp::from_symbol` currently strips `=`. Both frontends need
to retain the operation's in-place intent rather than lowering it to ordinary
addition. Update `src/ir/lower.rs`, `src/frontend/lower.rs` and the corresponding
codegen path together. List `+=` must mutate the original list; ordinary `+`
must still create a new one. Preserve single evaluation of an augmented
assignment's receiver and index. Model supported `__iadd__`/fallback behavior
explicitly, and refuse unsupported cases by name instead of pretending they
are equivalent. Add alias, subscript/attribute target, side-effect and exception
tests. In-place operations are mutation barriers for lookup reuse and type facts
unless a later effect proof establishes otherwise. This substep must land before
expanding alias-sensitive specialization.

### 4. Make analysis facts a small, verified interface

**4a — Verify the IR contract actually consumed by codegen.**
`ir_codegen::lookup` requires values to be available in the current block;
successors receive values through block parameters. Enforce definition-before-use
and block-local availability in `src/ir/verify.rs`, including edge arguments,
ForIter's edge-specific result, exception transfers and generator resume values.
Do not accept an unrelated block's definition merely because its ID exists.
Introduce dominator analysis if a later pass deliberately permits cross-block
SSA uses. Add malformed-IR tests and run verification after each transforming pass.

**4b — Share semantic effects.**
Add a std-only effects module under `src/ir/`, consumed through `Program`.
It should answer: may raise, may terminate/trap, may invoke user code, may
allocate, may collect, which aliases may be mutated, which arguments are retained,
and whether a result is fresh or aliases/retains an input. Unknown calls must
invalidate the relevant facts. Distinguish allocation from collection and
catchable exceptions from process-terminating traps.

Start by migrating exception classification, stdlib retention and dictionary
lookup reuse. Then replace the remaining duplicate rules incrementally.
Maintain two related registries: language-operation contracts and C runtime
ABI/lifecycle contracts. A C signature alone cannot describe Python semantics.
Do not automatically translate “does not mutate this dictionary” into LLVM
`readonly` or `speculatable`; callbacks, error state, hash caches and traps matter.

**4c — Make convergence and invalidation observable.**
Have `Program` publish coherent finalized facts, with convergence status and
per-analysis counters. Separate unknown reachable values from unreachable code;
do not expose unfinished facts as proven types. If an iteration cap is reached,
fail closed for the affected specialization or widen safely. Test long call
chains, recursion, hidden callers, aliases and disagreement at joins. Replace
whole-program rescans with dependency/SCC worklists only after profiling shows
the cost; the first deliverable is a trustworthy result, not a new scheduler.

The store-by-load Cartesian union in `escape::Aliases::of` is a separate small
compile-time improvement: when both sets are nonempty, join all members through
one representative. Preserve current behavior when either set is empty and
compare equivalence classes, not representative IDs. Measure large generated
functions before claiming a startup benefit.

### 5. Specialize dictionary value reads and arithmetic

**Files:** `src/ir/tags.rs`, `src/ir/program.rs`, `src/ir/origin.rs`,
`src/ir/dict_updates.rs`, `src/compiler/dicts.rs`, `src/compiler/ir_codegen.rs`,
and the shared effects/numeric modules from previous steps.

The latest measured aggregation phase is 667 ms for default JIT versus 521 ms
for Codon. Lookup reuse removed the second probe; dictionary result tags still
remain unsettled. This is the next targeted performance experiment, not a
promised speedup.

1. Infer dictionary value facts by allocation/alias identity, not variable name
   or key type. Start with local dictionaries whose writes and escapes are
   visible. An empty dictionary seeds a fact; it does not prove any element type.
2. Join every supported write: item assignment, aliases, update/setdefault and
   calls. An unknown mutator or escaping dictionary loses the proof. Stage initial
   support by refusing specialization for unmodeled mutators.
3. Infer the `str → int` counts/totals loops only after their write facts converge.
   Specialize loads/arithmetic while retaining the existing tagged storage ABI,
   missing-key checks and numeric range checks. Type specialization must never
   remove a range check unless a separate range proof licenses it.
4. Emit these settled scalar operations directly from IR facts, avoiding the
   scratch operand stack. Keep generic checked operations available for unknown
   operands. Move one operation family at a time, not the entire emitter.
5. Only later replace the program-wide `has_objects` exclusion in lookup reuse
   with local effect proofs. Keep reuse within one block initially. Arbitrary
   callback effects invalidate entries; deletion can shift their indices.

**Exit criteria:** emitted IR shows the intended removal of tag dispatch in
proven homogeneous updates; mixed/aliased dictionaries and unknown calls retain
generic behavior. Differential tests cover mixed value types, bool/int/float
key equality, signed zero, absent keys, mutation and raising callbacks.
Benchmark against the correctness-fixed baseline, including dataset phases,
integer dictionaries, fresh string keys, objects and startup controls. Report a
negative result and stop if the safe specialization has no measurable benefit.

### 6. Improve startup through shared frontend metadata and measured work

**Files:** `src/main.rs`, `src/frontend.rs`, `src/frontend/{resolve,lower}.rs`,
`src/python_bridge.rs`, `src/ir/program.rs`, `src/compiler/entry.rs`,
`src/runtime.rs`, `src/jit.rs`, `tests/bench_jit.py`.

1. Add opt-in compiler phase timings: frontend, IR construction, each analysis,
   LLVM emission/optimization, runtime linking and ORC materialization. Record
   the selected frontend, fallback reason, target/optimization options and counts.
   Keep timing output separate from program stdout. Process wall time also
   includes loading before `main` and shutdown; do not mislabel the residual.
2. Snapshot compiler options once and pass them through a small options value,
   extending the already-correct single selection of runtime linkage.
3. Introduce frontend-neutral program declarations: symbols, globals, constants,
   class/function signatures, source locations and capability requirements.
   Both frontends supply them; IR/codegen consumers stop rescanning bytecode for
   facts. Preserve existing whole-program fallback until parity is established.
4. Widen native parsing one measured refusal at a time. Dictionary literals are
   a concrete current refusal; select the first small feature slice from the
   fallback profile rather than attempting all of Python or assuming the full
   dataset will immediately become source-supported.
5. Consider selective runtime bitcode only after measuring remaining call costs.
   Keep archive JIT as the baseline; wholesale runtime optimization previously
   lost on total launch time. Any prototype must account for all transitive
   helpers and preserve one definition of runtime state and the runtime ABI.

**Exit criteria:** source/bytecode parity on the expanded subset, precise refusals,
and a measured launch reduction without a correctness or meaningful execution
regression. Benchmarks must include unchanged source files: the existing timer
wrapper imports `time` and forces bytecode fallback. Reject a benchmark filter
that selects zero workloads; the current harness can save an empty “success.”

### 7. Remove proven-unobservable allocations and dispatch

After the above contracts are reliable, use escape and effect facts to scalarize
small nonescaping lists/tuples/objects and specialize monomorphic method calls.
The existing allocation benchmark's Codon loop was optimized away, so it is an
elimination experiment, not a direct allocator comparison. Start with one
constant-size shape and verify that allocation calls disappear from emitted IR.
Test aliases, identity observations, storage into containers, closures, exceptions
and generators before broadening the accepted shape. Objects/sorting/generators
remain candidates from the original Codon comparison; rerun those measurements
at this stage rather than treating historical ratios as current.

Keep exact i64 temporaries as a later, localized extension with checked conversion
at the tagged ABI. A universal NaN-boxed representation is a separate design
decision affecting handle generations, C signatures, hashing, printing, tracing,
containers and call returns. It is not required for the earlier optimizations.

## Verification and measurement contract for the next model

- Save a release baseline before each performance patch. Keep correctness-only
  fixes distinguishable from performance changes, including their overhead.
- First preserve the reproductions as tests of the desired behavior, not golden
  files asserting today's wrong answers. Use explicit diagnostic tests for the
  intentionally unsupported large-integer domain.
- Run Rust tests with `cargo test --release -- --test-threads=1`; runtime tests
  share global tables. Run `python3.12 tests/run_jit.py`, the affected differential
  fixtures, and `tests/unguarded_errors.py` for error-path changes.
- Before completing the sequence, run `tests/run_compare.py`,
  `tests/source_frontend.py`, `tests/fuzz_programs.py`, and relevant memory/runtime
  fuzzers. Record exercised/skipped counts, especially optional numpy/Tk coverage.
- Memory changes require GC stress, retained roots, cycles, row reuse and
  sanitizer checks. JIT is intentionally unavailable in sanitizer builds; use
  supported runtime/AOT sanitizer paths. Avoid accidentally replacing the
  release benchmark binary with a sanitizer build.
- New transformations need semantic differential tests and narrow emitted-IR
  assertions for the intended work removal. Timing is supporting evidence,
  not the correctness test.
- For performance: fresh processes, a warmup, at least seven measured samples,
  shuffled/interleaved before/after order, validated output, binary/source hashes
  and compiler flags. Run builds and correctness gates outside timed batches.
  Report execution, complete launch and compilation separately. Codon executable
  timing excludes its build; include build time when comparing compile-and-run.
- Keep a benchmark if it disproves a hypothesis. Do not remove checks, loosen
  semantics, retain data forever or change workload sizes to obtain a speedup.

## Original handoff prompt (completed)

> Read this plan and the current source at the listed symbols. Reproduce the
> numeric failures in item 1, preserve a baseline, and implement one checked
> numeric contract across both frontends and generic/specialized emission.
> Keep unsupported large integers explicit; do not introduce a new value ABI.
> Add regressions, verify AOT and both JIT modes, and report any performance
> cost of the correctness fix. Continue through the numbered checkpoints in
> dependency order, with each checkpoint independently reviewable and tested.
> Do not begin dictionary specialization before the required correctness and
> analysis contracts hold. Update this plan with results and newly discovered
> blockers rather than relying on old “P0 empty” or “no leaks known” statements.

The older `DESIGN.md` includes historical claims that there is no IR, no collector
or object model, and no reclamation; these no longer describe the code. `TODO.md`'s
empty P0 section also predates the reproductions here. Refresh those summaries
as the fixes land, preserving the existing historical measurements. Do not infer
that a broad rewrite is necessary from those stale descriptions.
