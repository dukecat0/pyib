# Performance: five measured gaps, and how each was found

Five places pyib was much slower than it needed to be, each isolated by
experiment before it was changed. The first two came from the Codon corpus,
where pyib was 30x behind; the next two came from asking a different question
of the *same* corpus tests/ already had — not "where is pyib slower than Codon"
but **"where is pyib barely faster than CPython"**, which turned out to point
somewhere else entirely. The fifth came from a third question, asked of the
three-way table `tests/bench_compare.py` prints: **which benchmarks does pyib
lose to Codon, and what do they have in common?** All six of them allocate in
their hot loop, and none of the ones pyib wins does.

**None of the five is the tagged-double representation.** That matters, because
the representation is what gets assumed to be the cost:
`src/compiler/int_specialize.rs` measured it at **1.72x** on `fib`, which is real
and is not a 30x gap. These are. Finding 5 puts a number on it from the other
side: in `benchmark_alloc`, the arithmetic is 0.4 ms of a 7.7 ms program.

Every mechanism here is established rather than argued — finding 1 by reading
the emitted IR, finding 2 by a profiler after two IR-only attempts got it wrong,
3 by making the keys longer and watching the time scale with them, 4 by reading
the tag the emitter had for the value that leaked, 5 by subtracting two control
programs from the benchmark. **How finding 2 was got wrong is recorded with
it**, because the mistake generalises: allocation performed by the *runtime*
never appears in the caller's IR. **Finding 5 records a wrong prediction** for
the same reason, pointing the other way: a fix to the emitter's allocation
cannot reach the runtime's.

Reproduce 1 and 2:

```bash
cargo build --release
python3.12 tests/codon_compare.py
```

`codon_compare.py` times every benchmark that matches after the coverage pass —
median over `PYIB_BENCH_RUNS` runs (default 3), serial, with a Codon column
when Codon is installed. The table below is its output for the two hot ones.
The `isolate.py` probes this file used to cite were throwaway scripts, not part
of the repo.

3 and 4 are in `tests/benchmark_dataset.py`, which `tests/bench_compare.py`
times and which is the only program in either corpus that runs long enough for
process startup not to be most of the measurement:

```bash
python3.12 tests/bench_compare.py
```

5 is in `tests/benchmark_alloc.py`, and `bench_compare.py` prints the three-way
table it was found in. Its own measurement is not in the repo: the three
controls under it are the benchmark with one line taken out, written as
throwaway programs the way finding 2's probes were. What *is* checkable without
them is the emitted IR — see *Verify* there.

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

---

## Finding 3 — a string key is hashed by content on every probe

`benchmark_dataset` is the corpus's only program that runs for a second rather
than for milliseconds, and it was **2.15x CPython** where the next-worst is
3.4x. It is a group-by: 20M records into two `str -> int` dicts, which is four
dict operations a record and 80M in total.

Split by hand, on this machine:

| | time |
|---|---|
| the loop with the dict operations removed | 200 ms |
| the same with **int** keys | 538 ms |
| the same with **string** keys | 1180 ms |

So the dict machinery costs 4.2 ns an operation and a string key costs **12.3**,
and the gap is not the table: `containers.c` is open-addressed, keeps a hash
column beside the keys, and reaches `pyib_deep_equal` only for an entry whose
stored hash already matched. One `pyib_hash_value` per operation is the whole
of it.

**The mechanism is length.** Padding the keys from ~5 bytes to ~24 took the same
program from 1180 ms to 2264 ms — linear in the key, which is FNV-1a walking the
bytes, one multiply per byte on a dependency chain.

### The fix

Cache it in the row. `runtime/strings.c` already keeps a lazily filled column of
this shape — `pyib_string_char_lengths`, filled by the first `len()` — and the
licence is the same one, stated in `pyib_rt.h`: **a string's buffer is never
rewritten in place**, so a row's hash is a property of its occupant. The
column is cleared where the rest of the row is: `pyib_str_adopt` for a new
occupant, `pyib_str_release` for a dead one.

0 is the "not yet hashed" mark and a string that really hashes to 0 is stored as
1 — still a function of the content alone, which is all the obligation
`pyib_hash_value` carries (equal values must hash alike; a collision only costs
a comparison).

A `Path` is deliberately *not* cached: its payload is a string id like a str's,
so one row can be hashed under either tag and one column cannot hold both
answers.

Measured, same three programs:

| | before | after |
|---|---|---|
| string keys, ~5 bytes | 1180 ms | **888 ms** |
| string keys, ~24 bytes | 2264 ms | **919 ms** |
| int keys, for scale | 538 ms | 550 ms |

