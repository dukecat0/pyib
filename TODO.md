# TODO

**One list.** It replaces `TODO.md`, `worklist.md`, `next.md` and `task.md`,
which between them had grown to 2,000 lines of which most was a changelog of
finished work.

Every item below was **verified against the current build** by compiling it, not
carried over from a previous list. Anything that turned out to already work has
been deleted rather than ticked — a todo list should contain todos.

Where the finished work is recorded, so nothing is lost by its absence here:

* **`DESIGN.md`** — why things are the way they are. The design record.
* **`MEMORY.md`** — the three memory layers.
* **`STDLIB.md`** — the procedure for adding a stdlib member. Read before any
  registry work.
* **`NUMPY.md`, `TKINTER.md`, `ENUM.md`, `RANDOM.md`** — per-module roadmaps,
  each with its own staging and verification.
* **`TKINTER_TODO.md`** — the live, detailed tkinter working list. Actively
  maintained; **this file does not duplicate it.**
* `git log` — the landed work, with the reasoning in the commit bodies.

## The rule that decides ties

From `STDLIB.md`, and it orders this whole list:

> **Never fabricate a value.** An error naming the member beats a subtly
> different answer.

So: wrong answers first, refusals second, breadth third. A refusal costs a user
a workaround; a wrong answer costs them a day and they may never find out.

## How to run things

```bash
cargo build --release
cargo test -- --test-threads=1     # single-threaded: the tests share the runtime's tables
python3.12 tests/run_compare.py    # the differential suite
python3.12 tests/memory_growth.py  # the allocation ratchet, sixteen shapes
python3.12 tests/codon_compare.py  # the external corpus, currently 8 of 13
make compare-mem                   # CPython vs pyib vs Codon, peak RSS
```

The suite needs `numpy` importable by its CPython 3.12. The two `fuzz_numpy_*`
harnesses **skip with a note** when it is missing, so a machine without numpy
stays green while silently checking less — look for a count, not "skipped".

---

## P0 — wrong answers and unbounded growth

Five items. Two are wrong answers; three are leaks that no ratchet covers.
Numbering is global across this file, so the added items carry the next free
numbers rather than shuffling P1's. The leaks were found by probing memory
shapes rather than by a failing test, which is the pattern recorded at the
bottom of this file.

### 1. A string as the iterable of `list()` / `tuple()` / `set()` / `sorted()`

```python
print(list("abc"))          # CPython: ['a', 'b', 'c']
                            # pyib:    pyib: internal error: list id 0 is out of range (0 live)
```

Same for `tuple("ab")`, `set("aabbc")` and `sorted(set("cba"))`. The conversion
emitters read every payload as a list id, and a string's payload indexes the
*string* table — the identical shape as the range bug that corrupted
`set_partition`, which is recorded in `DESIGN.md`.

Two things make this P0 rather than a refusal:

* it is **ordinary Python**, not a corner;
* the message is `internal error`, which is a bug report about the compiler
  rather than a statement about the program. Even the refusal would be better.

The fix has a precedent to copy exactly: ranges were given a `PYIB_TAG_RANGE`
arm in `pyib_iterative_to_list` and routed there from every emitter that walks a
sequence (`walks_a_sequence`). A string needs the same arm.

**Verify:** `tests/string_sequences.py` alongside `tests/range_sequences.py`,
covering all four conversions plus `min`/`max`/`sum`/`reversed`/`enumerate` on a
string. Deliberately: the range fix landed with exactly that file shape, and the
string case was missed because no test asked.

**Verify:** a `tests/range_containers.py` covering a range in a list, in a dict
value, in a tuple, and passed to and returned from a function.

### 16. A string slice segfaults

```python
s = "abcdef"
print(s[1:3])               # CPython: bc
                            # pyib:    Segmentation fault
```

Every form does it: constant bounds, variable bounds, inside a function. The
slice emitter routes a `Str` container into the *list* machinery, which reads
`pyib_list_value_ptrs` at the string's payload -- so a program that slices a
string indexes the list table with a string id. The same family as #1, and the
worse end of it: #1 traps with a message, this reads whatever is at row 0.

It also constrains the memory work, which is how it was found. `ir_codegen.rs`
tracks a slice result in the region only where the lattice settled the container
on a `List`, `Tuple` or `Array`, because releasing what the string path returns
would put row 0 of the list table on the free list -- a wrong answer promoted to
a corrupted heap. When this is fixed, that guard is what to widen.

**Verify:** slices of a string with constant, variable and omitted bounds, and a
negative step, in `tests/string_sequences.py` beside #1.

### 17. A range stored in a list reads back empty

