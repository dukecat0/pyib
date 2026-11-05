# Goose and Rust under RSS budgets

The memory-heavy batch hypothesis holds against conventional structures in
these workloads: Goose fits substantially more data in the same measured RSS
budget. Packed Rust matches its record capacity and fits more IR. This follows
the [layout study](goose-strengths.md) and [IR snapshots](goose-snapshot.md).

## Method and limits

The cgroup mount is read-only, so per-child kernel RAM limits could not be set.
A small native parent polls each child's VmHWM every millisecond and kills its
process group above the RSS budget. Final wait4 peak RSS is also checked:
even a job that finishes between polls fails if its recorded peak is too high.
Success requires a normal exit, the expected checksum and a peak within budget.

**These are RSS admission/termination budgets, not kernel-enforced hard RAM
limits.** They do not model cgroup reclaim, shared-page charging, swapping or
OOM-killer behavior. Failed jobs can overshoot between polls; the largest
observed overshoot was 2.42 MiB and all such jobs were rejected. Goose's virtual
reservations are not charged as resident memory. Parent monitoring and input
file generation are outside the child budget.

Budgets are 64 and 128 MiB, with a relaxed 30-second timeout. Capacity means the
largest tested input completing five fresh-process trials; the next input step
failed twice in every case. Steps are 100,000 records or one complete IR corpus
replica. These are measured grid boundaries, not exact byte-level maxima or
future-run guarantees. No search hit its configured input ceiling.

Same-input timings use seven fresh processes after one warmup, in shuffled
implementation order. Builds finish before sampling; no unrelated builds/tests
run concurrently. All successful outputs are checked. Record checksums have an
independent streaming reference. IR opcode histograms agree across representations.

AMD EPYC 9V74 80-Core Processor; Linux-6.18.55-x86_64-with-glibc2.41. rustc 1.95.0 (59807616e 2026-04-14); Clang 22.1.8; goose a108677 (runtime fba599d313fe). Rust optimized/release and Clang `-O3`. Goose revision `a108677d300cb0e8bbb842c35a353abe67a20c6c`.

## Mixed records

Each program constructs the same deterministic mixed records, performs four
scans and tears down. Count is supplied at runtime. The ordinary Rust baseline
is upstream's growing Vec<Event> with separate Strings. The inline Rust control
reserves capacity and embeds the known 15-byte text bound. The packed Rust
control explicitly encodes/decodes safe bytes. Goose fixed and variable enums
use the same input and checksum. This does not exhaust possible optimizations.

### Largest confirmed input

| Representation | 64 MiB RSS | 128 MiB RSS |
| --- | ---: | ---: |
| Rust enum + String | 1.6 million records | 3.3 million records |
| Rust enum + inline text | 2.7 million records | 5.5 million records |
| Goose fixed enum | 3.1 million records | 6.3 million records |
| Goose variable records | 7.1 million records | 14.4 million records |
| Packed Rust | 7.1 million records | 14.3 million records |

At 64 MiB Goose fits about **4.4× as many records** as the enum/String baseline.
Packed Rust has effectively the same capacity. At 128 MiB Goose's lead over
packed Rust is one 100k step and includes different startup footprints; this
is not evidence of a general language-level memory advantage.

### Same one-million-record task, 64 MiB budget

| Representation | Median completion | Median peak RSS |
| --- | ---: | ---: |
| Rust enum + String | 72.10 ms | 39.21 MiB |
| Rust enum + inline text | 49.59 ms | 23.95 MiB |
| Goose fixed enum | 47.75 ms | 20.88 MiB |
| Goose variable records | 46.30 ms | 9.67 MiB |
| Packed Rust | 48.84 ms | 9.88 MiB |

RSS includes generation, construction, scans and teardown. In these examples,
compactness did not require accepting slower common-task completion.

## Actual lowered IR bodies

The base corpus has 1,000 functions, 44,268 instructions and 52 instruction kinds.
Scaling repeats complete bodies, including constants, strings, operands, edges
and metadata. These independent source fixtures are one data batch, not one
runnable combined project. The child reads an already-generated image, validates
and loads it, performs ten opcode-histogram passes, and releases its data.

Native Rust reconstructs owned Func/Block/Inst values. Packed Rust uses an indexed
compact view. Goose uses typed compact values and a typed reference index. This
is a loading/representation batch, not a complete compiler or optimizer workload.

All three use the same release Pyib test host, with about 26 MiB empty-input RSS.
That baseline is included, not subtracted. This tests embedding in that host,
not the minimum standalone footprint of either language. Input-file creation
is outside the child; reading, validation, loading and temporary buffers count.

A private library reserves 512 MiB of virtual space per Goose scratch stack.
The worker permits images up to 128 MiB and Rust allocation claims up to 512 MiB,
so normal prototype limits do not censor the scaling search. Normal snapshot
defaults and the standard library artifact remain unchanged. Reservations are
not resident-memory charges.

### Largest confirmed batch

| Representation | 64 MiB RSS | 128 MiB RSS |
| --- | ---: | ---: |
| Native Rust IR | 221,340 instructions | 619,752 instructions |
| Goose typed compact IR | 841,092 instructions | 2,301,936 instructions |
| Packed Rust | 929,628 instructions | 2,523,276 instructions |

