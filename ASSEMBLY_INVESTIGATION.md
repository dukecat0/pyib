# Assembly opportunities in the JIT

Investigated 2026-10-12 on macOS ARM64, baseline `f52b62731cdd60772f1928e61dd0475bc7d3c474`, LLVM/Clang 22. The compiler reports host CPU `apple-m1`.

The strongest measured opportunity is a contiguous-array reduction fast path. Hand-written assembly is not justified by these measurements: ordinary C already generates NEON, and explicit NEON intrinsics deliver essentially the same performance on large arrays. No production compiler or runtime changes were made for this investigation.

## Where low-level work could help

| Priority | Location | Finding and next experiment |
| --- | --- | --- |
| 1 | `runtime/arrays.c:1149`, `pairwise_sum`; `:1179`, `array_sum_at` | Each element goes through dtype/dimension/stride logic. Add a guarded dense-f64 path, preserving the current pairwise order. This has a measured kernel-level opportunity below. Integer reductions deserve a separate experiment. |
| 2 | `runtime/strings.c:680`, `str_rsearch_neon` | Already filters 16 candidate starts with NEON, but a nonempty block triggers a scalar walk of its lanes. A candidate-mask extraction plus highest-set-bit iteration is worth testing on sparse hits and frequent false positives. No speedup was measured here; extraction/setup could lose. Intrinsics should be the first prototype. |
| 3 | `runtime/collect.c:354`, `mark_values` | Already checks blocks with SIMD. A positive block revisits tags scalar-wise. Retaining a per-element candidate mask might help large columns with sparse references. Benchmark against dense-reference and all-scalar columns; no gain is established here. |

For dictionary-heavy programs, investigate typed values and selected helper inlining before assembly. `runtime/containers.c:1412` follows dependent slot/hash/key loads and can call equality. Rewriting those instructions does not remove pointer dependencies. `src/compiler/dicts.rs:114` still emits the runtime lookup and reads the value/tag columns; callers' type knowledge determines which dispatch can disappear. Probe reuse has already been implemented in `src/ir/dict_updates.rs`, so it is not a new recommendation.

## Measured reduction opportunity

Compared the current `pyib_array_sum()` implementation against two isolated dense-f64 kernels:

1. **Dense C:** same recursive splits, eight accumulation chains, tail and final addition order; direct contiguous loads replace `array_get_at()`.
2. **Dense NEON:** four two-lane vector accumulators, keeping the same addition order.

Clang `-O2`, no fast-math, no LTO, separate translation units. The baseline runtime is compiled into the probe as ordinary native code, approximating the default archive JIT's runtime boundary. Allocation and initialization are excluded. Each iteration mutates an input and consumes the result through a volatile sink. Seven fresh-process samples per mode, randomized order, one warmup per mode; medians below.

| Elements | Current runtime, ns/element | Dense C | Dense NEON | Current / dense C |
| ---: | ---: | ---: | ---: | ---: |
| 128 | 1.3851 | 0.1280 | 0.1195 | 10.83× |
| 65,536 | 1.4196 | 0.1761 | 0.1761 | 8.06× |
| 1,048,576 | 1.5653 | 0.1871 | 0.1929 | 8.37× |

The dense C disassembly already contains `fadd.2d` and vector loads. The generic reduction retains per-element branches, scalar accumulation through a stack array, and a 2-D path containing `sdiv`. The division is not executed for the measured 1-D input; dtype/dimension checks and scalar handling remain relevant there.

Explicit NEON improves the 128-element case by about 7% over dense C, ties at 65,536 and is about 3% slower at 1,048,576. These small differences need a tighter follow-up before choosing intrinsics. None measures hand-written assembly.

Both prototypes were bitwise identical to the baseline on 1,550 finite-data cases: lengths 0–300 and larger boundary cases, repeated 0.1, signed zeros, random signed values, cancellation-heavy values, and tiny magnitudes. This is an investigative prototype, not production validation: NaN payload behavior, floating-point exception flags, views, dtype conversion, and dispatch guards still need validation. The prototypes only accept contiguous f64 data. The existing generic path must remain for other layouts and dtypes.

