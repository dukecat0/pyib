# Reclaiming memory

The full design behind DESIGN.md's *Memory: regions, not a collector*, which
states the problem and the measurements and sketches the answer in six lines.
This is the answer.

This started from "nothing is reclaimed": every list, dict, object, generator
frame and runtime string leaked, so memory tracked *total* allocations — ~104
bytes per runtime string, ~149 per list, linear and unbounded. A compiled binary
starts around 2MB against CPython's 10MB, so pyib was ahead until roughly 80,000
string allocations and behind forever after.

All three layers are built now, on the IR path. What a loop that allocates and
drops one value per iteration costs went from 124 bytes an iteration to under
one for every shape the harness measures except instances, which keep 1.5 — and
those 1.5 are what is left after the object table stopped being the one table
whose ids only went up. Every table pyib has recycles its rows; see the open
questions. The emitter path still reclaims nothing, and that is the last thing
holding this to one backend.

The goal is one sentence:

> peak memory = peak live data + garbage produced in the current region chain

rather than "grows forever". Note what that does *not* promise. A program that
genuinely retains data still grows, because that is live data and reclaiming it
would be wrong. The design's job is to make the growth match the program's own
retention, and to say so at compile time where it does not.

## Why not the two obvious answers

**Refcounts** cost a store on every assignment — the thing this compiler exists
to avoid — and leak cycles, which `a.append(a)` and `node.parent = self` produce
without trying.

**An off-the-shelf tracing GC** wants a root map. Locals are allocas and the
operand stack is an alloca, so after mem2reg the live references sit in machine
registers with nothing describing them. Getting them back means a shadow stack
or `gc.statepoint`, which spills every live value at every safepoint and
destroys the scalar codegen that is the whole point.

Both objections are about *pointers*. pyib does not have pointers, and that is
the opening.

## What the representation buys

A pyib reference is an **id: an index into a global side table**. A list is an
entry in `pyib_list_value_ptrs` / `pyib_list_tag_ptrs` / `pyib_list_lengths`, a
string an entry in `pyib_string_ptrs` / `pyib_string_lengths`, an object a class
id plus the id of its attribute slots. Four consequences, and the design is mostly their
consequences:

1. **The heap is already enumerable.** Walking every object of a type is a loop
   over a table, not a heap parse. No object headers, no allocation bitmap, no
   block metadata to maintain.
2. **The object graph is already typed.** Every container carries a parallel
   *tag* column beside its values, so tracing an edge is reading a tag and
   switching on it. The tracer needs no per-type metadata because the runtime
   already stores it — `pyib_deep_equal` and `pyib_print_value` walk exactly the
   same edges today.
3. **Ids are handles, so the collector may move anything.** A root holding an id
   does not care where the element buffer lives. Compaction, and reallocating a
   dict's nine parallel columns, need no pinning and no read barrier — only the
   table entry must stay at its index.
4. **An id is not an address**, so nothing can be freed on the basis of one
   without the table agreeing. That is also the hazard: see *Generations*.

## The design, in three layers

Each layer is separately shippable and separately measurable, and each one
reduces the work the next has to do.

### Layer 0 — regions, at zero runtime cost

Bracket every function frame and every loop body with `RegionEnter` /
`RegionExit`. An escape analysis over the SSA IR marks a value as escaping if it
is returned, stored into a container or global that escapes, captured by a
generator frame, or passed to a runtime function declared to retain it. At
`RegionExit`, allocations that did not escape are reclaimed by rolling the
region's bump pointer and its per-type id counters back to their values at
`RegionEnter`. Escaping values are *promoted*: their ids are appended to the
enclosing region's promotion buffer, which is what stops the rollback from
taking them.

This is where most garbage dies, and it costs nothing per store — no barrier, no
refcount, no header. `for` loops that build a string or a tuple per iteration and
drop it, which is the shape the measurements above are made of, are reclaimed
entirely by rollback.

The analysis belongs on `src/ir/`, not on the emitter: it needs def-use, an
explicit CFG and block parameters, which is exactly what the IR has and what the
emitter's linear shadow stacks cannot give (the same asymmetry that made the
compile-time stack check impossible — see DESIGN.md, *Trapping a stack
overflow*).

**Where it does not suffice.** A value that escapes a loop into the enclosing
region but dies before the program does is not reclaimed by rollback: the region
that would roll it back is the program itself. `results.append(x)` in a loop,
where `results` is rebound each outer iteration, is exactly this. That case is
Layer 2's.

### Layer 1 — reusable ids, with generations

Rollback and sweeping both hand ids back, and id reuse breaks the safety check
the runtime already relies on. `pyib_id_index` bounds-checks an id against the
table's watermark, which is sound *only* because ids never repeat: an id below
the watermark always names the object it named when it was handed out. Reuse
makes a stale id valid again, pointing at a different object — the check would
pass and read the wrong thing, which is precisely the class of bug it exists to
catch.

The id is a `double` holding an exact integer: **32 bits of index under 21 of
generation**, both under 2^53 so no NaN box is involved and numbers are
untouched.

```
 63                                   32 31           21 20               0
+--------------------------------------+---------------+-----------------+
|                 0                    |  generation   |  index (32 bits) |
+--------------------------------------+---------------+-----------------+
```

The three columns that store an id whole -- the exception table's `messages`
and `args`, and the object table's `attrs` -- were widened from `int32_t` to
`double` for exactly this (53cfd2d and the object-table widening), so an id no
longer has to stay inside 32 bits. An earlier draft drew the budget against
that constraint instead -- 24 bits of index under 7 of generation, bit 31 left
clear -- and it was abandoned: the columns were going to be widened anyway, so
there was no reason to cap every table at 16,777,216 rows and accept a
generation wrap after 127 reuses. 32+21 costs nothing in payload terms and
removes both ceilings at once.

Each table row carries a generation counter beside it, bumped on every free. The
checked accessor becomes index-in-range *and* generation-matches: two compares
where there was one, and the result is strictly stronger than the old one -- it
catches a stale id, which the watermark check never could.

Twenty-one bits wraps after 2^21 reuses of one row, so a use-after-free goes
from "always caught" to "caught with probability 1 - 2^-21", and 32 bits of
index caps a table at 2^32 rows -- beyond any program this compiler is aimed at.