At 64 MiB Goose fits about **3.8× as many instructions** as native Rust IR.
Packed Rust fits more than Goose. Its offset index uses four bytes per
instruction; Goose's temporary typed-reference index uses eight. Allocation
and copy strategies also differ and affect the measured peak.

### Same 44,268-instruction task, 64 MiB budget

| Representation | Median completion | Median peak RSS |
| --- | ---: | ---: |
| Native Rust IR | 33.24 ms | 32.51 MiB |
| Goose typed compact IR | 25.55 ms | 27.40 MiB |
| Packed Rust | 22.23 ms | 27.52 MiB |

Completion includes fresh host/library startup, unlike earlier in-process
snapshot timings. These results do not establish lower memory usage for the
complete compiler or a cold-launch improvement for normal Pyib programs.

## Peaks and times at the capacity boundary

Rows below process different amounts of work. Use the common-input tables above
for direct speed comparisons. Each peak is the maximum across five successful
confirmations; time is their median.

| Batch / representation | Budget | Largest input | Max confirmed RSS | Median time |
| --- | ---: | ---: | ---: | ---: |
| ir / Goose variable records | 64 MiB | 841,092 instructions | 62.42 MiB | 177.3 ms |
| ir / Goose variable records | 128 MiB | 2,301,936 instructions | 126.43 MiB | 315.0 ms |
| ir / Native Rust IR | 64 MiB | 221,340 instructions | 60.14 MiB | 133.3 ms |
| ir / Native Rust IR | 128 MiB | 619,752 instructions | 122.14 MiB | 303.7 ms |
| ir / Packed Rust | 64 MiB | 929,628 instructions | 63.14 MiB | 80.2 ms |
| ir / Packed Rust | 128 MiB | 2,523,276 instructions | 126.77 MiB | 196.2 ms |
| records / Goose variable records | 64 MiB | 7,100,000 records | 63.48 MiB | 307.5 ms |
| records / Goose variable records | 128 MiB | 14,400,000 records | 127.89 MiB | 681.5 ms |
| records / Goose fixed enum | 64 MiB | 3,100,000 records | 62.95 MiB | 156.6 ms |
| records / Goose fixed enum | 128 MiB | 6,300,000 records | 127.04 MiB | 286.7 ms |
| records / Rust enum + String | 64 MiB | 1,600,000 records | 62.11 MiB | 124.0 ms |
| records / Rust enum + String | 128 MiB | 3,300,000 records | 126.93 MiB | 250.2 ms |
| records / Rust enum + inline text | 64 MiB | 2,700,000 records | 62.86 MiB | 159.5 ms |
| records / Rust enum + inline text | 128 MiB | 5,500,000 records | 126.95 MiB | 300.5 ms |
| records / Packed Rust | 64 MiB | 7,100,000 records | 63.68 MiB | 357.1 ms |
| records / Packed Rust | 128 MiB | 14,300,000 records | 127.22 MiB | 639.8 ms |

## Interpretation

The hypothesis is supported for memory-heavy, read-mostly batch data with scoped
lifetimes. Goose processes much larger inputs than conventional enum/String or
wide native IR representations under the same RSS budget. It also finishes the
common task sooner than those conventional baselines here.

The study does not establish superiority over carefully packed Rust. Packed Rust
matches record capacity and gives the best IR capacity and common-task time.
Goose's attraction is compact typed values and automatically checked lifetimes
and loaders with less manual encoding. Mutable object graphs, sustained services,
parallelism, cgroup memory pressure and swapping were not tested.

The CLI now exposes the compact loading/analysis path behind `compact-ir`; see
[build and use](goose-snapshot.md#build-and-use). The measurements above used
the original isolated workers and indexed Goose traversal, not the new CLI.

## Reproduce and validation

```bash
bash tools/setup_goose_snapshot.sh
source target/goose/activate.sh
make test-goose-snapshot
python3.12 benchmarks/bench_goose_memory.py --budgets 64 128 --runs 7 --confirm 5
```

`--skip-ir` runs records only. The runner checks the pinned upstream checkout is
clean and builds all binaries before sampling. It does not replace the normal
snapshot library. Default snapshot image/allocation limits remain intact.

The original study was validated with 253 Rust tests and four optional tests ignored.
Those counts describe the historical harness, which also contained executor experiments.
The tooling suite passed 17, including real within-budget allocations, rejected
overshoots, timeouts and nonzero exits. The final study has 346 monitored jobs:
all 80 capacity confirmations pass and all 32 next-step trials fail the RSS
threshold. Every published successful peak is within budget; checksums match.

A source-hash writer path error occurred after sampling. The final report was
recovered from per-run checkpoints, with workload/monitor/library binary hashes
verified unchanged. The sampling runner is retained, and the corrected report
writer passed a separate complete smoke run. Report recovery introduced no
synthetic timing/peak values and did not rerun the measured workloads.

The ignored `tests/.bench_artifacts/goose-memory.json` holds all observations,
sources, compiler versions, hashes, baselines and boundary confirmations.
`.samples.json` is the incremental checkpoint. Generated sources, binaries and
scaled inputs are under `goose-memory-build/`. These are local artifacts, not
files guaranteed in a fresh checkout.
