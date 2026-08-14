# Worklist

Ten tasks, in dependency order, each standalone: assume the reader has no
context beyond the repository. Supersedes `task.md`, whose Tasks 3–6 are folded
in here — Task 3 there landed for strings only, and Tasks 4–6 never landed at
all.

**Read this first.** `MEMORY.md` line 504 states that stage 4 is *"Done, for the
four tables the runtime owns: strings, lists, dicts and attribute slots."* That
is true for strings and false for the other three. Every table has a free list
and recycles rows, but only `strings.c` bumps a generation on release, so
`pyib_id_index_checked` compares `0 != 0` for lists, dicts and slots and passes.
Reuse is live; the check that makes reuse safe is inert for three of four
tables. Tasks 1–2 close that, and nothing else here should start before they do.

How to run things:

```bash
cargo build --release && cargo test --release
python3.12 tests/run_compare.py          # the differential suite, both backends
PYIB_USE_IR=1 python3.12 tests/memory_growth.py
```

Builds and tests run under WSL on this machine; a native Windows `cargo build`
is broken (`TODO.md:1237`).

---

## P0 — shipped correctness holes

### Task 1: Bump the generation when a list, dict or slots row is released — Done

**1. Target Module & Interfaces**
- Target File / Path: `runtime/containers.c`
- Signatures & Types Needed:
```c
/* Already declared in runtime/pyib_id.h -- nothing new to add:
 *   extern uint32_t *pyib_list_gens;
 *   extern uint32_t *pyib_dict_gens;
 *   extern uint32_t *pyib_slot_gens;
 *   #define PYIB_ID_GEN_MASK (((uint64_t)1 << 21) - 1)
 *
 * The three release functions to change, with their current signatures:
 */
void pyib_list_release(double packed);    /* containers.c:484 */
void pyib_dict_release(double packed);    /* containers.c:790 */
void pyib_slots_release(double packed);   /* containers.c:954 */
```

**2. Implementation Requirements**
1. Each of the three functions carries a placeholder comment — `"Task 3 bumps
   the generation here"` at `containers.c:501`, `:818` and `:969`. That task
   was scoped to strings and never came back for these. Replace each comment
   with the bump it describes:
   ```c
   pyib_list_gens[id] = (uint32_t)((pyib_list_gens[id] + 1) & PYIB_ID_GEN_MASK);
   ```
   and the `dict` / `slot` equivalents.
2. The bump must happen **before** the index is pushed onto the free list, so
   that no path can hand the row out at the generation it was released under.
3. `runtime/strings.c:215` already does exactly this
   (`pyib_string_gens[id] = (pyib_string_gens[id] + 1) & PYIB_ID_GEN_MASK;`).
   Match it, including the mask.

**3. Constraints & Edge Cases**
- Each release already refuses a row that is *already* free — lists and dicts
  test `capacities[id] == 0`, slots test `count < 0`. Do not disturb those: a
  double release that bumped twice would skip a generation, and one that pushed
  twice would hand one row to two owners.
- Do **not** bump in `pyib_*_free_all`. Those run at teardown, when nothing can
  observe a generation again.
- The generation wraps at 2^21, so a use-after-free is caught with probability
  1 − 2⁻²¹ rather than always. That is the accepted trade and is already
  documented at the top of `runtime/pyib_id.h`; do not re-litigate it here.
- **This task must land in the same commit as Task 2.** On its own it makes slot
  generations non-zero, and `pyib_object_attrs` still truncates them to 32 bits
  — which converts a dormant bug into a trap on every attribute read of a
  recycled instance.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Then confirm the check is no longer inert — add to the `tests` module of
`src/runtime_api.rs`, following the existing `extern "C"` pattern there:

```rust
// Allocate a list, release it, allocate again. The row comes back; the id
// must not. Before the generation bump this assertion failed silently,
// because the recycled row wore the generation the stale id was issued with.
let first = unsafe { pyib_list_new() };
unsafe { pyib_list_release(first) };
let second = unsafe { pyib_list_new() };
assert_eq!(row(first), row(second), "the row is handed out again");
assert_ne!(first, second, "but not under the same id");
```
`cargo test --release -- --test-threads=1` (the C runtime's tables are process
global, which is the project's documented reason for single-threading these).

---

### Task 2: Widen the object table's `attrs` column to a full id — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/objects.rs`, `runtime/containers.c`, `runtime/collect.c`
- Signatures & Types Needed:
```rust
// src/compiler/objects.rs -- these two currently reach the column as i32:
//   objects.rs:104   emit_object_i32_slot(state, unit.object_attrs_ptr, id, "object_attrs_slot")
//   objects.rs:181   emit_object_i32_slot(state, unit.object_attrs_ptr, id, "attrs_slot")
// Both become f64 slots. `emit_object_slots` then returns a FloatValue rather
// than an IntValue, and its callers pass it straight to the slots accessor.
pub(crate) fn emit_object_slots<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    object: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String>;
```
```c
/* runtime/containers.c:929 -- currently truncates a 53-bit id to 32 bits. */
int32_t pyib_slots_new(int32_t count);   /* -> double pyib_slots_new(int32_t count); */
```

**2. Implementation Requirements**
1. `pyib_slots_new` returns `double`. Line 931 currently reads
   `int32_t packed = (int32_t)pyib_id_pack(id, pyib_slot_gens[id]);` — drop the
   cast and return the packed double. Update `src/runtime_api.rs` to declare
   the return as `F64`.
2. In `objects.rs`, both `emit_object_i32_slot` calls on `object_attrs_ptr`
   become f64 slots. `allocate_object` stores the double `pyib_slots_new`
   returned; `emit_object_slots` loads a double and hands it to
   `pyib_slots_index` unchanged.
3. In `emit_grow_id_table` (`src/compiler/lists.rs:1736`), move
   `unit.object_attrs_ptr` from the `i32_tables` group into `ptr_tables`.
   `ptr_tables` is already sized at 8 bytes per entry, which is what an f64
   column needs; leaving it in the 4-byte group under-allocates.
   `object_class_ptr` stays in `i32_tables` — a class index is not an id.
4. `runtime/collect.c` reads the column through `pyib_gc_object_attrs`.
   Change its type from `int32_t *const *` to `double *const *`, and the cast
   inside `pyib_gc_register_objects` with it. `mark_slots` then takes a
   `double`.

**3. Constraints & Edge Cases**
- The same class of bug was already shipped once and fixed: the exception
  table's `messages`/`args` were widened in the emitter while `pyib_rt.h`,
  `print.c` and `strings.c` still read them as `int32_t`, so every message read
  back as the low half of a double's bit pattern — zero — and printed string
  constant 0. Widening a column is a **cross-language ABI change**: every
  declaration and every reader has to move in the same commit.
- `grep -rn 'pyib_object_attrs' runtime/ src/` before you finish. Anything that
  still says `int32_t` is a repeat of that bug.
- Add a `_Static_assert(sizeof(*pyib_object_attrs) == sizeof(double), ...)`
  beside the extern in `pyib_rt.h` if the column is declared there, matching the
  two already guarding `pyib_exc_messages` / `pyib_exc_args`.
- Objects themselves are still never released — only their *storage* is — so
  the object table needs no free list and no generation of its own.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Class-heavy programs are the ones that would break:
```bash
for t in classes inheritance class_attr_slots class_values object_regions benchmark_objects; do
  printf "%-22s " $t
  PYIB_USE_IR=1 ./target/release/pyib tests/$t.py /tmp/$t >/dev/null 2>&1 \
    && diff <(/tmp/$t 2>&1) <(python3.12 tests/$t.py 2>&1) >/dev/null \
    && echo ok || echo DIFFERS
done
```
And with collection forced at every safepoint, which is what actually recycles
slot rows:
```bash
PYIB_GC_STRESS=1 python3.12 tests/run_compare.py
```

---

### Task 3: Audit every remaining integer cast on an id — Done

**1. Target Module & Interfaces**
- Target File / Path: `runtime/*.c`, `runtime/*.h`
- Signatures & Types Needed:
```c
/* The two correct ways to turn an id into a row index. Nothing else is. */
static inline int32_t pyib_id_index_checked(double id, const char *kind,
                                            int32_t live, const uint32_t *gens);
static inline uint32_t pyib_id_index_of(double id);   /* unchecked, internal use */
```

**2. Implementation Requirements**
1. `grep -n '(uint32_t)\|(int32_t)' runtime/*.c runtime/*.h` and classify every
   hit: is the value an **id**, or an ordinary integer?
2. Every id must reach a table through `pyib_id_index_checked` (or
   `pyib_id_index_of` where the caller has already checked). A cast like
   `(double)(uint32_t)id` silently drops the generation and is the shape of the
   bug already fixed in `print.c` and `strings.c`.
3. Ordinary integers — a class code, a list *element* index, a character
   offset, a table capacity — are not ids and must be left alone. Widening one
   of those is its own bug.
4. Where a cast is correct but non-obvious, leave a one-line comment saying
   which kind of value it is, so the next audit is cheaper than this one.

**3. Constraints & Edge Cases**
- `pyib_exc_index` passes `NULL` for its generation column on purpose: the
  exception table never recycles a row, so there is no generation to check.
  That is correct — do not "fix" it.
- `pyib_exc_codes` and `pyib_exc_causes` stay `int32_t`. A class code is not an
  id, and a cause is an exception-table index, which never recycles.
- Compile-time string constants live at generation 0 and their ids are baked
  into the generated module as bare indices. A cast that assumes generation 0
  is right for constants and wrong for everything else; if you find one, make
  the assumption explicit rather than removing the cast.

**4. Verification**
```bash
cargo build --release && cargo test --release
python3.12 tests/run_compare.py && PYIB_GC_STRESS=1 python3.12 tests/run_compare.py
```
Report the classification as a list in the commit message: how many hits, how
many were ids, how many changed. A pass that changes nothing is a fine result
and worth recording as such.

---

## P1 — unblocking the emitter's removal

### Task 4: Translate a handler's CPython depth into an IR stack index — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/lower.rs`
- Signatures & Types Needed:
```rust
/// A callee waiting for its `CALL`, and where it sits relative to the value
/// stack. The height is what makes CPython's stack index recoverable: CPython
/// keeps the `NULL` and the callable on one stack with the values, and this
/// lowerer keeps them on two.
struct PendingCallee {
    callee: Callee,
    /// `stack.len()` when it was pushed.
    value_height: usize,
}

callees: Vec<PendingCallee>,                    // was Vec<Callee>
entry_callees: Vec<Option<Vec<PendingCallee>>>, // per-block save/restore

/// The IR value-stack index CPython would call depth `depth`, or `None` when
/// `depth` lands inside a pending callee's own slots.
fn ir_index_for_depth(
    stack_len: usize,
    callees: &[PendingCallee],
    depth: usize,
) -> Option<usize>;
```

**2. Implementation Requirements**
1. `entry.depth` in an exception table counts **CPython's** stack slots. The IR
   value stack is shallower wherever a call is pending, because the `NULL`
   marker and the callable ride `lowering.callees` instead. `set_handler`
   currently slices `stack[..entry.depth]`, using a CPython index on an IR
   stack. Those two indices differ, and the code has never translated between
   them.
2. Change `callees` to `Vec<PendingCallee>`, recording `stack.len()` at every
   push site (`grep -n 'callees' src/ir/lower.rs` finds all of them — the
   `LOAD_*` handler, `PUSH_NULL`, `LOAD_BUILD_CLASS`). Keep the existing
   `cpython_slots` (`Unresolved` = 1, everything else = 2).
3. Implement `ir_index_for_depth`: for `k` in `0..=stack_len`, compute
   `k + sum(c.callee.cpython_slots() for c in callees if c.value_height <= k)`;
   return the first `k` equal to `depth`, `None` if none matches.
4. In `set_handler`, replace both the overlap check and the slice:
   ```rust
   let Some(k) = ir_index_for_depth(stack.len(), &lowering.callees, entry.depth) else {
       return Err(lowering.refuse(
           at,
           "a handler's depth falls inside a pending call's own stack slots",
       ));
   };
   let args = stack[..k].to_vec();
   ```
   Delete the `entry.depth > stack.len()` refusal — `ir_index_for_depth`
   subsumes it. Keep the `stack.len() + pending < entry.depth` short-model
   refusal with its message.

**3. Constraints & Edge Cases**
- Callees are **not** always below all values: `[x, f(y)]` pushes a value, then
  `NULL, f`. That is why the height is per callee rather than a single total.
  Do not shortcut this to `depth - pending`.
- Worked example, `print([s.upper() for s in ["a","bc"]])`, entry `14 to 58 -> 76 [4]`:
  at the `BUILD_LIST` block the value stack is `[saved_s, iter]` with `print`
  pending at height 0 → `k = 2` because `2 + 2 == 4`. At the `FOR_ITER` body the
  value stack is 4 deep and the same callee is pending → `k = 2` again. Both
  predecessors therefore agree on arity 2, which is what makes the handler
  block well-formed.
- Two blocks covered by one entry must compute the **same** `k`, since it
  becomes the handler block's parameter arity. If they disagree, the verifier
  will say so; treat that as a bug in the height bookkeeping.
- Do **not** touch `src/ir/verify.rs`. The arity rule and the "catches, but
  nothing reaches it" reachability rule both stay. Do **not** materialise the
  pending `NULL`/callable as values on the value stack — they are not values,
  and every consumer (escape analysis, tag lattice, verifier, codegen) would
  then need to know to skip them.
- The refusal must remain reachable. This task narrows it; it does not remove
  it.

**4. Verification**
```bash
for t in comprehensions os_path_more string_iteration strings_utf8; do
  PYIB_USE_IR=1 PYIB_EMIT_IR=1 ./target/release/pyib tests/$t.py /tmp/$t >/dev/null 2>&1
  echo "$t: $(grep -c 'not lowered' /tmp/$t.ir) refusals"
done
```
All four must be `0`. `python3.12 tests/run_compare.py` must be green — the
emitter is still present, so the two backends checking each other is the real
test here. Land Task 5 with this one.

---

### Task 5: Add a test that raises inside a comprehension inside a call — Done

**1. Target Module & Interfaces**
- Target File / Path: `tests/comprehension_raises.py` (new)
- Signatures & Types Needed: none — a test program, compared against CPython by
  `tests/run_compare.py`, which picks up `tests/*.py` automatically.

**2. Implementation Requirements**
1. Write a program that raises **inside** a comprehension that is itself an
   argument to a call, and then reads the comprehension's variable afterwards:
   ```python
   xs = ["1", "x", "3"]
   s = "outer"
   try:
       print([int(v) for v in xs])
   except ValueError:
       print("caught", s)
   ```
2. Cover the shapes the handler actually has to restore: the comprehension
   variable shadowing an outer name of the same name, a comprehension over a
   non-empty list where the raise happens on a middle element, and a nested
   call around the comprehension.
3. Follow the house style of the neighbouring tests: a comment at the top
   saying what the file is for and why each case is there, not just what it
   does.

**3. Constraints & Edge Cases**
- Nothing in the corpus raises inside a comprehension today. That is why both
  the emitter's landing-pad fudge (it sets `sp` to a depth its own stack never
  had) and the IR's untranslated slice went unnoticed for so long.
