# Optimizations from outside this repository

Techniques taken from published compiler work and from other implementations,
each read against what `PERF.md` has already measured here, and each written
down with the experiment that would settle it.

**Nothing in this file is a result.** `PERF.md` is the file for numbers pyib has
measured; this one is the file for candidates it has not. An item that gets
measured leaves — item 1 below is kept only because its measurement is
instructive, and it carries the finding number that replaced it. Every item below is an
external claim plus a mapping onto a specific file in this tree — the mapping is
the contribution, not the claim. The rule from `TODO.md` applies unchanged: a
lever is kept when the harness number moves and dropped when it does not.

Two things shaped the selection. First, `PERF.md`'s opening result — the tagged
double representation is worth 1.72x on `fib` and the 30x gaps were elsewhere —
rules out the whole family of "rewrite the value representation" proposals as a
first move, and the literature is full of them. Second, findings 21 and 22
changed what is *reachable*: with the baseline target attributes gone the
runtime can finally be vectorized by clang, and with PGO actually collecting a
profile the post-link tools now have something to sit on top of. Several items
here were not available a month ago.

---

## Tier 1 — the build pipeline, hours each

These change `src/main.rs` and `build.rs` and nothing else. They are here first
because they are cheap and because findings 21 and 22 were both in this tier and
both paid.

### 1. Post-link layout: BOLT, or Propeller — **measured, and rejected**

**Settled by `PERF.md` finding 26.** Not adopted: a geometric mean of 0.9642x
over seven programs plain, and 0.9479x over five on top of PGO. The reason is
structural — these binaries are 20 to 130 KB and have no layout problem for a
post-link optimizer to fix. Propeller is not worth trying after it, because it
is the same transformation with a cheaper profile.

The prediction below held, which is the only reason to keep the entry: `fib` was
named here as the program this technique should be expected to hurt, and it was
hurt worst, at 0.759x. Measuring it also turned up finding 25 — `PYIB_PGO=1` was
being skipped for every relative invocation — which is the item's actual return.

**The claim.** BOLT reports up to 7.0% on top of profile-guided function
reordering and LTO for datacenter applications, and LLVM's own
`bolt/docs/OptimizingClang.md` records 9-12% over a PGO+LTO clang. Propeller
reaches comparable layout quality at about 20% of BOLT's memory and time, and
its clang (`-fbasic-block-sections`) and LLD halves are upstream, with the
profile tool still external as of late 2025.

**Where it lands.** `src/main.rs`'s `train_profile` already builds, trains and
re-links; a BOLT stage is the same shape one step later — `-Wl,--emit-relocs` on
the final link, `perf record` or the existing training run, then `llvm-bolt`.
Natural spelling: `PYIB_BOLT=1`, opt-in beside `PYIB_PGO=1`.

**What it should be worth here, and the one reason to doubt it.** Finding 22's
table is the warning: PGO's geometric mean over ten compute-bound programs was
1.112x, but `fib` went to **0.846x**, and finding 22 diagnosed that as layout
changing for the worse on a program that is one recursive function. BOLT is
*only* layout. So the corpus already contains a program that this technique
should be expected to hurt, which makes it a good test rather than a bad one:
run `tests/bench_pgo.py`'s eleven programs, and a result that reproduces `fib`'s
regression and moves `benchmark_dataset` and `benchmark_dict` is the technique
behaving as documented.

**Cost.** A third link and a profile per build, on top of PGO's second link and
training run — finding 22 measured that pair at 6.32 s over the corpus. For a
compiler that means to win on compile time this cannot be default, for the same
reason PGO is not.

### 2. Link with `lld` or `mold` — a compile-time lever, not a runtime one

**The claim.** mold links chrome in 6.72 s against lld's 17.04 s; Rust made lld
the default for x86-64 Linux in 1.90 on the strength of the same gap. Recent
lld/ELF work has closed part of it (a `--gc-sections` clang link at 1.34x), so
the honest framing is lld as the portable default and mold as the Linux ceiling.

**Where it lands.** `link_clang()` in `src/main.rs` passes no `-fuse-ld` at all,
so every compiled program goes through whatever the system default is — bfd on
most Linux distributions, which is the slowest of the three.