Free ids go on a per-type free list threaded through the id table itself — the
`lengths` column of a dead entry holds the next free index, so the free list
costs no memory. The attribute-slot table is the exception: a live row may hold
a count of zero, since a class with no attributes still gets one, so its link is
stored as a *negative* count instead.

### Layer 2 — a precise collector for what escaped

For the residual: a stop-the-world mark-sweep over the tables, triggered by
allocation volume (bytes allocated since the last collection exceeding a
multiple of live bytes at the end of it — the standard proportional policy, so
collection is amortised against allocation rather than against time).

**Roots, and the invariant that makes them enumerable without a shadow stack.**
This is the whole correctness argument, so it is worth stating exactly — and
the version this document carried for a long time was **wrong**, in a way worth
leaving on the page:

> ~~Every id reachable in the global region is reachable from a root the runtime
> can enumerate: the module-globals table, the promotion buffers of the active
> regions, the generator frames, and the in-flight exception state.~~
>
> ~~It holds because promotion is the *only* way an id reaches the global
> region, and promotion writes it into a buffer.~~

Promotion is what Layer 0 was designed to do and not what it was built to do.
The regions that landed do not promote: an allocation the analysis cannot prove
frame-local is simply not tracked, so it is in no buffer at all. `xs = build()`
leaves a list in a register that nothing can enumerate — see stage 5 for the
three-line counterexample and what it cost to notice.

What replaces it is a restriction rather than a mechanism:

> The collector runs only at a **safepoint**, and a safepoint is only placed at
> the header of a loop in a *module body* — where no user function frame is on
> the stack, so there are no function-local ids to enumerate. There, the live
> set is the module's globals plus the loop header's own block parameters, and
> both are things the compiler can name.

So the collector still never needs to see a machine register, and statepoints
are still avoided — but by *where it runs*, not by what regions record. The
price is that a loop inside a function does not collect, which is the shape
regions already reclaim.

The root set is therefore:

| root | how it is enumerated |
|---|---|
| module globals | a table of `(value, tag)` pointers the compiler emits; it already knows every one, `collect_module_globals` builds the list |
| the safepoint's live values | the loop header's block parameters, pushed one call each by the emitted code. The iterator is one of them, and its payload is the container being walked |
| region logs | read through `pyib_region_tracked_at`. Empty at a module-body safepoint, and read anyway |
| generator frames | not a root: reached *through the generator id*, whose case in `mark_value` marks the row and traces its locals. The tables are handed over by `pyib_gc_register_generators` because they are the generated module's, and a row nothing marks is swept |
| exception state | `pyib_exc_value`, `pyib_exc_current_value`, and the message, args and cause columns, registered from `main` |
| `os.environ` | the dict's index, registered by pointer (`pyib_gc_register_environ`) and marked `PYIB_TAG_DICT`. A generation-0 id: the dict lives for the whole program |
| instances | the object table's `attrs` column, read directly — it is `containers.c`'s own table now, so there is nothing to register. Swept like the other four: a row whose class is negative is free and skipped |
| interned constants | ids `0..count`, permanently live: the table *borrows* static pointers for these and must never free them |

Marking walks tags: a `TAG_LIST` id marks the entry and recurses over its value
column using its tag column; a `TAG_OBJECT` marks the object row and its
attribute slots; a
`TAG_EXCEPTION` marks its message string, args tuple and `__cause__`. Sweeping
is a linear pass per table that frees the buffers of unmarked entries and pushes
their indices onto the free list, bumping each generation. Mark bits live in a
side bitmap allocated per collection, not in the objects — the tables are dense
arrays of small entries and a bitmap over indices is one bit per object.

**No write barrier**, because the collector is neither incremental nor
generational. If it later becomes generational, the design has a free
remembered set: regions *are* the nursery, promotion is the only old-to-young
edge, and the promotion buffers already record every one.

## What each layer costs

| | per-store cost | per-allocation cost | pause | reclaims |
|---|---|---|---|---|
| Layer 0 regions | none | one log append per tracked site | none | non-escaping allocations |
| Layer 1 generations | none | one counter bump | none | (enables reuse) |
| Layer 2 collector | none | one counter add for the trigger | proportional to live data | everything unreachable from a module-body loop |

The only cost on the hot path is Layer 1's second compare inside
`pyib_id_index`, which inlines into every table access. That was predicted to be
"a compare of two registers with no extra load", on the assumption the
generation would ride in the boxed value; without the box it is a separate
column, so it is a load as well. Measured, it is not what shows: removing the
compare from a string-allocating loop recovered nothing. What *did* show was an
inlining cliff — see stage 4 — which is the reminder that on this runtime the
thing to measure is whether a hot function is still being inlined, not how many
instructions it grew by.

**What all three layers cost, end to end**, against the tree before any of stage
3's remainder, stage 4 or stage 5:

| | before | after |
|---|---|---|
| `fib` | 306.1 ms | 302.8 ms |
| `benchmark_n_queens` | 20.1 ms | 19.7 ms |
| `benchmark_sort` | 8.6 ms | 8.7 ms |
| `benchmark_objects` | 11.8 ms | 12.1 ms |
| `benchmark_alloc` | 12.7 ms | **11.9 ms** |
| `benchmark_dict` | 13.8 ms | 15.0 ms |
| `benchmark_strings` | 13.6 ms | 15.0 ms |
| 3M f-strings in a loop | 120.0 ms | 130.1 ms |

Compute-bound work is unmoved, `benchmark_alloc` is faster — a table that stops
growing is a table that stays in cache — and allocation-and-string-heavy loops
pay 8-10%. That is the price of turning unbounded growth into flat, and it is a
much better trade than the NaN box's 46-86% for no memory at all.

## Staging

Each stage leaves a working compiler and is checked by the existing differential
suite, which now runs both backends in one invocation — a reclamation bug that
frees something live shows up as a wrong answer or a trap on 89 programs
immediately. The suite is the safety net that makes this tractable.

