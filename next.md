# Next

Written after the NaN box was built, measured and reverted, and the Int/Float
split landed on the pair instead. The sections below are the ones still worth
keeping: one argument that settled how the stack guard works, and a short
account of everything the earlier list predicted that has since landed
differently or not at all.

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


## Closed since this was written

Everything the old list predicted has since landed, differently or not at all:

- **The NaN box** was built, measured and reverted — +46-86% on tight numeric
  code — and the Int/Float split landed on the `{double, i32}` pair instead.
  `next.md`'s conclusion from that round, that stage 4 stayed blocked because "a
  generation counter has nowhere to live" in a `double`, was a misdiagnosis: an
  id is 32 bits of index under 21 of generation, both exact under 2^53, and the
  three columns that store an id whole were widened to `double` for exactly
  that. MEMORY.md's *Generations* section has the full account.
- **The analysis-hardening prerequisite for regions** landed, and regions and id
  reuse (MEMORY.md stages 0-4) with it — the module-level shapes are the only
  ones that still need the collector, and the memory ceilings are re-derived
  from a six-point measurement in `tests/memory_growth.py`.
- **The IR worklist** is closed: the emitter dispatch loop is gone and every
  unit lowers and verifies, so there are no "not lowered" units to work down
  (the `imports_stubbed` helpers `parse` and `describe` remain stubbed by
  design). The two entries that "read like the lowerer's stack model being
  wrong" were a real lowerer bug and a missing feature, both fixed.
- **A failing fixed test hiding the fuzzers** is fixed: `run_compare.py` runs
  the harnesses regardless and reports both sets, so a red suite no longer
  loses the very fuzzers that would have caught the failure first.
- **Running every test twice** is gone with the emitter: there is one backend
  now, so the suite runs once.
