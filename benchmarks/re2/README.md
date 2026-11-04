# pyib versus Google RE2

A standalone, benchmark-only comparison of the unchanged pyib Pike VM and
Google RE2. This does not select or integrate a new production regex backend.

## Build and run

Requirements: Python 3.12+, CMake 3.22+, the Unix `file` utility, and matching
C/C++ compilers with LTO support. Run from the repository root. Downloads, build products, and new samples
stay under the already ignored `tests/.bench/re2/` directory.

```sh
python3.12 benchmarks/re2/fetch_deps.py
cmake -S benchmarks/re2 -B tests/.bench/re2/build \
  -DCMAKE_BUILD_TYPE=Release \
  '-DCMAKE_C_FLAGS_RELEASE=-O2 -DNDEBUG' \
  '-DCMAKE_CXX_FLAGS_RELEASE=-O2 -DNDEBUG'
cmake --build tests/.bench/re2/build --target regex_bench -j 2
python3.12 benchmarks/re2/test_benchmark.py
python3.12 benchmarks/re2/bench.py --runs 7 --target-ms 50
```

The downloader verifies pinned archive SHA256 values before extraction. RE2
`2025-11-05` and Abseil `20260817.0` are benchmark-only dependencies; their
source trees, libraries, and licenses are not vendored into this repository.

On Apple Silicon, explicitly add `-DCMAKE_OSX_ARCHITECTURES=arm64` when the shell
runs under Rosetta. Confirm the executable with `file`; neither the shell nor
Python's architecture alone establishes the driver's architecture. For an x86-64
control, use a separate build directory and `-DCMAKE_OSX_ARCHITECTURES=x86_64`.

If inherited `LDFLAGS` point to a different-architecture Homebrew libc++, add
`-DCMAKE_EXE_LINKER_FLAGS= -DCMAKE_SHARED_LINKER_FLAGS=` to this isolated CMake
configuration. Do not change a global shell profile to fix a benchmark build.

Useful options:

```sh
python3.12 benchmarks/re2/bench.py --check-only
python3.12 benchmarks/re2/bench.py --filter 'literal short hit' --runs 3
python3.12 benchmarks/re2/bench.py --driver /path/to/regex_bench --output /path/to/results.json
PYIB_RE2_DRIVER=/path/to/regex_bench python3.12 benchmarks/re2/test_benchmark.py
```

Correctness-only runs write `checks.json`, not `results.json`. The CMake cache
variable `RE2_BENCH_DEPS` can point to pre-fetched RE2/Abseil source directories.
The default source directory is `tests/.bench/re2/deps`.

CMake writes `regex_bench.metadata.json` beside the linked executable. The
runner verifies its executable SHA256 before validation or timing and records
the build's actual C/C++ compilers and source fingerprints, not whichever
`clang` or checkout happens to be current when `--driver` is used. Keep this
sidecar with alternate or preserved drivers. A missing, invalid, or mismatched
sidecar is an error; use a clean rebuild to regenerate it if necessary.
Dependency fingerprints cover the configured `RE2_BENCH_DEPS` source trees.
An adjacent download manifest, if present, is recorded only as declared archive
pins, separately from the actual source fingerprints.

## Method and boundaries

- Eighteen workloads, each measured in three phases: warmed matching; fresh
  compile/destruction; fresh compile plus first match and destruction.
- Seven samples per engine in the recorded runs. Fresh processes and seeded,
  randomized engine order within each pair; medians, not single best samples.
- Iterations are calibrated independently toward 50 ms, capped at one million.
  Process startup and input setup are outside the timer. Do not time alongside
  builds, tests, or other benchmark runners.
- Both engines return all capture spans, and each timed loop has a checked
  checksum. RE2 is not given a cheaper boolean-only API.
- `kernel.c` includes the existing `runtime/regex.c` to access the unchanged
  private `re_run` implementation without adding a production API. Outside the
  timer, kernel results are checked against the public pyib operation.
- Matching excludes Python Match-object materialization. Pattern source strings
  are prepared outside compilation timers. RE2's lazy first-match setup remains
  inside the compile-plus-first-match phase.
- Inputs are ASCII. RE2 uses Latin1 mode; the CPython oracle uses bytes with
  `re.ASCII`. Unicode, findall/sub/split, memory overhead, complete package
  compatibility, and JIT integration are not established here.

The correctness gate checks 160 shared-subset cases: the 18 workloads, 14
hand-selected edge cases, and 128 seeded generated cases. Two additional probes
are recorded separately as compatibility differences, not counted as successes:

- `a$` on `"a\n"`: CPython and pyib match; RE2 does not.
- `a\Z` on `"a"`: CPython and pyib match; RE2 rejects `\Z`.

## Recorded results: Apple M1

Historical measurement baseline: `20a58af8be7810aa8dda8bd7d7fa84ecb907b870`.
The raw samples are archived in `results/apple-m1-arm64.json` and
`results/apple-m1-rosetta-x86_64.json`. Machine-local dependency paths were
removed from the archives; timing samples, checksums, source hashes, and
compatibility outcomes are preserved. New runs never overwrite these archives.

Primary environment: macOS 26.1, Apple M1, native arm64, Apple Clang 17, `-O2`
and ThinLTO on both engines. Do not mix these values with the Rosetta control.

Median warmed matching, microseconds per operation:

| Workload | pyib | RE2 | RE2 speedup |
| --- | ---: | ---: | ---: |
| Short literal hit | 0.587 | 0.051 | 11.62x |
| Email with captures | 3.908 | 0.661 | 5.91x |
| Log with captures | 3.440 | 0.291 | 11.83x |
| Literal miss, 16 KiB | 348.266 | 0.372 | 936.65x |
| Character-class match, 16 KiB | 569.154 | 72.191 | 7.88x |

Median fresh compilation plus first match, microseconds per operation:

| Workload | pyib | RE2 |
| --- | ---: | ---: |
| Short literal hit | 0.844 | 4.151 |
| Email with captures | 4.914 | 16.036 |
| Log with captures | 4.547 | 19.362 |
| Literal miss, 16 KiB | 350.428 | 2.611 |
| Character-class match, 16 KiB | 608.679 | 79.856 |

RE2 won 18/18 warmed-matching workloads, 0/18 compilation workloads, and 3/18
compile-plus-first-match workloads. The three one-shot wins were the large
inputs. The huge literal-search ratio is workload-specific, not a universal
regex or whole-program speedup claim.

## Verdict: partial

Prototype RE2 only with compiled-pattern reuse/caching and explicit compatibility
handling. `src/compiler/re_builtins.rs` documents that string patterns are
compiled at the call, without a persistent literal-pattern cache. A blind
replacement therefore risks regressing common short one-shot operations.
The independent correctness checks passed on native arm64 and the Rosetta
control, but the two semantic differences prevent a drop-in replacement claim.