1. ~~**Measure, then instrument.**~~ **Done** — `tests/memory_growth.py`, run
   per backend by `run_compare.py`. It compiles a loop that allocates and drops
   one value per iteration at 100k, 200k and 400k iterations, and reports the
   *slope*: bytes of peak RSS per iteration. A slope rather than a peak because
   the slope is what "grows forever" means, and because it cancels the base RSS
   -- the libc, the loader, the binary itself -- leaving a number driven by an
   exact allocation count. Peak RSS per child comes from `os.wait4`, not
   `getrusage(RUSAGE_CHILDREN)`, which is a high-water mark across every child
   reaped so far and would make each measurement the maximum of itself and every
   larger run before it.

   | shape | B/iteration | ceiling |
   |---|---|---|
   | `control` (allocates nothing) | 0.9 | 2 |
   | `s = str(i)` | 49.2 | 65 |
   | `xs = [i, i + 1, i + 2]` | 152.1 | 190 |
   | `d = {"k": i}` | 444.0 | 550 |

   The list agrees with DESIGN.md's 149. The string is lower than its 104
   because `str(i)` builds a 1-6 byte buffer where that measurement built a
   longer one; the dict is the most expensive by far because it allocates nine
   parallel columns, sized for eight entries and sixteen hash slots, to hold one
   key.

   The ceilings are today's numbers plus ~25%, so this is a **ratchet**: it
   fails if a change makes the leak worse, and the ceilings come down as the
   layers below land. `control` is the harness's own teeth -- a loop allocating
   nothing must measure flat, and if it does not then the measurement is broken
   rather than the compiler. Sensitivity was checked directly: two strings per
   iteration measures 132 B/iter against 49, and two lists 315 against 152.

   Repeat runs agree to within 1%, and the whole harness takes six seconds.
2. ~~**Escape analysis, reporting only.**~~ **Done** — `src/ir/escape.rs`, in
   the `PYIB_EMIT_IR` report. Per allocation it answers two questions, and the
   difference between them turned out to matter more than expected: does the
   value outlive its *function*, and does it outlive the *loop body* it was
   allocated in. The second is the one a user's memory sees.

   ```
   ; __main__:<module> allocates 2 (2 escape the frame, 1 grow with a loop)
   ;   %0 list in bb0: stored in global 'rows'
   ;   %15 list in bb2: passed to append()  [grows]
   ```

   Escape is a fixpoint rather than a scan, because it is transitive through
   containers: an element is only as reachable as the list holding it, and the
   report names the chain (`stored into %12, which escapes`) since the chain is
   what a user would have to break.

   **The finding: at module level, every binding is a global.** The same loop
   allocating the same list reports `1 grow with a loop` at module scope and
   `0 escape, 0 grow` inside a function — because `xs = [...]` in a module body
   is a `StoreGlobal` into a slot that outlives the loop, and no region rollback
   can take it back. So **Layer 0 does not help module-level code at all**; that
   is Layer 2's. This has a direct consequence for stage 1's harness, which
   measured only module-level loops and would therefore have reported regions as
   having achieved nothing. It now carries a `list_in_fn` shape, identical
   allocation inside a function: both leak 152 B/iter today, and when regions
   land that one should go to zero while the module-level one does not move.

   Two other things worth recording:

   - **A generator captures everything handed to it**, since its frame outlives
     the call by construction, and the report is duly loud about it
     (`captured by generator each()`). That was the check written down in
     advance, and it passes.
   - **`retains` on `Sig` was not needed after all.** The IR's builtins are
     `print`/`len`/`str`/… and its stdlib calls return fresh values; none of
     them retains an argument. Retention *within* a unit is explicit in the
     IR's own store instructions, so the column only becomes necessary when the
     analysis crosses into the runtime's data structures. The prerequisite this
     document recorded was wrong about when it was needed, not about needing it.

   Still conservative, deliberately: an argument to a user call escapes, because
   whether it does is the callee's business and the analysis is not yet
   interprocedural. The report counts those separately so the price of that
   imprecision is visible rather than assumed.
