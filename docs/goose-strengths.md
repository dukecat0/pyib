# What Goose is good at: representation study

Goose’s strongest demonstrated niche is expressing compact, owned data with
static lifetime checks: mixed records, trees, inline strings and relative links.
The earlier Pyib executor/CFG experiments did not test that combination: their
work mostly remained in LLVM or traversed flat integer arrays. This study
examines those other features and tests two upstream workloads locally.

## Local measurements (2026-10-26)

AMD EPYC 9V74 cloud instance, Linux x86-64/glibc 2.41, Clang 22.1.8 `-O3`,
Rust 1.95.0 `-O -C codegen-units=1`. Goose is AOT-compiled through C. Nine fresh
processes per variant after two warmups, in seeded randomized order. Timings
include generation, construction, traversal and teardown. Peak RSS is measured
per child with a small native `fork`/`wait4` monitor; it counts resident memory,
not Goose’s reserved virtual address space. No builds run during measurement.

The upstream defaults differ between languages, so the runner sets **every
records variant to one million records** and **both tree variants to depth 20**.
Every records binary prints the same count/checksum; both tree binaries print
294,997 nodes and the same evaluation checksum. These are representation
benchmarks, not Pyib workload measurements.

| Native implementation | Median time | Median peak RSS |
| --- | ---: | ---: |
| Records: upstream Rust enum + String | 71.027 ms | 39.18 MiB |
| Records: Rust enum + inline text, reserved capacity | 55.986 ms | 23.93 MiB |
| Records: hand-packed safe Rust bytes | 48.770 ms | 9.81 MiB |
| Records: Goose fixed enum + inline text | 51.958 ms | 20.88 MiB |
| Records: Goose variable enum + inline text | 47.919 ms | 9.62 MiB |
| Tree: upstream Rust enum/u32 arena | 16.290 ms | 4.43 MiB |
| Tree: Goose variable enum/relative links | 14.143 ms | 2.75 MiB |

Goose’s variable records use about **4.1× less peak memory** and run about
**1.48× faster** than the upstream Rust enum/String version on this machine.
The inline Rust control reduces the gap. Hand-packed Rust nearly matches
Goose: their timing interquartile ranges overlap, and their memory differs
by about 2%. This supports compact representation as the cause, with Goose
making that representation typed and convenient. It does not show that Rust
cannot express it.

The tree median favors Goose by about 15%, with about 1.6× less peak memory.
Its timing intervals nearly touch; this is a small local study, not evidence
of a universal interpreter advantage. The Rust control already uses a safe
u32-index arena rather than individual Box allocations. Neither tree control
has been exhaustively tuned.

Records timing interquartile ranges: Goose variable 47.305–49.678 ms; packed
Rust 45.568–49.399 ms. Tree ranges: Goose 13.654–15.488 ms; Rust arena
15.467–17.862 ms. Do not treat a difference between two medians as proof by itself.

## Why these workloads suit Goose

### 1. Heterogeneous records and trees

A fixed Rust enum reserves space for its largest variant in every element.
Goose’s variable-mode enums store each element at its own payload size, with
inline strings/arrays and small tags. Relative links can be smaller than native
pointers. The records test isolates fixed versus variable Goose layouts too.
The strongest fits are ASTs, trace/event streams, asset records and read-mostly
structured data that can be built and scanned together.

The tradeoff matters: variable-size elements cannot be indexed like an ordinary
fixed-size Vec or overwritten with a differently sized variant. Random access
needs an offset/reference index, and transformations may need a rebuilt pool.
These costs were absent from the sequential records scan.

### 2. Phase-owned construction with stable references

Growable data stacks preserve element addresses as they grow. Scope exit
resets allocation pointers instead of traversing every owned object. Function
results can be constructed directly into their receiving container, including
relative-reference structures. The compiler checks the roots/lifetimes of
those references. Parser scratch, per-compilation builders and request-local
records fit this model naturally.

Safe Rust offers other designs—indices, chunked arenas, flat byte buffers,
reserved storage—and our packed control shows how far those can go. Goose’s
benefit is expressing more of this directly as typed language constructs.
No measurement here isolates construction, scan and teardown individually.

### 3. Relocatable data and generated verified loaders

Self-relative structures retain their meaning when the entire region moves.
`bytes_of` exposes a read-only view for writing an image; `from_bytes` checks
framing, tags, lengths and relative-reference targets, then **copies** the
verified payload into owned storage. It is not an implemented zero-copy mmap
loader. Data validation establishes memory safety, not checksum integrity,
type identity, graph acyclicity or cache freshness. The file format must supply
its own version, type and integrity information.

I built and ran upstream `samples/25_serialize.goose`. It round-tripped a
262-node word index, preserved lookup answers, rejected an invalid link,
truncation and extension, and accepted a changed numeric count as designed.
The fixed image was 9,696 bytes; its variable-size form was 2,494 bytes and
also round-tripped. This was a functionality check, not a loader-speed
comparison against Rust/FlatBuffers/rkyv.

### 4. Compiler-enforced bounds-check contracts

`u32 in nodes` carries a validated index bound; `checkfree fn` rejects a
function if any bounds check remains. This makes the absence of a particular
runtime cost a checked contract. It is stronger than hoping a backend will
optimize a check away, and does not require disabling safety checks.

