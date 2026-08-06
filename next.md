# Next

Written after the constant-tuple fix (35e5523). Ordered by what the last bug
suggests is worth doing, not by size.

## 1. Guard the operand stack

`push_value_info` does an in-bounds GEP into a `STACK_DEPTH`-element array and
never checks `sp`. Overflowing it is not a trap and not a compile error: the
store lands past the alloca, the value comes back wrong, and the program prints
something plausible. That is how a list literal of 3033 strings turned into a
report about Unicode case tables.

The constant-tuple path no longer touches the stack, but `BUILD_LIST` over
*runtime* values still does — `xs = [f(0), f(1), ...]` with more than 1024 calls
is the same corruption, on both backends. So is deep expression nesting, which
is harder to bound by reading the source.

Two options, and they are not exclusive:

- **Compile-time check.** The emitter walks bytecode with a modelled stack
  (`unit.known_tag_stack` and friends are exactly as deep as `sp`), so a push
  that would exceed `STACK_DEPTH` is knowable while emitting. An `error_at` is
  cheap and turns silence into a message naming the instruction.
- **Size the stack per unit.** CPython's code object carries `co_stacksize`,
  already an upper bound on the depth the unit reaches. `generators.rs:80`
  notes it sizes generator frames to the unit rather than to `STACK_DEPTH`, so
  the machinery to ask that question is present. Sizing every unit that way
  removes the limit instead of reporting it, and shrinks most frames.

The check is worth having even with the sizing, since it is what catches the
sizing being wrong.

## 2. Nested tuple constants

`[(0, "b0"), (1, "b1")]` fails on both paths with `constant type is not
supported`. TODO.md already records this against `validate_const` (the
`container_equality` entry builds nested tuples from variables to dodge it).

Now that `emit_const` builds a tuple by appending rather than by stack
discipline, it recurses without a depth problem — a nested tuple is just an
element whose construction is another append loop. The remaining work is
`validate_const` and whatever the emitter's `const_array_values` does with a
non-scalar element. Worth doing next because a list of pairs is ordinary Python
and the failure is a compile error rather than a wrong answer.

## 3. Run the fuzz harnesses on both paths, separately

`run_compare.py` does propagate a fuzz harness's exit code, so the divergence
was reported and did fail `PYIB_USE_IR=1 python3 tests/run_compare.py`. What it
does not do is run both paths in one invocation: the flag is read from the
environment by the compiler, so seeing an IR-only divergence means remembering
to run the suite twice. Everything that only breaks under the flag is invisible
to whoever runs it once.

Making `run_compare.py` run each test both ways and diff *the two backends
against each other*, not just each against CPython, would say "the IR path
disagrees with the emitter here" directly. That is a stronger statement than
either comparison alone and it is the invariant the IR work is actually
maintaining.

## 4. Re-read the fuzz harness output as a shape, not a count

`fuzz_case.py` prints the first ten mismatches. All ten were consecutive, and
the first one was off by exactly one element — which is what a stack that
stopped advancing looks like, and nothing like what a wrong case table looks
like. Printing the *index* of the first mismatch alongside the count would have
put 1024 on the screen. Cheap change to all four harnesses.
