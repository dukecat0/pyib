# Worklist

Thirteen tasks, in dependency order, each standalone: assume the reader has no
context beyond the repository. Supersedes the previous worklist, whose nine
tasks all landed — the unguarded-check traps, `repr` escaping, object sweeping,
two of the three collector roots, the widened interprocedural reclamation,
keyword arguments for builtins, a builtin `open()`, newline translation, and
calling a function held as a value.

**Read this first.** Two shapes produce a *wrong answer with no error and exit
0*, which is the failure mode this compiler has consistently treated as the one
it refuses to have. Both are Tasks 1 and 2, and both were found by probing rather
than by a test, because no test covers them:

```python
xs = [0] * 3
print(xs, len(xs))          # CPython: [0, 0, 0] 3      pyib: 0.0 1

class C:
    def __init__(self, v): self.v = v
    def __str__(self):      return "cee"
    def __eq__(self, o):    return self.v == o.v
print(C(1))                 # CPython: cee              pyib: 0.0
print(C(1) == C(1))         # CPython: True             pyib: False
```

`0.0` is the value's raw payload — a list id, or an object id — reaching the
printer with nothing that knows what to do with it.

**And read this second.** A list built by `.append()` — which is how almost
every Python list is built — carries no element type, so indexing one yields
`Top`, so the escape analysis cannot see the allocations made from it, so the
region system never frees them. The same loop over a literal-built list peaks at
**2.0 MB** and over an append-built one at **663 MB**. That is Task 11, it is a
small change in `src/ir/tags.rs`, and it should go first.

The two have the same shape, which is worth naming: the compiler is correct
about what it can see, and nothing made it look. The missing bounds checks were
invisible because every test that exercised one also used exceptions; the leak
was invisible because every benchmark was too small for 663 MB to show.

How to run things:

```bash
cargo build --release && cargo test --release
python3.12 tests/run_compare.py          # the differential suite, 107 programs
python3.12 tests/memory_growth.py        # the allocation ratchet
make compare-mem                         # CPython vs pyib vs Codon, peak RSS
```

Builds and tests run under WSL on this machine; a native Windows `cargo build`
is broken (`TODO.md:1237`). Run `git` from Windows, not WSL — the checkout is
CRLF and WSL's git reports every line of every file as changed.

---

## P0 — silent failures

Task 11 is numbered last and belongs first. It was found after the rest, by
writing a benchmark large enough to notice — which is the point of it.

### Task 11: Give a list built by `.append()` an element type ✅ DONE

**Outcome, and it differs from what this task predicted.** Three things were
wrong in the spec below, all found by doing it:

1. **`Inst::ListAppend` is not `xs.append(v)`.** It is the list-comprehension
   opcode. An explicit `.append()` is a `CallMethod`, so the fix went there.
2. **A monotonic `widen` was poisoning the result.** Even with the element type
   propagating, a pass that ran before it settled widened the subscript to
   `Top`, and `Top.join(Str)` is `Top` — permanently. The `Subscript` arm now
   contributes nothing when the element type is unknown, letting a later pass
   widen up from `Bottom`. `Bottom` and `Top` are the same answer to codegen
   (`known_tag_of` maps both to `None`), so this costs nothing.
3. **The soundness hole was worse than described.** Clearing the element type on
   a call had to cover *globals* as well as locals, and had to record `Top`
   rather than remove the entry — `LoadGlobal` falls back to the whole-program
   element join, which is built from stores and cannot see a callee appending
   through a parameter. Without that, module-level code kept the stale answer.

**Results.** The pre-existing miscompile is fixed: `xs = ["a"]; mutate(xs);
print(xs[1] + 1)` printed `a`, now prints `6`. The append-built loop went from
**4 allocation sites and 665 MB to 7 sites and 180 MB** — landing exactly on the
second leak's floor, as predicted.

**`tests/benchmark_dataset.py` did not move**, and the reason is worth carrying
forward: its list is a *parameter* (`parse_records(names, count)`), and element
types do not cross a parameter boundary at all. That is the follow-up — the
whole-program parameter fixpoint carries a tag per parameter but no element tag.
Doing it needs the same care as point 3 above, because a parameter's element
type is only as good as every caller's.

`tests/list_element_types.py` is the regression test, with the miscompile and
the shapes that must *not* keep an element type.

---

### The original specification

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/tags.rs`
- Signatures & Types Needed:
```rust
// tags.rs:720 -- the whole bug. `ListExtend` (tags.rs:715) propagates the
// element type; `append` does nothing at all, so a list built the way almost
// every Python list is built has no element type:
Inst::ListAppend { .. } => {}

// The mechanism already exists and already works. This is the map it fills:
let mut list_elems: HashMap<ValueId, Tag> = HashMap::new();   // tags.rs:407
```

**2. Implementation Requirements**
1. `ListAppend { list, value }` joins the appended value's tag into the list's
   element type, the way `ListExtend` takes the source's. A list appended with a
   `Str` is a list of `Str`; one appended with a `Str` on one path and an `Int`
   on another widens to `Top`.
2. It must be a **join, not a replace**. `ListExtend` replaces, which is
   correct there because it takes an already-settled element type from another
   sequence; a sequence of individual appends has to widen across all of them.
3. The element type has to reach the local as well as the value, the way
   `SetSubscript` (tags.rs:703) clears both. `local_of` maps a value to the
   local holding it.
4. `list_elems.clear()` at tags.rs:458 restarts the map each pass of the
   fixpoint, so a join within a pass converges without extra machinery.

**3. Constraints & Edge Cases**
- **This is a memory bug, not a tag-precision nicety.** The chain: `append`
  leaves the element type unknown → `xs[i]` is `Top` → a `+` or `.split()` on
  it is `Top` → `escape::allocates()` recognises neither (it keys on the result
  being a heap tag) → the region system never tracks them → they are never
  freed. Measured on `tests/benchmark_dataset.py`, the *same loop* over a
  literal-built list against an append-built one:

  | list built by | element tag at `xs[i]` | allocation sites seen | peak RSS |
  |---|---|---|---|
  | `["a", "b", "c"]` | `Str` | 3 | **2.0 MB** |
  | `.append()` in a loop | `Top` | 1 | **663 MB** |

  Same work, same iteration count, 330x the memory.
- Widening to `Top` must stay sound in the *other* direction: nothing may
  conclude an element is a `Str` when a later append made it something else.
  The join is what guarantees that; a replace would not.
- Do not attempt to fix this by making `allocates()` treat `Top` as a heap tag.
  That would track allocations that are not allocations, and hand the region
  system ids that are numbers.
- A dict has the same shape (`dict_elems` does not exist) and a `.append()` on a
  list held in an attribute or a global is the same question one level out.
  Neither is in scope here — do the direct case, measure, and propose the rest
  separately if the numbers justify it.
- **A second, independent leak sits behind this one.** With list indexing
  removed entirely, the same loop still peaks at 180 MB rather than going flat:
  `record.split(":")` builds a list *and two strings*, and releasing the list
  frees its row and buffers but not its elements. That is the collector's job
  and the collector only runs at module-body safepoints. Expect this task to
  take the benchmark from 663 MB to roughly 180 MB, not to 2 MB, and say so in
  the commit message rather than reporting a partial win as a whole one.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
`tests/benchmark_dataset.py` exists for this. It is a 20M-record group-by sized
so that Codon's ~17 ms startup floor is under 2% of the run — at 100 ms it was
15%, with a run-to-run spread wider than any difference worth reporting.

Before:

| | time | peak RSS |
|---|---|---|
| CPython 3.12 | 2.77 s | 10.5 MB |
| pyib | 1.19 s | **663.7 MB** |
| Codon | 0.95 s | 13.1 MB |

```bash
./target/release/pyib tests/benchmark_dataset.py /tmp/ds && \
  /usr/bin/time -f 'peak=%MKB' /tmp/ds
