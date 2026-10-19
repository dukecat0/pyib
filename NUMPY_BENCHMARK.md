# OpenBLAS matmul implementation and benchmarks

Measured in WSL2 on an AMD Ryzen 5 9600X (6 cores / 12 threads).
NumPy 2.5.2, standalone OpenBLAS 0.3.26 LP64 (Cooperlake dispatch),
Clang 22.1.8, Linux x86-64. Every comparison uses one BLAS thread. This change
accelerates `float64` `@` and `np.matmul`; it does not implement the full NumPy
extension or add FFT/linalg entry points.

## Implementation

`runtime/arrays.c` keeps the existing descriptors, shape/casting checks,
broadcasting, collector ownership, result layout and buffered output writes.
Eligible products call OpenBLAS's existing `cblas_dgemm` through an optional
dynamic loader, shared by executable and archive/bitcode JIT modes. Ordinary,
transposed and padded matrices are passed directly. Other core strides use
scratch buffers reused across batches. Half, integer and bool arithmetic and
empty contractions use the existing kernel.

The loader checks OpenBLAS configuration before calling its kernel and rejects
`USE64BITINT` builds. No `PyObject`, Python interpreter, NumPy extension, or
CPython ABI is used. `ldd` on the generated fixture lists only libc, libm and
the system loader; OpenBLAS and its native dependencies load on demand.

## Warmed operation timings

Five shuffled fresh-process samples per case; the table reports medians in
milliseconds per product. Input construction and two warmup products are
excluded. Result allocation and release are included on both sides. The native
harness uses `-O2 -flto` for both old and new kernels. Checksums must match NumPy
before a timing is accepted; full per-element correctness is checked separately.

The old kernel is compiled from the literal pre-change `arrays.c` snapshot,
SHA-256 `36ec02436a6fcf058b115199c7bc4504a7bc35d7ad112343801c34f337d48f83`.
The new source SHA-256 is `c54ae416c2acda40944747fcb06be88a0acb3cb44d59fd896ae1b46ff41f36cf`.
These warmed measurements use `PYIB_BLAS=1` to exercise BLAS at every eligible
size, including small repeated products.

| Product / layout | Original ms | OpenBLAS ms | NumPy ms | Speedup |
| --- | ---: | ---: | ---: | ---: |
| 8×8 contiguous | 0.0031 | 0.0002 | 0.0006 | 18.2× |
| 32×32 contiguous | 0.1735 | 0.0006 | 0.0011 | 292.5× |
| 64×64 contiguous | 1.3798 | 0.0038 | 0.0043 | 365.6× |
| 128×128 contiguous | 10.9588 | 0.0397 | 0.0412 | 275.8× |
| 256×256 contiguous | 93.0342 | 0.2940 | 0.3107 | 316.4× |
| 512×512 contiguous | 761.1696 | 2.2614 | 2.5861 | 336.6× |
| 128×128 transpose | 11.6077 | 0.0408 | 0.0417 | 284.4× |
| 128×128 packed | 12.2256 | 0.0555 | 0.0465 | 220.4× |
| 16 batches of 32×32 | 3.5808 | 0.0075 | 0.0081 | 474.8× |

NumPy's wheel uses a different OpenBLAS build (0.3.34 ILP64, Haswell dispatch)
from pyib's standalone library. The thread count and workload match, but the
comparison is not between identical BLAS builds.

Raw samples, iteration counts, compiler identity, backend configuration and
source hashes: [operation results](tests/.bench/numpy_matmul.json).

## First use and whole-program timings

Loading the standalone library from this checkout's `/mnt/c` filesystem costs
about 70.0 ms in a fresh process. Filesystem caches are warm; this is first
use in a process, not a disk-cache eviction test. The operation JSON also records
first-product timings for each native sample.

`PYIB_BLAS=auto` therefore defers loading until eligible products accumulate
16,777,216 multiply-adds across their batches (one 256-square product or eight
128-square products). After that, eligible core products
with at least 512 multiply-adds reuse BLAS. `PYIB_BLAS=1` opts into immediate
loading for smaller repeated workloads. Installing the native library in the
WSL filesystem may reduce loading cost; that configuration was not measured.