**What it should be worth.** Nothing to the compiled program's speed. It is
worth something to the column `tests/bench_compare.py` prints and pyib is
designed to win, and the share is bounded by how much of a pyib compile is
linking rather than clang's own `-O2` over the module — which finding 23 says is
the larger half. Measure before believing: time `bench_compare.py`'s compile
column with `-fuse-ld=lld` against the default.

**Cost.** A probe for the linker's presence and a fallback when it is absent,
which `tcl_link_args()` and `readline_link_args()` are already the pattern for.
macOS gets lld only; mold's macOS port is not available.

### 3. `-no-pie`, opt-in, Linux x86-64 only

**The claim.** PIE's overhead on x86-64 is small — an arithmetic mean of 3.61%
and a geometric mean of 2.34% at `-O3` on SPEC CPU2006 — because x64 has
RIP-relative addressing and needs no dedicated base register, which is what
makes the 32-bit x86 figure (up to 26%) inapplicable. Startup pays a separate
~16% for relative relocations.

**Where it lands.** `src/main.rs` passes no `-no-pie`, so clang's default
applies and every pyib binary is a PIE. pyib's programs are short-running and
process startup is a large share of most of the corpus — the Codon table's
20 ms floor is Codon's startup, and pyib's own is 3.3 ms — so the relocation
half of the claim may matter more here than the addressing half.

**What it costs, stated plainly.** ASLR of the executable's own text. That is a
real security property to trade for single digits, so this belongs behind a flag
with the trade written next to it, not in the default path. It is listed third
in this tier for that reason and not because of the size of the number.

---

## Tier 2 — what the emitter tells LLVM

`PERF.md`'s "What else is available, measured" names the shape of this tier
already: *every table base is a mutable global, so nothing hoists across a
call*. The external reading below is about what can be done with that.

### 4. Hoist the table bases where allocation is already proven impossible

**The claim.** LLVM will hoist a load out of a loop when it can prove the loaded
value does not change; `!invariant.load` is the metadata that asserts it
directly, and `llvm.invariant.start`/`invariant.end` scope the same assertion to
a region. Padlewski's `invariant.group` work is the precedent for making "this
pointer does not change" expressible when the general alias analysis cannot
derive it.

**Why LLVM will not do this by itself here, and why the obvious attribute is the
wrong tool.** `memory(argmem: readwrite)` lets a call be crossed by a hoisted
global load, and it is tempting for the runtime declarations in
`src/compiler/runtime_decls.rs`, which today mark only the pure functions
(`memory(none)`, `nounwind`, `willreturn`, `speculatable`). It would be a lie:
`pyib_dict_store` really does write `pyib_dict_key_values` and friends, and the
runtime is linked as *bitcode*, so LLVM reads those bodies and computes the
truth for itself. An attribute contradicting a visible body is undefined
behaviour, not an optimization.

**What is true instead, and is already computed.** The tables move only when
something reallocs them, which only an allocating call does — and the emitter
already knows which calls those are. `loop_can_allocate` in
`src/compiler/ir_codegen.rs:3114` is finding 1's analysis, written to decide
whether a loop needs a safepoint, and it answers exactly the question this needs:
in a loop it says cannot allocate, no table base can move, so
`@pyib_slot_values`, `@pyib_object_attrs`, `@pyib_list_value_ptrs` and the rest
can be loaded once in the pre-header and reused.

**What it should be worth.** `PERF.md` bounds it from one side: `benchmark_objects`
with the instance hoisted out is 12.3 ms over 4M iterations, and `p.x` inside
that is a five-load dependent chain of which two loads are table bases being
re-read. The same pattern is every list and dict access in a non-allocating
loop, which is most inner loops.

**How to check.** Read `objects.ll` for the pre-header: two `load ptr` before the
loop and none inside it is the change. Then `bench_compare.py` over the eleven,
with `benchmark_objects` and `benchmark_n_queens` as the two that should move
and `fib` as the control that must not.