I compiled a small lookup with a validated NodeId and ran it successfully.
Changing its parameter to an ordinary u32 made compilation fail with:
`checkfree fn lookup keeps a bounds check: nothing shows i < nodes.len`.
This is a verified compiler feature; the previous flat CFG timing study
still gives no reason to expect a general numeric-kernel speed advantage.

## Where this maps to Pyib

A direct size probe of the current Rust definitions on this target reports:
`Inst = 88`, `Terminator = 80`, `Block = 160`, `Const = 32` bytes. These sizes
exclude separately allocated String/Vec payloads. Every element of `Vec<Inst>`
pays the 88-byte enum size, including operations with only two u32 operands.
That is a more plausible target for compact variable records than the flat CFG
arrays tested previously. It is not a measured estimate of whole-compiler savings.

| Candidate | Why Goose could help | What a fair experiment must include |
| --- | --- | --- |
| Packed, persistent lowered-IR snapshot | Variable instructions, inline operand runs, narrow links, generated validation | Actual instruction mix, offset indexes, imported-source/compiler/target invalidation, load/copy cost; compare packed Rust |
| AST/IR builder for one compilation phase | Stable references during growth and bulk release | End-to-end construction, transformations, iteration and teardown; include bridge costs and Rust arenas |
| Parser for structured metadata or assets | Inline strings, compact variants, scoped scratch, typed nonlocal errors | Real inputs, malformed inputs, ownership requirements and mature Rust parser controls |
| Validated immutable tables/graphs | Check index bounds on ingestion and retain that proof during traversal | Input-validation cost, repeated traversals and identical packed layouts in Rust |

**The highest-value next candidate is a packed lowered-IR snapshot**, with
peak memory and load latency as the initial goals. It combines features we
have now seen work. Keep its boundary coarse so an FFI call is not needed per
instruction. An offset-indexed packed Rust implementation is an essential
control. A successful result could justify a Goose component; it would not
justify rewriting Pyib’s compiler or runtime wholesale.

A data snapshot cannot directly persist LLVM contexts, native pointers or
relocated executable code. It is separate from the process-local object cache
in the previous experiment, and would need a new persistence/invalidation
design to improve cold launches. LLVM optimization could still dominate.

## Boundaries and features not to assume

- Python’s escaping objects, cycles, identity and arbitrary mutation do not
  naturally fit phase-owned stacks. Goose is a better candidate for bounded
  compiler data than a drop-in replacement for Python’s managed heap.
- Memory is released by scope, but native handles still need manual cleanup.
  There is no implemented general defer/Drop mechanism in this revision.
  This helps explain why wrapping LLVM native ownership was a weak target.
- TinyCC provides in-process whole-program compilation of generated C. It is
  not an incremental optimizing JIT, and its runner currently refuses the
  thread/TLS support that Goose’s threaded programs need. Fast baseline
  compilation remains a separate experiment with code-quality tradeoffs.
- Native worker isolation and typed queues are implemented; messages are flat
  copied data, not generally shared mutable Python objects.
- Automatic column/struct-of-arrays storage is a **proposal, not implemented**.
  There is no basis here for claiming Goose has a special SIMD advantage.
- Compact self-relative links can cost extra arithmetic in frequently relinked
  structures. Upstream itself reports losses in some LRU/calculator cases.

## Reproduction and evidence

```bash
source target/goose/activate.sh
python3.12 benchmarks/bench_goose_layouts.py --runs 9 --records 1000000 --depth 20
```

The runner checks that the upstream checkout is clean and at the pinned
revision, normalizes both languages to identical input sizes, builds all
variants, checks every checksum, and saves all samples, generated input sources,
compiler versions and binary hashes to ignored
`tests/.bench_artifacts/goose-layouts.json`. Native outputs and controls are
under `tests/.bench_artifacts/goose-layouts-build/`. The inline Rust control
exploits the workload’s known 15-byte string bound; the packed control explicitly
encodes/decodes records in safe Rust. Neither is a general serialization library.

The size probe uses the actual `types.rs` and the exact Tag enum, with only the
unused effects query stubbed so the layout-only program can compile separately.
The probe source and serialization/index-contract checks are retained in the
local build artifact directory. They are supplementary checks, not new Pyib
production paths.

Source references at the tested revision:

- [Upstream benchmark design and caveats](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/bench/design.md)
- [Variable records](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/bench/goose/records_var.goose) and [Rust records](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/bench/rust/records.rs)
- [Variable expression tree](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/bench/goose/interp.goose) and [Rust arena tree](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/bench/rust/interp_arena.rs)
- [Relative-reference serialization and validation](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/docs/design/serialization.md)
- [Index types and checkfree contracts](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/docs/design/index_types.md)
- [Construction through results](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/docs/design/result_construction.md)
- [Native cleanup: unimplemented proposals](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/docs/design/scope_exit_cleanup.md)
- [Column arrays: unimplemented proposal](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/docs/design/soa.md)
- [TinyCC backend limits](https://github.com/aardappel/goose/blob/a108677d300cb0e8bbb842c35a353abe67a20c6c/docs/design/jit_backend.md)

The earlier [Pyib CFG/cache study](goose-experiments.md) remains the evidence
for those implementations. This study narrows the promising Goose use cases
without changing their results.

The [lowered-body snapshot prototype](goose-snapshot.md) now tests this candidate
on actual compiler inputs, including indexing and restoration into native IR.

The [RSS-budget comparison](goose-memory.md) measures actual peak memory and
confirmed capacity for records and lowered-body batches.
