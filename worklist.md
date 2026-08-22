# Worklist

Four open tasks, in dependency order, each standalone: assume the reader has no
context beyond the repository.

Eighteen tasks have been removed from this list because they landed: the
sequence-repetition guard, `__str__`/`__repr__`/`__eq__`/`__len__` dispatch, the
missing builtins, string and dict methods, a range bound to a variable, the
append-built list's element type, f-string format specs, the sanitizers and
ratchets in CI, both halves of the native-integer work, and both generator
collection tasks (Task 9, which made frames reachable and recycled the rows of
generators that finish, and Task 20, which swept the rows of the ones that do
not), and Tasks 17, 18 and 19, which finished `numpy` v0. `set` landed too,
leaving only `frozenset` behind it (Task 8). Two of the remaining four are
marked HALF DONE and say what landed inside them.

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

### Task 3: Closures and nested `def` — 🟡 HALF DONE (capture landed; two shapes still refuse)

> **Landed: capture, `nonlocal`, and closures that outlive the frame that built
> them.** A captured variable is a **cell**: a one-element list in the local slot
> of the name it belongs to. The enclosing scope and every closure over it hold
> the same list row, so a write through any of them is seen by all — which is
> the whole of what makes a closure a closure rather than a copy, and what
> `nonlocal` writes through. A closure value is `[function index, cell, cell,
> ...]`, one list, under `TAG_CLOSURE`.
>
> **Lists rather than a table of its own, and that is the design.** A cell is
> collected, reclaimed by a region and generation-checked because a list is;
> `mark_value` already walks a list's elements, so a closure marks its cells and
> a cell marks what it captured with no case added anywhere. The whole feature
> is two IR instructions (`MakeClosure`, `BindClosure`), five opcodes in the
> lowerer, one tag, and one global the call site writes and the callee reads at
> entry. There is no closure table, no new sweep and no new collector root.
>
> **One rule was needed, and MEMORY.md had predicted it:** a closure that
> escapes takes its cells with it. Without it the region frees the cells when
> the enclosing frame exits and the returned closure reads a recycled row — a
> segfault on the first program that returned a closure, which is how it was
> found. One line in `escaping_values_seeded`.
>
> **What the earlier note predicted, against what happened.** It listed five
> refusals with "one root cause". Two of the five now work and three do not, and
> the reason the three do not is a *different* fact than the one that was
> missing:
>
> | program | now |
> |---|---|
> | a closure over a parameter | **works** |
> | a counter with `nonlocal` | **works** |
> | a decorator | still refuses — `calling a value inferred as Bottom` |
> | a closure in a module *global* | still refuses — `calling a value inferred as Top` |
> | `sum(x * x for x in range(5))` | still refuses — a genexp is a nested *generator*, not a nested def |
>
> **Both remaining refusals are a missing tag, not missing machinery**, and they
> are worth separating in the next person's head:
>
> * **A captured value arrives as a list element, so its tag is unknown.** That
>   is fine for data — every operation on it dispatches at runtime — and fatal
>   for a *callable*: `fn(x)` where `fn` was captured has no tag to switch on, so
>   a decorator refuses. Fixing it means typing a cell's contents through the
>   closure slot, which is interprocedural: the enclosing unit knows what it put
>   in slot *i* and the nested unit reads it back.
> * **A global assigned from a call gets no return tag at all.** `infer_global_tags`
>   runs *before* the return/parameter fixpoint (`program.rs`), so `c =
>   make_counter()` leaves `c` at `Top`, and a `Top` callee is only allowed
>   where the program has classes. This is not about closures — it is why any
>   function value in a module global is fragile — and it is one ordering change
>   plus a runtime arm for `TAG_FUNCTION`/`TAG_CLOSURE` in
>   `emit_instantiate_dynamic`, which today switches over classes alone.
>
> A closure held in a *local* has neither problem, which is what
> `tests/nested_functions.py` drives: two counters with independent cells, a
> captured parameter, two closures sharing one cell, a closure built in a loop,
> and one that survives a collection under `PYIB_GC_STRESS=1`.

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/lower.rs`, `src/compiler/ir_codegen.rs`
- Signatures & Types Needed:
```rust
// Two refusals, both in lower.rs, and between them they block a large slice of
// ordinary Python:
//   lower.rs:1677  "a code object constant (a nested def) is not lowered to IR yet"
//                  "closures are not supported"
//
// Task 9 of the previous worklist gave a function a value representation
// (`TAG_FUNCTION`, payload = a compile-time function index) and made `CallValue`
// dispatch it through a switch. What is missing is making one that *captures*.
```

**2. Implementation Requirements**

*Steps 1–4 have landed; what is left is the two facts the note above names — a
captured callable's tag, and a global's return tag.*

1. Lower a nested `def` as its own unit, the way a method already is, and give
   the enclosing scope a way to name it.
2. A nested function with no free variables needs no capture at all and is the
   case to land first — it is `TAG_FUNCTION` and the existing switch, and it
   already covers `def outer(): def inner(): ...; return inner`.
3. Free variables (`MAKE_CELL`, `LOAD_DEREF`, `STORE_DEREF`, `COPY_FREE_VARS`)
   need a cell per captured binding and a payload that carries both the function
   index and its cells — which is a second payload, so it needs a table row the
   way `csv`'s writer does. Treat it as a second commit, gated on the first.
4. `nonlocal` is the same mechanism seen from the write side and should land
   with the cells, not before.

**3. Constraints & Edge Cases**
- This is the largest task here and the one most likely to want splitting. The
  no-capture case is genuinely useful on its own — decorators that return the
  function unchanged, and `outer()()` — so land it and stop if the cell work
  grows.
- Generator expressions and dict/set comprehensions compile to a nested code
  object, so they are downstream of this. Do not attempt them here; note in the
  commit message which of them start working for free.
- `@property` and `@staticmethod` are *decorator syntax* but are resolved
  structurally rather than by calling anything, which is why `@property` already
  works and general decorators do not. Do not conflate them; Task 7 covers the
  method decorators.
- A closure that captures a value the region system would reclaim is a live
  reference the escape analysis cannot see. `MEMORY.md` records the same hazard
  for generator frames, whose fix was to treat the frame as an escaping store —
  do the same for cells, and say so in `MEMORY.md`.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
python3.12 tests/memory_growth.py
```
Add `tests/nested_functions.py`: a nested def returned and called; one passed to
another function; a decorator that returns its argument unchanged; and — once
cells land — a counter closing over a local, and `nonlocal` writing through one.