```python
xs = []
for i in range(2):
    xs.append(range(i, i + 3))
print(len(xs[0]))           # CPython: 3
                            # pyib:    0
```

Wrong answer, no message. A range read back out of a container loses its bounds;
`len` of it is 0 and iterating it yields nothing. Direct binding is fine
(`r = range(0, 3); len(r)` is 3) and so is a list literal of ranges, so it is the
store-then-load path rather than the table. Predates the range table recycling
its rows -- it reproduces identically before that change -- but it is the reason
`tests/reclaimed_intermediates.py` holds its ranges in names rather than a list.

**Verify:** a `tests/range_containers.py` covering a range in a list, in a dict
value, in a tuple, and passed to and returned from a function.

### 18. An unbounded leak: a call result in a loop inside a function

```python
def build(i):
    return [i, i + 1, i + 2]

def work(n):
    i = 0
    while i < n:
        xs = build(i)      # not tracked: a call result, not provably frame-local
        i = i + 1          # no safepoint: a function body never gets one
```

357 MB at 3.2M iterations against CPython's flat 13.1 MB. Linear, ~112
bytes/iteration, no plateau.

Reclaimed by nothing: regions do not track it, and the collector does not run
inside a function. `runtime/collect.c` already names this exact shape as the
counterexample that explains the safepoint restriction — what was never done is
measure it. Not the shape `list_in_call` covers: there the list dies *inside*
the callee (`return len(xs)`), so the callee's region frees it; here it escapes
the callee and no caller tracks it either. **No ratchet shape covers it.**

`MEMORY.md`, *The open leaks* #3, has the options. The narrowest is caller-side
tracking using `escape.rs`'s existing `returns_fresh`.

**Verify:** add the shape to `tests/memory_growth.py` **first** — a leak with no
ratchet is a leak that comes back — then
`python3.12 tests/memory_growth.py`.

### 19. An unbounded leak: widgets

```python
w = tk.Label(root, text="x")
w.destroy()                    # called, and it still leaks
```

2,000 widgets → 99.2 MB; 80,000 → 237.2 MB. Linear, ~1.8 KB each. (The ~99 MB
floor is the Tk interpreter, not a leak.)

`runtime/tcl.c` has a free list but no collector integration. Creating and
destroying widgets is a GUI's most ordinary pattern, so this bites the first
real tkinter program. Establish first whether the leaking side is the row, the
Tcl object, or both.

`TKINTER.md` Stage 4 flagged the surrounding area — a `mainloop()` program never
reaches a safepoint either, so nothing in it is collected at all — and neither
half is done.

**Verify:** a ratchet shape, then `python3.12 tests/memory_growth.py`.

---

## P1 — refusals on ordinary Python

Each is loud, so none is urgent by the rule above. Ordered by how ordinary the
code is.

| # | what | today's message |
|---|---|---|
| 4 | `sorted("cba")` | `sorted() of a Str` |
| 5 | `next(it)` | `'next' has no module-global storage` |
| 6 | `**kwargs` on a user `def` | `'f' has no parameter named 'a'` |
| 7 | `xs[1:3] = [9, 9]` | `'STORE_SLICE' is not lowered to IR yet` |
| 8 | `"%s" % v` with no placeholder in the template | `format template has no '%s' placeholder` |
| 9 | `__name__` | `'__name__' has no module-global storage` |
| 10 | `complex()`, `0j`, `abs(z)` | `'complex' has no module-global storage` |
| 11 | a default evaluated from a global | `function 'f' is missing a value for parameter` |
| 12 | `generator.throw()` / `.send()` / `.close()` | refused in `lower.rs` |

**4 and 5 are the cheapest and the most ordinary.** `sorted("cba")` falls out of
P0's fix — the same conversion path — so land them together. `next(it)` is a
builtin row against generator machinery that already works.

**6 (`**kwargs`) is the one with reach beyond itself.** It is the single language
blocker for compiling real library code: `TKINTER.md` measured 205 uses across 11
files in the stdlib's `tkinter` alone. Everything else pyib refuses in that
library is already supported.

**8, 9, 10 and 11 are each one Codon benchmark** — see P2.

**Verify:** one line in a `tests/*.py` per item, and for anything that stays
refused, a case in `tests/unguarded_errors.py`, which is the harness for a
program asserting on stderr and an exit code.

---

## P2 — the campaign: Codon's benchmark suite

**9 of 13 run and match CPython**, measured just now by
`python3.12 tests/codon_compare.py`, which fetches, adapts, compiles, runs beside
CPython and reports. **The count is the deliverable**; the features are the
means.

