# Worklist

Seven open tasks, in dependency order, each standalone: assume the reader has no
context beyond the repository.

Thirteen tasks have been removed from this list because they landed: the
sequence-repetition guard, `__str__`/`__repr__`/`__eq__`/`__len__` dispatch, the
missing builtins, string and dict methods, a range bound to a variable, the
append-built list's element type, f-string format specs, the sanitizers and
ratchets in CI, both halves of the native-integer work, and both generator
collection tasks — Task 9, which made frames reachable and recycled the rows of
generators that finish, and Task 20, which swept the rows of the ones that do
not. `set` landed too, leaving only `frozenset` behind it (Task 8). Two of the
remaining seven are marked HALF DONE and say what landed inside them.

**Read this first.** What is left is two capabilities, one campaign, and three
tasks finishing `numpy`. **There is no known unbounded leak left**, which is new:
every table pyib has recycles its rows, and the ratchets in
`tests/memory_growth.py` hold all ten shapes flat. The shape this list opened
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

### Task 3: Closures and nested `def` — 🟡 HALF DONE (step 2 landed; steps 3–4 open)

> **Landed:** a nested `def` that captures nothing now compiles and runs
> (`tests/nested_functions.py`). Two fixes in `src/ir/lower.rs`:
>
> * `nested_unit_name()` — CPython keys a unit by *qualname*
>   (`outer.<locals>.inner`) while `MAKE_FUNCTION` sees only the bare `inner`.
>   Resolving the bare name against the module named no unit, so the function
>   value carried an index `CallValue`'s switch had no case for. Do **not** fix
>   this in `python_bridge.rs` — `analysis.rs:611 code_object_name` splits the
>   repr on a space and expects a bare name, so qualifying at the bridge breaks
>   `classes.py`, `call_arguments.py` and `string_methods.py`.
> * A `LOAD_FAST` no longer resolves to a module-level function of the same
>   name. A nested `def helper()` (or a parameter named `helper`) shadows the
>   module's `helper`; resolving against the module called the *outer* one,
>   silently. This was a latent wrong answer, not new.
>
> **Still open:** capture. Steps 3 and 4 below are untouched, and a capturing
> nested `def`, a decorator, and `nonlocal` all still refuse at compile time —
> which is the right failure while the cells are missing.
>
> **How much this blocks, measured.** Five ordinary shapes, five refusals, one
> root cause. Each was compiled against the current build:
>
> | program | refusal |
> |---|---|
> | a closure over a parameter | `calling a value inferred as Top` |
> | a decorator | `call with no resolved callee (offset 14)` |
> | `sum(x * x for x in range(5))` | `call with no resolved callee (offset 46)` |
> | `{k: k * 2 for k in range(3)}` | `'MAP_ADD' is not lowered to IR yet` |
> | `sorted(xs, key=lambda v: -v)` | `keyword arguments are only supported on user functions, classes and methods` |
>
> The last three are the ones the spec below predicts come free or nearly free:
> a generator expression and a dict comprehension are nested code objects, and
> `key=` wants a callable. `MAP_ADD` is P6's own entry and is the one that still
> needs work of its own after the cells land.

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

### Task 7: `super()`, `@staticmethod` and `@classmethod`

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
1. `super().m(...)` inside a method of a class whose bases are known resolves to
   the base's implementation at compile time and calls it directly, passing the
   same `self`. The zero-argument form is the only one to support; refuse
   `super(C, self)` with a message.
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

## P5 — numpy: finishing v0

`numpy` compiles to native code now: construction, printing, elementwise
arithmetic and comparison all match numpy 2.5.2 byte for byte, checked by
`tests/numpy_arrays.py` through the compiler and by `tests/fuzz_numpy_arrays.py`
and `tests/fuzz_numpy_repr.py` against the runtime underneath it. **The runtime
is ahead of the compiler**: `runtime/arrays.c` already implements reductions,
attributes, indexing, slicing, views, `reshape` and `.T`, and all of it is
checked against numpy — 80,705 observations over 3,006 generated programs. What
these three tasks do is make the compiler *reach* code that already works.

Read DESIGN.md, *Arrays*, first. It has the scope, the argument for rebuilding
numpy rather than linking it, and the list of what v0 deliberately refuses.

