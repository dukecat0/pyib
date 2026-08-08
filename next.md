# Next

Written after the suite learned to run both backends (previous list: guard the
operand stack, nested tuple constants, run the fuzz harnesses on both paths,
read the harness output as a shape). The first two are done — units are sized to
`co_stacksize` and `validate_const` recurses — and the last two are what this
change is. Ordered by what the last round suggests is worth doing, not by size.

## 1. The compile-time stack check, which is now the missing half

Sizing every unit to `co_stacksize` removed the fixed 1024-slot limit, and with
it the slack. `push_value_info` still does an in-bounds GEP and never checks
`sp`, so where a push past the end used to need a 1024-deep expression it now
needs only a push CPython's model did not predict — one helper pushing a
scratch value, one arm of `SEND` or a generator spill the abstract stacks do not
account for. The frame fits exactly, so being wrong by one is enough, and the
failure is the same silent one as before: the store lands past the alloca and
the program prints something plausible.

The check is cheap and it is the thing that catches the *sizing* being wrong.
`unit.known_tag_stack` is exactly as deep as `sp` while emitting, so comparing
its length against the unit's `stack_size` after each push, with an `error_at`
naming the instruction, turns the whole class into a compile error. Worth doing
before widening the IR path any further, because a lowerer that pushes where the
emitter did not is precisely the shape this would catch.

## 2. Work down the `ir-skip:` list

73 of 88 programs are emitted entirely from the IR, and the suite now proves
the two paths agree on every one of them in a single run. That makes widening
coverage the cheap kind of work: each unit moved onto the IR path is checked
against the emitter by the next `make test`, rather than by remembering to set
a flag. `PYIB_USE_IR=1` prints an `ir-skip:` line per unit that lowered and was
then refused, which is the list.

## 3. A failing fixed test still hides all four fuzzers

`run_compare.py` returns as soon as the fixed tests report a mismatch, so the
harnesses run only on a fully green suite. That is backwards for the ones that
take an argument about scale — a stack or table limit shows up in a fuzzer long
before a hand-written test happens to cross it, and the run that would have
found it is the run where something else was already broken. Running them
regardless and reporting both sets costs nothing but output.

## 4. The suite now takes about twice as long

Every test compiles and runs twice. That is the point, and on this suite it is
still a few minutes — but it is worth knowing before the test count doubles
again. If it becomes a problem the fix is a flag naming which backends to run,
defaulting to both, rather than going back to one path chosen by whoever set an
environment variable.
