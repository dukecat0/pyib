# Worklist

Three open tasks, in dependency order, each standalone: assume the reader has no
context beyond the repository.

Twenty tasks have been removed from this list because they landed: the
sequence-repetition guard, `__str__`/`__repr__`/`__eq__`/`__len__` dispatch, the
missing builtins, string and dict methods, a range bound to a variable, the
append-built list's element type, f-string format specs, the sanitizers and
ratchets in CI, both halves of the native-integer work, and both generator
collection tasks (Task 9, which made frames reachable and recycled the rows of
generators that finish, and Task 20, which swept the rows of the ones that do
not), and Tasks 17, 18 and 19, which finished `numpy` v0. `set` landed too,
leaving only `frozenset` behind it (Task 8), and Task 7 closed with `super()`
and the two method decorators. Task 3 closed with decorators, and the note that
replaced it opens P1; one of the three still open is marked HALF DONE and says
what landed inside it.

**Read this first.** What is left is two capabilities and one campaign. Two
things are new and worth knowing before picking any of them up: **there is no
known unbounded leak left** — every table pyib has recycles its rows, and the
ratchets in `tests/memory_growth.py` hold all ten shapes flat — and **there is
no known silent wrong answer left**, the last one having been `if a == b:` on
two arrays, which answered `true` for all of them. The shape this list opened
with, *the compiler is correct about what it can see and nothing made it look*,
is the shape to keep probing for: every P0 item was found
that way rather than by a failing test, because a test that would have failed
was a test nobody had written.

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
> structurally, so the wrapper is no longer a method of any class), a wrapper
> taking `*args`, and generator expressions — which is the task below.

### Task 21: Generator expressions

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/lower.rs`, `src/ir/degen.rs`
- Signatures & Types Needed: none new. A genexp is a nested unit that
  `RETURN_GENERATOR`s, so both halves — the nested-unit machinery and the
  generator rewrite — already exist; what is missing is the shape that joins
  them.

**2. Implementation Requirements**

`sum(x * x for x in range(5))` compiles to `MAKE_FUNCTION` of the genexp's code,
`GET_ITER` on the outermost iterable, and `CALL 0` — the same no-`PUSH_NULL`
convention a decorator uses, with the iterator riding in the NULL's slot. Two
things refuse today, and they are the two ends of the same feature:

1. **The call.** The pending callee of the *enclosing* call (`sum`) is still on
   the callee stack when the genexp's `CALL 0` arrives, so it is popped by the
   wrong call and the refusal names the wrong function: `sum takes one argument,
   got 0`. The decorator path handles this convention only when nothing is
   pending, deliberately — a pending callee sits at an offset each shape
   measures differently. This one needs the genexp recognised at its
   `MAKE_FUNCTION`, not at the `CALL`.
2. **The body.** `g = (x * x for x in range(4))` gets past the call and refuses
   in `degen` with `%1 has no iterator state`: the unit's iterable arrives as an
   *argument* (CPython passes `.0`), where every generator `degen` rewrites owns
   the loop it drives.

Landing either alone is worth nothing — the call with no body refuses later, the
body with no call is unreachable — so treat them as one change.

**3. Constraints & Edge Cases**
- A generator function used as a value is a standing refusal, and a genexp is
  one: calling it builds a frame rather than running a body. Whatever resolves
  the call has to build the generator, not dispatch it through the function
  switch.
- `sum(...)`, `list(...)`, `max(...)` over a genexp are the shapes that make
  this worth having; a genexp bound to a name and iterated is the same feature
  with the consumer written out.
- Dict and set comprehensions already landed and are *inlined* rather than
  nested, so they are not downstream of this.

**4. Verification**
```bash
cargo build --release && cargo test --release -- --test-threads=1
python3.12 tests/run_compare.py
```
Add `tests/generator_expressions.py`: a genexp consumed by `sum`, one bound to a
name and iterated, one with a condition, and one nested inside a function.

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

Codon ships thirteen benchmarks at `bench/codon/` in its repository. Measured
against the current compiler, **one of them runs**: `primes`. Unmodified,
*none* of them compiles — every one dies on its first line, `import time` (11 of
13) or `import random` (2 of 13), because they self-time.

The blockers, each verified by compiling the benchmark:

| benchmark | blocker |
|---|---|
| `primes` | — runs, matches CPython |
| `binary_trees` | `**`, `map(fn, xs)`, two-argument `max` — **all done**; runs |
| `mandelbrot` | complex numbers (`complex()`, `0j`, `abs(z)`) — not building |
| `sum`, `spectral_norm` | a range bound to a variable — **done**; re-measure |
| `fannkuch` | two-argument `max(a, b)` — **done** |
| `word_count` | `str.split()` with no separator (split on whitespace) |
| `float` | `list * int` |
| `chaos`, `go` | `random` |
| `taq` | `statistics` |
| `nbody` | a default argument whose value is a module global |
| `set_partition` | a generator taking keyword arguments |

plus `time.time()` for 11 of them and `sys.argv` for 5 — **both done**.

1. Do the shallow ones, in this order: `time.time()` and `sys.argv` (registry
   rows, and they unblock every benchmark's harness), then `**`, two-argument
   `max`, whitespace `str.split()`, and list repetition.
2. `map(fn, xs)` arrived while running `binary_trees`: it emits a loop that
   dispatches each element through the `CallValue` function switch, collecting
   into a fresh list (not lazy like CPython's, but a list is the shape
   `sum`/`for` consume). `binary_trees` also needed a small adaptation:
   `make_check`'s defaults are *functions* (`make=make_tree, check=check_tree`)
   and pyib records only constant defaults, so they were inlined into the body.
2. `list * int` is a deliberate *refusal*, and the guard that makes it one now
   fires correctly — that was its own task and it landed. Implementing
   repetition replaces the refusal; the guard's message tells the user to build
   the sequence with a loop, which is the thing to stop saying. Do not remove
   the guard for tuples in the same change unless tuple repetition is
   implemented too.
3. Keep the adapted benchmarks out of `tests/`. They are a coverage probe, not a
   differential corpus: several are slow, and their outputs are floats whose
   digits pyib and CPython need not agree on. A script under `tests/` that
   fetches, adapts and reports is the right shape if this is to be repeatable.

**3. Constraints & Edge Cases**
- **The target is 8 of 13**, not 13. The remaining five need real work: `random`
  and `statistics` are modules, `nbody` needs defaults evaluated from globals
  *and* nested tuple unpacking in a `for` target, and `set_partition` needs
  generators with keyword arguments. Say which of the eight actually landed
  rather than reporting the campaign as done.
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
mkdir -p /tmp/cb && cd /tmp/cb
for f in binary_trees chaos fannkuch float go mandelbrot nbody primes \
         set_partition spectral_norm sum taq word_count; do
  curl -sS -o $f.py https://raw.githubusercontent.com/exaloop/codon/develop/bench/codon/$f.py
done
```
Adapt away `time` and `sys.argv`, then for each: compile, run, and diff against
CPython. Report the count of benchmarks that *run and match*, which is 1 today.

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

