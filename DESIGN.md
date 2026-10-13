# pyib architecture

A design record and staged roadmap. The current implementation is summarized
below; the target crate split and older measurements remain historical context.
See `ARCHITECTURE_REVIEW.md` for the 2026-10-09 implementation results.

## The thesis

pyib's defensible product is **restricted Python compiled to a small,
standalone native binary** with a C runtime, generation-checked handles,
regions and a tracing collector. It has a restricted object model and no embedded
Python interpreter. Unsupported constructs are rejected by name; startup is
measured, rather than assumed to be instantaneous.

Everything here optimizes for that. Notably it is *not* a design for running
arbitrary Python. The supported subset and its observable semantics determine
which runtime services and optimizations are needed.

Two properties follow, and they are the ones to protect:

1. The output binary carries nothing it does not use.
2. If a program compiles, it runs; if it does not, the error names the
   construct and points at the source.

## Current compiler/backend boundary

Both frontends converge on the shared IR and codegen pipeline. Codegen now
returns a verified LLVM module with its runtime linkage and optional IR report.
`backend::CompilationContext` owns the shared LLVM context; `backend::Compiled`
borrows it until the artifact is emitted or transferred. This keeps context and
module lifetimes together without a second representation of the program.

```
bytecode / source → ir::Program → LLVM module → verification + optimization
                                                   │
                                  backend::Compiled (module, linkage, report)
                                          ┌────────┴────────┐
                                          ▼                 ▼
                                  ORC owns module     print .ll → clang
                                     JIT runs            executable
```

The JIT consumes the module directly. ORC retains the shared context and owns
the generated code through execution; unsubmitted modules and error paths are
released by RAII. AOT prints directly to the requested `.ll` file and releases
LLVM before spawning clang. Runtime linkage is selected once and travels with
the artifact, so downstream backends cannot choose a conflicting runtime.

Embedded runtime bitcode is parsed from its static bytes before optimization.
The native archive alone needs materialization, because clang and ORC's archive
loader take a filesystem path. See PERF.md finding 28 for paired measurements.
The larger pipeline and crate split below remain the staged target design.

## Current contracts and remaining boundaries

Both frontends normalize declarations once and lower to block-parameter IR.
`Program` publishes finalized tag/origin/ownership facts and convergence status;
iteration exhaustion widens or discards proofs. The verifier enforces block-local
definition-before-use, including handler transfers, and runs after transformations.
Language effects live in `ir/effects.rs`; C signatures and private lifecycle hooks
live in `runtime_api.rs`. These are related contracts, not LLVM purity attributes.

Integer values use an f64 payload with checked exactness and the documented
2**53 operation boundary. In-place intent remains explicit in IR. Callback
exception returns follow their actual LLVM ABI. Regex patterns/matches participate
in tracing and recycling, including their retained strings.

The first allocation elimination accepts only small block-local sequences with
constant valid indices and unobserved identity. Dictionary value specialization
requires visible writes and no escapes or unknown mutators. Known constructor
origins permit direct method calls. The scratch stack and several older analysis
rules remain; their migration is incremental. Source dictionary literals work,
while unsupported source syntax still triggers whole-program bytecode fallback.

## Historical diagnosis

This table records the earlier architecture that motivated the staged work.
Its "no IR" and "nothing reclaimed" rows were subsequently resolved by the
shared IR and memory system described above. Other rows describe remaining
implementation costs, rather than an instruction to rewrite the compiler.

| Problem | Where | Cost |
|---|---|---|
| Runtime is emitted as LLVM IR via builder calls | `printing.rs`, `string_methods.rs`, `equality.rs`, `dicts.rs`, `lists.rs`, `heap_strings.rs` | ~7k lines of ordinary logic in the most expensive possible notation; untestable except end-to-end |
| No IR between bytecode and LLVM | whole `compiler/` | ~50 whole-program rescans in `analysis.rs` keyed by `(unit, offset)`, because there is nowhere to hang a fact |
| God objects | `CompilerState` (~127 fields), `UnitState` | every table pointer and libc decl is a named field; `UnitState` duplicates 18 of them |
| No module boundaries | `compiler.rs` declares the flat namespace deliberately | 26k lines, `use super::*`, everything `pub(crate)` |
| Frontend is `dis` over a subprocess (still the default) | `python_bridge.rs` | pinned to 3.12 bytecode, no source spans, reverse-engineers the CPython compiler's intent |
| Simulated operand stack | `entry.rs:1210`, guarded in `stack.rs` | sized per unit from `co_stacksize` rather than 1024 now, with a bounds compare per push that mem2reg usually folds away |
| `{f64, i32}` values | `types.rs` | 16 bytes, no exact integers past 2^53, struct returns |
| Nothing is ever reclaimed | `free` appears only for table growth and scratch buffers | memory grows with *total* allocations, not live ones |
| Stdlib types are hand-numbered tags + bespoke modules | `TAG_ARGPARSER = 16` + `argparse_builtins.rs` | ~3k lines across five `*_builtins.rs`; does not scale past a handful of types |

## Target pipeline

```
source.py
   │  pyib-syntax     ruff parse → AST → HIR (names resolved, spans attached)
   ▼
  HIR
   │  pyib-ir         lower to SSA IR: block params, explicit CFG, no operand stack
   ▼
   IR ──────────────────────────────────────────────┐
   │  pyib-passes                                    │  verifier + printer run
   │    1. resolve      imports, classes, stdlib     │  between every pass
   │    2. tags         abstract interp to fixpoint  │
   │    3. prune        fold + drop dead blocks      │
   │    4. escape       region annotation            │
   │    5. degen        generators → state machines  │
   │    6. specialize   monomorphic ops where known  │
   ▼                                                 │
   IR (lowered) ─────────────────────────────────────┘
   │  pyib-codegen    one match arm per Inst → LLVM → .o
   ▼
   │  merged with pyib-runtime's bitcode, then optimized as one module
   ▼
  object file ── link ─→ ./binary
```

## Crates

```
pyib-api        runtime signature table — single source of truth
pyib-syntax     parse, HIR, diagnostics
pyib-ir         IR types, builder, verifier, printer
pyib-passes     the pass pipeline
pyib-codegen    IR → LLVM → object file
pyib-runtime    the C runtime, compiled to bitcode and to a fallback archive
pyib-driver     CLI (build / run / emit-ir / emit-llvm), linking
pyib-test       differential + golden harness
```

`pyib-api` is the anti-drift piece. It holds one macro invocation describing
every runtime function, and expands to *both* the `extern "C"` declarations
that `pyib-runtime` implements and the signature table `pyib-codegen` emits
calls against. The two sides cannot disagree, because there is one list.

```rust
runtime_api! {
    fn pyib_str_eq(a: Value, b: Value) -> bool           { retains: false }
    fn pyib_deep_eq(a: Value, b: Value) -> bool          { retains: false }
    fn pyib_list_append(l: Value, v: Value)              { retains: true  }
    fn pyib_dict_get(d: Value, k: Value) -> Value        { retains: false }
    fn pyib_print(v: Value)                              { retains: false }
    // ...
}
```

`retains` feeds the escape analysis directly — see *Memory*.

## The IR

Block parameters instead of phi nodes; explicit terminators; no operand stack.

```rust
pub struct Program {
    pub funcs:   IndexVec<FuncId, Func>,
    pub classes: IndexVec<ClassId, Class>,
    pub consts:  ConstPool,
    pub entry:   FuncId,
}

pub struct Func {
    pub name:   Symbol,
    pub params: Vec<ValueId>,
    pub blocks: IndexVec<BlockId, Block>,
    pub kind:   FuncKind,            // Normal | Generator | ModuleInit
}

pub struct Block {
    pub params:  Vec<ValueId>,
    pub insts:   Vec<Inst>,
    pub term:    Terminator,
    /// Where a raise inside this block lands. Replaces threading the
    /// bytecode exception table through every emitter.
    pub handler: Option<BlockId>,
}

pub enum Inst {
    Const   { dst: ValueId, k: ConstId },
    Bin     { dst: ValueId, op: BinOp, lhs: ValueId, rhs: ValueId },
    Un      { dst: ValueId, op: UnOp,  val: ValueId },
    Cmp     { dst: ValueId, op: CmpOp, lhs: ValueId, rhs: ValueId },

    // Call targets are already resolved. Nothing downstream does name lookup.
    CallStatic   { dst: ValueId, func: FuncId,    args: Vec<ValueId> },
    CallRuntime  { dst: ValueId, rt:   RuntimeFn, args: Vec<ValueId> },
    CallIndirect { dst: ValueId, callee: ValueId, args: Vec<ValueId> },

    NewList  { dst: ValueId },
    NewDict  { dst: ValueId },
    NewObject{ dst: ValueId, class: ClassId },
    GetIndex { dst: ValueId, base: ValueId, idx: ValueId },
    SetIndex { base: ValueId, idx: ValueId, val: ValueId },
    GetAttr  { dst: ValueId, obj: ValueId, name: Symbol },
    SetAttr  { obj: ValueId, name: Symbol, val: ValueId },

    RegionEnter { mark: ValueId },
    RegionExit  { mark: ValueId, promote: Vec<ValueId> },
}

pub enum Terminator {
    Jump   (BlockId, Vec<ValueId>),
    Branch { cond: ValueId, then: Target, els: Target },
    Switch { on: ValueId, cases: Vec<(u64, Target)>, default: Target },
    Return (ValueId),
    Raise  (ValueId),
    /// Erased by the `degen` pass; never reaches codegen.
    Yield  { val: ValueId, resume: BlockId },
    Trap   (TrapReason),
}
```

Three deliberate choices:

**Block params, not phis.** Cleaner to build, cleaner to verify, and it is what
the lowering naturally produces.

**`handler` on the block, not invoke-per-call.** Almost every call in Python can
raise, so invoke-style would double the CFG. The verifier rule that makes this
sound: a value defined in a block is not live into that block's handler unless
passed as a handler block parameter.

**Resolution happens before the IR exists.** The reason `emit_call` is 2,150
lines today is that it dispatches on name, arity, tag, and the stdlib registry
*at emission time*. In this design the resolver has already picked
`CallStatic` / `CallRuntime` / `CallIndirect`, so codegen has nothing to decide.

Every pass runs behind a verifier and an IR printer. The printer is what makes
golden tests possible.

**`Program` exists now, in its first form.** `src/ir/program.rs` holds units by
name rather than in an `IndexVec<FuncId>`, and it earned its place before the
denser shape did: the tag passes are interprocedural, so a parameter's tag is a
fact about the call graph and nothing can be tagged until the whole script is
lowered. `Program::lower` is that sequence — lower, verify, join the globals,
mark the hidden callees, join the parameters, then keep each unit's tags — and
`tags()` is a lookup rather than a computation.

The lesson is worth recording, because it is the argument for the type rather
than the type's shape. The sequence was written out longhand at both consumers,
and the two had drifted four ways without anything noticing: `PYIB_EMIT_IR`
seeded globals but not parameters, skipped `hidden_callees`, did not filter
class bodies, and ran over the *unpruned* units. So the report — the thing this
section calls what makes the lattice checkable against a real program — was
describing a different program from the one being compiled, and printed `Top`
for exactly the parameters codegen had proved. Name resolution came off
`CompilerState` into `ir::Symbols` to make it possible, which is a prerequisite
for `pyib-ir` not depending on the emitter anyway.

`blockers`' drift check came with it: "lowered despite blockers" is a fact the
`Program` holds, not a comment printed into a file, so a `#[test]` can assert
it.

## Tags: one lattice, not fifty rescans

```
        Any
     ╱   │   ╲
   Num  Str  Container…
   ╱ ╲
 Int  Float
  │
Const(n)
   ╲   │   ╱
      Never
```

One abstract interpretation over the SSA CFG, to fixpoint, with a fixpoint over
the call graph for return tags. That single pass subsumes:

- `specialize.rs` (1,309) — emit the monomorphic op when the tag is known, the
  runtime dispatch call when it is `Any`
- `pruning.rs` (498) — a comparison that folds to a constant turns `Branch` into
  `Jump`; unreachable blocks are dropped by the CFG cleanup that follows
- `infer_function_return_tags` and friends in `analysis.rs` (2,201) — the join
  over `Return` terminators

Roughly 4,000 lines of ad-hoc rescanning become one pass with a defined algebra
and a lattice you can unit-test on hand-built IR, with no LLVM context in sight.

### An instance attribute has a type, and it is keyed by name

`Tag::Object` deliberately does not record *which* class an instance is: the
slot table is indexed by class id at runtime, so codegen only needs to know it
is an instance at all. That leaves attributes with no type -- `self.items` was
`Top` however plainly `__init__` assigned a `set()` to it -- and everything on
one was dispatched on the tag the value happened to carry. Where an arm was
missing it was dispatched on a *guess*, and three of those guesses were silently
wrong answers.

So attributes get the same treatment globals and parameters do, one level in:
`AttrTags` is a join over every `SetAttr` in the program, keyed by the
attribute's **bare name**. By name and not by class, because the lattice has no
class to key on -- and it is sound for the same reason the global join is: two
classes that disagree about `items` join to `Top`, which claims nothing.

Three exclusions, each of which is a wrong answer that would otherwise be
available. A name any class body binds as a **method, property or class
constant** -- none of those is a store, and `p.name` on a class with a `name`
property is a call. A name any builtin type reads as an **attribute** -- the
receiver of an unsettled `GetAttr` may be a `Path`, and that table owns its
answer. Method names are *not* excluded, because `s.upper()` lowers to a
`CallMethod` rather than a `GetAttr`, and excluding them gives up the very shape
this exists for. And a name whose stores the pass could not all settle: it runs
once, after the global/parameter/return fixpoints rather than inside them, so
there is no second round to come back and settle a `Bottom` -- and joining only
the stores it *could* see answered `None` for an attribute that holds an
instance, in Codon's `go`.

What is left is one shape, and it is loud rather than wrong: a method name a
class and a builtin share, on an attribute two classes disagree about. The join
gives up and `dispatchable_builtin` can only take the calls whose arity settles
them.

## The runtime moves out

The runtime is an ordinary separately-compiled library exposing the `pyib-api`
surface, linked against the generated object file.

**Measured, after Stage 0 landed the string half of this** (see *Staging*):
moving these operations behind a call boundary costs nothing, and cross-module
inlining turns out not to be the variable that matters.

The first port of the string methods ran **27% slower** on a string-saturated
hot loop. Enabling LTO across the boundary changed that by 0.2ms — nothing. The
actual cause was an allocation regression: the C built each result into a
`malloc`'d buffer and then handed it to a constructor that *copied* it into a
second buffer, where the emitted code had registered its buffer directly. Adding
a `str_adopt` that takes ownership of a caller-built buffer restored parity
(23.7ms vs 24.2ms for the emitted version — the C is marginally ahead, within
noise).

Two things to carry forward. First, **what to hold constant when porting a
helper is its allocation behaviour, not its inlining** — count the mallocs per
operation on both sides and make them match. Second, this was straightforward to
find and fix precisely because the code had become readable C; the same bug
expressed as builder calls is the kind that hides for a long time.

**Amended after the print/equality port.** The paragraph above holds for
strings and *does not generalise*, which is worth stating plainly because the
first version of this document drew the general conclusion.

`printing.rs` and `equality.rs` moved next, and both regressed ~10% with no
allocation change at all: a comparison-and-dict-probe loop went 0.10s → 0.11s
and a container-printing loop 0.25s → 0.28s. Rebuilding the same IR with
`-flto -fuse-ld=lld` recovered it (0.10s and 0.26s), so here the variable
really is cross-module inlining.

The difference is how much work one call does. `pyib_string_eq` runs a `memcmp`
over a buffer, so the call is amortised. `pyib_deep_equal` on two numbers is
three instructions, and `pyib_print_value`'s dispatch folds to a single arm
whenever the caller's tag is a compile-time constant -- which it usually is at
the top level. Those are exactly the cases an internal function got inlined and
specialised into, and an external one does not.

So the rule for the remaining ports is **both**: match the allocation count, and
check whether the helper is small enough that the call is the cost.

**How that was resolved: the runtime links as bitcode, not as an archive.**
`build.rs` emits `*.bc` alongside `libpyib_rt.a`, and `link_runtime_bitcode` in
`entry.rs` merges them into the generated module before the optimiser runs, then
marks everything the runtime defines `internal`. That last step is what licenses
dead-stripping: an external definition has to survive in case something outside
calls it, and after the merge nothing is outside.

This is better than `-flto` for the same reason it is more portable: the merge
happens inside pyib, using the LLVM inkwell is already linked against, so the
final `clang` never has to agree with anything. The Apple-clang-17 / homebrew-
clang-20 split that makes LTO fail outright with `LLVM ERROR: Unsupported stack
probing method` is simply not in the path.

| | archive | bitcode |
|---|---|---|
| compare + dict-probe loop | 0.11s | **0.10s** |
| container printing loop | 0.28s | **0.26s** |
| compile wall time | **0.57s** | 0.64s |

Speed is recovered in full; the two numbers match what the emitted versions did
before the port. Compile time costs ~12%, from parsing and optimising the extra
IR.

Size, as `.text` — measure this rather than file size, which moves in 4KB steps
as segments cross page boundaries and made this look four times worse than it
is:

| program | emitted | archive | bitcode |
|---|---|---|---|
| arithmetic only | 2,914 | 1,772 | **513** |
| `while_loop.py` | 2,962 | 1,820 | **569** |
| `dict_basic.py` | 12,274 | **9,742** | 11,068 |
| `classes.py` | 33,106 | **30,910** | 34,886 |

A program that touches little of the runtime ends up ~70% smaller than the
archive build and ~5x smaller than the emitted one, because the optimiser strips
per *arm* where `--gc-sections` could only strip per function. A program that
uses containers throughout pays ~13% for the inlining that bought the speed.

Marking `pyib_print_value` `noinline` was tried on the theory that the growth
was the recursive printer being duplicated per call site. It is not: `.text` for
`dict_basic.py` moved by 16 bytes, `classes.py` by −1.6%, the trivial programs
got slightly *bigger*, and the printing benchmark lost a millisecond. The
growth is `pyib_deep_equal` inlining, which is the case worth paying for.

The version coupling is real and is the price. Bitcode is not readable by an
older LLVM, so `build.rs` needs a clang matching inkwell's LLVM (22.1 today). It
version-checks candidates rather than trusting `clang-22` by name, and when it
finds none it warns, skips the bitcode, and the archive path takes over --
`PYIB_NO_BITCODE=1` forces that at run time too.

The same coupling reaches *link* time, and less obviously: the emitter writes
**textual** IR, and an older clang rejects syntax it has never seen -- `icmp
samesign` is the one that found this. So `build.rs` hands the clang it picked to
`main.rs` through `PYIB_BUILD_CLANG`, and `link_clang` uses it rather than
whatever `clang` resolves to on PATH. `PYIB_CLANG` overrides.

Candidates are tried in the order llvm-sys itself resolves LLVM:
`$PYIB_RT_CLANG`, then `$LLVM_SYS_221_PREFIX/bin/clang`, then the clang beside
whatever `llvm-config` is on PATH, then `clang-22`. The prefix comes before
PATH because on a machine with two LLVMs they name different toolchains --
Homebrew keeps `llvm@22` keg-only, so `llvm-config` on PATH is plain `llvm`,
whatever version that is. Without the prefix step the build silently dropped to
the archive path on exactly the machines that had installed a matching LLVM. **Both paths are kept green by
the differential suite**, which is what stops the fallback from rotting.

Two things that cost an afternoon and are worth not rediscovering. Bitcode must
be parsed from a *file*: inkwell's `MemoryBuffer::create_from_memory_range` and
its `_copy` sibling both yield "Invalid bitcode signature" for bytes that are
byte-identical to a file LLVM parses happily. And every module must be linked
*before* any of them is internalized -- `print.c` calls `pyib_string_eq` from
`strings.c`, and an internal symbol is invisible to a later link, so
internalizing as you go leaves the second module's declarations permanently
unresolved.

What this deletes, replacing builder-call transcription with ordinary Rust:

| Module | Lines at the start of Stage 0 | Now |
|---|---|---|
| `lists.rs` | 2,363 | 1,944 |
| `string_methods.rs` | 1,655 | 1,061 |
| `printing.rs` | 1,129 | 255 |
| `heap_strings.rs` | 820 | 801 |
| `dicts.rs` | 779 | 570 |
| `equality.rs` | 600 | 42 |

Against ~1,190 lines of `runtime/` so far (including the header).

~7,300 lines of emitter become perhaps 2,500 lines of runtime that a normal
`#[test]` can call. This is the single highest-value change in the document and
it does not depend on anything else here.

## Values: NaN-boxed u64

```
double:  any bit pattern that is not our quiet-NaN signature
tagged:  0xFFF8_0000_0000_0000 | (tag << 46) | payload46
```

- 8 bytes instead of 16; one register; function returns become a plain `i64`
  instead of a `{double, i32}` struct
- a distinct `Int` tag with an exact 46-bit signed payload — this fixes the
  current correctness bug where every integer is an `f64` and silently loses
  exactness past 2^53
- floats stay unboxed, which matters because shortest-round-trip printing and
  math are already supported. Splitting the tag is also what closes the last
  gap in that printing: `pyib_format_number` already matches CPython digit for
  digit, and cannot tell `42` from `42.0` only because there is one tag today

Integer overflow past 46 bits **traps with a named error** rather than silently
promoting to float. Silent promotion would trade a loud limit for a quiet wrong
answer, which is the opposite of this project's philosophy. A boxed bigint can
be added later as a runtime function — cheap, now that the runtime is Rust.

**The property landed first, and the tag landed after it.** Losing exactness
past 2^53 was the one place the compiler produced a wrong answer *quietly* —
`2**53 + 1` printed 9007199254740992 and said nothing — so the trap came first,
at 2^53. `emit_integer_range_check` is one compare against the result, and the
whole difficulty was knowing when to emit it: with one number type, `1e300 * 2`
is arithmetic whose double result *is* what CPython computes, and trapping there
would kill a correct program. That gate had to be a compile-time inference.

`TAG_INT` has since landed and settles it at runtime instead, but **not with a
46-bit payload, and this section's claim that 2^53 "accepts everything the
eventual design will" was backwards.** 2^53 is *looser*, so a 46-bit payload
would have rejected programs the interim check accepted — a 256× narrowing, and
`tests/fuzz_int_overflow.py` had three `MUST_RUN` cases sitting in the gap. The
NaN box was built, measured and reverted for unrelated reasons (see *Staging*,
stage 4), and the split was rebuilt on the pair, where the payload stays a
`double`. So the range is still 2^53 and the check is still a compare.

**Current checked emission (2026-10-09).** Generic arithmetic gates the range
check on the emitted result's `TAG_INT`, including operands read from parameters,
containers and attributes. Native integer functions and loop regions check every
arithmetic result, with LLVM signed-overflow flags so a product wrapping back to
zero cannot escape the guard. Loop regions still defer the trap until their exit.
The offset-specific integer facts remain analysis metadata; they no longer decide
whether arithmetic is safe. All paths conservatively refuse results at or beyond
`+/-2^53`. Native division also checks unsupported large operands before `sdiv`
or `srem` can overflow.

`src/numeric.rs` validates original i64 constants before conversion, including
nested bytecode tuples and defaults. Some wider exact constants, such as powers
of two, remain accepted. String integers reject libc overflow and inexact casts.
`int(float)` uses a guarded i64 cast for finite values within `[-2^53, 2^53]`,
truncating toward zero and normalizing signed zero. Existing ints/bools are
identities. Nonnumeric handles and unsupported conversion hooks receive named
refusals; unsupported floating conversions trap explicitly. Floating-point
arithmetic keeps its existing domain. This is a bounded numeric contract, not
arbitrary-precision integer support. Regression matrices are in `tests/run_jit.py`
and cover both frontends where supported, AOT, archive JIT and bitcode JIT.

Two historical costs of the original guard (before this checkpoint):

* The limit is inclusive, and that is load-bearing rather than an off-by-one:
  the check sees the *rounded* result, and `2**53 + 1` rounds down to exactly
  2^53, so a strict `>` would miss the smallest wrong answer there is. The price
  is that a result landing exactly on 2^53 traps even when it was computed
  exactly. Reporting only genuine precision loss means 2Sum on every add and an
  FMA on every product.
