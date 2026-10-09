# JIT versus Codon — 2026-10-09

This comparison measures the binary before the subsequent startup optimization. See [PERF.md, finding 29](PERF.md#finding-29--jit-needlessly-starts-a-python-frontend-for-source-supported-scripts) for the new automatic frontend policy and before/after measurements.

The next dictionary optimization reduced dataset execution by 29% and its aggregation phase by 40%. A fresh comparison puts dataset execution at 1.29× Codon, down from 1.82× on the preserved startup-optimized baseline. See [PERF.md, finding 31](PERF.md#finding-31--dictionary-updates-repeated-a-successful-lookup) for the measurements and scope; the tables below retain the original comparison.

The default JIT executes the 20M-record dataset in **1,534.6 ms**, versus **828.6 ms** for Codon (1.85× slower). Launch-inclusive time is **1,723.0 ms versus 849.4 ms**. Objects, list sorting, integer-key dicts and generators show larger execution gaps. Floating-point arithmetic is essentially equal; Fibonacci and fresh string-key dictionaries favor the JIT.

Codon compilation is excluded from its run column. Its measured builds took 1.97–3.15 s, so compile-and-run favors the JIT throughout this corpus. Each build was measured once; execution numbers are medians of seven samples. The execution gap and the lifecycle advantage are different results.

## Method

- macOS 26.1 ARM64; LLVM 22.1.8; CPython 3.12.8; Codon 0.19.6.
- Unsanitized release build at commit `464bbf261f896ef408293d1f6468ea042c3503a1`; binary SHA-256 `a6f8f2fd5fba6ca373fbfb74d8c8b9bbb873fedfc435519e12e4b12990c0493a`.
- Fourteen workloads, six modes, one warmup and seven measured runs per mode: 588 measured samples. Fresh processes, serial execution, shuffled mode order within each repetition (seed 0). Runtime materialization caches are warmed; generated program code is never cached.
- Program execution is timed inside the script; wall time includes loading, frontend extraction, compilation and shutdown. Overhead is wall minus execution. These quantities are summarized independently, so their medians need not add exactly.
- Every timed sample and warmup must exit successfully and match CPython output. CPython runs once per workload as the reference; it is not a timed comparison mode in this batch.
- The floating-point loop is unchanged. Its final negative result is printed as three positive integer chunks: billions, remaining whole units, and fractional units scaled by 128. This avoids Codon's shorter default float formatting while preserving all significant bits at this result's magnitude. Every chunk fits pyib's current int conversion range. Other workload bodies are unchanged.
- One Codon dataset execution was a 1,477 ms outlier; its other samples were 824–853 ms. Use the repeated samples and medians, rather than a single run.

## Execution only

All values are milliseconds. Ratio is default JIT / Codon; above 1 means JIT takes longer. Sub-millisecond ratios, especially the optimized-away allocation workload, should not be treated as stable speedup estimates.

| Workload | Default JIT | Bitcode JIT | pyib AOT | Codon | JIT / Codon |
|---|---:|---:|---:|---:|---:|
| function | 0.016 | 0.010 | 0.009 | 0.015 | startup / folded |
| fib | 450.712 | 450.958 | 492.316 | 492.194 | 0.92× |
| alloc | 10.223 | 9.702 | 9.417 | 0.017 | startup / folded |
| dataset | 1534.558 | 1349.628 | 1332.183 | 828.559 | 1.85× |
| dict | 16.616 | 16.141 | 16.149 | 2.081 | 7.99× |
| float | 75.924 | 75.861 | 75.997 | 75.302 | 1.01× |
| gc_scan | 169.770 | 150.394 | 146.466 | 79.917 | 2.12× |
| generators | 20.095 | 18.036 | 17.706 | 3.320 | 6.05× |
| knapsack | 6.539 | 6.269 | 4.604 | 1.651 | 3.96× |
| n_queens | 29.908 | 26.257 | 21.851 | 12.514 | 2.39× |
| objects | 13.225 | 11.493 | 11.403 | 1.284 | 10.30× |
| sort | 14.043 | 12.150 | 12.148 | 1.543 | 9.10× |
| string_keys | 523.833 | 502.435 | 488.261 | 705.261 | 0.74× |
| strings | 17.702 | 14.729 | 14.223 | 13.995 | 1.26× |

## Launch-inclusive run time

Codon and pyib AOT executables are already built; JIT compiles the script on every invocation. Codon build measurements are separate single observations. All values are milliseconds.

| Workload | Default JIT | Codon run | JIT overhead | Codon build | Codon build + run |
|---|---:|---:|---:|---:|---:|
| function | 89.0 | 15.9 | 88.9 | 1967.4 | 1983.3 |
| fib | 543.4 | 510.2 | 92.7 | 2079.0 | 2589.2 |
| alloc | 110.8 | 15.8 | 100.6 | 2299.3 | 2315.1 |
| dataset | 1723.0 | 849.4 | 189.0 | 3153.1 | 4002.6 |
| dict | 131.3 | 18.4 | 114.7 | 2507.8 | 2526.2 |
| float | 178.4 | 91.5 | 102.5 | 1979.7 | 2071.2 |
| gc_scan | 297.1 | 96.8 | 127.3 | 2072.7 | 2169.4 |
| generators | 133.6 | 19.5 | 113.3 | 1986.8 | 2006.3 |
| knapsack | 115.5 | 18.0 | 109.0 | 2016.8 | 2034.7 |
| n_queens | 156.0 | 28.9 | 126.1 | 2030.0 | 2058.9 |
| objects | 121.9 | 17.4 | 108.5 | 1984.8 | 2002.1 |
| sort | 132.9 | 17.6 | 118.6 | 2026.6 | 2044.2 |
| string_keys | 635.0 | 724.4 | 110.0 | 2224.7 | 2949.0 |
| strings | 122.0 | 30.5 | 104.3 | 2020.7 | 2051.2 |

## Optimization tradeoffs

O2 is the existing `PYIB_MODULE_OPT=2` option. Bitcode enables runtime inlining. These measurements do not justify changing either default.

| Workload | JIT O1 wall | JIT O2 wall | Bitcode O1 wall | Bitcode O2 wall | Bitcode execution gain over default |
|---|---:|---:|---:|---:|---:|
| function | 89.0 | 90.7 | 306.2 | 328.1 | 37.3% |
| fib | 543.4 | 608.4 | 778.5 | 857.7 | -0.1% |
| alloc | 110.8 | 111.4 | 368.1 | 394.4 | 5.1% |
| dataset | 1723.0 | 1753.6 | 2233.8 | 2367.3 | 12.1% |
| dict | 131.3 | 134.2 | 516.5 | 578.5 | 2.9% |
| float | 178.4 | 178.1 | 432.2 | 467.5 | 0.1% |
| gc_scan | 297.1 | 302.4 | 740.8 | 808.0 | 11.4% |
| generators | 133.6 | 133.0 | 389.5 | 404.2 | 10.2% |
| knapsack | 115.5 | 120.2 | 388.1 | 421.6 | 4.1% |
| n_queens | 156.0 | 155.4 | 413.0 | 440.8 | 12.2% |
| objects | 121.9 | 123.2 | 381.0 | 415.8 | 13.1% |
| sort | 132.9 | 137.1 | 415.9 | 453.7 | 13.5% |
| string_keys | 635.0 | 637.8 | 972.2 | 1027.1 | 4.1% |
| strings | 122.0 | 124.2 | 582.3 | 668.5 | 16.8% |

Bitcode O1 improves dataset execution by 185 ms but adds about 693 ms of overhead: total time rises from 1,723 to 2,234 ms. It loses on total time on all fourteen workloads. O2 offers small, inconsistent execution changes, raises most wall times and slows Fibonacci execution by approximately 13%.

## Follow-up experiments

These probes ran after the main suite, with seven measured samples, one warmup, shuffled command order and checked output. Raw data is in [codon-diagnosis-2026-10-09.json](tests/.bench_artifacts/jit/codon-diagnosis-2026-10-09.json). The locally saved [probe driver](tests/.bench_artifacts/jit/codon_diagnose.py) reproduces them.

### Startup: the Python helper is a measurable fixed cost

The original six-argument function script has no timer imports and is accepted by `PYIB_FRONTEND=source-only`. Its complete launch times are:

| Command | Median wall ms |
|---|---:|
| extract-bytecode | 49.365 |
| jit-bytecode | 89.453 |
| jit-source-only | 42.233 |
| codon | 15.962 |
| cpython | 32.352 |

The native source frontend saves **47.2 ms (2.12× faster launch)** on this supported script. Running the bytecode extraction helper alone takes **49.4 ms**. This establishes a substantial frontend cost; it does not attribute the remaining native launch time to individual LLVM stages. The timed corpus imports `time`, which the source frontend currently refuses, so it cannot use this path unchanged.

### Dataset: aggregation dominates the gap

Only timers were added around the original aggregation and parsing calls; the final checksum still matches CPython. Values are milliseconds.

| Mode | Aggregation | Parsing | Complete wall |
|---|---:|---:|---:|
| jit | 1111.360 | 419.032 | 1719.169 |
| jit-bitcode | 1011.863 | 379.867 | 2212.505 |
| codon | 521.445 | 307.942 | 846.033 |

Aggregation is **2.13× slower** in the default JIT and accounts for approximately **84% of the execution difference**. Parsing is 1.36× slower. Even with bitcode, aggregation remains 1.94× behind Codon. Prioritize the grouped count/update path before string parsing.

### Dict: one arithmetic rewrite does not explain the loss

The control replaces `(seed * 1103 + 12345) % 32768` with `(seed * 1103 + 12345) & 32767`. All seeds are nonnegative integers, so the output is unchanged. Both versions were interleaved in this batch. Execution medians are milliseconds.

| Mode | Original | Bit-mask control |
|---|---:|---:|
| jit | 16.462 | 15.856 |
| jit-bitcode | 15.988 | 15.888 |
| codon | 2.053 | 2.049 |

The default JIT saves only 3.7%; bitcode saves 0.6%, and Codon is essentially unchanged. The eightfold dict gap is not primarily this power-of-two modulo. This control does not isolate the second modulo or all integer arithmetic.

## Where to improve, in order

1. **Frontend launch and reusable code.** Extend native frontend coverage to imports used by ordinary scripts, then measure each LLVM/ORC stage before choosing a code cache or a persistent execution process. The existing source path already demonstrates a 47 ms saving; caching and persistence are proposals, not measured improvements.
2. **Dictionary probe reuse and typed values.** Dataset aggregation is the largest absolute compute deficit. The optimized dict IR retains three explicit `pyib_dict_find` calls on the normal hit path, plus `pyib_dict_store`, for the same key in one iteration. It also reads a value tag and keeps string-versus-numeric addition branches even though this workload stores only integers. Reuse a proved-valid entry across contains/read/update and specialize closed integer-valued dictionaries. These mechanisms are visible in IR; their individual shares of the deficit still need isolated measurements. Fresh string-key hashing already wins this corpus, so a blanket hash redesign is not supported by this comparison.
3. **Scalar replacement and typed container access.** Codon folds the allocation benchmark to the constant `160000800000`: its disassembled `main` prints that immediate and contains no benchmark loop. pyib's optimized IR still calls `pyib_list_new_reserved` inside the loop and populates value and tag buffers. Eliminate fixed-size nonescaping list/object construction before runtime lowering; extend typed element/field fast paths and hoist checks only where lifetimes and mutations prove it sound. Objects are 10.3× and insertion sorting 9.1× slower in execution. Their individual allocation, dispatch and access costs have not been separately profiled.
4. **Recover selected inlining without compiling the whole runtime.** Bitcode saves about 12% of dataset execution and 17% of string execution, but loses on total time everywhere. Try a small set of hot runtime helpers, or cached optimized runtime code, and measure launch cost as well as execution. Neither approach was implemented or benchmarked here.
5. **Fuse nonescaping generator producer/consumer loops.** Generator execution is 6.05× slower and remains 5.43× slower with bitcode. The existing `degen::drive` rewrites iteration to `StepGen`; the runtime path still creates a heap frame and resumes a state machine. Producer/consumer fusion is a candidate to test, not a demonstrated cause attribution.

Keep O1 and archive linking as defaults based on these measurements. Float arithmetic is within 1% of Codon, Fibonacci execution is about 8% faster, and fresh string-key dict execution is about 26% less time (1.35× faster).

## Changes and validation

`tests/bench_jit.py` now supports `codon`, `jit-bitcode-o2` and `--all-benchmarks`, records build durations and reproducibility metadata, and reuses existing Codon discovery/runtime linking. README includes the comparison command. Product compiler/runtime code was not changed. The complete comparison checked all 588 measured samples and 84 warmups against CPython; a separate short run exercised the original CPython/AOT/JIT modes. Python syntax compilation and `git diff --check` passed.

## Reproduction

```bash
cargo build --release
python3.12 tests/bench_jit.py --all-benchmarks --runs 7 --warmup 1 \
  --modes jit,jit-o2,jit-bitcode,jit-bitcode-o2,aot,codon \
  --output tests/.bench_artifacts/jit/codon-2026-10-09.json
```

Raw medians, every sample, source hashes, compiler identity, build durations and expected output are in [codon-2026-10-09.json](tests/.bench_artifacts/jit/codon-2026-10-09.json). The textual table is in [codon-2026-10-09.log](tests/.bench_artifacts/jit/codon-2026-10-09.log). These generated artifacts are ignored by Git.
