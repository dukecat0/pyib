# Worklist

One open campaign and one small item, each standalone: assume the reader has no
context beyond the repository.

Twenty-two tasks have been removed from this list because they landed: the
sequence-repetition guard, `__str__`/`__repr__`/`__eq__`/`__len__` dispatch, the
missing builtins, string and dict methods, a range bound to a variable, the
append-built list's element type, f-string format specs, the sanitizers and
ratchets in CI, both halves of the native-integer work, and both generator
collection tasks (Task 9, which made frames reachable and recycled the rows of
generators that finish, and Task 20, which swept the rows of the ones that do
not), Tasks 17, 18 and 19, which finished `numpy` v0, and Task 8, which closed
with `frozenset` beside `set`. Task 7 closed with `super()` and the two method
decorators, Task 3 with decorators, Task 21 with generator expressions; the
notes that replaced them open this list.

**Read this first.** What is left is two capabilities and one campaign. Two
things are new and worth knowing before picking any of them up: **there is no
known unbounded leak left** — every table pyib has recycles its rows, and the
ratchets in `tests/memory_growth.py` hold all ten shapes flat — and **there is
no known silent wrong answer left**, the last two having been a range read as
a list id by the sequence builtins and containers ordering by table id (both
below, both found through `set_partition`). The shape this list opened
with, *the compiler is correct about what it can see and nothing made it look*,
is the shape to keep probing for: every P0 item was found
that way rather than by a failing test, because a test that would have failed
was a test nobody had written.

**And read this third.** **The recursive-generator-kwargs corruption is fixed,
and it was never about generators.** Probing `set_partition` after generator
kwargs landed showed partitions with corrupted contents -- elements reversed,
sublists reordered, counts sometimes right. Two silent wrong answers were
stacked on top of each other, neither involving generator machinery:

* **A range consumed by a sequence builtin read its payload as a list id.**
  A range's payload indexes the *range* table (`MakeRange` mints rows), but
  `list(r)`, `tuple(r)`, `sum(r)`, `min(r)`, `max(r)`, `reversed(r)` and the
  unsettled-iterable conversion handed the payload straight to emitters that
  read the *list* tables. `set_partition` opens with `something =
  list(range(1, 8))`: in a program where no list existed yet that trapped
  ("list id 0 is out of range (0 live)"), and once another list had been built
  first it silently copied *that* list's row -- so every partition was built
  from wrong numbers. Ranges now convert through `pyib_iterative_to_list`'
  new `PYIB_TAG_RANGE` arm wherever a sequence builtin walks its argument
  (`walks_a_sequence`), the same treatment sets and generators already got;
  `len(r)` reads CPython's length formula off the row via `pyib_range_length`.
  `sorted`/`enumerate`/`zip`/`any`/`all` accepted ranges too, where they had
  refused by tag. Covered by `tests/range_sequences.py`.
* **Ordering compared payloads, so containers ordered by table id.**
  `pyib_value_cmp` knew strings-by-content and nothing else; two lists ordered
  by allocation order, `[10]` sorting before `[9]`. The consumer's `p.sort()`
  then rewrote partitions into shapes CPython never yields. Sequences now
  order lexicographically element-by-element (recursing through the same
  function), paths compare by text like strings, and `<`/`<=`/`>`/`>=`
  route through the one helper too -- so the operator, `.sort()`,
  `sorted()`, `min()` and `max()` cannot disagree. Two known numeric tags
  still inline the payload compare, which is what keeps the benchmarks where
  they were. Same test file pins it.

With both landed, `set_partition` runs and matches CPython byte for byte --
**8 of 13** Codon benchmarks.

