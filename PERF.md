# Performance: two measured gaps against Codon

Two places pyib is 30x slower than Codon on `tests/codon_compare.py`'s corpus,
both isolated by experiment.

**Neither is the tagged-double representation.** That matters, because the
representation is what gets assumed to be the cost:
`src/compiler/int_specialize.rs` measured it at **1.72x** on `fib`, which is real
and is not a 30x gap. These are.

Finding 1's mechanism is established. **Finding 2's is not, and this file says
so** — two plausible explanations were checked and are wrong, and both are
recorded below so nobody spends that hour again.

Reproduce both:

```bash
cargo build --release
python3.12 tests/codon_compare.py
```

`codon_compare.py` times every benchmark that matches after the coverage pass —
median over `PYIB_BENCH_RUNS` runs (default 3), serial, with a Codon column
when Codon is installed. The table below is its output for the two hot ones.
The `isolate.py` probes this file used to cite were throwaway scripts, not part
of the repo.

The starting point, from the Codon harness:

```
program        cpython     pyib   codon  vs cpython  vs codon
spectral_norm    1.11s  364.9ms  21.5ms       3.04x     0.06x
sum              3.66s  245.2ms   7.4ms      14.93x     0.03x
```

---

## Finding 1 — a safepoint is emitted into loops that cannot allocate

**Implemented.** `safepoint_blocks` now drops the safepoint from a module-body
loop whose body contains no allocation site and calls nothing that allocates —
checked instruction by instruction against the tag lattice, so a `Bin` that
concatenates strings, a `Subscript` of a string, set/array algebra, a range
construction and every call but a proved-non-allocating builtin keep the
safepoint. `sum`'s loop drops it, the `.ll` shows no `@pyib_gc_safepoint`, and
the loop LLVM previously could not see is folded/promoted the way the function
version already was. Measured on `tests/codon_compare.py`'s `sum`: ~0.34s to
~0.05s. The six allocating loops in `tests/collector_roots.py` keep their
safepoints and still pass under `PYIB_GC_STRESS=1`, as does the whole suite.

`sum` is a module-level `for k in range(50000000): total = total + k`.

| | |
|---|---|
| pyib, module level | **0.32s** |
| the same loop inside a function | **0.00s** |
| Codon | 0.0074s |

Same program, same answer (`1249999975000000`). The function version's loop is
**gone** — LLVM folds it to a constant. That is also what Codon does, and why
7.4 ms is process startup rather than 50M iterations.

**pyib already emits that code.** It cannot at module level, because
`safepoint_blocks` in `src/compiler/ir_codegen.rs` puts a safepoint at every
module-body loop header, and the body then contains:

```llvm
%fadd.i = fadd double ...                    ; the add
%4 = tail call double @llvm.fabs.f64(...)    ; the 2^53 range check
store double %fadd.i, ptr @pyib_g___main___total
tail call void @pyib_gc_root_push(...)       ; opaque
tail call void @pyib_gc_safepoint()          ; opaque
```

Two opaque calls per iteration. LLVM cannot fold, hoist or vectorise across
them. Measured separately, two *empty* opaque calls over 50M iterations cost
~0.04s in C — so most of the loss is the blocked optimisation plus the real work
inside `pyib_gc_root_push`, not call overhead alone.

### The fix is provable, not heuristic

This loop allocates nothing, so `pyib_gc_allocated` never rises, so the
safepoint can never collect. **It is pure cost with zero possible benefit.**

Omit the safepoint where the loop body contains no allocation site and calls
nothing that allocates. The IR knows both.

Weaker fallback for loops where allocation *is* possible: inline the threshold
test (`pyib_gc_allocated >= pyib_gc_threshold`) and call only when it fires,
turning two unconditional calls into a load, a compare and a cold branch.

### Verify

`python3.12 tests/perf_probes/isolate.py`, then grep the emitted `.ll`: a
module-body loop that cannot allocate should contain no `@pyib_gc_safepoint`.

**Assert on the IR, not the timing.** This is the kind of regression a timing
test reports as noise.

---

## Finding 2 — `enumerate` in a `for` target costs 9-31x, mechanism unknown

`spectral_norm`'s hot function: `for j, u_j in enumerate(u)`.

| version | time |
|---|---|
| baseline | **0.33s** |
| `len(list(u))` copy removed | 0.31s (6% — small, real, separate) |
| `enumerate` → `for j in range(len(u))` + `u[j]` | **0.01s** (91%) |

Same answer. Reproduced standalone at 9x by `tests/perf_probes/isolate.py`.

### What is wrong, so it is not tried again

**Not "enumerate builds a list of tuples."** The hot function's eight
`pyib_list_new` / `pyib_list_append` pairs all sit in blocks named `index_bad*`
— cold `IndexError` construction paths that never execute. Counting runtime
calls in a function without checking which *basic block* they are in is what
produced that wrong answer.

**Not the tuple-unpacked parameter.** `def part(i_u): i, u = i_u` followed by
`enumerate(u)` emits no allocation at all when the function is called directly.

### What does reproduce it

The function must be called **through a value** — `func((i, u))`, as
`eval_times_u` does — rather than by name. That disables parameter-type
inference: `infer_parameter_types` in `src/compiler/specialize.rs` only refines
functions whose call sites it can enumerate, and a value call is not one.

But the two variants' emitted calls differ only in cold error paths, so **where
the 9x actually goes is still unidentified.**

### Next step is a profiler, not another guess

`samply` or `perf` on `isolate.py`'s `sn_enumerate` binary names the hot symbol
in minutes. Only then is it worth choosing between a lazy `enumerate` lowering,
better tag flow through value calls, or something else.

---

## Sequencing

**Finding 1 is done; finding 2 remains.** 1's cause was known and provable,
which is why it was cheap; 2 is a reproducible measurement with an unidentified
cause, and still needs the profiler its section points at.

Neither is urgent by `TODO.md`'s ordering rule — a slow correct answer beats a
fast wrong one — but both are large, cheap and bounded, which most performance
work is not.

## What stays out of scope

- The six remaining `pyib_deep_equal` calls from the native-integer work: 72 ms
  on one benchmark.
- numpy fusion — `a * b + c` in one loop where numpy allocates two temporaries.
  `NUMPY.md` has it.

Both wait until the correctness list in `TODO.md` is empty.
