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

## P0 — wrong answers

Three items. Numbering is global across this file, so the two added below carry
the next free numbers rather than shuffling P1's. Both were found by probing
memory shapes rather than by a failing test, which is the pattern recorded at the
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

---

## P1 — refusals on ordinary Python

Each is loud, so none is urgent by the rule above. Ordered by how ordinary the
code is.

| # | what | today's message |
|---|---|---|
| 2 | `sorted("cba")` | `sorted() of a Str` |
| 3 | `next(it)` | `'next' has no module-global storage` |
| 4 | `**kwargs` on a user `def` | `'f' has no parameter named 'a'` |
| 5 | `xs[1:3] = [9, 9]` | `'STORE_SLICE' is not lowered to IR yet` |
| 6 | `"%s" % v` with no placeholder in the template | `format template has no '%s' placeholder` |
| 7 | `__name__` | `'__name__' has no module-global storage` |
| 8 | `complex()`, `0j`, `abs(z)` | `'complex' has no module-global storage` |
| 9 | a default evaluated from a global | `function 'f' is missing a value for parameter` |
| 10 | `generator.throw()` / `.send()` / `.close()` | refused in `lower.rs` |
| 11 | `import statistics` | `cannot import 'statistics'` |

**2 and 3 are the cheapest and the most ordinary.** `sorted("cba")` falls out of
P0's fix — the same conversion path — so land them together. `next(it)` is a
builtin row against generator machinery that already works.

**4 (`**kwargs`) is the one with reach beyond itself.** It is the single language
blocker for compiling real library code: `TKINTER.md` measured 205 uses across 11
files in the stdlib's `tkinter` alone. Everything else pyib refuses in that
library is already supported.

**6, 7, 8, 9 and 11 are each one Codon benchmark** — see P2.

**Verify:** one line in a `tests/*.py` per item, and for anything that stays
refused, a case in `tests/unguarded_errors.py`, which is the harness for a
program asserting on stderr and an exit code.

---

## P2 — the campaign: Codon's benchmark suite

**8 of 13 run and match CPython**, measured just now by
`python3.12 tests/codon_compare.py`, which fetches, adapts, compiles, runs beside
CPython and reports. **The count is the deliverable**; the features are the
means.

```
binary_trees  fannkuch  float  primes  set_partition  spectral_norm  sum  word_count   MATCH

chaos         format template has no '%s' placeholder          → P1 #6
go            '__name__' has no module-global storage          → P1 #7
mandelbrot    complex numbers                                  → P1 #8
nbody         a default evaluated from a global                → P1 #9
taq           the statistics module                            → P1 #11
```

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
| 14 | **Release an exception where its handler ends.** The table recycles now, so a module-level loop that raises is flat; a loop *inside a function* reaches no safepoint and still grows at 161 B/iter. Needs an analysis that can prove the instance dead at the end of the handler — not stored, not re-raised, not still named by `pyib_exc_current_value` — which is what `Reason::Raised` stands in for today. `MEMORY.md`, *Known limits*. |
| 15 | **Own elements, not just containers.** `str.split()`'s strings are allocated by the runtime and named by no site, so a region frees the list and leaks its contents: 55 B/iter. Needs per-element ownership in `escape.rs`, because `parts[0]` may be returned out of a list the analysis still calls frame-local. |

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

**Two unbounded leaks are known, and both are in `MEMORY.md`'s *Known limits*
with their measurements.** An exception raised in a loop *inside a function* is
never reclaimed (161 B/iter; the same loop at module level is flat now that the
exception table recycles), and a container of elements the *runtime* allocated
leaks the elements, which is `str.split()` at 55 B/iter. Everything else
measures flat: sixteen shapes in `tests/memory_growth.py`, six of them added
when eleven leaks were found by probing shapes the ratchet did not have.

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