**The safer version, if the hoist is hard to place.** Do it in the runtime
instead: a two-level chunked directory (a fixed-size global array of chunk
pointers, chunks appended rather than realloc'd) never moves its root, so the
root's address becomes a link-time constant and only the chunk pointer is a
load. That trades one indirection for the ability to keep it in a register.

### 5. Unbox homogeneous containers — V8's elements kinds, applied

**The claim.** V8 stores an array of doubles as raw doubles in a
`FixedDoubleArray` with no per-element wrapper, tracks that fact as the array's
*elements kind*, and specializes every operation on it; `PACKED_DOUBLE_ELEMENTS`
is second only to `PACKED_SMI_ELEMENTS` in measured speed, and the guidance V8
gives users is to keep arrays homogeneous so the specialization holds.

**Where it lands.** Three separate items in `PERF.md` are the same item under
this reading:

* *A container is two pool blocks, not one.* `pyib_list_value_ptrs[id]` and
  `pyib_list_tag_ptrs[id]` are separate allocations from separate size classes —
  two allocations, two frees, two cache lines per element. A list proven
  homogeneous needs no tag column at all.
* *`benchmark_sort`'s inner comparison is a function call*, because
  `src/compiler/ops.rs` keeps a compare inline only when both tags are
  statically known and an element's tag is a load. `PERF.md` already names the
  fix as "a per-list *all elements share tag T* fact" — which is an elements
  kind.
* `spectral_norm` at **0.07x of Codon** is a nested loop over lists of floats.
  A tag column interleaved with the values is what stops that loop from
  vectorizing, and finding 21 has now made the vectorizer reachable.

**The supporting evidence from this year.** Watt's *Look Before You Leap*
(2026) separates the two costs a tagging scheme pays — not heap-allocating the
scalar, and reading the tag from the value word rather than from a heap object —
and finds several local bit operations often cheaper than opening a heap object
for a tag. pyib's tag is already a register-resident `i32` for a scalar, so the
paper does *not* argue for re-representing values here. It argues about
containers, where the tag genuinely is a second heap read.

**How to check.** `tests/bench_runtime.py`'s build and sort rows first, because
they isolate the container from the program around it; then
`codon_compare.py` for `spectral_norm`, which is the only benchmark in either
corpus where this should be worth a factor rather than a percentage.

### 6. Objects at a constant offset — what mypyc and Codon both do

**The claim.** mypyc compiles a class to a fixed C struct with a vtable, so an
attribute is direct memory access instead of the two hash lookups CPython
performs, and calls to compiled functions are C calls resolved at compile time
rather than namespace lookups. Codon reaches a field at a constant offset from a
pointer, after a modified Hindley-Milner inference (LTS-DI) has typed the whole
program.

**Where it lands.** `src/compiler/objects.rs` reaches `p.x` through
`@pyib_object_attrs` → `attrs[obj]` → `fptoui` → `@pyib_slot_values` →
`slots[i]`, plus a tag load and an is-set branch. `PERF.md` measures creation at
~78% of `benchmark_objects` and the access chain as most of the rest.

**Honest assessment.** This is the largest item in this file and the one least
likely to be done as written: it is a representation change reaching
`objects.rs`, `collect.c`, `containers.c` and the GC's root scanning at once.
The version worth costing first is narrower — keep the id-indexed tables, but
give each *class* a fixed slot layout so the `fptoui` and the second table
disappear for an attribute whose owning class is statically known. Item 4's
hoist is a prerequisite either way, and may take enough of the cost that this
one stops being urgent.

### 7. Make the escape analysis change what is emitted

**The claim.** Scalar replacement of aggregates decomposes a non-escaping object
into its fields and removes the allocation outright; with stack allocation and
lock elision it is the standard payoff of escape analysis, and where it fires it
is one of the largest single wins a JIT has. Its known failure mode is equally
standard: complicated control flow and non-inlined instance methods make it bail.

**Where it lands.** `src/ir/escape.rs` says it in its own header — *Reporting
only: nothing here changes what is emitted.* The analysis that decides whether
an allocation outlives its loop body already exists, with a real CFG and def-use
behind it, and its answer is currently printed.

**What it should be worth.** Finding 5 took the emitter's share of
`benchmark_alloc` and left 2.4 ms of construction in the runtime;
`benchmark_objects` is ~78% object creation over 4M iterations. Both are
allocations that die in the iteration that made them, which is the exact
population `escape.rs` reports on.

**How to check.** `escape.rs` reports per allocation, so the first experiment
costs nothing: count how many allocation sites in `benchmark_alloc`,
`benchmark_objects` and `go` it already classifies as not outliving their loop
body. That number is the ceiling of this item, and it should be established
before any emitter work.

### 8. Widen the native-integer subset — and add the float twin

**The claim.** Codon types the whole program with a bidirectional
Hindley-Milner-style inference and needs no annotations to do it; mypyc's early
binding is the same idea used to resolve names and calls statically. Both are
whole-program AOT, as pyib is.

**Where it lands.** `PERF.md` already calls this "the next lever after finding
2" and measures the reach: an `i64` variant fires on **one of eight** corpus
benchmarks. `src/compiler/int_specialize.rs`'s header lists what the subset
excludes and in what order the exclusions matter — a `while` loop, arithmetic on
an element read out of a list (blocked because a list's element type does not
survive a parameter boundary), and any block with an exception handler.

**The addition this file makes.** There is no float analogue.
`src/compiler/int_loops.rs` gets `sum` from 245.2 ms to 33 ms by turning a
tagged loop into a vectorised `i64` one; `benchmark_float` and `spectral_norm`
are the same shape over `double`, where the payoff is not `add` against `fadd`
but *vectorization* — a tagged loop cannot be widened and an unboxed one can.
Item 5 is the prerequisite: a float loop is only unboxed if the list it reads is.

---

## Tier 3 — the runtime, now that finding 21 unblocked it

### 9. A dict probe that scans sixteen entries at once

**The claim.** Swiss tables keep a dense array of one-byte control fingerprints
beside the entries and scan a whole group with one SIMD compare rather than
probing a slot at a time; Go adopted the design in 1.24, Elasticsearch reports
2-3x on build and iteration for high-cardinality workloads, and the mechanism is
that only SIMD-matching candidates ever touch the key.

**Where it lands.** `dict_find_hashed` in `runtime/containers.c:1359` probes one
entry per iteration, loading a 32-bit stored hash per probe from
`pyib_dict_key_hashes`. The stored hash is already doing the fingerprint's job —
`PERF.md` finding 7's comment says so — it is just doing it one entry at a time
and at four times the width a fingerprint needs.

**Why now.** Finding 20 established that hand-written SSE2 is the right tool in
this pipeline and finding 21 removed the baseline target attributes that were
denying the runtime its vector registers. A control-byte scan is the second
place in `runtime/` shaped like finding 20's character count: one independent
test per byte, no loop-carried dependency.

**Do the cheaper one first.** `PERF.md` has a measured item on the same
benchmark that needs no new data structure: `benchmark_dict` probes the table
four times an iteration, and pre-seeding the keys so the `in` branch never runs
takes 3M iterations from 70.5 ms to **51.9 ms**. A fused probe-once API — Rust's
`entry` shape, an index handed back and reused for the read and the store — is
strictly smaller than a Swiss table and takes a third of the dict work. If it
lands and `benchmark_dict` stops being interesting, item 9 is not owed.

**Cost.** A Swiss table changes iteration order unless the entry array stays
insertion-ordered separately, and `pyib_dict_store`'s contract is that
`.keys()`, `.items()`, iteration and printing all walk `0..length` in insertion
order. The control array has to be an index *beside* the entries, exactly as
today's probe table is, not a replacement for them.

---

## Read and rejected

Recorded because the reason is short and the search would otherwise be repeated.

* **`-ffast-math`, `-ffp-contract=fast`.** pyib matches CPython's float repr to
  the last digit and `tests/fuzz_float_repr.py` holds it over 28,227 values.
  Reassociation and contraction change results. Out by construction.
* **ThinLTO, or `-flto` on the final link.** `build.rs` emits the runtime as
  bitcode and `link_runtime_bitcode` links it into the module, so the program
  and the runtime are already one module with cross-boundary inlining — this is
  full LTO by another name. Finding 23 measured what remains of the two-stage
  shape at 1.65x on a scan and called it the price of the arrangement rather
  than a bug.
* **Polly and polyhedral loop transformation.** The loop nests that would
  benefit are over tagged doubles read through id-indexed side tables; the
  access functions are not affine and the dependence test cannot run. Item 5
  would have to land first, and if it did, plain LLVM vectorization is the
  thing to try before a polyhedral pass.
* **NaN-boxing the value representation.** The 2026 tag-checking paper's result
  is about avoiding a *heap read* for the tag. pyib's scalar tag is an `i32` in
  a register and `int_specialize.rs` measured the whole representation at 1.72x
  on the one benchmark shaped to expose it. The tag column inside containers is
  where the heap read is, and that is item 5.
* **`memory(argmem: readwrite)` on the mutating runtime declarations.** Covered
  under item 4: the bodies are visible to LLVM and the attribute would be false.

---

## Sources

- [BOLT: A Practical Binary Optimizer for Data Centers and Beyond](https://research.facebook.com/publications/bolt-a-practical-binary-optimizer-for-data-centers-and-beyond/) — up to 7.0% over PGO function reordering and LTO
- [llvm-project/bolt/docs/OptimizingClang.md](https://github.com/llvm/llvm-project/blob/main/bolt/docs/OptimizingClang.md) — 9-12% over a PGO+LTO clang
- [Propeller: A Profile Guided, Relinking Optimizer for Warehouse-Scale Applications](https://dl.acm.org/doi/10.1145/3575693.3575727) — BOLT-comparable layout at ~20% of its overhead
- [Speedup of clang build with PGO and BOLT on AArch64](https://discourse.llvm.org/t/speedup-of-clang-build-with-pgo-and-bolt-on-aarch64/85118) — 2025 measurements across Neoverse parts
- [mold: A Modern Linker](https://github.com/rui314/mold) and [Recent lld/ELF performance improvements](https://maskray.me/blog/2026-04-12-recent-lld-elf-performance-improvements) — link-time gap, and how much of it lld has closed
- [Faster linking times with 1.90.0 stable on Linux using the LLD linker](https://blog.rust-lang.org/2025/09/01/rust-lld-on-1.90.0-stable) — lld as a shipped default
- [Too much PIE is bad for performance](https://nebelwelt.net/files/12TRpie.pdf) (Payer) and [Position Independent Executable (PIE) Performance](https://www.redhat.com/en/blog/position-independent-executable-pie-performance) — x86-64 at ~2.3% geometric mean, 32-bit x86 far worse
- [LLVM Language Reference: `!invariant.load`, `llvm.invariant.start`](https://llvm.org/docs/LangRef.html) and [LICM: hoist loads with invariant.group metadata](https://reviews.llvm.org/D99784)
- [Modeling the Invariance of Virtual Pointers in LLVM](https://arxiv.org/pdf/2003.04228) (Padlewski) — making "this pointer does not change" expressible
- [RFC: Unify memory effect attributes](https://discourse.llvm.org/t/rfc-unify-memory-effect-attributes/65579) — `memory(argmem: readwrite)` and what it licenses
- [Elements kinds in V8](https://v8.dev/blog/elements-kinds) and [Fast properties in V8](https://v8.dev/blog/fast-properties) — unboxed homogeneous arrays, and object shapes
- [Look Before You Leap: Checking In on Type Tag Checking](https://arxiv.org/abs/2606.05466) (Watt, 2026) — separating the allocation cost from the tag-read cost
- [Float Self-Tagging](https://arxiv.org/html/2411.16544v2) — eliminating heap allocation for floats in a tagged scheme
- [mypyc: Native classes](https://mypyc.readthedocs.io/en/latest/native_classes.html) and [Introduction](https://mypyc.readthedocs.io/en/latest/introduction.html) — fixed struct layout, vtables, early binding
- [Codon: A Compiler for High-Performance Pythonic Applications and DSLs](https://cap.csail.mit.edu/sites/default/files/research-pdfs/Codon-%20A%20Compiler%20for%20High-Performance%20Pythonic%20Applications%20and%20DSLs.pdf) and [Codon IR](https://www.exaloop.io/blog/codon-ir) — LTS-DI inference, constant-offset fields
- [JVM Anatomy Quark #18: Scalar Replacement](https://shipilev.net/jvm/anatomy-quarks/18-scalar-replacement/) and [HotSpot Escape Analysis and Scalar Replacement Status](https://cr.openjdk.org/~cslucas/escape-analysis/EscapeAnalysis.html) — what escape analysis buys and where it bails
- [Faster Go maps with Swiss Tables](https://go.dev/blog/swisstable) and [Faster ES|QL stats with Swiss-style hash tables](https://www.elastic.co/search-labs/blog/esql-swiss-hash-stats) — group-of-16 control-byte probing