* **A branch per checked operation, and on a tight loop that is not free.**
  `benchmark_n_queens` goes 10.8ms → 14.6ms (+35%); `fib` +2%; the knapsack
  benchmark is unchanged because its arithmetic runs on parameters and is never
  marked. The n_queens cost is a single check on `col = col + 1` in the
  innermost recursive loop, and no cheap bound removes it — `col` is an
  induction variable compared against a *parameter*, so proving it small needs
  interprocedural constant propagation. `llvm.expect` on the branch changed
  nothing, byte for byte.

The second cost is an argument for the representation change rather than against
the check: with a real integer tag this becomes `llvm.sadd.with.overflow`, which
is a flag read rather than a compare, and exact rather than conservative. The
expensive imprecise version is what the interim float representation forces.

This change touches the runtime ABI and codegen only. The IR is representation
agnostic, which is why it is scheduled after the IR lands.

## Memory: regions, not a collector

*The full design is `MEMORY.md`: the three layers, the safepoint restriction
that avoids a shadow stack, the generation bits that make id reuse safe, and the
staging — including which parts of the plan did not survive contact. What
follows is the problem it answers and the measurements it had to beat.*

It began with `free` called only to release the old buffer after a table grow
and for scratch C strings. Every list, dict, object, generator frame and runtime
string leaked, so memory tracked *total* allocations. All three layers are built
now, on the IR path; the measurements below are what they had to beat.

**Measured**, peak RSS in KB, over a loop that allocates and immediately drops
one value per iteration:

| iterations | one string each | one 3-element list each | CPython |
|---|---|---|---|
| 100,000 | 12,376 | 17,108 | 10,336 |
| 200,000 | 22,512 | 31,888 | 10,172 |
| 400,000 | 44,460 | 61,612 | 10,328 |

Exactly linear once the ~2.2MB floor is subtracted: **~104 bytes per runtime
string and ~149 bytes per list**, without bound. CPython is flat, because none
of these values is live past its iteration.

The useful way to state it is the crossover. A compiled binary starts around
2MB against CPython's 10MB, so pyib is ahead until roughly **80,000 string
allocations or 55,000 list allocations**, and behind linearly and forever after
that. Short-lived tools stay comfortably on the right side; anything with a
long-running loop that builds values does not.

Two notes on why this is not a language problem. It is not fixed by moving the
runtime to Rust: the design has no owner to run a `Drop`. Ids index global
tables that only grow, and a `Vec<Vec<f64>>` in that shape never drops either,
because the table outlives every value in it. And it predates the runtime moving
to C — the emitted version allocated identically.

**The bounds check in `pyib_id_index` depended on this, and reuse is what made
it not enough.** It was sound only because ids were never reused: the watermark
rose monotonically, so an id below it always named the object it named when it
was handed out. Handing a row back makes a stale id valid again — in range, and
pointing at a different object — which is precisely the class of bug the check
exists to catch. So an id now carries a generation beside its index (32 bits and
21, both under 2^53 in a `double`), the row carries the generation it is on, and
the accessor checks both. Strictly stronger than what it replaces: the old check
could never catch a stale id at all. MEMORY.md's Layer 1 has the layout and what
the 21 bits cost.

A tracing GC over the whole program is still the wrong fix, and not only on cost
grounds: locals are allocas and the operand stack is an alloca, so after mem2reg
the live references sit in machine registers with no map. Tracing everywhere
would need a shadow stack or `gc.statepoint` — spilling every live value at
every safepoint, which destroys the tight scalar codegen that is the whole
point.

The design is instead **regions, and no per-store cost**:

- The frame and each loop body are bracketed by calls into `runtime/regions.c`.
  There are no `RegionEnter`/`RegionExit` *instructions*: the IR is
  representation-agnostic, and which allocations a region owns is a codegen
  question.
- An escape analysis over SSA (`src/ir/escape.rs`) marks a value as escaping if
  it is returned, stored into something that escapes, captured by a generator,
  or passed to a call. It also asks one whole-program question — whether a
  method keeps the receiver it was called on — because without that every
  instance escapes the moment anything is called on it. The container rules run
  in both directions: what is stored into an escaping container escapes with
  it, **and** a read back out of a container condemns everything stored into it
  — through block parameters and local slots, which is where a list's identity
  travels, since every hop mints a fresh SSA id. The second direction is what
  `return ps[0]` needs: the read leaves, so the instances that went in cannot
  die with the frame.
- At the exit, allocations the analysis proved frame-local are released:
  buffers freed, row handed back to its table's free list. There is no bump
  pointer and no promotion. What escapes is simply *not tracked*, which is the
  conservative direction and the reason a collector cannot run just anywhere —
  see MEMORY.md, *Where a safepoint goes*.
- Where a region cannot reach — a module body, where every binding is a global
  — a mark-sweep runs at the header of each loop, which is the one place no
  user frame is on the stack and the live set is therefore enumerable.

No refcounts, so no per-store overhead and no cycle problem — `a.append(a)` and
`node.parent = self` are both just live data. The bound users get is

> peak memory = peak live data + garbage produced in the current region chain

instead of "grows forever." The residual case — allocation that genuinely
escapes a long-running loop — is real live data and *should* grow. The analysis
knows exactly where that happens, so it is a compile-time note:

```
note: list allocated in __main__:<module> (offset 26) escapes the enclosing loop
      memory will grow with the iteration count
```

The unit and bytecode offset rather than a source line, because pyib has no
source spans. That is a feature, not a caveat. A compiler that tells you where
your program grows is a genuinely nice thing to have, and it fell out of a pass
the design needed anyway.

**Where it stands**, for a loop that allocates and drops one value per
iteration, in bytes of peak RSS per iteration:

| shape | emitter | IR |
|---|---|---|
| a list per iteration, at module level | 124.1 | 11.9 |
| a dict per iteration, at module level | 351.9 | 33.1 |
| a list per call, inside a function | 123.9 | ~0 |
| an f-string per call, inside a function | 78.4 | ~0 |
| a dict per call, inside a function | 476.3 | ~0 |
| an instance per call, inside a function | 137.9 | 12.1 |

The emitter column is what "nothing is reclaimed" looks like and is why this
work is the last thing holding reclamation to one backend. The module-level
residues are the collector's trigger, not a leak: collection is amortised
against allocation, so a bounded amount of garbage is always in flight.
Instances keep 8 bytes each, which is their row in the one table that still has
no free list.

## Stdlib as data, all the way

`stdlib.rs` already has the right instinct; extend it to cover *types*, so
`TAG_ARGPARSER = 16` plus a bespoke module stops being the pattern.

```rust
StdType {
    name:    "pathlib.Path",
    tag:     auto,                       // allocated, not hand-numbered
    methods: &[
        Method { name: "open", arity: 0..=1, rt: RuntimeFn::PathOpen, ret: Tag::File },
        // ...
    ],
}

StdFn {
    path:    "os.path.join",
    arity:   1..,
    rt:      RuntimeFn::PathJoin,
    ret:     Tag::Str,
    targets: Posix | Windows,
}
```

`path_builtins.rs` (1,022), `pathlib_builtins.rs` (839), `env_builtins.rs`
(662), `argparse_builtins.rs` (389), `os_builtins.rs` (111) — ~3,000 lines —
become table rows plus runtime functions. Adding a stdlib member returns to what
STDLIB.md promises: a row and an emitter, where "an emitter" is now just a Rust
function.

## Generators become a pass

`gen_frame: Option<GeneratorFrameSlots>` currently rides in `UnitState` and every
emitter has to know about it. Replace with `degen`: a pass taking a `Func` with
`Yield` terminators and producing one with none — an explicit frame struct plus a
resume `Switch` in the entry block. Downstream of that pass, generators do not
exist. `generators.rs` (482) plus its scattered special cases collapse into one
self-contained transform.

## Backend: stay on LLVM

Worth stating explicitly, since the obvious comparison invites the opposite
conclusion. Cranelift is the right backend for a JIT — fast compilation, tiering,
OSR. pyib has no JIT and never will under this thesis; it has exactly one
priority, which is the quality of the final AOT binary. That is LLVM's home
ground, especially with LTO into the Rust runtime. **Different backends because
different products**, not because one is more modern.

Two changes: emit an object file through `TargetMachine` rather than writing
`.ll` and shelling out to `clang -x ir`, and make codegen dumb — one match arm
per `Inst`, no analysis, no dispatch decisions, target under 1,500 lines.

## Frontend: source, not bytecode

`dis`-over-subprocess costs a 3.12 pin, a JSON round trip, no source spans, and
the standing burden of reverse-engineering the CPython compiler's intent — the
embedded script's own comments cite `PUSH_NULL` marking calls, bit 0 of
`LOAD_GLOBAL`, the method bit on `LOAD_ATTR`.

Parse in Rust and lower AST → HIR → IR. Real spans mean diagnostics can point at
source, which is a direct upgrade to the property this project sells.

The caveat this section used to carry -- that ruff's crates are
workspace-internal and would mean a git pin -- turned out to be stale.
`ruff_python_parser`, `ruff_python_ast` and `ruff_text_size` are published on
crates.io at 0.0.9, which is a pin that does not move under us. That is what
`src/frontend/` is built on.

**What is built.** `src/frontend/` is the second frontend, beside the bytecode
one rather than instead of it, selected by `PYIB_FRONTEND`:

| value | frontend |
|---|---|
| unset, `bytecode` | `dis` over a 3.12 subprocess, as before |
| `source` | parse in Rust, falling back to bytecode with a note when the subset does not cover the program |
| `source-only` | parse in Rust and fail rather than fall back |

It is four modules and about 2,100 lines, plus 290 of tests that need no LLVM
context: `parse` (ruff, plus the line/column mapping a span needs to be
reportable, 111), `hir` (the tree, names resolved, a span on every node, 253),
`resolve` (AST to HIR, which is scope analysis and subset enforcement in one
walk, 817), and `lower` (HIR to `ir::Func`, 725).

**The two paths meet at `ir::Func`.** `Program::lower_with` takes a frontend's
IR for the units it already lowered; everything after that point -- the tag
fixpoint, escape, `degen`, the verifier, codegen -- is shared and cannot tell
the two apart. That is the property that makes this an addition rather than a
fork.

Three things are worth recording because none of them was obvious going in:

* **Structured control flow makes the lowerer short.** `ir/lower.rs` is 3,079
  lines and `frontend/lower.rs` is 725, doing the same job. The difference
  is not cleverness: a `while` is a header block and a back edge because the
  source said so, where the bytecode lowerer has to discover block boundaries
  from jump targets and reconstruct what was live on an operand stack at every
  merge.
* **Codegen's value map is per block, so a value crossing a block *must* be a
  block parameter.** Everything that has to survive a branch goes through a
  local slot instead, which `mem2reg` promotes -- with one exception that has to
  be a parameter: an iterator carries side state (`IteratorSlots`) that
  `wire_edge` propagates along parameters and a slot would lose. So every block
  opened inside a `for` takes the enclosing iterators as leading parameters.
  Short-circuiting operands are the other half of the same rule: `print(a, b or
  c)` computes `a`, opens blocks for the `or`, and consumes both in the join, so
  the operands are spilled to slots whenever a sibling branches.
* **A qualified callee name silently costs every parameter its tag.**
  `Inst::CallStatic` accepts `module:f`, and codegen resolves it -- but
  `infer_param_tags` resolves a callee with `Symbols::resolve`, which qualifies
  what it is handed, so `__main__:s` became `__main__:__main__:s`, missed, and
  left every parameter at `Top`. The visible symptom was a range passed to a
  function iterating from zero with a step of one. Emit the bare name, as the
  bytecode lowerer does.

**What the subset covers**, as of this writing: module-level `def`s and their
bodies, ints, floats, strings, booleans and `None`, arithmetic and comparison
(chains included), `and`/`or`/`not` and the conditional expression,
`if`/`elif`/`else`, `while`, `for` over anything the IR can iterate,
`break`/`continue`, `return`, list and tuple literals, indexing, `range` with
all three bounds, and the builtins `ir::Builtin` names. Annotations are erased
rather than refused, matching `EraseAnnotations` on the bytecode side.

Everything else is refused *by name and by place* -- `tests/source_frontend.py`
asserts that every refusal is a `path:line:column: message`, because a frontend
whose diagnostics do not point at source has given up the one advantage it has
over `dis`.

**Where it stands.** `tests/source_frontend.py` compiles the whole corpus
through it and diffs against CPython: **25 of 118 programs**, all matching. The
refusals are the worklist, and they are concentrated -- method calls (24), dict
literals (16), `import` (16), `class` (13), `try` (6), f-strings (5).

Three whole-program facts still come from scanning bytecode, and a source unit
has none: the string-constant pool, the module-globals table, and whether the
program needs the list tables. `SourceProgram` carries the source-derived
answers for those three, and the subset is drawn to stop short of the rest --
`collect_classes`, the import machinery, `collect_generators`, `analyze_units`.
Retiring those scans is what the rest of stage 6 is.

One consequence was a correctness gap, and it is worth the space because the
measurement contradicted the guess that preceded it. The guess was that a source
unit would be *slower*, since `analyze_units` reads opcodes and hands codegen an
empty `SpecializationInfo`. It is not slower: `int_specialize` plans off the
`ir::Program`, so a source-compiled `fib` gets the same
`py_fn___main___fib_recursive_i64` variant and the same time to the millisecond
on `fib`, `benchmark_float` and `benchmark_knapsack`.

What the empty `SpecializationInfo` actually cost was `integer_ops`, and that
gates the **2^53 check** -- the one thing standing between a `double` and a
quietly wrong integer. `v = v * 3` forty times trapped on the bytecode path and
printed `-6289078614652622848` with exit 0 on the source path, where CPython
prints `12157665459056928801`. Precisely the failure this project's second
stated property forbids.

`Program::integer_ops` is the fix: the same rule -- both operands provably
`Int`, an operator that can carry two in-range integers out of range -- applied
to the tag lattice instead of to an abstract interpretation over opcodes. A
source unit takes its answer from there and traps where the bytecode path traps.

**The bytecode path deliberately keeps its own answer**, and the reason is a
measurement. Running both paths off the lattice was tried first, and it is not
a no-op: the lattice is the more precise of the two about *types*, which makes
it the more conservative about *checks*. It proves `n` is an `Int` in
`fib_recursive(n-1)` where the bytecode analysis leaves the parameter unknown,
so it marks the subtraction as well as the addition -- one extra check in the
hot recursive path, `.text` 5,052 -> 5,108, and **326ms -> 425ms on
`tests/fib.py`** over 30 runs. A 30% regression on the flagship benchmark buys
a check that is sound but theoretical: `n - 1` leaves the exact range only with
`n` near -2^53. This project reverted a NaN box on that kind of evidence, so
the lattice's answer is scoped to the units that had no answer at all. Whether
the bytecode path should take it anyway is a separate question, and it now has
a number attached.

`tests/fuzz_int_overflow.py` runs its sixteen cases through both frontends now.
It is the harness that would have caught this and did not, because it never set
`PYIB_FRONTEND` -- which is the more general lesson: a harness that exercises
one path is evidence about one path.

## Sets

Added because `set` is the container a real program reaches for when it wants
membership, and pyib had none: 65 set literals in yapf alone, all of them
lookup tables. The interesting part is not the container, it is the order.

**A set has no order to copy.** Every other container here is
insertion-ordered because CPython's is -- a list keeps what you appended, a dict
has kept insertion order since 3.7. A set's order is whatever its hash table
produces, and `print({8, 1})` showing `{8, 1}` while `print({1, 8})` also shows
`{8, 1}` is something a differential test sees on the first line.

So `runtime/sets.c` is not a dict without values, which the id tables next door
would have made cheap. It is CPython's `setobject.c` table: entries live *in*
the slots, sized from `PySet_MINSIZE` up by powers of two, probed with the same
linear-then-perturbed sequence (`LINEAR_PROBES` 9, `PERTURB_SHIFT` 5), resized
on the same load factor. Iteration walks slots. `set_hash` transcribes
`_Py_HashDouble`, which is exact for every pyib `int` and `bool` -- they are
doubles under 2^53, where CPython's integer hash is the value itself.

**What that buys, measured.** `a_set_iterates_in_cpythons_order` in
`src/runtime_api.rs` checks ten layouts against expectations produced by running
CPython, not derived from the algorithm. `{8, 1}`, `{0, 8, 16}`, `{10, 2, 7}`
and `{7, 15, 23, 31}` are the ones that fail under any insertion-ordered
implementation. `tests/sets.py` prints six literals unsorted for the same
reason.

**Where it stops, also measured.** A set *built at runtime* -- `add`, `set(xs)`,
a comprehension, a union -- matches CPython exactly, in every construction path
tested. A set *literal* whose members collide modulo the table size can print in
a different order: over sixty random integer literals of up to eight members,
**24 differed, and every one of them had a slot collision**. The reason is that
CPython does not build a literal the way it builds anything else. It folds
`{7, 15, 23, 31}` to a *frozenset constant* in `co_consts` and emits
`BUILD_SET 0; LOAD_CONST; SET_UPDATE`, and `set_merge` copies that constant's
table into the empty set wholesale rather than reinserting its members. So the
printed order is the layout of a table built at compile time and marshalled,
and that layout is not recoverable from the members: inserting them in the
constant's own iteration order does not reproduce it, which is checkable and
was checked.

The bridge hands the constant over as its elements in this interpreter's
iteration order, which is the best information available, and
`pyib_set_update_from_list` inserts them. Closing the gap would mean either
reproducing CPython's compile-time construction (not derivable from what `dis`
exposes) or giving a set an explicit order array beside its table -- which would
match literals at the cost of the runtime-built sets that match today. The
trade was not obviously worth taking, so it is recorded rather than made.

**The rest of the container.** Membership is a probe rather than a scan, which
is the reason to reach for a set at all. `len` is a field. Iteration, `list(s)`,
`sorted(s)` and printing all go through `pyib_set_to_list`, so codegen learns no
second iterator protocol and the printer cannot disagree with the loop about
which members a set has. `|`, `&`, `-` and `^` are `BinOp::BitOr`/`BitAnd`/
`BitXor`/`Sub` routed on the operand tags -- the bitwise three are modelled
because they are real Python operators, and refused between anything but two
sets, since an `int` here is a double and has no bits. Equality is membership
both ways rather than slot by slot, because two equal sets built in different
orders have different tables. A discarded slot becomes a dummy so probes that
ran past it still terminate. The collector marks a set's members by walking its
slots, and a region releases a set the way it releases a dict.

**frozenset is a flag, not a type.** One row column (`pyib_set_frozen`) rather
than a second tag, because every set operation then works on both unchanged --
and the questions only the *type* answers are runtime reads anyway: printing
(`frozenset({1, 2})`, braces inside the call) checks the flag in the printer,
and hashability checks it in `pyib_hash_value`. The algebra operators take the
result's frozenness from the **left** operand, which is CPython's rule for both
the operators and the methods (`frozenset | set` stays a frozenset), and
`.copy()` inherits through being a union with an empty set. Mutating methods
raise `AttributeError` naming the method, checked *before* the mutation -- the
runtime functions stay honest about sets and know nothing of frozenness.
Hashability is most of the point: a frozenset's content hash combines its
members' *stored* hashes order-independently (CPython's algorithm), so equal
frozensets built in different orders are one dict key and one member of another
set, with no re-hashing and no recursion -- a member that is itself a frozenset
was content-hashed when it was inserted. A mutable set keeps the degenerate
id-shaped hash every other unhashable shape uses; pyib does not police
hashability of dict keys, and a program that keys on a mutable set is one
CPython rejects anyway.

## Arrays

Added because `numpy` is the import that ends a compile, and the two ways of
honouring it are not equally available. **Linking numpy is not possible here.**
A C extension is written against CPython's C API -- `PyObject *` with an
`ob_refcnt`/`ob_type` header, `PyTypeObject` slots, `PyArg_ParseTuple`, a GIL --
and pyib has none of it: a value is `{double payload, i32 tag}` where the
payload is an *id into a side table*, and memory is regions plus a mark-sweep
over those tables. Handing numpy a `PyObject *` means a second object model with
refcounting underneath it, which is `cpyext`, which is years and still slow.

So the array is *reimplemented*, the way `set` was: a tag, a table, a C file. An
`ndarray` is a flat descriptor -- `{void *data, dtype, ndim, shape[], strides[],
offset, base}` -- which is the same shape as every other row in `runtime/`. The
container is again the easy half.

**What is hard is printing.** numpy's output is not "format each element". It is
a pass over the whole array that picks *one* notation, *one* precision and *one*
column width for all of it, and every one of those choices shows up on the first
line of a differential test. `np.array([1, 2.5])` prints `[1.  2.5]`: the `1.`
carries a trailing space so the points line up. `np.array([0.1 + 0.2])` prints
`[0.3]`, not `0.30000000000000004` -- which makes this the one place pyib prints
a double *differently* from CPython, on purpose, and the one place
`pyib_format_number`'s shortest-round-trip search is not what is wanted.

The rules were read out of numpy's `_core/arrayprint.py` and then *run*, which
is what `tests/numpy_support/repr_model.py` is. The finding is that the whole of
`FloatingFormat`, for a contiguous float64 array, collapses to:

* two `snprintf` conversions, `%.8f` and `%.8e` -- `precision=8` is numpy's
  default, and a value never needs more decimals than the cap once trimmed, so
  formatting at the cap and stripping the surplus zeros reaches dragon4's
  `unique=True` answer without a digit search;
