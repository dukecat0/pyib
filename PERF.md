# Performance: two measured gaps against Codon

Two places pyib is 30x slower than Codon on `tests/codon_compare.py`'s corpus,
both isolated by experiment.

**Neither is the tagged-double representation.** That matters, because the
representation is what gets assumed to be the cost:
`src/compiler/int_specialize.rs` measured it at **1.72x** on `fib`, which is real
and is not a 30x gap. These are.

Both mechanisms are now established — finding 1 by reading the emitted IR,
finding 2 by a profiler after two IR-only attempts got it wrong. **How finding 2
was got wrong is recorded with it**, because the mistake generalises: allocation
performed by the *runtime* never appears in the caller's IR.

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

`python3.12 tests/codon_compare.py`, then grep the emitted `.ll`: a
module-body loop that cannot allocate should contain no `@pyib_gc_safepoint`.

**Assert on the IR, not the timing.** This is the kind of regression a timing
test reports as noise.

---

## Finding 2 — `enumerate` allocates a list and a tuple per element

`spectral_norm`'s hot path: `for j, u_j in enumerate(u)`.

| version | time |
|---|---|
| baseline | **0.33s** |
| `len(list(u))` copy removed | 0.31s (6% — small, real, separate) |
| `enumerate` → `for j in range(len(u))` + `u[j]` | **0.01s** (91%) |

**Mechanism, established by profiler and confirmed in the source.**
`macOS sample` on the running binary:

```
    205  py_fn___main___eval_times_u      <- the hot frame (part_* is inlined into it)
     15  pyib_list_append
     13  pyib_list_reserve
      9  _realloc
      8  _malloc_zone_realloc
      7  _platform_memmove
      5  list_fresh_row
      1  pyib_enumerate
```

Roughly 60 of ~215 samples are allocation churn. `pyib_enumerate` in
`runtime/builtins.c` is why:

```c
double out = pyib_list_new();
for (int32_t i = 0; i < length; i++) {
    double pair = pyib_list_new();                     /* a tuple per element */
    pyib_list_append(pair, (double)i, PYIB_TAG_INT);
    pyib_list_append(pair, element, element_tag);
    pyib_list_append(out, pair, PYIB_TAG_TUPLE);
}
```

For `u` of 260 elements that is **261 list allocations and 780 appends per
call**, and the function is called ~260 times per pass. `zip` next door has the
same shape.

### How this was got wrong twice, because the method generalises

An earlier pass concluded "not enumerate" by counting `pyib_list_new` inside the
*caller's* emitted IR, finding eight and noting they all sat in cold
`index_bad*` blocks. Both observations were true and the conclusion was wrong:
**the allocation is inside a runtime C function, so it never appears in the
caller's IR at all.**

Counting calls in emitted IR can only find allocation the *compiler* emits. For
allocation the *runtime* performs, the IR shows a single opaque call and nothing
else. Profile first; read the runtime function second; reason about the IR last.

### The fix

`for i, x in enumerate(xs)` used **directly as a `for` target** — overwhelmingly
the common spelling — should lower to an index loop with no list and no tuples.
The same applies to `zip(xs, ys)` in a `for` target, and to `reversed`.

Where the result is not consumed directly by a `for`, keep building the list:
that is the case the `Tag::List` return exists for.

### Verify

`python3.12 tests/codon_compare.py` for the number, and a profile to confirm the
`pyib_list_append` / `realloc` samples are gone rather than merely smaller.

**Implemented.** The rewrite lives in codegen, `enumerate_index_loops` in
`src/compiler/ir_codegen.rs`, and it is three checked facts rather than one
lowering rule, because the third is what makes it safe:

1. the call's result is read by exactly one instruction and that instruction is
   a `GetIter` — `list(enumerate(xs))` and a stored result keep the
   materialised list;
2. that iterator drives a plain `for`, not a `yield from` — delegation hands
   the *tuple* to the caller;
3. the loop element is read by exactly the two constant subscripts an
   `UNPACK_SEQUENCE 2` lowers to — a single-target `for pair in enumerate(xs)`
   wants the tuple itself, and keeps the materialised list.