The length dependence is gone, which is the check that the mechanism was the one
claimed. `tests/run_compare.py` is unchanged and
`runtime_api::tests::a_recycled_row_hashes_its_new_content` pins the one hazard:
a recycled row must hash its *new* content.

---

## Finding 4 — a list's element type stopped at every call boundary

The other half of the same benchmark. About the same again in time, and the
only one of the four that moves *memory*: this is a leak as much as it is a
slowdown, and the leak is what led to it.

`parse_records` builds a string per record and splits it. It ran at ~250 B an
iteration and reached **641 MB** — for a loop whose values all die at the end of
the iteration, in a function whose region is supposed to free exactly that. The
region was not broken. It had nothing to free, and the reason is a *type*:

```
%16 = %10[%15]     ; Bottom     <- names[i], element type unknown
%18 = %16 + %17    ; Bottom     <- names[i] + ":", so is this
```

`escape.rs` decides an instruction allocates by looking at its **result tag**
(`Inst::Bin => heap(tags.tag(dst))`). A concatenation the lattice cannot type is
not an allocation site, so no region ever tracked it, so nothing was ever freed.
An analysis that cannot name a value cannot reclaim it either.

The element type was known where the list was *built* and lost at the first
boundary it crossed. Three of them, each fixed by its own map:

* **a parameter** (`ParamElems`, joined over call sites exactly as `ParamTags`
  is). A callee saw a list, never a list *of* anything.
* **a return** (`ReturnElems`). `names = build_names(64)` is where a list's
  element type is most often born and lost in the same breath.
* **a call the caller makes afterwards** (`ParamMutations`). Handing a list to a
  callee dropped what the caller knew, because the callee might append something
  else — so `names = build(); aggregate(names); parse(names)` lost it at the
  *first* call however read-only that callee was. The summary says which
  parameters a function can actually change; `aggregate` only subscripts its
  list, so the caller keeps its answer.

The third is what makes the first two reach real code, and it is why the
benchmark did not move until all three were in.

Measured on the loop alone (2.5M iterations):

| | wall | peak RSS |
|---|---|---|
| `names[i] + ":" + str(n)` | 227 ms | 174 MB |
| the same, element type known | **132 ms** | **6 MB** |
| with `record.split(":")` too | 618 ms | 641 MB |
| the same, element type known | **382 ms** | **193 MB** |

and end to end, `tests/benchmark_dataset.py`: **1747 ms / 641 MB → 1379 ms /
193 MB**. The 193 MB that remained was MEMORY.md's open leak #2 — `str.split()`
allocates its element strings itself, so nothing names them — which this made
the largest single leak in the corpus rather than a footnote, and which is
fixed in turn by *Deep ownership* there: **1286 ms / 6 MB**, and the benchmark's
system time goes to zero because nothing is faulting in a heap that grows.

`tests/element_types_across_calls.py` pins the boundary in both directions: a
callee that appends, one that appends through another call, one that stores the
list under another name, and one that only reads. `element_param_in_fn` in
`tests/memory_growth.py` is the ratchet — 71.9 B/iter before, 0.0 after.

### It was also three wrong answers

Chasing the same fact found a soundness hole with nothing to do with speed. The
whole-program element type of a *global* was joined over its **stores**, and a
store is not the only way something gets into a list:

```python
xs = ["a"]
def add():
    global xs
    xs.append(2)
def second():
    return xs[1] + 1
add()
print(second())        # CPython: 3.  pyib: __main__append
```

The join said "list of strings", so `xs[1] + 1` compiled as a string
concatenation and printed the id of one. The same happened for a global mutated
through a parameter and for one assigned into by index. The per-unit pass
already defended the reads that *follow* a mutation in the same unit; all three
shapes put the mutation and the read in different units.

`globals_with_unnamed_mutations` in `src/ir/tags.rs` is the fix, and its shape is
worth keeping: a mutation that **names** what it adds (`append`, `extend`) is
joined in, and one that does not — an unknown method, an indexed store, being
handed to a callee, being aliased or returned — takes the global's element type
away entirely. *Away*, not to `Top`: the two are the same answer to codegen but
not to the passes, since a `Bottom` argument is skipped where a `Top` one is
joined into the callee's parameter. Writing `Top` here cost
`range_containers.py` its answer before the difference was understood.
`tests/global_element_types.py` is the five shapes.

---

## Finding 5 — a sequence literal is one runtime call per element

**Implemented.** The starting point was the three-way table, where pyib loses to
Codon on exactly six programs:

```
program               cpython     pyib    codon  vs cpython  vs codon
benchmark_dataset       6.44s    1.81s  834.2ms       3.55x     0.46x
benchmark_dict         76.4ms   19.9ms    9.3ms       3.84x     0.47x
benchmark_alloc        90.7ms   19.4ms    5.6ms       4.67x     0.29x
benchmark_sort        187.9ms   15.9ms    7.5ms      11.80x     0.47x
benchmark_objects     162.9ms   14.0ms    6.9ms      11.65x     0.50x
benchmark_generators  324.4ms   13.2ms   11.7ms      24.61x     0.89x
```

The five it wins — `fib`, `benchmark_float`, `benchmark_strings`,
`benchmark_n_queens`, `benchmark_knapsack` — have no allocation in their hot
loop. All six above do. That is the whole pattern, and `benchmark_alloc` at
**0.29x** is the extreme of it.

**Established by subtraction, not by reading.** Three control programs, each the
benchmark with one thing taken out, timed on this machine at the benchmark's own
400,000 iterations (min of 25 runs, all five in one sitting):

| | time |
|---|---|
| an empty program — pyib's process floor | 1.0 ms |
| `total = total + i + (i + 3)` — the arithmetic alone | 1.4 ms |
| the same, reading and writing one list hoisted out of the loop | 2.2 ms |
| the benchmark: a fresh `[i, i+1, i+2, i+3]` every iteration | **7.7 ms** |

So constructing the list is **5.5 of 7.7 ms — 71% of the benchmark** — and the
tagged-double arithmetic everyone suspects is 0.4 ms of it.

### The mechanism

`[i, i+1, i+2, i+3]` emitted `pyib_list_new` and then one
`pyib_list_append` **per element**, out of line:

```llvm
tail call fastcc void @pyib_list_append(double %256, double %ir_iter_current, i32 18)
tail call fastcc void @pyib_list_append(double %256, double %iter_next600, i32 18)
tail call fastcc void @pyib_list_append(double %256, double %fadd86, i32 18)
tail call fastcc void @pyib_list_append(double %256, double %fadd159, i32 18)
```

Each of those unpacks the id, checks its generation, reloads
`pyib_list_lengths`, and calls `pyib_list_reserve` — which unpacks the id and
checks its generation *again*, reloads `pyib_list_capacities`, and compares
against a length it has just been told. Four times, to decide something the
construction site knew before it started: **how many elements there are.**

### The fix

`pyib_list_new_reserved(room)` in `runtime/containers.c` — the same body
`pyib_list_new` now calls with no room asked for — sizes both element buffers
once. `emit_build_sequence_value` in `src/compiler/lists.rs` then reads the two
base pointers once and stores the elements at constant offsets. One call and
2N stores, where it was 1 + N calls.

**The length is written last, and that is what makes filling the buffers by
hand safe.** Between the allocation and that store the row is a *zero-length*
list, so anything that reaches it — a collector walking the table included —
sees no element rather than N of them holding whatever the pool block last
held. Nothing between the two can allocate: the elements are already values by
then, and every instruction emitted in between is a `getelementptr` and a
`store`.

Three sites build through it: `emit_build_sequence` (list and tuple literals,
and the intermediate list a set literal folds), `emit_build_tuple_value`
(packing a `*args` parameter), and `ir::Const::Tuple` (a constant tuple, which
CPython emits for `[1, 2, 3]` and which has no length bound).

Measured, the same five programs in the same sitting:

| | before | after |
|---|---|---|
| `benchmark_alloc` | **7.7 ms** | **4.6 ms** |
| the indexing control | 2.2 ms | 2.2 ms |
| the arithmetic control | 1.4 ms | 1.4 ms |

Construction goes from 5.5 ms to 2.4 ms — **56% of it removed** — and the two
controls do not move, which is the check that the saving came from where it was
claimed and not from the loop around it.

### The prediction that was wrong, because it generalises

This was expected to move `benchmark_dataset` too, and it does not. Dataset's
hot loop **has no literal in it**: its allocation is `record.split(":")`, and
the `pyib_list_append` calls that build that list are inside `pyib_str_split`,
in the runtime. The only appends left in `dataset.ll` are those and the
explicit `names.append(...)`, which is one append and already minimal.

Finding 2 records that allocation performed by the runtime never appears in the
caller's IR. This is the same boundary read from the other side: **a fix to the
allocation the emitter writes cannot reach the allocation the runtime
performs.** Counting `pyib_list_append` in a benchmark's `.ll` says what this
change can help with, and dataset's count was already two.