### Task 17: Array reductions, attributes and methods

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/builtins.rs`, `src/compiler/numpy_builtins.rs`,
  `src/compiler/ir_codegen.rs`
- Signatures & Types Needed:
```c
/* All of these exist and are checked. Nothing in the compiler calls them. */
double pyib_array_sum(double id);
double pyib_array_mean(double id);
double pyib_array_extreme(double id, bool want_max);
double pyib_array_size(double id);
int32_t pyib_array_ndim(double id);
int32_t pyib_array_dtype(double id);
double pyib_array_shape_at(double id, int32_t axis);
```

**2. Implementation Requirements**
1. A `BuiltinType` row for `Tag::Array` in `src/ir/builtins.rs`: the methods
   `sum`, `mean`, `min`, `max`, `copy`, `reshape`, and the attributes `shape`,
   `ndim`, `size`, `dtype`, `T`. That table is what three separate consumers
   read, so a member missing from it is a member the lattice, `can_emit` and the
   emitter each refuse differently.
2. Emitters in `numpy_builtins.rs`, one call each, following the pattern the
   construction functions already use.
3. `len(a)` is `shape[0]`, not `size` — they differ for a 2-D array, and getting
   it backwards is invisible until a test prints both.
4. `.shape` is a *tuple*, so it needs the list machinery: a 1-D array's is
   `(3,)`, with the trailing comma CPython prints for a one-element tuple.

**3. Constraints & Edge Cases**
- **The return tags are not all `Array`.** `sum`/`mean`/`min`/`max` give a
  number, `shape` a tuple, `dtype` a string, `ndim`/`size` an int. Declaring
  `Array` for any of them is the mistake this task most invites, and it is
  silent: the value prints through the array formatter and comes out as
  nonsense rather than failing.
- `a.dtype` printing as `float64`/`int64`/`bool` is a string, which means
  `a.dtype == np.float64` will *not* work. Refuse the comparison by name rather
  than letting it answer `False`.
- `mean` of an empty array is `nan` in numpy and warns on stderr. The
  differential suite compares stderr, so either reproduce the warning or keep
  the case out of the corpus and say which.

**4. Verification**
```bash
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
```
Extend `tests/numpy_arrays.py`. Two rules govern what it may print, and the
second one bites here specifically: pyib has one number type, so a printed
scalar is `1` where CPython prints `1.0`. **Compare reductions, never print
them** — `print(a.sum() == 6.0)`.

---

### Task 18: Indexing, slicing and views — and the escape rule they unblock

> **This is the one that changes existing correctness rather than adding to it.**
> A view shares its base's buffer, so a base freed while a view of it is live
> leaves the view reading freed memory. The collector already handles that:
> `mark_value`'s `PYIB_TAG_ARRAY` case marks base-through-view, and
> `a_live_view_keeps_its_base_alive` in `src/runtime_api.rs` fails with *the base
> was swept while a view of it was live* if that line is deleted. **Regions do
> not.** `escape.rs` has no rule saying a view escaping escapes its base, and it
> could not have one, because until this task lands no Python syntax builds a
> view. Landing indexing without the escape rule is what makes the gap reachable.

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/escape.rs`, `src/compiler/ir_codegen.rs`,
  `src/compiler/numpy_builtins.rs`
- Signatures & Types Needed:
```c
double pyib_array_slice(double id, double start, double stop, double step);
double pyib_array_row(double id, double row);      /* grid[1] on a 2-D array */
double pyib_array_get(double id, double index);    /* a[0] -> a number */
void   pyib_array_set(double id, double index, double value);
double pyib_array_reshape(double id, int32_t ndim, double rows, double columns);
double pyib_array_transpose(double id);
```

**2. Implementation Requirements**
1. Route `BINARY_SUBSCR` on `Tag::Array` in `ir_codegen.rs`: an integer index
   gives a *number*, a slice gives an *array*. Two different result tags off one
   syntax, decided by the subscript's own tag.
2. Route `STORE_SUBSCR` the same way, to `pyib_array_set`.
3. The escape rule in `escape.rs`: a value that is a view escapes its base. The
   existing `Reason::StoredInto` chain is the shape to follow — the report has
   to name the base, because the base is the thing the author would have to stop
   holding.
4. Negative indices, and `IndexError: index 5 is out of bounds for axis 0 with
   size 3` — numpy's exact wording, which `runtime/arrays.c` does not yet raise
   because it has no exception machinery wired in.

**3. Constraints & Edge Cases**
- **`a[0]` crosses the boundary where pyib loses precision.** An int64 element
  above 2^53 does not survive extraction into a pyib number. That is the same
  2^53 edge the tag lattice already enforces; make it a refusal at the extraction
  site, not a silent rounding.
- A view of a view names the *owner*, not the intermediate — `array_new_view` in
  `runtime/arrays.c` already does this, and the escape rule must not assume a
  chain to walk.