* a trailing-zero trim that keeps the point (numpy's `trim='.'`), which is why
  `100000.` and `1.e+20` end where they do;
* exponential notation when `max >= 1e8`, `min < 1e-4`, or `max/min > 1000`,
  counting only the non-zero finite elements -- the ratio test is why
  `[0.001, 2.0]` goes exponential while `[0.0001]` alone does not;
* one pass for the common column width, and in exponential mode a common
  mantissa precision and a common exponent width, so `[123.456, 1e8]` is
  `[1.23456e+02 1.00000e+08]` rather than two independently trimmed numbers;
* a greedy wrap at 75 columns, reserving the closing bracket's column, with the
  column padding dropped from a line that ends in it.

That is a page of C, not a port of a Python module, and it is written:
`runtime/array_format.c`. It takes a buffer of doubles and returns bytes, so it
needs no tag, no array table and no compiled program to exercise --
`tests/fuzz_numpy_repr.py` compiles it with a small `main` and diffs
it against numpy directly, which is why it could land before any of the rest.

**Measured**: 30,028 arrays of one to three hundred elements -- hand-picked
shapes, magnitude choices, and a third of them random 64-bit patterns -- match
numpy 2.5.2 exactly, from the C and from the Python model both, and the C is
clean under `-fsanitize=address,undefined`. The rules above are the ones that
were wrong before the corpus corrected them: the exponent width, the shared
mantissa precision, the bracket column, and the non-finite padding were each a
plausible guess it killed, and so was the assumption that the exponential cells
could skip the alignment pass the positional ones do.

**Two dtypes, because the dtype is visible.** `np.array([1, 2, 3])` prints
`[1 2 3]` and `np.zeros(3)` prints `[0. 0. 0.]`, so a float64-only subset would
be wrong on the most common call there is. int64 and float64 both exist; the
buffer holds the real thing, so an int64 element is a true 64-bit integer and
wraps as numpy's does. The limit is at the *boundary*: `a[0]` yields a pyib
number, which is a double, so an element past 2^53 does not survive extraction.
That is the same 2^53 edge the tag lattice already enforces, and it is a
compile-time refusal at the extraction site rather than a quiet rounding.

**A view aliases, and that is a collector change.** `b = a[1:]; b[0] = 9`
mutates `a`; so does a write through `reshape` or `.T`. A view is therefore a
row with its own shape, strides and offset plus a `base` id, and three things
follow. `collect.c` must mark base through view or a live view's buffer is
swept. `regions.c` must not release a base whose view escaped. `escape.rs` must
treat a view escaping as its base escaping. This is the first value here whose
liveness is not a property of the value itself, which is why it was written down
before it was written.

Two of the three are done. `mark_value` has a `PYIB_TAG_ARRAY` case that walks
*no elements* -- an array's contents are a dense C buffer, not pyib values --
and instead marks the `base` link, which is the only thing standing between a
live view and a freed allocation: `pyib_array_release` frees nothing for a view,
by design. A view names its owner rather than the view it was taken from, so the
mark never walks a chain. `regions.c` releases an array like any other row, and
`array_fresh_row` counts against the collector's threshold, without which a
program allocating nothing but arrays would never collect at all.

The test is `a_live_view_keeps_its_base_alive` in `src/runtime_api.rs`: the base
is deliberately not a root, only the view is, and the assertion is that reading
through the view after a collection still works. Deleting the one line that
marks the base makes it fail with *the base was swept while a view of it was
live*, which is the check that the test is testing something.
`an_unreachable_array_is_swept` is its other half, without which the first would
pass on a collector that never sweeps arrays at all. Both empty every sweepable
table before and after they run: a collection is a whole-heap operation and
cannot be scoped, so rows another test left behind would be swept as
unreachable, and `container_growth` asserts contiguous rows at generation zero.

`escape.rs` is the piece that is not done, and cannot be yet: it works over IR,
and an array has no instruction to attach the rule to until the tag lands. The
rule it will need is stated above -- a view escaping escapes its base -- and
until it exists, a base whose view outlives it would be released by its region.
No program can reach that today, because no program can build an array.

**Comparison yields an array, so truthiness has to trap.** `a == b` is an array
of bools, and `if a == b:` raises `ValueError: The truth value of an array with
more than one element is ambiguous. Use a.any() or a.all()`. Both the existing
truthiness path and `pyib_deep_equal` need a `TAG_ARRAY` case that traps rather
than answering, or a program gets a confidently wrong branch. The other messages
are transcribed too, trailing space included: `operands could not be broadcast
together with shapes (2,) (3,) ` and `index 5 is out of bounds for axis 0 with
size 3`.

**`sum` is pairwise.** `np.array([0.1] * 10).sum()` is exactly `1.0`; a
left-to-right loop gives `0.9999999999999999`. numpy's `add.reduce` blocks the
accumulation in eights under 128 elements and recurses above, and reproducing
the blocking is the difference between matching and being one ulp out on
ordinary data.

**The runtime half, and what checking it found.** `runtime/arrays.c` is the
table, the dtypes, the views and the operators; `tests/fuzz_numpy_arrays.py`
runs programs against it and against numpy and diffs every observation, so a
disagreement lands on the command that caused it rather than at the end of a
compiled program. It found three things worth recording, all of them cases where
the obvious rule is not numpy's:

* **Two bool arrays under an arithmetic operator are four special cases, not
  promotion.** `+` is logical or and `*` is logical and, both staying bool; `-`
  raises `TypeError`; `//` and `**` produce **int8**, a dtype this does not
  have. So that combination is a named refusal. A bool against a number is
  ordinary promotion and works.
* **A bool array prints in a column of five whatever it holds** -- `[ True]` for
  one element, not `[True]`. The width is `len("False")`, not the widest word
  present.
* **`reshape` preserves compatible strides and copies incompatible layouts.**
  `a[::2].reshape(3, 2)` shares the original buffer with strides `(4, 2)` in
  elements. Flattening a general transpose instead needs a gathered copy.
  Tests observe both mutations and byte strides against NumPy.

**Measured**: 80,705 observations over 3,006 programs -- the v0 surface by hand,
then generated programs that pick operators, shapes, slices and reshapes -- all
matching numpy 2.5.2, and all of it again under
`-fsanitize=address,undefined`, which is the check that matters for a file
whose views deliberately share one allocation.

**The compiler half, so far.** `numpy` is a registry module, which is the
cheapest possible route: `STDLIB.md`'s procedure, a row per member and an
emitter that is one call into the runtime. What that route does *not* cover is
the two places an array is not like anything else in the language, and both had
to be added by hand:

* **An operator between arrays is elementwise.** `a + b` is a loop over two
  buffers, not an addition of two payloads -- and the payloads are table ids, so
  the ordinary path would have produced a number from two row indices. One array
  operand is enough, because the other broadcasts, which is what makes `a * 2`
  work; a scalar becomes a one-element array so the runtime's broadcasting is
  the only implementation of it.
* **A comparison against an array gives an array.** This is the one place in the
  language where `==` is not a bool, and it is a *different instruction* from
  the arithmetic -- `Inst::Cmp`, not `Inst::Bin`. Before it was routed,
  `a == b` compiled, ran, and printed `False`: the scalar path compared two
  table ids and they differed. The lattice had to learn the same rule, or the
  result was tagged `Bool` and printed as one.

**The dtype comes from the static tag**, not the value. `np.arange(5)` is int64
and `np.arange(5.0)` is float64, and nothing at runtime can tell them apart --
both payloads are the double `5`. So `numpy_builtins.rs` reads the argument's
lattice tag and passes a dtype down. A tag of merely `Number` gives float64:
declaring int64 for something that turns out to be a float would print `[0 1 2]`
where numpy prints `[0. 1. 2.]`, and float64 is what numpy answers for a float
argument anyway.

Printing goes through `print.c`'s renderer rather than a `print`-only path, so
the same text reaches `str(a)`, an f-string, and an array nested in a list.
Finding that seam also found a real bug in the formatter: the sizing pass
(`cap == 0`) skipped the trailing-pad strip that the filling pass performs, so
it returned one byte more than it wrote. `strlen` had been hiding it.

`tests/numpy_arrays.py` is the differential test over the compiled path, run by
`run_compare.py` like any other, and `tests/fuzz_numpy_arrays.py` and
`tests/fuzz_numpy_repr.py` are the harnesses underneath it -- the first drives
the array table directly, the second the formatter. **The suite now depends on
numpy** being importable by its CPython; the two harnesses skip with a note
rather than failing when it is not, since a missing numpy is a machine that
cannot run the check rather than a regression in what is being checked.

The test is `numpy_arrays.py` and not `numpy.py` for a reason worth knowing
before renaming it: a script's own directory is `sys.path[0]`, so a
`tests/numpy.py` shadows the real numpy for every program run out of that
directory -- itself included, and both harnesses beside it.

**v0, and what it refuses.** Construction from a list, `zeros`, `ones`,
`arange`, `linspace`; `shape`, `ndim`, `size`, `dtype`, `len`; `+ - * / // **`
and unary `-`, elementwise on equal shapes and against a scalar; `sqrt`, `exp`,
`abs`, `sum`, `mean`, `min`, `max`, `any`, `all`; integer and slice indexing in
1-D, `reshape` and `.T` in 2-D; comparison operators; printing, summarised above
1,000 elements as numpy summarises it. Everything else -- other dtypes, boolean
masks, fancy indexing, `linalg`, `random`, `fft`, `where`, `concatenate`, N-d
broadcasting past two dimensions -- is a named compile error, following the
registry's rule that an error naming the member beats a plausible wrong answer.

**A refused feature has to be *checked*, not assumed absent.** Two of the list
above compiled quietly the moment indexing landed, because neither is a missing
*member* -- they are the supported syntax with an unsupported operand type, so
nothing in the registry had an opinion. `np.arange(4)[np.arange(4) > 1]`
printed `3` where numpy prints `[2 3]`, and `np.arange(4)[[0, 2]]` printed `0`.
`np.zeros((2, 3))` was the same shape from the other direction: an arity match
with a tuple where a length belonged, and it printed `[]`. All three name
themselves now. The general rule this leaves: when a task adds syntax, the
refusals that syntax makes reachable are part of the task, and the way to find
them is to compile the list rather than to reason about it.

**`if a:` is an error, not an answer.** An array of more than one element has no
truth value -- `if a == b:` asks for one, because a comparison gives an array --
and numpy raises `ValueError` with a fixed message. So does pyib, word for word,
because the message carries no numbers: it is `The truth value of an array with
more than one element is ambiguous. Use a.any() or a.all()`, with the empty
array's own wording beside it. Exactly one element is the case numpy answers,
and it answers with the element's truthiness. `any` and `all` exist for the
reason the message names them: an error recommending a method the compiler
refuses would be worse than the answer it replaced.

**Current NumPy interface.** [NUMPY_API.md](NUMPY_API.md) records the supported
surface beyond v0: dtype instances and scalar class values, binary ufuncs with
outputs and masks, axis reductions, and arrays through 64 dimensions. Shape and
stride metadata are rank-independent, while typed buffers and owner links retain
the original allocation/collector contract.

**What indexing costs.** Integer indexing returns a typed scalar descriptor
from a 1-D array and a view from a higher-dimensional array. Both carry the
`Array` tag, so `grid[0].sum()` and `a[0].dtype` can use the same compiler route.
Tuple integer indices consume leading axes, and a fully indexed result copies
its scalar value. Slices and partial indices retain the buffer owner. Remaining
indexing boundaries:


* **A negative step is refused.** `a[::-1]` is ordinary numpy and it traps here.
  `array_slice_at`'s clamping is only right for a forward step -- it pins a
  negative `stop` at 0, dropping the last element -- and nothing has checked a
  reversed slice against numpy, because `tests/fuzz_numpy_arrays.py` generates
  steps of 1, 2 and 3. The fix starts in the fuzzer.
* **An out-of-range index raises**, with a message that is *not* numpy's.
  numpy says *index 5 is out of bounds for axis 0 with size 3*; every message
  pyib raises is an interned constant, so the two numbers cannot be in one
  without runtime formatting no other error here does. It says *index is out of
  bounds for axis 0*. Negative indices count from the end, as Python's do.
* **Extraction is where 2^53 bites.** An int64 element above 2^53 has no exact
  double, so `pyib_array_get` refuses rather than rounding. numpy hands back an
  `np.int64` and keeps every bit; pyib's number cannot, and a silently rounded
  element is the wrong answer this compiler exists to avoid. The check is at the
  boundary only -- the reductions walk elements internally and their arithmetic
  is the caller's problem, exactly as `sum()` over a list is.

**Where it stops, and what is not yet decided.** Summarisation above 1,000
elements is implemented and checked: the corners of every axis long enough to
need it, `...` for the rest, and -- the part that would be wrong if it were
skipped -- the notation, precision and width taken from the elements that
*survive*, so `np.arange(1200)` is four columns wide because 1199 is. numpy 2
also appends `shape=(1200,)` to the **`repr`** of a summarised array, which pyib
does not have a `repr` for: printing goes through `str`. A 0-d array (`np.array(3.0)`) has no place in the tag scheme
yet. `repr` of an *element* is `np.float64(1.0)` in numpy 2, so a scalar taken
out of an array and put in a list prints differently from a pyib number. That
is a `repr` problem rather than a scalar problem: a reduction printed on its own
goes through `str`, and `print(a.sum())` matches numpy exactly, because the
**dtype decides the tag**. numpy answers `6` for an int64 array and `6.0` for a
float64 one, pyib has one number type, and the whole of the difference is the
tag -- so the emitter reads `pyib_array_dtype` at the reduction and tags the
result from it. This is the mirror of the construction rule above: a *static*
tag chooses an array's dtype going in, and the array's *runtime* dtype chooses
a scalar's tag coming out. `a.mean()` needs none of it, being float64 in numpy
whatever the input, and a bool array is where the two reductions part company --
summing one counts (an int), `min`/`max` answer a bool. And
`np.array([1.0]) / 0.0` writes a `RuntimeWarning` to stderr, which a differential
test compares -- so either the warning machinery is reproduced or division by
zero stays out of the corpus.

The compiled payoff is worth naming, because it is the argument for doing this
rather than shelling out to CPython: an AOT compiler sees `a * b + c` whole and
can fuse it into one loop with no temporaries, where numpy allocates two
intermediate arrays. The subset can be *faster* than the library it imitates.

## Testing

Keep the differential harness — comparing stdout against CPython is the right
top-level check. Add the layers underneath it that make a failure *locatable*:

- **IR golden tests** — `.py` → printed IR, checked in. A pass regression shows
  up as a readable diff instead of a wrong number at the end of a program.
- **Pass unit tests** — lattice and escape analysis over hand-built IR, no LLVM
  context required. This is the thing the current architecture makes impossible
  and the reason `compiler.rs` notes that fragments could not hold `cfg(test)`.
- **Runtime unit tests** — ordinary `#[test]` calling the C through the
  `extern "C"` block `pyib-api` generates, as `runtime_api.rs` already does.
- **Peak-RSS assertions** in the differential runner, so a region regression
  fails loudly rather than becoming a slow leak.
- **Rejection tests** — every unsupported construct must produce a named, spanned
  error. Precise rejection is a stated strength; make it enforced rather than
  incidental.
- **Grammar fuzzing** over the supported subset, differentially against CPython.

## Staging

Sequenced so the test suite stays green at every step and each stage ships value
on its own. No rewrite.

**Stage 0 — extract the runtime.** *Done.*

The boundary exists: `runtime/` compiled by `build.rs` into `libpyib_rt.a`,
embedded in the pyib binary and linked into every compiled program;
`src/runtime_api.rs` holds the one signature list, which expands to both the
emitter's declaration table and a Rust `extern "C"` block; `#[used]` references
force the linker to resolve every declaration, so a name in the table with no
implementation fails `cargo build`.

Moved so far: the string table, `pyib_string_eq`, `pyib_string_cmp`, and
`startswith` / `endswith` / `lower` / `upper` / `strip` / `lstrip` / `rstrip` /
`replace` / `count` / `index` (`runtime/strings.c`), then `pyib_print_value`
(`runtime/print.c`) and `pyib_deep_equal` (`runtime/equal.c`).
`string_methods.rs` went 1,655 → 1,061; `printing.rs` 1,129 → 255 and
`equality.rs` 600 → 42, the remainder in each being call sites and the
compile-time cases that decide whether to make the call at all.

**Those tests need a lock, and the runtime does not.** The tables are
process-global and grow by `realloc` without any, which is right: generated code
is single-threaded, so making the runtime thread-safe would charge every
compiled program for a property nothing in one needs. The *test harness* is
threaded, though — it runs these tests in parallel in one process — so two of
them appending a string or a list at the same moment realloc the same buffer.
It showed up as `malloc(): invalid next->prev_inuse` in CI, and locally as a
segfault or a failed id assertion, on roughly one run in a hundred; a `TABLES`
mutex in the test module serialises them. Worth recording because the fix is on
the side that has the problem: the harness, not the runtime.

The print/equality move needed one thing the string move did not: the id tables
those two *read*. Rather than move the tables — that is the `lists.rs` /
`dicts.rs` job, and it is where allocation and growth live — the direction is
simply reversed for them. The generated module defines `pyib_list_value_ptrs`,
`pyib_dict_key_values`, `pyib_exc_codes` and the rest with external linkage, and
`runtime/pyib_rt.h` declares them `extern`. Two consequences worth knowing:

* Those globals are now defined even in a program that builds no lists or dicts,
  because a precompiled runtime names every table and the linker has to resolve
  each one. The arm that would read a null table is unreachable, since the tag
  cannot occur. The old `uses_list` / `uses_dict` dummy-global trick existed only
  to keep the *emitted* printer from loading a dummy, and is gone.
* Exception class names are program-specific, so they could not move as code.
  The module emits `pyib_exc_class_names` as a constant array and the runtime
  indexes it, replacing a switch with one string constant per arm.

`src/runtime_api.rs` also defines those symbols for pyib's own link, since
`LINK_GUARD` drags every archive member in; that is what lets a `#[test]` build
a list table by hand and call `pyib_deep_equal` on it directly.

**The container tables followed** (`runtime/containers.c`). Allocation, both
growth policies and teardown moved, which flips the list and dict tables to the
same arrangement as the string table: defined in the runtime, declared as
externals by the module. `lists.rs` went 2,363 → 2,142 and `dicts.rs` 779 → 626,
and with them went `emit_grow_id_table`'s container callers, both capacity
accessors, `emit_free_id_tables`, the four `INITIAL_*_CAPACITY` constants, and
six fields each off `CompilerState` and `UnitState`.

The size result was the surprise. `.text` on `classes.py` fell 39,741 → 31,990
(−19.5%) and `dict_basic.py` 11,509 → 10,718, with both benchmarks unchanged.
The reason is that `allocate_list` emitted the whole grow-the-table-then-malloc
sequence *at every allocation site*; there is one call now. That is the same
effect the printer move had, and it is worth expecting from the remaining ports
rather than treating as a bonus: **emitted helpers are duplicated per call site,
runtime ones are not.**

**Then the scans**, which turned out to be the largest size win of the whole
stage. `pyib_list_append`, `pyib_list_count`, `pyib_list_find` and
`pyib_dict_find` replaced four emitted counted loops. `.text` on `classes.py`
fell 31,990 → **22,738** and `dict_basic.py` 10,718 → 9,646, benchmarks
unchanged.

`pyib_dict_find` is nearly all of it, for a reason worth knowing: an instance
attribute *is* a dict lookup here, so `emit_dict_find_index` was emitting a whole
scan-with-a-`pyib_deep_equal`-call at every `self.x` in the program. One call
now. It also let `equal.c` delete a private copy of the same scan that the
earlier port had duplicated.

Both scans compare with `pyib_deep_equal` rather than `emit_runtime_equal`. That
is not a semantic change: an element's tag is a load rather than a constant, so
`emit_runtime_equal` always reached the same call anyway.

**Then the shifts.** `insert` / `remove` / `pop` came down to two primitives,
`pyib_list_insert_at` and `pyib_list_delete_at`, which open and close a gap;
removing the last element shifts nothing, which is what makes `pop` the same
call. `remove`'s scan is `pyib_list_find`, already there for `.index()`.

The split for the raising cases is the one `str.index` established: **the runtime
returns a sentinel and the emitter raises.** The runtime cannot construct a
Python exception -- `exceptions.rs` still owns that -- and it should not try, so
`pyib_list_find` returns -1 and the emitter turns that into
`ValueError: list.remove(x): x not in list`. `pop`'s emptiness check stays in the
emitter for the same reason.

`lists.rs` went 2,100 -> 1,944, and `emit_ensure_list_capacity` and
`emit_counted_loop_reverse` fell dead with them. No size change on the sample
programs, because none of them call these methods -- unlike the scans, which
every attribute access reached.

`split` / `join` followed once the list tables were there to build into.

**Then the last of `heap_strings.rs`.** `int(s)` / `float(s)` was ~130 lines of
emitted parsing -- strtol/strtod, a pointer comparison to tell a partial parse
from a whole one, and a hand-emitted loop skipping trailing whitespace. It is
`pyib_str_parse_number` now, reporting validity as a bool with the ValueError
left in the emitter: the same split `pyib_str_find` established, because the
runtime cannot construct a Python exception. `emit_is_space` and the `strtol` /
`strtod` declarations fell dead with it.

The runtime `str()` dispatch went too, as `pyib_str_of` -- seven basic blocks of
tag comparisons emitted at every call site where the tag was not a constant.
It sits beside `pyib_print_value`, which does the same dispatch, and being
neighbours in C is what makes it checkable that they agree on a Path and on an
exception. The *known*-tag cases deliberately stayed emitted: there the dispatch
folds to one arm and the call would be the whole cost, which is the lesson
recorded above. Rendering a None or a bool needs the ids the interner gave
"None" / "True" / "False", so `pyib_str_wellknown_init` installs them next to
the string table itself.

**Then the container operations the staging notes above had not enumerated.**
`sum`, `min`/`max`, `copy` (which serves `list()`, `tuple()`, `.copy()` and
`reversed()`), `extend`, and a dict's `.keys()` / `.values()` / `.items()` were
all still emitted counted loops. `min`/`max` needed an ordering primitive, so
`pyib_value_cmp` joined `pyib_deep_equal` in `equal.c` -- same file for the same
reason as the hash: the two have to agree, and `1`, `True` and `1.0` comparing
equal is a property of both.

**`sort` is the one worth calling out.** It was a *bubble* sort: `length` outer
passes with no early exit, so a 1,200-element list ran ~1.4M comparisons and
each one was a call. It is a stable bottom-up merge now. Stability is not a
nicety -- `pyib_value_cmp` calls genuinely distinct values equal, so an unstable
sort would reorder `[1, True]` observably, and CPython's sort is stable.
`tests/list_sort_order.py` pins that, along with the tail handling a merge has
and a bubble does not.

This is the one port that does not match its predecessor's allocation count,
against the rule under *The runtime moves out*: two buffers per sort call where
the bubble allocated nothing. Deliberate -- the allocations are per call rather
than per element, and they buy O(n log n). The rule exists to catch a malloc
added per *operation*, which this is not.

| | before | after |
|---|---|---|
| sort benchmark (12 x 1,200 elements) | 14ms | **1ms** |
| `dict_methods.py` `.text` | 21,001 | **12,597** |
| `numeric_conversion.py` `.text` | 16,772 | **15,780** |
| `list_methods_sort.py` `.text` | 7,022 | 7,338 |
| eight programs, total `.text` | 102,473 | **92,393** |

`list_methods_sort` is the honest counter-example: a merge sort is more code
than a bubble sort, so that one grew 4.5% to run 14x faster.

What is left in the emitter is not runtime logic. `unpack_star` and the `pop`
shift are tied to the operand stack, the exception tuple builder belongs to
`exceptions.rs`, and the `os.path` / `pathlib` / `os.environ` loops are the
~3,000 lines *Stdlib as data* is about -- a different stage, and a table
problem rather than a port.

**Then attribute slots, which removed the largest of those scans rather than
relocating it.** Collapsing `emit_dict_find_index` into one `pyib_dict_find`
call made every `self.x` smaller, but it was still a scan: a `pyib_deep_equal`
call per entry, each one a string compare, so an attribute read cost time
proportional to how many attributes the instance had. There was nothing to
search for. `STORE_ATTR` always carries a constant name and pyib models no
`setattr`, so `assign_attribute_slots` can fix a slot per name at compile time;
the whole row is laid out at construction, and an access indexes a constant. Resolution is a load from a per-name constant
`[class count x i32]` table indexed by the receiver's class id, which folds away
wherever the class is known, with -1 standing for the AttributeError case.

| | `.text` before | after |
|---|---|---|
| `classes.py` | 21,996 | **16,795** |
| `inheritance.py` | 26,316 | **20,299** |
| `class_values.py` | 14,570 | **11,309** |

An attribute-heavy benchmark (8 attributes, 2M accesses) went 184ms → **15ms**,
against CPython's 313ms — so the gap widened from 1.7x to 21x. Peak RSS did not
regress. Two consequences worth knowing:

* A slot now exists from construction, so "has a slot" no longer means "has a
  value". `TAG_UNSET` carries that distinction, and reading an attribute before
  it is assigned traps on the tag rather than on a failed probe.
* `pyib_dict_reserve` grew to `max(doubled, required)`, matching the list. Its
  one-doubling assumption held only while dicts grew an entry at a time, which
  laying out a whole class no longer does.

**Then the dict itself, which was the same scan without a compile-time answer.**
With attributes off the scan, the remaining `pyib_dict_find` callers were real
lookups over genuinely dynamic keys, and still linear: `d[k]` compared every
entry through `pyib_deep_equal`, so it cost the size of the dict.

Each dict now carries two columns beside its entries — one `pyib_hash_value` per
key, and an open-addressed table of entry indices kept at most half full.
`pyib_dict_find` probes that table; `pyib_deep_equal` still settles a match, but
only for an entry whose stored hash already agreed. The entry columns are
untouched, which is what keeps insertion order: `.keys()`, `.items()`,
iteration, printing and `pyib_deep_equal` all still walk 0..length and never
learn the probe table exists. There is no deletion anywhere in pyib, so no
tombstones.

The store moved to the runtime to make this possible. `emit_dict_store_key` was
emitting probe-select-write-four-columns-bump-length at every store site; the
index table and hash column need one writer to stay in step with the entries,
and that cannot be generated IR. `pyib_dict_store` is now the only way an entry
enters a dict.

Same 80,000 lookups, against dicts differing only in size:

| | 100 keys | 800 keys |
|---|---|---|
| before | 11ms | 84ms |
| after | **1ms** | **1ms** |
| CPython | 14ms | 15ms |

The before row is the linear signature — 8x the dict for 7.6x the time — and at
800 keys pyib was **5.6x slower than the interpreter it replaces**. It is now
flat, and 14x faster.

`.text` moves both ways, and the direction depends on how many store sites a
program has. The hash and probe code is a fixed ~1.3KB linked into anything that
touches a dict; against that, every store site got smaller.

| | before | after |
|---|---|---|
| `dict_basic.py` | 9,707 | **8,874** |
| `dict_iter.py` | 11,675 | **11,337** |
| `dict_growth.py` | 3,786 | 4,609 |
| `classes.py` | 16,795 | 17,548 |

`classes.py` is the case worth naming: attribute storage is reached by slot and
never probed, so the index built beside it is pure cost — ~750 bytes, and
construction time too small to measure. It was built anyway, because the
alternative is a dict that looks like a dict and silently fails every lookup,
which is exactly the failure this change exists to prevent. Skipping it safely
means making the absence explicit enough to trap, not implicit.

**Which is what eventually happened.** The absence was made explicit by taking
the dict away: an instance's attributes are two columns in `pyib_slot_values` /
`pyib_slot_tags`, indexed by the id the attrs column already held and by the
same compile-time slot. There is no key column, no per-name hash and no probe
table, so nothing can look like a dict and fail as one. Construction went from
six pool blocks and two hashes to two blocks and none, and `benchmark_objects`
from 78.5ms to 9.2ms.

The hash carries one obligation, and `hash_agrees_with_deep_equal` in
`runtime_api.rs` is what holds it: `pyib_deep_equal(a, b)` must imply equal
hashes, or a lookup silently misses. It is checked over every pair of a set
chosen for the places equality crosses a representation boundary — `True == 1`
spans two tags, `0.0 == -0.0` two bit patterns, equal strings or tuples two ids.
The reverse costs only a comparison.

When porting a helper, match its allocation count — see the note under *The
runtime moves out*.

### The runtime stays C

This was originally written down as an expedient, with a Rust staticlib as the
destination. The bitcode link changed the calculus, and the decision is now
deliberate.

**The version coupling turned out to be the smallest of the obstacles, and it
is now gone.** Linking bitcode means the producer's LLVM has to be readable by
inkwell's, and `rustc --emit=llvm-bc` used to be rejected by every LLVM
installed here:

```
LLVM 18: Unknown attribute kind (102)   Producer: LLVM22.1.2-rust-1.95.0-stable
LLVM 20: Unknown attribute kind (105)   Producer: LLVM22.1.2-rust-1.95.0-stable
```

inkwell is on `llvm22-1` now, against LLVM 22.1.8 — and `rustc -vV` reports
22.1.8 as well, so producer and reader are the *same* LLVM. The rejection above
does not reproduce.

The predicted cost did not appear either. "Moving inkwell 18 → 22 is four majors
of API churn in the emitter" was wrong: inkwell 0.9 spans 12 through 22 behind
one Rust API, so the bump is a feature flag (`llvm18-1-prefer-dynamic` →
`llvm22-1-prefer-dynamic`), the major in `build.rs`, and nothing else. llvm-sys
moved 181.3.0 → 221.0.1 and the emitter compiled unchanged.

What remains, and is real:

- The distribution may not carry it. Ubuntu 24.04 ships 18, so CI adds
  apt.llvm.org's own 22 repository rather than relying on the image.
- The reader must be at least the producer, and llvm-sys support lands after an
  LLVM release while rustc adopts quickly, so there are windows where rustc
  cannot be updated. A `rust-toolchain.toml` pin handles it.

**What actually costs, measured.** `equal.c` was ported to `no_std` Rust and
linked in place of the C on the archive path. Behaviour is identical on
`container_equality`, `classes` and `dict_basic`. `.text` grows by a **fixed
~3,970 bytes** in all three — 18%, 20% and 57% respectively.

The constant is the tell. It is not the equality logic being bigger; it is
`core::fmt`, dragged in by `panic_bounds_check` formatting an index-and-length
message. The three largest added symbols are `core::str::count::do_count_chars`
(1,464 B), `core::fmt::Formatter::pad_integral` (1,265 B) and integer `Display`.
The `#[panic_handler]` here discards the message and calls `pyib_trap_bad_id`,
so all of it is dead weight that `--gc-sections` cannot see is dead.

That floor lands hardest on exactly the programs this project is best at: a
trivial program is 513 bytes of `.text`, so +4KB is an eightfold increase.

**The obvious escape was tested and does not work.** On nightly 1.99 the old
`panic_immediate_abort` cargo feature has been promoted to a real strategy,
`panic = "immediate-abort"`, and with `-Zbuild-std` it does close the gap
completely — `.text` lands within 99–112 bytes of C on all three programs. But
it closes it by **removing the diagnostic**. `immediate-abort` emits a bare
`ud2` and never calls `#[panic_handler]`, so a failed bounds check goes from

```
pyib: internal error: list id 7 is out of range (2 live)      exit 1
```

to `Illegal instruction (core dumped)`, exit 132. The 4KB it deletes *is* the
machinery that turns a failed check into a message. That trades directly against
property 2, and for a worse failure mode than the C has now.

For completeness, `-Zbuild-std` with ordinary `panic = "abort"` keeps the
message and costs **+31KB** — far worse than the precompiled `core`. Rebuilding
`core` only pays off in combination with the strategy that removes the reporting.

So the revisit condition is not "immediate-abort stabilises". It is a panic
strategy that aborts *through the handler* without dragging in formatting, which
does not appear to exist. Failing that, the fourth option is explicit checks that
call `pyib_trap_bad_id` and never let a slice panic — size parity and the message
kept, but that is manual bounds checking, which is the one thing Rust was being
brought in to provide.

Three smaller frictions, all worth knowing before trying again: `--emit=obj`
leaves `core::panicking` undefined, so it has to be `--crate-type=staticlib`;
the shipped `libcore` is built `panic=unwind`, so a `rust_eh_personality` stub is
needed by hand even under `-C panic=abort`; and the unstable strategy needs both
`cargo-features = ["panic-immediate-abort"]` and `-Zbuild-std`.

**The safety argument is answered directly instead.** The real case for Rust was
never ergonomics; it was that `pyib_id_index` is an unchecked `f64`→`i32` cast
used to index every table, so a bug in the tag analysis becomes an arbitrary
read inside the *user's* binary — the exact opposite of what "if a program
compiles, it runs" promises. The Rust port does get those checks from the
language, for free, which is the genuine win. In C they are ~200 bytes of
`trap.c` plus the per-call-site compare measured under *Trapping bad ids* —
still well under the 4KB.

So: C, on size and on diagnostics, with the toolchain argument demoted to a
footnote. Nothing currently available changes that.

### Trapping bad ids

`pyib_id_index` bounds-checks against the table's id watermark
(`pyib_next_list_id` and friends, which the module now shares with the runtime)
and calls `pyib_trap_bad_id` on a miss:

```
pyib: internal error: list id 7 is out of range (2 live)
this is a bug in pyib, not in the program it compiled
```

The wording is deliberate. Every other failure a compiled program reports is the
*program's* — an IndexError, a bad conversion. This one is not reachable from any
Python source: an id only becomes a table index after the emitter has committed
to the value's tag, so arriving here means the tag was wrong. That is the failure
this design is most exposed to, because the tag analysis is the least trustworthy
part of the compiler, and without the check it lands as an arbitrary read inside
the user's binary.

**Time cost: none measurable.** Both benchmarks are unchanged.

**Size cost, `.text`:**

| program | no checks | checked |
|---|---|---|
| arithmetic only | 513 | 513 |
| `while_loop.py` | 569 | 569 |
| `dict_basic.py` | 11,068 | 11,509 (+4.0%) |
| `classes.py` | 34,886 | 39,741 (+13.9%) |

A program that never builds a container pays nothing — the checks strip with the
arms. The cost lands on programs that use containers throughout, and it is
spread across *every generated function* rather than sitting in the runtime,
because the accessors inline into all of them.

Two attempts to reduce it, both recorded because they look obviously right and
are not:

* **`cold` on the trap** — no change at all. The cost is the compare, not the
  layout of the failure path.
* **`noinline` on the container arms**, to make the checks appear once instead of
  per call site — actively worse: `dict_basic.py` went 11,509 → 12,181 and the
  printing benchmark 0.27s → 0.29s. Inlining those arms is worth more than the
  duplicated checks cost.

What did help, marginally, was folding `index < 0 || index >= live` into one
unsigned compare (`classes.py` 14.8% → 13.9%).

When this landed it left `classes.py` at 39,741 against 33,106 for the original
emitted printer — 20% *larger* than where Stage 0 started, and the one place
this work had moved against *the output binary carries nothing it does not
use*. Moving the container tables in the next step took it back to 31,990,
below the starting point, so that regression is gone. The check itself still
costs what the table above says; it is simply no longer the largest term.

### Trapping a stack overflow

The same argument, one layer up. `push_value_info` GEPs *in bounds* into the
frame's operand stack and never checks `sp`, so a push past the end is neither a
trap nor a compile error: the store lands past the alloca, the value comes back
wrong, and the program prints something plausible. That is how a list literal of
3033 strings turned into a report about Unicode case tables. Sizing each unit to
`co_stacksize` removed the fixed 1024-slot ceiling and the slack with it — the
frame now fits exactly, so an emitter push the bytecode did not predict is over
the end by one rather than by a thousand.

`emit_stack_guard` compares the slot an access is about to use against the
frame's capacity, and traps like its neighbour:

```
pyib: internal error: operand stack of __main__:drive overflowed -- push to slot 2 of a 2-slot frame
this is a bug in pyib, not in the program it compiled
```

It guards **both ends, with the same compare**. The parameter is the slot rather
than `sp` because that is what makes one unsigned test cover both directions: a
pop from an empty stack computes `0 - 1`, and reading that as unsigned puts it
above any capacity — the trick `pyib_id_index` documents for table indices. The
same holds for an `sp` already corrupted downwards, so a stack that has gone
wrong stays caught on every later access rather than only the first.

The pop side is the one that has cost time. A generator's entry block zeroed
`sp` the way every unit does — correct for a frame that dies with the call,
wrong for one that is saved and resumed — so the loop's `FOR_ITER` popped a
stack it had already emptied, `sp` went to `-1`, and the next *push* wrote below
the buffer into another generator's locals, because on the heap a frame's
neighbour belongs to somebody else. Two days of bisecting source shapes found
nothing, since the trigger was never semantic. The guard sits before the `sp`
store, so it reports the pop that did it rather than the push that landed
somewhere else later.

**It is a runtime check because neither compile-time model can answer the
question**, and both were tried against the suite before this one:

* The emitter's **shadow stacks** are linear — one entry per `push_value`,
  whichever branch actually runs — so at a merge they stand at the sum of the
  branches rather than at `sp`. The two arms of `a if c else b` leave them one
  deeper than the runtime stack ever gets, and every branching program in the
  suite reported an overflow.
* The specializer's **abstract stack** is CFG-correct, being a fixpoint over
  per-block in-states, but not depth-faithful: `meet_state` clears the stack
  whenever two predecessors disagree about its depth. Over a module body it
  drifts to several times `co_stacksize` — 28 slots where the frame is 7.

**Cost: none, for either end.** `.text` is byte-identical with and without the
guards for `fib` (1,650) and `benchmark_n_queens` (6,870), and both run in the
same time. `sp` is an alloca that mem2reg promotes, so in straight-line code the
compare folds to a constant and the branch is gone before the back end sees it.
Both guards survive in exactly the same two test binaries — `generators` and
`yield_from` — which are the units whose `sp` lives in a heap frame rather than
an alloca, and which is where the corruption has actually happened.

That distribution is the argument for the checks being unconditional rather than
behind a flag. They disappear wherever they can be proven unnecessary and stay
wherever they cannot, which is exactly the set of frames that outlive the call
that made them.

**Stage 1 — introduce the IR.** Define `pyib-ir` with its verifier and printer.
Write a *bytecode* → IR lowerer reusing `python_bridge`, and codegen from IR. The
pipeline becomes bytecode → IR → LLVM with tests still green.

*In progress: the IR, verifier, printer and lowerer are in `src/ir/`, and
codegen from it is in `src/compiler/ir_codegen.rs`. `PYIB_USE_IR=1` routes every
unit that lowers through bytecode → IR → LLVM; **the whole differential suite
passes both ways**. Off by default until Stage 2 gives codegen tags to work
with.*

The module is `src/ir/` rather than a crate, because the split buys nothing
until there is a second consumer. What it already buys is the property the
whole stage is for: `types`, `print` and `verify` depend on nothing but `std`,
so the 16 tests over them build hand-written `Func`s and assert on printed
output **without constructing an LLVM context**. That is the thing the emitter's
architecture makes impossible.

Two deliberate departures from the sketch above:

* **Locals stay slots.** The sketch assumes locals arrive in SSA form, which
  means dominance frontiers in the lowerer. `LoadLocal` / `StoreLocal` leave
  that to LLVM's mem2reg, which is what the emitter already relies on and
  produces the same machine code. The *operand stack* is gone either way, and
  that was the part that mattered.
* **Block parameters, not phis.** A block declares what it receives and each
  *edge* says what it brings, which is phi nodes written the other way up. The
  operand stack that was live across a bytecode edge becomes exactly this, and
  that is how the IR has a CFG without also having a stack.

  Arguments hang off the edge rather than the terminator as a whole, so the two
  arms of a branch can carry different values. `FOR_ITER` is why that generality
  is not overkill: on exhaustion it jumps with the iterator still on the stack,
  and on a value it falls through with the iterator *and* the value, so its two
  edges genuinely differ in arity.

  Lowering is a single pass in **reverse postorder**, which is what makes it
  work without a fixpoint: every block bar a loop header is reached after some
  predecessor has fixed its parameter list, and a loop header is reached by its
  forward edge before its back edge. The back edge then only has to agree on
  arity — and if it does not, that is this lowerer having miscounted, since
  CPython leaves the same stack depth on every path to a given offset.

  Codegen turns each parameter into a *pair* of phis, value and tag. They are
  built for every block before any block is filled, because an incoming edge can
  arrive from a block emitted later — a loop's back edge always does — and phis
  must be a block's first instructions. Each edge is wired from
  `builder.get_insert_block()` rather than from the block it started in, because
  emitting an instruction can split the block: `+` on unknown tags branches to
  choose between string concatenation and a float add.

The lowerer **refuses by name rather than guessing**, which is what lets units
move over one construct at a time. The funnel over `tests/` — 363 units:

| | |
|---|---|
| lowered *and verified* | **56** |
| lowered but failing the verifier | **0** |
| lowered but refused by codegen | **0** |

Both zeros matter. The first says everything the lowerer produces is well-formed
by the verifier's rules, so each of the remaining 307 is an honest "not supported
yet" rather than a silent bug. The second says codegen now takes everything the
lowerer offers — see below.

**One refusal was a correctness fix, not a limit.** An earlier cut lowered 73
units, and 17 of those were wrong: `LOAD_GLOBAL` / `STORE_NAME` of a *module
global* became a plain local, so a read would have found an empty slot and
returned a plausible zero rather than failing. The IR has no global form yet, so
those now refuse by name. Coverage went down and correctness went up, which is
the right direction to be caught in before codegen existed.

The remaining refusals rank: nested `def` (a code object constant — the module
body of any program with a function), `LOAD_ATTR`/`STORE_ATTR`, generators,
exception tables, `BUILD_LIST`, and module globals. Attributes and list literals
are the cheapest next wins; a global form is what unlocks module bodies.

**Block parameters landed without moving that number, and the reason is worth
recording.** They were expected to unlock `for` loops. They do not on their own:
a unit refuses at the *first* thing it hits, and a `for` loop hits `GET_ITER`
before it ever reaches the stack-depth question. The mechanism is a
prerequisite, not a win on its own — the histogram above is first-hit, so it
consistently understates coupling and should not be read as independent win
sizes.

### What actually blocks the units, measured

`lower::blockers` answers the question the histogram cannot: it *scans* a unit
instead of lowering it, so it reports every reason at once rather than stopping
at the first. `PYIB_EMIT_IR` prints the set per refused unit, and "how many
units lower if I support set X" becomes a subset count. Over 370 units, with 61
lowering today:

| supporting, on top of today | units unlocked |
|---|---|
| `LOAD_ATTR` | 31 |
| module globals | 21 |
| module globals + `LOAD_ATTR` | **61** |
| module globals + code-object constants + `MAKE_FUNCTION` | **75** |
| `GET_ITER` / `FOR_ITER` / `END_FOR` | **0** |

The last row is the point. Iteration looks like the biggest prize in a first-hit
count — 69 units mention it — and unlocks *nothing* by itself, because every one
of those units is blocked by something else as well. Two guesses in a row were
wrong here (`for` loops, then block parameters), which is what the scan is for.

Nested `def` plus module globals is the real next move: it more than doubles
coverage, and it is what lets a whole *program* run through the IR rather than
only leaf functions like `fib_recursive`.

**Both landed, and coverage went 61 → 84.** More to the point, **8 of the 81 test
programs now compile end to end through the IR** with nothing touching the old
emitter — `fib.py`, `while_loop.py`, `boolean.py` and the rest of the small ones.
That is the first time bytecode → IR → LLVM has been a *whole pipeline* rather
than a path some leaf functions take:

```
func __main__:<module>() {
  bb0:  ; offset 2
    %0 = const <code fib_recursive>
    %1 = makefunction %0
    store global fib_recursive = %1
    %2 = const 40
    %3 = call fib_recursive(%2)
    %4 = builtin print(%3)
    %5 = const None
    return %5
}
```

`LoadGlobal`/`StoreGlobal` hold a *name*, not an index: the storage is shared
between units — a function reads what its module body wrote — so there is no
per-function table to index into. Codegen resolves through the alias map, which
is what makes `from m import LIMIT` bind to *m*'s global. A `def` or a class
binding its own name has no storage at all, because `collect_module_globals`
excludes those deliberately; the emitter writes them to a dead alloca, so
codegen drops the store instead.

A code object is its own `Const` variant rather than the placeholder number it
lowers to, so the IR does not claim it is one — and only the function's name is
kept, because `dis` renders the address too and a printed IR that changes
between runs is one no golden file can hold.

**The port found a real divergence, which is the argument for having built the
funnel.** Emitting `Bin` through `emit_binary_op` rather than
`emit_binary_op_checked` silently dropped two things the wrapper adds: the 2^53
integer trap and a division's exception propagation. Nothing noticed while only
leaf functions lowered; the moment module bodies did, `fuzz_int_overflow` went
from 16 passing to 4 failing — `2**53 + 1` printed 9007199254740992 with no trap
at all. Going through the same entry point the emitter uses is what stops that
recurring, and it is why `Inst::Bin` carries its bytecode offset: the trap is
keyed by `integer_ops`, which is a set of offsets. Stage 2 should replace that
lookup with a fact on the value itself.

**The scan itself was over-counting, and the correction is the interesting
part.** It ran over every code unit, including *class bodies* — which the
compile loop never emits, because `collect_classes` has already read what
matters and their `LOAD_NAME __name__` has no native meaning. All 48 of them
refused for the same reason, which made `LOAD_NAME` outside a module body look
like the single largest remaining win at +48. Supporting it would have unlocked
exactly nothing. The lowerer now refuses a class body by name, the scan reports
it as its own blocker, and the denominator is 321 real units rather than 370.

With globals and nested `def` landed and class bodies excluded, what is actually
left, floor already subtracted:

| supporting, on top of today | units unlocked |
|---|---|
| `LOAD_ATTR` | **40** |
| `STORE_ATTR` | 35 |
| `GET_ITER` / `FOR_ITER` / `END_FOR` | 0 |
| exceptions | 0 |
| `BUILD_LIST` | 0 |

**And attributes turn out not to be a cheap opcode addition.** `emit_load_attr`
is 208 lines of dispatch that decides between an instance attribute, a stdlib
namespace member (`os.sep`), a submodule, and a method call — and it decides by
reading the receiver's *known tag*: `TAG_STRING` routes to a string method,
`TAG_PATH` to a path method, a module marker to a qualified symbol. That is
compile-time type information the IR does not carry, so lowering `LOAD_ATTR`
without it would route `s.upper()` to instance-attribute lookup.

So the next chunk of Stage 1 coverage was gated on Stage 2's tag lattice rather
than following it. The stages are more interleaved than the list above suggests:
**a tag fact on an IR value is a prerequisite for attributes, not a later
cleanup.**

### Attributes, and the guards that make them safe

Landed once the lattice existed, taking coverage **84 → 144 units** — more than
the 40 the scan predicted, because attributes were also the last blocker on
units that needed several of the things added since.

`GetAttr` / `SetAttr` reach `emit_object_load_attr` and `emit_store_attr`
directly, which means every guard the *dispatcher* applies has to be reproduced
in `can_emit` or it is silently skipped. Three of them:

* a `@property` read "looks exactly like a data load but runs a body", so
  sending it to the attribute slots finds no slot and traps;
* an `unsupported_member` is a decorated definition or class variable, which the
  emitter reports as a clear error rather than lowering;
* a `Path` attribute lives nowhere near an attribute slot and can arrive with no
  compile-time tag at all.

The first of those was not reasoned out in advance — `stdlib_stubs.py` failed
under `PYIB_USE_IR=1` and nowhere else, on `self.area` where `area` is a
property. That is the whole argument for running the suite both ways: the IR
path had become a second implementation of a decision the emitter makes in one
place, and only a differential run finds the arm that was missed.

### Iteration, split in half

`GET_ITER` becomes an instruction yielding an opaque iterator; `FOR_ITER`
becomes a **terminator**, because it steps the iterator and picks between the
body and the exit. `END_FOR` is a pop and emits nothing.

This is what the per-edge arguments were built for, and the first thing to
exercise them. CPython leaves the iterator on the stack on *both* paths — the
exhausted one has `END_FOR` pop it — and pushes the element on top on the other,
so the two edges genuinely differ in arity:

```
  bb0:  %0 = load xs   %1 = getiter %0   jump bb1(%1)
  bb1(%2):  foriter %2 -> bb2(%2, %6) : bb3(%2)
  bb2(%5, %6):  store i = %6   jump bb1(%5)
  bb3(%3):  return %7
```

The element is produced by the step, so no edge can carry it. It is the body's
*last parameter*, and the verifier checks precisely that. **That rule caught a
real bug immediately**: the first version minted the element as a fresh value,
but `edge` fixes a target's parameter list itself from the arity alone — so the
minted value was orphaned and the loop variable bound a parameter nothing ever
wrote. The element is now read back out of the body's parameters. Left
unchecked, it presented as a segfault in the test binary rather than as anything
resembling its cause.

**Codegen followed, by extraction rather than reimplementation.** The end-bound
dispatch inside `emit_get_iter` — sequence by length, dict by key count, string
by character count — is now `emit_runtime_iter_end`, called by both paths.
`emit_iter_step` and `emit_iter_item` were already value-level and are reused as
they are. What codegen writes for itself is only the *control flow*: the three
slots, the step, the branch, and a block in which to bind the element. That is
the same discipline the rest of codegen follows, and the reason `@property` was
the only routing bug rather than one of several.

Generators are refused wholesale: driving one is not a counted loop, and
`emit_get_iter` decides which shape to emit from the iterable's compile-time
tag, trapping when a generator arrives without one. Rather than reproduce that
second decision, any program defining a generator keeps the emitter path for its
loops.

**One thing the slot map has to get right.** An iterator's state is keyed by the
IR value naming it — but that value crosses a block boundary as a *parameter*,
so the header and the body call the same iterator by different names. `wire_edge`
propagates the slots along each edge to the target's corresponding parameter.
Without that the body would step a fresh, unwritten iterator and loop forever.

Coverage went **167 → 175 lowered, 148 → 156 emitted**. Every one of those eight
came from a test written for the purpose: nothing already in `tests/` reached the
new code, because its loops are either inside programs that also define
generators or over literals whose `BUILD_LIST` refuses first.
`tests/for_loop_ir.py` iterates a parameter instead, and covers nested loops,
dict and string iteration, empty iterables, and the loop variable surviving the
loop.

### Builtins, `range`, and the number that had been stuck

Two things landed together, and the second is what mattered.

**A callee has to survive a block boundary.** `abs(x if c else y)` loads `abs`
before the branch and calls it after the merge, and the lowerer was clearing its
pending-callee stack per block — so the call came out unresolved. A callee is
compile-time information rather than a value, so it cannot ride an edge as an
argument, but it still has to *travel* one; it is now propagated exactly like
`entry_params`, with the same agreement check. Worth +1 unit and a real defect
removed. It was found by looking at the *floor* of the blocker scan rather than
its table: every marginal gain sat on a base of fifteen units the scan could not
explain, which was larger than any single win in the table.

**Then `sum`, `min`, `max`, `bool`, `list`, `tuple`, `reversed` and `range`.**
All but the last are the usual reuse — the same value-level helpers the
emitter's own `CallTarget` arms call.

`range` needed its own instruction. The emitter's range is a **compile-time side
channel**: the runtime value carries only `stop`, while `start` and `step` ride
along in `UnitState::range_args` for `emit_get_iter` to pick up. Anything that
loses that channel falls back to `0` and `1` silently, so `range(2, 10, 3)`
would iterate the wrong numbers rather than fail. `MakeRange` names all three
bounds as ordinary IR values, and `can_emit` refuses a range whose bounds were
built in a different block — where codegen would no longer hold them.
`tests/range_loop_ir.py` covers the forms that would catch a lost bound:
explicit starts, explicit steps, negative steps, empty ranges, and bounds
computed from expressions.

**Later: the refusal's one case went to the table.** The side channel above is
still the fast path, but a range that *crossed* an edge has nowhere to carry
`start` and `step` — a local from another block is the same IR value and so is
fine, but a module global, a parameter, or a phi arrives as a different value
and `MakeRange`'s bounds are gone. `MakeRange` now also mints a row in a
grow-only **range table** in `containers.c` — three `double` columns, start,
end and step, indexed by a row id that is the range's payload, the way every
other non-immediate value indexes a table. `GetIter` reads the bounds back out
wherever the value arrived from: the same-block case still uses the compile-time
map, and everything else reads the row. The refusal that used to cover the
lost-bound case is kept, narrowed to the one shape that still has no row to
read — a value tagged a range that no `MakeRange` minted, which cannot occur
while `MakeRange` is the sole producer of the tag.

**This is what moved the number that had not moved.** Whole-program coverage sat
at 8 of 81 for five increments while unit coverage climbed 84 → 157, because a
program needs *every* unit and almost every module body has a `for i in
range(...)` in it. With `range` lowering:

| | before | after |
|---|---|---|
| units lowered | 176 | **190** |
| emitted from the IR | 157 | **170** |
| programs fully on the IR path | 8 of 81 | **15 of 83** |

### Containers, which had to land together

`BUILD_LIST`, `BUILD_TUPLE`, `BUILD_MAP`, `LIST_EXTEND` and tuple constants went
in as one change, because CPython gives no choice. A plain `[1, 2, 3]` is not
one instruction:

```
BUILD_LIST   0          ← an empty list
LOAD_CONST   (1, 2, 3)  ← a *tuple* constant
LIST_EXTEND  1          ← poured into it
```

That is why the scan showed `BUILD_LIST` (63), `const:tuple` (55) and
`LIST_EXTEND` (41) always together, and why each measured near zero on its own.
Reading those three as separate items worth three units each would have been
exactly backwards.

Codegen pushes the operands onto the scratch stack and hands them to
`emit_build_sequence` / `emit_build_map` — the emitter's own builders — so the
allocation and growth policy stay in one place. A tuple constant is materialised
element by element through the same builder rather than carried across as a
literal.

| | before | after |
|---|---|---|
| units lowered | 190 | **204** |
| emitted from the IR | 170 | **177** |
| programs fully on the IR path | 15 | **21 of 83** |

**And it moved the next problem into view.** Seven new `can_emit` refusals
appeared, all of the same kind: `append`, `sort`, `insert`, `count`. Now that
lists exist, `xs.append(1)` reaches `CallMethod` and is correctly refused,
because `append` is not a method of any user class. Getting those needs the
receiver routed by tag — and containers are what finally make `Tag::List`
*provable*, since `BuildSeq` is its first producer. The lattice could rule a
receiver out before; now it can confirm one.

### The long tail, and why the big items are not next

`LOAD_BUILD_CLASS`, `is` / `is not`, `in` / `not in`. Small, cheap, and picked
over the two obvious candidates for a reason worth recording.

**Exceptions are mentioned by 63 blocked units and generators by 40 — and both
unlock exactly zero on their own.** Not one unit is blocked *only* by them. They
are the two largest entries in the mention column and the two emptiest in the
solo column, so either one done alone would move the number not at all. What was
actually left was a tail of nine items worth one to four units each, adding to
about twenty.

That is the same reading error as before, one column over: the mention column
answers "how many units would still be blocked", the solo column answers "how
many would be freed". Only the second is a return on the work.

`is` and `in` are not orderings, so they keep their own emitters
(`emit_is_op`, `emit_contains_op`); the oparg carries the negation, which is how
`is not` and `not in` reach the same two. `LOAD_BUILD_CLASS` goes through the
callee stack rather than the value stack, so the `PUSH_NULL` before every class
definition is not left stranded beneath it — the matching `CALL` removes one
entry, and the class itself was resolved at compile time, so all that is left is
a placeholder for the `STORE_NAME` that follows.

| | before | after |
|---|---|---|
| units lowered | 226 | **235** |
| emitted from the IR | 197 | **200** |
| programs fully on the IR path | 33 | **36 of 84** |

### Subscripts, and a helper that already knew how

`xs[0]`, `d[k]`, `s[i]` and `xs[0] = v`, plus `BUILD_CONST_KEY_MAP` for a dict
literal with constant keys.

Almost no new logic: `emit_binary_subscr` already routes between the list, dict
and string paths from the container's tag, *and* falls back to a runtime
dispatch when there is no tag — so it is total, and reusing it means the IR path
carries no routing of its own.

What is new is the bridge. `known_tag_of` turns a lattice tag into the
compile-time tag the emitter's helpers read, so a helper takes the *same*
decision it would have taken on its own path. Without it every subscript would
have gone down the runtime-dispatch arm: correct, but a slower shape that merely
agreed with the emitter rather than matching it.

**This was the largest remaining incremental item, and the measurement said so
while a prose summary had said the opposite.** The previous turn concluded "the
incremental wins are done" by reading the *mention* column, where exceptions
dominate at 63. The column that mattered was units blocked by one thing alone,
where `BINARY_SUBSCR` sat at 7 — the largest single entry left.

| | before | after |
|---|---|---|
| units lowered | 210 | **226** |
| emitted from the IR | 185 | **197** |
| programs fully on the IR path | 21 | **33 of 84** |

Twelve more whole programs, the biggest jump so far, because subscripting is
what module bodies do to the containers they build.

### Builtin methods, routed by tag

`xs.append(1)` and `s.upper()` now reach the list and string method tables
instead of being refused, when the lattice can prove what the receiver is.
Codegen picks between `emit_string_method`, `emit_list_method`,
`emit_dict_method` and `emit_method_call` — the same four the emitter picks
between, in the same order.

**That order is load-bearing rather than incidental.** A settled tag wins over
the user-method rules, because `count` and `index` are defined by *both* `str`
and `list`: a known-string receiver must reach the string versions, or it falls
through to the list arm and indexes the list tables with a string id.
`tests/builtin_method_ir.py` covers that pair on both a string and a list for
exactly this reason.

This is also the first thing codegen does that *needs* the lattice rather than
merely consulting it in `can_emit`, so `TagInfo` is threaded into emission now.

**The gain is small and the reason is worth recording: +8 emitted.** The routing
only fires where the receiver's tag is *provable*, and most receivers are module
globals — which are shared between units, so no single function's view of one is
a fact and the lattice must say `Top`. A list built in the same function is
provable; `numbers = [1, 2, 3]` at module level is not. Narrowing that needs
type information about globals, which is interprocedural and a different piece
of work.

### Method calls, and where name-based dispatch runs out

`obj.name(...)` lowers to `CallMethod`, with the receiver as its own field
rather than as `args[0]` — it sits *under* the arguments on the operand stack,
and the emitter prepends it as `self` itself.

**+13 units lowered, +3 emitted.** The gap is the point. pyib dispatches methods
by name, so `s.upper()` and a class method called `upper` are indistinguishable
without knowing what `s` is; the emitter refuses that collision rather than
guessing, and `can_emit` reproduces the refusal. The ten units that lower and do
not emit are all of that shape — `upper`, `strip`, `index`, `count` — and they
fall back to the emitter, which *does* have the receiver's tag at the point it
decides.

So this is the ceiling of name-based dispatch, not a gap to plug. Getting those
ten needs the lattice to prove `Tag::Str` and codegen to route to the
string-method path, which is a further *use* of the lattice rather than a
blocker in it — the same shape as the attribute work, one level along.

### Construction, and what the lattice is actually for

`Cls(...)` lowers to `Construct`, kept distinct from `CallStatic` because it is
the one call shape whose result type is known. That is what lets the lattice say
`Object` — and so the one thing that can *confirm* an attribute receiver rather
than merely fail to rule it out.

The coverage gain is one unit. The point is elsewhere: most constructing units
are module bodies, still blocked on `LOAD_BUILD_CLASS`, so what this buys today
is the tag rather than the throughput.

**It also exposed a misclassification.** `function_names` was every unit's bare
name — and a class body *is* the unit named after its class, so `Point` was in
the function set and `Point(1, 2)` lowered as a call to a unit the compile loop
never emits. `can_emit` caught it (`call target 'Point' is not a compiled unit`)
and the unit fell back, so nothing was ever wrong in a compiled program; the
guard did exactly the job it exists for. `function_names` and `class_names` are
now derived together from `is_class_body`, so the report and the compile path
cannot disagree about which a name is.

**A fourth guard comes from the lattice, and it is the reason the lattice had to
come first.** `LOAD_ATTR` with bit 0 set on the oparg is a *method* call, and
every receiver the emitter would route elsewhere — a string, a path, a file,
an argparser — reaches attributes that way, so the lowerer refuses the bit
outright. What is left is a plain data attribute on a receiver that is usually
`self`, and `self` is a parameter, so it arrives as `Top`. Nothing can *confirm*
an instance. What the lattice gives is the sound direction: it can rule one
*out*, and `Tag::could_be_object` refuses a receiver inferred as a string or a
list before it can reach instance lookup.

Three units carried an empty blocker set and still refused when this was first
measured, and seven do now, so every figure above has that floor to subtract. They are call-shape refusals — an indirect
call, a callee that is a value, an operand stack that does not balance — which
depend on the stack simulation and so cannot be seen by a scan. That is a real
limit of the aid rather than a defect to fix: it is a planning tool, and the
check that it has not drifted from the lowerer is empirical, reported as
`LOWERED DESPITE BLOCKERS` when a unit lowers that the scan said could not.

It also meant nothing in `tests/` exercised the new code, which is its own
hazard. `(a if c else b) + 1` does not do it either: CPython 3.12 duplicates the
tail into both arms, so there is no merge to carry anything. It takes a larger
surrounding expression — `total + (x if c else y)` — before the arms must rejoin
with a value in hand. `tests/conditional_expression.py` pins that, and produces
a genuine two-parameter merge fed by two edges carrying different values:

```
  bb1:
    branch %8 ? bb2(%5) : bb3(%5)
  bb2(%10):
    %11 = load i
    jump bb4(%10, %11)
  bb3(%9):
    %14 = const 100
    jump bb4(%9, %14)
  bb4(%12, %13):
    %15 = %12 + %13
```

`PYIB_EMIT_IR=1` writes `<output>.ir` beside the `.ll`, which is how that table
was produced. It is an environment variable rather than a flag because the CLI
is still two positional arguments — see *Loose ends*.

### Counting programs instead of units

Every blocker table above counts *units*, and that is the wrong denominator for
the question the stage is actually answering. A unit emitted from the IR is
worth nothing on its own: the flag is per program, so what "runs through the IR"
means is that **every** unit of a program did. One refusal anywhere puts the
whole program back on the emitter.

Re-running the blocker scan with the sets unioned per program rather than per
unit reorders the work list, because the two columns disagree about size:

| | units blocked by this alone | programs blocked by this alone |
|---|---|---|
| `KW_NAMES` | 4 | **3** |
| `UNPACK_SEQUENCE` | 2 | 2 |
| `COPY` / `SWAP` | 1 | 2 |
| `BINARY_SLICE` | 1 | 1 |
| exceptions | 0 | 0 |

Four units of `KW_NAMES` reads as a rounding error next to the 65 units that
mention exceptions. But those four sit in three *different* programs — one of
them `classes.py` — so one opcode was the last thing standing between three
whole programs and the IR, while exceptions remain the last thing standing
between none. A cheap item concentrated one-per-program is worth more than an
expensive one spread thin, and only the program-level count can see that.

### The cheap tail, measured that way

`COPY`, `SWAP`, `UNPACK_SEQUENCE`, `POP_JUMP_IF_NONE` / `POP_JUMP_IF_NOT_NONE`,
and `KW_NAMES`. Nothing here is deep; what picked them was the table above.

* **`COPY` and `SWAP` cost nothing in SSA.** A value is immutable, so
  duplicating its id *is* duplicating the value and swapping two ids is the
  whole of `SWAP`. The emitter needs `emit_copy` and `emit_swap` because its
  stack is memory; the IR needs no instruction at all. This is the first place
  the SSA form has paid for itself in deleted work rather than in analysis.
* **`UNPACK_SEQUENCE` is n subscripts.** Every index is a constant — that is
  exactly what distinguishes it from `UNPACK_EX`, whose star slice has a runtime
  length — so it lowers to `Subscript` against `Const` indices and reuses the
  routing `emit_binary_subscr` already does. Elements are pushed right to left,
  so the first lands on top for the `STORE_FAST`s that follow.
* **The `_NONE` jumps carry their comparison in the opcode.** CPython emits
  these instead of `IS_OP` plus a branch whenever the operand is the literal
  `None`, so `if x is None` — the ordinary spelling — never reaches the `IS_OP`
  that landed earlier. The lowerer builds the comparison the opcode folded in:
  a `None` constant and a `Cmp`, which is what `IS_OP` would have produced. The
  negation goes into the comparison rather than into the branch, so unlike
  `POP_JUMP_IF_FALSE` these do *not* swap the arms.
* **`KW_NAMES` rides the call.** `CallStatic`, `Construct` and `CallMethod` each
  carry a `kwnames` list naming their trailing arguments, and codegen hands it
  to `bind_call_arguments` — the same function the emitter uses, so which
  parameter each name fills and which of the rest take defaults is one answer
  rather than two. The names are deliberately *not* propagated along edges the
  way callees are: CPython puts the call immediately after, and a block that
  ends with names still pending refuses rather than letting them drift onto a
  later call. A builtin with keywords (`print(x, sep="")`) is refused, which is
  what the emitter does too, and a builtin *method* with keywords is refused in
  `can_emit`, because those emitters take their arguments positionally and would
  drop the names silently. A keyword naming no parameter is refused there as
  well: `bind_call_arguments` would raise it at emission, which on this path is
  past the point of no return, where the emitter would still have fallen back to
  a stub — so the two paths would have disagreed about which programs build.

| | before | after |
|---|---|---|
| units lowered | 257 | **267** |
| emitted from the IR | 232 | **240** |
| programs fully on the IR path | 36 | **43 of 88** |

Ten units' worth of first-hit refusals bought seven programs, which is the
ratio the unit table cannot predict: a refusal only costs a program if it is the
*last* one that program has. For scale, the whole-program tag inference that
preceded this (see Stage 2) was worth 218 → 232 emitted units and 26 → 36
programs — nearly twice the units for barely more programs.

`string_methods.py` is the one program that gained all of `KW_NAMES` and still
did not move: it lowers completely now and `can_emit` refuses it, because
`s.upper()` needs the lattice to *prove* `Tag::Str` and its receivers are module
globals. That is the ceiling recorded under *Method calls*, not a gap in this
work.

### f-strings

`FORMAT_VALUE` and `BUILD_STRING`, picked the same way: seven units across seven
programs, and the *whole* remaining blocker set for four of them.

`FormatValue` renders one `{...}` substitution and `BuildString` concatenates the
parts, literal chunks included — CPython leaves those on the stack as ordinary
string constants, so they need no form of their own. `FormatValue` is kept apart
from `CallBuiltin(Builtin::Str)`, which it renders identically today, because the
opcode is not a call — no callee was ever pushed — and a format spec belongs on
the instruction that has one.

Two things worth recording:

* **The spec is dropped, deliberately.** Bit 2 of the oparg says a spec string
  was pushed above the value, and the emitter has always discarded it, so
  `f"{x:.2f}"` renders as `str(x)` there. Lowering refuses nothing and drops it
  too. Matching a *limitation* is the point of the stage — the two paths have to
  agree about every program before either can replace the other, and a refusal
  here would have been a divergence dressed up as caution.
* **The constant fold had to be shared, not reimplemented.** Whether an f-string
  folds to one constant depends on the combination having been interned before
  the string table froze (`interned_fold_id`), and getting that wrong is a
  compile error on one path and a silently different string on the other. So
  `emit_build_string`'s body became `emit_string_parts`, taking the parts as
  values; the emitter pops them off its stack, codegen looks them up. The IR path
  reaches the fold as often as the emitter does, because a string constant is a
  constant float id either way and `const_string_id` recovers it.

`can_emit` grew the matching guard: `emit_to_string` has no answer for a
container — rendering one needs the recursive runtime printer — so a part the
lattice settled as a list, tuple, dict, object or range is refused before a block
is appended. `str(xs)` had the same hazard and no guard, which would have been a
hard compile error where the emitter falls back to a stub; it shares the check
now.

| | before | after |
|---|---|---|
| units lowered | 267 | **271** |
| emitted from the IR | 240 | **243** |
| programs fully on the IR path | 43 | **46 of 88** |

Three of the four programs went all the way; `string_01.py` lowers completely
and `can_emit` refuses it for `"{}".format(x)` — the same name-based method
dispatch ceiling `string_methods.py` sits behind, one more program waiting on the
lattice proving `Tag::Str` for a module global.

### Imports, and a blocker that was hiding five others

`IMPORT_NAME` and `IMPORT_FROM`, picked because they were the entire remaining
blocker set for six programs. Both are compile-time only — pyib has no module
object at runtime — so the lowering is stack discipline plus enough to find the
resolution codegen needs: `Import` carries the name as *written* and the bytecode
offset, because `collect_import_names` already resolved `from .api import X`
against its package and the offset is the key into that answer. Reproducing the
package rules in the lowerer would have been a second answer to a question that
already has one.

`STORE_NAME` after an `ImportFrom` had to learn the emitter's guard, and this is
the part that would have been a wrong program rather than a refusal. The name
resolves through the alias map to the *exporting* module's global, so storing the
placeholder there overwrites the real value with a zero — a module body reading
`LIMIT` after `from m import LIMIT` would have printed 0. The emitter has always
skipped that store; codegen skips it now, which is what `Func::is_module_body`
was added for, since inside a function the same name is an ordinary local.

**Six programs unblocked, and none of them moved.** Every one of them hit the
next refusal immediately:

```text
; __main__:<module> not lowered: the callee is a value, which needs an indirect call
```

`string.ascii_lowercase.upper()` loads `string` as a *value* and then calls a
method on what comes back, and the same shape is behind `parser.add_argument(...)`
and `shapes.plane.square.area(...)`. That is what a module reference is: the
emitter resolves it at compile time through a marker on its stack, and the IR has
no form for one, so the callee arrives as an ordinary SSA value with nothing
resolvable about it.

| | before | after |
|---|---|---|
| units lowered | 271 | **276** |
| emitted from the IR | 243 | **247** |
| programs fully on the IR path | 46 | **46 of 88** |

Five units for zero programs is the *inverse* of what `KW_NAMES` bought, and the
program-level blocker table is what predicted neither: it can only see the
refusals a unit reaches, and a unit that stops at `IMPORT_NAME` never reaches the
call it cannot resolve. So the table ranks by *first* refusal per program, which
is exactly the "stacked behind each other" error it was built to avoid at the
unit level. The fix is not a better table — it is to read a two-blocker program
as two items of work rather than one, and to expect the second only after the
first lands.

Worth keeping regardless: module references are the next item, and they cannot be
done without this one.

### Module references

`os.sep`, `string.digits`, `os.path.join(a, b)`, `pkg.sub.f()`. A module is not a
value pyib can carry, so the emitter keeps a *marker* on its call-target stack
and lets the `LOAD_ATTR` that follows resolve the member. The IR now does the
same: `Callee::ModuleRef` rides the callee stack, and `lower_module_member`
resolves in the order `emit_load_attr` resolves in — a submodule first, then a
member of a local module through the alias map, then a member of a builtin one.
Two new instructions come out of it, `ModuleMember` for a value and `CallStdlib`
for a call.

**The registry is exported as data rather than consulted.** `src/ir/` may not
reach into the compiler, so `stdlib.rs` derives `member_shapes()` from the
registry — one row per available member, saying whether it is a value or a
callable and what tag it carries. Adding a stdlib function is still adding a row.
Availability filters the map, so a member this target does not have simply does
not resolve, and the emitter's own error (which knows *why*) is what the fallback
reports.

Three things this needed that were not module references at all:

* **A qualified-name convention.** `m.LIMIT` resolves to `m:LIMIT`, and handing
  that to `resolve_symbol` would qualify it again into `__main__:m:LIMIT`. A name
  containing `:` is now already qualified, and `resolve_ir_name` is the one place
  that knows.
* **Jump targets had to settle onto surviving instructions.** `pruning.rs`
  rewrites a dead branch to `NOP` *in place* so offsets keep meaning what they
  meant; this lowerer drops `NOP`s, so a jump landing on one resolved to no block
  and refused the unit with "jump target is not a block leader". Falling through
  a run of `NOP`s is what the emitter does, so the settled target is the first
  surviving instruction at or after the original. `truthiness.py` was refused for
  this and nothing else.
* **The other spelling of a method call.** 3.12 sets the method bit for
  `xs.count(1)` but *not* for `sep.join(parts)` or a method on a global: those
  get a `PUSH_NULL` and a plain `LOAD_ATTR`. The lowerer read the plain one as an
  attribute *read*, pushed a value, and then refused the call as indirect. A
  `PUSH_NULL` directly below means the load is the callee — CPython emits the
  marker nowhere else, and any load that resolved a callable would have replaced
  it — so that shape is now a method call too. Five programs were behind it.

**And one gap the tags exposed.** `path.strip().upper()` chains, and
`CallMethod` was `Top` unconditionally, so the second call saw an unknown
receiver and fell back over a method the first had already proved was a string's.
`method_result` gives a settled receiver's builtin methods their fixed result
types. It has to agree with the emitters in `string_methods.rs` and `dicts.rs`,
because a wrong claim here is a wrong compile-time route rather than a missed
optimisation, so it lists only what those functions visibly return and answers
`Top` for everything else. `os.environ`'s dict tag moved into the registry row
for the same reason: the lowerer needs it to route `.get`, and inventing it in
`member_shapes` would have been a second source of truth for a fact the row can
carry.

| | before | after |
|---|---|---|
| units lowered | 276 | **280** |
| emitted from the IR | 247 | **261** |
| programs fully on the IR path | 46 | **48 of 88** |

`string_methods.py` and `string_contains.py` are the two that moved, and they are
the ones recorded under *Method calls* as the ceiling of name-based dispatch —
reached, in the end, by the lattice proving `Tag::Str` exactly as that note
predicted it would have to.

### Four call-shape defects the module-reference work uncovered

Nothing here was a missing feature. Each was the lowerer modelling a bytecode
shape wrongly and refusing a unit it should have accepted, and each was found by
reading the refusal for one specific program rather than by scanning:

* **A base class is an argument.** `class B(A)` is `LOAD_BUILD_CLASS`, the code
  object, the name, then `LOAD_NAME A`, then `CALL 3`. `A` resolved to a *callee*
  and never reached the value stack, so every subclassing program refused with
  "call has too few arguments". Between `LOAD_BUILD_CLASS` and its `CALL` a name
  is a base and lowers to the placeholder the emitter pushes there.
* **`LOAD_GLOBAL` folds `PUSH_NULL` into bit 0.** A name that resolved to a
  callee already replaced the marker; a name that resolved to a *value* dropped
  it, and `sep.join(parts)` — where the attribute load carries no method bit
  either — reached its `CALL` with nothing pending.
* **An alias can bind a builtin member.** `from os import sep` reaches `os:sep`,
  which has no storage to load. It resolves through the registry now, as the
  emitter has always resolved such an alias eagerly.
* **`BINARY_SLICE`.** Two bounds and a step of one. Which bound was omitted comes
  from the operand's *definition* being a `None` constant, not from the lattice:
  the emitter's `none_stack` is set only by a direct `LOAD_CONST None`, and a
  `None` reaching a bound through a variable is not an omitted bound to it.

**And the global fixpoint was poisoning itself.** `b = a[1:]` left `b` at `Top`
however many rounds ran: a global with no entry reads `Top`, so on the first
round — before `a` was inferred — the slice answered `Top`, `b` was joined at
`Top`, and the join never comes back down. That is the same ceiling
`infer_param_tags` documents and avoids by seeding `Bottom`, so `infer_global_tags`
now seeds every stored name the same way, and the derived rules answer `Bottom`
for a `Bottom` input rather than `Top` — *not yet known* is not *could be
anything*. `table_growth.py` is the program that turned on it.

| | before | after |
|---|---|---|
| units lowered | 280 | **291** |
| emitted from the IR | 261 | **270** |
| programs fully on the IR path | 48 | **52 of 88** |

### Where `can_emit` was stricter than the emitter

Once the module-reference work landed, most refusals were no longer lowering
gaps: the unit reached codegen and `can_emit` turned it away over a decision the
emitter makes happily. Three of them, and one more marker bug found on the way:

* **A resolving module member takes the marker.** `print(os.getenv("HOME"))`
  refused for an indirect call it does not have. `LOAD_NAME os` pushes the module
  marker *above* the `PUSH_NULL` one, deliberately -- but a member that turns out
  to be the callable has to consume the `PUSH_NULL` the way any resolving load
  does, or the enclosing call pops it instead of its own callee. A member that is
  only a *value* still leaves it, because the call it heads is genuinely
  indirect.
* **A receiver the lattice cannot settle still has a runtime tag.**
  `emit_load_attr`'s tail routes `count`/`index` to a runtime tag test and the
  rest to the list or string tables by name, which is what makes
  `def hits(x, n): return x.count(n)` serve both. `can_emit` had only the
  tag-settled arms, so it refused every method on a `Top` receiver.
  `method_kind` is now the one function both paths classify a call with.
* **`@property` is a call, not an attribute.** It was refused rather than
  emitted; it now dispatches over the classes implementing it, exactly as
  `emit_property_load` does for the emitter. Assignment stays refused, which is
  what the emitter does too.
* **`"{}".format(x)`** is not a string method in pyib's sense -- it substitutes
  into a template that has to be a compile-time constant -- so it has its own
  target. `can_emit` checks the template *is* a `Const::Str` in the same block,
  because on this path `emit_string_format`'s error would be fatal rather than a
  fallback.

| | before | after |
|---|---|---|
| units lowered | 291 | **295** |
| emitted from the IR | 270 | **282** |
| programs fully on the IR path | 52 | **60 of 88** |

Eight programs, and the pattern behind all of them is worth naming: **the
refusals that remained after a lowering gap closed were mostly `can_emit` being
stricter than the code it stands in for.** The guard exists so a half-built
function is never left behind, not to re-litigate what the emitter supports, and
every arm it lacks is a program that pays for the guard twice.

### Exceptions: why they are not the next cheap item

*Written before the work, and kept as written. The design note after it revises
two of the three consequences claimed below, and the work has since landed — see
the end of that section.*

They are the largest remaining blocker — 16 programs, 9 of them blocked by
nothing else — and they are not a lowering gap but a design question the IR does
not yet have an answer to.

pyib does not unwind. A raising operation sets `pyib_exc_type` and the *next*
propagation check branches to the enclosing handler's landing pad, which resets
the operand-stack pointer to the depth the exception table records and pushes the
exception. That works because the emitter's operand stack is memory. In SSA there
is no stack to reset: the values live across the range are ordinary values, and
every raising instruction inside the range is an edge into the handler carrying
them. So the handler block needs parameters, every call becomes a terminator, and
the exception table's ranges have to align with block boundaries.

Measuring the tables in `tests/` says the easy subset does not exist. Across the
16 non-generator units that contain a real `try`, only 78 of 296 entries are
`depth 0`, and every `try`/`except` also generates a `depth 1, lasti` cleanup
entry covering its own handler — 210 of the 296. So "handlers whose entry depth
is zero" would cover no whole program. It is a real piece of work — the first
that changes the IR's shape rather than adding to it — and it wants its own
design note before any code. That note is the section below, and it revises two
of the three consequences claimed above.

### Exceptions in the IR: the shape, settled before the code

Three consequences closed the section above: the handler block needs parameters,
every call becomes a terminator, and the exception table's ranges have to align
with block boundaries. Measured against the tables the suite actually compiles,
**the first holds, the second is avoidable and costs more than it buys, and the
third is real but weaker than it sounded** — the alignment is to the entry
*covering* each instruction, not to the ranges themselves. Every number below is
over the 88 programs the suite compiles, at this commit.

**Where a raise comes from today.** Three places, and the third is what decides
the shape:

1. **A callee that raised.** `emit_propagation_check` reads `pyib_exc_type` after
   the call and branches to the pad or to a fresh continuation block.
2. **`RAISE_VARARGS` / `RERAISE`.** Always transfers; `emit_raise_transfer`
   terminates the block outright.
3. **An operation pyib raises from inside its own emitted code.**
   `emit_index_bounds_check`, `emit_missing_key_check`, `emit_zero_division_check`
   compare, branch, build the instance in the taken arm, and jump straight at the
   pad — all *within* one bytecode instruction's emission.

The third is the constraint. A design in which the raising *IR instruction* is
itself the transfer has nothing to offer these: they raise from inside a helper
that runs while a single `Subscript` is being emitted, and a helper cannot be a
terminator. Whatever the IR says, the landing target has to be reachable from
arbitrarily deep inside one instruction's codegen — which means it is a property
of the block, not of the instruction.

**What the pad does, and which parts survive.** Per distinct table target, today:
set `sp` to `entry.depth`; load `pyib_exc_type`/`pyib_exc_value` and copy them
into `exc_current`; push a placeholder if the entry records `lasti`, then push the
instance as `TAG_EXCEPTION`; clear the in-flight flag; branch to the handler's
first block. Only the first line fails to survive SSA. There is no `sp` to
rewind: the values live across the range are ordinary SSA values, so "unwind to
`depth`" becomes "hand the bottom `depth` values to the handler", which is an
edge with arguments. The rest is a landing pad's ordinary body and becomes one
instruction.

**The shape.**

```rust
pub struct Block {
    pub params: Vec<ValueId>,
    pub insts: Vec<Inst>,
    pub term: Terminator,
    /// Where a raise *anywhere in this block* lands, and what the handler
    /// inherits from the operand stack. `None` means it leaves the function.
    pub handler: Option<Handler>,
}

/// The one edge no terminator names: taken from wherever in the block the
/// raise happened, which is why it hangs off the block.
pub struct Handler {
    pub block: BlockId,
    pub args: Vec<ValueId>,
}
```

`handler` on the block is what the top-level *The IR* sketch already chose over
invoke-per-call. What that sketch lacks is `args`, and without them the choice
does not work at all: block parameters are the only way a value crosses an edge
in this IR, so an argument-less exceptional edge cannot hand the handler the
`depth` values the table says it inherits. The sketch's own soundness rule — "a
value defined in a block is not live into that block's handler unless passed as a
handler block parameter" — is exactly this field; it was written before there was
anything to pass it with.

Seven instructions and one terminator:

```rust
Catch      { dst }                  // the pad's body, as an instruction
ExcMatches { dst, exc, cls }        // CHECK_EXC_MATCH
ExcHandled                          // POP_EXCEPT: nothing is in flight now
ExcClass   { dst, name }            // `except ValueError`, LOAD_ASSERTION_ERROR
MakeExc    { dst, cls, args }       // the instance a `raise` transfers with
SetCause   { exc, cause }           // `raise X from Y`
Raise      { exc }                  // put it in flight; the terminator transfers
Reraise                             // RERAISE, and the bare `raise`

Terminator::Propagate               // leave the function with one in flight
```

`Reraise` takes no operand because pyib keeps the exception being handled in a
global pair rather than on the stack. It is the same instruction for `RERAISE` —
which CPython emits at the end of every handler's cleanup — and for a bare
`raise`, because the emitter reaches `emit_reraise` for both.

**`Catch` is an instruction, not a block parameter.** The exception is produced by
the transfer, so no edge can carry it — the same situation as `ForIter`'s
element, which is a block parameter the verifier exempts from the arity rule.
Doing that twice would mean a second arity exception and a second "produced by
the terminator" case in codegen, for a value that no edge carries either way. As
a first instruction it is an ordinary `dst`: the lattice tags it `Exception`, the
printer needs no special case, and `Handler::args` matches the target's `params`
exactly.

**`Raise` is not a terminator either.** `raise ValueError(x)` lowers to
`ExcClass`, `MakeExc`, `Raise`, and then an ordinary `Jump` to `handler.block`
with `handler.args` — or `Propagate` where the block has no handler. So the
explicit raise and the implicit one leave through the same edge with the same
arguments, and `Propagate` is the only terminator this adds. An *implicit* raise
in a block with `handler: None` needs nothing at all, because leaving the
function on a set flag is already what the IR path emits today (`ir_codegen.rs`
calls `emit_propagation_check` after every call, and every unit it can lower has
an empty table, so the check always propagates).

**Three verifier rules, all local:**

1. A handler's `args` supply the target block's `params` one for one — the same
   rule every other edge obeys, with no arity exception of the kind `ForIter`
   needs, because `Catch` rather than the edge produces the exception.
2. Every handler argument is either a parameter of the raising block or is
   defined before that block's first possibly-raising instruction. This is the
   dominance obligation the exceptional edge carries, in a form that needs no
   dominator tree: the edge can be taken at *any* raising point in the block, so
   an argument defined after the first of them does not dominate the transfer.
   LLVM would reject the resulting phi somewhere far away; this rejects it at the
   pass that built it.
3. A handler block is entered only with an exception in flight, and `Catch`
   appears only at the top of such a block. The exceptional edge guarantees it
   by construction; an ordinary edge into a handler is legitimate from exactly
   one place, an explicit `raise`, whose block ends in `Raise` or `Reraise`
   before it jumps. Anything else would reach `Catch` with the last exception
   raised anywhere, or with none — and CPython never emits it: of the 301
   distinct handler targets in `tests/`, **none** is also the target of a jump.

**What the lowerer does.**

* `leaders` takes the exception table, as `build_cfg_leaders` already does for
  the emitter: every `target` is a leader, and so is every point where the
  *covering* entry changes. `covering_entry` stays the one implementation both
  paths call.
* A block's `handler` is read off the covering entry of its first instruction:
  `Handler { block: target, args: stack[..depth] }`, with the stack taken where
  the last bullet below says.
* A handler block's own prologue: its `params` are the `depth` inherited values;
  then a `Const` placeholder is pushed if the entry records `lasti`; then `Catch`
  pushes the exception. Nothing about `lasti` reaches the IR types or codegen —
  it is a stack slot, and the IR has stack slots only as values.
* `PUSH_EXC_INFO` emits nothing: it pushes a `Const::None` placeholder *below*
  the exception, in the lowerer's simulated stack. What CPython puts there is the
  previous exception info, which pyib keeps in the `exc_current` globals, so the
  value is dead. Its *slot* is not — it is precisely what a `depth 1` cleanup
  entry counts, which is why 210 of 296 entries are `depth 1` rather than 0.
* `POP_EXCEPT` pops that placeholder and emits `ExcHandled`. `CHECK_EXC_MATCH`
  becomes `ExcMatches`. `DELETE_NAME`/`DELETE_FAST` emit nothing at all, which is
  what the emitter's arm already does (`Ok(())`) — and `except E as e` generates
  one, which is why they belong in this change and not a later one.
* An exception class is a **value**, not a pending callee, because that is what
  the emitter makes it: it pushes a `TAG_EXC_CLASS` payload and lets the `CALL`
  read its callee off the stack. Both shapes need it — `except ValueError` never
  calls anything and `raise ValueError(x)` does — so a `PUSH_NULL` marker in
  front of one is converted rather than dropped, and the call that finds it
  builds a `MakeExc` from the class beneath its arguments.
* The arguments are read at the block's **first possibly-raising instruction**,
  not at its entry. `PUSH_EXC_INFO` is why the distinction exists: it replaces
  the very slot a `depth 1` cleanup entry inherits, so an edge taken before it
  and one taken after it would carry different values. In practice it never
  forces anything — all 79 of them in `tests/` sit *at* a handler target, so the
  replacement happens at the top of a block, before anything there can raise —
  so the lowerer *refuses* a block whose handover changes mid-block rather than
  splitting it there. Refusing costs a unit the emitter still compiles; the
  refusal is the signal that a program has finally needed the split. The only
  other candidates are three `SWAP`s in `strings_utf8.py`.
* A covered block that cannot raise **still carries the edge**. `42 // 2` is
  folded to a constant before pyib sees it, so `try: z = 42 // 2` contains
  nothing that can raise — and its handler is still live code that the statement
  after the `try` is reached from, so a CFG without the edge would have an
  unreachable block branching into live code. The handler is what the table says
  it is, whether or not this compiler can get there.
* Refuse when `entry.depth` exceeds the simulated stack: that is a miscount, not
  a program to compile.

**What codegen does.** One landing pad per block that has a handler — not per
raise site, and not per table target as today. The pad is then the single LLVM
predecessor of the handler block for that raising block, so the handler's phis
take exactly one incoming per raising block and `wire_edge` needs no change
beyond being called from the pad. `emit_raise_transfer` also needs no change:
helpers that raise from inside an instruction jump at the block's pad exactly as
they jump at the table's pad today. `Catch` emits the pad's current body minus
the `sp` store. `uses_exceptions` still gates everything, so a program with no
handlers anywhere emits no checks and no pads, and `fib.py` stays byte-identical.

**The measurements this rests on.** Over the 63 refused units that carry a table
(402 entries), and separately over the 16 non-generator units that contain a real
`try` (296 entries), which is the population the work is actually for:

| | all 63 units | the 16 `try` units |
|---|---|---|
| entries | 402 | 296 |
| `depth 0` | 141 | 78 |
| `depth 1` | 210 | 210 |
| `depth ≥ 2` | 51 | 8 |
| `lasti` | 276 | 213 |
| distinct handler targets | 301 | 220 |
| targets themselves inside another range | — | 142 of 220 |
| targets named with two different depths | 0 | 0 |
| targets named with two different `lasti` | 0 | 0 |

The two zeroes are what make a handler block well-defined: one target, one
parameter list. Had a target been reachable at two depths it would have needed a
copy per depth, and the design would be a different one.

The other 47 units are generators and inlined comprehensions, whose tables are
pure cleanup — `LOAD_FAST_AND_CLEAR` restoring a shadowed local, or a generator's
close path — with no `try` in the source at all. Worth knowing before starting:
**an exception table is not evidence of a `try`,** and comprehension support and
exception support are the same machinery.

Inside those 16 units, of 1,736 instructions covered by some range: **376 can
raise in pyib**, 514 can raise in CPython but not in pyib (`LOAD_NAME` has no
`NameError` here, `LOAD_ATTR` no `AttributeError`), and 846 cannot raise at all.
The IR must inherit pyib's set, not CPython's, or the two paths diverge on a
program the differential suite cannot distinguish — the emitter's set is exactly
the call sites of `emit_propagation_check` plus the three checks named at the
top. That set is `Inst::can_raise`: a call of any shape, a division, a subscript
load or store, and an attribute read (which reaches `emit_property_load`, and so
a call). It errs wide where the emitter's check is conditional, because a
handler edge that is never taken costs a block and a missing one loses an
exception.

And the alignment claim, which is the one that changed:

| | blocks |
|---|---|
| those 16 units today | 404 |
| aligned to the covering entry | 635 |
| plus any `stack[..depth]` split | 635, and at most 638 |
| invoke-per-call instead | ~780, and every call result becomes a block parameter |

Before alignment, 375 of the 376 raising sites already inherit their handler's
slots as values live at block entry; the single exception is the body of the
`with` in `file_reading.py`, where `BEFORE_WITH` pushes the `__exit__` the
`depth 1` entry inherits *inside* the same run. After alignment it is 376 of 376,
because splitting at the range start is exactly what turns that value into a
block parameter. That one counterexample is the argument for rule 2 being
checked rather than assumed.

**Why not invoke-per-call.** The block count is the least of it — 635 against
780 is not an argument. The two that are: a helper that raises from inside one
instruction's emission has no terminator to be (above), and `Invoke` would make
every call's result a value produced by a terminator, so every call result
becomes the successor's trailing block parameter. The tag lattice would then
recover each call's tag by joining edges instead of reading the instruction that
defines it, and codegen would build a phi where it now builds a value. That is a
large change to three passes to express something the `handler` field expresses
by doing nothing.

**What it buys, measured.** Today 60 of the 88 programs are emitted entirely from
the IR and 135 units are refused, 51 of them class bodies. Counting a unit as
solved when *every* blocker it has falls inside the scenario:

| scenario | units | programs touched | fully IR-emitted |
|---|---|---|---|
| handler opcodes + the table | +7 | 5 | **+3** |
| ... plus `DELETE_NAME`/`DELETE_FAST` | +14 | 10 | **+8** |
| ... plus the comprehension cleanup pair | +22 | 14 | **+10** |
| ... plus `with` | +24 | 16 | **+11** |

The second row is why `DELETE_NAME` is in this change: two arms that return
`Ok(())` double what the exception work is worth. `except E as e` emits one —
CPython deletes the bound name in an implicit `finally` — so seven further units
have it as their only remaining blocker. The three programs the first
row completes are `exceptions_basic`, `exceptions_control` and
`branch_tag_merge` — and `exceptions_control` is `finally`, `else`, nested
handlers and a raise inside a loop, none of which needs anything beyond what is
described here. `finally` in particular is not a separate feature: CPython
compiles it to a duplicated body plus a handler that runs the cleanup and
re-raises.

**One case the depth rule refuses, and why it is not a bug to fix cheaply.**
`entry.depth` counts *CPython's* stack slots. pyib's operand stack is shallower
wherever a call is pending, because a call's `NULL` marker and its callable ride
the callee stack rather than the value stack — so `print([f(n) for n in ns])`,
where 3.12 inlines the comprehension into the enclosing frame, carries a
`depth 4` entry over an IR stack two deep. Mapping one onto the other means
knowing how many slots each pending callee stands for, which differs per callee
shape (a method leaves `method, self`; a module reference leaves the module; an
exception class leaves the class as an ordinary value under its marker), and
guessing it wrong would hand a handler the wrong values on a path no test takes.
So the lowerer refuses, and four module bodies keep the emitter path.

Worth recording that the emitter has the same asymmetry and papers over it: its
landing pad sets `sp` to a depth its own stack never had. That is harmless only
because a comprehension body that raises is a path nothing exercises. Neither
back end is right here; one of them says so.

**What this deliberately does not do.** `with` (`BEFORE_WITH`,
`WITH_EXCEPT_START`) and generators stay out; `except*` is not modelled at all.
Tracebacks stay a single stderr line. And `exc_current` stays a global pair,
which means the exception a bare `raise` re-raises is the most recent one caught
anywhere rather than the one this handler caught — an inaccuracy the emitter
already has, inherited here deliberately so the IR path and the emitter can be
compared by running both.

**The order of work.** Each step is testable on its own, and the first four need
no LLVM context:

1. `DELETE_NAME`/`DELETE_FAST` as no-ops in the lowerer, and out of `blockers`.
   Independent of everything else here.
2. `leaders` takes the table: handler targets, and every covering-entry change.
   A unit with a table is still refused after it, so nothing that lowers reaches
   the new rules and the change is inert — checkable only by unit-testing
   `leaders` and `covering_entry` on hand-built tables, which is the right place
   for it anyway. (The `stack[..depth]` split needs the handler arguments and so
   belongs with step 4.)
3. `Block::handler`, `Handler`, the three verifier rules, printer support. Hand-built
   `Func`s assert each rule rejects.
4. Lowering: the raise side (handler edges, `Raise`, `Propagate`) and then the
   handler side (`Catch`, `ExcMatches`, `ExcHandled`, `ExcClass`, `MakeExc`,
   `SetCause`).
5. `Tag::Exception` and `Tag::ExcClass` in the lattice — what makes `except E as
   e:` bind something whose `e.args` and `str(e)` resolve, which is the same
   reason the emitter gives the pad's push a known tag. Neither sits under
   `Object`: an exception has no attribute slots, and its own runtime tag is
   what routes `e.args` to the exception tables instead.
6. Codegen: the per-block pad, `Catch`'s body, and the `can_emit` arms. Last,
   and the only step that can be checked only by running the suite both ways.

*Step 6 has landed, and with it the whole thing.* **68 of the 88 programs are
now emitted entirely from the IR, against 60 before** — every `try`/`except`
program in the suite included, and the differential suite passes with the flag
on. `.text` comes out within noise of the emitter's on the programs that moved:
5,523 against 5,523 on `exceptions_basic`, 8,857 against 8,889 on
`exceptions_control`, 19,381 against 19,349 on `exceptions_raising_ops`.

The trick that made the pad cheap is worth recording. The emitter's raise
machinery — `emit_propagation_check`, `emit_raise_transfer`, and the three checks
that raise from inside an instruction — finds its landing pad by asking the
*unit's exception table* which entry covers the current offset. So codegen
installs, per IR block, a **table of one** covering every offset and pointing at
that block's pad. Every check and every transfer those helpers emit then lands in
the right place without any of them knowing an IR exists; a block with no handler
gets an empty table, which is exactly what makes `covering_entry` answer `None`
and the helpers return with the exception still in flight. `Catch` is the pad's
old body minus the `sp` rewind and the pushes.

Two `can_emit` arms are new, and both are the same shape as the ones the
`can_emit` section below describes. An attribute named `args` or `__cause__` is
read out of the exception tables when the receiver is provably an `Exception`,
and **refused when it is not** — the emitter has a flow-sensitive tag where the
lattice has a whole-program join, so at module level, where `except E as e` also
stores `None` to `e` in its cleanup, the join is `Top` where the emitter knows
`Exception`. Sending that to the instance-attribute path finds no slot and traps,
which is exactly what `e.__cause__` did before the arm existed. Those two reads
are the only `ir-skip:` lines left in the whole suite that mention exceptions.

*Steps 1 to 3 have landed.* `DELETE_NAME`/`DELETE_FAST` took
`opcode:DELETE_NAME` out of the blocker census (8 units to 0, none of which
lowers yet — every one of them also has a table). `leaders` now takes the table,
and `covering_entry` moved into `ir::lower` with `exceptions.rs` delegating to
it, so the rule that decides which handler owns an offset has one implementation
rather than one per back end. `Block::handler`, `Handler`, `Inst::can_raise` and
`Block::first_raising` exist, with the arity, availability and
no-ordinary-predecessors rules in the verifier and the handler on the printer's
block header.

One thing was added that the plan above does not list, and it is what made step
4 landable on its own: **`can_emit` refuses any function that raises** — a
handler on any block, a `Propagate`, or any of the eight instructions. Until step
6 there is no per-block pad, so a raise would branch nowhere; with the guard, a
unit whose handlers the lowerer builds simply keeps the emitter path and shows up
as an `ir-skip:` line.

*Step 4 has landed too.* Every exception blocker is gone from the census —
`exceptions` 65 units to 0, `RERAISE` 65 to 0, `PUSH_EXC_INFO` and `POP_EXCEPT`
17 each to 0, `CHECK_EXC_MATCH` 14, `RAISE_VARARGS` 8,
`LOAD_ASSERTION_ERROR` 1 — and 16 more units lower: 295 to 311, in 1,537 blocks
against 909. All 16 then stop at the guard, so `ir-skip:` names the handler and
nothing reaches codegen: both suites still pass either side of the flag and the
emitted binaries are unchanged. What is new is that the verifier now sees every
one of those functions, and accepts them.

*Step 5 has landed.* `Tag::Exception` and `Tag::ExcClass` are leaves of the
lattice, produced by `Catch`/`MakeExc` and `ExcClass`, and `known_tag_of` maps
them to `TAG_EXCEPTION` and `TAG_EXC_CLASS` so an emitter helper on the IR path
takes the same decision it would have taken on its own. `e.args` is the one
attribute the lattice can answer — the args tuple is built when the instance is
— so a `GetAttr` on an `Exception` is `Tuple` where every other attribute is
`Top`. In a function it all chains:

```
    %17 = load e                                 ; Exception
    %18 = %17.args                               ; Tuple
    %21 = builtin str(%20)                       ; Str
```

At module level the same `e` comes out `Top`, and the reason is worth recording
because it looks like a missing rule and is not: `except E as e` ends with an
implicit `e = None; del e`, so the *global* is joined over an `Exception` store
and a `None` store. The per-unit pass is flow-sensitive and reads the load before
the store; the whole-program global join cannot be. Binding a handler's exception
to a module-level name is the case that stays unspecialised.

Three things the plan did not anticipate. Two are above: a covered block that
cannot raise still needs its edge, and a handler reached only by an explicit
`raise` still needs `Catch` — so "is a handler" is *entered with an exception in
flight*, not *named by some block's `handler` field*. The third is the marker
that says a call is coming, which for an exception class is spelled three ways
and cost two refusals before it was right: a separate `PUSH_NULL`, bit 0 of
`LOAD_GLOBAL` (which is how `raise ValueError("x")` inside a function is
written), and *nothing at all* for `LOAD_ASSERTION_ERROR` — which pushes the
class, so the marker has to be invented at the load and dropped again by the
raise when a message-less `assert` never calls it. The emitter carries the same
special case as `CallTarget::AssertionError`; the lowerer now carries it too, and
a test pins all three.

**A worked example**, printed by `PYIB_EMIT_IR` rather than written by hand. The
first `try` in `tests/exceptions_basic.py` — a bare handler over a division —
has two entries, `4..30 -> 106 [depth 0]` and `106..126 -> 130 [depth 1] lasti`:

```
  bb0:  ; offset 4  handler bb7
    %10 = const 10                               ; Int
    %11 = const 0                                ; Int
    %12 = %10 // %11                             ; Int
    store global x = %12
    %13 = load global x                          ; Int
    %14 = builtin print(%13)                     ; None
    jump bb1

  bb7:  ; offset 106  handler bb9(%16)
    %15 = catch                                  ; Top
    %16 = const None                             ; None
    %17 = const 1                                ; Int
    %18 = builtin print(%17)                     ; None
    jump bb8(%16)
  bb8(%19):  ; offset 126
    handled
    jump bb1

  bb9(%0):  ; offset 130
    %20 = catch                                  ; Top
    %21 = const None                             ; None
    handled
    reraise
    propagate
```

`bb7` inherits nothing (`depth 0`), and takes its exception from `catch` rather
than from the edge. `bb9` inherits one value, and it is `%16` — the placeholder
`PUSH_EXC_INFO` left where the previous exception info would be. Nothing reads
it. It is a block parameter anyway, because the table counts its slot; it is
defined before `print`, the block's first raising instruction, which is what rule
2 is for; and `%21` beside it is the `lasti` slot, a constant that exists so the
handler's stack positions line up. That is the whole design in three blocks.

`bb8` is where the covering entry changes — `POP_EXCEPT` is outside the cleanup
range — and it is the block split that "align to the covering entry" means.

### Codegen from the IR

`src/compiler/ir_codegen.rs`, not `src/ir/`: the IR must not know about
`inkwell`, so its consumer lives with the rest of the emitter. It becomes
`pyib-codegen` at the crate split.

Under `PYIB_USE_IR=1`, **all 56 units the lowerer accepts** across the 80 test
programs are emitted from the IR, and the entire differential suite passes —
same stdout, same exit codes, the four fuzzers included. On `fib.py`, which is
emitted entirely from the IR, `.text` comes out **byte-identical** at 1,573 and
the runtime is within noise of the emitter's (288ms against 285ms). That
equivalence is the point of the stage; the flag stays off only because coverage
is partial, and widening it is now purely a lowerer problem.

*Since then: **369 of 380 units lower and verify, 367 of those are emitted, and
79 of 89 programs come entirely from the IR** — exceptions, inlined
comprehensions, generators and `with` included.*

That denominator used to be every code unit, which flattered nothing and hid
the worklist: a **class body** is a recipe `collect_classes` reads at compile
time and *neither* path emits, so counting one as "not lowered" is counting a
unit with no code to generate. There were 51 of them against 11 real refusals,
so the list to work down was 80% noise. `Lowered::Skipped` is now a separate
outcome from `Refused` — the first says nothing is generated here, the second
names a capability the IR does not have yet. What is left is short enough to
print:

| refusal | units |
|---|---|
| a handler's depth counts stack slots the IR does not have (a comprehension inside a call) | 4 |
| `.args`/`__cause__` read on a receiver that may be an Exception | 2 |
| a block entered with 1 value on one path and 0 on another | 1 |
| the lowerer's operand stack underflowed | 1 |

*"The callee is a value, which needs an indirect call" was the top of that list
at 5 units. It is gone: a function held as a value is `TAG_FUNCTION`, and a
`CallValue` on it switches over the program's functions. What still refuses is
the same phrase for a **builtin** or **`range`** used as a value, and a generator
function used as one — those are separate features and keep their own message.*

**Calling a value the lattice could not settle.** The switch above needs to know
*which* switch to emit, and the tag is what says so — a class is constructed, a
function is dispatched by index, a closure is dispatched by its first element
with its cells handed over beside it. So a callee with no tag had no arm, and
that is the shape of every **decorator**: the wrapper reads the function it
decorates out of a cell, a cell is a one-element list, and an element load
carries no tag. `Top` failed from the other end — it was routed to the class arm
alone, so a program whose unknown callee turned out to be a function reached a
switch that could not name it.

The answer is to ask at runtime what could not be settled at compile time: one
switch over the tag the value is already carrying, with an arm per callable
shape and a trap on everything else. Each arm is the emitter that shape already
had, so nothing is duplicated, and the class arm is emitted only when some class
could take these arguments — where a *proved* class callee that nothing can
construct is a compile error, an unknown one simply cannot have been a class.

Two facts had to come with it, and neither is about closures:

* **A global assigned from a call had no tag at all**, because `infer_global_tags`
  ran *before* the return fixpoint rather than inside it. `c = make_counter()`
  could only join `Top`, so a closure in a module global refused where the same
  closure in a local compiled. The global pass is a round of that fixpoint now,
  rebuilt from scratch each round like the other two — joining onto the seeded
  answer would freeze the `Top` the seeding round produced, which is the same
  trap the returns and parameters already avoid this way.
* **A `def` whose name a decorator rebinds stops naming its unit.** `@logged def
  triple` is a `CALL` and then a store of `triple`, so the name holds what the
  decorator returned; resolving it to the unit called the *undecorated* function
  and printed a plausible wrong number with no refusal anywhere. CPython's
  bytecode distinguishes the two stores by what precedes them — a plain `def`
  ends in `MAKE_FUNCTION`, a decorated one in the decorator's `CALL` — so the
  rebound names are collected once (`rebound_functions`) and read by both the
  set of names that resolve to a unit and the set that gets global storage.

The `CALL` itself needed one more thing. A decorator is pushed with **no
`PUSH_NULL`**, so CPython's callable and its NULL slot are not where every other
call puts them: the decorated function rides in the slot the NULL would occupy,
and `CALL 0` means "the value two below, applied to the one below". The lowerer
keeps pending callees on a stack of their own, so this arrives as a `CALL` with
*nothing pending* — which is exactly the condition, since every shape that
pushes a NULL leaves a pending callee. A class decorator is refused there rather
than lowered: a class is compile-time, so what a decorator would be handed is
the stand-in `LOAD_BUILD_CLASS` left behind, and decorating a zero is a wrong
answer where a named refusal is available.

One thing the closure design had claimed cost nothing turned out to cost one
line: a closure is a list, but it carries `TAG_CLOSURE`, and `mark_value`
switches on the tag — so a closure held in a module global was a root that
marked nothing, and its row was swept at the first safepoint. Nothing had found
it because a safepoint only exists where no function frame is live, so a closure
in a *local* is never at one; a closure in a global is, and could not be held
there until the tag work above landed. The arm is the list arm, and
`tests/nested_functions.py` keeps a closure across a module-level loop so that
the next omission of that kind fails under `PYIB_GC_STRESS=1` rather than in
someone's program.

What this does *not* reach: a decorated **method** (the class table is built
structurally, so `scale` is no longer a method of any class) and a wrapper
taking `*args` (a star call through a value). Both refuse by name.

**Generator expressions.** A genexp is a nested *generator* unit — both halves
already existed, and what was missing was the shape joining them. CPython builds
one as `MAKE_FUNCTION`, the outermost iterable, `GET_ITER`, `CALL 0`: the same
no-`PUSH_NULL` convention a decorator uses, with the iterator riding where the
NULL would be. Recognising that shape *at the `CALL`* is guessing — the callee
still pending belongs to the enclosing consumer (`sum`), or to the NULL marker a
module-level genexp pushes, and each shape hides it at a different offset. So
the construction is recorded at its `MAKE_FUNCTION` instead, and the zero-argument
call whose value-two-below is exactly that record closes it into a `MakeGenerator`
with the iterator as `.0`. Nothing else is consumed, which is the whole point; a
stack of records, because one genexp's iterable can be another genexp. Siblings
share CPython's `<genexpr>` qualname, so the bridge suffixes repeats
(`<genexpr>.1`, ...) in code-object order and an occurrence counter at
`MAKE_FUNCTION` asks for its own — compiler-generated names only, since a
repeated *written* name is Python's shadowing (`tests/redefinition.py`), and a
renamed parent carries its children's qualnames with it, because CPython derives
those from the parent's original path.

The body needed one instruction that is not there. CPython hands the unit its
outermost iterable *already iterated* — the `.0` parameter — so the body's
`FOR_ITER` has no `GET_ITER` before it, and codegen had no iterator state to
drive. Synthesizing one is not enough: it must go in the block *before* the loop
header, because a generator's header re-runs across every suspension and setup
among it resets the position to zero — the generator yielded its first element
forever. Every working generator keeps its `GET_ITER` in a pre-header for
exactly that reason; the synthesized one goes where `GET_ITER` would have been,
and the header reads it under the parameter name it always had.

One pre-existing crash came with the territory: `sum`, `list`, `sorted`, `any`
and their peers read list tables directly, so a generator argument — `list(g())`
included, no genexp required — read its id as a list id and died as an internal
error. Those builtins now drain a generator argument into a fresh list first,
eager like `map` already was.

**`sorted(xs, key=f)`** is the one builtin call that takes keywords, and it
works the way a keyed sort has to work in an AOT compiler: the callable is a
*program function*, so the keys cannot be computed inside a C runtime function.
They are computed by emitted code instead -- one loop, each element dispatched
through the value-call switch, which is `map`'s shape and shares its helper --
and the runtime then sees two parallel lists. `pyib_sorted_by` is the same
stable bottom-up merge as `pyib_list_sort`, comparing keys; `reverse=True`
flips every comparison rather than reversing the result, because CPython's
documented stability under `reverse` keeps equal keys in their original order,
and a post-sort reversal would not.

**Attribute reads on an unsettled receiver** came off that list the way the
other refusals have: by calling what the emitter calls. The lattice's
whole-program join is weaker than the emitter's flow-sensitive tag — at module
level `except E as e` also stores `None` to `e` in its cleanup, so the join is
`Top` where the emitter knows `Exception` — and guessing instance-or-builtin
would be a wrong answer rather than a slow one. But the emitter, standing in
exactly that position, dispatches on the tag at *runtime*
(`emit_dynamic_load_attr`), so routing to it cannot make the two paths disagree.
The refusal now covers only receivers that helper has no arm for, which is
everything but a Path. A *write* needs no arm at all: `emit_store_attr` assumes
an instance whenever the tag is unknown, so refusing sent the unit back to code
that does the identical thing — including the identical bug if a Path ever
reaches it, which is one place to fix rather than two.

That equivalence is now checked rather than remembered. `tests/run_compare.py`
compiles every test **both ways in one invocation** and compares the two
backends against each other as well as against CPython, the four fuzzers
included. Backend-against-backend is the stronger of the two statements: it says
the IR path changed a program's meaning, whichever side CPython agrees with, and
it is exactly the invariant this stage maintains. Reading the flag from the
environment meant a suite run only ever exercised whichever path the caller
happened to set, so anything that broke under the flag alone was invisible to
whoever ran it once — the emitter build now has `PYIB_USE_IR` stripped from its
environment rather than inherited, or `PYIB_USE_IR=1 python3 tests/run_compare.py`
would run the IR path twice and report the agreement as proof.

**`UNPACK_EX` needed no instruction, which is the second time that answer has
come up.** `head, *middle, tail = xs` looks like it wants one — the emitter
builds the starred list with a loop of its own — but the star is a *slice* and
the fixed targets are subscripts, and where the slice stops depends on the
length, so `len` becomes an ordinary value and `len - after` ordinary
arithmetic. That is the same shape `UNPACK_SEQUENCE` already had, and the same
answer `with` gave: the construct is stack discipline over instructions that
exist.

One correction the differential suite made, and it is the sort only running the
code finds: slicing a tuple gives a tuple, but **a star target is a list
whatever it unpacked** — `a, *rest = (1, 2, 3)` binds a list in CPython. So the
slice is copied through `list()`, which is what the emitter's own allocation
does anyway. 74 of 88 programs.

**One table, three readers.** Adding a builtin type meant editing it into every
place that asks a question about one — `Path` measured 38 sites across 12 files
— and three of those sites ask the *same* question in different words: which
code handles `(receiver tag, member name)`. The emitter's routing, `can_emit`'s
guard, and the lattice's result tags each carried their own copy, and every time
they disagreed the compiler broke in one of two ways: a chained call falling
back over a receiver the first call had proved, or a guard relaxed further than
the emitter reached, which is how a proven path reached `emit_method_call` and
failed *during emission* with "no class defines a method named 'mkdir'".

`src/ir/builtins.rs` is that answer written once. It sits in the IR for the
reason everything there does: what members a type has is a fact about the
language, it depends on nothing but `std`, and the emitter is a consumer of
facts rather than their owner. What it deliberately does not hold is how to emit
any of it — the table says a `Path` has `mkdir` and that `open` evaluates to a
`File`; `emit_path_method` says what `mkdir` does. Names and types are the
language's; code generation is the back end's.

The split that matters is in `builtin_method_kind`: *which type has the method*
is the table's answer, *which emitter handles it* is codegen's. That is what
keeps the table free of `inkwell` and keeps codegen from carrying a second copy
of every method name — the copy that drifted. Two attribute guards collapsed
into one rule with it, and the one piece of knowledge that could not move is
named as such: only the compile knows which builtins a program can actually
produce, so `ambiguous_builtin_member` asks the table which types claim a name
and the compile which of those are present. Refactor only — same 73 of 88
programs, same five refusals, one new test pinning the table.

**`*args` is two features that look like one.** The callee side is a parameter
the lattice must *not* count: it arrives as one more `(value, tag)` pair, but no
caller passes it positionally — the spare positionals are packed into a tuple at
the call site — so counting it in `param_count` would have the parameter
fixpoint join the first spare argument's tag into a local that always holds a
tuple. `Func::vararg` names the local instead, and codegen binds the extra pair
after the loop.

The call side is the harder direction, and the emitter had already drawn the
line: the argument count is only known at runtime, so nothing can be bound
against a parameter list fixed at compile time. Exactly two shapes work — a
builtin that takes a sequence by design (`os.path.join`), and a unit whose only
parameter is `*args` — and `StarCallee` names those two rather than leaving
`can_emit` to rediscover them. `INTRINSIC_LIST_TO_TUPLE` needs no instruction:
lists and tuples share storage, so `tuple(xs)` is the whole conversion.

**The side channel that wasn't.** `BUILD_SLICE` looked like it needed the same
compile-time id the argparser does — the emitter gives a slice one, with nine
allocas behind it. It does not. That machinery exists only to carry three values
from `BUILD_SLICE` to the subscript that consumes them, and in SSA they are
values already: `Inst::Slice` names its step alongside its bounds, exactly as
`MakeRange` names its start and step instead of leaving them in
`UnitState::range_args`. The parts wait in the lowerer between the two opcodes
and the subscript picks them up; a slice that goes anywhere else is refused by
name rather than read as a number.

Which splits what looked like one problem into two with different answers. A
*decomposable* side channel — a slice, a range — becomes operands, and the
channel disappears. An argparser id does not decompose: it indexes a registry of
argument definitions accumulated across `add_argument` calls, so it is a genuine
compile-time entity and wants a whole-program map from global name to id, the
shape `GlobalTags` already has. Two features, two mechanisms, and neither is the
generic "IR side channel" they looked like together.

**`add_argument` is the one that did not fall to the same pattern, and the
reason is worth knowing.** Paths and files needed a tag and an extraction; an
argparser needs a *compile-time id*. Its payload indexes a registry of argument
definitions built while compiling, and the methods are emitted from that
registry rather than called — so the tag says the payload is an id, and the id
itself only survives while the payload is still an LLVM constant.
`parser = ArgumentParser()` at module level round-trips through a global, and by
the load it is a memory read. The emitter keeps `known_argparser_id_locals`, a
per-local side map, for exactly this; the IR path has no equivalent, so
`can_emit` refuses with that reason rather than letting emission fail. What did
land is the groundwork: `Tag::Argparser`, `emit_argparser_method` extracted the
way `emit_path_method` was, and the id recovered off the constant where there
is one. What is missing is a side channel that survives a global, which is the
same shape as `MakeRange`'s bounds and wants the same treatment.

**So the side channel became a question the IR answers, and the question is not
"what does this value hold" but "which definition does this use see".**
`src/ir/origin.rs`. Once a use resolves to the instruction that defined it,
everything codegen recorded while emitting *that* instruction is reachable again
— the parser id, and whatever the next compile-time id turns out to be — because
the IR already gives every definition a name. The emitter's version of this is a
map keyed by local name, cleared at every jump target; keying it by definition
instead is what lets the fact cross an edge, and asking a pass rather than the
payload is what lets it cross a `store global`/`load global` pair.

Three things it has to get right, and each is a real case rather than a
precaution:

* **A store on one arm only settles nothing.** The join is over definitions, so
  two arms binding the same construction still agree at the merge and two arms
  binding different ones do not — but an arm that writes nothing leaves whatever
  was in the slot, which is why an absent slot means *unknown* rather than
  bottom.
* **A loop header must not be poisoned by the back edge it has not walked yet.**
  The first round has no state for the back edge; treating that as unknown makes
  the header unknown for good, since the lattice only climbs. Joining over
  *reached* predecessors only is what makes `p` still resolve inside a loop.
* **A global is only readable back if exactly one instruction in the whole
  program writes it.** Counted over the bytecode rather than over the lowered
  functions, because a unit that refused to lower still runs and still stores —
  counting only what lowered would call a name sole-written on the strength of
  not being able to see its other writer. Names compare bare (`m:LIMIT` as
  `LIMIT`), which can only overcount, and overcounting costs a specialisation
  where undercounting would emit against the wrong parser.

`test_argparse.py` is the program it unblocks — **75 of 88 now, 356 of the 360
lowered units** — and the shape it unblocks is the ordinary one: a parser built
at module level, used four statements later. The other half of that program is
`add_argument`'s names, which have to be interned constants because the registry
holds string ids; those come off the payload, which is still a constant *there*,
so the two facts arrive by different routes and only the id needed the pass.

What it deliberately does not do is make an LLVM value from one block usable in
another. `MakeRange`'s bounds are runtime values, so reaching them across an edge
is a dominance question rather than an identity one, and "a range whose bounds
were built elsewhere" stays refused. The next consumer is `BUILD_SLICE`, whose id
indexes allocas — those dominate everything, so identity is the whole of it.

**`with` is stack shape and one instruction.** pyib models no
`__enter__`/`__exit__`, so its only context manager is a file that
`Path.open()` has already read in full: leaving the block releases nothing and
evaluates to `False`, which is what re-raises an exception from the body.
`ContextExit` exists as an instruction rather than the constant it lowers to so
that the requirement stays checkable — codegen refuses a manager it cannot prove
is a `File`, which is the check the emitter makes at `BEFORE_WITH` and which
only became possible once `Tag::File` existed.

The bug worth recording is the arithmetic. `__exit__(None, None, None)` comes
out of 3.12 as **`CALL 2`, not `CALL 3`**: the count is of arguments *after* the
callable and its self slot, and here the first `None` sits in the self slot. The
lowerer took the counted arguments and stopped, so the manager stayed on the
stack and the block after the `with` was entered with one value on the normal
path and none on the exception path — reported, precisely, as
`bb3 is entered with 0 value(s) on one path and 1 on another`. Two more values
come off beyond the counted arguments: that `None`, and the manager standing in
for `__exit__`.

**`Tag::Path` and `Tag::File` closed a whole class of refusal, and left the
class behind it visible.** A path's attributes and methods live nowhere near an
attribute storage, so without a tag for one, `can_emit` had to refuse on the
*name*: `p.name` and a class attribute that merely happens to be called `name`
were indistinguishable, and both went back to the emitter. With the tag the
guard asks about the receiver instead — a proven path takes the path emitter,
`Path("a") / "b"` stays a path so `deep.mkdir()` does too, `p.parent.parent`
chains, and `p.open()` gives `with` the file it insists on.

What it did *not* do is move the count, and that is what named the next pass.
Every unit it unblocked hit a second unsettled receiver immediately —
`child_of(root, "a").exists()`, where the receiver is a user function's result
and `CallStatic` was `Top` by construction.

**So returns are inferred whole-program too, and they had to be solved *with*
parameters rather than after them.** `def child_of(p, name): return p / name`
returns a path only once `p` is known to be one, and `p` is known only from the
call sites — either fixpoint run first reads the other's answer as `Top`. The
two now alternate until neither moves, and the returns map is **rebuilt from
scratch each round rather than joined onto the last**: the first round has no
parameters yet, so it answers `Top`, and `Top` is a ceiling a join never comes
back down from. Seeding the next round with it froze the wrong answer — the
symptom was `child_of` staying `Top` while the very same body printed `Path` in
the final report, which is what made the cause obvious.

It is a real join — `Top` the moment any `return` disagrees, no entry at all
when a function's returns are not all visible — because the emitter's optimistic
`function_return_tags` is precisely the inference that failed eight programs
when Stage 4 tried to decode a boxed value with it. Three terminators are
deliberately not joined in: `Propagate`, whose packed `None` the caller's
propagation check redirects past before reading; `Yield`, which belongs to a
generator and is tagged where it is built; and `Trap`, which does not return.

**A better tag exposed a hole behind the guard it relaxed, which is worth
recording as a pattern.** With returns inferred, `child_of(root, "a").mkdir()`
became a *proven* path — so `can_emit` let it through, and emission promptly
failed with "no class defines a method named 'mkdir'". A path's methods were
emitted by an arm written inline inside `emit_call`, not by a helper the IR path
could call the way it calls `emit_string_method` and `emit_list_method`. The
guard knew about paths; the routing behind it did not. That is the failure
`can_emit` exists to prevent, arriving from the unusual direction: not a guard
stricter than the emitter, but one relaxed further than the emitter reaches.

The fix is the extraction the diagnosis named — `emit_path_method`, called by
both paths, so `CallTarget::PathMethod` and the IR's `BuiltinMethod::Path` arm
run the same code. One guard had to move with it: a builtin method with keywords
is refused because those emitters take their arguments positionally and would
drop the names, but `mkdir(parents=True, exist_ok=True)` *only* takes them by
keyword and its helper reads them, so paths are the exception. **72 of 88
programs**, and `pathlib_fs` is one of them.

`can_emit` decides every refusal *before* a block is appended, and has to:
emission cannot be abandoned halfway, because the blocks are already on the LLVM
function and falling back would leave the emitter's entry block behind a
half-built one. It started out rejecting every builtin but `print`; `len`,
`str`, `int`, `float` and `abs` now route to the same helpers the emitter's own
`CallTarget` arms use, so the two cannot disagree about a corner. What is left
in it is arity, an unresolvable call target, and a callee that is a generator —
none of which any currently-lowering unit hits.

`PYIB_USE_IR=1` also prints an `ir-skip:` line per unit that lowered and was
then refused, which is the list to work down. It is empty today.

**One deliberate compromise.** Arithmetic, comparison and calls are emitted by
handing the operands to the existing emitter helpers through a scratch
`UnitState`, rather than by building the float ops in codegen. DESIGN.md wants
codegen dumb — one arm per `Inst` — and this is not that yet. It is the right
first step anyway: those helpers carry semantics that are easy to get subtly
wrong and expensive to find through a differential test (`//` is floored, `+`
dispatches to string concatenation on a runtime tag, `==` has its own rule
order). Reusing them makes the IR path identical *by construction* to the one it
replaces, which is exactly what licenses running the suite both ways and
comparing. Replacing them with direct emission is a follow-up that can then be
validated against a known-good baseline rather than against nothing.

Two bugs worth recording, because both were found by tooling rather than by a
failing program:

* LLVM's own verifier caught an entry block whose terminator was followed by
  allocas — `helper_unit_state` builds its allocas at the builder's current
  position, and the scratch state was being created after the branch.
* `helper_unit_state` leaves `sp` uninitialised, which is harmless for its
  existing callers because none of them push. This one does. An undef `sp`
  means every push writes at a garbage offset, and it surfaced as `fib(40)`
  returning `40`: the comparison driving the base case was reading noise.

**Stage 2 — move analysis into passes.** Retire `analysis.rs`, `pruning.rs`, and
`specialize.rs` incrementally as their logic moves into the tag lattice.

*Started, and earlier than the ordering above suggests: `src/ir/tags.rs` holds
the lattice and a pass that infers one tag per SSA value. It is a prerequisite
for the rest of Stage 1's coverage rather than a successor to it — see the
attribute note under Stage 1.*

`Int` and `Float` sit under `Number` because pyib has one runtime number type,
so the distinction is the compiler's alone. `Bool` deliberately does not: Python
calls it an int, but pyib gives it its own runtime tag, and that tag is what
prints `True` rather than `1`.

The pass is a fixpoint, not a walk, and the reason is worth stating because the
obvious test does not show it. A loop whose body *agrees* with its initialiser
settles in one pass and proves nothing; the case that needs iteration is one
where the body disagrees —

```python
total = 0              # Int before the loop
while c:
    total = total + 0.5   # Float inside it
return total           # so Number, not Int
```

— because the exit block is reached from the header while the header still
believes `total` is an int, and the back edge that widens it is processed
afterwards. A single-pass version answers `Int`, confidently and wrongly.
`a_back_edge_widens_what_the_code_after_the_loop_sees` pins exactly that, and
was written after checking that every other test still passed with the iteration
bound set to one.

**Globals and parameters are inferred whole-program**, because neither is a
fact any single unit can establish. A global's type is whatever *some* unit
stores into it and a parameter's is whatever *some* caller passes, so both are
an outer fixpoint over the lowered program feeding the per-unit pass:
`infer_global_tags` joins over every `StoreGlobal` and `infer_param_tags` over
the arguments of every `CallStatic`, and the per-unit pass then seeds
`LoadGlobal` and the parameter list from them. Parameters build on globals
rather than jointly, since an argument is often a global load and the reverse —
a global assigned from a parameter — is rare enough to leave conservative.

Two things make it sound rather than merely optimistic:

* The parameter fixpoint seeds `Bottom`, not `Top`. `Top` is a ceiling the join
  never comes back down from, so a chain `a → b → c` read on the first round,
  before `b`'s parameter was seeded, would poison `c` permanently. `Bottom`
  means "no caller seen yet" and lets a real tag propagate hop by hop; the
  entries still `Bottom` at the end are parameters no static call reaches, and
  are stripped so codegen falls back to `Top` as before.
* **A function some non-lowering unit calls keeps `Top` parameters.** Joining
  over *visible* call sites only is exactly the way to specialise a function on
  a type a hidden caller does not pass. Any function named by a unit that did
  not lower — a module body blocked on an opcode, a class body, a helper that
  refused — is marked and left alone.

This is what makes a receiver provable often enough to matter: it was worth
218 → 232 units emitted from the IR, and 26 → 36 whole programs.

Everything here depends on nothing but `std`, so the tests build `Func`s by hand
and assert on inferred tags **without constructing an LLVM context**. That is
the property the whole IR was for, and this is the first pass to use it.
`PYIB_EMIT_IR` prints the tags beside the instructions that define them, which
is what makes the lattice checkable against a real program:

```
  bb1:  ; offset 20
    %5 = load total                              ; Int
    %6 = load i                                  ; Int
    %8 = %6 < %7                                 ; Bool
    branch %8 ? bb2(%5) : bb3(%5)
  bb4(%12, %13):  ; offset 38
    %15 = %12 + %13                              ; Int
```

**Stage 3 — `degen`.** Generator lowering as a pass; delete `gen_frame` from the
unit state.

*Design note, measured before any code, in the shape the exceptions one took.*

**What a generator is here.** Every other unit keeps its frame in allocas,
because the frame dies when the function returns. A generator's does not, so it
gets a heap frame and its body becomes a state machine: the entry switches on a
resume index, `YIELD_VALUE` records the next one and returns, and falling off
the end reports done. `UnitState` already reaches its frame through pointers, so
pointing them at heap memory left every other emitter unchanged — which is why
this fits in 482 lines today and why the IR has to be careful not to lose that.

**The measurement that decides the pass.** Over the 50 generator units in
`tests/`: 31 have one `yield`, 11 have two, 6 have three. None contains a `try`.
None returns a value. And the number that matters — **what is on the operand
stack across a suspension, besides the value being yielded: nothing at 67 of the
72 sites, one value at 3, two at 5.** Locals need no attention at all, because a
generator's already live in the frame.

So the spilling this needs is tiny, and there is a way to do it with no new
instruction: **a spill becomes an ordinary local.** The pass allocates
`$spill0`-style locals, stores the live values before the yield and reloads them
after, and codegen's existing frame machinery carries them because a generator's
locals *are* frame slots. `GeneratorInfo::local_count` grows to match.

**The shape.** `Terminator::Yield { value, resume }`, which the top-level sketch
already has, erased by `degen` before codegen. The entry switch stays in codegen
rather than becoming IR: it is keyed on resume points, and turning those into IR
blocks and a `Switch` terminator buys nothing over the `resume_offsets` list
codegen already dispatches on — only now the list holds block ids.

`yield from` needs no construct of its own. `SEND` steps a sub-iterator and
branches on done, which is exactly `ForIter`'s two edges, with the body yielding
what it stepped: `GET_YIELD_FROM_ITER`, `SEND`, `YIELD_VALUE`,
`JUMP_BACKWARD_NO_INTERRUPT` is a loop, and lowering it as one is the whole
translation. `CLEANUP_THROW` and `INTRINSIC_STOPITERATION_ERROR` are reachable
only through `throw()` and an escaping `StopIteration`, neither of which pyib
models, so both become the `Trap` terminator the sketch has and the emitter
already emits.

**Three parts, in order, because the first is worth having on its own.**

1. **Build a generator from IR-emitted code.** A generator is *built* at its
   call site rather than called, so it is its own instruction —
   `MakeGenerator` — which gives the lattice somewhere to say `Tag::Generator`
   and codegen a one-line arm onto `emit_make_generator`, through
   `bind_call_arguments` like any call, because the frame's parameter slots are
   where `LOAD_FAST` will look and a defaulted parameter left unfilled reads
   whatever `malloc` returned. No generator body is lowered by this step.

   *Landed, and one thing was learned by getting it wrong first.* The tag looked
   like enough to let `GetIter` accept a generator too — it is not.
   `Terminator::ForIter` is a *counted* loop and nothing else: it computes
   `has_next` from a length and fetches by index, so pointing it at a generator
   id read a garbage length and the loop exited immediately, silently, with the
   right exit code. Driving a generator needs the second loop shape, which is
   step 3's business. What the guard says now is narrower than what it said
   before — a loop over a provable list or range in a program that happens to
   define a generator elsewhere is a counted loop like any other, and emits like
   one — and the call-site refusals are gone.
2. **Lower a generator body**: skip the `RETURN_GENERATOR` prologue the entry
   switch skips anyway, `Yield` as a terminator, `SEND` as a loop, the two traps.

   *Landed, `SEND` excepted.* A suspension ends its block, so the resume point
   is a block of its own — the same points the emitter's entry switch dispatches
   on, now named as block ids rather than offsets. `Terminator::Trap` carries
   the message the emitter already emits, and it ends a block **mid-run**: a
   generator's epilogue is the intrinsic followed by a `RERAISE` that nothing
   can reach, and requiring the trap to be the last instruction of its run was
   the one thing that refused every generator on the first attempt. The `None` a
   `send()` would deliver is materialised by the resume block rather than
   carried by the edge, because pyib does not model sending a value — which
   keeps the resume edge an ordinary edge and the verifier's arity rule
   unchanged.

   `yield from` stays refused by opcode (`SEND`, `END_SEND`,
   `GET_YIELD_FROM_ITER`), which is 21 of the 41 units. It wants the same second
   loop shape driving a generator does, so it belongs with step 3 rather than
   here. **315 units lower before this, 335 after**, and `can_emit` refuses
   every generator body by name until `degen` exists. *(Step 3 lowered it: see
   below.)*
3. **The `degen` pass**: split at each `Yield`, spill what crosses it into
   locals, hand codegen the resume blocks, and delete `gen_frame` from
   `UnitState`.

   *Landed, the `gen_frame` deletion excepted.* The pass is
   what the measurement said it would be: 67 of 72 suspensions carry nothing, so
   it mostly *deletes*. A value no instruction in the resume block reads costs no
   slot, which is what keeps the `None` a `send()` would deliver out of every
   frame in the program — the lowerer pushes it because CPython's `POP_TOP`
   expects it, and the pop is gone by the time the IR exists.

   `Yield` becomes `Suspend`, which names a value and a resume point and nothing
   else, so the invariant "nothing crosses a suspension" is in the type rather
   than asserted. Its resume edge stays an edge: a pass that could not see it
   would call the resume half of every generator dead code, and the tag lattice
   would lose every fact that crosses a suspension — which matters, because
   losing the iterable's tag is exactly how the counted loop gets chosen wrongly.

   Three things the sketch above did not have, all of them forced:

   * **The frame has to be sized before the call site is emitted.** A spill is an
     ordinary local, so it is a frame slot, and the frame is allocated where the
     generator is *built*. `GeneratorInfo::local_count` grows from the IR before
     the compile loop starts, and grows even for a body that ends up on the
     emitter's path, where a larger frame is only a larger frame.
   * **Every loop gets three locals for its position**, whether or not it spans a
     suspension. An alloca is fresh on every resume, so a loop that does span one
     would silently start over; which loops do is a liveness question that costs
     more than the slots.
   * **The second loop shape is `Terminator::StepGen`**, and *which* loop a `for`
     is cannot be read off the bytecode — `FOR_ITER` is the same opcode either
     way, and the answer is a fact about the iterable. So the lowerer emits the
     counted shape and a `drive` pass rewrites what the lattice settles, after
     tag inference rather than beside `degen`. Two facts had to be added to the
     lattice for that to be worth anything: `iter(g) is g`, so a generator's tag
     survives `GetIter` into the block parameter every loop reads it back from;
     and a method name whose *every* implementation is a generator, carried on
     `CallMethod` the way `CallStdlib` carries its tag, because dispatch merges
     its branches and the receiver cannot decide the answer. An iterable the
     lattice cannot settle keeps the emitter's runtime guard: check the tag, and
     stop rather than read a generator id as a list id.

   **`yield from` needed no construct of its own, as predicted, but it did need
   the exit edge to define a value.** `SEND` is `ForIter` with both edges one
   deeper: the exhausted one carries the sub-iterator's *return value* where a
   `for` carries nothing. That value is produced by the step rather than by an
   edge — exactly like the element — so it is `exhausted`, the exit's last
   parameter, verified by the same rule. Over a sequence it is `None`, because a
   list has no return value; over a generator it is what the step that reported
   "done" returned, which is what `result = yield from g()` evaluates to. Both
   loop shapes carry it, so `drive` rewrites a delegation to a generator with no
   special case.

   One thing had to change outside generators to get there: **dead code is no
   longer lowered.** `CLEANUP_THROW` becomes a trap and the `JUMP_BACKWARD`
   after it is a block of its own — the exception table stops covering it, and a
   block cannot straddle that change — so the lowerer met a jump into the middle
   of a live loop from a block nothing reaches, carrying an empty operand stack
   where the loop's own edges carried two values. An unreachable block now gets
   a `Trap` and is not lowered at all: its stack arithmetic is fiction, and a
   trap satisfies both rules dead code has to satisfy (it has a terminator, and
   it branches nowhere). It also stops dead code refusing a unit it cannot
   affect, which is worth 21 units on its own.

   **274 units emitted before this, 323 after; 308 lowered before, 329 after.**
   `generators`, `iter_table_dispatch` and `yield_from` now emit every unit that
   lowers — every unit in all three, but for a class body, which is never
   emitted either way. `gen_frame` stays on `UnitState`, and stays until the IR
   path is the default rather than opt-in: the emitter still lowers every
   generator in an ordinary build, and its frame is reached through those
   pointers.

**What it is worth.** 41 units in six programs, and generator support alone
completes three of them (`generators`, `iter_table_dispatch`, `yield_from`); the
other three are held by the comprehension-in-a-call refusal above and by an
unrelated import blocker. `send()` with a value, `throw()`, `close()` and
generator expressions stay unmodelled, exactly as they are today.

**Stage 4 — NaN boxing.** Runtime ABI and codegen only, because the IR is
representation agnostic. This is the payoff for having done 0–1 first.

*Staging note, measured before any code. The representation itself is designed
under [Values](#values-nan-boxed-u64); this is what changing to it costs and in
what order.*

**It fits, with room.** `0xFFF8_0000_0000_0000` claims the top 13 bits (sign,
eleven exponent bits, the quiet bit), which leaves **5 bits of tag and 46 of
payload**. There are 18 tags today, so 14 slots are spare — enough for the `Int`
split this buys and for whatever `Path`, `File` and `Argparser` grow into. Every
id pyib stores is an `i32`: strings, lists, dicts, exception instances,
generators. All of them fit in 46 bits with 14 bits to spare, and the
`float_to_i32` round trip that gets them in and out of a double today
disappears rather than being ported.

**The blast radius, counted:** 125 sites construct a `RuntimeValue`, 99 convert
between a payload and an `f64`, 62 pack or unpack the `{double, i32}` struct a
call returns, 11 index an id table, and 21 of the runtime's 57 functions take a
value and a tag as two arguments. Two parallel operand stacks become one. None
of it is subtle; all of it is wide, which is what the staging is for.

1. **A seam, with the old representation behind it.** `RuntimeValue` stops being
   a pair anyone may take apart and becomes a type with `payload()`, `tag()` and
   a constructor, still holding the two LLVM values. Mechanical, and the check
   is that every test binary comes out **byte-identical** — the same equivalence
   that licensed the IR path against the emitter.

   *Landed.* 125 struct literals became `RuntimeValue::new`, and privatising the
   fields turned the compiler into the worklist for the rest: 380 field reads
   across 21 files, each fixed at the exact line and column `rustc` named, which
   is what makes this safe to do at that scale — a textual `.value` → `.payload()`
   would have caught iterator slots and `LocalRepr::Number` too. All 176 test
   binaries (88 programs, both sides of the IR flag) are byte-identical to the
   baseline, so the differential suite cannot say anything the hashes have not
   already said.
2. **Flip it.** *Built whole, measured, and reverted.* One `i64` behind the
   seam: the tag stack gone, a function taking and returning a plain `i64`,
   locals and module globals one slot each, a generator's frame one buffer, and
   container columns one apiece. It passed 89/89 programs on both sides of the
   IR flag, so the flip was *correct*; it was reverted on cost, which step 3
   below records.

   Two things it needed that this plan did not name, worth keeping if anyone
   builds it again. **Sign extension is what makes one unbox serve two
   payloads**: an id is non-negative and never reaches 2^31, so extending from
   bit 45 is the identity on one, which keeps the general unbox a two-way select
   rather than a three-way one once `Int` exists. And **a statically inferred
   tag may not decode a boxed value** — `function_return_tags` is optimistic,
   and decoding with it failed eleven programs. Only the tag in the bits may.

   **Tried as a half — the return ABI alone — and backed out, because half of
   this change measures worse than none of it.** `boxed`, `from_boxed` and the
   layout constants stay in the seam, without a caller, because they are right
   and the next attempt needs them. Three things were learned by building it:

   * **A real NaN collides.** `0xFFF8_0000_0000_0000` is not a pattern nothing
     produces: it is exactly x86's "QNaN floating-point indefinite", what
     `inf - inf` returns, and `inf` is reachable by overflow. Boxing a number
     therefore compares against the signature and moves a colliding NaN to
     `0x7FF8_0000_0000_0000`, which is quiet, prints as `nan`, and cannot be
     read back as a tagged value. Any version of this change that skips that
     compare is quietly wrong on a program that overflows.
   * **The static return tag cannot decode a boxed value.** `fib` returns a
     number on every path and `function_return_tags` says so, so unboxing with
     it folds to a bitcast and the benchmark goes 0.43s → 0.36s. It is also
     **unsound**: that inference is optimistic, which is why the call site had
     already demoted it to a `known_tag` hint, and using it to decode failed
     eight programs in the emitter suite and three on the IR path. The runtime
     tag in the bits is the only truth.
   * **So the ABI half is a permanent ~18% on `fib`** (0.33s → 0.39s), because
     every call boxes on return and unboxes at the caller while the operand
     stack and locals still want the pair. That round trip is what the rest of
     the flip removes, and `fib` barely touches the stack, so *this* benchmark
     only stops paying when step 3 hands it something the old representation
     could not do. Landing the pieces separately buys a regression and no win,
     which is the argument for landing the flip whole.
3. **Split `Int` from `Float`.** *Landed — but on the pair, not on the box.*

   Built first on the box, where `TAG_INT` carried a 46-bit two's-complement
   payload and `emit_integer_range_check` became `llvm.smul.with.overflow` plus
   a range compare: exact where the old check was conservative in both
   directions. That version worked — 89/89 programs on both backends, and
   `tests/fuzz_float_repr.py` stopped stripping CPython's trailing `.0` so all
   20,039 numbers matched character for character.

   **It did not pay for itself.** The expected 35% back on
   `benchmark_n_queens` never arrived; it ran ~77% slower than the pair, and
   `benchmark_knapsack` ~125%. Disassembly of the optimised binaries said why,
   and it was not the arithmetic: `solve` went from 181 instructions to 571, of
   which ~102 were box idioms — 24 sign-extensions, 21 xmm↔gpr moves, 20
   conversions, 12 tag extracts, 10 NaN canonicalisations. In those two programs
   every operand is a list element or a parameter, so nothing is statically an
   int and every operation took the runtime-dispatched path.

   So the box came out and the split was rebuilt on the pair, where it is nearly
   free: **the payload stays a `double` for both kinds**, so an `int` and a
   `float` differ only in the `i32` beside them. Mixed arithmetic needs no
   conversion, a comparison is one `ucomisd`, a numeric local is still unboxed
   to a bare `f64`, and the runtime cost of the whole feature is a four
   instruction tag select on arithmetic the specializer could not type.

   What that costs, honestly: the overflow check stays `emit_integer_range_check`'s
   conservative compare rather than an overflow flag, and the range stays 2^53
   rather than becoming exact. What it buys is everything user-visible —
   `pyib_format_number` no longer guesses whether `42` came from an int, `/`
   answers a float where `//` answers an int, `sum` of ints is an int, and the
   float-repr fuzzer holds the compiler to CPython character for character.
4. **The runtime ABI.** *Not landed, and no longer wanted.* This existed to hand
   the 21 pair-taking functions one `i64` each, which only makes sense with the
   box. Reverting the box reverted this with it.

**The one behavioural regression, and where it lands.** The trap moves *in*,
from 2^53 to 2^45 — a 46-bit signed payload is ±3.5e13 against the double's
9.0e15 — so a program that computes between the two works today and traps
after. Measured over the corpus: of 1,671 integer literals, three sit in
`[2^45, 2^53)`, and all three are in `int_overflow_*` fuzz cases written to
probe the 2^53 boundary itself. Nothing else in the suite goes near it. Those
cases move with the limit; a bigint behind a runtime call is what would move it
back out, and it stays out of scope here.

**Stage 5 — regions.** *Done, and then some: MEMORY.md's three layers are all
built on the IR path.* Escape analysis (`src/ir/escape.rs`), regions around
frames and loop bodies, the escapes-the-loop diagnostic, id reuse with a
generation, and a mark-sweep collector at module-body loop headers.

It landed in a different shape from the sketch above, in two ways worth naming
here rather than only in MEMORY.md. There are **no `RegionEnter`/`RegionExit`
instructions**: the IR is representation-agnostic and a region is a property of
codegen, so `ir_codegen.rs` brackets the frame and each loop with calls to
`runtime/regions.c` and the IR never mentions them. And there is **no bump
pointer to roll back** — reclamation is per-value, because the tables the values
live in are columnar and shared, so "roll the region back" is a walk of what it
tracked rather than a pointer store.

The collector is the part that most changed on contact. MEMORY.md's plan rested
on regions *promoting* escaping values into the enclosing region's buffer, which
would have made every live id enumerable; the regions that were built do not
promote, they simply do not track what escapes. So a collection can only run
where the live set is enumerable by other means, which is a module body's loop
header — no user frame is on the stack there. That restriction is the whole
correctness argument and it is checked, not assumed: see `safepoint_blocks`.

**Stage 6 — swap the frontend.** *Started.* The AST lowerer is in beside the
bytecode one (`src/frontend/`, `PYIB_FRONTEND=source`), sharing everything from
`ir::Func` down; 25 of the 118 test programs compile through it and match
CPython. The bytecode path goes when it passes the full suite, which means
growing the subset and replacing the three bytecode scans `SourceProgram` still
stands in for. See *Frontend: source, not bytecode* above.

## Projected size

| | now | target |
|---|---|---|
| `pyib-syntax` | — | ~1,500 |
| `pyib-ir` | — | ~1,200 |
| `pyib-passes` | — | ~2,500 |
| `pyib-codegen` | — | ~1,500 |
| `pyib-runtime` | — | ~2,500 |
| `pyib-api` | — | ~400 |
| `pyib-driver` | — | ~400 |
| **total** | **26,116** | **~10,000** |

An estimate, not a promise. The direction is what matters: the current tree is
large mostly because ordinary logic is written as LLVM builder calls and
ordinary facts have nowhere to live.

## Loose ends

- `main.rs` prompts interactively for a script path when given no argument.
  Replace with `clap` subcommands (`build`, `run`, `emit-ir`, `emit-llvm`).
- The 12KB-per-frame operand stack alloca disappears for free once the IR is
  SSA — there is no simulated stack to reserve. Fixes the recursion-depth
  ceiling as a side effect.
- README claims an automatic fallback to "a runtime Python launcher executable".
  It does not do that — `emit_unsupported_stub` emits a `write` + `exit(1)` trap
  and `main` errors out. Fix the text.
- The inline commentary in this codebase is unusually good — the `TAG_FILE` note
  on files being snapshots rather than streams, the `TAG_CLASS` note on why the
  tag exists only for the traveling-class case. That style is worth carrying into
  every new crate; it is a real asset and easy to lose in a restructure.