- If the emitter and the IR disagree on this test, **the emitter is the one
  that is wrong**. Say so and stop rather than making the IR match it.
- CPython is the oracle. Do not encode pyib's current output as expected.

**4. Verification**
```bash
python3.12 tests/comprehension_raises.py            # the oracle
python3.12 tests/run_compare.py                     # both backends vs CPython
```

---

### Task 6: Route every unit through the IR and delete the dispatch loop — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/entry.rs`, `src/compiler/instruction.rs` (delete),
  `src/compiler/stack.rs` (delete), `src/compiler.rs`, `tests/run_compare.py`,
  `tests/memory_growth.py`
- Signatures & Types Needed:
```rust
// src/compiler/entry.rs:929 -- the fallback chain collapses from three
// outcomes to two:
//
//   before: try_emit_from_ir -> emit_code_unit -> stub | fatal
//   after:  try_emit_from_ir                    -> stub | fatal
//
// `try_emit_from_ir` returns Ok(false) on refusal; the reason must reach the
// stub, so it needs to carry one out rather than dropping it into `skipped`.
```

**2. Implementation Requirements**
1. **Gate on coverage.** Confirm every program lowers with no refusals except
   `helper:parse` and `helper:describe` in `tests/imports_stubbed/`, which fail
   on both paths today and are legitimately stubbed. If anything else refuses,
   stop and report rather than deleting.
