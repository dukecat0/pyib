Task 3: Free lists and generation bump, strings first
1. Target Module & Interfaces

Target File / Path: runtime/strings.c, runtime/regions.c
Signatures & Types Needed:
/* An id handed back for reuse. The free list threads through the table's own
 * rows -- a freed row's length column holds the next free index, which is
 * exactly the field nothing may read while the row is dead. */
extern int32_t pyib_string_free_head;   /* -1 when empty */

/* Existing, changed: allocation prefers a recycled row. */
double pyib_str_adopt(char *buffer, int32_t length);
void   pyib_str_release(int32_t id);
2. Implementation Steps

Add pyib_string_free_head, initialised to -1.
In pyib_str_release (which already frees the buffer through str_free and zeroes the row), additionally: increment pyib_string_gens[index], push the index onto the free list, and leave pyib_string_ptrs[index] = NULL.
In pyib_str_adopt, pop from the free list when it is non-empty and reuse that index at its current generation; otherwise take a fresh index from the watermark as today. Return pyib_id_pack(index, generation).
pyib_str_release must remain idempotent and must refuse ids below pyib_string_constant_count, exactly as now.
Update the comment in regions.c that states ids are not reused — it is about to become false for strings.
3. Constraints

pyib_next_string_id remains the watermark for the bounds check and must never decrease.
A released row's generation must be bumped before the index becomes reusable, so that any id still holding the old generation fails the check.
Generation wraps at 2^21. Document that in the header: use-after-free is caught with probability 1 − 2⁻²¹ rather than always, and that is the accepted trade.
Constants (ids below the watermark of interned strings) are never freed and never recycled.
4. Acceptance Criteria

Full suite green on both backends, including PYIB_USE_IR=1 — regions only exist on the IR path, so that run is the one that exercises reuse.
tests/memory_growth.py under PYIB_USE_IR=1: string_in_call drops sharply from ~24 B/iter. Record the new figure; the ceiling in tests/memory_growth.py should then be re-derived rather than left at 40.0.
tests/fuzz_case.py and tests/fuzz_float_repr.py still pass — both allocate heavily through the string table.
Task 4: Extend reuse to lists, dicts and attribute slots
1. Target Module & Interfaces

Target File / Path: runtime/containers.c
Signatures & Types Needed:
extern int32_t pyib_list_free_head;
extern int32_t pyib_dict_free_head;
extern int32_t pyib_slots_free_head;

int32_t pyib_list_new(void);      /* -> now returns a packed id as double */
int32_t pyib_dict_new(void);      /* likewise */
int32_t pyib_slots_new(int32_t count);
2. Implementation Steps

Repeat Task 3's pattern for each of the three tables, reusing the same free-list-through-a-dead-column trick. capacities[id] is the natural link field for lists and dicts; pyib_slot_counts[id] for slots.
Change the three constructors to return a packed double rather than an int32_t index, and update src/runtime_api.rs signatures plus the emitter call sites that currently convert their i32 result with build_unsigned_int_to_float. This removes packing from the emitter rather than duplicating it there.
pyib_list_release, pyib_dict_release and pyib_slots_release bump their generation and push the index.
pyib_*_free_all must not push rows onto the free list, and must not double-free a row already released — check for a null buffer pointer as those functions already do.
3. Constraints

Dicts have nine columns and lists four; every one must be left in the state a fresh row expects before the index is reusable. A row that keeps a stale lengths value will read as a populated container.
Attribute slots are reached from pyib_object_attrs[object_id]; objects themselves are still never released, so a slots row is only recycled when a region releases it.
Keep insertion order semantics intact: reuse changes which index a container gets, never the order of entries within one.
4. Acceptance Criteria

Full suite green on both backends.
tests/memory_growth.py: list_in_call, list_in_fn, dict_in_call and string_in_call all drop. dict_in_call at ~190 B/iter today is the largest residue and the clearest signal that this worked.
All ceilings in CEILINGS_WITH_REGIONS re-derived from the new measurements, with the arithmetic recorded in the comment the way the existing entries do.
Task 5: Prove stale ids are caught
1. Target Module & Interfaces

Target File / Path: tests/fuzz_stale_id.py (new), src/runtime_api.rs (tests module)
Signatures & Types Needed:
# tests/fuzz_stale_id.py -- a harness in the shape of the existing fuzz_*.py:
# it generates its own programs, compiles them with pyib, and reports itself.
# Run by tests/run_compare.py automatically via the fuzz_* glob.
2. Implementation Steps

Add Rust unit tests in src/runtime_api.rs that drive the runtime directly: allocate a string id, release it, allocate again to force reuse, and assert the recycled id differs from the stale one and that the stale one fails pyib_id_index_checked. The existing tests there already call runtime functions through extern "C", so follow that pattern.
Add tests/fuzz_stale_id.py generating programs that build a container inside a function, let the region reclaim it, and allocate again — then confirm the compiled program's output still matches CPython. This is a differential test of correct behaviour under reuse, not of the trap.
Document explicitly, in the harness docstring, that emitted code indexes tables unchecked (emit_id_table_slot), so this harness covers runtime entry points and differential behaviour but cannot catch a stale id used inline by generated code.
3. Constraints

The harness must run under both backends, since only PYIB_USE_IR=1 reclaims.
Keep it fast enough to sit in the default suite — the existing fuzz harnesses run in seconds.
cargo test shares the C runtime's global tables across tests, so these tests must run single-threaded; that is already the project's documented workaround.
4. Acceptance Criteria

cargo test --release -- --test-threads=1 passes with the new tests.
python3.12 tests/run_compare.py reports the new harness alongside the existing four, exit 0.
Task 6: Re-baseline and report
1. Target Module & Interfaces

Target File / Path: tests/memory_growth.py, MEMORY.md, DESIGN.md
Signatures & Types Needed: none — measurement and documentation only.
2. Implementation Steps

Measure each shape's marginal cost at 50k, 100k, 200k, 400k, 800k and 1.6M iterations rather than trusting the harness's three points. The slope only settles past ~800k; the three-point figure lands wherever the table doublings put it, which is what made the old string_in_call ceiling wrong.
Set every ceiling in CEILINGS_WITH_REGIONS from the settled figure with consistent headroom, and record the convergence series in the comment.
Run make compare on an unloaded machine and record the full three-way table. Compare against the pre-Stage-4 baseline: the memory win has to be weighed against whatever the generation check costs.
Update MEMORY.md — Stage 4 is described there as blocked on "an id is a double that every consumer truncates with fptoui, so a generation counter has nowhere to live". That is now resolved and the resolution should be written down: 32 bits of index plus 21 of generation fits under 2^53, so no NaN box was needed.
3. Constraints

Do not raise a ceiling to make a test pass without the arithmetic that justifies it in the comment beside it.
Report the runtime cost honestly even if it is a regression. If the generation check costs more than the memory is worth, that is a result, and this project has reverted work on exactly that basis before.
4. Acceptance Criteria

make test exits 0.
make compare table recorded, with load average noted.
MEMORY.md and DESIGN.md contain no statement that contradicts the shipped behaviour.
Sequencing. 1 → 2 → 3 gates everything: if the checked accessor costs more than a few percent at Task 2, stop and reconsider before touching the other three tables. Tasks 4 and 5 can proceed in parallel once 3 is green. Task 6 is the gate on whether any of it ships.