3. **Regions.** *Done, on the IR path: frames and loops, for lists, tuples,
   strings and instances.*

   **The first memory pyib has ever given back**, on every function-scoped shape
   measured:

   | shape | emitter | IR (regions) |
   |---|---|---|
   | `list_in_call` — helper allocates, returns a length | 152.1 B/iter | **0.0** |
   | `list_in_fn` — loop allocates inside one long call | 152.1 B/iter | **0.0** |
   | `string_in_call` — an f-string per iteration | 129.9 B/iter | **6.6** |
   | `dict_in_call` — a two-key dict per iteration | 596.0 B/iter | **212.1** |
   | `object_in_call` — an instance per iteration | 124.0 B/iter | **69.1** |

   Strings stop at 6.6 rather than 0 because the table's three columns still
   grow: 16 bytes per id, this cut freeing buffers without reusing ids. The lists
   reach zero because pairing the malloc with a free lets LLVM delete the
   allocation outright, which it cannot do for a buffer built by rendering a
   number into it. Both numbers are what stage 4's id reuse is for.

   Strings needed one thing lists did not: a **watermark** recording where the
   borrowed constant ids stop. Ids below it point at static globals in the
   generated module, which the table does not own — and the emitter folds constant
   concatenations to an interned id, so a site the analysis calls a fresh
   allocation really can hand back a borrowed one. Nothing before reclamation had
   any reason to know the difference.

   `runtime/regions.c` is the whole runtime side: a log of tracked ids, a mark
   from `pyib_region_enter`, and `pyib_region_exit` freeing everything logged
   since. It decides nothing — the compiler tracks only the allocation sites the
   escape analysis proved frame-local, so the runtime frees exactly what it was
   handed. The mark travels in the generated code rather than on a stack in C,
   so a frame left by an exception leaks its region instead of unbalancing
   everyone else's.

   Three exclusions, each deliberate. A **module body**'s frame is the program.
   A **generator**'s frame outlives each step, so a value the analysis calls
   frame-local is still reachable after the next resume and freeing it at the
   step's return would be a use-after-free. And a function with **no
   temporaries** opens no region at all, which keeps the call out of every
   function that merely does arithmetic.

   **A loop region frees on the way *in*, not on the way out.** The enter and
   the free both sit at the top of the loop header — the one place that runs
   exactly once per iteration and dominates the whole body — so the free covers
   what the previous iteration allocated. Doing it on the way out would mean
   splitting every edge that leaves the loop, since a `break` and the exhausted
   edge each need their own exit. The cost is that the last iteration's
   temporaries outlive the loop and are freed with the frame instead. The mark
   lives in an alloca seeded with `-1`, which `pyib_region_exit` ignores, so the
   first arrival needs no branch to skip the free.

   One log serves both region kinds, which is what keeps the runtime from
   knowing they exist. That only works if everything appended during an
   iteration is safe for that iteration's exit to free, so an allocation that
   outlives its loop but not its frame is **not tracked at all** — it leaks
   exactly as it does today rather than being freed early. Two sites in the whole
   test corpus, against threading a second log through every entry point.

   **The suite caught a real miscompile here**, which is worth recording because
   it is the failure mode the whole design is exposed to. `across_a_loop` in
   `tests/branch_tag_merge.py` reads a local at the top of the loop and writes it
   further down, so the value one iteration stores is what the *next* one reads:

   ```python
   v = "zero"
   for i in range(n):
       out.append(len(v))     # reads the previous iteration's value
       if i == 0:
           v = [1, 2, 3]      # allocated here, read next time round
   ```

   Both the store and the load are inside the body, so nothing checking the
   body's *boundary* sees the value cross the back edge, and the list was freed
   while a local still named it: `[4, 0, 4]` where CPython prints `[4, 3, 4]`.
   The fix is a proper backward liveness pass over locals (`live_in_locals`); a
   value stored to a local that is **live at the loop header** outlives the
   iteration. It printed a wrong answer instead of crashing because
   `pyib_release` zeroes the table row rather than leaving it dangling — a
   deliberate choice, and the reason this surfaced on 89 programs in one run
   instead of as a heap corruption somewhere else entirely.

   Freed rows are not reused, so the id table still grows; the buffers were
   always the bulk (96 bytes of value and tag arrays against a 20-byte row).
   Keeping `pyib_next_*_id` monotonic is what leaves `pyib_id_index`'s bounds
   check sound without the generation counter, which is stage 4.

   *What it took to get here, kept because it is the reason the stage looked
   small and was not:*

   The compile-time note landed, naming the unit and bytecode offset rather than
   a source line, since pyib has no source spans:
   ```
   note: list allocated in __main__:<module> (offset 26) escapes the enclosing loop
         memory will grow with the iteration count
   ```

   **Wiring reclamation to stage 2's analysis as it stood would have freed live
   data.** Probed against three ordinary programs, it reported *no escape* for
   all of:

   | shape | why it escapes | why it was missed |
   |---|---|---|
   | `xs = [1, 2]; return xs` | returned | the store and the load are separate SSA values, joined only by a local slot |
   | `def g(o): o.items = [...]` | the caller owns `o` | a parameter is not this frame's to store into |
   | `self.items = []` in `__init__` | same | and it is in essentially every class |

   All three are now closed and carry regression tests: locals are joined
   store-to-load, parameters and the `*args` tuple are seeded as caller-owned,
   and everything read out of something older than the frame — a global, an
   attribute, an element, the exception in flight, a call result — is treated as
   owned elsewhere. A call *result* also stopped counting as an allocation site:
   this frame did not build it, `min(xs)` hands back an element of `xs`, and
   counting them inflated both sides of the report.

   Corrected numbers for `platformdirs`, which move the stage-2 figures but not
   the conclusion:

   | | before hardening | after |
   |---|---|---|
   | allocation sites | 47 | 14 |
   | function-scoped | 95.7% | 85.7% |
   | reclaimable by rollback alone | 53.2% | 50.0% |

   A dict keeps the largest residue of any shape — 212 of its 596 bytes — and
   that is the whole case for stage 4: its six *buffers* are freed and its nine
   *table columns* are not, because ids are not reused. Where a list has two
   columns and a string three, a dict has nine, so the row is a far bigger share
   of what it cost.

   Each table now releases its own row (`pyib_list_release`, `pyib_dict_release`,
   `pyib_str_release`), because the column layout is that file's business and
   the dict's hash index is not even declared in the header. `regions.c` decides
   *when* a value dies; each table decides what that costs.

   **Instances, and the reason they were the last thing here.** This document
   said objects needed the extern-plus-definition plumbing the exception columns
   use, because their class and attribute columns are defined by the generated
    module. That stopped being true when attribute storage moved into the
    runtime's own slots table: an instance is a *row* the module owns — its class
    (an `int32_t`) and the id of its storage (a `double`) — and *storage* the
    runtime owns.
   Only the second is worth freeing, and freeing it is `pyib_slots_release`,
   which already existed. So the region tracks an instance by the id of its
   slots (`pyib_region_track_slots`) and `regions.c` still names no table it does
   not own. Same trade as a list: the buffers come back, the table row does not.

   **What it cost was not the freeing, it was knowing when.** For a list the
   question "did this leave the frame" is answered inside the frame. For an
   instance it is not, because the ordinary thing to do with one is call a
   method on it, and a method the program wrote can put `self` anywhere:

   ```python
   def register(self):
       registry.append(self)     # nothing at the call site says this happened
   ```

   Before this, a `CallMethod` did not make its receiver escape at all — sound
   only because no receiver was ever reclaimable. With instances tracked it is a
   wrong answer waiting, so the analysis now asks two things before letting a
   receiver stay: the lattice has to say it might be an instance at all (a list's
   `pop` and a string's `upper` run in the runtime, which has nowhere to put a
   receiver), and a whole-program summary has to say the method provably does not
   keep it.

   That summary is the **first interprocedural thing the escape analysis knows**,
   and it is deliberately cheap: one walk per method, asking whether any value
   loaded from its first parameter escapes, with the caller-owned seeding
   suppressed for that one parameter. It is keyed by bare method name, because
   `CallMethod` dispatches on one — so two classes with a `close()` are one entry
   and either of them keeping `self` disqualifies both. A method whose unit did
   not lower is disqualifying too: there is no body to summarise. No fixpoint: a
   method that calls another method on `self` comes out retaining, which is the
   safe direction and rare enough not to be worth a call graph.

   Without it, `p.total()` would have been enough to make every instance escape
   and the stage would have bought nothing on any program that uses classes the
   way people use classes. With it, `tests/object_regions.py` reclaims the five
   instances that die with their frame and keeps the four that do not.
