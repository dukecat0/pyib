# Memory reclamation

Reference for the memory system. Facts, file pointers, invariants, procedures.

For *why* the design is this shape, see `DESIGN.md` — *Memory: regions, not a
collector*. This file is what it does now and how to change it safely.

## Status

- Three layers built, all on the IR path. There is no other path; the emitter
  was removed.
- Every table recycles its rows.
- No known unbounded leak.
- Goal, met: `peak memory = peak live data + garbage in the current region chain`.
  A program that retains data still grows. That is correct.

Measured now by `tests/memory_growth.py`, bytes per iteration for a loop that
allocates and drops one value, at 50k through 1.6M iterations:

| shape | B/iter | ceiling |
|---|---|---|
| `string` | 0.8 | 5.0 |
| `list` | 4.7 | 10.0 |
| `dict` | 13.5 | 30.0 |
| `list_in_call` | 0.0 | 5.0 |
| `list_in_fn` | 0.0 | 5.0 |
| `string_in_call` | 0.0 | 5.0 |
| `dict_in_call` | 0.0 | 5.0 |
| `object_in_call` | 0.6 | 5.0 |
| `generator_in_loop` | 0.0 | 5.0 |
| `abandoned_generators` | 0.0 | 5.0 |

The `_in_call` / `_in_fn` shapes are function-scoped and reach 0.0 — layer 0
alone. The first three are module-level, which only the collector reaches, and
they are non-zero because collection is triggered by allocation volume, so a
bounded amount of garbage is always in flight. `PYIB_GC_STRESS=1` takes them to
~0.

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
| generators | frames from emitted code | yes | — | yes |
| widgets (tkinter) | `runtime/tcl.c` | yes | — | no |
| exceptions | module-owned columns | no | no | traced only |

Exceptions are traced but never swept: the table has no free list. They are
marked so a `__cause__` cycle terminates.

Release entry points, all taking a **packed** id:

```
pyib_str_release   pyib_list_release   pyib_dict_release   pyib_object_release
pyib_slots_release pyib_set_release    pyib_array_release
```

## Layer 0 — regions

`runtime/regions.c`. API in `runtime/pyib_rt.h`:

```c
int32_t pyib_region_enter(void);              /* returns a mark */
void    pyib_region_track(double id, int32_t tag);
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
```

Plus registrations for the exception columns and generator frames. `os.environ`
is registered by pointer to the internal global holding its index, because it
is not in the module globals table.

### Where a safepoint goes

`safepoint_blocks` in `src/compiler/ir_codegen.rs`. **One structural condition:**

- the function must be a **module body**, and
- the loop header's live-across set must be exactly its block parameters
  (checked, not assumed — `live_across_is_only_parameters`).

A loop inside a function gets no safepoint and never collects. That is
deliberate: layer 0 already reclaims that shape.

The reason it must be a module body: regions do not *promote*. An allocation the
analysis cannot prove frame-local is not tracked at all, so it sits in a register
nothing can enumerate. At a module-body loop header no user frame is on the
stack, so the live set is enumerable: module globals, the header's block
parameters, exception state, and instance attribute storage.

### When it runs

```c
pyib_gc_threshold = live > 2048 ? live * 2 : 4096;
```

Work is amortised against allocation, not time. `pyib_gc_allocated` counts rows
handed out since the last collection — see invariant 3.

`PYIB_GC_STRESS=1` collects at every safepoint. The suite runs under it so small
programs still exercise mark and sweep.

`pyib_gc_disabled` is set when a root push cannot grow its stack. Refusing to
collect is the safe failure; dropping a root would free something live.

### Mark

`mark_value(marks, value, tag)` switches on the tag. One bitmap per sweepable
table, allocated per collection:

```
lists  dicts  sets  arrays  strings  slots  objects  exceptions  generators
```

Two cases are not "walk the elements":

- **arrays** hold a dense C buffer, not pyib values. Nothing to recurse into.
  What is marked instead is the `base` link — a view shares its base's buffer and
  owns nothing, so a swept base leaves a live view reading freed memory.
  `pyib_array_bases` is read directly.
- **sets** are walked by slot, holes included, because that is where members
  live. A negative tag is the empty/dummy marker.

If any bitmap allocation fails the collection is skipped. Leaking is the safe
direction.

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

The array table is the most recent worked example; follow `runtime/arrays.c`.

## Verifying a change

```bash
cargo test -- --test-threads=1     # shared runtime tables; must be single-threaded
python3.12 tests/run_compare.py    # a reclamation bug that frees something live shows up here
python3.12 tests/memory_growth.py  # the ratchet: ten shapes, per-iteration ceilings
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
`CEILINGS_WITH_REGIONS`. A ceiling is roughly 2x the measured rate. Update it
only with a measurement, and record the counts you measured at.

## Known limits

- **A loop inside a function never collects.** By design; layer 0 covers it.
- **A frame left by an exception leaks its region.** Deliberate: the alternative
  unbalances every other frame's mark.
- **`dict` is the most expensive shape at 13.5 B/iter** — nine table columns and
  six buffers. `list` is 4.7. Both are within ceiling and both are module-level
  shapes, so they are collector-bound rather than leaking.
- **Generation wrap** after 2^21 reuses of a single row.
- **A module-level loop whose header carries more than its block parameters gets
  no safepoint.** The check refuses rather than guessing.
- **Widgets are not swept.** `runtime/tcl.c` has a free list but no collector
  integration; Tcl holds the real reference.

## Where the history is

Removed from this file: a 457-line staging list of finished work and a section
of resolved open questions. The reasoning behind each landed piece is in
`DESIGN.md` and in the commit bodies. Open work is in `TODO.md`.
