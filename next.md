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

## 1. Regions (MEMORY.md stage 3) — decided, and why

Stages 1 and 2 are done, and the question stage 2 raised is now settled by
measurement rather than by argument. **Build regions first**, as MEMORY.md
staged them.

Stage 2 found that a module-level binding is a global, so no region rollback
reclaims one, and pyib's own test corpus is 85% module-level allocations -- which
made Layer 0 look nearly worthless. It is not: the test corpus is *scripts*,
because that is what a test is. Real library code is the other way round.
Counting allocations by scope in the `PYIB_EMIT_IR` report:

| corpus | function-scoped | module-scoped |
|---|---|---|
| `platformdirs` 4.2.0 | **45 (95.7%)** | 2 (4.3%) |
| `tests/` | 149 (14.9%) | 849 (85.1%) |

So regions reclaim almost everything a real library allocates and almost nothing
a test script does. Reproduce with `PYIB_EMIT_IR=1`, then split the
`; <unit> allocates N` lines on whether the unit ends in `:<module>`.

**And the reclaimable share is larger than it first reads.** Of the 20
platformdirs allocations that escape a function frame, **19 are `returned`** --
which under this design is not a leak but a *promotion into the caller's
region*, where the caller's own `RegionExit` reclaims it. Only two allocations
in the whole library are genuinely stuck without a collector. The report says
"escapes the frame" because that is the intraprocedural truth; reading it as
"leaks" would understate regions considerably.

What to watch when it lands: `list_in_fn` in the memory harness should go to
zero and the module-level `list` beside it should not move. A change that moves
both is reclaiming something it should not.

## 2. The rest of the IR worklist

367 of 380 emittable units and 79 of 89 programs now come entirely from the IR,
and the suite proves the two paths agree on every one of them in a single run.
Class bodies no longer count against that: neither path emits one, so they are
`Lowered::Skipped` rather than refusals, which took the list from 62 entries to
11. What is left, from `PYIB_EMIT_IR=1` over the corpus:

- **The lowerer's operand stack underflowed** (`class_values:pick`) and **a
  block entered with 1 value on one path and 0 on another**
  (`class_attr_slots:<module>`). One unit each, and neither reads like a missing
  feature -- they read like the lowerer's own stack model being wrong somewhere.
  Worth taking first for that reason: a wrong stack model is the thing most
  likely to be silently wrong *elsewhere* too, in a unit that happened to lower.
- **The callee is a value, which needs an indirect call** (5 units). The largest
  group and a real feature: `class_values` picks a class at import time and
  calls it, which is the shape `platformdirs` uses at its front door.
- **A handler's depth counts stack slots the IR does not have** (4 units) -- a
  comprehension inside a call, where the exception table's depth is in CPython's
  terms and the IR has no operand stack to count.
- **`.args`/`__cause__` read on a receiver that may be an Exception** (2 units).
  The only one where better *tags* are the fix rather than an emitter helper:
  `emit_dynamic_load_attr` branches Path against instance and would trap on an
  exception, and the join is `Top` only because `except E as e` stores `None` to
  `e` in its cleanup.

## 3. A failing fixed test still hides all four fuzzers

`run_compare.py` returns as soon as the fixed tests report a mismatch, so the
harnesses run only on a fully green suite. That is backwards for the ones that
take an argument about scale -- a stack or table limit shows up in a fuzzer long
before a hand-written test happens to cross it, and the run that would have
found it is the run where something else was already broken. Running them
regardless and reporting both sets costs nothing but output.

## 4. The suite now takes about twice as long

Every test compiles and runs twice. That is the point, and on this suite it is
still a few minutes -- but it is worth knowing before the test count doubles
again. If it becomes a problem the fix is a flag naming which backends to run,
defaulting to both, rather than going back to one path chosen by whoever set an
environment variable.