PYIB_EMIT_IR=1 ./target/release/pyib tests/benchmark_dataset.py /tmp/ds >/dev/null
grep 'parse_records allocates' /tmp/ds.ir    # 1 today; must rise
```
The allocation-site count is the direct signal and the one to quote — peak RSS
is downstream of it and moves for other reasons too.

---

### The wrong-answer pair

### Task 1: Make the sequence-repetition guard fire ✅ DONE

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/ops.rs`, `src/compiler/stack.rs`, `src/compiler/ir_codegen.rs`
- Signatures & Types Needed:
```rust
// ops.rs:219 -- the guard already exists, and its comment already describes
// exactly the bug that is shipping. It refuses `list * int` because the numeric
// path below would apply `fmul` to the *id*:
if matches!(symbol, "*" | "*=") {
    for side in [lhs, rhs] {
        let kind = match known_tag_of(side) {
            Some(TAG_LIST) => "list",
            Some(TAG_TUPLE) => "tuple",
            Some(TAG_STRING) => "str",
            _ => continue,          // <-- falls through when the tag is unknown
        };
        return Err(...);
    }
}

// stack.rs:25 -- where a pushed value's known tag comes from. It is read off the
// LLVM constant, not off the lattice:
let known_tag = value.tag().get_zero_extended_constant();
```

**2. Implementation Requirements**
1. **First, find where the tag is lost.** The lattice knows the operand is a
   list — `PYIB_EMIT_IR=1` on `xs = [0] * 3` prints `%1 = [%0] ; List` — but
   `known_tag_of` sees `None`, so the guard's `_ => continue` arm falls through
   to `build_float_mul` on the id. Two candidates, and it is worth confirming
   which before changing anything:
   - `push_value` (`stack.rs:15`) derives the tag from the tag operand being an
     LLVM *constant*. A list whose tag arrives through a phi or a load is not
     one, even though the lattice settled it.
   - The `Bin` arm (`ir_codegen.rs:1924`) pushes with `push_value` rather than
     with a tag-carrying push, so the lattice's answer never reaches the stack.
   The likely fix is to push the lattice tag the way the `CallMethod` and
   `CallStdlib` arms already pass `tagged_by` — but confirm the diagnosis first
   and say in the commit message which it was.
2. Whatever the cause, the guard must fire for `[0] * 3` at module level and
   inside a function, for a list, a tuple and a string on either side.
3. A tag the lattice genuinely cannot settle must **trap at runtime** rather than
   multiply the id. Task 1 of the previous worklist established the pattern:
   where a compile-time refusal is impossible, emit the check and call
   `emit_trap`. A wrong answer is the one outcome that is not acceptable here.

**3. Constraints & Edge Cases**
- `"ab" * 2` works today and must keep working — the string path builds a real
  repetition. Only the list and tuple arms refuse.
- Do not implement list repetition as part of this task. The guard's message
  already tells the user to build the sequence with a loop or a comprehension,
  and turning a silent wrong answer into an honest refusal is the whole job.
  Implementing it is a fine follow-up and a different commit.
- The comment at `ops.rs:212` records that `[None] * 5` came back as a
  one-element list and the `xs[i] = ...` after it wrote past the end — a wrong
  answer followed by a segfault. That is still reachable; the guard stopped
  covering it when module bodies moved to the IR path.
- `len([0] * 3)` returning `1` is the same bug seen from the other end: `0.0` is
  read back as a list id and the length of row 0 is 1. Do not fix `len`.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
```bash
printf 'xs = [0] * 3\nprint(xs)\n' > /tmp/m.py
./target/release/pyib /tmp/m.py /tmp/m 2>&1 | tail -1     # must refuse, naming 'list * int'
printf 'def f(n):\n    return [0] * n\nprint(f(3))\n' > /tmp/m2.py
./target/release/pyib /tmp/m2.py /tmp/m2 2>&1 | tail -1   # must refuse or trap, never print 0.0
```
Add `tests/sequence_repetition.py` covering the shapes that *do* work (`"ab"*2`,
and a loop-built list) so the refusal's neighbours stay tested.

**5. Completion Notes (2026-08-15)**
- Root cause confirmed: `ir_codegen.rs` Bin arm used `push_value` (reads LLVM
  constant tag only) instead of `tagged_by(lhs, tags, lhs_id)` (includes lattice
  tag). Fixed to propagate lattice tag through the Bin arm.
- Guard at `ops.rs:219` fires for `list * int` and `tuple * int` when the tag
  is known at compile time. String repetition (`"ab" * 2`, `s * 3`) kept working.
- Runtime dispatch at `ops.rs:355` traps for list/tuple when neither tag is known
  at compile time, and does string repetition for strings.
