# Performance: measured gaps, and how each was found

Places pyib was much slower than it needed to be, each isolated by
experiment before it was changed. The first two came from the Codon corpus,
where pyib was 30x behind; the next two came from asking a different question
of the *same* corpus tests/ already had — not "where is pyib slower than Codon"
but **"where is pyib barely faster than CPython"**, which turned out to point
somewhere else entirely. The fifth came from a third question, asked of the
three-way table `tests/bench_compare.py` prints: **which benchmarks does pyib
lose to Codon, and what do they have in common?** All six of them allocate in
their hot loop, and none of the ones pyib wins does. The last three came from a
fourth question, asked of `runtime/` rather than of any corpus: **which
operation costs more than the code calling it would guess?** — a substring
search that was a `memcmp` per byte, a dict probe that left the file twice to
compare two integers, and a safepoint that spilled its roots before asking
whether it needed them. The ninth came from going back to the benchmark finding
1 had already been about and asking **why it was still 10x behind after the fix
worked** — which turned out not to be about the arithmetic's speed at all.

**Only finding 9 is the tagged-double representation** — and even
there the cost is not the arithmetic but what a `double` stops LLVM from
proving. That matters, because the representation is what gets assumed to be the
cost:
`src/compiler/int_specialize.rs` measured it at **1.72x** on `fib`, which is real
and is not a 30x gap. These are. Finding 5 puts a number on it from the other
side: in `benchmark_alloc`, the arithmetic is 0.4 ms of a 7.7 ms program.

Every mechanism here is established rather than argued — finding 1 by reading
the emitted IR, finding 2 by a profiler after two IR-only attempts got it wrong,
3 by making the keys longer and watching the time scale with them, 4 by reading
the tag the emitter had for the value that leaked, 5 by subtracting two control
programs from the benchmark, 6 by a profiler *after* the obvious fix failed to
move the number, 7 by a profiler on the one benchmark that is almost entirely
one data structure, 8 by finding 1 having already named it, 9 by writing the
same loop four ways and finding that a *parameter* was what separated 70 ms
from 0. **How finding 2 was got wrong is recorded with
it**, because the mistake generalises: allocation performed by the *runtime*
never appears in the caller's IR. **Finding 5 records a wrong prediction** for
the same reason, pointing the other way: a fix to the emitter's allocation
cannot reach the runtime's.

Findings 15 to 17 came from a fifth question, asked of the corpus after the
first fourteen had moved every microbenchmark into process-startup territory:
**which program in either corpus still takes seconds, and what is it made of?**
That is `go` — a Monte-Carlo Go player, 450 lines of ordinary classes — and the
answer was not arithmetic. Two of the three are runtime work a profiler named
outright; the third is the compiler having no answer at all for a program built
out of methods, which `tests/benchmark_objects.py` and `benchmark_dataset.py`
turned out to share.

Finding 18 came from a sixth question, asked of the runtime once the corpus had
stopped pointing anywhere: **which single operation is furthest from what it
ought to cost?** Not which program is slow — which *call*. `str` of an int is 26
ns and `str` of a float was 751, and nothing about printing a number explains a
29x gap between them. It turned out to be the only finding here that was also a
correctness bug.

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

## Finding 6 — every substring search tested `memcmp` at every offset, and `in` used a second copy of it

**Implemented.** Found by reading `runtime/strings.c` rather than by a profiler:
`matches_at` is a `memcmp` call, and `find`, `count`, `replace`, `split` and
`rsplit` each called it once per offset of the subject. That is O(n*m), and
worse than the exponent suggests: a `memcmp` that sees `needle_len` bytes at a
time cannot use the vectorised compare libc already has, so a 4 KB subject cost
4,000 calls per search.

`str_search` anchors the scan on the needle's **first byte**. `memchr` finds
candidate positions a cache line at a time — glibc's is SIMD — and only a
position that clears the anchor costs a compare of the tail. `str_rsearch` is
the same scan backwards, for `rsplit` and `rpartition`.

It is a constant-factor fix, not an asymptotic one. The worst case is still
O(n*m) on a pattern like `"aaa...b"` in `"aaa...a"`, where every position
anchors; a two-way/Crochemore-Perrin scan buys that case at the price of a
preprocessing pass the short needles pyib actually sees would not repay. In C,
on a 4 KB haystack with an 11-byte needle only at the end, 20k searches:
**38.6 ms to 0.7 ms**.

### `in` never reached the runtime at all

The measurement that mattered. After the runtime fix, `sub in s` had barely
moved — 148 ms to 141 ms — and callgrind said 58% of the program was still in
`__memcmp_avx2_movbe`, with no `memchr` anywhere.

`emit_string_contains` did not call `pyib_str_find`. It called
`emit_string_find`, which built **the same naive scan as LLVM IR in the
emitter** — 108 lines of it. Two implementations of one search: each with its
own empty-needle and needle-longer-than-subject edge to get right, and only one
of them reachable by a fix to the other.

The emitted one is deleted. `sub in s` calls `pyib_str_find` like
`s.index(sub)` already did.

**The generalisable part is that this is finding 2's mistake, mirrored.**
Finding 2 records that allocation performed by the *runtime* never appears in
the caller's IR. This is the other direction: work the *emitter* performs never
appears in the runtime, so fixing the runtime's copy of a routine leaves every
caller the emitter serves itself untouched. When two places implement one
operation, a measurement that does not move is the evidence — not proof the fix
was wrong.

### Two more, found while rewriting the callers

* `rpartition` walked **forwards** to the last hit, and interned a fresh copy of
  the remaining suffix on every step just to have something to hand
  `pyib_str_find` — O(n*k) bytes allocated to answer a question that reads no
  more than n. One backward scan now.
* `rsplit` with an empty separator matched without advancing: `end` and `cursor`
  both stayed put, so it appended an empty piece for ever. It answers like
  `split` does, which is the divergence from CPython's `ValueError` already
  documented there, and terminates.

### Measured

Median of 9, 4 KB subject whose only hit is at the end:

| | before | after |
|---|---|---|
| `sub in s` | 140.9 ms | **2.1 ms** |
| `s.replace(a, b)` | 331.9 ms | **12.8 ms** |
| `s.split(sep)` | 62.5 ms | **37.1 ms** |

### Verify

The scans were checked against the loops they replace over every
haystack/needle pair up to 7 and 4 bytes on a 3-letter alphabet, at every
`from` and `before` offset: 396,880 pairs, no mismatch. That is the right
instrument here — the edges are the empty needle, the needle longer than the
subject, and a hit at the first or last offset, and an exhaustive sweep of
small inputs reaches all of them where a timing test reaches none. The runtime
tests carry the anchor's own cases: a needle that anchors everywhere and
completes once, overlapping occurrences, and hits at both ends.

---

## Finding 7 — a dict probe called out of the file twice to compare two integers

**Implemented.** callgrind on `benchmark_dict`, which is 87% dict machinery:

```
72,720,215 (35.08%)  pyib_dict_find
41,388,454 (19.97%)  hash_at            <- pyib_hash_value, out of line in equal.c
33,578,916 (16.20%)  pyib_deep_equal    <- one per successful lookup
32,958,695 (15.90%)  pyib_dict_store
26,395,828 (12.73%)  main
```

36% of the program in two calls that, for an int key, answer in about as many
instructions as the call costs. Neither was inlined: they live in equal.c and
the probe lives in containers.c.

Both are settled at the probe now. `pyib_hash_key` takes the numeric arm inline
and hands everything else on — a string still goes out of line, where it reads
the hash its row caches (finding 3). `pyib_same_value` is equal tags with an
equal payload, which is `pyib_deep_equal`'s own identity arm and the whole of
its numeric arm.

**The obligation runs one way, and that is what makes it safe.** A true answer
from `pyib_same_value` implies `pyib_deep_equal` would say true. A false one
implies nothing, so the call stays for what only it can answer: two strings with
the same text under different ids, `1` against `True` — which must still be one
key — and a NaN, which is unequal to itself and reaches the same answer either
way.

The mixer and the numeric hash **moved** into `pyib_rt.h` rather than being
copied. `hash_at` calls the same `pyib_hash_double`, so there is one definition
of what a number hashes to and the inline path cannot drift from the out-of-line
one. Given finding 6, that is not a stylistic preference.

| | before | after |
|---|---|---|
| `benchmark_dict` | 15.8 ms | **12.7 ms** (1.25x) |
| `benchmark_dataset` | 1364.6 ms | **1234.5 ms** (1.11x) |

This is orthogonal to the lead recorded below — that `benchmark_dict` probes the
table four times an iteration. That one is about the *number* of probes; this is
the cost of each. Both are still available.

---

## Finding 8 — the safepoint spilled its roots before asking whether to collect

**Implemented.** This is the fallback finding 1 names and does not take: it
drops the safepoint entirely from a loop whose body cannot allocate, which
leaves the loops that *can* allocate paying in full. A module-body loop header
made two kinds of call every iteration — a `pyib_gc_root_push` per live value,
then `pyib_gc_safepoint`.

The pushes exist only so that a collection can see what is live. On an
iteration that cannot collect they are pure cost, and the safepoint they feed is
a call that loads, compares, and resets a stack nothing pushed to. The header
loads `pyib_gc_allocated` and `pyib_gc_threshold` and branches on
`allocated >= threshold`; when it is not due, the sequence is a load, a compare
and a branch not taken.

`pyib_gc_threshold` had to leave collect.c, and two of its values now carry
meaning the emitted test cannot work out for itself. `PYIB_GC_STRESS` pins it at
**0**, which is how "collect at every safepoint" survives the check being
inlined — the caller can only compare two integers, so stress has to be a
threshold rather than a flag collect.c reads on its own. A collector that has
disabled itself sets it to **INT32_MAX**. It also starts at 0 rather than 4096,
which makes the arrangement self-bootstrapping: no initialiser can read an
environment variable, so the first safepoint always enters collect.c and one
trivial collection there settles the threshold for every later check.

Correctness rests on nothing allocating between the test and the pushes — they
are adjacent in one block — so a counter below the threshold at the test cannot
have crossed it by the time the roots would have mattered.

Median of 7, module-body loops of 6M iterations:

| | before | after |
|---|---|---|
| a list built every iteration | 134.0 ms | 131.5 ms (1.02x) |
| one built every millionth | 25.2 ms | **21.7 ms** (1.16x) |

**The second is the shape this is for, and the first is why it is reported next
to it.** Where the body allocates every time, the allocation dominates and the
safepoint was never the cost; the win is only where the safepoint runs far more
often than a collection is due. `loop_can_allocate` is syntactic, so a loop with
one rare allocation carries a safepoint on every iteration.

### Verify

`run_compare.py` runs every program a second time under `PYIB_GC_STRESS=1`, so a
collector that quietly stopped collecting is a failed test rather than a faster
one. `memory_growth.py`'s per-allocation ratchet is the other half and reads
what it read before: list 2.9 B/iter, dict 14.3, everything else 0.0.

---

---

## Sequencing

**All eight findings are done.** 1's cause was provable from the IR, which is why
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

6, 7 and 8 came from a fourth question, and the cheapest one yet: **read the
runtime looking for an operation whose cost is not the one its caller would
guess.** 6 was a `memcmp` per byte of haystack, visible in the source without
running anything. 7 was callgrind on the one benchmark that is almost entirely
one data structure. 8 needed no measurement to find at all — finding 1 had
already written it down as the fallback it did not take.

6 is also where the method from finding 2 paid off in reverse, and the
paragraph there is the one worth keeping: two implementations of one operation
mean a fix to either leaves the other's callers untouched, and the evidence is a
measurement that does not move.

None of the eight is urgent by `TODO.md`'s ordering rule — a slow correct answer
beats a fast wrong one — but all are large, cheap and bounded, which most
performance work is not. 4 turned out to carry three wrong answers with it,
which moved that half of it to the front of the queue on its own, and 6 turned
up a `rsplit` that did not terminate on an empty separator.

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

## Finding 9 — a hot loop is refused because the function around it is

**Implemented.** `src/compiler/int_loops.rs`. `sum`, the Codon benchmark this
file opened with, is down from **245.2 ms** to **33 ms** wall — 3.3 ms of that
is pyib's process startup, so ~30 ms is the 50M-iteration loop, now vectorised
`i64` instead of a serial `fadd` chain.

Codon is 15.7 ms on the same benchmark and **~0 ms of it is the loop**: its
binaries carry a 16.4 ms fixed startup (measured on `print(1)`, against pyib's
3.3 ms), and the loop is deleted outright. So this finding closes most of the
gap and does not close it: what still runs is the 2^53 trap, a side exit LLVM
must keep, and PERF.md's `vs codon` column hides all of this because at the
adapted sizes several benchmarks are *entirely* Codon's startup.

Finding 1 took the safepoint out of that loop and left this:

```llvm
%iter_next.i = fadd double %range_step_value3.i, %ir_iter_current.054.i
%fadd.i      = fadd double %ir_iter_current.054.i, %fadd4953.i
```

Two `fadd`s and a compare, nothing else — and still 70 ms where Codon is 7.4.
**The gap is not throughput.** Codon's loop is `i64`, so it is an
add-recurrence scalar evolution rewrites in closed form and the binary never
runs it; 7.4 ms is process startup. `fadd` is not associative, so no pass may
reassociate, fold or vectorise the same recurrence on `double`, and what is left
is 50M dependent four-cycle adds. Measured on this machine: 1.4 ns an iteration,
which is `fadd`'s latency and not its cost.

pyib already had the machinery to emit that loop as `i64` —
`int_specialize.rs` — and two gates in it said no:

```rust
if func.is_module_body || func.is_generator || ... { return false; }
if func.param_count == 0 {
    // Nothing to pass as an integer, so nothing to gain.
    return false;
}
```

Both read the *boundary* and miss the *body*. Isolating them is one edit each:

| the same loop, written four ways | |
|---|---|
| `sum.py` as it ships — module level | **70 ms** |
| in `def go():` — no parameters | **70 ms** |
| in `def go(n):` — one parameter | **0 ms**, folded to a constant |
| Codon | 7.4 ms, process startup |

Nothing separates rows two and three but the parameter, so the parameter is the
whole of it.

### The zero-parameter gate is a one-line fix; the module body is not

Dropping `param_count == 0` makes row two match row three, and costs nothing
else: `declare` already builds a `fn()` type for it and `emit_int_variant_call`
already handles an empty argument list. `tests/zero_param_i64.py` pins it.

A module body cannot be admitted the same way, and the IR says why:

```
bb2(%9, %10):
    store global k = %10
    %11 = load global sum                        ; Int
    %13 = %11 + %12                              ; Int
    store global sum = %13
    jump bb1(%9)
bb3(%8):
    %16 = builtin print(%14, %15)                ; None
```