`benchmark_objects`, `benchmark_sort` and `benchmark_dict` are unchanged for the
same reason — 5.9/8.1/10.4 ms before and 6.1/8.1/10.4 ms after — and their
causes are separate, listed under *What else is available* below.

### Verify

`benchmark_alloc.py`'s emitted `.ll` contains **no** `@pyib_list_append`:

```bash
grep -c pyib_list_append tests/benchmark_alloc.ll
```

**Assert on the IR, not the timing**, the same way finding 1 does — 7.7 ms
against 4.6 ms is inside the noise a loaded machine produces.

No new pinning test: the shapes this touches are the ones the suite already
covers everywhere — every list and tuple literal in `tests/`, `*args` packing,
constant tuples, set literals. `tests/memory_growth.py` is the ratchet that
matters, because the change moves when a row's length becomes visible and how
its buffers are sized: all 22 shapes stay within their ceilings, and `list`
(5.1 B/iter), `dict` (14.3) and `string` (1.7) are where MEMORY.md recorded
them.

---

## Sequencing

**All five findings are done.** 1's cause was provable from the IR, which is why
it was cheap. 2 needed a profiler, and its fix is the three checked facts above.
3 and 4 came out of a different question — not "where is pyib slower than
Codon" but "where is pyib barely faster than *CPython*", which is a signal the
Codon corpus does not carry because its programs are microbenchmarks whose
timing is dominated by process startup. `benchmark_dataset` was 2.15x CPython
where everything else was 3.4x or better, and both findings were in it.

5 came from a third question and needed neither a profiler nor a read of the
IR to *find* — three control programs and a subtraction said where the time was
before anything was opened. The IR was then read to say what the time was
*spent on*, which is the order the other four arrived at the hard way.

None of the five is urgent by `TODO.md`'s ordering rule — a slow correct answer
beats a fast wrong one — but all are large, cheap and bounded, which most
performance work is not. 4 turned out to carry three wrong answers with it,
which moved that half of it to the front of the queue on its own.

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

### The five that remain in the six pyib loses to Codon

Finding 5 closed `benchmark_alloc`'s largest share and left the other five
programs where they were, on purpose: each has its own cause, and each was
measured the same way — a control program with one thing taken out. Sizes are
scaled up from the benchmarks so the timing clears this machine's noise, and the
pyib figures repeated across runs; the Codon column did not, so it is not
quoted here.

**`benchmark_objects` — the instance, and the five loads an attribute costs.**
One `Point` created per iteration is 54 ms over 4M; one `Point` hoisted out and
its attributes read and written in the loop is **12.3 ms**. So creation is ~78%
of it. What is left is not free either: `p.x` in `objects.ll` is a five-load
dependent chain — `@pyib_object_attrs`, `attrs[obj]`, `fptoui`,
`@pyib_slot_values`, `slots[i]` — plus a tag load and an is-set branch, and
every one of those globals is *reloaded* on every access. That is the general
shape of the next item.

**Every table base is a mutable global, so nothing hoists across a call.** The
tables `realloc`, so LLVM must assume any call moves them, and a base pointer
can never stay in a register across one. Codon reaches a field at a constant
offset from a pointer. Not measured on its own yet; the 12.3 ms above is the
closest thing to a bound on it.

**A container is two pool blocks, not one.** `pyib_list_value_ptrs[id]` and
`pyib_list_tag_ptrs[id]` are separate allocations from separate size classes,
so every container allocates twice, frees twice and touches two cache lines per
element. Interleaving them, or dropping the tag column where a list is proven
homogeneous, halves both. This is the part of `benchmark_alloc` finding 5 did
*not* take: 2.4 ms of construction remains.

**`benchmark_dict` probes the table four times an iteration.** `dict.ll` has
`pyib_dict_find` at three sites plus `pyib_dict_store`, which hashes and probes
again inside — `in`, read, store, read, for source that reads as three
operations. Pre-seeding the keys so the `in` branch never runs takes 3M
iterations from 70.5 ms to **51.9 ms**, against 13.4 ms for the same loop with
the dict removed: one redundant probe is a third of the dict work. A fused
"probe once, then read or increment through the entry index" is the fix.

**`benchmark_sort`'s inner comparison is a function call.** `values[j] >
current` lowers to `pyib_value_cmp(double, i32, double, i32)`, because
`src/compiler/ops.rs` keeps a compare inline only when *both* tags are
statically known numerics, and an element's tag is a load. The list is
homogeneous ints and nothing knows it. A per-list "all elements share tag T"
fact, or a check-once-then-specialize on the loop, turns the call back into one
`fcmp`.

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
