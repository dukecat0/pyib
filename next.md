# Next

Written after the operand-stack guards landed, both ends. Ordered by what the
last round suggests is worth doing, not by size.

## What the guard turned out to be

Worth recording, because the previous list got it wrong twice. The plan was a
*compile-time* check: the emitter walks bytecode with a modelled stack, so a
push past the end is knowable while emitting. It is not, from either model pyib
has, and both were tried against the suite:

- **The emitter's shadow stacks** (`known_tag_stack` and friends) are linear --
  one entry per `push_value`, whichever branch actually runs. At a merge they
  stand at the sum of the branches rather than at `sp`, so the two arms of
  `a if c else b` leave them one deeper than the runtime stack ever gets. Every
  branching program in the suite reported an overflow, always by exactly the
  number of arms.
- **The specializer's abstract stack** is CFG-correct -- it is a fixpoint over
  per-block in-states -- but it is not depth-faithful, because `meet_state`
  clears the stack whenever two predecessors disagree about its depth. Over a
  module body it drifts to several times `co_stacksize`: 28 slots where the
  frame is 7.

So the guard is a runtime compare against the frame's capacity, in
`emit_stack_guard`, the same trade `pyib_id_index` already makes for table
reads. It cost nothing measurable: `.text` for `fib` and `benchmark_n_queens`
is **byte-identical** with and without it, because `sp` is an alloca that
mem2reg promotes, so in straight-line code the compare folds to a constant and
the branch is gone before the back end sees it. What survives is exactly the
two units where `sp` lives in a heap frame rather than an alloca -- generators
and `yield from` -- which is where the corruption actually happened
historically. A check that disappears wherever it can be proven unnecessary and
stays wherever it cannot is a better outcome than the compile-time version
would have been.

`pop` is guarded too, by the same compare: `emit_stack_guard` takes the *slot*
an access is about to use rather than `sp`, so `0 - 1` read as unsigned lands
above any capacity and one unsigned test covers both ends. It costs the same as
the push guard, which is to say nothing measurable -- `.text` is unchanged for
both benchmarks, and both guards survive in the same two binaries (`generators`,
`yield_from`), the frames that outlive the call that made them.

## 1. The NaN box, because stage 4 is behind it

Regions now cover lists, tuples, strings and dicts, frames *and* loops. Every
function-scoped shape in the harness gives memory back:

| shape | emitter | IR |
|---|---|---|
| `list_in_call`, `list_in_fn` | 152.1 B/iter | **0.0** |
| `string_in_call` | 129.9 B/iter | **6.6** |
| `dict_in_call` | 596.0 B/iter | **212.1** |

Everything left is the id *tables*: buffers are freed, rows are not, because
ids are not reused. That is stage 4, and **it is blocked on the NaN box**. The
generation counter needs 14 bits inside the id, and without the box an id is a
plain `double` every consumer truncates with `fptoui` -- packing a generation in
means masking at **49 conversion sites across 10 emitter files**, all of which
the box rewrites anyway. Doing stage 4 first is doing it twice.

So the highest-value next move for memory is the NaN box itself, which
DESIGN.md already wants for its own reasons and which was once started and
backed out. After it: free lists, generations, and these numbers go to zero.

Reuse without generations is separable and would work today -- but it trades
away what makes `pyib_id_index`'s range check mean anything, since a dense
recycled id space makes almost any stale id look valid. Worth doing
deliberately if the residues start to matter first; not worth doing quietly.

Smaller, and worth doing whenever:

- **Objects**, the last untracked allocation. Their class and attribute columns
  are defined by the *generated module*, so `regions.c` has nothing to call --
  it needs the extern-plus-definition plumbing the exception columns use.
- **The emitter path still leaks**, deliberately: the analysis lives on the IR.
  Nothing makes the two disagree about what a program *prints*, which is what
  the suite compares, and the memory harness measures them separately.