2. Delete the `emit_code_unit` call in `entry.rs` and route an IR refusal
   straight to `emit_unsupported_stub`, preserving the module-body-is-fatal rule
   and the `strict_units` behaviour exactly.
3. Delete the `PYIB_USE_IR` read (`entry.rs:857`) and every branch on it;
   `ir::Program::lower` becomes unconditional.
4. Delete `src/compiler/instruction.rs` (595 lines) and `src/compiler/stack.rs`
   (282), remove their `mod` lines, and fix the fallout until the build is clean
   with no new warnings.
5. `tests/run_compare.py`: collapse `BACKENDS` to one entry. Keep the CPython
   comparison and keep the `PYIB_GC_STRESS=1` re-run. Delete `backend_env`'s
   `PYIB_USE_IR` filtering and the "the backends disagree with each other"
   branch.
6. `tests/memory_growth.py`: `CEILINGS_WITH_REGIONS` becomes the only ceiling
   table; delete the `os.environ.get("PYIB_USE_IR")` switch. Keep the emitter
   figures in a comment — they are the "nothing is reclaimed" baseline and the
   only record of it once the path is gone.

**3. Constraints & Edge Cases**
- Do **not** touch the codegen helpers — `lists.rs`, `dicts.rs`, `objects.rs`,
  `exceptions.rs`, `strings.rs`, `calls.rs`, `ops.rs`, `iteration.rs` — or the
  scratch-`UnitState` operand-stack shim. The IR path calls into all of them,
  41 push/pop sites in `ir_codegen.rs` alone. Unwinding that shim is a separate,
  much larger job.