The whole-program workload creates its inputs, performs eight 256-square
products, and prints a checked integer checksum. Five shuffled samples, one
warmup per mode, fresh process for every sample. Execution includes input setup,
first-use BLAS loading, allocation/GC and printing. Wall time additionally
includes process startup and, for JIT, frontend/code generation and optimization.
Compilation of the AOT binary is excluded. NumPy import is inside its execution
timer. BLAS loading is inside native execution timers. `*-no-blas` sets
`PYIB_BLAS=0` in the same compiler/binary, selecting the original scalar loops.

| Mode | Execution ms | Launch-inclusive wall ms |
| --- | ---: | ---: |
| cpython | 73.469 | 101.667 |
| aot | 77.138 | 87.815 |
| aot-no-blas | 769.608 | 778.585 |
| jit | 79.193 | 327.080 |
| jit-no-blas | 792.385 | 1036.804 |
| jit-bitcode | 78.325 | 943.625 |
| jit-bitcode-no-blas | 768.367 | 1619.898 |

Raw samples and executable/compiler source hashes:
[AOT/JIT results](tests/.bench/numpy_matmul_execution.json).
JIT compilation remains a substantial cost. For this workload the default
archive JIT launches faster than the optional bitcode JIT. Kernel speedups
should not be read as equal speedups for complete short programs.

## Use and reproduce

From the repository root in WSL, enable the local OpenBLAS copy downloaded for
these measurements:

```bash
source tests/.pyib_artifacts/openblas/env.sh
export OPENBLAS_NUM_THREADS=1
```

That copy was unpacked inside ignored test artifacts, without installing a
system package. For a permanent installation on Ubuntu/WSL, install
`libopenblas0-pthread`; macOS can use Homebrew's `openblas`. With a normal native
installation, auto mode needs no environment setup. An alternate LP64 library
can be selected with `PYIB_BLAS_LIBRARY=/absolute/path/to/libopenblas.so.0`.
Set `PYIB_BLAS_VERBOSE=1` to confirm the loaded backend. Set `PYIB_BLAS=0` to
disable it. Ordinary executables retain scalar fallback when OpenBLAS is absent.

```bash
python3.12 tests/bench_numpy_matmul.py \
  --baseline-source tests/.pyib_artifacts/arrays-before-blas.c
# Or compare the current BLAS and scalar paths:
make bench-numpy

PYIB_BLAS=1 OPENBLAS_NUM_THREADS=1 OPENBLAS_DEFAULT_NUM_THREADS=1 OMP_NUM_THREADS=1 \
python3.12 tests/bench_jit.py --runs 5 --filter benchmark_numpy_matmul \
  --modes cpython,aot,aot-no-blas,jit,jit-no-blas,jit-bitcode,jit-bitcode-no-blas \
  --output tests/.bench/numpy_matmul_execution.json
```

Generated executables need the optional native OpenBLAS library for acceleration;
Python and NumPy are used only as build/test/benchmark reference tools.
See [NUMPY_API.md](NUMPY_API.md#matrix-products) for dispatch and ABI boundaries.

## Validation

- Release build and 216 Rust/runtime tests with C/Rust warnings treated as errors.
- 245,598 NumPy observations across 5,820 programs, all matching with BLAS enabled.
- 870 focused matmul programs under AddressSanitizer and UndefinedBehaviorSanitizer.
- 25 JIT integration tests, including AOT parity, archive/bitcode JIT and GC stress.
- Loader tests cover disabled mode, missing libraries, bad controls, absent
  symbols, ILP64 rejection, cold-load deferral/reuse and floating-point overflow.
- The new native fixture covers transposes, interleaved packing, vector products,
  batch broadcasting/layout, casts, empty contractions and overlapping outputs.

CI now installs optional native OpenBLAS for differential and sanitizer jobs.
Its new backend checks run as a harness instead of being compiled as Python
programs. CI configuration changes were inspected locally; CI was not run here.