The **loop** is in the subset. The `print` after it is not, and a whole-function
variant is all-or-nothing. Promoting globals into the subset does not help
either: the accumulator would be `fptosi(load @g)` and `sitofp` per iteration,
and `fptosi(sitofp(x))` does not fold above 2^53, so the recurrence stays
unfoldable.

### So the unit is a loop

`int_loops.rs` emits a *region* — a `for` over a range plus its body — in `i64`
inside a function that stays tagged. The boundary is the loop's edges instead of
a call, and everything the region carries lives in an `i64` alloca: the counter,
each block parameter, and each local or global the body touches. Allocas rather
than phis because the tagged path's phis are `(double, i32)` pairs; `mem2reg`
turns them into exactly the phis a hand-written `i64` loop would have, and the
conversions end up in the pre-header and the exit, where they run once.

The header's IR block becomes the region's **pre-header** and the real header is
a fresh block, which is what keeps `wire_edge` unchanged — it wires the tagged
phis of a block it has no idea is a region entry.

Two things had to be got right, and both are the kind that would have passed a
casual test:

**The exit test.** The obvious lowering of a range is
`select(step > 0, i < end, i > end)`, which is what `int_specialize` emits and
what this emitted first. It is not an affine exit condition, so SCEV cannot
count the loop — and with `sum`'s bounds arriving as *loads* (the range crossed
a global) nothing folds the direction away either. Measured: **50 ms**, an
i64 loop that still ran every iteration. Counting the trips in the pre-header
and exiting on `current != start + trips * step` took it to **20 ms**, because
now the loop vectorises and the accumulator's exit value is a closed form LLVM
computes instead of running:

```llvm
%3 = add i64 %i64_loop_seed_int6.i, 1249999975000000
```

That constant is the whole loop. What is still executing beside it is the 2^53
trap, which is a side exit and must stay — pyib traps where a double stops
representing every integer exactly, and an `i64` loop is an optimisation, not a
wider integer.

**The write-back.** A promoted slot is read in with `fptosi` and written back
with `sitofp`, and the first version seeded a write-only slot with zero. That is
wrong on any path that leaves the region without storing — an empty range, or a
branch that skips the assignment:

```python
x = "hello"
for k in range(0):
    x = k
print(x)          # "hello", and the region printed 0
```

The fix is not a flag but a narrower rule: a promoted slot must hold an int
**everywhere** — every load and store of a local in this function, and the whole
program's tag for a global, since another unit may hold the name. Then the seed
is the value the slot had, a path that skips the store writes that same value
back, and the two cannot disagree. `tests/int_loop_regions.py` has the shapes,
including the ones the rule refuses.

### Verify

```bash
cargo build --release
python3.12 tests/codon_compare.py
```

and in the emitted `.ll` for a module-level accumulation, the loop body is
`add i64` with no `fadd` in it, under labels beginning `i64_loop_`.

## Finding 10 — a tuple's element types stopped at every parameter

**Implemented.** `ParamTupleElems` in `src/ir/tags.rs`, joined in
`infer_param_tags`. On the shape it is about, **1891 ms → 561 ms**.

Finding 9 left `spectral_norm` as the largest remaining gap: 81.7 ms of compute
against Codon's 16.2 after each side's process startup is subtracted. `macOS
sample`, 1636 samples:

```
875  py_fn___main___eval_A
761  py_fn___main___eval_times_u
```

**All of it in emitted code, and none in allocation** — finding 2's churn is
gone. `eval_A` is five arithmetic operators in Python and **29 basic blocks**
in the `.ll`, containing calls to `pyib_str_concat` (5), `pyib_list_concat` (2),
`pyib_new_exception`, and a tuple-repetition trap. Only the `fadd` arm ever runs.

`PYIB_EMIT_IR` says why in one line:

```
%1 = load i          ; Top
%3 = %1 + %2         ; Top
```

and where it comes from, two frames up:

```
%0 = load i_u        ; Tuple
%2 = %0[%1]          ; Bottom      <- a tuple parameter carries no positions
store u = %2
```

`ParamElems` gives a sequence parameter **one** element type. That is the right
shape for a list and the wrong one for a tuple, whose entire purpose is that
position 0 and position 1 hold different things — `(i, u)` is an int and a
list, and their join is `Top`. So `def part(i_u): i, u = i_u` read both halves
as `Bottom`, and `Bottom` operands are what expand an operator into a dispatch
over strings, lists and tuples.

### The wrong fix, recorded because it was measured

The obvious reading of `Top` at the parameter is that the call is *indirect* —
`eval_times_u(func, u)` calls `func((i, u))` through a function value, so
`infer_param_tags`, which reads `CallStatic` sites, sees nothing. Devirtualising
looked like the whole answer. A control program with the function value removed
and the two callees called directly says otherwise:

| version | `i_u` tag | `eval_A` unknown tags | `eval_A` blocks |
|---|---|---|---|
| as shipped | `Top` | 13 | 29 |
| direct calls | `Tuple` | 13 | **31** |
| tuple parameter unpacked by hand into two parameters | — | **0** | **2** |

Devirtualising lifts the parameter from `Top` to `Tuple` and buys **nothing**,
because a `Tuple` with no positions is as useless as a `Top`. Row three is what
names the real fact.

### The map

`ParamTupleElems` is `ParamElems` with a `Vec<Tag>` instead of a `Tag`, keyed
and joined the same way. `BuildSeq { tuple: true }` records the positions, a
`Subscript` at a *constant* index reads one (negatives count from the end; an
index that does not fold claims nothing), and the shape travels with a local
through `entry_local_tuples`.

Two places where it is deliberately not a copy of the list version:

* **Edges merge by intersection.** Two paths that disagree about a position, or
  about how many positions there are, leave the successor with no shape at all.
  A join would have to invent a tag for a position one path knows nothing about,
  and a wrong position is a wrong *operator*, not a missed optimisation.
* **There is no `arg_tuples` shadow map.** `ParamElems` needs `arg_elems`
  because handing a list to a callee is what clears the caller's view of it.
  A tuple is immutable, so nothing has to be taken away again.

### The fixpoint hazard, which looked exactly like the fix not working

The first version accumulated the shapes across rounds, the way `elem_seen`
does. On round one every argument is `Bottom`, so every tuple is shapeless, that
records as a disagreement — and disagreement is **sticky**, so a shape the later
rounds work out could never be claimed afterwards. `tup1.py`-sized cases still
worked (their arguments are literals, settled on round one) and
`spectral_norm`'s did not, which reads as "the fix does not fire here" rather
than as a bug.

`tuple_seen` is now rebuilt from scratch each round, from that round's tags —
what `infer_global_tags` already does, and for the same reason. Within one round
the rule is the sound one: a call site handing over a tuple that round cannot
size leaves the callee with no shape.

### Verify

```bash
cargo build --release
python3.12 tests/run_compare.py     # tests/tuple_param_elements.py
```

and in `PYIB_EMIT_IR` output for a function whose parameter is a tuple, the
constant-index subscripts read the caller's types rather than `Bottom`.

### What it does not reach

`spectral_norm` **as shipped** is unchanged, and the table above says why: its
call is `func((i, u))` through a function value, so the parameter is `Top`
before a tuple shape can matter. The two fixes compose and neither is
sufficient alone — this one is now done, and the devirtualisation is not.

## Finding 11 — a function passed as a value had no call sites the fixpoint could see

**Implemented.** `ParamCallees` in `src/ir/tags.rs`, consumed in
`infer_param_tags`. `spectral_norm` as shipped: **2454 ms → 571 ms** at 60
loops, and the benchmark itself from 131.6 ms to 20.2 ms.

Finding 10 fixed the tuple parameter and left the shipped benchmark unmoved,
which the control table there predicted: its call is
`eval_times_u(func, u)` calling `func((i, u))`, and `infer_param_tags` reads
`CallStatic` sites. A callee reached only as a *value* therefore had `Top`
parameters however good the tuple shapes were.

`ParamCallees` records which functions a parameter can hold — united rather than
agreed, because two callers passing two different functions is a parameter that
holds either — so a `CallValue` contributes its arguments to each of them like
any other call site.

### The census is the whole difficulty

Narrowing a parameter from *some* of a function's call sites claims an agreement
the missing ones do not share, and emits the wrong operator with no diagnostic.
So `followable_functions` admits a name only when every reference to it lands
somewhere the fixpoint reads: an argument of a `CallStatic`, or the callee of a
`CallValue`. Stored to a global, put in a list, returned, handed to a builtin,
carried across an edge — all out.

One subtlety made the first version a no-op: `def f` lowers to `MakeFunction`
followed by `store global f`, so *every* function escaped by that rule and
nothing was ever followable. The binding store is exempt now — and is only safe
to exempt because a `LoadGlobal` of the same name takes the name back out, that
being a function value arriving somewhere the scan cannot follow.

`tests/function_value_callees.py` is built around the refusals rather than the
wins: `x * 2` doubles an int and repeats a string, so a name wrongly narrowed to
`Int` changes the output.

---

## Finding 12 — the emitter's value stack erased the tag the comparison needed

**Implemented.** `mandelbrot`'s own work: **15.2 ms → 12.2 ms**.

`macOS sample` on it, 165 samples:

```
    50  main                     <- the loop, inlined
    38  pyib_value_cmp
    27  hypot
    11  DYLD-STUB$$hypot
    20  mark_value
    19  pyib_complex_pow_parts
```

Two separate costs, both in `while abs(z) <= 2 and iteration < MAX`, and both
avoidable. (`mark_value` is *not* one of them: that is GC marking of a
490k-element pixel list at the N=700 this was profiled at. At the benchmark's
N=64 it is 4096 elements and negligible — recorded so the next reader does not
chase it.)

### `pyib_value_cmp`, and why the optimised IR was misleading

The emitted `.ll` shows both tag operands as *constants*:

```llvm
%value_cmp.i = call i32 @pyib_value_cmp(double %complex_abs_parts.i, i32 0,
                                        double 2.000000e+00, i32 18)
```

`0` is `TAG_FLOAT` and `18` is `TAG_INT`, both numeric — so the gate in
`ops.rs` that inlines a comparison of two numbers should have fired. Reading
that as "the gate ignores constant tags" is wrong, and `PYIB_NO_OPT=1` says why:

```llvm
%complex_abs_parts = call double @pyib_complex_abs_parts(...)
store double %complex_abs_parts, ptr %push_slot189      ; the emitter's stack
...
%value_cmp = call i32 @pyib_value_cmp(double %pop_val214, i32 %pop_tag216, ...)
```

**The emitter's value stack goes through memory.** The tag was a constant when
it was pushed and is a `load` by the time the gate reads it. LLVM forwards the
store and folds it later — long after the emitter has committed to a runtime
call that no pass will now remove.

The *lattice* tag survives that round trip, and the `Cmp` arm is holding it. It
is handed down now instead of re-derived, and `Tag::Number` counts: it is the
join of `Int` and `Float`, so it says exactly "a number, not known which", which
is all `fcmp` needs. `abs()` returns `Number`, which is what made this visible.

### `hypot`, for a question that never needed a square root

`abs` on a complex is `hypot`, deliberately: it is written to survive operands
whose squares would overflow. A comparison against a **non-negative constant**
asks only which side of a threshold the magnitude falls on, and squaring is
monotone on non-negatives — so `re*re + im*im` against `c*c` answers the same
question. It agrees for NaN (both false), for an infinity (both false), and for
an operand so small its square underflows to zero (both true, the threshold
being positive). The one shape squaring could get wrong is a magnitude below the
threshold whose square overflows, which needs a threshold near the top of the
range and is not what a constant here ever is.

### Deleting the call the rewrite replaced

The rewrite fired and the `hypot` call *stayed* — dead, feeding nothing, still
running once an iteration. A declaration with no body is assumed to do anything
at all, so no pass may drop it.

The first attempt was to skip emitting it when only a rewritten comparison reads
the result. That is a use-scan, and it was wrong twice over: the emitter's
`values` map is per block, so declining to produce a value that any other block
reads fails the compile with "%65 is not defined in this block". It was reverted
rather than patched, because the second attempt is both simpler and more
general: **declare the runtime function pure.** `PURE` in `runtime_decls.rs`
carries `memory(none)`, `nounwind`, `willreturn` and `speculatable`, and LLVM
deletes the dead call itself.

`memory(none)` and not `readnone`: LLVM 16 folded the old spelling into one
`memory` attribute whose value encodes the effects, and LLVM 22 rejects the old
name outright — *"Attribute 'readnone' does not apply to functions"*. The bar
for that list is C's `__attribute__((const))`: reads no memory, writes none,
cannot trap, returns. Anything touching pyib's tables reads memory and does not
belong there however pure it looks.

### Verify

```bash
cargo build --release
python3.12 tests/run_compare.py     # tests/numeric_compare_paths.py
```

and in `tests/.codon/mandelbrot_adapted.ll` there is no `pyib_value_cmp` and no
`pyib_complex_abs_parts` at all.

## Finding 13 — the 2^53 check was a side exit, and side exits pin loops

**Implemented.** `sum`'s own work: **16.1 ms → ~0**. The binary is process
startup and nothing else, which is what Codon's has been all along.

Finding 9 got this benchmark from 245 ms to an `i64` loop running at about 1.3
cycles an iteration — near the floor for a dependent add chain, and still 16 ms
of work Codon does not do, because Codon does not run the loop. LLVM had the
answer the whole time:

```llvm
%3 = add i64 %i64_loop_seed_int6.i, 1249999975000000
```

sitting in the exit block while 50M iterations executed beside it. Two separate
things kept them.

### The trap was a branch out of the body

`emit_range_trap` branches to a trap block at the check. That is a **side
exit**, and a loop with one is a loop LLVM may not delete, vectorise or rewrite
in closed form — whatever it can prove about the values.

So the check became an `or` into a flag and the trap moved to the exit, where
`leave` reads it (`accumulate_overflow`). **Observationally identical rather
than merely close**: the region's subset forbids calls, allocation and IO, so
nothing between the offending iteration and the exit can be seen, and the
promoted slots are written back *after* the check, on a path the trap does not
reach. Same message, same exit status.

`tests/unguarded_errors.py` gains the two shapes that say so — a loop that
overflows, and one that overflows before a `break`, since `break` leaves through
a different edge.

### And the trip count was symbolic

With the side exit gone the body is three instructions and the loop still ran.
Scalar evolution *can* close a `sum += k` recurrence over a counted loop; it
declines when the bounds are unknown, because the closed form is
`n*(2a + (n-1)d)/2` and `indvars` judges that too expensive to expand against
symbols. `sum.py` writes `nums = range(50000000)` and then iterates `nums`, so a
global sits between the `MakeRange` and the `GetIter` and the pre-header was
reading its three bounds back out of the iterator's slots — as loads.