- Const tuple repetition (`(1, 2) * 3`) compiles because CPython pre-folds it
  to `RETURN_CONST (1, 2, 1, 2, 1, 2)` — no `BINARY_OP` exists to catch.
  Non-const tuple repetition (`t * n` where t is a variable) is correctly refused.
- Added `pyib_str_repeat` in `runtime/strings.c`, `emit_runtime_repeat` in
  `heap_strings.rs`, and FFI declaration in `runtime_api.rs`.
- All 164 unit tests pass. Differential suite: `sequence_repetition.py` passes.
  9 pre-existing failures unchanged (benchmark_dict/float, comprehensions,
  function_values, object_regions, stdlib_stubs, string_01/strings_format/utf8).

---

### Task 2: Dispatch `__str__`, `__repr__`, `__eq__` and `__len__` ✅ DONE

**Outcome.** All four land, in `src/compiler/dunder.rs`, and the shape is worth
recording because the spec below only half-anticipated it.

Two of the four **cannot be decided at the call site**. `print([a, b])` renders
its elements inside `runtime/print.c` and `[a] == [b]` recurses into
`pyib_deep_equal`, both with the emitter long gone. So the module emits two
dispatch functions — one returning an instance's rendered text, one comparing
two instances — and registers them with the runtime before any module body runs,
the way the exception tables already were. `__len__` needs none of that: nothing
ever asks for the length of an element it is walking, so it dispatches at the
call site.

Three things the spec missed, each found by a failing test:

1. **`str(x)` and f-strings needed it too**, not just `print`. Both route
   through `emit_to_string`, which refused `TAG_OBJECT` outright — so the fix
   belongs there, reaching the *same* dispatch function the printer holds, or
   `str(a)` and `print(a)` could disagree.
2. **`can_stringify` had to learn about instances**, or the refusal fired in
   `can_emit` before emission was reached.
3. **The lattice cannot always prove it.** A loop variable over a list of
   instances arrives as `Bottom`, because element types do not cross a *block
   parameter* — `list_elems` is not propagated along edges. Rather than chase
   that, `pyib_str_of` gained a `TAG_OBJECT` arm calling the same dispatcher, so
   the runtime covers what the lattice cannot prove. Both paths reach one
   function, which is what stops them drifting.

**Not done, deliberately**, exactly as the spec said to leave it: the arithmetic
dunders (`__add__`, `__lt__`, …). Same mechanism, much larger surface, and worth
proposing on its own now that the dispatch machinery exists.

**Residual precision gap worth its own task:** element types do not survive a
block parameter, so `for x in xs` loses what `xs` was known to hold. The runtime
fallback makes that correct but not *fast* — every such `str(x)` is a call
rather than a direct dispatch. Propagating `list_elems` across edges in
`src/ir/tags.rs` is the fix.

`tests/dunder_methods.py` covers all four directly, inside lists, tuples, dicts,
nested containers, through a function parameter, and over a loop variable.

---

### The original specification

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/printing.rs`, `src/compiler/ops.rs`, `src/compiler/objects.rs`
- Signatures & Types Needed:
```rust
// objects.rs:1048 -- the machinery to reuse. A method call on an instance is
// already a runtime switch over the classes that implement the name, because
// `Tag::Object` deliberately does not track *which* class:
pub(crate) fn emit_method_call<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, name: &str,
    args: &[StackValueInfo<'ctx>], kw_names: Option<&[String]>,
) -> Result<(), String>;

// The candidate list it dispatches over, which is what a dunder lookup needs:
state.member_implementations(name, false)
```
```c
/* runtime/print.c and runtime/equal.c have no PYIB_TAG_OBJECT case at all --
 * grep for it and you get nothing. That is why an instance prints as its
 * payload and compares by identity. */
```

**2. Implementation Requirements**
1. Take the four in this order, each independently useful: `__str__`, then
   `__repr__`, then `__eq__`, then `__len__`. Land them separately.
2. `print(x)` where `x` may be an instance emits a dispatch to `__str__` over
   the classes that define one, prints the returned string, and falls back for a
   class that defines none. Inside a container the same applies with `__repr__`,
   which is the `repr` flag `pyib_print_value` already carries.
3. `==` on two instances calls `__eq__` when any class defines one. The rules
   `emit_runtime_equal` documents at `ops.rs:893` stay exactly as they are for
   every other tag — this adds an arm, it does not change the others.
4. `len(x)` on an instance calls `__len__`.
5. There is **no dunder awareness anywhere in the compiler today** — grepping
   for `__str__`, `__repr__`, `__eq__` and `__len__` across `src/` returns one
   comment and no code. Nothing has to be un-picked; this is all new.

**3. Constraints & Edge Cases**
- The dispatch must be a compile-time switch over the classes that define the
  name, exactly as `emit_method_call` does. `Tag::Object` does not carry the
  class, so there is nothing to resolve statically; the object row's class id is
  what selects the case at runtime.
- **A class that defines none of them cannot match CPython and must not
  pretend to.** `print(C())` in CPython is `<__main__.C object at 0x7f...>`,
  which contains an address. Print something honest and stable
  (`<__main__.C object>`), and keep those out of the differential tests —
  the tests cover classes that *do* define the dunder, where matching is exact.
- `__eq__` returning a non-bool is legal Python and its truthiness is what `==`
  yields. Do not assume a bool comes back.
- CPython falls back to identity when `__eq__` is absent, which is what pyib
  does today by comparing payloads — that part is already right and is
  documented at `ops.rs:900`. Keep it as the default case of the switch.
- Do not do the arithmetic dunders (`__add__`, `__lt__`, …) here. They are the
  same mechanism and a much larger surface; get the four above landed and
  tested, then propose the rest as its own task.
- `@property` already works, so the class machinery is sound — this is about
  the call sites that never look for a method, not about classes.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Add `tests/dunder_methods.py` covering, each against CPython: a class with
`__str__` printed directly and inside a list; a class with `__repr__` only
(where `print(x)` uses `__repr__` as CPython does); two instances compared with
`__eq__` both equal and unequal; `__eq__` between different classes; `len()` on
a class with `__len__`; and a class with none of them compared by identity.

---

## P1 — the capability that unblocks the most

### Task 3: Closures and nested `def` — 🟡 HALF DONE (step 2 landed; steps 3–4 open)

> **Landed:** a nested `def` that captures nothing now compiles and runs
> (`tests/nested_functions.py`). Two fixes in `src/ir/lower.rs`:
>
> * `nested_unit_name()` — CPython keys a unit by *qualname*
>   (`outer.<locals>.inner`) while `MAKE_FUNCTION` sees only the bare `inner`.
>   Resolving the bare name against the module named no unit, so the function
>   value carried an index `CallValue`'s switch had no case for. Do **not** fix
>   this in `python_bridge.rs` — `analysis.rs:611 code_object_name` splits the
>   repr on a space and expects a bare name, so qualifying at the bridge breaks
>   `classes.py`, `call_arguments.py` and `string_methods.py`.
> * A `LOAD_FAST` no longer resolves to a module-level function of the same
>   name. A nested `def helper()` (or a parameter named `helper`) shadows the
>   module's `helper`; resolving against the module called the *outer* one,
>   silently. This was a latent wrong answer, not new.
>
> **Still open:** capture. Steps 3 and 4 below are untouched, and a capturing
> nested `def`, a decorator, and `nonlocal` all still refuse at compile time —
> which is the right failure while the cells are missing.

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/lower.rs`, `src/compiler/ir_codegen.rs`
- Signatures & Types Needed:
```rust
// Two refusals, both in lower.rs, and between them they block a large slice of
// ordinary Python:
//   lower.rs:1677  "a code object constant (a nested def) is not lowered to IR yet"
//                  "closures are not supported"
//
// Task 9 of the previous worklist gave a function a value representation
// (`TAG_FUNCTION`, payload = a compile-time function index) and made `CallValue`
// dispatch it through a switch. What is missing is making one that *captures*.
```