---

## P2 — breadth, cheap per item

These are where a contributor gets fast wins. Each is mostly registry rows and
emitters against machinery that already exists; none needs a design. Four of the
six have landed — Task 7 is the one left, and Task 13 is the campaign that keeps
finding more of them.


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

### Task 7: `@staticmethod` and `@classmethod` — 🟡 HALF DONE (`super()` landed)

> **Landed: `super()`, the zero-argument form, resolved at compile time.** The
> walk starts at the class's *bases* rather than at the class, which is the
> whole difference between it and an ordinary method call: starting at the class
> finds the very method making the call and recurses until the stack runs out.
> `tests/inheritance.py` drives three levels, a base that does not override the
> member so the walk has to keep going up, and an `__init__` that calls up and
> then adds to what the base set.
>
> It is one IR instruction (`CallSuper`) that carries the *member name* and
> nothing about the hierarchy, because the MRO lives with the class table and
> codegen is where that is: `resolve_member` over `info.bases` gives the
> qualname, and the call is then an ordinary direct call with the same `self`.
> A class with no base, a base that defines no such member, and the two-argument
> `super(C, self)` are each a named refusal.
>
> **Two things about the bytecode that are worth knowing before touching this.**
> `super()` compiles to *three* loads and a `LOAD_SUPER_ATTR`: the `super`
> builtin, a `__class__` free variable, and `self`. Neither of the first two is
> a value pyib has -- the base is resolved at compile time, so there is no super
> object to build -- so both lower to a placeholder the `LOAD_SUPER_ATTR` drops.
> The `__class__` one matters twice over: it is the only cell *no enclosing unit
> creates* (the class body machinery does), so once closures landed it would
> otherwise have lowered to a read of a closure that was never built. It is
> refused anywhere other than a `super()`.
>
> **Still open: the two decorators.** `@staticmethod` and `@classmethod` are
> recognised structurally from the decorator name, the way `@property` already
> is -- `collect_classes` in `analysis.rs` is the place, and today they land in
> `unsupported`, so the call refuses with *'twice' is not a method of any class
> here*. What makes them more than a registry row is the **call**: pyib binds a
> receiver as the first argument to every method, and a static method takes
> none while a classmethod takes the class (`TAG_CLASS`) instead of the
> instance. Both forms of the call have to work -- `C.s()` and `C().s()` -- and
> those are two different paths through the lowerer, so budget for the call
> sites rather than for the scan.

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/objects.rs`, `src/ir/lower.rs`
- Signatures & Types Needed:
```rust
// Both currently fail. `super()` lowers but the unit is refused and becomes a
// stub that traps at run time; `@staticmethod` fails at compile time with
// "'s' is not a method of any class here".
//
// The MRO is already resolved at compile time -- `resolve_class_bases` and
// `state.resolve_member(class_name, name, ...)` walk it for `__init__` today.
```

**2. Implementation Requirements**

*Step 1 has landed; steps 2 and 3 are what is left.*

1. ~~`super().m(...)` inside a method of a class whose bases are known resolves
   to the base's implementation at compile time and calls it directly, passing
   the same `self`. The zero-argument form is the only one to support; refuse
   `super(C, self)` with a message.~~ **Done** — see the note above.
2. `@staticmethod` binds a function with no `self`; `@classmethod` binds one
   whose first parameter is the class. Both are recognised structurally from the
   decorator name on the method, which is how `@property` already works — read
   that path first, it is the model.
3. Calling a static method on the *class* (`C.s()`) and on an *instance*
   (`C().s()`) must both work.

**3. Constraints & Edge Cases**
- `@property` works today and is resolved structurally rather than by calling
  anything. These two are the same shape. General decorators are Task 3 and are
  a different mechanism — do not build one for the other.
- `classmethod` needs the class as a first argument, which is `TAG_CLASS`, and
  that already exists as a value.
- `super()` in a class with no base, or with a base pyib did not compile, must
  refuse rather than silently calling the class's own method — that would be
  infinite recursion.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Extend `tests/inheritance.py` with `super()` at two levels of depth, and add
static and class methods called both ways.

---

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
| `@staticmethod` / `@classmethod` — `'f' is not a method of any class here` | probe (and Task 7) |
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

Eighteen tasks have landed and are gone from this list. What is left, in order:

```
Task 3 ─┬─> generator expressions (closures unblock callables and comprehensions)
        └─> sorted(key=)

Task 7, 8                         (breadth; independent of everything above)
Task 13                           (a campaign against an external corpus)
```

- **Task 3 first**, now that numpy v0 is finished: it is the largest
  completeness unlock left, and everything remaining is a missing capability
  that announces itself rather than a wrong answer that does not.
- Task 3 is the largest completeness unlock and the most likely to need
  splitting; the no-capture half already landed on its own.
- Task 7 is down to its two decorators; `super()` has landed. What is left is a
  registry row against machinery that already works, plus the call sites, which
  are the part that is not a row: a static method takes no receiver and a
  classmethod takes the class where pyib binds an instance.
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