- Do **not** delete `specialize.rs`. The IR path reads `spec.integer_ops`, and
  without it the 2^53 overflow trap silently stops firing.
- This retires the strongest signal the suite has: two independently derived
  backends disagreeing with each other, which is what caught the `across_a_loop`
  region miscompile. After this, CPython is the only oracle. That is the cost of
  the task, and it is why Tasks 4–5 must be green first.
- Deletion and refactoring in one commit is how a regression hides. Delete only.

**4. Verification**
```bash
cargo build --release 2>&1 | grep -c warning     # no new warnings
cargo test --release && python3.12 tests/run_compare.py
./target/release/pyib tests/imports_stubbed/main.py /tmp/is 2>&1 | grep "could not be lowered" -A3
wc -l src/compiler/*.rs src/ir/*.rs | tail -1     # record the delta
```
`DESIGN.md`'s *Projected size* table is what that last number should be compared
against.

---

## P2 — guards, tests and the record

### Task 7: Bring the module-owned columns under a checked declaration

**1. Target Module & Interfaces**
- Target File / Path: `src/runtime_api.rs`, `runtime/pyib_rt.h`, `src/compiler/entry.rs`
- Signatures & Types Needed:
```rust
// `runtime_api!` already expands one list into both the emitter's declarations
// and an `extern "C"` block, so a signature present on one side and missing or
// mistyped on the other is a *link error* during `cargo build`. That guard
// covers functions. It does not cover the three columns the generated module
// defines and the runtime reads:
//
//   pyib_exc_messages : double *
//   pyib_exc_args     : double *
//   pyib_object_attrs : double *   (after Task 2)
//
// Extend the macro, or add a parallel table, so these get the same treatment.
```

**2. Implementation Requirements**
1. Add a declaration table for module-owned *columns* alongside `RUNTIME_API`,
   carrying the element type of each. The emitter reads it when it creates the
   globals; the runtime header is generated from or checked against it.