- `reshape` of a non-contiguous view *copies* and the result aliases nothing.
  That is numpy's rule, already implemented; the escape analysis must not assume
  every `reshape` result is a view.

**4. Verification**
```bash
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
python3.12 tests/memory_growth.py
CFLAGS="-fsanitize=address,undefined" python3.12 tests/fuzz_numpy_arrays.py
```
The sanitized run is not optional here. A base freed under a live view is
exactly the bug ASan reports and a green differential suite does not: the read
returns whatever the allocator left behind, which is usually still the right
number. Add a `tests/numpy_arrays.py` case that writes through a view and prints
the base, and one that drops the base's binding and reads the view after a loop
long enough to reach a safepoint.

---

### Task 19: The refusals v0 owes, and the printing it does not cover

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/numpy_builtins.rs`, `runtime/arrays.c`,
  `runtime/array_format.c`

**2. Implementation Requirements**
1. **`if a == b:` must raise.** A comparison gives an array, and an array with
   more than one element has no truth value: numpy raises `ValueError: The truth
   value of an array with more than one element is ambiguous. Use a.any() or
   a.all()`. `pyib_array_is_truthy` handles the size-1 case; the trap for
   everything else is not wired, so today the branch takes a plausible wrong
   direction. This is the highest-value item in this task by some distance.
2. **Summarisation above 1,000 elements.** numpy prints `[   0    1    2 ...
   998  999 1000]` and numpy 2 appends `shape=(1200,)` to the `repr`. Neither
   the model in `tests/numpy_support/repr_model.py` nor `array_format.c` covers
   it, so an array that large prints differently — silently.
3. **0-d arrays.** `np.array(3.0)` has no place in the shape scheme yet.
4. Everything DESIGN.md lists as refused — other dtypes, boolean masks, fancy
   indexing, `linalg`, `random`, `where`, `concatenate`, N-d past two — should
   name itself. Check each actually does; a registry module answers "no such
   member" for free, but `np.zeros((2, 3))` passing a *tuple* is an arity match
   with a wrong argument type, which is the shape that gets through.

**3. Constraints & Edge Cases**
- Item 1 needs an exception, and `runtime/arrays.c` deliberately includes
  nothing from `pyib_rt.h` so it stays checkable against numpy on its own. The
  raise belongs on the compiler side, or in `array_bridge.c`, which already
  exists for exactly this reason.
- `np.array([1.0]) / 0.0` writes a `RuntimeWarning` to stderr and the suite
  compares stderr. Decide between reproducing the warning machinery and keeping
  division by zero out of the corpus, and write the decision down.

**4. Verification**
```bash
python3.12 tests/run_compare.py
python3.12 tests/fuzz_numpy_repr.py
```
For item 1, the test is that the program *fails* with numpy's message and exit
code — `tests/unguarded_errors.py` is the harness for a program that asserts on
stderr rather than stdout, since the differential suite cannot express it.
For item 2, extend `corpus` in `repr_model.py` past the threshold; it already
generates arrays up to 300 elements and the change is the bound.

---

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
| `super().__init__()` — `'COPY_FREE_VARS' is not lowered` at runtime, via a stub | probe (and Task 7) |
| `@staticmethod` — `'f' is not a method of any class here` | probe (and Task 7) |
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

Thirteen tasks have landed and are gone from this list. What is left, in order:

```
Task 17 ──> Task 18 ──> Task 19   (numpy v0; 18 is the one with a correctness
                                   change in it, and 17 is its warm-up)

Task 3 ─┬─> generator expressions (closures unblock callables and comprehensions)
        └─> sorted(key=)

Task 7, 8                         (breadth; independent of everything above)
Task 13                           (a campaign against an external corpus)
```

- **The numpy three first, in order** — they are the front of the list now that
  Tasks 9 and 20 have closed the generator leak in both its shapes and there is
  no known unbounded leak left. Task 17 is a table row and an emitter per
  member against machinery that works, which makes it the cheapest way to learn
  the shape. Task 18 is the one that matters: it is the only task in this list
  that makes an *existing* correctness gap reachable, because it is what lets a
  program build a view, and `escape.rs` has no rule for one. Doing 18 without
  its escape rule is worse than not doing 18. Task 19 is refusals and printing,
  and its first item — `if a == b:` taking a plausible wrong branch — is the
  only silent wrong answer left anywhere in this list.
- Task 3 is the largest completeness unlock and the most likely to need
  splitting; the no-capture half already landed on its own.
- Task 7 is a registry row and an emitter against machinery that already works,
  and a good first task for someone new to the compiler.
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