`constant_bounds` resolves them instead, through `ir::origin` — which exists to
follow a value through a global, and only for a global the whole program stores
once. With the constants in the pre-header the trip count folds, the recurrence
closes, and the loop is deleted outright.

**Both were needed.** The flag alone changed nothing measurable (15.9 ms against
16.1), because the loop was never branch-bound; the constants alone would have
left the side exit in place. That the first half moved no number is the useful
part of the record: it is a change that only pays off through the second.

### Verify

```bash
cargo build --release
python3.12 tests/codon_compare.py
```

and in `tests/.codon/sum_adapted.ll` there is no `i64_loop_yield` block at all.

## Finding 15 — a set hashed every integer through `frexp` and a shift loop

**Implemented.** `runtime/sets.c`'s `hash_double_cpython` now answers an
integral value in four instructions instead of walking `_Py_HashDouble`.
Measured on `tests/.codon/go_adapted.py`, whose `ZobristHash` keeps a set of
63-bit board hashes: **2.79s → 2.67s**, a 4.5% cut of the whole program.

`sample` on the running binary, sorted by leaf:

```
py_fn___main___Square_find        712
py_fn___main___Board_useful       433
pyib_deep_equal                   197
set_hash                          169     <-- 7% of the program
```

and inside `set_hash`, `frexp` from libsystem_m. A set membership test was
running a transcription of CPython's float hash: `frexp`, then a loop that
multiplies out 28 bits of mantissa at a time, then a rotate.

That transcription is not decoration — the slot a number lands in *is* its hash
modulo the table size, so a different function gives a different print order,
and `tests/set_order.py` compares that order against CPython's. But the function
the loop computes has a closed form for the values that actually reach it.
CPython's hash of an integer is `n mod (2^61 - 1)` with the sign carried out,
and for an integral double that is exactly what the loop arrives at:
`hash_double_cpython(3.0)` walks the mantissa to `3`.

`2^61 - 1` is a Mersenne modulus, so the reduction is a fold rather than a
division — `2^61 = 1 (mod M)`, so the top bits add to the low ones — and
`|n| < 2^63` bounds the quotient at 3, which makes one fold plus one
conditional subtraction the whole of it.

**The range is the part worth stating.** The obvious bound is 2^53, where a
double stops representing every integer, and it is the wrong one here: `go`'s
keys are `random.randrange(9223372036854775807)`, so every one of them is above
it, and a 2^53 fast path measured no change at all. The bound that matters is
where the *cast* is defined, not where the doubles are dense — and writing it as
a pair of comparisons rather than `fabs` is also what excludes a NaN and an
infinity, both of which compare false against everything.

### Verify

`tests/set_order.py` and `runtime_api::tests::a_set_iterates_in_cpythons_order`
both compare slot order against CPython's and are unchanged. The fast path was
also checked against the loop directly, over 4M values — random `int64`s, small
integers, random bit patterns reinterpreted as doubles, and the boundary cases
(`0.0`, `-0.0`, `-1`, `2^53`, `2^53+1`, `INT64_MIN`, both infinities, NaN) —
with no mismatch.

## Finding 16 — a dict probe left the file to read a hash it had already cached

**Implemented.** `pyib_hash_key` in `runtime/pyib_rt.h` now takes a string's
*cached* hash inline, and only a row that has never been hashed leaves the file.
Measured on `tests/benchmark_dataset.py`: **993ms → 893ms**, 11%.

Finding 3 is what makes a string-keyed dict affordable: a string's content hash
is cached in its row, so a group-by over 20M records hashes 64 distinct keys
once rather than 80M times. This is the call that was still wrapped around
reading that cache.

`sample`, again by leaf:

```
pyib_dict_find     291
hash_at            164     <-- the cache read
pyib_dict_store    150
main               124
```

`hash_at` is `pyib_hash_value`'s body: a depth check, a numeric test, then a
`switch` on the tag to reach the string arm, which loads one `uint32_t` and
returns it. Every probe paid the call and the switch to reach a single load.
`pyib_hash_key` already existed for exactly this reason — it takes the *numeric*
case inline and hands everything else on — so the fix is one more arm in it, and
the numbers say the string case belonged there just as much:

```
pyib_dict_find     222
pyib_dict_store    128
main                86
```

`hash_at` is gone from the profile entirely.

`set_hash` in `runtime/sets.c` now calls `pyib_hash_key` rather than
`pyib_hash_value` for the same reason: it is the same answer for every
non-numeric tag, and a string-keyed set gets the inline read too.

### Verify

```bash
cargo build --release
python3.12 tests/bench_compare.py --filter dataset
```

## Finding 17 — a method's parameters had no call sites at all

**Implemented.** `benchmark_objects` **1.11x**, `benchmark_dataset` **1.13x**,
`go` **1.02x**, and nothing in either corpus slower. Two wrong answers fell out
of it on the way; both are below.

Finding 15's profile is the entry point. `go` is 450 lines of classes, and its
inner loop reads

```python
if reference.pos != self.pos:
```

which compiled to a `pyib_deep_equal` call — the emitter's answer for a
comparison whose operand tags are runtime values. `PYIB_EMIT_IR=1` says why:

```
%3 = %2.pos                                  ; Top
%5 = %4.pos                                  ; Top
%6 = %3 != %5                                ; Bool
```

`AttrTags` exists to answer `%2.pos`, and it is the join of every `SetAttr` that
writes the name. The only store is `self.pos = pos` in `Square.__init__`, and
that parameter was `Top` — because `infer_param_tags` had two kinds of call
site, `CallStatic` and `CallValue`, and **a method call is neither**. Every
parameter of every method in every program was `Top`, so every attribute
assigned from one was `Top`, so every operation on one dispatched at runtime.

### Dispatch has no callee, so the name is the callee

`Tag::Object` is deliberately classless — the slot table is indexed by class id
at runtime — so a receiver names no class and a `CallMethod` names no unit.
`Program::closed_methods` answers with the name instead: the targets of
`x.find(...)` are every unit called `<Class>.find`, joined. That is the same
answer `AttrTags` and `Symbols::generator_methods` already give for the same
reason, and it over-approximates twice over — a subclass inheriting the method
is covered because the base's unit is in the list, and `xs.append(x)` on a list
would join into a user class's `append` if the program had one. Both directions
only ever *widen* a parameter, which is the safe way to be wrong.

Soundness is not the targets, it is whether every **caller** is visible, and
most of `closed_methods` is the list of ways one is not: a unit that did not
lower (the rule `hidden_callees` already applies to a named function), a dunder
(the runtime calls `__eq__` from a dict probe and `__repr__` from the printer,
and neither caller is in any IR), a name read as a value rather than called, a
`super()` call, a star call, a class carried as a value, and
`@staticmethod`/`@classmethod` — which bind something other than the receiver
first, and so break the one rule the join depends on.

### Four passes that were each other's missing input

The parameter tag was one link. Making it the answer took the rest of the chain:

* **The attribute join moved into the interprocedural fixpoint.** It ran once,
  afterwards, and it is one side of a cycle the parameter pass is the other side
  of: `square.move(self.color)` gives `move`'s parameter the tag of the
  attribute, and `self.color = color` gives the attribute the tag of the
  parameter. Run either alone and both read `Top`.
* **Seeded `Bottom`, not `Top`.** A pair of `Top`s is already a fixpoint — one
  that answers nothing — and `Top` is a ceiling a join never comes back down
  from. `attr_seed` starts every stored attribute at `Bottom`, the seed
  `infer_param_tags` has always given a parameter, and the constant `EMPTY` also
  stored there carries the pair to `Int`. `infer_param_tags` had to stop
  dropping its own `Bottom` entries mid-fixpoint for the same reason: a dropped
  entry reads `Top`, which pinned the attribute on the other side.
* **Attributes got element types.** `self.squares[pos]` read `Top` however
  plainly `__init__` filled the list, so every `square.move(...)` after it was a
  call on an untagged receiver. `AttrTags` now carries `GlobalElems`' answer for
  a name — joined over stores, appends and subscript stores, and refused
  outright for a name anything mutates without saying what it put in.
* **A block parameter carries an element type.** A comprehension lowers to an
  append inside a loop, so the list *is* a block parameter, and `list_elems` is
  cleared at the top of every pass of the per-unit fixpoint — the fact was
  learned on the back edge and thrown away before anything could read it.
  `param_elems_flow` is where it lives now, kept across passes the way
  `entry_locals` is.
* **A method call has a result type.** `board.useful_moves()` was `Top`, so a
  loop over it was a loop over nothing known. It is the join over the same
  targets, and the element type comes with it when every implementation agrees.

### Two wrong answers this uncovered

Neither is caused by the change; both were latent, and giving a value a tag is
what made the emitter take a path that had never been reached with one.

**A parameter taking its default was tagged from the other callers.**
`infer_param_tags` joined the tags at each call site positionally, and a call
that passes fewer arguments than the callee has parameters fills the rest from
the *defaults table*, at emission, with a value the IR does not contain. So

```python
def f(x=1):
    return x + x

print(f("a"))   # aa
print(f())      # 2 in CPython
```

printed `__main____main__`: `x` read `Str` from the one visible caller, and the
default `1` was concatenated as a string id. A keyword argument had the same
shape — it fills a parameter this pass cannot name. Every parameter a call site
does not fill *positionally* now widens to `Top`.

**An `i64` loop over a list handed the body the index.** `int_loops::eligible`
took any `ForIter` header whose values were all integers, and the region it
emits reads the iterator's three slots as `start`/`end`/`step` and counts
between them — which is a range's state, and for a list's iterator is its index,
its length and one. Nothing checked, because nothing had to: a list's element
had no tag, so the loop was refused a step later for a different reason. Giving
an attribute or a parameter a real element type made a list's element `Int` and
this shape reachable, and `tests/for_loop_ir.py` said so immediately —
`early([4, 5, 6], 5)` answered `-1` and `leaks([1, 2, 3])` answered `2`, both of
them the index rather than the element. The header now requires the iterator's
source to be a `Range`.

### What it did not fix

One follow-up removed another false fixpoint. Parameter list-element
observations used to accumulate across the inner analysis rounds. If an early
round knew an argument was a list but could not yet name its element, it stored
`None`; later rounds could not replace that answer. Rebuilding the observations
each round, as tuple shapes and callable sets already do, lets `go` infer
`UCTNode.wins` and `UCTNode.losses` as `Int` through its `path` list. That change
made `go` another **1.05x** faster over five runs (2.901 s to 2.770 s).

Its `pos` attribute is still `Top`. The cycle it sits in — `Square.pos` to
`EmptySet.add`'s parameter to the `empties` element type to `useful_moves`'
return element to `UCTNode.select`'s return and back to `pos` — has `Int` at
every entry point and settles on `Top` anyway. `benchmark_objects` at 1.11x is
the same mechanism on a program with no such cycle, and is the number to read
for what it does.

### Verify

```bash
cargo build --release
python3.12 tests/run_compare.py
python3.12 tests/bench_compare.py
```

## Finding 18 — the shortest float repr was found by asking libc five times

**Implemented.** `runtime/shortest_float.c` computes the shortest
round-tripping decimal directly; `pyib_format_number` in `runtime/strings.c`
now only lays the digits out. Measured on a loop rendering non-integral floats,
`pyib_format_number` alone: **756 ns → 26 ns a call**, about 29x — which is
the same 29 the gap between `str` of a float and `str` of an int was, so that
gap is now gone rather than narrowed.

The question that found it was a comparison rather than a profile:

```
str(int)                     26.2 ns/call
str(non-integral float)     751.2 ns/call      29x
```

A leaf profile of a `str(i + 0.5)` loop says where the 751 goes, and it is not
pyib:

```
__dtoa         396
__vfprintf     202
__sfvwrite     112
__Bfree_D2A     67
__quorem_D2A    41
__lshift_D2A    31
localeconv_l    28
```

~90% of the program inside libc's number formatting, and `__dtoa` — libc's
arbitrary-precision decimal conversion — is the largest single leaf.

**The mechanism is a search where there did not need to be one.** CPython
prints the shortest decimal that reads back as the same double, and
`pyib_format_number` found it by bisecting on the digit count: format at `p`
digits with `snprintf("%.*e")`, read it back with `strtod`, and see whether the
bits survived. Sixteen candidate lengths means five bisection steps, and each
step is a full `dtoa` and a full `strtod`. The digits are computed five times
over and four of them thrown away.

Ryu computes them once. A double is an integer times a power of two, so the
decimals that read back as it are exactly those inside a half-ulp interval
around it; scale that interval into integers with a 128-bit multiply by a
tabulated power of five, then drop digits off the right while the interval still
holds one. Three multiplies, a short loop, and no round trip. The tables are
10 KB, generated by `runtime/gen_pow5_tables.py` — arbitrary-precision Python
computing what a mistyped limb would silently corrupt, and asserting the bounds
the C file relies on rather than restating them.

**The whole-number fast path went with it.** `str(42.0)` used to short-circuit
to `snprintf("%.0f.0")` to skip the bisection. That `snprintf` is ~150 ns and
the general path is now ~25, so the special case had become the slow one. What
it was protecting — that the shortest form pads back out to the exact integer —
holds anyway, and is argued at the deletion.

### Where the time went afterwards, and why none of it is assembly

Worth recording, because the obvious next question about a pure-integer kernel
is whether hand-written x86 would buy anything, and the answer is no for a
reason a profile shows and a reading of the code does not.

Ablating each phase, on `str(i + 0.5)` — the loop the 751 ns above was measured
on:

```
the whole conversion                40.5 ns
    without the digit-removal loop  11.1      <-- the loop is 29.4 of it
    without writing the digits      38.3      <-- writing them is 2.2
```

So it is one loop, and the loop was running **11.3 iterations a call** where a
random double runs 1.2. The reason is a shape rather than a constant. `i + 0.5`
is exactly representable, so all three of its bounds scale exactly, so it lands
in the branch that has to track whether each dropped digit was a zero — and
that branch had no drop-several-at-once step, only a single-digit one. The
values with exact bounds are not an exotic corner: they are the small multiples
of a power of two or five — `1.5`, `0.25`, every integer — which is what
anybody writes down, and they are also the values whose shortest form is
furthest from the seventeen digits the loop starts at. The ones that needed the
wide step most were the only ones not getting it.

Both branches now drop four digits at a time while four will go, then at most
one pair and at most one single — at most, because once four more will not go
there are three left at the outside, which is what turns the last two rungs
from loops into `if`s. `str(i + 0.5)` went from 11.3 steps a call to 3.8, the
conversion from 40.5 ns to 24.5, and `pyib_format_number` from 39 to 27.5.