When all three hold, the call is never emitted. The loop's element becomes the
counter the loop is already stepping (tagged `Int`), and the body's unpacking
subscripts read the source lists with it — `xs[index]`, and for `zip` each
position its own source, truncated to the shorter by clamping the iterator's
end bound at `GetIter`. **Correctness rests on one existing fact**: every source
the builtin accepts reaches the call already materialised to a list
(`walks_a_sequence` converts a string, a range, a set and a generator; a list
or tuple passes through), so indexing that list is what `pyib_enumerate` would
have built, element for element.

A **generator** is refused outright: its body is re-entered from the resume
switch without running the block that built the call, so a converted source
would be read on a path that never produced it (`range_sequences.py`'s
`enumerate` inside `pf` is exactly that shape, and LLVM's dominance check
caught it). Spilling the source to a frame slot the way `degen` does for
iterators would admit the shape again.

Measured on `tests/codon_compare.py`'s corpus (this machine, so not comparable
to the table at the top): **spectral_norm 286.3ms → 65.6ms**, against Codon at
34.1ms — `vs codon` moves from **0.07x to 0.52x**, and the emitted `.ll` for
the benchmark contains no `pyib_enumerate` and no `pyib_zip2`. `tests/
enumerate_index_loops.py` pins the shapes: mixed-type elements, both zip
truncation directions, single-target `for pair`, `list(enumerate(...))`,
nested loops, the same function twice, and the generator refusals.

---

## Sequencing

**Findings 1 and 2 are done.** 1's cause was provable from the IR, which is why
it was cheap. 2 needed a profiler, and its fix is the three checked facts above.

Neither is urgent by `TODO.md`'s ordering rule — a slow correct answer beats a
fast wrong one — but both are large, cheap and bounded, which most performance
work is not.

---

## What else is available, measured

The Codon table after finding 1 landed:

```
program        cpython     pyib   codon  vs cpython  vs codon
spectral_norm  775.5ms  286.3ms  19.6ms       2.71x     0.07x
sum              3.40s   73.6ms  20.0ms      46.13x     0.27x
binary_trees   127.0ms   20.3ms       -       6.25x         -
primes         509.3ms   20.1ms  37.8ms      25.33x     1.88x
fannkuch        76.5ms   10.1ms  20.2ms       7.60x     2.00x
word_count      38.9ms    5.2ms  20.2ms       7.42x     3.86x
set_partition   39.2ms    5.0ms  20.3ms       7.91x     4.09x
float           39.8ms    4.9ms  20.0ms       8.13x     4.09x
taq             39.5ms    4.9ms  20.0ms       8.15x     4.13x
```

**pyib is already faster than Codon on six of nine.** Codon's floor is ~20 ms of
its own startup, so those six are "both fast, pyib starts quicker" rather than a
compiler win — but they are not where work is owed.

**Two benchmarks carry the whole remaining gap**, and they are the two findings
above: `spectral_norm` at 0.07x and `sum` at 0.27x. Nothing else is below 1x.

### The next lever after finding 2: widen the native-integer subset

`int_specialize.rs` emits an i64 variant of a function whose every value is
provably a Python `int`, worth **1.72x** where it fires. Measured reach on the
corpus, by looking for `py_fn_*_i64` symbols in each `.ll`:

| benchmark | i64 variant |
|---|---|
| `primes` | **yes** — `py_fn___main___is_prime_i64` |
| `fannkuch`, `spectral_norm`, `float`, `sum`, `binary_trees`, `set_partition`, `word_count` | no |

**One of eight.** And `primes` is the benchmark that beats Codon by the largest
margin of the compute-bound ones, which is the argument for widening the subset
rather than a coincidence.

Note the counting trap: a variant that gets **inlined** leaves no `define` line,
only mangled block labels like `py_fn___main___is_prime_i64.exit.i`. Grep for
the symbol, not for `define`.

What the subset excludes today is listed at the top of
`src/compiler/int_specialize.rs`. The candidates worth measuring first, in the
order they appear in real code: a `while` loop (only `for i in range(...)` is
admitted), arithmetic on an element read out of a list (blocked because a list's
element type does not survive a parameter boundary), and any block with an
exception handler.

Each is a separate measurement before it is a change: widen one, re-run
`codon_compare.py`, keep it if the number moves.

## What stays out of scope

- The six remaining `pyib_deep_equal` calls from the native-integer work: 72 ms
  on one benchmark.
- numpy fusion — `a * b + c` in one loop where numpy allocates two temporaries.
  `NUMPY.md` has it.

Both wait until the correctness list in `TODO.md` is empty.
