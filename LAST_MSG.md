Floor is 8. The key finding: **exceptions and generators have *zero* solo gain** — 63 and 40 mentions but no unit is blocked only by them, so neither pays off alone. The value is in a long tail of small items:

| blocked by this alone | units |
|---|---|
| `LOAD_BUILD_CLASS` | 4 |
| `varargs` | 4 |
| `CONTAINS_OP` | 3 |
| `KW_NAMES`, `RAISE_VARARGS`, `UNPACK_EX` | 2 each |
| `UNPACK_SEQUENCE`, `IS_OP`, `BINARY_SLICE` | 1 each |

That's ~20 units across nine cheap items. Let me check what the emitter does for the biggest few.

Let me do the cheapest high-value three: `LOAD_BUILD_CLASS` (4), `CONTAINS_OP` (3), `IS_OP` (1).

The arm landed in the wrong match — there are two `COMPARE_OP` sites. Let me check.

Builds. Now codegen must route `is`/`in` to their own emitters rather than `emit_compare_op`.

Done. Both paths green, 95 unit tests, four pre-existing warnings.

| | before | after |
|---|---|---|
| units lowered | 226 | **235** |
| emitted from the IR | 197 | **200** |
| programs fully on the IR path | 33 | **36 of 84** |

## Why I didn't do exceptions

The scan gave a result worth stating plainly: **exceptions are mentioned by 63 blocked units and generators by 40 — and both unlock exactly zero on their own.** Not one unit is blocked *only* by them.

They're the two largest entries in the mention column and the two emptiest in the solo column. Doing either alone would move the number not at all. What was actually left was a tail of nine items worth 1–4 units each, ~20 in total.

That's the same reading error I made two turns ago, one column over. The mention column answers *"how many units would still be blocked"*; the solo column answers *"how many would be freed"*. Only the second is a return on the work — and I'd been about to recommend exceptions on the strength of the wrong one.

## What landed

`LOAD_BUILD_CLASS` (4), `in`/`not in` (3), `is`/`is not` (1).

- `is` and `in` aren't orderings, so they keep their own emitters (`emit_is_op`, `emit_contains_op`). The oparg carries the negation, which is how `is not` and `not in` reach the same two.
- `LOAD_BUILD_CLASS` goes through the **callee stack**, not the value stack — otherwise the `PUSH_NULL` before every class definition is left stranded beneath it, since the matching `CALL` removes only one entry. The class was already resolved at compile time, so all that remains is a placeholder for the `STORE_NAME` that follows.

One process note: my first edit inserted the `IS_OP` arm into the wrong `match` — there are two `COMPARE_OP` sites, one in `lower_inst` and one in the blocker scan. The compiler caught it immediately (`cannot find value 'lowering'`), but it's a reminder that these two matches need to stay in step and a mis-targeted patch will silently land in the wrong one if the error happens to compile.

## What's genuinely left

The refusals are now almost entirely three things:

- **generators** — 9 refusals now (`with_args`, `twice`, `running`, `pair`, `outer`), 40 units mention them. DESIGN.md schedules this as Stage 3 (`degen`), a lowering *pass* rather than opcodes.
- **globals typed `Top`** (~13: `append`, `count`, `upper`, `sort`, `keys`…) — needs interprocedural type info about module globals.
- **`'os' has no module-global storage`** (8) — imports and stdlib namespaces.

The remaining solo tail is `varargs` (4), `KW_NAMES` (2), `RAISE_VARARGS` (2), `UNPACK_EX` (2) — another ~10 units of cheap work.

Of the structural three, **global type inference** is probably the best value: it's ~13 units, it's a pass over the IR (the kind of thing the lattice already does), and unlike exceptions and generators it compounds with everything already built rather than needing new IR shapes.

Still uncommitted: nine pieces plus four test files.