Re-ablating after that, the pieces that were left:

```
scaling: the three 128-bit multiplies and the exactness flags   6.7 ns
decimal_length                                                  1.6
write_digits                                                    1.6
the ladder                                                     ~15
```

Still the ladder. What it was doing turned out not to be a search at all.
Counting, in the exact-bounds branch, the digits dropped against the trailing
zeros `vr` already had:

```
str(i + 0.5)   trailing zeros 11.30   digits dropped 11.30
str(i * 0.1)   trailing zeros 12.91   digits dropped 12.91
```

Equal, to two decimal places, because they are the same digits. A value with
exact bounds is a value whose decimal terminates, and its seventeen-digit form
is that decimal followed by zeros. The ladder was walking those zeros off one
group at a time, dividing three numbers and updating four flags per group, to
discover each time that the interval permitted what could not have been
refused: when `vr` scaled exactly, `vr` **is** the value, so a candidate that
differs from it only by dropped zeros is the value too, and reads back as it
whatever the interval turns out to be. There is nothing to test, and nothing
to track either — a dropped zero is precisely what leaves `vr_exact` true and
`last_removed` zero.

So the zeros now go first, in four rungs of 8, 4, 2 and 1, and the test is a
multiply rather than a division: `10**k` divides `n` when `2**k` does and
`5**k` divides `n >> k`, and multiplying by `5**k`'s inverse modulo `2**64`
both answers the second question and performs the division. The interval
ladder still follows, for the digits that go by rounding rather than by being
zeros, and for `str(i + 0.5)` it now runs **zero steps a call** — down from the
11.3 single-digit steps it started at.

```
str(i + 0.5), 5-digit values     29.2 ns → 22.4      the shape this is for
str(i + 0.5), i to 65536         24.5    → 21.7
str(i + 0.5), i to 4M            27.4    → 26.1      8 digits, few zeros to strip
random bit patterns              26.7    → 26.8      no exact bounds, untouched
```

The win scales with how much shorter than seventeen digits the value is, which
is to say with how likely anybody was to type it.

**What assembly would buy: nothing measurable.** The loop is not doing anything
clumsy — clang divides by 100 as `shr 2; mul; shr 2`, keeps the whole body at
20 instructions with three multiplies, and writes digit pairs in 13
instructions with two. The one piece of slop in the file is a dead `shr` per
128-bit multiply, where clang materialises the high half of a shift whose low
half is all that is returned: three instructions a call, against a loop that
was costing a hundred. And there is nothing vectorisable — no byte loop, no
elementwise kernel, seventeen bytes of output at the very most. Every gain here
came from doing less arithmetic, not from expressing the same arithmetic
better.

**Where this stops.** The conversion is now 19–27 ns depending on the shape of
the value, against 26.2 ns for `str` of an int, so it costs about what
printing an integer costs and the thing it sits inside — allocating the
string, and eventually writing it — is the larger half. What is left is 6.7 ns
of scaling that three 128-bit multiplies and a table load will not go below,
and eight to twelve of removal on the values that need rounding rather than
zero-stripping. Taking that last part would mean Dragonbox or Schubfach, which
choose the decimal exponent up front so that almost no digits need removing —
a different algorithm, a second 10 KB table, and a fresh correctness argument,
for single-digit nanoseconds on a call that no longer stands out in any
profile. It is written down here rather than done.

### It was also wrong

The bisection did not merely cost five round trips; it answered a slightly
different question, and for 92 of the 4094 powers of two it got a different
answer from CPython:

```
2**-1018   cpython  7.120236347223045e-307
           pyib     7.1202363472230444e-307
```

`snprintf("%.15e")` gives the *nearest* sixteen-digit decimal, and the
bisection asked whether that one round-trips. Usually those are the same
question. They come apart when the rounding interval is lopsided, which is
exactly what a power of two is: the values below it are spaced half as far as
the values above, so the interval reaches further up than down. Here the
nearest sixteen-digit decimal is `...044e-307`, below the value and outside the
narrow lower half; the one above it, `...045e-307`, is inside the wide upper
half and reads back correctly. libc was right at every step and the search was
still looking in the wrong place, which is why no amount of trusting `snprintf`
would have found this.

Ryu carries that asymmetry as a term — `mm_shift`, the one bound that is a
quarter ulp away rather than a half — so the case is not special to it.

**Nothing caught it**, and `tests/fuzz_float_repr.py` exists precisely to. Its
corpus is mostly random bit patterns, and a power of two is a zero mantissa: one
pattern in 2^52. The corpus now includes every power of two and the neighbours
either side, exhaustively rather than sampled, because which exponents are
affected follows no pattern worth predicting — 92 of 4094, across 46 exponents,
with nothing joining them.

### Verify

```bash
python3.12 runtime/gen_pow5_tables.py > runtime/pow5_tables.h   # reproduces byte for byte
cargo build --release
python3.12 tests/fuzz_float_repr.py
python3.12 tests/run_compare.py
```

The differential work behind the number above was done at the C level, because
the conversion is C and the corpus needed to be tens of millions of values
rather than tens of thousands: the old implementation and the new one linked
into one binary, compared over **41M values** covering every one of the 2047
binary exponents against 20k mantissas each plus the mantissa extremes, and over
**30M** random bit patterns and program-shaped decimals. The only disagreements
were the 92 above, and every one of them is CPython agreeing with the new side.
Against CPython's `repr` directly: the whole of `fuzz_float_repr.py`'s corpus,
3M further values, and all 8188 powers of two and their neighbours —
exhaustive over that class — with no difference.

## Finding 19 — `.sort()` lost to CPython on every shape of input

**Implemented.** `pyib_list_sort` and `pyib_sorted_by` in
`runtime/containers.c` now merge the runs a list already has, rather than
doubling up from runs of one. Measured against the real runtime on 100,000
elements, best of several runs:

| list | before | after | CPython |
| --- | --- | --- | --- |
| shuffled ints | 16.9 ms | **9.8** | 13.1 |
| already sorted | 7.4 | **0.29** | 0.33 |
| reversed | 9.1 | **0.83** | 0.33 |
| nearly sorted, 1 in 100 out of place | 8.5 | **2.3** | 0.61 |
| 32 distinct values | 15.0 | **6.5** | 6.4 |
| random strings | 64.7 | **30.6** | 16.5 |

and `sorted(key=...)` on the same 100,000: shuffled 24.3 ms → 14.4, sorted
14.0 → 2.2.

**The question that found it was the yardstick, not a profiler.** An earlier
profile had named `pyib_list_sort` as half of its driver and left it there, as
a comparator to specialise. Timing the same call against `list.sort()` says
something else: pyib was **21x slower than CPython on a sorted list**, 22x on a
reversed one, 15x on a nearly sorted one, 2.6x on one with many duplicates, and
level only on shuffled input. It lost every case. A compiler with unboxed
doubles losing to an interpreter sorting boxed integers through
`PyObject_RichCompare` is not a constant-factor problem.

**It was doing the same work whatever it was given.** The sort was a bottom-up
merge from width 1: ceil(log2 n) passes over the whole array, every time,
because nothing looked at the input. CPython's Timsort finds the ascending runs
first, so a sorted list is one run and costs a scan. That is the whole of the
20x — a sorted list of 100,000 was being merged seventeen times to discover it
was sorted.

Two more things came off it in passing:

  * **The array was copied back after every pass.** The merge wrote into
    `scratch` and then a loop copied all of `scratch` into `items`, so every
    pass moved the same bytes twice. The two buffers now swap roles and the sort
    returns the one holding the answer.

  * **`pyib_value_cmp` was a call out of the file per comparison.** Every tag in
    a list is a number in nearly every list a program sorts, and that function's
    answer for two numbers is one `<` and one `>`. Establishing it once, in the
    pass that was already copying the elements, lets the comparison inline.

`sorted(key=...)` had a second copy of the same merge over a 32-byte element
holding the value, the key and both their tags. It now shares the one
implementation, sorting the *keys* with each carrying its element's index --
sixteen bytes, in the padding the tag was leaving behind — and gathering the
elements once at the end.

### The reverse flag that cost half the sort

`sorted(reverse=True)` was a flag on the comparison, and threading it into the
shared comparator alongside the numeric one halved the sort's speed: 100k
shuffled ints went 9.5 ms → 11.6, random strings 31.6 → 64.5, while a sorted
list — which barely compares — did not move at all. With one flag clang
specialises the merge for each answer and the comparison folds to two
instructions; with two it stops cloning, and every comparison pays for a branch
whose answer was fixed before the sort began.

`reverse` is now a direction rather than a flag: the keys go in backwards and
the elements come out backwards, with the same ascending sort in between. That
is CPython's own trick — it reverses the array, sorts, and reverses again — and
it is what keeps the result stable, since reversing twice restores the original
order among equal keys. Neither reversal costs a pass here: both are just the
direction a loop that had to run anyway walks in.

### A string list is the other list people sort

The comparator knew about numbers and nothing else, so a list of strings paid a
call out of the file and a tag dispatch per comparison — while `pyib_string_cmp`
called directly is 5.8 ns against CPython's 19.0 for the same comparison, three
times *faster*. The pass that establishes "every tag is a number" now also
establishes "every tag is a string", and the comparator has an arm for it.
Sorting 100k random strings: 36.3 ms → 31.2, with shuffled ints picking up 7%
and nothing losing.

The first attempt lost 10–19% on the cheap shapes, and the cause was not the
comparator: asking the tags a second question had been written as a second pass
over them, and on a sorted list — where the sort itself is a scan and a copy —
an extra pass over 100k tags is a measurable share of the whole. Folded back
into the pass that was already filling the elements, the losses go away. That
is the same shape as the `reverse` flag above: on a sort that is already
adaptive, what used to be rounding error is now the cost.

### The sweep that found nothing, and the harness that lied three times

The question that found this sort — *which runtime primitive is slower than
CPython's?* — was then asked of everything else the runtime does: dict store
and lookup on int and string keys, set add and membership, `str` concat, find,
replace, split, upper, startswith, slice, compare, equality, join and
construction, list append, `in`, `sum` and `min`. **Nothing else is behind.**
Read-only operations win by 3x to 25x — `find` is 5.7 ns against 54.7, and
`startswith` 1.9 against 46.8 — and every allocating one wins too once it is
measured properly.

The sweep is `tests/bench_runtime.py` now, so the question can be asked again
without rebuilding the apparatus, and so the four ways of getting the answer
wrong below are written where the next person measuring will meet them.

*Measured properly* is the finding worth keeping. Three separate times the
first number said pyib was 2x to 16x slower, and three times it was the
harness:

  * **Linking the runtime as objects.** A compiled program has the runtime's
    bitcode merged into its module before optimisation, so calls inline. A
    harness that links `.o` files does not, and every runtime call is a real
    call. `dict store` read 142.7 ns that way and 48.8 with `-flto`.

  * **Never freeing.** A loop that builds 400k strings and keeps them measures
    a string table growing through 400k cold rows, not what it costs to make a
    string. `str new` read 174.5 ns accumulating and 44.9 releasing each
    temporary, against CPython's 97.5 — which was releasing, because CPython
    frees a discarded string immediately. `str.split` read 1309 ns against
    CPython's 114, and 98.5 once the six parts it produced were released.

  * **Sharing a process.** Benchmarks run after 800k live allocations are not
    measuring themselves. Building a 400k-entry int dict read 225.7 ns an
    element in a program that had already built two 400k string collections,
    and 55.2 in one that had not. `list append` read 78.1 ns after the string
    benchmarks and 7.6 on its own — against CPython's 16.2.

None of the three is exotic and each produced a plausible, wrong, and
actionable-looking finding. The rule they add up to: a runtime benchmark has to
match the shape of a program — the same inlining, the same lifetimes, and
nothing else already resident — or it measures the harness.

### Four attempts at the instruction level, all rejected

The merge is now the sort, and it is a pure-integer loop with an unpredictable
branch in it, which is the textbook shape for hand-tuning. Three things were
tried and measured on 100k elements; all three are worse, and they are recorded
so the next reader does not spend the afternoon again.

**A branchless merge.** The inner step picks the left run or the right one per
element, and on shuffled input that branch is a coin flip. Written as a ternary,
clang turns it straight back into a branch — the emitted loop still ends `test
eax, eax; jle`, with no `cmov` anywhere. Forced branchless with an XOR mask over
the two pointers, so there is nothing left to turn back:

```
shuffled ints    10.9 ms -> 14.2      0.77x
many duplicates   7.7    -> 13.2      0.58x
random strings   35.2    -> 65.8      0.54x
```

Worse everywhere, and the reason is the thing that makes the branch affordable:
a mispredicted branch costs a pipeline, but a `cmov` makes the next iteration's
loads wait for this iteration's comparison. The loop body is a sixteen-byte copy
and a comparison, which is enough work for the out-of-order engine to speculate
through — so guessing and occasionally being wrong beats never guessing. For
strings the comparison is a call, and the branch is hidden behind it entirely.

**Specialising the whole sort per comparator kind.** clang does not clone the
merge on `kind`: the emitted loop tests it twice per comparison, on a value that
is fixed before the sort starts. Forcing three copies with `always_inline` and a
switch removes those tests and loses more than it gains — 0.52x on strings,
0.57x on nearly sorted, 0.77x on shuffled ints — because three inlined copies of
the sort do not fit where one did.

**Specialising only the run scan**, which is small enough not to bloat: 1.37x on
an already sorted list, and 0.97x on everything else. In milliseconds that is
0.11 gained against 0.2 to 1.0 lost, so it goes too.

**Non-temporal stores**, once the sort's remaining cost turned out to be moving
bytes rather than comparing them. A store-heavy loop is where `movntdq` earns
its keep: it writes straight to memory and skips the read-for-ownership that an
ordinary store pays. On a one-way copy of 16-byte elements it does exactly that
— 0.87 ns an element against 1.16 — which looks like the answer.

It is not, and the reason is the access pattern rather than the instruction.
The sort ping-pongs: every pass reads back what the last one wrote. Measured
over eleven passes, which is what a nearly ordered list needs:

```
                        200k      1M       4M
ordinary stores      1.20 ns   1.23    1.32   per element moved
non-temporal stores  1.85      1.92    1.93
```

1.5x slower everywhere, because skipping the cache wins the write and loses the
read. This machine also has a 260 MB L3, so even a 4M-element sort is resident
and nothing was memory-bound to begin with — there was no read-for-ownership
traffic to save.