**2. Implementation Requirements**
1. Lower a nested `def` as its own unit, the way a method already is, and give
   the enclosing scope a way to name it.
2. A nested function with no free variables needs no capture at all and is the
   case to land first — it is `TAG_FUNCTION` and the existing switch, and it
   already covers `def outer(): def inner(): ...; return inner`.
3. Free variables (`MAKE_CELL`, `LOAD_DEREF`, `STORE_DEREF`, `COPY_FREE_VARS`)
   need a cell per captured binding and a payload that carries both the function
   index and its cells — which is a second payload, so it needs a table row the
   way `csv`'s writer does. Treat it as a second commit, gated on the first.
4. `nonlocal` is the same mechanism seen from the write side and should land
   with the cells, not before.

**3. Constraints & Edge Cases**
- This is the largest task here and the one most likely to want splitting. The
  no-capture case is genuinely useful on its own — decorators that return the
  function unchanged, and `outer()()` — so land it and stop if the cell work
  grows.
- Generator expressions and dict/set comprehensions compile to a nested code
  object, so they are downstream of this. Do not attempt them here; note in the
  commit message which of them start working for free.
- `@property` and `@staticmethod` are *decorator syntax* but are resolved
  structurally rather than by calling anything, which is why `@property` already
  works and general decorators do not. Do not conflate them; Task 7 covers the
  method decorators.
- A closure that captures a value the region system would reclaim is a live
  reference the escape analysis cannot see. `MEMORY.md` records the same hazard
  for generator frames, whose fix was to treat the frame as an escaping store —
  do the same for cells, and say so in `MEMORY.md`.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
python3.12 tests/memory_growth.py
```
Add `tests/nested_functions.py`: a nested def returned and called; one passed to
another function; a decorator that returns its argument unchanged; and — once
cells land — a counter closing over a local, and `nonlocal` writing through one.

---

## P2 — breadth, cheap per item

These four are where a contributor gets fast wins. Each is mostly registry rows
and emitters against machinery that already exists; none needs a design.

### Task 12: A range bound to a variable, and a shadowed builtin ✅ DONE

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/ir_codegen.rs`, `src/compiler/types.rs`, `src/ir/lower.rs`
- Signatures & Types Needed:
```rust
// ir_codegen.rs:559 -- the refusal. A range is only iterable in the block that
// built it, because a range value that crosses an edge carries only its stop:
ir::Inst::GetIter { iterable, .. } => {
    if tags.tag(*iterable) == ir::tags::Tag::Range
        && !block.insts.iter().any(|earlier| {
            matches!(earlier, ir::Inst::MakeRange { dst, .. } if dst == iterable)
        })
    {
        return Err("a range whose bounds were built elsewhere".to_owned());
    }
}
```

**2. Implementation Requirements**
1. **The range.** `TAG_RANGE`'s payload does not carry start and step, so a
   range that crossed a block boundary would silently iterate from 0 by 1 —
   which is why the refusal exists and why it must not simply be deleted. Give a
   range a payload that carries all three, the way every other non-immediate
   value indexes a table, and then let `GetIter` read them wherever the value
   arrived from. The comment above the refusal spells out the failure it is
   guarding against; keep that reasoning in whatever replaces it.
2. **The shadowed builtin.** A local or global named after a builtin makes the
   lowerer produce a malformed block. Both repros are five lines:
   ```python
   nums = range(10)          # "a range whose bounds were built elsewhere"
   total = 0
   for k in nums:
       total = total + k
   print(total)
   ```
   ```python
   sum = 0                   # "bb1 is entered with 1 value(s) on one path and 0 on another"
   for k in range(10):
       sum = sum + k
   print(sum)
   ```
   The second is a lowerer bug, not a missing feature — `DESIGN.md`'s refusal
   table already calls that message "shaped like a lowerer bug". Find where the
   name resolves as a call target on one path and as a binding on the other.
3. Land them separately. They are unrelated; they share this task only because
   the same five-line program hits both.

**3. Constraints & Edge Cases**
- `xs = range(n)` then `for k in xs` is ordinary Python, not a corner. It is why
  two of Codon's thirteen benchmarks refuse (`sum`, `spectral_norm`) and it is
  the single most common shape this compiler turns away.
- Shadowing a builtin (`sum`, `list`, `id`, `max`) is common in scripts and
  legal Python. `scan_list_dict_usage` also reads those names to decide whether
  a program needs the list tables, so check that a shadowed `sum` does not
  additionally turn on machinery the program never uses.