```
binary_trees  fannkuch  float  primes  set_partition  spectral_norm  sum  word_count  taq   MATCH

chaos         format template has no '%s' placeholder          → P1 #8
go            '__name__' has no module-global storage          → P1 #9
mandelbrot    complex numbers                                  → P1 #10
nbody         a default evaluated from a global                → P1 #11
```

`taq` was the `statistics` blocker (P1, now landed); it also needed
`make_input` to write pipe-separated rows — taq.py splits on `|`, and the tab
rows it used to write made CPython itself crash on the data.

Two notes worth keeping, both learned the expensive way:

* **`random` is no longer a blocker.** It landed, and `chaos`/`go` moved on to
  the two gaps above. Re-run the harness before believing any list of blockers,
  including this one.
* **Compiling is not running.** A deferred refusal looks like success until the
  program calls the stubbed function and exits 1. Count only benchmarks that
  produce CPython's answer.

---

## P3 — infrastructure

| # | what |
|---|---|
| 12 | **Windows build.** `llvm-sys` fails under MSVC. Fix it or document the WSL requirement in the README, but stop leaving it ambiguous. |
| 13 | **Differential fuzzing.** Generate small random programs in the supported subset and diff against CPython. The three `fuzz_*` harnesses each cover one subsystem; nothing generates *programs*. |
| 14 | **Release an exception where its handler ends.** The table recycles now, so a module-level loop that raises is flat; a loop *inside a function* reaches no safepoint and still grows at 161 B/iter. Needs an analysis that can prove the instance dead at the end of the handler — not stored, not re-raised, not still named by `pyib_exc_current_value` — which is what `Reason::Raised` stands in for today. `MEMORY.md`, *The open leaks* #1. |
| 15 | **Own elements, not just containers.** `str.split()`'s strings are allocated by the runtime and named by no site, so a region frees the list and leaks its contents: 55 B/iter. Needs per-element ownership in `escape.rs`, because `parts[0]` may be returned out of a list the analysis still calls frame-local. `MEMORY.md`, *The open leaks* #2. |

Item 13 is the one that would have found P0 on its own, which is the argument
for it — and the same argument applies to the memory work: every one of the ten
leaks fixed in the round that added items 14 and 15 was found by writing a shape
the ratchet did not have, not by a test going red.

---

## What is deliberately not here

- **Performance.** No known wrong answer is a performance problem, and the one
  place a number is known to be available is 72 ms on one benchmark (the six
  remaining `pyib_deep_equal` calls from the native-integer work). The real
  performance argument is numpy fusion — `a * b + c` in one loop where numpy
  allocates two temporaries — and it is in `NUMPY.md`, not here, because it is
  worth nothing until the correctness list is empty.
- **`csv` gaps.** `src/compiler/csv_builtins.rs` keeps its own list at the top
  of the file. Each entry needs a catchable exception, a dialect object, or a
  lazy iterator, so none is a `csv` task — revisit each when its blocker lands.
- **tkinter breadth.** `TKINTER_TODO.md`, and it is current.
- **numpy beyond v0.** `NUMPY.md`, staged.
- **`enum`.** `ENUM.md`. Its Stage 0 — class-level variables — is a general
  language gap that would also land value on its own; it is not in P1 above
  only because nothing else currently needs it.

## Two things that are true right now and worth not losing

**Four unbounded leaks are known, and all four are in `MEMORY.md`'s *The open
leaks* with their measurements.** An exception raised in a loop *inside a
function* is never reclaimed (161 B/iter; the same loop at module level is flat
now that the exception table recycles); a container of elements the *runtime*
allocated leaks the elements (`str.split()`, 55 B/iter); a call result in a loop
inside a function is tracked by nothing (112 B/iter — P0 #18); and widgets leak
~1.8 KB each even with `.destroy()` called (P0 #19). Everything else measures
flat: sixteen shapes in `tests/memory_growth.py`, six of them added when eleven
leaks were found by probing shapes the ratchet did not have.

The generalisable finding from the first round of that work: **the collector's
threshold counts allocations the runtime made**, so anything allocated by
*emitted* code must bump `pyib_gc_allocated` or the sweep that reclaims it
changes nothing — a correct collector with nothing to trigger it measures
exactly like no collector. From the second round: **an allocation an instruction
makes but its `dst` does not name has no site**, so no region will ever free it,
and the instruction has to release it itself.

**Every P0 this project has had was found by probing, not by a failing test** —
because a test that would have failed was a test nobody had written. P0 #1 above
is the current instance. When a change adds syntax, the refusals that syntax
makes newly reachable are part of the change, and the way to find them is to
compile the list rather than reason about it.