**What the ceiling actually is.** Moving one 16-byte element in that pattern
costs 1.20 ns at best, and the sort spends 2.34 on nearly ordered data, so it is
already within a factor of two of a bare `memcpy` — there is no factor of four
hiding in the instructions. The same measurement at eight bytes an element is
0.53 ns, 2.2x less and linear in the bytes. The lever is the size of the thing
being moved, and shrinking it is a C change.

What is left at the instruction level *in the sort* is nothing: each time the
gap turned out to be the work being done, not the instructions doing it. The one
place in the runtime where the answer came out the other way is finding 20, and
what separates it from these five is written there.

### Galloping, and what it turned out not to be for

Trimming was the thing left on the list: the runs a nearly ordered list is made
of barely overlap, so the front of the left one is usually all below the right
one and the back of the right one all above the left. Two searches per merge
find where those stretches end and each goes across in a `memcpy`, with no
comparison per element. Measured on 200k elements, eight alternating runs of
each binary, best of each:

```
nearly sorted, 1 in 100 out of place    6.15 ms -> 5.15    1.19x
shuffled ints                          27.70    -> 28.33   0.98x
32 distinct values                     18.90    -> 19.35   0.98x
sorted, reversed, random strings                           1.00x
```

**Timsort's other half was tried first and is not here.** Counting how many
times in a row each run wins, and galloping once one reaches seven, is what
CPython does — and it measured **0.74x on shuffled ints**. The failed gallops
are not the problem: seven wins in a row is a 1-in-128 accident on shuffled
input. The problem is that the counting lives in the merge loop and is paid per
element whether it ever fires or not, and two increments and two compares are a
lot beside a comparison that is two instructions. CPython can afford it because
its comparison is a `PyObject_RichCompare` call. Moving the search to the top of
the merge — Timsort's `merge_at` prologue rather than its inner loop — costs
per merge instead of per element.

**And then it had to be made conditional anyway.** Trimming only pays when the
runs barely overlap, which is a property of the list rather than of the merge: a
shuffled list interleaves at every scale and no merge in it is ever worth
trimming. Unconditional, the two searches cost 8–10% on shuffled ints and on a
list of 32 distinct values. A sort now spends four failed trims learning that
its list is not that shape and stops.

### The gap that is left is movement, not comparison

The 1.19x is real and it is not the 4x that separates this from CPython on
nearly ordered data. Counting what the sort actually does, at 200k:

```
                 passes   comparisons/elem   element moves/elem
shuffled             17              17.11                16.76
nearly sorted        11               3.44                10.99
sorted                0               1.00                 0.00
```

Comparisons on the nearly sorted list are already down to 3.44 — the trimming
works, and there is very little left there to win. What is left is the 10.99:
eleven passes, each of which moves every element from one buffer to the other,
sixteen bytes at a time. No amount of not comparing removes that.

Which points at the element rather than the algorithm. A `pyib_element` is a
double, a tag and the sort's own field — sixteen bytes — and for the list that
is all one tag, which is nearly every list anybody sorts, fifteen of those bytes
per element per pass are moving a value that never changes. Sorting the doubles
alone and permuting the tags once at the end would halve the traffic on exactly
the shapes that are bound by it. That is the next thing, and it is not
galloping.

### Halving the element

The measurement above said the sort was moving bytes, not comparing them, and
that a move of eight bytes costs 0.53 ns against 1.16 for sixteen. So the
element got smaller.

A `pyib_element` is a value, a tag and the sort's own field. A list whose tags
are all the *same* tag does not need any of that: afterwards every tag is the
tag it already was, so only the values have to move — and they can move where
they lie, instead of being copied into a working array at the start and back
out at the end. That is nearly every list anybody sorts: all `int`, or all
`str`. A list of mixed `int` and `float` is not, and keeps the tagged sort,
because there a tag has to travel beside its value or `1` and `True` come out
in the wrong order.

```
n = 200,000                    tagged     values     CPython
shuffled ints                  28.1 ms     24.7       40.9
already sorted                  1.53        0.47       0.68
reversed                        1.57        0.45       0.88
nearly sorted, 1 in 100         5.32        2.89       2.52
32 distinct values             19.5        16.1       19.1
random strings                 85.6        78.2       53.1
```

Sorted and reversed gain most — 3.3x and 3.5x — because for them the two passes
that were copying elements in and out *were* the sort. Nearly sorted, the shape
this whole thread of work was aimed at, gains 1.84x.

### Where the sort ended up

Against the bottom-up merge this replaced, on the same 200,000 elements, with
CPython beside it:

```                              before     after     CPython
shuffled ints                  42.6 ms     25.9       40.9      1.65x
already sorted                 16.5         0.48       0.68     34.6x
reversed                       20.6         0.53       0.88     39.0x
nearly sorted, 1 in 100        19.2         3.15       2.52      6.1x
32 distinct values             36.5        16.5       19.1       2.2x
random strings                150.7        80.1       53.1       1.9x
```

It started behind CPython on every one of those, by as much as 22x. It is now
ahead on four of six, 1.25x behind on nearly sorted, and 1.51x behind on
strings — which is `pyib_string_cmp` reached through two table lookups per
operand, and is the next thing here if there is one.

### What is still behind

Nearly sorted is 1.25x off CPython and random strings 1.51x; everything else is
ahead. The strings gap is the per-comparison cost of `pyib_string_cmp` through
`pyib_value_cmp`'s tag dispatch and two table lookups per operand. Random strings (31.2 against 16.5) is what is left after the string arm above:
the merge itself, moving sixteen bytes an element, and two table lookups per
operand inside `pyib_string_cmp`. Both are left.
## Finding 25 — a string's content hash was one dependent multiply per byte

**Implemented.** `runtime/equal.c`'s string arms now go through `hash_bytes`,
which on AArch64 is one `__crc32d` per eight bytes finished through the
`mix32` finaliser, and elsewhere a two-lane 64-bit loop. Measured on
`tests/benchmark_string_keys.py` — 1M inserts then 1M lookups, all with
freshly built ~30-byte keys so every probe hashes cold content: **470 ms →
404 ms (1.16x)**. The hash alone, 30M keys of 30 bytes in a C harness: **12.6
ns → 2.1 ns (6.0x)**.

Finding 3's comment named the cost without fixing it: "FNV is a byte at a
time and its multiply is a dependency chain." That shape is what no compiler
can repair — `hash = (hash ^ byte) * prime` carries the accumulator through
one multiply per byte, so a 30-byte key is a 30-long chain, ~90 cycles at 3
cycles a multiply, and `-O3 -mcpu=native` vectorises none of it. The two
benchmarks that key on strings did not show it, for opposite reasons:
`benchmark_dataset` hashes 64 distinct keys once and then reads finding 16's
cache, and the corpus otherwise probes with strings that already exist. What
pays the loop is a *fresh* key — one built by `str + str`, the parser's case —
and `benchmark_string_keys.py` is that, written for this.

The ARMv8.1 CRC extension is the fix the hardware already ships: `__crc32d`
consumes eight bytes in one instruction at single-cycle throughput, so a
30-byte key is four CRCs and a tail. It is enabled by default in both clangs
this runtime is built with — verified with `-dM -E`, `__ARM_FEATURE_CRC32` is
set with no flags — so the `#if` selects the path rather than a build flag.
Two things around the instruction are the actual work:

* **A CRC alone is not a mixer.** It is linear over GF(2) — `crc(a) ^ crc(b)`
  is `crc(a ^ b)` up to a constant — so short keys differing in a few bytes
  would land in adjacent slots, and the probe table reads the low bits. The
  accumulator finishes through `mix32`, the splitmix finaliser
  `pyib_hash_double` already trusts, with the length folded in beside it so
  the tail paths cannot collide by construction.
* **The seed still folds in the tag**, where the FNV offset basis did, so a
  str and a Path of the same text hash apart — the only arm of the equality
  obligation content hashing carries: a Path never equals a str.

The `#else` half is the same idea without the instruction: two independent
64-bit accumulators, eight bytes each per step, so an out-of-order core has
two chains to overlap where FNV gave it one. Nothing but the hash changes —
both are pure functions of content and seed, which is the whole obligation,
and the cache column's `0`-means-cold sentinel is preserved by the same `0 →
1` remap that was there.
### Verify

```bash
cargo build --release
python3.12 tests/run_compare.py     # list_sort_order.py, list_methods_sort.py
```

The differential work was done at the C level, against the real runtime linked
into a harness: the implementation being replaced kept beside the new one, and
every sort compared **element and tag**, since stability is the property at
risk and only the tags show it — `1`, `True` and `1.0` compare equal and print
differently. 10,320 `.sort()` calls and 7,560 `sorted(key=..., reverse=...)`
calls over every length from 0 to 40 plus random lengths to 5,000, across six
shapes: heavy ties, sorted, reversed, shuffled, ties spread across the `int`,
`float` and `bool` tags, and strings. No difference in any of them. Clean under
ASan and UBSan.

## Finding 20 — the one thing assembly could do

**Implemented.** `count_characters` in `runtime/strings.c` counts UTF-8
characters sixteen bytes at a time. In the runtime, timing `len()` of a string
that has not been measured yet:

```
64 bytes        39.2 ns -> 20.2     1.94x
1 KB           214.8    -> 67.1     3.20x
64 KB           13.3 us ->  4.6     2.86x
```

and the counting alone, away from the allocation that dilutes the large case:
1.3x at 32 bytes, 2.5x at 128, and **3.9x at a kilobyte and above**.

**Why this one and not the five before it.** Five instruction-level attempts are
recorded under finding 19 and every one of them lost. They have a shape in
common: each tried to change the *control* of a loop whose work was already
minimal — a branch swapped for a `cmov`, a flag specialised away, a store told
to skip the cache. There is nothing to win there, because the loop was not
spending its time on control.

This one is the other thing. Counting characters is one independent test per
byte with no loop-carried dependency and no branch — the definition of
vectorisable — and it runs over kilobytes. That is what a vector unit is for,
and it is the only place in the runtime shaped like it that was not already
going through libc's own vectorised `memcmp` or `memchr`.

**clang does vectorise it, into the wrong shape.** The plain loop compiles to 28
SSE instructions doing a masked add, which is 11.6 us over 64 KB. The idiom is
different: a continuation byte is 0x80..0xBF, which read as *signed* is
-128..-65, so "begins a character" is one `pcmpgtb` against -65 with no masking
at all. That leaves -1 in each lane that counted, so subtracting it from an
accumulator tallies them, and `psadbw` adds the accumulator's bytes at the end.
Two instructions per sixteen bytes in the inner loop. It is not something a cost
model finds; it is something you have to know.

Nothing here is past SSE2, so it needs no build flag and no runtime dispatch.
The obvious alternative — `pmovmskb` and a popcount — is half the speed unless
the build asks for SSE4.2, because `__builtin_popcount` without it expands to a
dozen instructions. A portable SWAR version over `uint64_t` was measured too and
is 1.3x, held back by the same software popcount, so it is not worth a second
code path.

**Where it is reached from.** `len(s)`, `s[i]`, every slice, `center`, `ljust`,
`rjust`, `zfill`, and format-spec widths all ask for the character count, and
the ASCII fast paths in `pyib_str_char_at` and `pyib_str_slice` are gated on it.
The answer is cached per string, so a program pays it once per string — which
for something that reads a file and takes its length is one pass over the file.

### Verify

The result has to match the loop it replaces on *invalid* UTF-8 as well, since
neither validates: 12,040 strings at every length from 0 to 300, over random
bytes, all-continuation bytes, ASCII, two-byte sequences, and a corpus of the
boundary bytes 0x7F, 0x80, 0xBF, 0xC0, 0xC1, 0xF4 and NUL. No difference, and
clean under ASan and UBSan.

## Finding 21 — `-march=native` is passed and every runtime function ignores it

**Implemented** in `link_runtime_bitcode`: the two attributes come off every
runtime definition at the same point the definitions are made internal.

It was measured before it could be built -- this container has no LLVM 22 --
and built afterwards by pointing inkwell at `llvm18-1-prefer-dynamic`, setting
`build.rs`'s `INKWELL_LLVM_MAJOR` to match so the runtime bitcode is emitted at
all, and passing `PYIB_RT_CLANG=clang-18`. Neither of those edits is part of
the change; they are how it got checked, and both are reverted here.

`src/main.rs` compiles every generated program with `-march=native`, and says
why: "Codegen for the machine the program will run on, not the baseline ISA.
Auto-vectorization of string scans and container loops is what this buys."
For the program's own code that is true. For the runtime's it is not, and the
reason is one pair of attributes.

`build.rs` emits the runtime bitcode with a plain `-O2`, so every function in it
carries

```
"target-cpu"="x86-64"
"target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87"
```

— the baseline. **LLVM's per-function target attributes win over the command
line**, so the `-march=native` that `main.rs` hands the second clang is
discarded for every one of them. Stripping the two attributes out of the same
bitcode, on a 1 KB scan:

```
                      as shipped   attributes stripped
the plain byte loop      182.3 ns              125.0     1.46x
the SWAR loop            137.9                  47.5     2.90x
hand-written SSE2         49.5                  47.3     1.00x
```

and across all 28 rows of `tests/bench_runtime.py`, built the two ways the
pipeline actually builds:

```
one stage, -march=native from the front   faster on 19 of 28, up to 1.36x
pyib's two stages, as shipped             faster on  5 of 28, up to 1.14x
```

So the flag is delivering about a quarter of its reach, and the missing part is
not a tuning question — it is that the runtime half of every compiled program is
being generated for a 2003 CPU.

**Two things follow that are worth stating separately.**

Deferring optimisation is not the fix; the attributes are. Emitting the bitcode
at `-O1`, or at `-O2 -fno-vectorize`, does not let the final `-march=native`
recover what the first stage left alone — it is *worse*, 281.9 ns against 182.3.

(An earlier draft of this finding said the second clang does not re-run the loop
vectorizer on `-x ir` input at all. That was wrong, and wrong in a way worth
recording: both arms of the experiment carried the baseline attributes, so what
looked like "the vectorizer never runs" was the vectorizer running against a
target with no vector registers. Given correct attributes it vectorizes — see
finding 23, which measures it.)
What stripping them buys is instruction selection, and that is the 1.46x above.

### What it is worth on whole programs

The numbers above are per runtime function. What a *program* gets is those
multiplied by how much of its time is spent in the runtime, which is the honest
figure and a much smaller one. Both compilers built from the same tree, the
same eleven programs, best of nine runs twice over:

```
benchmark_objects       9.76 ms -> 8.79   1.111x
benchmark_dataset    1140.21 -> 1066.80   1.069x
benchmark_strings      14.39 -> 13.84     1.040x
benchmark_alloc         8.25 -> 7.95      1.038x
benchmark_dict         14.37 -> 13.85     1.037x
benchmark_n_queens     20.97 -> 20.86     1.005x
benchmark_generators   10.27 -> 10.23     1.003x
benchmark_float        57.34 -> 57.21     1.002x
benchmark_sort         15.24 -> 15.25     0.999x
fib                   282.20 -> 283.04    0.997x
benchmark_knapsack      4.52 -> 4.61      0.979x

