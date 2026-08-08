# Reclaiming memory

The full design behind DESIGN.md's *Memory: regions, not a collector*, which
states the problem and the measurements and sketches the answer in six lines.
This is the answer.

Today nothing is reclaimed. Every list, dict, object, generator frame and
runtime string leaks, so memory tracks *total* allocations: ~104 bytes per
runtime string, ~149 bytes per list, linear and unbounded. A compiled binary
starts around 2MB against CPython's 10MB, so pyib is ahead until roughly 80,000
string allocations and behind forever after.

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
id plus an attrs dict id. Four consequences, and the design is mostly their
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

The NaN box pays for the fix out of change it already has. It claims the top 13
bits, leaving 5 of tag and **46 of payload, where an id needs 32**:

```
 63          51 50   46 45                    14 13            0
+--------------+-------+------------------------+---------------+
| NaN sig      |  tag  |   index (32 bits)      | generation(14)|
+--------------+-------+------------------------+---------------+
```

Each table slot carries a generation counter beside it, bumped on every free.
The checked accessor becomes index-in-range *and* generation-matches: two
compares where there was one, both on values already in registers, and the
result is strictly stronger than today's — it catches a stale id, which the
watermark check never could. 14 bits wraps after 16,384 reuses of one slot,
which turns a use-after-free from "always caught" into "caught with probability
16383/16384"; that is the honest cost and it is the right trade against the
alternative of not reclaiming at all.

Free ids go on a per-type free list threaded through the id table itself — the
`lengths` column of a dead entry holds the next free index, so the free list
costs no memory.

### Layer 2 — a precise collector for what escaped

For the residual: a stop-the-world mark-sweep over the tables, triggered by
allocation volume (bytes allocated since the last collection exceeding a
multiple of live bytes at the end of it — the standard proportional policy, so
collection is amortised against allocation rather than against time).

**Roots, and the invariant that makes them enumerable without a shadow stack.**
This is the whole correctness argument, so it is worth stating exactly:

> Every id reachable in the global region is reachable from a root the runtime
> can enumerate: the module-globals table, the promotion buffers of the active
> regions, the generator frames, and the in-flight exception state.

It holds because promotion is the *only* way an id reaches the global region,
and promotion writes it into a buffer. A value that never escaped its region is
not the collector's business — its region owns it, and that region has not
exited. So the collector never needs to see a machine register, and the design
avoids statepoints not by cleverness but because the escape analysis already
computed what would have been spilled, and spills only that, once per region
exit rather than once per safepoint.

The root set is therefore:

| root | how it is enumerated |
|---|---|
| module globals | a table of `(value, tag)` pointers the compiler emits; it already knows every one, `collect_module_globals` builds the list |
| promotion buffers | a runtime stack of id vectors, one frame per active region |
| generator frames | the generator tables, whose frames carry parallel tag columns already |
| exception state | `pyib_exc_value` and the four exception columns |
| interned constants | ids `0..count`, permanently live: the table *borrows* static pointers for these and must never free them |

Marking walks tags: a `TAG_LIST` id marks the entry and recurses over its value
column using its tag column; a `TAG_OBJECT` marks its attrs dict; a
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
| Layer 0 regions | none | none (bump) | none | non-escaping allocations |
| Layer 1 generations | none | one counter bump | none | (enables reuse) |
| Layer 2 collector | none | one counter add for the trigger | proportional to live data | everything unreachable |

The only cost on the hot path is Layer 1's second compare inside
`pyib_id_index`, which inlines into every table access. DESIGN.md's *Trapping
bad ids* has the measurement to beat: the first compare cost 0% time and 0–14%
`.text`, and the same method applies — the generation lives in the word already
loaded, so it should be a compare of two registers with no extra load.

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
3. **Regions.** `RegionEnter`/`RegionExit` and rollback, with the compile-time
   note for allocations that escape a loop:
   ```
   note: allocation at main.py:14 escapes the enclosing loop
         memory will grow with iteration count
   ```
   That note is a feature in its own right and falls out of a pass the design
   needs anyway.
4. **Generations.** Id reuse plus the strengthened `pyib_id_index`. Ship this
   before the collector: it is what makes reuse safe, and Layer 0 already
   reuses.
5. **The collector.** Roots, mark, sweep, trigger policy.

## Open questions, and one correction to DESIGN.md

- **`retains` does not exist yet**, and stage 2 established it is not needed
  yet either — see there. When the analysis reaches the runtime's own
  structures it wants a fourth column on `Sig`, which is the right place for
  it: one row per runtime function is already the single source of truth the
  emitter and the C agree through.
- **Module-level code needs the collector, not regions** — stage 2's finding,
  and it does not reorder the layers. Measured over `platformdirs` 4.2.0, **45
  of 47 allocations (95.7%) are function-scoped**; over `tests/`, 849 of 998
  (85.1%) are module-scoped. The difference is not the compiler, it is what a
  test *is*: a script. Real library code is function-shaped, so Layer 0 reclaims
  nearly all of what it allocates, and the two module-level allocations in the
  whole of platformdirs are what Layer 2 is for. Reproduce by compiling with
  `PYIB_EMIT_IR=1` and splitting the `; <unit> allocates N` lines on whether the
  unit name ends in `:<module>`.
- **"Escapes the frame" is not "leaks".** 19 of platformdirs' 20 function-frame
  escapes are `returned`, and a return is a *promotion into the caller's
  region*, reclaimed by the caller's `RegionExit`. The analysis reports the
  intraprocedural truth because that is what it can see; the interprocedural
  reading is what the staging plan rests on, and a later refinement should
  distinguish "promoted to the caller" from "escapes the program" so the report
  stops understating itself.
- **The NaN box is a dependency.** Layer 1's bit budget assumes it. Until it
  lands, the tag rides in a separate `i32` and a generation would have to go in
  the payload's spare high bits of the `f64` — workable, but the box makes it
  free.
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