### Task 8: `frozenset` — 🟡 HALF DONE (`set` landed; `frozenset` open)

> **Landed:** `set` is a table of its own in `runtime/sets.c`, laid out like
> CPython's `setobject.c`, so it iterates and prints in CPython's order rather
> than in insertion order. Literals, comprehensions, `in`, `len`, iteration,
> `add`/`discard`/`remove`/`clear`/`update`/`copy`, the four algebra methods and
> their `|`/`&`/`-`/`^` spellings, `issubset`/`issuperset` and equality all
> work. See DESIGN.md, *Sets*.
>
> This task's own advice was **wrong and worth recording as wrong**: it said not
> to try to match CPython's set order and to print `sorted(s)` instead. Matching
> it turned out to be the cheaper option — the order falls out of transcribing
> the table — and it is what `tests/sets.py` asserts. The one case that still
> differs is a set *literal* whose members collide, because CPython folds it to a
> marshalled frozenset constant whose layout is not recoverable from the members.

**1. Target Module & Interfaces**
- Target File / Path: `runtime/sets.c`, `src/ir/tags.rs`, `src/compiler/sets.rs`
- What is missing: `frozenset` has no tag and no constructor. `frozenset(xs)` is
  refused as an unknown builtin.

**2. Implementation Requirements**
1. Decide the representation *before* writing anything: a second tag, or a flag
   on the existing set row. A flag is smaller and makes every set operation work
   unchanged; a tag is what makes `type(x)` and printing (`frozenset({1, 2})`
   rather than `{1, 2}`) distinguishable without reading the row.
2. `frozenset()`, `frozenset(xs)`, and the mutation methods refusing on one.
3. Printing: CPython renders an empty one as `frozenset()` and a populated one
   as `frozenset({1, 2})` — the braces are inside the call.

**3. Constraints & Edge Cases**
- A frozenset is hashable, which a set is not, so it can be a dict key or a
  member of another set. That is the reason to have one at all, and it means
  `pyib_hash_value` needs a case — a *content* hash, since two equal frozensets
  built in different orders have different tables. Deciding not to support that
  is legitimate, but say so, because "a frozenset that cannot be a key" is most
  of the point gone.
- The literal-order gap above applies unchanged.

**4. Verification**
```bash
cargo test -- --test-threads=1 && python3.12 tests/run_compare.py
```
Extend `tests/sets.py` rather than adding a file: the two types share a table
and the interesting assertions are the ones that tell them apart.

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

What the same probe run found *working*, which is worth recording because none
of it is obvious from the refusals above: `xs[1:]`, `"ab" * 3`, `for k, v in
d.items()`, `for a, b in pairs`, and `while ... else`.

The `csv` module keeps its own list of what it deliberately does not model, at
the top of `src/compiler/csv_builtins.rs`. Each entry there needs a catchable
exception, a dialect object, or a lazy iterator, so none is a `csv` task; revisit
each when its blocker lands.

---

## Sequencing

Nineteen tasks have landed and are gone from this list. What is left, in order:

```
Task 21  generator expressions   (what Task 3 left; the last nested-unit shape)
         sorted(key=)            (a callable argument, which Task 3 unblocked)

Task 8                            (breadth; independent of everything above)
Task 13                           (a campaign against an external corpus)
```

- **Task 21 first.** It is what Task 3 left behind, and it is the shape a
  comprehension's readers reach for: `sum(x * x for x in xs)` is the idiom, and
  it refuses today naming the wrong function.
- `sorted(key=)` is now a small item rather than a blocked one — a callable
  passed as an argument and called is exactly what the value dispatch does.
- Task 8 is down to `frozenset`, and its own note records the advice it gave
  that turned out to be wrong: matching CPython's set order was cheaper than
  avoiding it.
- **Task 13 is a campaign, not a change.** Its worth is the countable target.
  Treat the count as the deliverable and the individual features as the means.
- **Nothing here is a performance task.** Task 16's leftovers — the six
  `pyib_deep_equal` calls — are the only place a number is known to be
  available, and it is 72 ms on one benchmark. The numpy work is where the
  performance argument actually is, and it is not a task: an AOT compiler sees
  `a * b + c` whole and can fuse it into one loop where numpy allocates two
  temporaries. That is a real win and it is not in this list, because
  correctness comes first and Task 19 is still open.