geometric mean over 11: 1.0248x
```

`fib` is the control and it lands where a control should: 0.997x. Its inner
loop is integer arithmetic in generated code, calls no runtime function, and
`-march=native` was already reaching it -- so a change that only touches runtime
attributes must do nothing there, and does. `benchmark_knapsack` at 0.979x is
the same shape with the loss inside run-to-run spread. The programs that move
are the ones that spend their time in the runtime: object field access, the
dataset build, string work, allocation, dict.

2.5% for deleting two strings from an attribute list is a good trade, and the
reason it is not 46% is that most of these programs are mostly not runtime.

**Verified in the built compiler, not just in a bitcode experiment.** In the
final module for a small float program, before the change seven attribute
groups carry `"target-cpu"="x86-64"` and between them cover every one of the
twelve runtime-derived definitions. After it exactly one such group is left,
on the `declare` of libc's `fprintf` -- a declaration with no body, which is
nothing to lose. `tests/fuzz_float_repr.py` passes all 28,227 values,
`tests/memory_growth.py` holds all 22 allocation shapes inside their ceilings,
and all eleven programs above print byte-identical output either way.

And it is why finding 20's hand-written SSE2 is the right tool *here* and would
not be somewhere else. Given one stage and a wide target, clang turns the
portable SWAR loop into AVX-512 and it beats the intrinsics two to one — 23.7 ns
against 49.2. Through this pipeline it cannot, and the intrinsics win by 2.8x.
Hand-written vectors are the right answer exactly when the compiler is being
denied the target, which is the situation this finding describes and would
change.

## Finding 22 — `PYIB_PGO=1` collects an empty profile

**Implemented** in `src/main.rs`: `-fprofile-instr-generate` and
`-fprofile-instr-use` become `-fprofile-generate` and `-fprofile-use`. Four
characters, and they are the difference between PGO running and PGO appearing
to run.

`main.rs` compiles the module twice for `PYIB_PGO=1`, first with
`-fprofile-instr-generate`, runs it, and links the result with
`-fprofile-instr-use`. The comment calls this "clang's IR-level PGO", and that
is the one thing it is not: `-fprofile-instr-*` is the *frontend* instrumenter
and works off the clang AST. The input here is `-x ir`. There is no AST.

Running the same module both ways and asking `llvm-profdata` what came back:

```
-fprofile-instr-generate   (what main.rs passes)   Total functions:   0
-fprofile-generate         (the IR-level one)      Total functions: 492
```

A 576-byte profile with nothing in it, against 88 KB with real counts.

Repeated afterwards through the built compiler's own output, one small program
instrumented both ways and run once:

```
-fprofile-instr-generate    144 B of .profraw    Total functions: 0
-fprofile-generate         2832 B of .profraw    Total functions: 7
```

Seven is every counter-carrying function in that module. The 144 bytes are a
header and nothing after it.

And nothing errors: a file *is* written, so `train_profile`'s "no profile was
written" check passes, `-fprofile-instr-use` is added to the final link, and it
has nothing to apply. `tests/bench_pgo.py` exists to answer "does PGO pay on
this corpus", and would have been answering a different question.

What the technique is worth, with the profile it should have had — the same 28
rows of `tests/bench_runtime.py`, through the same two-stage pipeline, trained
on the benchmark itself so this is the ceiling and not the promise:

```
faster on 20 of 28, slower on 2, unchanged on 6

str startswith              1.45x
set contains miss, int      1.32x
set contains hit, int       1.21x
build a list of 400k ints   1.20x
sort: shuffled ints         1.12x
```

### What PGO is worth on this corpus, measured for the first time

`tests/bench_pgo.py` exists to answer "does PGO pay here", and until the flag
was fixed every number it had ever printed was about an empty profile. Its
first honest run, eleven programs, each trained on itself (so this is the
ceiling of the technique, not its promise):

```
benchmark_dict         20.7 ms -> 12.1    1.713x
benchmark_strings      14.7 -> 11.4       1.295x
benchmark_dataset    1130   -> 882.4      1.276x
benchmark_n_queens     21.4 -> 19.8       1.079x
benchmark_alloc         8.0 -> 7.6        1.048x
benchmark_objects       9.0 -> 8.6        1.043x
benchmark_sort         15.8 -> 15.4       1.025x
benchmark_float        58.3 -> 57.8       1.007x
benchmark_generators   10.8 -> 10.9       0.990x
fib                   286.2 -> 338.4      0.846x

geometric mean over 10 compute-bound programs: 1.112x
```

Every PGO binary matched CPython; the harness drops any that does not and
reported none.

**`fib` at 0.846x is real and is not noise.** It is the one program here whose
whole runtime is one recursive integer function, so there is no cold code for
the profile to move out of the way and nothing for a better inlining threshold
to buy -- what a profile can still do is change the layout, and on this shape
it changed it for the worse by 15%. Worth keeping in view: PGO is opt-in, and
a program shaped like `fib` is a reason for it to stay that way.

The cost is the other half of the trade: an extra link and a training run, and
over this corpus the PGO builds take **6.32 s more** in total -- `dataset` goes
from 1.33 s to 4.11 s. For a compiler that means to win on compile time, 1.112x
is worth having behind `PYIB_PGO=1` and is not worth having by default.

**Two flags, both passed, both inert, and they do not overlap.** Finding 21 is
about instruction selection being pinned to a 2003 baseline; this one is about
branch layout and inlining thresholds coming from static heuristics when a
profile was asked for and paid for. Between them they are the whole of what
"platform and profile specialisation" was supposed to be buying, and both are
short changes at the two points where the compiler talks to clang.

The reason to state them together is that neither is a *tuning* question and
neither would ever show up in a profiler: the generated code is correct, the
flags are present, the build succeeds, and the benchmark harnesses report
honest numbers for a build that is not doing what the code says it does.

## Finding 23 — raising the module pass pipeline, and why finding 21 ate it

**Deliberately not changed.** `PYIB_MODULE_OPT` keeps its default of `1`. The
measurement is here because the conclusion reversed once findings 21 and 22
were actually built, and a reversal is worth more written down than a result
that held.

`optimize_module_for_output` builds its `TargetMachine` from
`get_host_cpu_name()` and `get_host_cpu_features()` -- the machinery is right,
and the comment beside it is right about why. What runs on that machine is
`default<O{PYIB_MODULE_OPT}>`, and the variable defaults to **1**. LLVM's O1
has no loop vectorizer.

Emulating the whole pipeline on two loops -- a multiply-add over doubles and a
compare-and-count scan, one stage against pyib's two:

```
                                                    axpy    scan   ns/element
one stage, clang -O2 -march=native                  0.321   0.089
two stages, host attributes,     default<O1>        0.321   0.148
two stages, BASELINE attributes, default<O1>        0.340   0.281   <- the runtime
two stages, host attributes,     default<O2>        0.257   0.147
two stages, BASELINE attributes, default<O2>        0.287   0.290
```

Read on its own, row four against row two says O1 to O2 is 1.25x on the
arithmetic loop, and that looks like a default worth changing. It is not, and
the reason is in the same table: **every row that moves, moves because of the
attributes, not the level.** With the attributes right the scan is 0.148 at
either level. The 1.25x on `axpy` is the module pipeline vectorizing a loop
that clang's own `-O2 -march=native` will vectorize a moment later anyway --
*once finding 21 lets it*. Before finding 21 the second stage was aiming at a
target with no vector registers and could not, so the module pass was the only
chance the loop got, and the level mattered. After finding 21 it is a second
chance at something already done.

Measured through the built compiler rather than an `opt` emulation, both levers
in place, the same eleven programs:

```
wall time      geometric mean 1.0065x   best 1.031x, worst 0.982x
compile time   6.27 s -> 6.59 s         +5.1% over the corpus
```

Nine of eleven programs move by less than 2%, which is the run-to-run spread.
Compile time is a column `bench_compare.py` reports and an axis pyib is designed
to win. Paying 5% of it for 0.65% of wall time is a bad trade, so the default
stays at `O1` and `PYIB_MODULE_OPT=2` remains the way to take it anyway.

Note also that the +29% pass-time figure from the emulation (1242 ms at `O1`
against 1600 at `O2`, over the whole runtime module) does not survive contact
with the real compiler: +5.1%. The emulation timed this pass alone; a real
compile is this pass plus parsing, plus the bitcode link, plus clang's own
`-O2`, and the share that changes is smaller than the part that does not.

### The rest is the shape itself

Even with everything right, the two-stage pipeline scans at 0.147 against one
stage's 0.089 -- 1.65x that neither lever reaches. That is the price of the
runtime being bitcode a program links rather than a library it calls, which is
what buys cross-boundary inlining in the first place. It is a cost, not a bug,
and it is smaller than what it buys.

### A fifth false positive, and this one was mine

Before `/usr/bin/time` was installed in this container, running
`tests/memory_growth.py` with `PYIB_MODULE_OPT=2` reported **20 of 22
allocation shapes regressed**, and reverting to `O1` cleared it. That looked
like a decisive argument against the change and it was worth nothing.

`peak_rss_bytes` prefers `/usr/bin/time` and says in its own docstring why:
without it, `ru_maxrss` is measured on a child forked from the harness, so no
reading can go below the harness interpreter's own RSS. That floor is 12988K
here, every pyib binary in the table peaks between 1.6 and 40 MB, and most of
them sit under it. The harness detected this correctly and printed it --
"every peak is at or below the 12988K measurement floor, so this shape was not
measured" -- and counted the unmeasurable shapes as regressions, which is the
right call for a ratchet. **The bug was in the reading, not the harness**: the
summary line says "regressed", the body says "not measured", and I acted on
the summary. With `/usr/bin/time` installed, `O1` and `O2` both hold all 22
shapes inside their ceilings.

The pattern is the same one this document records four other times: the number
was real, it was measured correctly, and it was an answer to a question other
than the one being asked. The new part is that here the harness said so, in
words, in its output, and it still got past me.

## Finding 24 — a sort of strings resolved every id twice, n log n times

**Implemented** in `runtime/containers.c`.

A list of strings is a list of `double` ids, so `.sort()` took the eight-byte
path built for numbers and compared with `pyib_string_cmp(id, id)`. That call is
not a compare. It is two checked accessors -- each a float-to-int convert, a
watermark test and a generation load -- then four loads across two separate
tables, and only then a `memcmp`. A sort asks for it n log n times over data it
could have resolved n times.

Measured on 100k of the strings `tests/bench_runtime.c` sorts, 4M comparisons,
best of five, and repeated on strings built to share twelve leading bytes so
that every `memcmp` runs its full length:

```
                                   k + 9 digits    12 shared bytes
pyib_string_cmp(id, id)               21.99 ns          23.20
resolved to a table row               13.31             16.52
resolved to a pointer and length       9.80             13.02
an 8-byte packed prefix compare        1.31             26.59   <- rejected
```

The fix is the third row: one pass resolves each id to its buffer and length,
and the merge never touches the string table again. `pyib_element` already had
the shape for it -- eight bytes then two four-byte fields -- so a union and one
new `pyib_sort_kind` buy it without a third copy of the merge machinery.

### The prefix that looked like a 16x

The fourth row is the reason this document keeps rejected attempts. Packing the
first eight bytes big-endian and comparing them as an integer orders strings
exactly as `memcmp` does, resolves almost every pair in one instruction, and is
**16x** on the strings this benchmark sorts -- which are `"k"` followed by nine
digits, a shape where the first eight bytes are essentially the whole key.

On strings that share a prefix -- word lists, paths, keys with a common prefix,
anything a person would actually sort -- it never resolves, pays for the prefix
load and compare, and then does the full comparison anyway: **26.59 against the
23.20 it was meant to beat.** Had `bench_runtime.c`'s string row been the only
measurement, this would have shipped as a 16x and been a 1.15x regression on
real data. Resolving once wins on both distributions and wins by 1.8x-2.2x; it
is the smaller number and it is the right one.

### What it cost, and the larger thing that fell out of it

The element grows from eight bytes to sixteen, so each merge pass moves twice
as much -- 0.53 ns against 1.16 per element per pass. On a hundred thousand
random strings that is about a millisecond against the twenty it saves, because
a sort of strings is bound by its comparisons in a way a sort of numbers is not.

The whole-sort rows, 200k elements, ns per element, best of thirteen runs:

```
                     before    after
sort: random strings 363.58   270.06    1.35x
sort: shuffled ints  126.47    95.81    1.32x
sort: already sorted   1.86     0.97    1.92x
sort: reversed         1.69     1.40    1.21x
sort: nearly sorted   14.38    20.26    0.71x
sort: 32 distinct     79.94    94.41    0.85x
```

**Only the first row is this change.** The other five move because of something
that fell out of it: `merge_sort_values` used to be called with `numeric` true
for numbers and false for strings, and now it is only ever called with true, so
clang specialises it. A build that does nothing but stop routing strings
through that path -- no resolve-once code at all -- reproduces every one of
them: 94.98, 0.96, 1.41, 20.31, 95.03. And in that build the string row gets
*worse*, 394.88, because strings fall to the sixteen-byte path with the old
comparator. Against that fair baseline, resolving once is **1.46x** rather than
1.35x.

So there are two changes here and they should be read apart:

* **Resolving strings once** is a clean 1.46x with no cost to anything else.
* **Specialising the numeric merge** is a trade: +33% on shuffled, +94% on
  already sorted, +20% on reversed, and **−29% on nearly sorted, −16% on 32
  distinct**. Summed over the five numeric shapes it is 11.7 ns an element to
  the good, but the two losses are large in relative terms and they are not
  noise -- the noise floor here is 5-10%, and both reproduce across every build
  that specialises, including one with `merge_value_runs` forced `noinline`,
  which changes nothing.

### Two attempts at the two regressions, and what they settled

The two shapes that lose are the two with *structure* -- long existing runs,
and many equal elements -- which is what a branch predictor lives on. The
obvious suspect was the merge picking its source branchlessly: the specialised
build has eleven more integer `cmov`s in `pyib_list_sort`, of exactly the
select-an-index shape, and finding 19 had already measured a hand-written
branchless merge and rejected it.

**Forcing the branch back made everything worse.** With the comparison result
put through an empty `asm` so clang has to branch on it:

```
                    HEAD~1   specialised   branch forced
