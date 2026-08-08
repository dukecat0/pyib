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

## 1. Work down the `ir-skip:` list

73 of 88 programs are emitted entirely from the IR, and the suite now proves the
two paths agree on every one of them in a single run. That makes widening
coverage the cheap kind of work: each unit moved onto the IR path is checked
against the emitter by the next `make test`. `PYIB_USE_IR=1` prints an
`ir-skip:` line per unit that lowered and was then refused, which is the list.

## 2. A failing fixed test still hides all four fuzzers

`run_compare.py` returns as soon as the fixed tests report a mismatch, so the
harnesses run only on a fully green suite. That is backwards for the ones that
take an argument about scale -- a stack or table limit shows up in a fuzzer long
before a hand-written test happens to cross it, and the run that would have
found it is the run where something else was already broken. Running them
regardless and reporting both sets costs nothing but output.

## 3. The suite now takes about twice as long

Every test compiles and runs twice. That is the point, and on this suite it is
still a few minutes -- but it is worth knowing before the test count doubles
again. If it becomes a problem the fix is a flag naming which backends to run,
defaulting to both, rather than going back to one path chosen by whoever set an
environment variable.
