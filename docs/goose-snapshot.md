# Optional compact IR backend

This backend stores complete lowered function bodies in one compact format
shared by Goose and a safe Rust codec. It follows the [layout study](goose-strengths.md).
The `compact-ir` Cargo feature adds snapshot export and memory-focused analysis
commands. Ordinary builds, compilation and JIT execution need no Goose dependency.

## Build and use

The optional backend currently requires 64-bit Linux. In addition to Pyib's
usual build tools, setup needs CMake 3.27+, a C++20 compiler, Clang, make and git.
It builds Goose at pinned revision
[`a108677d300cb0e8bbb842c35a353abe67a20c6c`](https://github.com/aardappel/goose/tree/a108677d300cb0e8bbb842c35a353abe67a20c6c).

```bash
bash tools/setup_goose_snapshot.sh
source target/goose/activate.sh
cargo build --locked --release --features compact-ir
./target/release/pyib --ir-snapshot tests/cases/function.py /tmp/function.pysnap
./target/release/pyib --ir-analyze=goose /tmp/function.pysnap --passes 10
./target/release/pyib --ir-analyze=rust /tmp/function.pysnap --passes 10
```

`PYIB_GOOSE_PREFIX` changes the setup directory. The activation file sets
`PYIB_GOOSE_SNAPSHOT` to its library. Running analysis needs neither the Goose
compiler nor the original Python source. A missing or incompatible Goose
library is an error; selection never silently falls back to Rust.
The loader checks ABI and the full schema fingerprint before Goose initialization.

`--ir-analyze` defaults to packed Rust. Both paths return JSON with the same
instruction histogram, instruction count, byte sizes and pass count; only the
`backend` field differs. Pass counts range from 1 to 10,000. Envelope validation
checks the persisted index against actual instruction starts before either
backend runs. Analysis borrows the input image and never calls the native IR
reconstruction codec. Goose releases Rust's validation index, makes its own
compact typed owner and traverses it within one FFI call. This command chooses
the nested walk, avoiding the extra pointer-per-instruction analysis index;
the indexed variant remains in the benchmarks.

Export lowers the compiler's pruned units using its real symbol tables and
stops before Program verification, degen and optimization. It never executes
the Python program and rejects a partial export if a body cannot lower.
Export still uses the normal frontend/compiler preparation and does not promise
reduced peak compilation memory. Snapshots carry lowered bodies for analysis,
not the metadata needed to resume compilation or execute a complete program.

Validate the optional feature with `make test-compact-ir`; the separate
`make test-goose-snapshot` checks exhaustive round trips and restored execution.

## Representation and integration

All 56 instruction variants are represented, including nested constants,
operators, builtin/tag enums, block parameters, terminators/edge arguments,
exception handlers, locals, function flags, bytecode offsets and the private
value-ID counter. Strings and operand runs are inline. IDs remain u32 values;
there are no native pointers, LLVM handles or executable addresses in the file.
This schema uses numeric IDs rather than Goose self-relative references.

Goose rejects constants that recursively contain themselves by value. Nested
tuple literals therefore use a postorder constant-node table. Both loaders
validate preceding children, single ownership, a single final root and a
maximum depth of 64. Rust reconstructs the original nested Const objects.

A generator reads the actual IR declarations and emits an exhaustive Rust
codec and matching Goose schema. Unsupported syntax or changed Func fields
fail explicitly. IR types keep their std-only contract, with no serde derives
or new dependencies. An opt-in compiler hook captures bodies using the actual
pruned units and symbol tables, before Program verification/degen/optimization.

Restored bodies compile and run for functions, containers, classes, exceptions
and generators under archive and bitcode linkage. These checks retain the
original CodeUnit and SourceProgram metadata. That metadata is not serialized:
this is a **lowered-body snapshot, not a complete executable-program cache**.

## Envelope and indexes

The file contains a 96-byte envelope, a u32 byte-offset entry per instruction,
and a framed Goose-compatible image of the functions. The envelope has a
magic/version, full SHA-256 schema fingerprint, caller-supplied 32-byte context
key, lengths and an FNV-1a checksum of the index/image. The checksum detects
accidental corruption; it is not authentication. The context is compared,
but the standalone CLI uses an all-zero context and the benchmark fixtures use
a test context. Neither computes source, dependency, compiler-option or target
invalidation keys: analysis reads explicitly selected files, without cache lookup.

The Rust envelope loader reconstructs instruction starts during validation
and compares every persisted offset with those starts. An index pointing into
an operand is rejected even if its checksum is recomputed. Structural checks
cover framing, tags, booleans, canonical varints, bounds and constant ownership.
UTF-8/operator validity is checked when Rust objects are rebuilt. The normal
IR verifier still handles SSA, locals, edges and compiler semantics. Structural
validity alone does not establish IR validity.

Rust wrappers cap images at 16 MiB and rehydration allocation claims at 64 MiB.
Literals have a depth limit of 64. The CLI also bounds file reading before parsing.
Setup reserves 256 MiB of virtual address space per Goose scratch stack and
commits pages on demand; the historical measurements below used 64 MiB.
These are component limits,
not guarantees of whole-process peak memory.

## Goose loading and traversal

The optional library uses Goose's generated `from_bytes` verifier and owned
loading, checks constant tables, then writes an image back or traverses typed
instructions. Variable-size instructions cannot cross Goose's C FFI directly.
The boundary is one call per image using byte slices and a fixed-size histogram.
Calls run on the initialization thread; the library remains loaded for the
process lifetime. Compiler hooks/codecs are compiled only with `compact-ir`
or in the Linux 64-bit test harness. The Goose dependency is loaded only when
explicitly selected.

The nested traversal repeatedly computes variable-size child records to advance
Func, Block and Inst iterators. The generated C contains repeated
`gs_size_IRFunc`, `gs_size_IRBlock` and `gs_size_IRInst` walks. A second path
builds a typed instruction-reference array once, then scans it in reverse order.
That temporary array uses native 8-byte references, distinct from the file's
4-byte offset index, and stays within the loaded owner's lifetime.

A tiny C `snapshot_observe` adapter makes the owned copy observable across
translation units, matching Rust's black_box on its owned buffer. It performs
no parsing or validation. The library builds without LTO. Snapshot policy,
validation and traversal remain in Goose or the Rust control.

## Historical prototype measurements, 2026-10-26

These compare the original test harness, including its indexed Goose path.
They are evidence about representation and analysis costs, not timings of the
new CLI. The CLI additionally validates the envelope and uses the nested walk.

AMD EPYC 9V74 80-Core Processor; Linux-6.18.55-x86_64-with-glibc2.41; rustc 1.95.0 (59807616e 2026-04-14); Debian clang version 22.1.8 (1~deb13u4); goose a108677 (runtime fba599d313fe). Rust release and Clang `-O3`.

Twenty-one measured samples follow two warmups, in seeded randomized order.
No builds or tests ran concurrently with measurement. The main corpus combines
independent source fixtures for storage/traversal, not as one runnable program.
Refusals and input hashes are recorded in the JSON.

The native source frontend loaded 207 root fixtures. The report records 16
frontend/lowering refusals. The captured data contains 1,000 functions,
5,897 blocks and 44,268 instructions, covering 52 of 56 instruction kinds.
Synthetic conformance inputs cover all 56. The scaling input duplicates this
corpus twice and is explicitly synthetic.

### Representation sizes

| Input | Image | Persisted index | Full file | Native inline IR lower bound |
| --- | ---: | ---: | ---: | ---: |
| real_corpus | 818.7 KiB | 172.9 KiB | 991.7 KiB | 4850.7 KiB |
| repeated_corpus | 1637.4 KiB | 345.8 KiB | 1983.3 KiB | 9701.4 KiB |

The full indexed file is **about 4.9× smaller** than the native inline-struct
lower bound. That bound counts Func, Block and Inst storage at their live
lengths and excludes separately allocated strings/operand vectors and spare
capacity. This compares representation/file size, not measured peak RSS.
**Goose and packed Rust use identical bytes**, so this size benefit belongs
to the format.

The real-corpus Goose reference index additionally requires 354,144 bytes of
transient references. Loaded data and the caller's input buffer may coexist.
A retained-memory/RSS study would need to include those costs.

### Timings

Medians in milliseconds. Parsing/source loading and LLVM generation are outside
all rows. Result teardown is included. Raw image rows exclude the envelope and
persisted-index checks. The raw Rust/Goose loaders perform the same structural
checks and an observable owned copy; Rust's raw comparison does not build an
index. The indexed scan paths include building their respective indexes.

| Operation | Real corpus | Duplicated corpus |
| --- | ---: | ---: |
| Rust pack + index + envelope | 5.508 | 10.318 |
| Rust envelope/index validation + owned view | 2.435 | 5.190 |
| Rust warm file read + envelope/index + owned view | 2.668 | 5.326 |
| Rust image validation + owned copy | 1.175 | 2.346 |
| Goose image validation + owned copy | 2.319 | 4.783 |
| Rust image validation + native IR reconstruction | 6.139 | 13.564 |
| Goose load/save + Rust native IR reconstruction | 9.239 | 19.443 |
| Clone native IR already in memory | 4.581 | 8.115 |
| Rust load/index + 10 reverse opcode scans | 1.553 | 3.021 |
| Goose load/reference index + 10 reverse opcode scans | 3.705 | 7.808 |
| Goose load + 10 nested opcode scans | 14.050 | 28.852 |
| Rust native IR: 10 scans, without loading | 1.675 | 3.654 |

The typed reference index reduces Goose's real-corpus load-plus-ten-scans time
from about 14.0 ms to 3.71 ms. Packed Rust completes its indexed operation in
about 1.55 ms. These passes count opcodes; they are not complete optimizers or
measurements of generated Python execution. The nested traversal scans forward;
both indexed paths scan in reverse. The native Rust scan-only row has no load
cost and is only a reference boundary.

Cloning native IR is an in-memory reference, not a parser/file-loader baseline.
The Goose round-trip/materialization row includes returning to the existing
Rust compiler representation. Analyses kept entirely in a packed representation
would have a different boundary. The file-read row uses the OS page cache.
No cold-storage or cold-CLI speedup has been established. CodeUnit/class/import
metadata, invalidation and whole-program launch still need integration work.

Real-corpus raw image-loading interquartile ranges: Rust 1.091–1.210 ms; Goose 2.214–2.452 ms. Other intervals and all samples are in the JSON.

## Validation and conclusion

- Historical harness: 253 Rust tests passed; separate executor experiments were present.
- Snapshot conformance was explicitly exercised by the benchmark harness.
- All 56 instruction cases and nested operator/builtin/tag cases round-trip.
- Full captured-body equality and verifier outcomes match after restoration.
- Five assertion-based programs run before/after restoration with both runtime
  linkages: 20 native executions.
- Rust and Goose agree on 512 deterministically mutated images, plus empty and
  truncated images. This is a bounded conformance check, not exhaustive fuzzing.
- Envelope tests cover versions, schemas, context keys, checksums and invalid
  instruction starts. Constant ownership/depth and float-bit cases are covered.

**The format is promising; Goose is not the faster implementation here.**
Snapshots are much smaller and restore real bodies correctly. Indexing matters
for repeated passes. The Rust control has lower loading/traversal overhead and
avoids a representation round trip into the current compiler. This supports
exploring a packed Rust cache/view before replacing compiler components with
Goose. Goose's automatic typed validation is useful, but does not compensate
for the measured integration costs.

## Reproduce

```bash
bash tools/setup_goose_snapshot.sh
source target/goose/activate.sh
make test-goose-snapshot
python3.12 benchmarks/bench_goose_snapshot.py --runs 21
```

After intentional schema changes, run `python3.12 tools/generate_goose_snapshot.py`
and rebuild the optional library. Setup/tests run the generator's `--check`.
The experiment currently supports 64-bit Linux.

Library SHA-256: `1ce3c946206c136e3681b0823e793292fb782cc67db4bc988c387d8673252f62`.

Release harness SHA-256: `15a37cd5f58d587ac01964f7de11abbd18423175e2c3ebc92d3a1d8aae98567d`.

The ignored `tests/.bench_artifacts/goose-snapshot.json` contains binary,
source/fixture hashes, refusals and every sample. Logs share its basename.
Generated `.pysnap` files and replay inputs are under
`tests/.bench_artifacts/goose-snapshot/`; they are not guaranteed in a fresh checkout.