**And read this fourth: one known crash is fixed.** An
instance stored into a local list, escaping through a returned element, then
attribute-read, segfaulted on a clean tree — `float` in Codon's suite is that
shape. The hole was directional: a read out of a container was marked owned
elsewhere without walking back to what had been *stored* into it, so the
stored instances stayed region temporaries and died with the frame. The escape
analysis now propagates container reads backwards (through block parameters
and local slots, which is where a list's identity travels), and
`tests/escaping_containers.py` drives comprehension-built, append-built and
repetition-built lists across a collection under `PYIB_GC_STRESS=1`. Still
open, smaller and recorded in P6: iterating an open **file** with `.split()`
inside the loop traps — no classes involved, pre-existing.

**And read this second.** **The generator leak is closed, both halves of it.** A
program that builds generators in a loop used to grow without bound — 26 MB at
200,000 and 99.6 MB at 800,000 against CPython's flat 10.3 MB — and, separately,
emitted *no safepoints at all*, so nothing else in it was collected either. The
generator table has a free list now and that program is flat at 1.8 MB; frames
are reached through the generator id and swept when nothing marks them, so a
generator abandoned part-way is flat at 2.4 MB where it was 106.3; and
`collector_safe` is gone, so a program with a generator in it collects like any
other. Two ratchets hold it: `generator_in_loop` and `abandoned_generators`.

One finding from that work generalises, and the next person to allocate from
emitted code needs it: **the collector's threshold counts allocations the
runtime made.** A generator frame is `malloc`'d by emitted code, so the sweep
that reclaims it changed nothing at all until `emit_make_generator` started
bumping `pyib_gc_allocated` — a correct collector with nothing to trigger it
measures exactly like no collector.

How to run things:

```bash
cargo build && cargo test -- --test-threads=1   # single-threaded: the tests share the runtime's tables
python3.12 tests/run_compare.py                 # the differential suite
python3.12 tests/memory_growth.py               # the allocation ratchet
make compare-mem                                # CPython vs pyib vs Codon, peak RSS
```

The suite needs `numpy` importable by its CPython 3.12 — `tests/numpy_arrays.py`
and the two `fuzz_numpy_*` harnesses use it. The harnesses skip with a note when
it is missing, so a machine without numpy stays green and silently checks less.

Builds and tests run under WSL on this machine; a native Windows `cargo build`
is broken (`TODO.md:1237`). Run `git` from Windows, not WSL — the checkout is
CRLF and WSL's git reports every line of every file as changed.

---

## P1 — the capability that unblocks the most

> **Task 3 has landed in full and is gone from this list** — nested `def`s,
> capture, `nonlocal`, closures that outlive the frame that built them, and
> decorators. The design is in DESIGN.md (*Calling a value the lattice could not
> settle*) and MEMORY.md (*a closure keeps its cells*); `tests/nested_functions.py`
> drives all of it. Four things the last half turned up:
>
> * **The two remaining refusals were one runtime question, not two compile-time
>   answers.** A captured callable has no tag, because a cell is a list and an
>   element load carries none; a `Top` callee had a tag and no arm, because it
>   was routed to the class switch alone. Both are now one switch over the tag
>   the value is *carrying*, with an arm per callable shape — class, function,
>   closure — and a trap on the rest. Each arm is the emitter that shape already
>   had, so the dispatch that was going to be duplicated was not.
> * **A global assigned from a call had no tag at all**, and that is not about
>   closures: `infer_global_tags` ran *before* the return fixpoint, so
>   `c = make_counter()` could only join `Top`. It is a round of that fixpoint
>   now, rebuilt from scratch each round like returns and parameters — joining
>   onto the seeded answer would freeze the seeding round's `Top`.
> * **A decorated `def` stops naming its unit, and getting that wrong is silent.**
>   `@logged def triple` stores `triple`, so the name holds the decorator's
>   result; resolving it to the unit called the *undecorated* function and
>   printed a plausible wrong number. CPython separates the two stores by what
>   precedes them — `MAKE_FUNCTION` for a plain `def`, the decorator's `CALL` for
>   a decorated one — and `rebound_functions` is read by both the set of names
>   that resolve to a unit and the set that gets global storage, so the two
>   cannot drift.
> * **A decorator is pushed with no `PUSH_NULL`**, so the decorated function
>   rides in the slot the NULL would occupy and `CALL 0` means "the value two
>   below, applied to the one below". Every shape that pushes a NULL leaves a
>   pending callee, so a `CALL` with *nothing* pending is exactly this
>   convention — and a class decorator is refused there rather than lowered,
>   because what it would be handed is the stand-in `LOAD_BUILD_CLASS` left
>   behind.
>
> Still refused, each by name: a decorated **method** (the class table is built
> structurally, so the wrapper is no longer a method of any class) and a wrapper
> taking `*args`. Generator expressions were the third and have since landed —
> see below.

> **Task 21 has landed and is gone from this list** — generator expressions.
> The task's two ends were exactly the right diagnosis, and each took one
> mechanism:
>
> * **The call is recognised at its `MAKE_FUNCTION`.** A unit the symbols name
>   a generator opens a recorded construction; the next zero-argument call
>   whose value-two-below is exactly that record's function closes it into a
>   `MakeGenerator` with the iterator as `.0` — and nothing else is touched,
>   which is what keeps the enclosing consumer's pending callee (`sum`) put. A
>   stack of records, because one genexp's iterable can be another genexp.
>   Siblings share CPython's `<genexpr>` qualname, so the bridge suffixes
>   repeats (`<genexpr>.1`, ...) in code-object order and a per-unit occurrence
>   counter at `MAKE_FUNCTION` asks for its own — compiler-generated names
>   only, because a repeated *written* name is Python's shadowing
>   (`tests/redefinition.py`), and a renamed parent carries its children's
>   qualnames with it.
> * **The body gets a synthesized `GetIter`, in the block before the loop
>   header.** CPython hands the unit its outermost iterable already iterated,
>   so there is no `GET_ITER` — and putting the stand-in in the header itself
>   re-ran the counted-loop setup on every resume, which yielded the first
>   element forever. Every working generator already keeps that instruction in
>   a pre-header; the synthesized one goes where `GET_ITER` would have been,
>   and the header reads it under the parameter name it always had.
>
> One pre-existing crash came with the territory: `sum`, `list`, `sorted`,
> `any` and their peers read list tables directly, so any generator argument —
> `list(g())` included, no genexp required — read its id as a list id and died
> with an internal error. Those builtins now drain a generator argument into a
> fresh list first (eager, like `map` already was). `tests/generator_expressions.py`
> drives all of it, under `PYIB_GC_STRESS=1` too.
>
> Still refused, each by name: a decorated method, a `*args` wrapper, and —
> found on the way, older than this task — `range(n)` inside a generator when
> `n` is a parameter ("a range whose bounds were built elsewhere").

---

## P2 — breadth, cheap per item

These are where a contributor gets fast wins. Each is mostly registry rows and
emitters against machinery that already exists; none needs a design. Five of the
six have landed — Task 13 is the campaign that keeps finding more of them.


---

### Task 13: Run Codon's benchmark suite

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/stdlib.rs`, `src/compiler/ops.rs`,
  `src/compiler/string_methods.rs`, `src/ir/builtins.rs`
- Signatures & Types Needed: none new — this is a campaign against an external
  corpus, not a single change. Its value is the countable target.

**2. Implementation Requirements**

Codon ships thirteen benchmarks at `bench/codon/` in its repository. **Measured
now by `tests/codon_compare.py` — the harness this task asked for, which
fetches, adapts (timing and argv), compiles, runs beside CPython and reports —
five run and match: `primes`, `fannkuch`, `binary_trees`, `float`, `sum`.**
The count is the deliverable; run the harness for the current number and
per-benchmark reasons.

The blockers, each verified by compiling the benchmark:

| benchmark | now |
|---|---|
| `primes`, `fannkuch`, `binary_trees`, `float`, `sum`, `word_count`, `spectral_norm`, `set_partition` | — run, match CPython |
| `mandelbrot` | complex numbers (`complex()`, `0j`, `abs(z))` |
| `chaos`, `go` | the `random` module |
| `taq` | the `statistics` module, and file iteration as `word_count` |
| `nbody` | defaults evaluated from globals, nested tuple unpacking in a `for` target |

plus `time.time()` for 11 of them and `sys.argv` for 5 — **both adapted away by
the harness**.

1. The shallow ones have landed: `**`, two-argument `max`, whitespace
   `str.split()`, list repetition (tuples still refuse), `map(fn, xs)`.
2. `list * int` was a deliberate refusal and is now implemented — fresh list,
   members repeated in order, negative counts empty; tuples still refuse.
3. Keep the adapted benchmarks out of `tests/`: the harness caches them under
   `tests/.codon/` (not checked in), adapts each one with a per-benchmark
   substitution table, and prints the table above. Two adaptations are
   structural and recorded there: `binary_trees`' function-valued defaults
   inlined, and `spectral_norm`'s `v = None` seeded to a list so the join does
   not go `Top`.

**3. Constraints & Edge Cases**
- **The target is 8 of 13, and 8 is reached.** The remaining five need real
  work: `random` and `statistics` are modules, and `nbody` needs defaults
  evaluated from globals *and* nested tuple unpacking in a `for` target.
  `set_partition` closed with generator kwargs plus the two range/ordering
  fixes recorded at the top of this list.
- Compiling is not running. Two of the three that compile today
  (`binary_trees`, `spectral_norm`) stub their hot function and exit(1) when it
  is called — a deferred refusal looks like success until the program runs.
  Count only benchmarks that **run and produce CPython's answer**. `binary_trees`
  no longer stubs: it runs (`n=8`) and prints the five report lines CPython
  prints, byte for byte — the sixth is its own elapsed time. The report lines
  diff against CPython with the timing line excluded.
- This corpus is harsher than `tests/`, and deliberately so: it was written for
  a compiler with a full type system and stdlib, by someone with no interest in
  pyib's subset. That is what makes it worth measuring against.
- `**` on integers has to keep the 2^53 trap that every other integer operation
  has, and `2 ** 0.5` is a float. Do not implement it as repeated multiplication.

**4. Verification**
```bash
python3.12 tests/codon_compare.py
```
The harness fetches (or reuses `tests/.codon/`), adapts, compiles, runs and
diffs each benchmark, then prints the table and the count.

---


---


---


---

> **Task 7 has landed in full and is gone from this list** — `super()`,
> `@staticmethod` and `@classmethod`. Four things it turned up:
>
> * **`super()` starts at the *bases*, not at the class.** Starting at the class
>   finds the very method making the call. One IR instruction (`CallSuper`)
>   carrying the member name and nothing about the hierarchy, because the MRO
>   lives with the class table; a class with no base, a base defining no such
>   member, and `super(C, self)` are each a named refusal.
> * **`__class__` is the only cell no enclosing unit creates.** `super()`
>   compiles to three loads and a `LOAD_SUPER_ATTR`, and two of the three are
>   markers pyib has no value for. Once closures landed, the `__class__` one
>   would otherwise have lowered to a read of a closure that was never built --
>   so it is refused anywhere other than a `super()`.
> * **The two decorators are a registry row *and* a call.** The scan is
>   structural, beside `@property`. What is not a row is the binding: an
>   ordinary method binds the receiver as its first argument, a static method
>   binds nothing, a classmethod binds the class -- and `C.m()` and `C().m()`
>   are two different paths that now meet in one place, because the lowerer
>   turns a class callee into a `ClassRef` *value* where an instance receiver
>   would be.
> * **Which class the receiver *is* has to come from the lattice.** A receiver
>   popped off the operand stack carries a loaded tag rather than a constant
>   one, so asking the value read a class index as an object id and crashed.
>   The IR knows; the emitter is handed the answer.
>
> One pre-existing gap came with it, found because `cls()` made it reachable:
> `emit_instantiate_dynamic` filtered its switch on "not too many arguments"
> and never on "enough", so a `cls()` with no arguments built an arm for a class
> whose `__init__` needs two and failed at *emission* — a compile error about a
> class the call could never have named. It checks both ends now.

## P3 — what is left of a landed type

> **Task 8 has landed in full and is gone from this list** — `set`, and now
> `frozenset` beside it. The set half reproduced CPython's table so the two
> print alike; the frozenset half is a **flag on the row rather than a second
> tag**, because every set operation then works unchanged and the questions
> only the type answers are runtime reads anyway: printing, and hashability,
> which is most of its reason to exist. Algebra takes the result's type from
> the left operand; mutating methods raise `AttributeError` naming the method;
> the content hash makes an equal pair one dict key however it was built. See
> DESIGN.md, *frozenset*. `tests/sets.py` drives both types in one file, which
> is where the interesting assertions live -- the ones that tell them apart.

---

## P5 — numpy: v0 is finished

`numpy` compiles to native code: construction, printing, elementwise arithmetic
and comparison, the reductions and attributes, indexing, slicing and views, all
matching numpy 2.5.2 byte for byte — checked by `tests/numpy_arrays.py` through
the compiler, and by `tests/fuzz_numpy_arrays.py` (80,705 observations over
3,006 programs) and `tests/fuzz_numpy_repr.py` (30,033 arrays) against numpy
itself. DESIGN.md, *Arrays*, has the scope and what it refuses.

> **Tasks 17, 18 and 19 have all landed and are gone from this list.** What 19
> found, beyond the four items it listed:
>
> * **`if a == b:` was answering `true` for every array**, which was the last
>   silent wrong answer in the compiler. It raises numpy's `ValueError` now,
>   word for word — the message carries no numbers, so it can be numpy's exactly
>   where the `IndexError` one could not — and `any`/`all` were implemented with
>   it, because an error recommending a method the compiler refuses is a worse
>   answer than the one it replaced.
> * **Two refusals were not refusing.** A boolean mask (`a[mask]`) and fancy
>   indexing (`a[[0, 2]]`) both *compiled* the moment Task 18 landed, printing
>   `3` and `0` where numpy prints `[2 3]` and `[0 2]`. Neither is a missing
>   member, so the registry had no opinion: they are supported syntax with an
>   unsupported operand type. `np.zeros((2, 3))` was the same shape and printed
>   `[]`. **The general lesson is in DESIGN.md**: when a task adds syntax, the
>   refusals that syntax makes reachable are part of the task, and the way to
>   find them is to compile the list rather than reason about it.
> * **Summarisation was one rule with a trap in it.** Above 1,000 elements numpy
>   prints the corners — and measures only the corners, so the shared notation,
>   precision and width come from what survives. Implementing it any other way
>   gives an array that is the right shape and the wrong width. Both the C and
>   `repr_model.py` have it, and the corpus now crosses the threshold.
> * **The `-Wformat-truncation` warning is gone**, which the previous entry here
>   noted as a wart: the sanitized fuzz command in Task 18's notes needed
>   `-Wno-format-truncation` to build. It does not any more — the buffers say
>   their real bounds and the exponent width is clamped where a double's already
>   stops.
>
> The two items left undone, both deliberate and both written down in DESIGN.md:
> a **0-d array** (`np.array(3.0)`) is a named refusal rather than a shape, and
> numpy 2's `shape=(1200,)` suffix belongs to `repr`, which pyib does not have —
> printing goes through `str`.
>
> `np.array([1.0]) / 0.0`: division by zero stays out of the corpus rather than
> reproducing numpy's `RuntimeWarning` machinery, since the differential suite
> compares stderr and a warning is not what v0 is for.

## P6 — smaller items

Open in `TODO.md`, plus the refusals found while probing. None blocks anything
above. Every "probe" row was compiled against the build current when it was
taken and refused with the message given; dict comprehensions and set literals
have since landed and their rows are gone.

| item | where |
|---|---|
| Slice assignment — `'STORE_SLICE' is not lowered to IR yet` | `TODO.md:401`, probe |
| Runtime error messages — type guards and unsupported paths | `TODO.md:59` |
| Fix or document the Windows build (`llvm-sys` under MSVC) | `TODO.md:1237` |
| Differential fuzzing — generate small random programs | `TODO.md:1255` |
| `**kwargs` on user functions — `'f' has no parameter named 'a'` | probe |
| `generator.throw()` | `lower.rs` refusal |
| A parameter-bounded `range` inside a generator — `def g(n): for i in range(n)` refuses with "a range whose bounds were built elsewhere" | found while landing Task 21 |
| ~~Iterating an open file with `.split()` inside the loop~~ — **landed**: a read-open file converts to its lines at `GET_ITER`; see DESIGN.md-adjacent note in `runtime/strings.c` and `tests/file_reading.py` | found while fixing the escape crash |
| A string as the iterable of `list()`/`set()`/`tuple()`/`sorted()` — `set("abc")` dies with "internal error: list id 0 is out of range"; the conversion emitters read every payload as a list id | found while landing Task 8 |

What the same probe run found *working*, which is worth recording because none
of it is obvious from the refusals above: `xs[1:]`, `"ab" * 3`, `for k, v in
d.items()`, `for a, b in pairs`, and `while ... else`.

The `csv` module keeps its own list of what it deliberately does not model, at
the top of `src/compiler/csv_builtins.rs`. Each entry there needs a catchable
exception, a dialect object, or a lazy iterator, so none is a `csv` task; revisit
each when its blocker lands.

---

## Sequencing

Twenty tasks have landed and are gone from this list. What is left, in order:

```
Task 13                           (a campaign against an external corpus)
```

- `sorted(key=)` has landed since this list was written -- a callable argument
  and called, which is exactly what the value dispatch does; see DESIGN.md,
  *`sorted(xs, key=f)`*.

- `sorted(key=)` is now a small item rather than a blocked one — a callable
  passed as an argument and called is exactly what the value dispatch does --
  which is how `sorted(key=)` landed.
- **Task 13 is a campaign, not a change.** Its worth is the countable target.
  Treat the count as the deliverable and the individual features as the means.
- **Nothing here is a performance task.** Task 16's leftovers — the six
  `pyib_deep_equal` calls — are the only place a number is known to be
  available, and it is 72 ms on one benchmark. The numpy work is where the
  performance argument actually is, and it is not a task: an AOT compiler sees
  `a * b + c` whole and can fuse it into one loop where numpy allocates two
  temporaries. That is a real win and it is not in this list, because
  correctness comes first and Task 19 is still open.