shuffled ints       129.82         95.60          115.31
nearly sorted        14.43         20.27           22.63
32 distinct          78.78         94.44          113.75
```

Not a partial recovery -- worse on all three, including the two it was meant to
fix. Whatever the specialisation costs those two shapes, it is not the `cmov`.
`merge_value_runs` forced `noinline` changes nothing either (20.28 against
20.19). The cause is not identified, and saying so is better than shipping the
third guess.

**Defeating the specialisation outright does work, and costs the wins.** The
same empty `asm` on `numeric` at the call site, so clang cannot see it is
always true:

```
                    HEAD~1   specialised   unspecialised
sort: random strings 365.81        279.88          276.92
sort: shuffled ints  125.49         92.43          121.68
sort: already sorted   1.75          0.94            1.73
sort: reversed         1.68          1.37            1.71
sort: nearly sorted   14.97         20.41           14.65
sort: 32 distinct     80.04         95.55           81.09
```

Every numeric row returns to where it was, the string win is untouched, and
the three numeric wins are gone. Summed over the five numeric shapes the
specialised build is 13.2 ns an element ahead, so **it is the one that ships**,
with the two regressions named here rather than averaged away. The
unspecialised variant is a two-line change if the balance ever looks wrong for
a real workload -- but reaching for an `asm` barrier to *stop* a compiler
optimising is a standing cost, and it should be paid for a reason better than
tidiness in a table.

python3.12 tests/run_compare.py                       # 184 PASS, 0 FAIL
./target/release/pyib tests/benchmark_string_keys.py /tmp/bsk && /tmp/bsk
otool -tvV /tmp/bsk | grep crc32                      # the instruction, linked
```

## Finding 26 — ARM64 string scans left byte-wide work scalar or widened it

**Implemented** in `runtime/strings.c`, using AArch64 NEON intrinsics.
Character counting now accumulates in byte lanes, draining every 255 vectors;
ASCII case mapping and all eleven string predicates handle sixteen bytes per
block. Predicates resume the Unicode walker at the first non-ASCII block,
carrying the cased/word state needed by `islower`, `isupper` and `istitle`.
Case mapping retains the complete Unicode fallback, including final sigma.

Reverse search filters sixteen candidate starts by two needle bytes before
comparing candidates in descending order. The second anchor prefers a byte
different from the first, so `aba` in a run of `a` does not defeat the filter.
The search for that anchor is bounded, and all loads stay within legal starts.

On an Apple M1 with clang 22, hot 1 KB ASCII buffers, best of five samples in
a C harness linking the runtime with `-O2 -mcpu=native -flto`:

| operation | before | after | speedup |
| --- | ---: | ---: | ---: |
| character count, uncached kernel | 83.6 ns | 12.7 ns | 6.6x |
| uppercase, including buffer allocation/free | 583 ns | 58.9 ns | 9.9x |
| reverse search, absent `aba` in repeated `a` | 592 ns | 121 ns | 4.9x |
| `isascii` | 1369 ns | 30.9 ns | 44x |
| `isalpha` | 5114 ns | 97.3 ns | 53x |

These are operation timings, not whole-program gains. Repeated `len` on one
string uses the existing cached count. Character counting keeps the old path
below 64 bytes, case mapping below 16, and reverse search below 128 candidate
starts. Non-ASCII work still pays for Unicode decoding and table lookup.

The first reverse-search attempt lost badly on tiny literal needles: making
the scalar scanner larger stopped clang from specialising its `memcmp`.
Keeping the long scan in a separate non-inlined helper restored that
specialisation. A first/last-byte filter also lost on `aba` versus repeated
`a`; choosing a differing byte removed that failure mode. Short-search timings
afterwards were close to baseline, with differences below one nanosecond in
the measured 5- and 12-byte cases.

`tests/string_simd.py` checks vector and accumulator boundaries, every ASCII
byte, Unicode transitions, title-case state across blocks, embedded NULs,
overlapping separators, and the reverse-search cutoff against CPython, also
under GC stress. The Unicode case corpus passes all 9,316 inputs. An additional
ASan/UBSan C harness checked page-end count/case buffers of lengths 0..8193 and
both guarded edges for reverse scans of lengths 0..160, needles 0..66, and
every `before` bound from -2 through length+2. The x86-64 path also passes
compilation checks; execution measurements above are ARM64 only.

## Finding 27 — JIT recompiles the C runtime on every launch

**Implemented**, measured on 2026-10-08 on macOS 26.1 ARM64, LLVM 22.1.8,
Python 3.12.8, an unsanitized release build. JIT now links the embedded native
runtime archive by default. `PYIB_JIT_BITCODE=1` retains runtime bitcode linking
and cross-module inlining; `PYIB_NO_BITCODE=1` overrides it. Executable mode
continues to prefer bitcode. The runtime choice is made once in `main` and
passed through compilation to the JIT or executable linker.

The original JIT linked every runtime bitcode module into the program, ran
LLVM's optimizer over the combined module, serialized it as textual IR and
then compiled it through ORC. That repeated runtime work cost 197–620 ms of
launch/compile/shutdown overhead in this corpus. Loading compiled archive
members on demand removes the runtime IR linking and optimization work.

`tests/bench_jit.py` wraps each unchanged benchmark with `time.time()` calls.
The timed region includes definitions and program execution; process wall time
also includes loading, frontend work, compilation and shutdown. Each sample
is a fresh process. Runtime materialization caches are warmed, generated code
is never cached. One warmup and seven measured samples per mode, with command
order shuffled within each repetition. Output is checked against CPython for
every sample. Builds and correctness tests ran outside the timed batches.

Median launch-inclusive wall times in milliseconds:

| workload | before JIT | new default JIT | speedup | CPython | executable run |
| --- | ---: | ---: | ---: | ---: | ---: |
| startup / six-argument function | 197.2 | 60.3 | 3.27x | 20.5 | 2.7 |
| floating point | 268.4 | 110.9 | 2.42x | 1000.9 | 49.6 |
| dict lookups | 367.0 | 83.7 | 4.38x | 59.4 | 12.7 |
| list allocation | 250.6 | 72.3 | 3.47x | 70.5 | 8.5 |
| string construction | 390.8 | 77.6 | 5.04x | 54.1 | 11.7 |
| object methods | 273.6 | 76.9 | 3.56x | 110.9 | 9.8 |
| generators | 317.9 | 84.3 | 3.77x | 231.5 | 13.8 |
| 20M-record dataset | 1503.4 | 1106.4 | 1.36x | 4127.8 | 854.8 |

The geometric mean of the eight before/after speedups is **3.20x**.
As a control for host variation between batches, the optimized binary's
`PYIB_JIT_BITCODE=1` mode was interleaved with its new default in the second
batch: that comparison gives **3.04x**. CPython and executable columns
come from the second batch. The executable-run timings exclude its compilation;
JIT timings include compilation, so those columns answer different lifecycle
questions.

### The cost of removing cross-module inlining

Program execution alone, comparing modes within the same optimized-binary batch:

| workload | bitcode execution ms | archive execution ms | change |
| --- | ---: | ---: | ---: |
| floating point | 46.67 | 47.70 | +2.2% |
| dict lookups | 9.73 | 10.30 | +5.9% |
| list allocation | 6.05 | 6.55 | +8.1% |
| string construction | 9.11 | 10.98 | +20.5% |
| object methods | 7.18 | 8.44 | +17.6% |
| generators | 11.27 | 12.52 | +11.1% |
| 20M-record dataset | 852.45 | 972.43 | +14.1% |

The short function is omitted from this table because its execution is below
0.02 ms. Inlining still helps runtime-heavy execution. On the dataset, bitcode
executes in 852 ms and the archive in 972 ms, but total wall time falls from
1,444 ms to 1,106 ms because overhead falls from 598 ms to 134 ms. Long-running
programs may recover the extra compile cost; use the bitcode opt-in when that
trade favors the actual workload. Tiny scripts still run faster under CPython:
the new JIT's approximately 60 ms floor exceeds CPython's approximately 21 ms.

An O2 trial on the original bitcode JIT increased total medians on seven of eight
workloads, without a consistent execution benefit. The default module pipeline
remains O1; `PYIB_MODULE_OPT` still allows explicit experiments.

Raw repeated samples are in `tests/.bench_artifacts/jit/baseline.json` and
`optimized.json`. Reproduce the baseline with a preserved original binary, then
run the current modes:

```bash
python3.12 tests/bench_jit.py --pyib tests/.bench_artifacts/jit/pyib-baseline \
  --runs 7 --modes cpython,aot,jit,jit-archive,jit-o2 \
  --output tests/.bench_artifacts/jit/baseline.json
python3.12 tests/bench_jit.py --runs 7 --modes cpython,aot,jit,jit-bitcode \
  --output tests/.bench_artifacts/jit/optimized.json
# Default comparison, rebuilding first:
make bench-jit
```

Native-archive unit tests also exposed a materialization race: threads in one
process shared a staging filename based only on PID and could rename each
other's file. Staging names now include an atomic sequence. A barrier-based
concurrent-write regression verifies that all writers succeed and the complete
runtime bytes remain available. Validation: 202 unit tests, JIT regression
checks for both linking modes and GC stress, and all benchmark samples matched
CPython output.

## Finding 28 — serialized files at an in-memory backend boundary

The compiler used to return LLVM text. JIT printed the optimized module, copied
the text into Rust, destroyed the original module/context, copied the text into
an LLVM buffer, and parsed a second module. Runtime bitcode took another detour:
embedded bytes were hashed, materialized as 24 temporary files on this build,
then reopened for parsing on every bitcode compile.

**Implemented.** `backend::Compiled` carries the verified module, its runtime
linkage, and its optional IR report. `CompilationContext` owns a shared LLVM
context; Inkwell borrows it during compilation and ORC retains it when the
module is transferred. RAII releases unsubmitted modules and failed JITs.
Runtime linkage is selected once and travels with the artifact. AOT prints
directly to its requested `.ll` file and releases LLVM before spawning clang.

Runtime bitcode now uses borrowed buffers over the embedded bytes, preserving
the complete byte length and requiring no NUL terminator. The previous
in-memory attempt had used Inkwell's slice helpers, which require a terminator
and subtract it from the length. Those helpers explain the apparent invalid
bitcode that originally motivated the file workaround. The native archive
continues to use the file cache required by clang and ORC's archive loader.

**Measured, with limits.** On the same ARM64 macOS/LLVM 22 host as finding 27,
the preserved pre-refactor release and the new release were interleaved across
eight workloads in both runtime modes: one warmup and 21 measured fresh
processes per mode/workload. Output was checked against CPython for every
sample. Builds and correctness tests ran outside the timed batches. Median
launch-inclusive wall times, in milliseconds:

| workload | archive before | archive after | bitcode before | bitcode after |
| --- | ---: | ---: | ---: | ---: |
| function | 59.5 | 59.8 | 205.5 | 209.2 |
| floating point | 109.8 | 110.1 | 271.6 | 264.5 |
| dict lookups | 85.3 | 84.2 | 340.4 | 334.0 |
| list allocation | 76.5 | 72.9 | 269.0 | 263.9 |
| string construction | 87.8 | 92.5 | 442.5 | 436.3 |
| object methods | 78.6 | 78.4 | 248.2 | 243.4 |
| generators | 85.9 | 84.4 | 267.0 | 245.9 |
| 20M-record dataset | 1123.7 | 1127.7 | 1476.8 | 1446.3 |

Geometric mean speedups were **1.002x** for the default archive JIT and
**1.023x** for bitcode JIT. These are small compared with host variation. An
initial seven-run batch showed a 3% archive slowdown; its allocation slowdown
reversed in a separate 21-run repeat. A paired bootstrap of the final batch
(2,000 resamples, retaining before/after repetition pairs) gives approximate
95% speedup intervals of 0.978–1.034x and 0.995–1.057x respectively. Both include
1.0, so this experiment establishes no reliable overall wall-time gain. The
architectural improvement removes redundant copying and runtime-bitcode file
I/O and gives both backends an explicit module ownership boundary.

Raw samples and binary SHA-256 identities are in
`tests/.bench_artifacts/jit/architecture-confirm.json`; the initial batch and
allocation repeat are `architecture.json` and `architecture-alloc-confirm.json`.
Reproduce the comparison after preserving a release binary before the change:

```bash
python3.12 tests/bench_jit.py \
  --compare-pyib tests/.bench_artifacts/jit/pyib-architecture-before \
  --runs 21 --modes jit,jit-bitcode \
  --output tests/.bench_artifacts/jit/architecture-confirm.json
```

Validation: 204 unit tests, seven JIT regression groups (both runtime modes,
GC stress, arguments, standard input, exit codes and frontends), and the source
frontend differential suite (26 supported programs matched; 149 had placed
refusals). The temporary-bitcode regression fails on the preserved old binary
and passes on the new one. Ownership tests cover retaining a transferred
module beyond its original context handle and rejecting JIT arguments/entries
before transfer. See DESIGN.md's current compiler/backend boundary for the
ownership diagram.

## Finding 29 — integer GC scans missed the numeric fast path

**Implemented.** `runtime/collect.c` now scans tag columns in 32-element blocks,
skips INT and None as well as FLOAT/BOOL, and walks only blocks that might
contain references. Previously the SIMD prefilter accepted every tag at or
above RANGE (2), which includes INT (18) and None (10). A million-element
integer list therefore paid for both the prefilter and a million calls into
the marker. One reference in a float list likewise forced a second walk of
the entire column.

The collector also reuses one geometrically grown buffer for its eleven mark
bitmaps instead of eleven allocations and frees per collection. It clears the
used bytes every pass, preserving reclamation across row reuse and changing
bitmap offsets. A failed growth skips collection while preserving the old
buffer and allocation debt. Scalar values are no longer converted to handles;
set holes and unset attributes are rejected before loading their payloads.

Direct C runtime measurements on WSL x86-64, Clang 21, `-O2 -flto`, LLD:
median of nine interleaved before/after process pairs, in microseconds per pass.
Lists have one million elements except the small-heap case (one empty list).
Sparse references occur every 4,096 elements; dense references all name the
same retained string. Each process times 200 passes, or 200,000 for small heaps.
Setup and process startup are excluded.

| workload | before (us) | after (us) | speedup |
|---|---:|---:|---:|
| Small heap | 0.085 | 0.007 | ~12x |
| Float list | 96.671 | 86.601 | 1.12x |
| Integer list | 1138.324 | 88.461 | 12.87x |
| Sparse references | 1134.572 | 90.591 | 12.52x |
| Dense references | 1455.581 | 1369.323 | 1.06x |
| None list | 1119.002 | 87.678 | 12.76x |
| Integer list + 4,096 garbage lists per pass | 1155.344 | 119.398 | 9.68x |

