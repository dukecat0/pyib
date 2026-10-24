# Sorting evaluation (benchmark only)

Compares the generic stable `pyib_list_sort()` in `runtime/containers.c`
against C++ standard-library sorts, VQSort, x86-simd-sort AVX2/AVX-512, and
several configurations of the paper authors' Powersort implementation.
Research references and versioned source URLs are in [SOURCES.md](SOURCES.md).

`bench.py` is the original adoption experiment: its C-only runtime build leaves
the production SIMD macro disabled. The production integration is measured
separately by `integration.py` below. The existing
`tests/cases/benchmark_sort.py` deliberately implements insertion sort to test
indexed access; it does not benchmark `list.sort()`.

## Run (WSL/Linux)

Requires x86-64 with AVX2 and AVX-512F/DQ, Clang/Clang++ 22, C++17/libstdc++,
git, Python 3.12 and `taskset`. This benchmark binary is host-specific; it is
not the CPU-dispatched production integration.

```sh
# Pick an explicit scratch/dependency path; the driver pins all three commits.
python3.12 benchmarks/sort/bench.py --deps /your/scratch/sort-deps --fetch --check-only
python3.12 benchmarks/sort/bench.py --deps /your/scratch/sort-deps --runs 7
python3.12 benchmarks/sort/bench.py --deps /your/scratch/sort-deps --sanitize --check-only
python3.12 benchmarks/sort/summarize.py tests/.bench_artifacts/sort/run-XXX/results.json
```

A complete run writes the executable, object files, exact build commands,
compiler logs, CPU description, pinned dependency commits, source/binary SHA-256
hashes and raw samples into a private ignored `tests/.bench_artifacts/sort/run-*`
directory. `--binary PATH` reuses a completed manifest-matched build, verifying
compiled-source hashes and dependency pins. Sanitized builds cannot be timed.
The dependency checkout is not modified by the harness.

## Measurement contract

- Single-threaded, pinned to WSL logical CPU 2 by default; CPU clocks/host
  scheduling are not locked. No claims about multicore sorting or other CPUs.
- All runtime C sources are compiled unchanged at `-O2 -march=native`, no LTO.
  Candidates use the same optimization level, with an explicit AVX2 build for
  the AVX2 comparison. This measures a native-target C-runtime boundary, not
  compiler startup/JIT latency or bit-for-bit reproduction of pyib's bitcode
  optimization pipeline or generic precompiled archive.
- Times include full-call eligibility/adaptivity scans, sorter allocation and
  release. Generation, reset and exact output validation are outside timers.
  Input reset warms memory; these are repeated warm-call measurements.
- One randomized warmup and seven randomized method-order rounds by default;
  each sample accumulates at least 15 ms of sort time. Banked calls amortize
  clock overhead. Large sorts may need only one call in a sample.
- Five lengths: 32, 256, 4096, 100000 and 1000000. Nine numeric distributions:
  random integers, random floats, sorted, reversed, nearly sorted, 32 distinct
  values, all equal, organ-pipe and skewed natural runs. Six extra string/mixed
  numeric fallback controls give 51 workloads.
- Exact output is checked after every timed batch, including tags and all
  floating bits. `--check-only` covers 15 distributions and 30 boundary lengths,
  including NaN payloads, signed zero, infinities and subnormals. Record tests
  independently check stability of all four Powersort configurations.
- Non-NaN expected results use independent `std::stable_sort` over value/tag
  records. NaN fallback is checked against existing pyib behavior, **not**
  claimed to reproduce CPython's unordered-comparison choices.

## Methods and limits

- `pyib`: existing stable natural pairwise mergesort, including its typed paths.
- `powersort2`: authors' 2-way, `COPY_BOTH`; `powersort2_half`: `COPY_SMALLER`.
- `powersort4_stages`: authors' nonsentinel `GENERAL_BY_STAGES_SPLIT`.
- `powersort4_numeric`: authors' `WILLEM_TUNED`; infinity inputs use the
  nonsentinel method because sentinels must exceed every input element.
- `xss_avx2`, `xss_avx512`, `vqsort`: complete numeric adapters, not naked
  array-kernel timings. VQSort uses static native Highway `AVX3_DL` here.
- `hybrid_xss512`: naive full-scan adaptivity prototype, retained as a negative
  performance control. It slows down already ordered input in this experiment.
- `hybrid_vq_conservative`: a second prototype. Inputs shorter than 4096 retain
  pyib; 32 sampled adjacent comparison directions reject run-like inputs before
  a full eligibility scan. Fewer than eight direction changes retains pyib.
  Otherwise eligible input is sorted with VQSort. This is a heuristic evaluated
  on this matrix, not a universally optimal threshold.

Every candidate adapter only specializes uniform-tag numeric lists without
NaNs or negative zero. Other cases use the existing sorter. Equal values in
that eligible representation have identical payload/tag bits, so internal
instability cannot reorder distinguishable records there. This argument does
**not** license the same shortcut for mixed numeric tags, `key=`, strings or
objects. **String/mixed rows are fallback-overhead controls, not independent
string/mixed sorter comparisons.**

Production now uses the conservative numeric-only policy with native CPU
dispatch. Running this original candidate harness does not enable that policy
in its C-only baseline; do not mistake that row for the integrated compiler.

## Integrated compiler comparison

```sh
python3.12 benchmarks/sort/integration.py --before-compiler /path/to/preserved/pyib --runs 7
```

This compiles actual `list.sort()` calls with the preserved and current
compilers, interleaves fresh executable processes on a pinned logical CPU, and
times sorting prebuilt banks only. Dispatch, complete eligibility scans and
sort allocations are included; input generation/copies, launch and validation
are excluded. It checks every result for order and a deterministic numeric
fingerprint against CPython, rather than claiming cryptographic/exact bitwise
validation. The direct regression harness separately checks exact records.
The manifest records source/compiler/executable hashes and raw repeated samples.
These reset-warmed execution timings are not application or startup speedups.

The Powersort research headers use GNU/Clang C++ extensions and instantiate
unused sentinel branches. The adapter uses compatible libstdc++ iterator
wrappers without copying input, and supplies numeric limits for stability-test
records to allow those templates to compile; the selected algorithms and
upstream source files remain unchanged. Compiler warnings are retained in logs.