- Do not widen the `GetIter` refusal's *reach* while fixing it. It exists
  because iterating a half-represented range is a wrong answer, and a wrong
  answer is worse than the refusal.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Both repros must run and match CPython. Add `tests/range_binding.py` covering a
range bound to a local, to a global, passed to a function, and one with an
explicit start and step (`range(2, 10, 3)`) bound before use — that last is the
case the refusal was protecting, so it is the one that proves the fix.

---

### Task 13: Run Codon's benchmark suite

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/stdlib.rs`, `src/compiler/ops.rs`,
  `src/compiler/string_methods.rs`, `src/ir/builtins.rs`
- Signatures & Types Needed: none new — this is a campaign against an external
  corpus, not a single change. Its value is the countable target.

**2. Implementation Requirements**

Codon ships thirteen benchmarks at `bench/codon/` in its repository. Measured
against the current compiler, **one of them runs**: `primes`. Unmodified,
*none* of them compiles — every one dies on its first line, `import time` (11 of
13) or `import random` (2 of 13), because they self-time.

The blockers, each verified by compiling the benchmark:

| benchmark | blocker |
|---|---|
| `primes` | — runs, matches CPython |
| `binary_trees` | `**`, `map(fn, xs)`, two-argument `max` — **all done**; runs |
| `mandelbrot` | complex numbers (`complex()`, `0j`, `abs(z)`) — not building |
| `sum`, `spectral_norm` | a range bound to a variable — **Task 12** |
| `fannkuch` | two-argument `max(a, b)` — **done** |
| `word_count` | `str.split()` with no separator (split on whitespace) |
| `float` | `list * int` |
| `chaos`, `go` | `random` |
| `taq` | `statistics` |
| `nbody` | a default argument whose value is a module global |
| `set_partition` | a generator taking keyword arguments |

plus `time.time()` for 11 of them and `sys.argv` for 5 — **both done**.

1. Do the shallow ones, in this order: `time.time()` and `sys.argv` (registry
   rows, and they unblock every benchmark's harness), then `**`, two-argument
   `max`, whitespace `str.split()`, and list repetition.
2. `map(fn, xs)` arrived while running `binary_trees`: it emits a loop that
   dispatches each element through the `CallValue` function switch, collecting
   into a fresh list (not lazy like CPython's, but a list is the shape
   `sum`/`for` consume). `binary_trees` also needed a small adaptation:
   `make_check`'s defaults are *functions* (`make=make_tree, check=check_tree`)
   and pyib records only constant defaults, so they were inlined into the body.
2. `list * int` is currently a deliberate *refusal* (Task 1). Implementing
   repetition replaces that refusal — the guard's own message tells the user to
   build the sequence with a loop, which is the thing to stop saying. Do not
   remove the guard for tuples in the same change unless tuple repetition is
   implemented too.
3. Keep the adapted benchmarks out of `tests/`. They are a coverage probe, not a
   differential corpus: several are slow, and their outputs are floats whose
   digits pyib and CPython need not agree on. A script under `tests/` that
   fetches, adapts and reports is the right shape if this is to be repeatable.

**3. Constraints & Edge Cases**
- **The target is 8 of 13**, not 13. The remaining five need real work: `random`
  and `statistics` are modules, `nbody` needs defaults evaluated from globals
  *and* nested tuple unpacking in a `for` target, and `set_partition` needs
  generators with keyword arguments. Say which of the eight actually landed
  rather than reporting the campaign as done.
- Compiling is not running. Two of the three that compile today
  (`binary_trees`, `spectral_norm`) stub their hot function and exit(1) when it
  is called — a deferred refusal looks like success until the program runs.
  Count only benchmarks that **run and produce CPython's answer**. `binary_trees`
  no longer stubs: it runs (`n=8`) and prints the five report lines CPython
  prints, byte for byte — the sixth is its own elapsed time. The report lines
  diff against CPython with the timing line excluded.
- This corpus is harsher than `tests/`, and deliberately so: it was written for
  a compiler with a full type system and stdlib, by someone with no interest in
  pyib's subset. That is what makes it worth measuring against.
- `**` on integers has to keep the 2^53 trap that every other integer operation
  has, and `2 ** 0.5` is a float. Do not implement it as repeated multiplication.

**4. Verification**
```bash
mkdir -p /tmp/cb && cd /tmp/cb
for f in binary_trees chaos fannkuch float go mandelbrot nbody primes \
         set_partition spectral_norm sum taq word_count; do
  curl -sS -o $f.py https://raw.githubusercontent.com/exaloop/codon/develop/bench/codon/$f.py
done
```
Adapt away `time` and `sys.argv`, then for each: compile, run, and diff against
CPython. Report the count of benchmarks that *run and match*, which is 1 today.

---

### Task 4: The missing builtins ✅ DONE

> `sorted`, `any`, `all`, `round`, `pow`, `divmod`, `enumerate`, `zip`, `repr`,
> `ord`, `chr`, `hex`, `dict()` and `isinstance` all match CPython across
> `tests/builtins_more.py` (115 lines of output). The loops and formats live in
> the new `runtime/builtins.c` rather than in builder calls, so they can be read
> and tested as C.
>
> Three bugs were found closing this out, all worth remembering:
>
> * **`pow` squared the base after the last bit.** Exponentiation by squaring
>   computed one base the loop never multiplied in — the *square* of the largest
>   one it used — so `pow(2, 52)` built 2^64 and tripped the 2^53 guard on a
>   result well inside the range. Squaring only while bits remain also makes the
>   guard exact: every base is then `a**(2**k)` with `2**k <= e`, hence never
>   larger than the answer.
> * **`round(x, n)` rounded twice.** Scaling by `10**n` and rounding half-to-even
>   gave `round(2.675, 2) == 2.68`, because `2.675` is really 2.6749999…  but
>   `2.675 * 100` is *exactly* `267.5`. It now formats to the right number of
>   significant digits and reads the result back, which is what CPython's dtoa
>   does. Do not "simplify" this back to scaling.
> * **`pyib_user_class_bases` was declared a pointer and emitted an array.** That
>   links silently and reads the first two rows as an address; the first
>   `isinstance` needing a transitive base walk segfaulted. `COLUMNS` now carries
>   a `Shape` and `columns_match_the_runtime_header` checks it, so the next one
>   is a failing test instead of a crash.

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/builtins.rs`, `src/compiler/calls.rs`
- Signatures & Types Needed:
```rust
// `Builtin` is the enum of names resolved at the call site, distinct from the
// stdlib registry in `stdlib.rs`. Task 6 of the previous worklist added keyword
// arguments to *registry* calls; these are `Builtin::` and did not get them,
// which is why `sorted(xs, key=len)` still refuses.
```