4. **Generations.** *Done, for the four tables the runtime owns: strings,
   lists, dicts and attribute slots.*

   Every residue stage 3 left is gone. Same shapes, same harness -- though the
   harness itself turned out to have a floor under it, so read these as the
   relative movement they are and stage 5's table for the absolute figures:

   | shape | leaking | + regions | + reuse |
   |---|---|---|---|
   | `list_in_call` | 152.1 B/iter | 0.0 | **0.0** |
   | `string_in_call` | 129.9 B/iter | 24 | **0.0** |
   | `dict_in_call` | 596.0 B/iter | 180.1 | **0.0** |
   | `object_in_call` | 124.5 B/iter | 66.2 | **22.3** |

   **This was recorded as blocked, and the thing blocking it was a
   misdiagnosis.** The bit budget above was drawn against the NaN box's 46-bit
   payload — 32 of index, 14 of generation — and when the box was reverted the
   note here concluded that a generation had nowhere to live, because packing
   one into a `double` meant masking at *49 conversion sites across 10 emitter
   files*. Both halves of that turned out to be wrong.

   **The budget did not need 46 bits, and it did not need to stay inside an
   `int32_t` either.** An id is a `double`, and 32 bits of index under 21 of
   generation both fit under 2^53 exactly — so the layout is **32 bits of index
   under 21 of generation**, and no NaN box is involved. The three columns that
   store an id whole (the exception table's `messages` and `args`, and the
   object table's `attrs`) were widened from `int32_t` to `double` for exactly
   this. An earlier note proposed keeping the id inside `int32_t` — 24 bits of
   index under 7 of generation, bit 31 clear — to leave those columns untouched;
   it was abandoned because the columns were going to be widened anyway, and
   24+7 would have capped every table at 16,777,216 rows and wrapped a
   generation after 127 reuses for no gain. 32+21 costs nothing and removes both
   ceilings.

   **And the 49 sites were the wrong end to mask at.** They were the places a
   *payload* became an `i32`, and about a third were not ids at all — a list
   index, a class code, an iterator position — so masking there would have meant
   classifying every one and would still have missed the case that matters: an
   id read back out of the exception table's `messages` column arrives as a
   widened value already. The mask belongs in one place, the runtime's checked
   accessor `pyib_id_index_checked`, where an id becomes a row whatever route it
   took — and that is where it lives now.

   **The generation of a fresh row is 1, never 0.** That is a debugging device
   and it earned its keep: every runtime id therefore has a bit set above the
   index, so an accessor that forgot to unpack indexes far off the end on the
   *first* allocation rather than on the first reuse of some particular row — a
   failure on every program instead of a rare wrong answer. Compile-time string
   constants are the one exception, because their ids are baked into the
   generated module as bare indices; their rows are never freed, so they sit at
   generation 0 forever and `pyib_str_release` refuses them.

   Free rows are threaded through a column each table already has —
   `lengths` for strings, lists and dicts — so the free list costs no memory.
   The slots table encodes its link as a *negative* count, because a live row
   may legitimately hold a count of zero: a class with no attributes still gets
   one.

   **What it cost, measured, and the one thing that nearly sank it.** A
   string-allocating loop (3M iterations of an f-string plus an `upper()`) went
   116ms → 147ms, +27%, and the obvious suspects were both wrong. Removing the
   generation compare recovered nothing; disabling row reuse made it *worse*.
   The disassembly had it: `pyib_str_adopt` had stopped being inlined into
   generated code, because taking a row now had a free-list branch *and* a
   watermark path and the pair pushed it past the inliner's threshold. Splitting
   the watermark half out behind `noinline` put it back — the same trade pool.h
   records for `pyib_pool_alloc`, learned again. With that, the loop is at
   parity (140ms against 141ms) and `benchmark_alloc` is slightly faster.

   The honest residue: `object_in_call` keeps 22 B/iter. Eight of those are the
   instance's row in the *object* table, which the generated module owns and no
   free list touches — the one table left where an id still means "every one
   ever handed out". The rest is a string the instance holds, which `__init__`
   stored into `self`; a parameter is the caller's, so the analysis will not
   free it. That one is interprocedural rather than structural.

   *Both halves are gone. The object table moved into the runtime and got a free
   list and a generation like the other four, and the interprocedural half —
   reclaiming a call result at the store that kills it — landed after it. See
   the open questions; `object_in_call` measures 1.5 B/iter now.*
5. **The collector.** *Done, at safepoints — which is not where this document
   said it would run, and the difference is the whole of what was learned.*

   Measured against the emitter, which reclaims nothing. The right-hand column
   collects at every safepoint (`PYIB_GC_STRESS=1`) rather than on the
   threshold, which is what separates "the collector cannot reach this" from
   "the trigger has not fired yet":

   | shape | nothing reclaimed | all three layers | collecting every time |
   |---|---|---|---|
   | `list` (module level) | 124.3 B/iter | 11.9 | **-0.2** |
   | `dict` (module level) | 352.6 B/iter | 33.5 | **0.5** |
   | `string` (module level) | 36.0 B/iter | 2.9 | **-0.2** |
   | `list_in_call` | 124.0 B/iter | -0.0 | **0.0** |
   | `list_in_fn` | 123.6 B/iter | -0.7 | **-0.4** |
   | `string_in_call` | 71.8 B/iter | -0.5 | **-0.2** |
   | `dict_in_call` | 475.9 B/iter | 0.0 | **-0.3** |
   | `object_in_call` | 140.7 B/iter | 11.9 | **8.0** |

   Negative and sub-1 figures are the measurement's own noise: three peak-RSS
   readings of a program that does not grow.

    The three module-level shapes keep a residue under the ordinary trigger and
    lose it under stress, which is the trigger doing its job -- collection is
    amortised against allocation, so a bounded amount of garbage is always in
    flight. `object_in_call` is the one that does not go to zero either way: what
    is left is the instance's row in the *object* table -- an `int32_t` class and
    a `double` attrs -- the one table with no free list and no generation.

   **A note on those numbers, because most of them used to be wrong.** The
   harness measured peak RSS by reaping a child it had forked, and
   `ru_maxrss` counts the child's whole life -- including the moment it was a
   copy of the interpreter that forked it. So no reading could go below ~11MB,
   a compiled pyib binary starts at 2MB, and every shape that behaved perfectly
   reported three identical peaks and a slope of 0.0. The ratchet was passing on
   numbers nobody had taken. `peak_rss_bytes` goes through `/usr/bin/time` now,
   whose own footprint is ~1MB, and the harness fails outright if a shape's
   peaks all sit under the floor rather than reporting a slope for them. Any
   figure in this document from before that fix is a lower bound on the leak and
   an upper bound on the win.

   **The root invariant in Layer 2 above was false, and the counterexample is
   three lines.** It claimed every id in the global region is reachable from a
   root the runtime can enumerate, because promotion is the only way an id gets
   there and promotion writes it into a buffer. The regions that were actually
   built do not promote. An allocation the analysis cannot prove frame-local is
   simply *not tracked* — it appears in no buffer at all:

   ```python
   def build():  return [1, 2, 3]   # returned, so build() does not track it
   def work():
       xs = build()                 # a call result, so work() does not either
       for i in range(n): ...       # a collection in here would sweep xs
   ```

   `xs` is in no region log, no global and no generator frame. It is in an
   alloca that mem2reg promoted to a register, which is precisely the root map
   DESIGN.md explains pyib does not have and does not want. A stop-the-world
   mark-sweep that ran here would free it, and — since stage 4 — the next read
   would trap on the generation rather than quietly return the wrong list.

   **So the collector does not run wherever it likes. It runs at a safepoint,
   and a safepoint is the header of a loop in a *module body*.** That is the one
   place where no user function frame is on the stack, so there are no
   function-local ids to enumerate. What is live there is:

   | root | how it is enumerated |
   |---|---|
   | module globals | two arrays of `(value, tag)` *pointers* the compiler emits and `main` registers, before any module body runs |
   | the loop header's block parameters | pushed by the emitted code, one call each, immediately before the safepoint |
   | the exception state | `pyib_exc_value`, `pyib_exc_current_value`, and the message/args/cause columns, registered the same way |
   | instances | the object table's `attrs` column, read directly now that the table is `containers.c`'s own; an instance's storage is a slots row and slots rows *are* swept. A row on the object free list carries a negative class and is skipped |
   | region logs | read through `pyib_region_tracked_at`. Empty at a module-body safepoint by construction — which is a fact about where safepoints go, not about regions, so the collector reads the log rather than assuming |
   | interned constants | string ids below the constant watermark, which `pyib_str_release` refuses |

   **That the header's parameters are the whole live set is an argument, so it
   is checked rather than trusted.** In a module body every binding is a global
   and an expression cannot span a statement, so the only SSA values crossing a
   loop header should be the ones the header takes as parameters — the iterator,
   and whatever the loop carries. `live_across_is_only_parameters` verifies it
   per loop and *drops the safepoint* if it ever fails, so the argument going
   stale costs reclamation rather than correctness.

   Three features used to take a whole program out of collection, each because
   it kept ids somewhere the runtime could not read: a **generator**'s frame is
   two buffers the generated module owns, **`os.environ`** is a dict in a
   module-internal global rather than a named one, and an **argparser** holds
   its strings in a compile-time registry. All three are registered roots now
   and `collector_safe` is gone with them, so a program containing a generator
   collects exactly as well as one without: the same leaking module-level list
   loop measures 6412K at 200k and 15452K at 1.6M with a generator in the
   program, against 6420K and 15440K without one.

   **What the restriction costs, plainly:** a loop inside a function never
   collects. That is the shape regions already reclaim, and the case this
   document has always said needs a collector is the module-level one — 85% of
   pyib's own corpus, and the `platformdirs` figures below.

   **How it is tested.** The trigger only fires past a few thousand rows, so on
   an ordinary test it would never run at all — a collector the suite never
   exercises is a collector whose bugs ship. `PYIB_GC_STRESS=1` collects at
   *every* safepoint, and `run_compare.py` re-runs every IR binary under it and
   compares against the unstressed run. Freeing something live becomes a wrong
   answer on the next line rather than a rare one. `tests/collector_roots.py`
   keeps a value alive across a module-level loop by each route in the table
   above, one per loop.

   Marking walks tags, exactly as `pyib_print_value` and `pyib_deep_equal`
   already do, and mark bits live in a bitmap allocated per collection rather
   than in the rows. There is no write barrier, because nothing is incremental
   and nothing moves. A failure to allocate a bitmap or grow the root stack
   skips the collection: leaking is the safe direction, and `pyib_gc_disabled`
   records that it happened.

## Open questions, and one correction to DESIGN.md

- **A closure keeps its cells, and the analysis had to be told.** A captured
  variable is a *cell*: a one-element list in the local slot of the name it
  belongs to, held by the enclosing scope and by every closure over it, so a
  write through any of them is seen by all. Building closures out of lists
  rather than out of a table of their own is what makes them cost nothing new
  here — a cell is collected, reclaimed and generation-checked because a list
  is, and `mark_value` already walks a list's elements, so a closure marks its
  cells and a cell marks what it captured with no *walk* added anywhere.

  **"No case added anywhere" is what this said, and it was one case short.** A
  closure carries `TAG_CLOSURE`, not `TAG_LIST`, and `mark_value` switches on
  the tag — so a closure was a root that marked nothing, its row was swept at
  the first safepoint, and the next call through it read a recycled list. It
  needed no new *code*, which is what the argument above got right: the closure
  tag joins the list arm, and everything downstream of that was already
  written. What it needed was to be *named* to the runtime, and nothing named
  it until a closure could be held in a module global — a local one is never
  live at a safepoint, because a safepoint only exists where no function frame
  is. `tests/nested_functions.py` keeps one across a module-level loop, which
  segfaults under `PYIB_GC_STRESS=1` without the arm.

  The one rule that *was* needed is the one MEMORY.md predicted for generator
  frames: **a closure that escapes takes its cells with it.** Without it the
  region frees the cells when the frame that built them exits, and the closure
  reads a recycled row — which is not a hypothetical, it is a segfault on the
  first program that returned a closure, and how the rule was found. It is one
  line in `escaping_values_seeded`: the cells are *stored into* the closure,
  which is the chain that was already there for a list stored in a list.
- **A view escapes its base, and nothing can see it do so yet.** An array slice
  owns no buffer -- `a[1:]` is a descriptor over `a`'s allocation -- so a base
  freed while a view of it is live leaves the view reading freed memory. The
  collector has handled that since arrays landed: `mark_value`'s
  `PYIB_TAG_ARRAY` case marks base-through-view, and
  `a_live_view_keeps_its_base_alive` fails without it. The *escape analysis*
  could not have handled it, because until indexing landed no Python syntax
  built a view at all; it does now (`Reason::AliasedByView`).

  **It changes nothing observable today, and the reason is worth writing down.**
  A region only frees what it *owns*, and no array a region owns is ever a
  view's base: every array constructor is a `CallStdlib`, which the analysis
  seeds as `OwnedElsewhere` before any rule runs. So the bases are already
  escaping and the new rule never fires on a real program -- checked by
  disabling it and re-running, which changed no report. What it guards is the
  step after this one: the moment `np.zeros(...)` becomes an allocation the
  frame owns, a view of it becomes a dangling read, and the rule is what stops
  it. It is pinned by two unit tests rather than by the corpus, one of which is
  the negative: a *list* slice is a copy, so the same shape must leave the list
  free to die with its frame.
- **`retains` does not exist yet**, and stage 2 established it is not needed
  yet either — see there. When the analysis reaches the runtime's own
  structures it wants a fourth column on `Sig`, which is the right place for
  it: one row per runtime function is already the single source of truth the
  emitter and the C agree through.
- ~~**Three features are not collected.**~~ **All three are, and
  `collector_safe` is gone.** `os.environ` is a dict in a module-internal
  global, an argparser keeps its argument names in a compile-time registry, and
  a **generator**'s frame is two heap buffers the generated module owns — none
  of them a root the collector could read, and a program using any of them got
  no safepoint at all rather than a wrong answer. The env dict is registered by
  pointer to its index (a generation-0 id, since the dict lives forever) and
  marked as `PYIB_TAG_DICT`; an argparser's names were already interned string
  constants, permanently live below the sweep's watermark, so nothing more was
  needed than dropping the term; and the generator tables are handed over by
  `pyib_gc_register_generators`, which takes the *address* of each table global
  rather than the table, because they are realloc'd as they grow.

  **The design problem this was held back for was mostly an artefact of the old
  emitter.** The account here said a frame "holds a mix of tagged values and raw
  iterator state" with "no maintained stack pointer", so a tracer would have to
  walk two regions and stop at `pyib_gen_sp[id]`. In the IR backend none of that
  is true: `degen` spills everything that has to cross a suspension into
  ordinary *locals*, the step function keeps its own operand stack in allocas,
  and `pyib_gen_sp` is written once at construction and never again — it is 0
  for the life of every generator. So a frame's tagged region is exactly its
  locals, `local_count` of them, and that number is grown to the lowered
  function's local count before any unit compiles, which is what the emitter
  hands the collector: one slot count per generator kind. The claim in the
  previous revision that `pyib_gen_sp` "is maintained" was wrong in the other
  direction and is corrected here.

  One detail the walk needs: frame slots the body has not written yet would
  otherwise be traced as whatever `malloc` left, so construction clears the
  locals' tags — TAG_FLOAT is 0, and a zeroed slot marks nothing.

  What it bought, measured: the same leaking module-level list loop in a program
  that *also* defines a generator now measures 6412K at 200k iterations and
  15452K at 1.6M, against 6420K and 15440K for the identical program without
  one. Before, the first of those collected nothing at all.

  **Frames were roots for one revision and are not any more.** Tracing every
  unfinished frame is sound and it is what landed first, but it keeps a
  generator *nobody can reach* alive along with everything in its frame — and
  the shape that produces those is ordinary: `for v in g(): break` leaves a
  generator suspended forever, so it never reaches the step that frees its frame
  and the free list never sees it. That measured 27.7MB at 200k abandoned
  generators and 106.3MB at 800k. So a generator id is a *markable* value now:
  `mark_value`'s `PYIB_TAG_GENERATOR` case marks the row and traces its locals,
  the generator bitmap is what terminates a `yield from` chain, and `sweep`
  releases every row nothing marked — the same operation `emit_release_gen_row`
  emits into the finishing step, which makes the two the only writers of one
  free list. The generation is compared before marking, so a handle to a row's
  previous occupant does not keep the new one alive. Flat at 2.4MB, and
  `abandoned_generators` in `tests/memory_growth.py` is the ratchet.

  **The sweep alone changed nothing, and the reason is worth keeping.** A
  generator frame is `malloc`'d by *emitted code* rather than by a runtime
  function, and the collector's threshold counts allocations the runtime made —
  so a program whose only allocation is generators never reached the threshold
  and never collected, and the shape above measured exactly what it had before.
  `emit_make_generator` bumps `pyib_gc_allocated` for that reason. Any future
  allocation the emitter makes for itself has the same obligation.

  **And a generator that finishes no longer leaks at all.** The table was the
  last one whose ids only went up: `pyib_next_gen_id` was a bump counter with no
  free list, so a program building generators in a loop grew a row *and* a frame
  per generator ever made — 26.0MB at 200k and 99.6MB at 800k, against CPython's
  flat 10.3MB, on a program whose live set is one generator at a time. It has a
  free list now, threaded through the `state` column (a free row has no resume
  point) with the head biased by one so the zero-initialised global reads as
  empty, and `emit_generator_step` frees the two buffers and recycles the row at
  the step that reports done. `generator_in_loop` in `tests/memory_growth.py`
  measures 0.1 B/iter and is flat from 50k to 1.6M.

  Reuse needs the row to be distinguishable from its previous occupant, so the
  generator table mints a **generation** — the one emitted table that does, the
  rest of the emitter's ids being generation 0. A handle to a finished generator
  therefore names a row that has moved on, and `emit_generator_step` reads the
  mismatch as *done* rather than trapping: `next()` on an exhausted generator is
  `StopIteration` in CPython, which is exactly the same answer. That is what
  makes the reuse invisible rather than merely fast, and `tests/generators.py`
  drives an exhausted handle after later generators have taken its row.
- ~~**The object table is the last one that only grows.**~~ **Done.** It was an
  `i32` class column and a `double` attrs column the generated module owned,
  minted inline by emitted code rather than by a runtime function, so there was
  no free list to put a row on and no generation to bump — 12 bytes an instance,
  forever. It is `containers.c`'s now, beside the slots table: `pyib_object_new`
  takes a row and its storage in one call, `pyib_object_release` gives both back,
  and the free list is threaded through the class column with a negative value
  meaning free (class 0 is a real class, so "negative" rather than "zero" has to
  be the marker — the same encoding `pyib_slot_counts` uses). `object_in_call`
  went from ~15 B/iter to 1.5, and its ratchet ceiling from 30 to 5. **Every
  table pyib has now recycles its rows.**

  Two consequences worth recording. A region now tracks an instance *as itself*
  rather than by the id of its attribute storage: the `PYIB_RELEASE_SLOTS`
  pseudo-kind existed only because `regions.c` could not name a table the
  generated module owned, and it is gone. And `pyib_gc_register_objects` is gone
  too — `collect.c` reads the table directly, the way it already read the list
  and dict ones.

  What this did *not* fix, at the time: an instance that is never reclaimed cost
  4 bytes more than before, for the generation column, which showed on the one
  shape nothing freed — `benchmark_objects` went 28.0MB to 29.8MB. The
  interprocedural bullet below closed that shape, and the 4 bytes with it.
- ~~**Instances are traced but not swept.**~~ **Done.** The collector now has an
  object mark bitmap beside the other four, so a row an instance left behind is
  released at the collection rather than only through its region — a
  module-level loop that builds and drops instances stops growing. Marking the
  object row before its storage is also what lets a cycle through instance
  attributes terminate on the object bitmap. The object pass runs *before* the
  slots pass, since `pyib_object_release` frees the storage too and a released
  slot's `pyib_slot_counts` is already negative by the time that pass looks.
- **Module-level code needs the collector, not regions** — stage 2's finding,
  and it does not reorder the layers. Measured over `platformdirs` 4.2.0, **45
  of 47 allocations (95.7%) are function-scoped**; over `tests/`, 849 of 998
  (85.1%) are module-scoped. The difference is not the compiler, it is what a
  test *is*: a script. Real library code is function-shaped, so Layer 0 reclaims
  nearly all of what it allocates, and the two module-level allocations in the
  whole of platformdirs are what Layer 2 is for. Reproduce by compiling with
  `PYIB_EMIT_IR=1` and splitting the `; <unit> allocates N` lines on whether the
  unit name ends in `:<module>`.
- **"Escapes the frame" is not "leaks".** A returned value is a *promotion into
  the caller's region*, reclaimed by the caller's `RegionExit`; the analysis
  reports the intraprocedural truth because that is what it can see. A later
  refinement should distinguish "promoted to the caller" from "escapes the
  program" so the report stops understating itself. The report still
  understates; the *reclamation* half is done — see below.
- ~~**Call results are never reclaimed by their caller.**~~ **Done, for the one
  shape that mattered.** `p = p.shifted(...)` in a loop allocated in the callee,
  returned it, and rebound — so the callee's region could not take it (returned)
  and the caller's would not (a call result is owned elsewhere). Nothing freed
  it: `benchmark_objects` grew by 68 bytes an iteration, 28MB over 400,000, and
  it was the last program in the corpus not flat.

  The obvious fix is wrong, and worth recording. Tracking the call result in the
  *loop* region frees it while `p` is still live — `p` is read at the top of the
  next iteration, which is exactly the `across_a_loop` miscompile stage 3
  records. Tracking it in the *frame* region is sound and useless: it frees at
  the return, 400,000 instances too late. The value does not die at either
  boundary. It dies **at the store**, which is where the free now goes:
  `pyib_release_value`, the only reclamation in the compiler that is not a
  region.

  Two things make it sound, and both are conservative by construction:

  * `returns_fresh` — the second interprocedural summary, one walk per function
    beside `retains_receiver`. A method qualifies when every value it returns
    *is* an allocation of its own frame and nothing but the return ever mentions
    it. Keyed by bare method name, like `Receivers`, so one implementation that
    hands back something it borrowed disqualifies the name everywhere.
  * `rebind_reclaimable_locals` — a local qualifies when it is not a parameter,
    every value stored into it is fresh and that store is the value's only use,
    and every value *loaded* out of it is only ever read. "Only ever read" is a
    whitelist of two — an attribute access, and a call to a method that provably
    does not keep its receiver — defaulting to no. Anything else is a possible
    second name and is refused without being enumerated.

  The last occupant is released at the frame's exit rather than by a rebind that
  never comes; `tests/memory_growth.py`'s `object_in_call` ratchet caught that
  omission immediately, going 1.5 → 21.8 B/iter the moment those values stopped
  being region temporaries. One owner per value is the invariant: a value a
  reclaimed local owns is removed from the region's set, or the second release
  would land on a row the first one freed and something else has since been
  given.

  `benchmark_objects`: 28.8MB → **2.05MB**, and 8.4ms → **6.9ms** — a table that
  stops growing stays in cache. `tests/object_rebind.py` is the adversarial
  half: eight shapes that each make a second name for the instance by a
  different route, of which exactly three are reclaimed and five refused.

  Still narrow, deliberately. `return p` qualifies for one level of local
  indirection — `p` not a parameter, every value stored into it a fresh
  allocation used nowhere else — but a store-and-load around a *call* result
  still does not, since that would join a call result to its callee and wants
  proving rather than asserting. `CallStatic` results are taken too now: the
  name at the call site is resolved the way codegen resolves it, and keyed by
  the resolved unit name. Each case it misses simply leaks as it did before.
- **A constructor that keeps `self` was not an escape, and that was a
  segfault.** Found while writing the tests above, and older than any of this
  work. `CallMethod` consults `Receivers` before letting a receiver stay, but
  `Construct` is its own instruction and never asked — so `registry.append(self)`
  inside an `__init__` left the instance reported as dying with the frame that
  built it. The region freed it, and reading one back out of the global crashed.
  Three lines: a `Construct` whose `__init__` can retain now escapes, and so
  does a `CallValue` on a class. `tests/object_rebind_retained_init.py` holds
  it. The lesson is about the *shape* of the hole rather than the hole: every
  other route by which an instance can leave asks the summary, and the one that
  did not was the one that is not a call.
- **The NaN box was recorded here as a dependency, and it was not one.** Layer
  1's bit budget was drawn against the box's payload, and when the box was
  built, measured and reverted (DESIGN.md's *Stage 4*) this document concluded
  that generations were blocked. They were not: an id is a `double`, so 32 bits
  of index under 21 of generation both fit under 2^53, and the three columns
  that store an id whole were widened to `double` for exactly that. The lesson
  is narrower than "measure before building" — it is that a budget drawn against
  a change that did not happen should be redrawn rather than treated as a
  blocker.
- **Generator frames are the interesting case for regions.** A generator's frame
  outlives the call that made it by construction, so *everything* a generator
  captures escapes. The analysis should get that right by treating the frame as
  an escaping store, and the note in stage 3 will be loud about generators until
  it does.
- **Argparser and the stdlib tables** are compile-time data with runtime ids;
  they belong with the interned constants as permanently live, not as sweepable
  entries.
- **What still grows, by design:** live data. A program accumulating a list
  across a long loop grows with it, and should. The compile-time note is how the
  user finds out which allocation it is.
