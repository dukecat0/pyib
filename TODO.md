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
python3.12 tests/memory_growth.py  # the allocation ratchet, twenty-two shapes
python3.12 tests/fuzz_programs.py  # generated programs, diffed against CPython
python3.12 tests/codon_compare.py  # the external corpus, currently 13 of 13
make compare-mem                   # CPython vs pyib vs Codon, peak RSS
```

The suite needs `numpy` importable by its CPython 3.12. The two `fuzz_numpy_*`
harnesses **skip with a note** when it is missing, so a machine without numpy
stays green while silently checking less — look for a count, not "skipped".

On Windows the build is WSL's; the README's *Build* section says why, and says
it once rather than leaving it to be rediscovered.

---

## P0 — wrong answers and unbounded growth

**Empty.** Six landed in the round that closed P2, and every one of them was an
*unsettled operand* reaching a path that assumed a settled one:

* `s * 2` where `s` is an instance attribute multiplied the string's **row id**
  by two and printed `6.0`. The runtime dispatch for `*` required *both*
  operands to be unknown; one is enough.
* `a & b` between sets behind attributes did the same with two row ids, because
  the set arm needed both tags at compile time.
* `self.items.update(xs)` on a set attribute was emitted as a **list**'s
  `update` and silently did nothing.
* `2 * v` on an instance whose class defines `__mul__` and not `__rmul__`
  multiplied the instance's row id. It traps now, naming the method.
* An attribute stored through a receiver that is not `self` — `other.tally = 0`
  inside another class's method — gave the slot to the wrong class, so the store
  landed in the slot-miss arm and the program exited **silently**.
* `a | b` between two sets produced the right members in an order CPython does
  not use, because the union grew its table incrementally where CPython resizes
  once up front. The same for `&`, `-` and `^`, each for its own reason.

Numbering stays global across this file, so a new item here takes the next free
number. The first four were found by `tests/fuzz_programs.py` and by probing
shapes; the fifth by Codon's `go` dying with no output at all; the sixth by the
fuzzer again. That is the pattern recorded at the bottom of this file, and it
has now happened often enough to be the method rather than an anecdote.

## P1 — refusals on ordinary Python

**Empty.** `generator.throw()`, `.send()` and `.close()` were the last entry and
they landed: `tests/generator_send.py` is the differential test.

`send()` is exact, including through `yield from` — the value reaches the
generator that is actually suspended, however many delegations deep. What a
resumed `yield` evaluates to is the one thing on a resume edge that does *not*
come from before the suspension, so `degen` re-materialises it at the top of the
resume block instead of spilling it.

`close()` and `throw()` end the generator rather than resuming it with an
exception in flight, which is exactly CPython's behaviour for a body with no
handler around its `yield`. A body that *has* one is refused, naming the
generator: pyib would skip a `finally` CPython runs, and that is a different
answer rather than a narrower one. The refusal is program-wide — one guarded
generator refuses `close()` on all of them — because the receiver is a runtime
id and one call site serves every generator the value could hold.

**Check before believing this section.** Bitwise was listed here as #8 long after
it worked. One `pyib` run per row is the whole cost of finding that out.

**Verify:** one line in a `tests/*.py` per item, and for anything that stays
refused, a case in `tests/unguarded_errors.py`, which is the harness for a
program asserting on stderr and an exit code.

---

## P2 — the campaign: Codon's benchmark suite

**13 of 13 run and match CPython**, measured by
`python3.12 tests/codon_compare.py`, which fetches, adapts, compiles, runs beside
CPython and reports. **The count was the deliverable**; the features were the
means, and this is what the last two needed.

`go` needed three things. Two classes define `add` with *different arities*, and
every class defining a name used to get an arm at every call site — so whichever
of the two the call did not suit failed the compile, over a branch the program
could never take. Only the classes whose implementation can bind the call keep
an arm now, and the dispatch's own miss arm catches the rest; it says which
member missed rather than exiting silently. `Board.useful` sets `temp_ledges` on
a `Square`, and slot layout attributed every store to the enclosing *method*'s
class rather than to the receiver's, so `Square` never got the slot. And
`random.randrange(2**63 - 1)` reported an *empty* range, because 2^63 as a
double is one past what an `int64` holds and the cast was undefined behaviour
that landed on `INT64_MIN`.

`chaos` needed `__call__` on an instance (`spl(t)`), the arithmetic dunders with
`__rmul__` reached through a class-body alias (`__rmul__ = __mul__`), and
`print(..., end="")`. It also needed the lowerer to stop reading a `PUSH_NULL`
as "this attribute load heads the call": `self.splines[i](t)` has the same
marker and the same clear method bit as `sep.join(parts)`, and what tells them
apart is which value the call ends up calling — a question only the `CALL` can
answer, so it is answered there now.

Two adaptations are recorded in the harness beside the sizes, in the shape the
others already had: `str(type(other))` in a `ValueError` message on a branch
`chaos` never takes (`type()` is not modelled, and without the substitution the
*whole* of `GVector.__add__` is stubbed), and `encoding="latin1"` on the image
writer (pyib's strings are UTF-8 and it has no transcoding writer, so accepting
the keyword and not honouring it would be a silently different file).

Three notes worth keeping, all learned the expensive way:

* **Blockers hide behind blockers.** Re-run the harness before believing any
  list of blockers, including this one.
* **Compiling is not running.** A deferred refusal looks like success until the
  program calls the stubbed function and exits 1.
* **An unsettled receiver is a guess, and a guess is a wrong answer.** This is
  what item 16 was, and it is now the P0 list above.

---

## P3 — infrastructure

Items 12, 13, 14, 15 and 16 are all done. What each left behind:

* **12, the Windows build.** Documented rather than fixed: `llvm-sys` does not
  configure against MSVC, and the MSVC target needs `link.exe` before even the
  proc-macro crates compile. README's *Build* section says so, gives the WSL
  recipe, and names the two things about that arrangement that cost time (the
  harnesses use WSL's `python3.12`, and `/mnt/c` is slow).
* **13, differential fuzzing.** `tests/fuzz_programs.py`. It carries a *typed
  environment* — every name it binds has a known type and every expression is
  requested at a type — which is what makes a generated program one CPython
  runs, and so what makes a disagreement a finding rather than a `TypeError`. It
  found four of the six P0s above on its first two seeds.
* **14 and 15**, the two memory leaks: `MEMORY.md`, *The handler's end* and
  *Deep ownership*.
* **16, an instance attribute's type.** `AttrTags` in `src/ir/tags.rs`: a join
  by attribute *name* over every `SetAttr` in the program, the shape the three
  interprocedural maps already had. A name is refused when anything but a store
  could produce it — a method, a property, a class constant, or a name a builtin
  type reads as an attribute — and refused when *any* store's value the pass
  could not settle, because the pass runs once and has no second round to come
  back and settle it. That last rule is not conservatism for its own sake: `go`
  has `self.bestchild = None` in `__init__` and an instance assigned elsewhere,
  and joining only the stores it could see answered `None` for an attribute that
  holds an instance.

  What is left of it is one shape, and it is loud rather than wrong: a method
  name a class *and* a builtin share, on an attribute two classes disagree
  about. The join gives up, `dispatchable_builtin` can only take the calls whose
  arity settles them, and `self.items.update(xs)` in such a program calls the
  class's `update`. `tests/attribute_types.py` says so where the shape would
  otherwise look tested.

| # | what |
|---|------|
| 17 | **The rest of the string breadth.** `title`, `capitalize` and `swapcase` have landed — they share one table and one walk, and adding the titlecase table turned up a wrong answer in `.lower()` that had been shipping (below). The eleven `is*` predicates have landed too, and turned up a second wrong answer on the way (below). `find`, `rfind`, `rindex`, `removeprefix`, `removesuffix` and `expandtabs` have now landed as well, and turned up a **third** (below) — `tests/string_affix_search.py` is the differential test. `casefold` has landed too: a fourth generated case table, since folding is not lowercasing (`ß` lowercases to itself and folds to `ss`), and `tests/fuzz_case.py` sweeps it over the same 9,316 subjects as the other five. `translate` and `str.maketrans` have landed as well — `tests/string_translate.py` is the differential test, and the second of those needed the first member of a builtin *type* pyib resolves at all (see below). What is left: `isidentifier`, which is deliberately last, being a grammar question over XID_Start and XID_Continue rather than a character class, so an approximation of it would be a wrong answer rather than a missing method. It is not a wrong answer today — it is a stub that reports and exits — so it is breadth, and `STDLIB.md` owns the procedure. |

**`str.maketrans` is the first member of a builtin type that resolves**, and the
mechanism is worth knowing about because the next one is now cheap. `LOAD_GLOBAL
str` leaves a pending *callee* rather than a value — which is what `str(x)`
wants — so `str.maketrans` had nothing to pop and refused with "builtin 'str' is
used as a value". `LOAD_ATTR` now resolves the member into a callee of its own,
which is the move `Callee::ModuleRef` already made for `os.path.join`. It is
written as the one pair it is rather than as a table with one row: `dict.fromkeys`,
`int.bit_length` and the rest are still refused, and still refused by name. A
bare `maketrans(...)` stays the NameError it is in CPython, because the builtin
has no entry in `from_name`.

**A wrong answer found on the way, and fixed.** `"A'\u03a3".lower()` answered
`a'\u03c3` where CPython answers `a'\u03c2`. Unicode's Case_Ignorable is a
union of two things — a set of general categories, and `Word_Break` in
{MidLetter, MidNumLet, Single_Quote} — and `runtime/gen_case_tables.py` had
only the categories, so an apostrophe between a letter and a sigma read as
breaking the run of cased characters that makes the sigma final. `unicodedata`
does not expose `Word_Break`, so the missing half is now asked of CPython with
two probe strings rather than transcribed from a list that could be a character
out of date. `tests/fuzz_case.py` grew a multi-character corpus for it, going
from 3,033 subjects to 9,316: nothing shorter than three characters can show
the bug, which is why a sweep of every single code point passed for as long as
it did.

**And a second one, from the same batch.** `repr()` escaped by *byte*, so it
escaped ASCII control characters and passed everything from 0x80 up through
raw. CPython escapes exactly the code points `str.isprintable()` is false for,
which is a question about characters: `repr("\u2028")` is `'\u2028'` in
CPython and was a literal line separator here, and the same for U+00A0,
U+200B, U+FEFF and the rest. The loop walks code points now and picks the
escape by width — `\xNN`, `\uNNNN`, `\UNNNNNNNN` — off the same printable
table the new `isprintable()` reads, so the two cannot drift. Checked against
CPython for every code point.

**And a third, from the batch that added `find` and `rfind`, and this one had
been shipping in `index`.** Every search returned a **byte** offset where the
rest of the string layer counts **characters**. `len(s)`, `s[i]` and every
slice are character-indexed, so the number `index` handed back was an index
into a different string than the one the caller then indexed with it:

```
"éab".index("a")     CPython 1     pyib 2
s[s.index("a")]      CPython 'a'   pyib 'b'
```

Not a refusal and not a crash — a plausible integer, wrong only on a subject
with a non-ASCII character before the hit, which is why an ASCII test suite
never saw it. `char_offset_of` in `runtime/strings.c` converts at the boundary
now, and `pyib_str_partition` — the one caller that wanted the byte offset, to
cut the pieces with — reaches `str_search` directly instead.

**It was found by the sweep, not by the cases.** The hand-written test for the
new methods passed 45 of 45 before this was noticed; a generated corpus of
7,956 calls over 221 subjects, with two- and three-byte characters in the
alphabet, disagreed on the first one. That is the third time this file records
the same lesson, and the shape that catches it is specific: compare the offset
against *what indexing with it yields*, not against another offset.

**What correctness costs here, measured.** `tests/bench_runtime.py`, `str find`:

```
                 byte offsets   characters
str find, hit        12.65 ns        15.2     1.20x slower
str find, miss       10.66           11.0     within noise
```

The miss is free because -1 short-circuits before the conversion; the hit pays
a cached character count, and an all-single-byte subject — every ASCII program
— skips the count itself and pays only the test. Both rows remain 7.7x and 11x
CPython's. An inlined version of the cache read was measured and was not faster,
so the simpler spelling is the one that ships.

---

## What is deliberately not here

- **Performance.** No known wrong answer is a performance problem. The operator
  work above added a tag test to arithmetic in programs that have classes or
  sets in them, and the benchmark table moved by less than the run-to-run noise;
  measure before assuming otherwise. The real performance argument is numpy
  fusion — `a * b + c` in one loop where numpy allocates two temporaries — and
  it is in `NUMPY.md`.
- **`csv` gaps.** `src/compiler/csv_builtins.rs` keeps its own list at the top
  of the file. Each entry needs a catchable exception, a dialect object, or a
  lazy iterator, so none is a `csv` task — revisit each when its blocker lands.
- **tkinter breadth.** `TKINTER_TODO.md`, and it is current.
- **numpy beyond v0.** `NUMPY.md`, staged.
- **`enum`.** `ENUM.md`. Its Stage 0 — class-level variables — is a general
  language gap that would also land value on its own.
- **A generator as `__call__`.** The call dispatches at runtime and merges its
  arms into an untagged value, so the loop that would drive the result cannot
  tell a generator from a sequence. `list(Counting()(4))` traps naming the
  problem. Nothing in the corpus needs it.

## Two things that are true right now and worth not losing

**No unbounded leak is known.** The three that were are fixed and written up in
`MEMORY.md`: a container of elements the *runtime* allocated (`str.split()`,
which was the largest at 193 MB on `tests/benchmark_dataset.py`) under *Deep
ownership*; an exception raised in a loop *inside a function* (152 B/iter) under
*The handler's end*; and a widget created and destroyed in a loop (605 B each,
against CPython's tkinter at 70 on the same machine) under *Tk's own commands*.
Everything measures flat: twenty-two shapes in `tests/memory_growth.py` on a
build without Tk, twenty-three with it.

The generalisable finding from the first round of that work: **the collector's
threshold counts allocations the runtime made**, so anything allocated by
*emitted* code must bump `pyib_gc_allocated` or the sweep that reclaims it
changes nothing — a correct collector with nothing to trigger it measures
exactly like no collector. From the second round: **an allocation an instruction
makes but its `dst` does not name has no site**, so no region will ever free it,
and the instruction has to release it itself. `emit_iterable_as_set` is the
newest instance: `s.update(xs)` builds a set from a list, and the arm that built
it is the arm that frees it.

**Every P0 this project has had was found by probing, not by a failing test** —
because a test that would have failed was a test nobody had written. That is now
mechanised rather than aspirational: `tests/fuzz_programs.py` writes the
programs nobody would, and four of the six P0s above are its findings. When a
change adds syntax, the refusals that syntax makes newly reachable are part of
the change, and the way to find them is to compile the list rather than reason
about it.