**2. Implementation Requirements**
1. Verified missing, each checked individually: `sorted`, `round`, `enumerate`,
   `zip`, `isinstance`, `type`, `divmod`, `any`, `all`, `dict()`, `set()`,
   `repr`, `ord`, `chr`, `hex`, `pow`.
2. Verified present, for contrast: `abs`, `min`, `max`, `sum`, `len`, `str`,
   `int`, `float`, `reversed`, `list`, `tuple`, `bool`.
3. Order by how often they appear in ordinary code: `sorted`, `enumerate`,
   `zip`, `any`, `all`, `round`, `isinstance` first; `hex`, `pow`, `ord`, `chr`
   after; `set()` waits for Task 8 and `type()` needs a class object, which is
   its own question — leave both out and say so.
4. `sorted(xs, key=f)` needs a callable argument, so it is downstream of
   Task 3's no-capture case. `sorted(xs)` is not — land that first.

**3. Constraints & Edge Cases**
- `enumerate` and `zip` return iterators in CPython. pyib has no lazy iterator
  outside generators, so returning a list of tuples is the honest shape — and it
  makes `for i, x in enumerate(xs)` behave identically, which is the only thing
  nearly all code does with them. Say so in the emitter's comment, the way
  `csv.reader` does.
- `round` uses banker's rounding in Python 3 (`round(2.5) == 2`). Do not emit
  `llvm.round`, which rounds half away from zero.
- `divmod` returns a tuple and needs `.with_lists()`.
- `isinstance` needs the class as a value, which `TAG_CLASS` already provides
  for user classes; `isinstance(x, int)` needs the *builtin* types as values,
  which is a separate question — support the user-class form and refuse the
  other with a message saying which.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Add `tests/builtins_more.py`. Every one must match CPython exactly, including
`round`'s half-to-even and `sorted`'s stability.

---

### Task 5: String methods and multi-argument `.format()` ✅ DONE

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/string_methods.rs`, `runtime/strings.c`
- Signatures & Types Needed:
```rust
// "{}-{}".format(1, 2) refuses today with "format takes one argument, got 2":
// the emitter substitutes a single `{}` and has no loop over several.
```

**2. Implementation Requirements**
1. Missing methods, verified: `partition`, `rpartition`, `zfill`, `center`,
   `ljust`, `rjust`, `splitlines`, `rsplit`. Add them beside the existing ones;
   the byte-scanning ones belong in `runtime/strings.c` like `split` and `join`.
2. `.format()` with several arguments: substitute each `{}` in turn. Positional
   `{0}` and named `{name}` are separate features — refuse them with a message
   naming which, rather than mis-substituting.
3. `partition` returns a 3-tuple, so `.with_lists()` applies to whatever
   registry-like path it takes.

**3. Constraints & Edge Cases**
- Strings are UTF-8 byte buffers with a separate length. `center`, `ljust`,
  `rjust` and `zfill` pad to a *character* count, not a byte count — use
  `pyib_str_char_count`, not the length field. `tests/strings_utf8.py` compares
  every code point against CPython and is where a byte/character mix-up shows up.
- `splitlines` splits on `\n`, `\r\n` and `\r` and drops the terminator, which is
  not what `split("\n")` does. `runtime/csv.c` already has that exact scan —
  read it rather than reinventing the rules.
- `zfill` puts the pad *after* a leading `+` or `-`. That rule is only in
  CPython's source; port it rather than reasoning from the docstring.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Extend `tests/strings.py` (or add `tests/string_methods_more.py`) with each new
method over: an empty string, a string shorter than the width, one already
longer, and a non-ASCII string where bytes and characters differ.

---

### Task 6: Dict methods ✅ DONE

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/dicts.rs`, `src/ir/builtins.rs`
- Signatures & Types Needed:
```rust
// Verified missing: update, setdefault, pop. `get`, `keys`, `values` and
// `items` exist -- see the DICT table in src/ir/builtins.rs.
```

**2. Implementation Requirements**
1. `update(other)`, `setdefault(k, default)`, `pop(k)` and `pop(k, default)`.
2. `pop` without a default raises `KeyError` on a miss, which under the
   no-exceptions gate becomes a trap — Task 1 of the previous worklist
   established that pattern and `pyib: key not found` is the existing message.
3. `setdefault` returns the existing value on a hit and the default on a miss,
   inserting in the second case only.

**3. Constraints & Edge Cases**
- Insertion order is observable: `update` must append genuinely new keys in the
  other dict's order and leave an existing key where it already sits. The dict
  is nine parallel columns with a probe table (`runtime/containers.c`); reuse
  `pyib_dict_store`, which already gets this right, rather than writing columns
  directly.
- `update` accepts a dict here and nothing else. CPython also takes an iterable
  of pairs and keyword arguments; refuse both with a message naming them.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Extend `tests/dicts.py` with insertion-order checks after `update`, and
`setdefault` on both a hit and a miss.

---