2. Remove the two `_Static_assert`s in `pyib_rt.h` once the generated check
   subsumes them, or keep them and note they are now belt and braces.
3. `pyib_gc_register_objects` and `pyib_gc_register_exceptions` take
   `const void *` and cast inside `collect.c`, which erases the type a second
   time. Give them typed parameters so a width change fails to compile.

**3. Constraints & Edge Cases**
- This exists because a real bug shipped: `53cfd2d` widened
  `pyib_exc_messages`/`args` in the emitter and updated `collect.c` but not
  `print.c` or `strings.c`, and nothing failed to build. The test for this task
  is whether that mistake would now be caught at compile time — check by making
  it deliberately and confirming the build breaks.
- Do not change any column's actual width here. This task is the guard only.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Then deliberately mistype one column's element type and confirm the build fails
with a message that names the column. Revert.

---

### Task 8: Prove a stale id is caught

**1. Target Module & Interfaces**
- Target File / Path: `src/runtime_api.rs` (tests module), `tests/fuzz_stale_id.py` (new)
- Signatures & Types Needed:
```python
# tests/fuzz_stale_id.py -- a harness shaped like the existing fuzz_*.py: it
# generates its own programs, compiles them with pyib, runs them, and reports
# itself. `tests/run_compare.py` picks it up through the fuzz_* glob and runs
# it once per backend.
```

**2. Implementation Requirements**
1. Rust unit tests in `src/runtime_api.rs` that drive the runtime directly, one
   per recycling table: allocate, release, allocate again, and assert the row is
   reused, the id is not, and the stale id fails `pyib_id_index_checked`. The
   existing tests there already call runtime functions through `extern "C"`;
   follow that pattern.
2. `tests/fuzz_stale_id.py`: generate programs that build a container inside a
   function, let the region reclaim it, allocate again, and confirm output still
   matches CPython. This is a differential test of correct behaviour *under*
   reuse, not a test of the trap.
3. State plainly in the harness docstring that generated code indexes tables
   unchecked through `emit_id_table_slot`, so this covers runtime entry points
   and differential behaviour but cannot catch a stale id used inline by
   emitted code.

**3. Constraints & Edge Cases**
- Before Task 1 these tests pass vacuously, because the generation never
  changes. Do not write them first and conclude the check works.
- Only the IR path reclaims, so the harness must run under both backends and
  say which one exercised what.
- `cargo test` shares the C runtime's global tables across tests, so these must
  run single-threaded — the project's existing workaround.
- Keep it fast enough for the default suite; the existing fuzz harnesses finish
  in seconds.

**4. Verification**
```bash
cargo test --release -- --test-threads=1
python3.12 tests/run_compare.py     # reports the new harness alongside the four
```

---

### Task 9: Re-baseline the ceilings and reconcile the documents

**1. Target Module & Interfaces**
- Target File / Path: `tests/memory_growth.py`, `MEMORY.md`, `DESIGN.md`, `next.md`
- Signatures & Types Needed: none — measurement and prose.

**2. Implementation Requirements**
1. Measure each shape at 50k, 100k, 200k, 400k, 800k and 1.6M iterations rather
   than trusting the harness's three points. The slope only settles past ~800k;
   a three-point figure lands wherever the table doublings put it, which is what
   made an earlier `string_in_call` ceiling wrong.
2. Re-derive every entry in `CEILINGS_WITH_REGIONS` from the settled figure with
   consistent headroom, and record the convergence series in the comment beside
   it, the way the existing entries do.
3. Fix the statements that contradict the shipped compiler:
   - `MEMORY.md:504` claims stage 4 is done for four tables. After Task 1 that
     becomes true; until then it is false. Make the text match whichever is the
     case when you write it.
   - `MEMORY.md` still argues an id "only ever needed to stay inside an
     `int32_t`" — the rationale for a 24-bit-index/7-bit-generation layout that
     `runtime/pyib_id.h` deliberately replaced with 32+21. One of the two has to
     go; keep the one that describes the code, and keep a short note of why the
     other was abandoned.
   - `next.md` §1 (the NaN box) and §2 (why the analysis needed hardening) are
     superseded; §3's IR worklist is partly closed; §5 becomes moot after Task 6.
     Prune what is done and keep what is still an argument.