The final row includes allocation, marking and sweeping. These are collector
workloads, not whole-application speedups. The existing
`tests/benchmark_gc_scan.py` runs its loop inside `main()`, where the compiler
does not emit GC safepoints; it cannot establish collector performance.

Reproduce with a saved copy of the old collector (substitute the appropriate
pre-change revision for `<before>`):

```bash
git show <before>:runtime/collect.c > target/gc-baseline-collect.c
LDFLAGS=-fuse-ld=lld python3.12 tests/gc/bench.py \
  --build baseline --collector target/gc-baseline-collect.c
LDFLAGS=-fuse-ld=lld python3.12 tests/gc/bench.py \
  --build current --compare baseline --runs 9
PYIB_SANITIZE=1 LDFLAGS=-fuse-ld=lld python3.12 tests/fuzz_gc.py
CC=gcc python3.12 tests/fuzz_gc.py
```

Omit `LDFLAGS` when the default linker supports LTO. Correctness checks passed
with Clang's ASan/UBSan/float-cast-overflow instrumentation and with GCC, each
both normally and under GC stress. They cover exact-sized, unaligned tag
columns of lengths 0 through 65, every reference position, poisoned set holes
and unset attributes, cycles, array views, generator/exception registrations,
all eleven swept tables, repeated row reuse, and failed bitmap growth/retry.
The full compiler build and differential suite could not be run locally:
this WSL installation lacks the LLVM 22 required by the current Cargo config.

The collector remains recursive, non-moving and limited to compiler-proven
safepoints. These changes do not add collection inside arbitrary functions or
remove full-table sweep costs after a large historical heap peak.

## Finding 30 — known-length list operations grew and checked per element

**Implemented.** `runtime/containers.c` now reserves the complete output length
once for list copying, extension and concatenation. Forward copying and
concatenation copy the value and tag columns with `memcpy`; reverse copying
writes both columns directly. Extension reserves before reading buffer pointers,
so self-extension remains valid when the backing storage moves. Output allocation
can grow the outer list table, so copies read source columns after allocation.

These operations preserve shallow references, independent output buffers, tags
and floating-point bits. The destination length is published after both columns
are filled. Combined lengths and capacity growth also reject signed overflow.

Direct C runtime measurements on WSL x86-64, Clang 21, `-O2 -flto`, LLD:
one warmup and five measured fresh processes per case, shuffled before/after
order. Values are median microseconds per operation for 100,000 input elements;
concatenation produces 200,000 elements. Setup, compilation and process startup
are excluded. Each process runs 200 iterations and releases temporary outputs.
Self-extension starts with spare capacity and resets the length between calls.

| operation | before (us) | after (us) | speedup |
|---|---:|---:|---:|
| Copy | 381.223 | 18.029 | 21.15x |
| Reverse copy | 381.387 | 19.835 | 19.23x |
| Extend | 374.831 | 18.199 | 20.60x |
| Concatenate | 781.149 | 36.485 | 21.41x |
| Self-extend with spare capacity | 221.659 | 17.297 | 12.81x |

The same comparison without LTO measured 20.24–21.02x for the first four
operations and 12.28x for self-extension. This measures runtime calls without
cross-module inlining, not the compiler's archive JIT or whole applications.
Cases also include lengths 0, 1, 8 and 32. Tiny inputs do not improve uniformly:
empty copy was about 1.4 ns slower with LTO, while empty concatenation improved.
Raw samples, compiler flags and source hashes are in
`tests/.bench_artifacts/list_bulk/lto.json` and `archive.json`.

Reproduce against the pre-change source:

```bash
mkdir -p target/list-bulk
git show bab8bffed6bd52cd789ba7f41bc9ac86235f661c:runtime/containers.c > target/list-bulk/containers-before.c
LDFLAGS=-fuse-ld=lld python3 tests/list_bulk/bench.py \
  --baseline target/list-bulk/containers-before.c
python3 tests/list_bulk/bench.py \
  --baseline target/list-bulk/containers-before.c --no-lto
PYIB_SANITIZE=1 python3 tests/fuzz_list_bulk.py
CC=gcc python3 tests/fuzz_list_bulk.py
```

Omit `LDFLAGS` when the default linker supports LTO. Correctness checks passed
with Clang's ASan/UBSan/float-cast-overflow instrumentation and with GCC, each
normally and under GC stress. They cover empty lists, capacity boundaries,
mixed tags and exact value bits, shallow references surviving collection,
independent output storage, self-extension with and without growth, outer-table
growth, stale handles and length/capacity overflow traps. The existing direct GC
regressions also passed with sanitizers, normally and under GC stress.
The full compiler build and differential suite could not be run locally because
this WSL installation lacks the LLVM 22 required by the current Cargo config.

## What stays out of scope

- The six remaining `pyib_deep_equal` calls from the native-integer work: 72 ms
  on one benchmark.
- numpy fusion — `a * b + c` in one loop where numpy allocates two temporaries.
  `NUMPY.md` has it.

Both wait until the correctness list in `TODO.md` is empty.


## Finding 29 — JIT needlessly starts a Python frontend for source-supported scripts

**Implemented**, measured on 2026-10-09 on macOS 26.1 ARM64, LLVM 22.1.8 and Python 3.12.8. JIT now tries the existing native source frontend by default, silently falling back to bytecode for constructs outside its subset. `PYIB_FRONTEND=bytecode`, `source` and `source-only` retain their explicit meanings; executable mode still defaults to bytecode.

The bytecode helper also drops `pathlib` in favor of `os.path`, and starts Python with `-S`. It only parses source, reads local import files and extracts stdlib bytecode metadata; it does not import user dependencies. Running site initialization is therefore unnecessary. Local module/package lookup and physical script-path resolution are preserved.

### Isolation

The helper alone was measured over 15 interleaved samples after a warmup, checking serialized extraction output after normalizing code-object addresses:

| Helper | Median wall ms |
|---|---:|
| Original | 48.565 |
| Without site initialization | 46.351 |
| Without pathlib | 42.988 |
| Both | 41.130 |

This explains the 7–8 ms saving for scripts that still need bytecode. Source-supported scripts avoid the helper altogether; the previous startup investigation measured approximately 49 ms for that subprocess.

### Complete JIT launch

The original workload sources run unchanged, without timer imports. This matters: the `bench_jit.py` timer wrapper imports `time`, which the native source frontend currently refuses and would force every wrapped workload onto bytecode. Each command gets one warmup and seven measured samples in fresh processes, with before/after/forced-bytecode commands shuffled within each repetition. Every stdout is checked against CPython. No correctness gates or builds compete with these timed runs.

| Workload | Selected frontend | Before ms | After ms | Speedup | After forced bytecode ms |
|---|---|---:|---:|---:|---:|
| function | source | 90.485 | 41.356 | 2.188× | 82.774 |
| float | source | 172.486 | 123.800 | 1.393× | 163.919 |
| dict | bytecode | 130.291 | 123.289 | 1.057× | 123.484 |
| alloc | source | 110.343 | 62.232 | 1.773× | 102.300 |
| strings | bytecode | 120.412 | 112.948 | 1.066× | 113.637 |
| objects | bytecode | 119.253 | 111.639 | 1.068× | 110.640 |
| generators | bytecode | 131.705 | 123.754 | 1.064× | 124.489 |
| dataset | bytecode | 1719.205 | 1711.560 | 1.004× | 1713.097 |

The geometric mean of the eight complete-launch speedups is **1.274×**. The tiny function drops **54.3%**, floating point **28.2%**, and list allocation **43.6%**. The dataset drops only 0.4% because its execution dominates the fixed frontend cost. One after-change float sample was a 221 ms outlier; the other six were 122–124 ms.

### Validation

- 204 Rust unit tests passed (`cargo test --release`).
- All 10 JIT regression groups passed, including both runtime link modes, GC stress, arguments, stdin, exit status and no generated artifacts.
- Two new regression cases failed on the preserved binary and passed after the change: native default launch without a usable Python ast helper, and bytecode extraction without executing site startup hooks. Another new case checks silent fallback for classes, generators, package imports and time/sys imports.
- Source frontend differential coverage: all 26 accepted programs matched CPython; 149 unsupported programs retained placed refusal diagnostics (175 total).
- All 168 measured launch samples and 24 warmups matched CPython. Python syntax checks, targeted Rust formatting checks and `git diff --check` passed.

No cache or persistent process was introduced. Explicit frontend selection remains available; unsupported native syntax falls back before compilation. Remaining startup cost includes LLVM loading, IR construction/optimization and ORC code generation, which this change does not individually profile.

Raw data and binary hashes: `tests/.bench_artifacts/startup/results.json`. The exact measured binaries are preserved as `pyib-before` and `pyib-after-measured` in that directory. Helper-isolation samples are in `helper-probes.json`. The original comparison from `JIT_CODON_BENCHMARK.md` predates this default change.

Reproduce the uninstrumented comparison using the locally saved driver after a release build:

```bash
cargo build --release
python3.12 tests/.bench_artifacts/startup/bench_startup.py
```

## Finding 31 — dictionary updates repeated a successful lookup

**Implemented.** An update such as `counts[key] = counts[key] + 1` previously
hashed and probed the same key for both the read and the store. The IR compiler
now retains the read's checked entry index and writes the new value and tag
directly when the dictionary and key are unchanged within the same block.
Insertions still use the runtime's normal store, preserving the hash index and
insertion order. Column pointers are reloaded at the store.

The proof follows local bindings and ends at calls, container mutations,
unrecognized instructions and block boundaries. Programs with classes retain
the existing path because arithmetic and key equality can invoke user code.
Missing-key errors and arithmetic checks still run normally. This is lookup
reuse, without dictionary value-type specialization or a runtime lookup cache.

Measured on 2026-10-09, macOS ARM64, LLVM 22.1.8, Python 3.12.8 and Codon
0.19.6. The baseline is the preserved release binary at `3611198`, after the
startup optimization. All fourteen workloads were rerun with default JIT,
baseline JIT and Codon release executables: one warmup and seven measured fresh
processes per mode, shuffled within each repetition. Every output matched
CPython. Builds and correctness gates did not compete with timed processes.
The timer wrapper imports `time`, so both JIT binaries use the bytecode frontend.
Codon's executable timing excludes compilation.

| Execution, milliseconds | Before JIT | After JIT | Codon | JIT speedup |
|---|---:|---:|---:|---:|
| Dataset, 20M records | 1553.224 | 1104.060 | 854.100 | 1.407× |
| Integer-key dict | 16.626 | 14.621 | 2.061 | 1.137× |

Dataset execution falls **28.9%**, and its JIT/Codon ratio improves from
**1.82× to 1.29×**. Complete dataset launch falls from 1759.439 to 1320.111 ms
(25.0%). The dict microbenchmark falls 12.1% in execution but only 2.3% in
complete launch, because its fixed frontend/compilation overhead dominates.
All seven post-change execution samples were faster than every corresponding
baseline sample for these two workloads.

A separate seven-sample interleaved run times `aggregate()` and `parse_records()`
individually, using the same source and checksums. These are phase measurements,
so they should not be substituted for the complete-program table above.

| Mode | Aggregate before ms | Aggregate after ms | Parse before ms | Parse after ms |
|---|---:|---:|---:|---:|
| Default JIT | 1113.576 | 667.037 | 422.746 | 420.117 |
| Bitcode JIT | 1015.908 | 613.737 | 379.628 | 379.399 |
| Codon release executable | — | 520.586 | — | 303.600 |

Aggregation falls **40.1%** with default JIT and **39.6%** with bitcode JIT.
Parsing remains essentially unchanged. The default aggregation gap to Codon
shrinks from 593 to 146 ms. Remaining costs include dynamic value tags and
arithmetic dispatch, along with the probes that are still required.

Unchanged controls showed substantial timing variability: the initial GC-scan
run had a 562 ms JIT outlier, and fresh-string-key samples varied by hundreds
of milliseconds. An eleven-sample GC repeat measured 170.907 versus 176.972 ms.
No speedup is claimed for controls that this change does not optimize.
The optimized LLVM function bodies for both GC scan and fresh string-key
controls are identical between the preserved and final binaries.

Reproduce the whole-program comparison after preserving the baseline binary:

```bash
python3.12 tests/bench_jit.py --all-benchmarks --modes jit,codon \
  --compare-pyib tests/.bench_artifacts/dict/pyib-before \
  --runs 7 --warmup 1 --output tests/.bench_artifacts/dict/results.json
```

Raw samples, binary/source hashes, Codon version, build times and checksums are
in `tests/.bench_artifacts/dict/results.json`; phase measurements and their
driver are `phases.json` and `bench_phases.py` in the same directory.
After the final formatting/rebuild, a three-sample check of the rebuilt binary
measured dataset execution at 1557.463 → 1125.432 ms and dict execution at
17.155 → 15.030 ms, confirming the improvement. Its final binary hash and
samples are recorded in `final-check.json`; `pyib-after-measured` preserves the
binary used for the primary seven-sample measurements above.

Validation passed: 207 Rust tests, all 11 JIT regression groups (archive and
bitcode linking, normally and under GC stress), and all 26 accepted source
frontend programs out of 177. The 151 unsupported source programs retain placed
refusals. New regressions cover int/float/bool key equality, changed value tags,
string concatenation, missing keys, local rebinding, and deletion during calls
or user-defined arithmetic. An emitted-IR regression fails on the baseline
with two runtime stores and passes after the change with only the initializer's
store and one checked lookup. Python syntax checks, the new Rust module's
formatting check and `git diff --check` also passed.

## Architecture contract experiments — 2026-10-09

The remaining staged implementation and measurements are recorded in
`ARCHITECTURE_IMPLEMENTATION_PLAN.md`. The control uses
`PYIB_DISABLE_NEW_OPTIMIZATIONS=1` on the same correctness-fixed binary;
it preserves the numeric, retention, exception and in-place semantics fixes.
`PYIB_TIMINGS=1` records compiler phases separately from execution and launch.

Seven interleaved fresh-process samples cut the accepted sequence-elimination
case from 5.246 to 0.254 ms execution. The safe dictionary scope does not
specialize the dataset's returned maps or the integer benchmark's iterated map.
Unchanged dataset launch measured 1088.811 versus 1095.480 ms; fresh-key and
sorting controls did not improve. No broader dictionary escape relaxation or
selective-bitcode prototype followed these results. The allocation result is
an elimination measurement, not allocator throughput; Codon's loop also
eliminates its allocation work.

The new unchanged-source frontend benchmark compares the dictionary-literal
slice against forced bytecode on the same binary. See
`tests/bench_frontend.py` and the handoff's current medians. Raw samples,
source/binary hashes, flags, compiler phase records and Codon build times are
preserved in `tests/.bench_artifacts/architecture-review/`. Historical ratios
above retain their original platform/build context.