### Task 7: `super()`, `@staticmethod` and `@classmethod`

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/objects.rs`, `src/ir/lower.rs`
- Signatures & Types Needed:
```rust
// Both currently fail. `super()` lowers but the unit is refused and becomes a
// stub that traps at run time; `@staticmethod` fails at compile time with
// "'s' is not a method of any class here".
//
// The MRO is already resolved at compile time -- `resolve_class_bases` and
// `state.resolve_member(class_name, name, ...)` walk it for `__init__` today.
```

**2. Implementation Requirements**
1. `super().m(...)` inside a method of a class whose bases are known resolves to
   the base's implementation at compile time and calls it directly, passing the
   same `self`. The zero-argument form is the only one to support; refuse
   `super(C, self)` with a message.
2. `@staticmethod` binds a function with no `self`; `@classmethod` binds one
   whose first parameter is the class. Both are recognised structurally from the
   decorator name on the method, which is how `@property` already works — read
   that path first, it is the model.
3. Calling a static method on the *class* (`C.s()`) and on an *instance*
   (`C().s()`) must both work.

**3. Constraints & Edge Cases**
- `@property` works today and is resolved structurally rather than by calling
  anything. These two are the same shape. General decorators are Task 3 and are
  a different mechanism — do not build one for the other.
- `classmethod` needs the class as a first argument, which is `TAG_CLASS`, and
  that already exists as a value.
- `super()` in a class with no base, or with a base pyib did not compile, must
  refuse rather than silently calling the class's own method — that would be
  infinite recursion.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Extend `tests/inheritance.py` with `super()` at two levels of depth, and add
static and class methods called both ways.

---

## P3 — a whole missing type

### Task 8: `set` and `frozenset`

**1. Target Module & Interfaces**
- Target File / Path: `runtime/containers.c`, `src/ir/lower.rs`, `src/compiler/`
- Signatures & Types Needed:
```rust
// lower.rs:3011 -- the generic "not lowered" refusal. `BUILD_SET` and `SET_ADD`
// reach it, so there are no set literals, no set comprehensions and no set().
//   "'BUILD_SET' is not lowered to IR yet"
```

**2. Implementation Requirements**
1. A new table in `runtime/containers.c` with its own tag, free list and
   generation column, following the dict's shape — a set is a dict without the
   value column, and `pyib_hash_value` and `pyib_deep_equal` already provide
   the hashing and equality it needs.
2. `BUILD_SET`, `SET_ADD` (set comprehensions), `set()`, and the methods that
   earn their place: `add`, `discard`, `remove`, `in`, `len`, and the operators
   `|`, `&`, `-`.
3. Printing is order-dependent and CPython's set order is unspecified but
   deterministic per build. **Do not try to match it.** Print sorted, or keep
   sets out of printed output in the tests and compare `sorted(s)` instead —
   decide which and say so, because it determines what the tests can assert.

**3. Constraints & Edge Cases**
- This is the largest item here after Task 3, and it is a whole type: a table, a
  tag, hashing, iteration, printing, equality, and the operators. `STDLIB.md`'s
  *Returning something that is not a value* section lists every file a new tag
  touches and which one fails silently.
- `frozenset` is a second tag or a flag on the row; decide before writing the
  table, not after.
- Element order for iteration must at least be stable within one run, or
  `for x in s` is not reproducible and no test can pin it.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
python3.12 tests/memory_growth.py     # a new table must not leak
```
Add `tests/sets.py`. Compare `sorted(s)` rather than `s` wherever output order
would otherwise be asserted.

---

## P4 — finishing started work

### Task 9: Generator frames as collector roots

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/entry.rs`, `runtime/collect.c`
- Signatures & Types Needed:
```rust
// entry.rs:865 -- what is left of the previous worklist's Task 4. `os.environ`
// and argparse were registered; generators were not, so a program containing
// one is never collected at all:
collector_safe: !uses_generators,
```

**2. Implementation Requirements**
1. A generator's frame is two heap buffers the generated module owns
   (`pyib_gen_values`, `pyib_gen_tags`) with a per-generator stack pointer.
   Register them and trace the live frames' `(value, tag)` pairs, the way
   `mark_roots` already walks the module globals.
2. Remove the last term from `collector_safe`, then delete the field and the
   scan that computes it.
3. Update the *Three features are not collected* bullet in `MEMORY.md`, which by
   then names only this one.

**3. Constraints & Edge Cases**
- Trace up to `pyib_gen_sp[id]`, not to the end of the buffer. Above the stack
  pointer are values that are dead but not cleared; marking them is safe but
  leaks, and defeats the point. Say in a comment that the tail is deliberately
  not traced.
- A generator that has finished (`pyib_gen_done`) must not be traced at all.
- The frame's *locals* are below the operand stack in the same buffer and are
  live for as long as the generator is; the layout is in `GeneratorInfo`
  (`src/compiler/types.rs`). Trace both regions, not just the stack.
- This is the task the previous worklist said to stop at if it grew. It did.
  Budget accordingly, and split the registration from the tracing if that helps.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
PYIB_GC_STRESS=1 python3.12 tests/run_compare.py
```
```bash
./target/release/pyib tests/generators.py /tmp/g >/dev/null 2>&1
grep -c '@pyib_gc_safepoint' /tmp/g.ll        # must be > 0, is 0 today
```
Add a generator to `tests/collector_roots.py` holding a value alive across a
module-level loop.

---

## P5 — performance

### Task 10: A native-integer variant of provably-`int` functions

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/entry.rs`, `src/compiler/specialize.rs`, `src/compiler/ir_codegen.rs`, `src/compiler/ops.rs`
- Signatures & Types Needed:
```rust
// entry.rs:590 -- every function has one signature: a `(double, i32)` pair per
// parameter, returning `{ double, i32 }`. The payload is a double whatever the
// tag says, which is the thing this task changes for a subset of functions.
let pair_count = unit.arg_count + usize::from(unit.vararg_name.is_some());
for _ in 0..pair_count {
    params.push(f64_type.into());
    params.push(i32_type.into());
}
let function = module.add_function(&function_name, tagged_type.fn_type(&params, false), None);

// specialize.rs:1145 -- the per-function parameter types are already computed,
// and `AbstractType::Integer` already means "provably a Python int":
pub(crate) fn infer_parameter_types(...) -> HashMap<String, Vec<AbstractType>>;