4. Run `make compare` on an unloaded machine and record the three-way table with
   the load average noted.

**3. Constraints & Edge Cases**
- Do not raise a ceiling to make a test pass without the arithmetic that
  justifies it in the comment beside it.
- Report the runtime cost honestly even if it is a regression. This project has
  reverted work on exactly that basis before — the NaN box was built, measured
  at +46–86%, and backed out.
- The harness's peak-RSS measurement has a floor: it used to read the forking
  interpreter's own RSS (~11MB) for any program smaller than that, so shapes
  that behaved perfectly reported three identical peaks and a slope of 0.0. It
  goes through `/usr/bin/time` now and fails outright when every peak sits under
  the floor. Any figure in the documents predating that fix is a lower bound on
  the leak and an upper bound on the win; re-measure rather than copying.

**4. Verification**
```bash
make test                              # exits 0
make compare                           # table recorded, load average noted
```
No statement in `MEMORY.md`, `DESIGN.md` or `next.md` contradicts the shipped
behaviour. Grep for the phrases you changed to be sure there is not a second
copy elsewhere.

---

### Task 10: Run the fuzz harnesses even when a fixed test fails

**1. Target Module & Interfaces**
- Target File / Path: `tests/run_compare.py`
- Signatures & Types Needed:
```python
def main() -> int:
    # Currently returns 1 as soon as the fixed tests report a mismatch, so the
    # four fuzz harnesses and the memory harness only ever run on a fully green
    # suite. Both sets should run, and both should be reported, with the exit
    # code reflecting either failing.
```

**2. Implementation Requirements**
1. Run the harnesses regardless of whether the fixed tests passed. Report both
   sets, and exit non-zero if either failed.
2. Keep the fixed-test failure output exactly where it is in the output — the
   harness section goes after it, not instead of it.

**3. Constraints & Edge Cases**
- This is backwards precisely for the harnesses that make an argument about
  *scale*: a stack or table limit shows up in a fuzzer long before a
  hand-written test happens to cross it, and the run that would have found it is
  the run where something else was already broken.
- Do not make a harness failure quieter than a fixed-test failure. Both are
  failures.

**4. Verification**
```bash
python3.12 tests/run_compare.py                       # green: unchanged output shape
```
Then break one fixed test deliberately, confirm the harnesses still run and
report, and that the exit code is 1. Revert.

---

## P3 — language features, unrelated to the above

Open items in `TODO.md`, listed for completeness. None of them blocks anything
here, and none should be started before P0 is closed.

| item | `TODO.md` |
|---|---|
| Runtime error messages — type guards and unsupported paths | `:59` |
| More list methods — `insert`, `remove`, `clear`, `extend`, `pop(index)` | `:323` |
| Slice assignment (`STORE_SLICE`) | `:401` |
| Keyword and default arguments for user functions and builtins | `:407` |
| Fix or document the Windows build (`llvm-sys` under MSVC) | `:1237` |
| Differential fuzzing — generate small random programs | `:1255` |

---

## Sequencing

```
Task 1 ─┬─> Task 3 ──> Task 8
Task 2 ─┘                 ▲
                          │
Task 4 ──> Task 5 ──> Task 6 ──> Task 9
                          │
Task 7 ───────────────────┘
```

- **Tasks 1 and 2 are one commit.** Task 1 alone makes slot generations
  non-zero while Task 2's column still truncates them, which turns a dormant
  bug into a trap on every recycled instance.
- Task 3 immediately after, while the id encoding is fresh.
- Tasks 4 and 5 are one commit. Task 6 is gated on them being green **with the
  emitter still present** — that differential run is the only independent check
  those new lowerings will ever get.
- Task 8 is meaningless before Task 1 and should be written after it.
- Task 9 last of the P2 group: measure and document once, after the behaviour
  has stopped moving.
- Task 7 and Task 10 are independent and can go at any point.