These are **kernel speedups**, not whole-JIT or dataset speedups. The dataset benchmark does not use NumPy reductions. Production integration would add dispatch and handle validation, which the dense kernels omit.

## Instructions already used

Recompiled current runtime sources to ARM64 assembly at `-O2` and checked:

- `runtime/equal.c:270`, `hash_bytes`: CRC intrinsics already emit `crc32x`, `crc32w`, `crc32h`, and `crc32b`.
- `runtime/strings.c:367`, `count_characters_neon`: byte-lane comparison/accumulation and `uaddlv` already implement vector character counting.
- `runtime/strings.c:680`: reverse search already uses NEON comparisons.
- `runtime/collect.c:354`: tag filtering already emits vector comparisons and horizontal reduction.
- `runtime/pool.h:84`: allocation fast paths are inline C, allowing callers to avoid an extra function call. An external assembly function could reintroduce that overhead.

Do not assume `.S` or inline assembly is intrinsically faster. Arm intrinsics expose the relevant SIMD operations while allowing compiler register allocation. See the [Arm Neon Intrinsics Reference](https://arm-software.github.io/acle/neon_intrinsics/) and [LLVM inline assembly documentation](https://llvm.org/docs/LangRef.html#inline-assembler-expressions).

## JIT execution versus launch time

Rebuilt the release compiler and ran the existing checked dataset harness with three shuffled measured samples per mode and one warmup. All outputs matched CPython. Times are medians, milliseconds:

| Mode | Execution | Complete launch and run |
| --- | ---: | ---: |
| Default archive JIT, O1 | 1238.647 | 1505.008 |
| Bitcode JIT, O1 | 1050.796 | 2101.953 |
| Archive JIT, O2 | 1245.489 | 1538.111 |

Bitcode reduces execution time by about 15%, but increases total time by about 40%. Its LLVM optimization/materialization medians are approximately 403/399 ms, versus 53/62 ms for default JIT. These measurements support testing selective inlining or cached compilation, not enabling whole-runtime bitcode by default. They do not isolate which helper accounts for the execution gain.

The timer wrapper imports `time`, causing the current source frontend to fall back to bytecode; frontend median is about 111 ms in this run. These launch numbers are not representative of source-only scripts. Phase timers can overlap/nest and must not be summed indiscriminately.

`src/jit.rs` uses ORC LLJIT to execute LLVM-generated native code. Its setup is not a bytecode dispatch loop that can simply be replaced with assembly. `src/compiler/entry.rs:1920` defaults to O1; an O2 experiment did not improve this dataset. Other vectorizable workloads can behave differently.

## Local evidence and reproduction

Ignored artifacts under `target/assembly-investigation/` contain `reduce_probe.c`, `dense.c`, `neon.c`, `validate.c`, `reductions.json`, `validation.txt`, generated `.s` files, and a baseline runtime snapshot. Run `python3.12 target/assembly-investigation/run_probe.py` to rebuild and repeat the kernel comparison against that snapshot. `target/assembly-dataset.json` contains compiler/source hashes, raw JIT samples, and phase records. Source line references above refer to the baseline revision.

```sh
cargo build --release
python3.12 tests/bench_jit.py --filter benchmark_dataset --runs 3 --warmup 1 \
  --modes jit,jit-bitcode,jit-o2 --compiler-timings \
  --output target/assembly-dataset.json
```

Use the recorded revision to reproduce the baseline. Concurrent edits to `runtime/arrays.c`, `runtime/arrays.h` and `runtime/numpy_unary.def` appeared after the measurements; they were left untouched. Final prototype correctness checks used a `git show` snapshot of the baseline runtime to avoid mixing revisions. The local Homebrew Clang's default SDK path was missing, so probe builds explicitly used the SDK returned by `xcrun --show-sdk-path`.

Recommended next change: implement and validate the guarded contiguous-f64 reduction in C, inspect its generated instructions, and benchmark actual JIT scripts. Only attempt assembly if a remaining instruction-selection or scheduling problem is both visible in the disassembly and measurable.