// specialize.rs:1151 -- and the eligibility set already exists. `refinable`
// excludes module bodies, methods (runtime dispatch on the receiver),
// generators (arguments go into a frame), and `*args` (packed by the caller) --
// which is exactly the set that could not have an i64 variant either.
```

**2. Implementation Requirements**
1. For a `refinable` function whose parameters, locals and return are all
   `AbstractType::Integer`, emit a *second* LLVM function taking and returning
   `i64` instead of `(double, i32)`. Keep the existing tagged function for every
   other caller.
2. A call site whose arguments are all provably `Integer` calls the i64 variant.
   **Recursive calls inside the i64 variant must call the i64 variant**, or the
   win evaporates on exactly the shape that motivates the task.
3. Arithmetic in the i64 variant is `add`/`sub`/`mul`/`icmp`, not `fadd`/`fcmp`.
4. Convert at the boundary only: `sitofp` on the way out to a tagged caller,
   `fptosi` on the way in. The boundary is wherever a value meets a container,
   the runtime, or a non-integer caller.

**3. Constraints & Edge Cases**
- **The 2^53 trap must not move.** pyib traps when integer arithmetic leaves the
  exactly-representable range, and `tests/fuzz_int_overflow.py` pins that at
  "6 trap, 10 match CPython". An i64 variant can represent up to 2^63, so the
  check has to stay at ±2^53 explicitly rather than becoming an i64 overflow
  test — otherwise programs that trap today would silently start succeeding,
  which is a behaviour change disguised as an optimisation.
- **The indirect-call switch must reach the tagged variant.** Task 9 of the
  previous worklist made a function a value dispatched through a switch of
  direct calls; those call sites have no proof about their arguments, so they
  take the tagged function. An i64 variant that the switch could reach would be
  called with garbage.
- The runtime ABI is `double` throughout — `runtime/pyib_rt.h` says so at the
  top, and every table column stores a double payload. Nothing in `runtime/`
  changes; the conversion happens on pyib's side of the call.
- Emitting two copies of a function costs binary size and compile time. Measure
  both, and gate the variant on the function actually being called with integers
  somewhere — a variant nothing calls is pure cost.
- `AbstractType::Number` (an int on one path, a float on another) is **not**
  eligible. Its own doc comment at `specialize.rs:6` explains why it stays
  unboxable. Only `Integer` qualifies.

**4. Verification**

This task exists because of a measurement, and it is only worth landing if it
reproduces one. On this machine, `fib(40)`:

| | time | what it isolates |
|---|---|---|
| C, `long` | 171.7 ms | the native-integer floor |
| Codon | 209.8 ms | |
| C, `double` | 295.7 ms | the double-representation floor |
| pyib today | 296.1 ms | |

pyib is *within noise of hand-written C in the same representation*, which is
the finding that scopes this task: the tag parameter, the result-tag `select`,
the string-concat branch on every `+` and the two range checks per call together
cost approximately nothing, because they are off the critical path. There is no
win available in removing them. The whole 1.72x is `fadd` latency against `add`.

So the bar is: **`fib` moves toward 171.7 ms, or the task is not worth its
disruption and should be reverted.** Report the number either way.

```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
./target/release/pyib tests/fib.py /tmp/fib && hyperfine --warmup 3 -N /tmp/fib
make compare                             # the three-way table, load average noted
```
`tests/fuzz_int_overflow.py` must report exactly what it reports today. Check
binary size and compile time on a class-heavy program as well as on `fib`, since
those pay for the second copy without using it.

Worth knowing before weighting `fib` heavily: Codon's startup floor is 17.5 ms
against pyib's 0.32 ms, so every other benchmark in the corpus is short enough
that startup dominates and pyib wins by 2–8x for reasons that have nothing to do
with this task. `fib` is the only program long enough to measure compute.

---

## P6 — smaller items

Open in `TODO.md`, plus two refusals found while probing. None blocks anything
above.

| item | where |
|---|---|
| Dict comprehensions — `MAP_ADD` is not lowered | `lower.rs:3011` |
| Slice assignment (`STORE_SLICE`) | `TODO.md:401` |
| Runtime error messages — type guards and unsupported paths | `TODO.md:59` |
| Fix or document the Windows build (`llvm-sys` under MSVC) | `TODO.md:1237` |
| Differential fuzzing — generate small random programs | `TODO.md:1255` |
| `**kwargs` on user functions — `'f' has no parameter named 'x'` | probe |
| `generator.throw()` | `lower.rs` refusal |

The `csv` module keeps its own list of what it deliberately does not model, at
the top of `src/compiler/csv_builtins.rs`. Each entry there needs a catchable
exception, a dialect object, or a lazy iterator, so none is a `csv` task; revisit
each when its blocker lands.

---

## Sequencing

```
Task 11                           (smallest, largest effect; do it first)

Task 1 ──> Task 2                 (both are wrong answers; nothing else first)

Task 3 ─┬─> Task 4 (sorted(key=)) (closures unblock callables and comprehensions)
        └─> P5's dict comprehensions

Task 12 ──> Task 13               (12 unblocks 2 of the 13 benchmarks)

Task 4, 5, 6, 7                   (independent of each other; fast wins)

Task 8                            (a whole type; take it alone)
Task 9                            (independent; finishes the collector)
Task 10                           (performance; independent, and optional)
```

- **Task 11 first**, ahead of its own number. It is the smallest change here and
  the largest measured effect — a 330x difference in peak memory on the shape
  every list-building program has — and it needs nothing from anything else.
- **Then Tasks 1 and 2.** They produce wrong output with no signal, and every
  other task's verification runs the suite they hide in. Task 1 is small;
  Task 2 is not, but it is the one a user of classes hits immediately.
- Task 3 is the largest unlock and the most likely to need splitting — the
  no-capture half stands alone and is worth landing on its own.
- **Task 12 before Task 13**, and probably before Tasks 4–7: `xs = range(n)`
  then `for k in xs` is the most common shape this compiler refuses, and it is
  two of the thirteen benchmarks on its own.
- **Task 13 is a campaign, not a change.** Its worth is the countable target —
  1 of 13 running today, 8 reachable — and it is the only task here measured
  against a corpus nobody wrote for pyib. Treat the count as the deliverable and
  the individual features as the means.
- Tasks 4–7 are independent of each other and of Task 3, except
  `sorted(xs, key=f)`, which wants a callable. Any of them is a good first task
  for someone new to the compiler: each is a registry row and an emitter against
  machinery that already works.
- Task 8 wants a clear run: it is a table, a tag, hashing, printing, iteration
  and operators, and `STDLIB.md` lists the files a new tag touches.
- Task 9 is independent of all of it and closes the previous worklist's one
  unfinished item.
- **Task 10 is the only optional one**, and it is last on purpose. It is a
  performance change that touches the calling convention, it is justified by a
  measurement rather than by a bug, and its own verification section says to
  revert it if the number does not move. Do not start it while anything in P0 is
  open: it would be optimising a compiler that still prints `0.0` for a list.
