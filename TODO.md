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
python3.12 tests/memory_growth.py  # the allocation ratchet, eighteen shapes
python3.12 tests/codon_compare.py  # the external corpus, currently 11 of 13
make compare-mem                   # CPython vs pyib vs Codon, peak RSS
```

The suite needs `numpy` importable by its CPython 3.12. The two `fuzz_numpy_*`
harnesses **skip with a note** when it is missing, so a machine without numpy
stays green while silently checking less — look for a count, not "skipped".

---

## P0 — wrong answers and unbounded growth

One item, a leak that no ratchet covers. Numbering is global across this file,
so the added items carry the next free numbers rather than shuffling P1's. The
leak was found by probing memory shapes rather than by a failing test, which is
the pattern recorded at the bottom of this file.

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
| 7 | `generator.throw()` / `.send()` / `.close()` | refused in `lower.rs` |
| 8 | `123 ^ 456` — bitwise xor (and `~` on a plain int is fine; this is `^`/`|`/`&` *between ints*, which `go` needs) | `binary operator '^' is not supported` |

The five refusals that were here — slice assignment, `%`-formatting beyond a
literal `%s`, `__name__`, complex numbers, and a default evaluated from a
global — landed, and each one's differential test lives in `tests/` next to
the others (`list_slice.py`, `percent_format.py`, `complex_numbers.py`). What
they were blocking moved with them, which is how `nbody` and `mandelbrot`
started matching; see P2.

**Verify:** one line in a `tests/*.py` per item, and for anything that stays
refused, a case in `tests/unguarded_errors.py`, which is the harness for a
program asserting on stderr and an exit code.

---

## P2 — the campaign: Codon's benchmark suite

**11 of 13 run and match CPython**, measured just now by
`python3.12 tests/codon_compare.py`, which fetches, adapts, compiles, runs beside
CPython and reports. **The count is the deliverable**; the features are the
means.

```
binary_trees  fannkuch  float  mandelbrot  nbody  primes  set_partition  spectral_norm  sum  taq  word_count   MATCH

chaos         traps at runtime: `pyib: value is not callable` — `spl(t)` calls a
              Spline *instance*, which needs `__call__` dispatch on
              `TAG_OBJECT`; `derivative - basepoint` then needs the arithmetic
              dunders (`__add__`/`__sub__`/`__mul__` with `__rmul__` aliased to
              `__mul__`), which the class machinery does not model yet either.
              The compile-time blockers (%-formatting, P1's old #8) are gone.
go            'binary operator ^ is not supported'               → P1 #7
```

`nbody` needed runtime defaults — `def advance(dt, n, bodies=SYSTEM,
pairs=PAIRS)` evaluates the globals once, at the `def`, and every defaulted
call reads that tuple: `Inst::MakeFunction` carries the tuple now, codegen
stores it in the function-defaults table (a collector root, `collect.c`), and
`bind_call_arguments` reads it back. Constant defaults still bind at compile
time. `mandelbrot` needed `complex`: a table of two-number rows shaped like
the range table, recycling under the same sweep, with arithmetic, `abs()`,
`**` on an integer exponent, `.real`/`.imag`, and CPython's rendering
(`0j`, `(3+4j)`).

`taq` was the `statistics` blocker (P1, now landed); it also needed
`make_input` to write pipe-separated rows — taq.py splits on `|`, and the tab
rows it used to write made CPython itself crash on the data.

Two notes worth keeping, both learned the expensive way:

* **Blockers hide behind blockers.** `random` landed and `%`-formatting
  landed, and `chaos` moved from a compile refusal to a *runtime* trap — the
  first gap its class code reaches. Re-run the harness before believing any
  list of blockers, including this one.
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

**Three unbounded leaks are known, and all three are in `MEMORY.md`'s *The open
leaks* with their measurements.** An exception raised in a loop *inside a
function* is never reclaimed (161 B/iter; the same loop at module level is flat
now that the exception table recycles); a container of elements the *runtime*
allocated leaks the elements (`str.split()`, 55 B/iter -- and now the largest
of the three in absolute terms: 193 MB on `tests/benchmark_dataset.py`); and
widgets leak ~1.8 KB each even with `.destroy()` called (P0 #19). Everything else measures
flat: eighteen shapes in `tests/memory_growth.py`, eight of them added when
leaks were found by probing shapes the ratchet did not have.

The generalisable finding from the first round of that work: **the collector's
threshold counts allocations the runtime made**, so anything allocated by
*emitted* code must bump `pyib_gc_allocated` or the sweep that reclaims it
changes nothing — a correct collector with nothing to trigger it measures
exactly like no collector. From the second round: **an allocation an instruction
makes but its `dst` does not name has no site**, so no region will ever free it,
and the instruction has to release it itself.

**Every P0 this project has had was found by probing, not by a failing test** —
because a test that would have failed was a test nobody had written. The
current P0 above is the instance. When a change adds syntax, the refusals
that syntax makes newly reachable are part of the change, and the way to find
them is to compile the list rather than reason about it.