Worth keeping in view: the module-level shapes (`list` 152, `dict` 444, `string`
49) cannot be reclaimed by any region, because a module-level binding is a
global. They are the collector's, and they are why stage 5 exists. A change that
moves those numbers is freeing something live.

## 2. Why the analysis needed hardening first (kept as the argument)

Stages 1 and 2 are done, and the question stage 2 raised is now settled by
measurement rather than by argument. **Build regions first**, as MEMORY.md
staged them.

Stage 2 found that a module-level binding is a global, so no region rollback
reclaims one, and pyib's own test corpus is 85% module-level allocations -- which
made Layer 0 look nearly worthless. It is not: the test corpus is *scripts*,
because that is what a test is. Real library code is the other way round.
Counting allocations by scope in the `PYIB_EMIT_IR` report:

Measured with the *hardened* analysis, and with call results no longer counted
as allocation sites -- the figures first written here (95.7%, 53% reclaimable)
came from the version with three holes in it and are superseded:

| corpus | allocation sites | function-scoped | reclaimable by rollback alone |
|---|---|---|---|
| `platformdirs` 4.2.0 | 14 | **12 (85.7%)** | 7 (50.0%) |
| `tests/` | 635 | 94 (14.8%) | 52 (8.2%) |

So regions reclaim half of what a real library allocates and almost nothing a
test script does. Reproduce with `PYIB_EMIT_IR=1`, then split the
`; <unit> allocates N` lines on whether the unit name ends in `:<module>`.

The reclaimable share is also a floor rather than a ceiling: a `returned` value
is a *promotion into the caller's region* rather than a leak, and a call
*result* is conservatively treated as owned elsewhere when it is often this
frame's to free. Both are the interprocedural step, and both move the number up.

## 3. The rest of the IR worklist

368 of 380 emittable units and 80 of 90 programs come entirely from the IR, and
the suite proves the two paths agree on every one in a single run.

Both entries that "read like the lowerer's stack model being wrong" have been
run down, and neither was:

- `class_attr_slots:<module>` **was a real lowerer bug**, and not about stacks.
  `function_names` collected the bare name of every unit, methods included, so a
  module-level `total` beside a `Wide.total` method resolved to a pending callee,
  pushed nothing, and let the next instruction pop the loop's iterator. Fixed by
  excluding nested units; the error was three steps from its cause, which is why
  it looked like arity.
- `class_values:pick` was **the missing feature wearing a bad message**. A class
  name becomes a pending callee, which is right for `Cat(...)` and leaves
  `return Cat` with nothing to pop. `pop` now names it, so the unit sits with
  the five below it instead of at the top of this list as a suspected bug.

What is left, from `PYIB_EMIT_IR=1` over the corpus:

- **A callee that is a value** (6 units, counting `pick`). The largest group and
  a real feature: `class_values` picks a class at import time and calls it,
  which is the shape `platformdirs` uses at its front door.
- **A handler's depth counts stack slots the IR does not have** (4 units) -- a
  comprehension inside a call, where the exception table's depth is in CPython's
  terms and the IR has no operand stack to count.
- **`.args`/`__cause__` read on a receiver that may be an Exception** (2 units).
  The only one where better *tags* are the fix rather than an emitter helper:
  `emit_dynamic_load_attr` branches Path against instance and would trap on an
  exception, and the join is `Top` only because `except E as e` stores `None` to
  `e` in its cleanup.

## 4. A failing fixed test still hides all four fuzzers

`run_compare.py` returns as soon as the fixed tests report a mismatch, so the
harnesses run only on a fully green suite. That is backwards for the ones that
take an argument about scale -- a stack or table limit shows up in a fuzzer long
before a hand-written test happens to cross it, and the run that would have
found it is the run where something else was already broken. Running them
regardless and reporting both sets costs nothing but output.

## 5. The suite now takes about twice as long

Every test compiles and runs twice. That is the point, and on this suite it is
still a few minutes -- but it is worth knowing before the test count doubles
again. If it becomes a problem the fix is a flag naming which backends to run,
defaulting to both, rather than going back to one path chosen by whoever set an
environment variable.
