# Memory reclamation

Reference for the memory system. Facts, file pointers, invariants, procedures.

For the design history, see `DESIGN.md`. This file describes the current
combination of regions, row recycling and tracing, and how to change it safely.

## Status

- Three layers built, all on the IR path. There is no other path; the emitter
  was removed.
- Shared runtime tables recycle their rows. Regex private rows now also trace
  retained subjects/pattern strings, sweep their buffers and reject stale handles
  after generation-checked reuse. A generation exhausted by reuse is retired.
- Three historical leaks were fixed: a
  container of values the runtime allocated (*Deep ownership* under Layer 0), an
  exception raised in a loop inside a function (*The handler's end*), and a
  widget created and destroyed in a loop (*Tk's own commands*). Each has a
  ratchet shape now, which is what the note under them asked for.
- Memory target for the covered compiler-managed shapes:
  `peak memory = peak live data + garbage in the current region chain`.
  A program that retains data still grows. That is correct.

Historical measurements from `tests/memory_growth.py`, bytes per iteration for a loop that
allocates and drops one value, at 50k through 1.6M iterations:

| shape | B/iter | ceiling |
|---|---|---|
| `string` | 1.6 | 5.0 |
| `list` | 5.3 | 10.0 |
| `dict` | 14.5 | 30.0 |
| `exception` | 0.0 | 5.0 |
| `list_in_call` | 0.0 | 5.0 |
| `list_in_fn` | 0.0 | 5.0 |
| `string_in_call` | 0.0 | 5.0 |
| `dict_in_call` | 0.0 | 5.0 |
| `object_in_call` | 1.6 | 5.0 |
| `generator_in_loop` | 0.0 | 5.0 |
| `abandoned_generators` | 0.0 | 5.0 |
| `set_in_fn` | 0.0 | 5.0 |
| `fstring_in_fn` | 0.0 | 5.0 |
| `slice_in_fn` | 0.0 | 5.0 |
| `range_in_fn` | 0.0 | 5.0 |
| `join_in_fn` | 0.0 | 5.0 |
| `call_result_in_fn` | 0.0 | 5.0 |
| `element_param_in_fn` | 0.0 | 5.0 |
| `split_in_fn` | 0.0 | 5.0 |
| `split_iter_in_fn` | 0.0 | 5.0 |
| `exception_in_fn` | 0.0 | 5.0 |
| `exception_from_callee_in_fn` | 0.0 | 5.0 |
| `widgets_in_loop` | 12.3 | 30.0 |

The `_in_call` / `_in_fn` shapes are function-scoped and reach 0.0 — layer 0
alone. The first three are module-level, which only the collector reaches, and
they are non-zero because collection is triggered by allocation volume, so a
bounded amount of garbage is always in flight. `PYIB_GC_STRESS=1` takes them to
~0.

The five `_in_fn` shapes and `exception` are the ones added when the ratchet was
probed rather than trusted; every one of them grew without bound at the time.
What the five have in common is in *Untracked intermediates* below; `exception`
was the last table that could not hand a row back at all.

## 2026-10-09 retained-reference audit

`re.compile` retains its pattern string. A match traces its subject and compiled
pattern, which in turn traces its source string. The collector's begin/trace/sweep
hooks visit private rows once, release programs (instructions, classes, group
names) and matches (capture slots), and recycle rows with generation checks.
Ownership analysis carries these edges through returns, containers and pattern
methods. There is no persistent regex cache; any future cache must register roots
and have an explicit bound.

The new discarded/retained regex ratchets measured approximately flat RSS at
50k through 1.6M iterations (about 4.5–4.7 MiB). Direct ASan/UBSan checks cover
retained strings, recycling, stale handles, cycles and allocation failure.

The audit also inspected array base edges and readline/Tcl private callback
storage. Array base edges already participate in tracing. Readline callbacks
store tagged values without registered roots; Tcl closure callbacks keep a
function index without their environment. Those are follow-up lifecycle gaps,
recorded in TODO.md rather than silently expanding the regex implementation.
Copied Tcl widget/variable/image names are library resources, not tagged roots.
This inspection does not establish a lifecycle proof for every stdlib module.

A WSLg real-window widget run measured 75.6 B/iteration and failed the 30 B
headless ceiling. The ratchet now explicitly clears DISPLAY for that shape, as
the existing Tk section requires. The real-display result remains evidence to
investigate with a matching library/CPython control; it is not a headless result.

The final full suite passes all 26 ratchet shapes, including the new
function-scoped frozen-set rebinding shape. Frozen-set in-place algebra creates
a fresh row; mutable set algebra borrows its receiver. Region tracking admits
only the fresh result at eligible sites, preventing double release of mutable
aliases. Direct sanitizer checks exercise all four operations for both kinds.
Final regex slopes were 0.1 B/iteration; headless Tk measured 12.4 B/widget.

## The historical leaks that were open

All three are closed, and each is written up where the mechanism lives rather
than here: *Deep ownership* and *The handler's end* under Layer 0, and *Tk's own
commands* below. What they had in common is worth keeping: **none of them was a
region failing to free something.** One was a value the analysis could not name,
one was a value no region could own, and one was memory a *library* held that
pyib never asked it to release. A ratchet that only watches regions would have
missed all three, which is why each left a shape behind in
`tests/memory_growth.py`.

### Tk's own commands

`runtime/tcl.c` builds every Tk command as a `Tcl_Obj` list -- `Tcl_NewListObj`,
a `Tcl_ListObjAppendElement` per word, `Tcl_EvalObjv` -- and until this was
fixed **not one of them was ever released**: 72 creations, no `Tcl_DecrRefCount`
anywhere in the file. A fresh object starts at refcount 0 and the elements
appended to it are owned by the list, so each call leaked the whole command,
list and strings together. That is what "a widget created and destroyed in a
loop leaks ~1.8 KB, with `.destroy()` called" was.

`tcl_eval_cmd` is the fix and is now the only way this file evaluates a command:
raise the refcount, get the elements, eval, lower it. `tcl_eval_cmd_or_die` is
the same for the callers whose failure message is the command's *own* text,
which has to be read before the release -- the mistake this change exists to
stop making. Two paths needed the release written out by hand: a headless run
returns before the eval, and that is the path every widget takes on a machine
with no `$DISPLAY`.

Measured on this machine, a `Label` created and destroyed in a loop, peak RSS
divided by widgets:

| | B/widget |
|---|---|
| before | **605** |
| after | **109** |
| CPython's `tkinter`, same program, same machine | 70 |

The comparison is the point. What is left is not pyib's: Tcl and Tk retain some
per-window memory that neither binding controls, and CPython pays 70 B of it for
the same program. pyib's own side is *flat* -- run headless, where no Tcl widget
is created at all, the same loop grows 36 B an iteration, and under
`PYIB_GC_STRESS=1` it grows **0.0**, which is the signature of ordinary
collection lag rather than a leak.

The ratchet shape is `widgets_in_loop`, and it runs headless for the reason the
table above gives: what a harness can hold to account is pyib's side. It is
skipped entirely when the compiler was built without Tcl/Tk headers, which
`tkinter_available` asks by compiling `tk.Tk()` and running it -- a build
without them compiles the import and refuses at the first call.

**A note on the tools.** `valgrind` cannot run a pyib binary on this machine: it
dies with `SIGILL` at `main` before any of the program runs, and its leak
summary for a program that never ran is a page of zeros that looks like
success. Every number above is peak RSS at several sizes, which is what
`tests/memory_growth.py` measures and the only instrument here that was
telling the truth.

## Invariants

Break any of these and the failure is a wrong answer or a crash, not a leak.

1. **A released row's id must never be used again.** Enforced by the generation
   counter, not by convention. `pyib_id_index_checked` traps on a mismatch.
2. **A release must bump the generation before the row is reusable.**
   Order matters: bump, then push onto the free list.
3. **Anything allocated by *emitted* code must bump `pyib_gc_allocated`.**
   The threshold counts allocations. A sweep that reclaims something never runs
   if nothing triggers it — a correct collector with no trigger measures exactly
   like no collector. This cost the generator work a full cycle.
4. **A value reachable only from a place the collector cannot enumerate must not
   be swept.** Either register it as a root or keep it out of the sweep.
5. **Region tracking is opt-in per allocation site.** An allocation the escape
   analysis cannot prove frame-local is simply not tracked. Not tracking is
   safe; tracking something that escapes is a use-after-free.
6. **`pyib_pool_free` must receive the same size the block was allocated with.**
   That size names the class it returns to.
7. **An argument may only be treated as non-escaping where the callee provably
   cannot store it.** `str` and `tuple` receivers qualify because they are
   immutable; a `list` receiver does not, and widening it to every builtin
   receiver frees the instance in `points.append(Point(...))` at the end of the
   iteration while the list still names it. `tests/object_regions.py` segfaults
   on exactly that, which is what it is for.

## The three layers

| layer | reclaims | when | where |
|---|---|---|---|
| 0 — regions | allocations that die with a frame or loop iteration | frame exit | `runtime/regions.c` |
| 1 — id reuse | the table row itself | at release | each table's `*_release` |
| 2 — collector | what neither reaches; chiefly module-level bindings | at a safepoint | `runtime/collect.c` |

Layers 0 and 1 are compile-time-directed and cost nothing at runtime beyond the
tracking call. Layer 2 is a mark-sweep pass.

Measured split: function-scoped allocation is handled entirely by layer 0 —
disabling the collector leaves those shapes flat. Module-level loops are the
collector's job, and without it they grow linearly and without bound.

## The tables

Every table-backed value is a row index plus a generation, packed into the
payload double.

| table | file | free list | generations | swept |
|---|---|---|---|---|
| strings | `runtime/strings.c` | yes | yes | yes |
| lists / tuples | `runtime/containers.c` | yes | yes | yes |
| dicts | `runtime/containers.c` | yes | yes | yes |
| objects | `runtime/containers.c` | yes | yes | yes |
| slots (attribute storage) | `runtime/containers.c` | yes | yes | yes |
| sets / frozensets | `runtime/sets.c` | yes | yes | yes |
| arrays (numpy) | `runtime/arrays.c` | yes | yes | yes |
| ranges | `runtime/containers.c` | yes | yes | yes |
| generators | frames from emitted code | yes | — | yes |
| widgets (tkinter) | `runtime/tcl.c` | yes | — | no |
| exceptions | module-owned columns | yes | yes | yes |

Exceptions recycle through the same two-writer arrangement generators use, and
for the same reason: the columns belong to the *generated module*, so
`regions.c` cannot name them and only emitted code and the collector may touch
them. `emit_new_exception_function` in `src/compiler/exceptions.rs` takes a row
off the free list, `sweep_exceptions` in `runtime/collect.c` puts one back, and
they have to agree on all three conventions — a **negative `codes` entry** marks
a row dead, `links` threads the list, and its head is **biased by one** so zero
means empty. A row is marked as well as swept, because `e.__cause__` can be
another exception and the bitmap is what stops a cause cycle.

Ranges recycle now and used not to, on an argument worth recording because it
was wrong in an instructive way: a range row owns no memory, so there was said
to be nothing to reclaim. The row *is* the thing — three `double` columns, a
generation and a link, 24 bytes of table per `range()` a program evaluates — and
`pyib_next_range_id` was every range ever built. A free list costs one `links`
column, which is also what tells the sweep a live row from a dead one, since a
range has no buffer whose NULL could say so.

Release entry points, all taking a **packed** id:

```
pyib_str_release   pyib_list_release   pyib_dict_release   pyib_object_release
pyib_slots_release pyib_set_release    pyib_array_release  pyib_range_release
```

## Layer 0 — regions

`runtime/regions.c`. API in `runtime/pyib_rt.h`:

```c
int32_t pyib_region_enter(void);              /* returns a mark */
void    pyib_region_track(double id, int32_t tag);
void    pyib_region_track_deep(double id);    /* ...and its elements; see below */
void    pyib_region_exit(int32_t mark);       /* frees everything tracked since the mark */
```

- A region is a *range* of one append-only log, not a structure. Entering costs
  a read; leaving costs a walk of what was added.
- The mark travels in generated code, not on a stack in C. A frame left by an
  exception leaks its region rather than unbalancing everyone else's.
- `kind` is the value's tag; every kind names a table `regions.c` can release.

**What decides tracking:** `src/ir/escape.rs`. It answers, per allocation site,
whether the value can be reached after the region ends. Only sites where nothing
can reach it call `pyib_region_track`. The emitter side is `region.track` /
`region.track_instance` in `src/compiler/ir_codegen.rs`.

`Reason` in `escape.rs` enumerates why a value escapes; `Reason::StoredInto`
carries the container, which is what makes a report actionable.

### Deep ownership

`pyib_region_track_deep` is the second door into the same log, and it exists
because a region frees a container's row and buffers and **never its
elements**. That is right almost always: an element is owned by the site that
made it, so `xs.append(p)` leaves `p` to be freed as `p`. `"a:b".split(":")` has
no such site — the runtime allocates every piece inside the call, so nothing in
the IR names one and nothing ever frees them. 80 B an iteration, and 193 MB on
`tests/benchmark_dataset.py`, which was the largest leak pyib had.

What the region needed was ownership *per element*, and `escape::deep_owned` is
that answer. Three conditions, each of them a way to get a use-after-free wrong:

1. **The container was built with its contents.** Only a call that allocates
   every element itself qualifies — `split`, `rsplit`, `splitlines` — and only
   on a string receiver. The fact that makes them safe is in the runtime, not
   the analysis: `pyib_str_split` builds each piece with `pyib_str_new` and
   never hands back the subject's own id, so no piece is shared with anything
   the caller already holds. **Adding a producer here means checking that
   first.** `partition` is out because the emitter builds its tuple around
   runtime strings; `keys`, `values` and `items` are out because their elements
   are the dict's.
2. **Nothing but a read ever touches the container.** A mutation could put a
   value the frame does not own into it, and handing it to a callee could do the
   same out of sight, so the uses are a whitelist: read an element, iterate it,
   ask its length, bind it to a local, carry it along an edge. Anything else
   disqualifies it.
3. **No element outlives the region.** This is the one that needed a new
   answer. `parts[0]` is seeded `OwnedElsewhere` by the ordinary pass, which is
   the correct answer to *that* question — the list owns it, so no region should
   track it separately — and no answer at all to this one. So `deep_owned` runs
   the propagation again with that seeding suppressed for its candidates, and
   asks each read the ordinary question: returned, yielded, stored in a global,
   stored into something that escapes, passed to something that keeps it. In a
   loop it asks `escapes_body` as well, because the region that frees the
   container is the *iteration's*.

The value is still logged under `PYIB_TAG_LIST`, so the collector marks it as
the list it is and keeps the pieces exactly as long as the region does; the
`deep` flag changes only what the *exit* frees. And it is intersected with the
region's temporaries, so a container the region does not free at all cannot be
freed deeply either — which is also what keeps a value owned by a reclaimed
local out of it, since those are excluded from the temporaries for the same
one-owner reason.

`tests/split_ownership.py` is the shape file, and it is written to be *refused*
six times over: a piece returned, a piece stored in a global, a piece carried
past the iteration that frees its list, pieces collected out of a loop, a list
appended to, a list handed to a callee. Its counts are large enough that
released rows are handed out again many times over, which is what turns a
mistaken release into a wrong answer rather than a leak nobody notices — with
the escape check removed, its first line traps at `pyib_id_index_checked`.

### The handler's end

MEMORY.md's first open leak, and the one reclamation in the compiler that is
neither a region nor a rebind. `try: ... except E as e:` in a loop inside a
function cost **152 B an iteration** and grew without bound: the exception table
recycles, but only the collector hands a row back, and a loop inside a function
reaches no safepoint.

A region cannot reach it, which is what made it look unfixable. The instance
leaves the frame that built it through the unwind (`Reason::Raised`), and the
frame that catches it is usually not the frame that made it — so there is no
site whose rollback owns it.

What there is instead is a **point**. `ExcHandled` is `POP_EXCEPT`, where the
handler finishes normally, and Python's own answer is that the exception dies
there — it is why CPython emits `del e` immediately after one.
`escape::handled_exceptions` returns the `ExcHandled` sites where that is
provably true, and `emit_release_handled_exception` in `exceptions.rs` is the
release: the args tuple, then the row onto the free list, written to agree with
`sweep_exceptions` in `collect.c`, which is the only other writer of it.

Five conditions, and the first is not like the others:

0. **No unit anywhere keeps an exception.** The frame that raised it may have
   put a name somewhere before the unwind, and the handler cannot see that:

   ```python
   kept = []
   def boom():
       err = ValueError("x")
       kept.append(err)
       raise err
   ```

   That program printed the *third* exception's message for the first, which is
   how the condition was found. So it is a whole-program fact —
   `escape::keeps_exceptions` per unit, joined by `Program::keeps_exceptions`,
   and one `true` anywhere turns the release off everywhere. Deliberately a
   syntactic scan rather than a propagation: the question is not "does this
   instance escape" but "does this program ever put an exception anywhere", and
   almost no program does.
1. **Nothing kept it here** — every carrier is a value the ordinary propagation
   does not mark, with the `Catch` seeding suppressed the way `deep_owned`
   suppresses a subscript's.
2. **Nothing read `.args`.** The args tuple is built with the instance and
   released with it.
3. **No name survives the point**, walked forward from the site: a path ends at
   the next `Catch`, which is where the runtime's currently-handled slot and
   every carrier are overwritten.
4. **Nothing re-raises it** before that same `Catch`. This is what refuses the
   cleanup block every `try` ends with, whose shape is `catch`, `handled`,
   `reraise`.

**What it refuses, and what that costs.** Condition 0 is a blunt instrument by
design, and the bluntest edge of it is a module-level handler: at module scope
`except ValueError as e` binds a *global*, and a global holding an exception is
exactly what the scan is looking for — so one of those anywhere turns the
release off for every function in the program. It is not obviously fixable by
being cleverer about that store, either, because the tag of a global is a
*join*: `e` is joined with the `None` the handler clears it to, so an exception
read back out of one is `Top` and the scan cannot recognise it in the function
that stashes it. What makes the trade acceptable rather than merely safe is that
a module-level handler does not leak in the first place — a module-body loop
reaches a safepoint, which is the whole reason this leak was function-only. The
cost is a program that has both, and it pays it as the leak it had before.

Two things are deliberately **not** released with the row. The **message** may
be borrowed — `emit_exception_message` hands back the argument itself when it is
already a string, so `raise ValueError(text)` stores a row the caller owns — and
the **cause** is another instance with its own life. A raise whose message is
*built* (`raise ValueError("v" + str(i))`) therefore still grows, by the string
rather than by the exception: 188 B/iter became 38, and `escape::analyse` says
so with an ordinary growth note naming the string.

### Untracked intermediates

The gate above has a blind spot with a name now, because five shapes fell
through it and every one grew without bound in a loop inside a function — where
no safepoint runs, so a region is the only thing that could have freed them.
They divide into three kinds, and the third is the one to remember when writing
new codegen.

1. **A verdict nothing acted on.** `escape.rs` called a slice an allocation site
   and `ir_codegen.rs` never called `region.track` on the result. An analysis
   whose answer is not emitted measures exactly like no analysis: 125 B/iter.
2. **A site the analysis did not name.** `frozenset(...)` was missing from the
   builtin arm that already had `set(...)`; `range(...)` was not a site because
   the table could not reclaim; a `set` receiver was not on the list of tags
   whose methods provably cannot keep what they are handed, so `s.add(i)` made
   the set escape and `",".join(xs)` made the list escape.
3. **An allocation with no `ValueId` at all.** A set literal builds a list to
   hand to `pyib_set_from_list`; an f-string of three parts concatenates twice
   and only the second result is the instruction's `dst`. These are allocations
   made *inside* one instruction, so no site exists for the analysis to reach
   and no region will ever free them.

4. **An allocation with no *name*.** The pieces `str.split()` returns had no
   `ValueId` either, for a different reason: they are made *inside* a runtime
   call, so the IR sees one opaque instruction and a list. That one is fixed —
   *Deep ownership* above — and the fix is worth reading as the general shape:
   the container is the only name they have, so ownership had to be answered
   for the container's *contents* rather than for a site.

5. **An allocation with no *type*.** `escape.rs` decides a `Bin` allocates by
   reading the tag of its result — `Inst::Bin => heap(tags.tag(dst))` — so a
   concatenation the lattice could not type was not a site either. That is how
   `names[i] + ":"` leaked 80 B/iter inside a function: `names` arrived as a
   parameter, a parameter had no *element* type, so the subscript was unknown,
   so the concatenation was unknown, so nothing was ever tracked. The region
   machinery was working and had nothing to work on.

   The fix was three interprocedural maps rather than anything in this file —
   `ParamElems`, `ReturnElems` and `ParamMutations` in `src/ir/tags.rs`; PERF.md
   *Finding 4* has the measurements. What is worth carrying away is the shape of
   the failure: **a value the analysis cannot name is a value nothing reclaims**,
   and it looks exactly like a missing release from the outside.

The rule that follows, and the one to check when adding an instruction that
allocates more than once: **if an instruction allocates something its `dst` does
not name, that instruction has to free it.** `pyib_release_value(id, tag)` is
the call — the same one `release_before_rebind` uses — and the proof it needs is
local: the value was built here, nothing else has it, and the consumer copied
what it wanted. A region cannot help, because a region only frees what a site
handed it.

## Layer 1 — id reuse

`runtime/pyib_id.h`. The payload of any table-backed value:

```
bits  0..31   row index      (PYIB_ID_INDEX_BITS = 32)
bits 32..52   generation     (PYIB_ID_GEN_BITS   = 21)
```

Both fit under 2^53, so the double is exact. No NaN boxing; numbers are
untouched.

- `pyib_id_pack(index, generation)` / `pyib_id_index_of` / `pyib_id_gen_of`.
- `pyib_id_index_checked(id, kind, live, gens)` is the checked accessor: it
  compares against the table's watermark and, where the table recycles, its
  generation column. Traps via `pyib_trap_bad_id`.
- A free list threads through the table's own rows, using whichever column is
  dead while the row is free: **lists and dicts use `lengths`**, **sets use
  `used`**, **arrays use a dedicated `links` column**. Pick a column nothing may
  read of a dead row.
- Generation wraps after 2^21 reuses of one row, so a stale id is caught with
  probability 1 − 2^−21 rather than always. Accepted trade.

## Layer 2 — the collector

`runtime/collect.c`. Mark-sweep, precise, non-moving.

### Roots

The runtime cannot see what the compiled module owns, so the module registers it:

```c
void pyib_gc_init(const double *const *global_values,
                  const int32_t *const *global_tags, int32_t count);
void pyib_gc_register_environ(const int32_t *env_dict_index);
void pyib_gc_root_push(double value, int32_t tag);   /* the loop header's live values */
void pyib_gc_roots_reset(void);
int32_t pyib_gc_roots_mark(void);
void pyib_gc_roots_preserve(void);
void pyib_gc_roots_restore(int32_t mark);
```

Plus registrations for the exception columns and generator frames. `os.environ`
is registered by pointer to the internal global holding its index, because it
is not in the module globals table.

### Where a safepoint goes

`safepoint_blocks` in `src/compiler/ir_codegen.rs` admits allocating loops whose
header's live-across SSA set contains only its block parameters (checked by
`live_across_is_only_parameters`, including exception-handler arguments).
Generator steps are excluded.

A module loop collects with no active user function frame. A function loop can
also collect when it is the sole active function frame and a direct static call
from its module has preserved the suspended caller's roots. The compiler pushes
live SSA expression operands, including successor edge arguments, and local
slots before that call. A scalar marker authorizes even
calls whose caller has no heap operands. At a collection the function spills
its local slots and header parameters, alongside the existing global and runtime
roots. `pyib_gc_roots_reset` drops transient roots but retains the caller snapshot.
Returns and exception landing pads restore the previous root scope; every
generated return also restores function depth. Native i64 variants count toward
that depth because dynamic list equality can invoke user callbacks.

Functions and module callers using optimized `enumerate`/`zip` index loops are
excluded from this new path because their extra source lists need a separate
rooting proof. Existing module-loop collection retains its iterator roots.
Deeper calls and callbacks without a rooted direct caller defer collection:
their suspended frames still contain unenumerated registers. Regions continue
to reclaim proven frame-local allocations. The new collector path covers
conditional retention that defeats region ownership, as measured by
`retained_lists_in_fn` in the memory-growth ratchet. Setting
`PYIB_DISABLE_NEW_OPTIMIZATIONS=1` retains the module-only collector behavior.

### When it runs

```c
pyib_gc_threshold = min(INT32_MAX, max(4096, 2 * live));
```

Work is amortised against allocation, not time. `pyib_gc_allocated` counts
allocation units since the last collection — see invariant 3. Array constructors
charge every descriptor, including recycled rows, plus one unit per 4 KiB of
owned buffer storage. Views charge only their descriptor. At the minimum
threshold, this brings multi-megabyte temporaries to a safepoint after roughly
16 MiB of buffer allocations, allowing freed pages to be reused rather than
accumulating thousands of large buffers. Array charges saturate below
`INT32_MAX`; allocation still never runs collection inside a runtime kernel.
List constructors count recycled rows as well as fresh rows: reusing an id
still allocates element buffers.
Counting only fresh list rows makes the watermark grow between collections
even when the live list set is bounded. Other tables retain their existing
fresh-row counters; broadening that policy remains separate work.

`PYIB_GC_STRESS=1` collects at every safepoint. The suite runs under it so small
programs still exercise mark and sweep.

`pyib_gc_disabled` is set when a root push cannot grow its stack. Refusing to
collect is the safe failure; dropping a root would free something live.

### Mark

`mark_value(marks, value, tag)` switches on the tag. One bitmap per sweepable
table, carved from a reusable scratch buffer and cleared each collection:

```
lists  dicts  sets  arrays  strings  slots  objects  ranges  complexes  exceptions  generators
```

Two cases are not "walk the elements":

- **arrays** hold a dense C buffer, not pyib values. Nothing to recurse into.
  What is marked instead is the `base` link — a view shares its base's buffer and
  owns nothing, so a swept base leaves a live view reading freed memory.
  `pyib_array_bases` is read directly.
- **sets** are walked by slot, holes included, because that is where members
  live. A negative tag is the empty/dummy marker.

The buffer grows geometrically as table high-water sizes grow. It retains at
most twice the required bitmap bytes (with a 128-byte initial allocation) until
process exit. Steady-state collection performs no scratch allocation. If growth
fails, collection is skipped without sweeping or clearing allocation debt; the
old buffer remains available for a later retry.

Container tag columns are scanned in 32-element SIMD blocks. Blocks containing
only numbers, booleans, None or set holes skip their payloads; a reference only
triggers a scalar walk of its own block. INT's tag is 18, so the old test
`tag >= RANGE` alone did **not** skip integer columns. Mixed-block walks also
skip unset object slots and set holes before reading their uninitialized
payloads. Scalar roots bypass integer handle conversion, including NaN and
infinity. See PERF.md, finding 29, for measurements and reproduction commands.

`tests/fuzz_gc.py` tests scan boundaries, retention, cycles, every swept table,
row reuse, and failed scratch growth, normally and under GC stress. With
`PYIB_SANITIZE=1` it also poisons hole/unset payloads and checks ASan, UBSan and
floating-to-integer conversions. It runs with the differential suite's other
fuzz harnesses and can run independently of the Rust/LLVM compiler.

## The pool

`runtime/pool.h` / `runtime/pool.c`. Size classes for small blocks.

```
PYIB_POOL_GRAIN   16      /* class width */
PYIB_POOL_CLASSES 16
PYIB_POOL_MAX     256     /* above this, straight to malloc */
PYIB_POOL_CHUNK   65536
```

- Fast paths are `static inline` in the header on purpose: an allocation is a
  load, a branch and a store, and a cross-TU call costs about as much as the
  work. Bitcode linking would inline it, but the archive fallback exists.
- Chunks are never returned to the process.
- `pyib_pool_free` takes the size — see invariant 6.

## Procedure: adding a table that must be reclaimed

1. Columns, plus a `gens` column and a free-list head. Pick a column that is
   dead while the row is free to thread the list through.
2. `*_release(double packed)`: free buffers, NULL the liveness column, bump the
   generation, push the row.
3. Bump `pyib_gc_allocated` in the fresh-row path. **Invariant 3.**
4. `runtime/regions.c` — a case in `pyib_release` for the tag.
5. `runtime/collect.c` — a bitmap field, a `mark_value` arm, a sweep loop, and
   the alloc/check/free of the bitmap in `collect`.
6. `src/ir/escape.rs` if the value can hold or alias others.
7. A ratchet shape in `tests/memory_growth.py`.

The array table is the fullest worked example; follow `runtime/arrays.c`. For a
table the *generated module* owns, where steps 2 to 5 land in
`src/compiler/exceptions.rs` and `runtime/collect.c` instead, the exception
table is the worked example and `generators.rs` the one it copied. The
**range** table is the smallest, and it is the whole procedure in about forty
lines of `runtime/containers.c` — a `gens` column, a `links` column doubling as
the free list and the liveness flag, a release, a region arm, a `mark_value`
arm, a sweep loop and one ratchet shape. Read that one first.

## Verifying a change

```bash
cargo test -- --test-threads=1     # shared runtime tables; must be single-threaded
python3.12 tests/run_compare.py    # a reclamation bug that frees something live shows up here
python3.12 tests/memory_growth.py  # the ratchet: twenty-three shapes, per-iteration ceilings
PYIB_GC_STRESS=1 python3.12 tests/run_compare.py
```

Under sanitizers, for anything touching aliasing:

```bash
CFLAGS="-fsanitize=address,undefined" python3.12 tests/fuzz_numpy_arrays.py
```

Why the sanitized run matters: a base freed under a live view returns whatever
the allocator left behind, which is usually still the right number. ASan reports
it; a green differential suite does not.

`tests/memory_growth.py` holds per-shape byte-per-iteration ceilings in
`CEILINGS_WITH_REGIONS`, and `tests/reclaimed_intermediates.py` is the
correctness half of the same work: every shape whose allocation is now released
early, printed rather than counted, so a release that came too soon shows as a
wrong string rather than as a number nobody reads. A ceiling is roughly 2x the measured rate. Update it
only with a measurement, and record the counts you measured at.

## Known limits

Four of these are leaks that grow without bound. They are in *The open leaks*
above, with the measurement, because nothing else here does.

- **Nested function loops defer collection.** Function collection currently
  requires one active frame and a rooted direct module caller. Dynamic calls,
  generator steps, optimized `enumerate`/`zip` frames, and headers with hidden
  live SSA values remain excluded.
  Layer 0 still reclaims allocations whose region ownership can be proved.
- **A frame left by an exception leaks its region.** Deliberate: the alternative
  unbalances every other frame's mark.
- **`dict` is the most expensive shape at 14.5 B/iter** — nine table columns and
  six buffers. `list` is 5.3. Both are within ceiling and both are module-level
  shapes, so they are collector-bound rather than leaking.
- **Generation wrap** after 2^21 reuses of a single row.
- **A module-level loop whose header carries more than its block parameters gets
  no safepoint.** The check refuses rather than guessing.
- **Widgets are not swept** and they leak — see *The open leaks* #4.

## Where the history is

Removed from this file: a 457-line staging list of finished work and a section
of resolved open questions. The reasoning behind each landed piece is in
`DESIGN.md` and in the commit bodies. Open work is in `TODO.md`.
