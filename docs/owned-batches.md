# Optional owned string batches

`PYIB_OWNED_BATCHES=goose` specializes immediate joins of formatted-string list
comprehensions in the source frontend. It copies each temporary string into one
compact byte buffer and joins that buffer directly into an ordinary Pyib string.
The existing collector still owns the batch lifetime. The default is `off`.

```python
result = "|".join([f"item{i:012d}" for i in range(200000)])
```

This targets temporary storage that cannot escape to Python. A stored list,
custom receiver, generator expression or other consumer keeps its existing
representation. The separator must be a string literal, and the comprehension
element must be an f-string with an interpolation and a nonempty literal part.
For example, `[f"{i}" for i in ...]` stays on the ordinary path. The literal
component ensures string construction produces a fresh exact string, even when
a formatting callback returns an existing object. Nested comprehensions,
filters, evaluation order, formatting callbacks and Python body exceptions use
the existing compiler paths.

## Build and run

Goose batches currently require 64-bit Linux and a C compiler. The setup script
reuses the clean Goose revision pinned by the optional snapshot tooling:
`a108677d300cb0e8bbb842c35a353abe67a20c6c`.

```sh
bash tools/setup_goose_snapshot.sh
source target/goose/activate.sh
bash tools/setup_goose_batches.sh
source target/goose/batches/activate.sh
cargo build --locked --release

PYIB_OWNED_BATCHES=goose target/release/pyib example.py /tmp/example
/tmp/example
PYIB_OWNED_BATCHES=goose target/release/pyib --jit example.py
```

Keep `PYIB_GOOSE_BATCH_LIBRARY` from the batch activation file in the native
program's runtime environment. If you set `PYIB_GOOSE_PREFIX` for setup, source
the activation files under that prefix instead. No Cargo feature is needed.
Ordinary builds need no Goose installation; the shared library loads lazily
only when an eligible Goose batch executes. A missing or incompatible library
is an explicit error, with no silent C fallback.

`PYIB_OWNED_BATCHES=c` provides a control using the same ownership, byte layout
and compiler specialization with a C codec. It needs no Goose library.
The setting is **compile-time**: changing it when running an already compiled
executable does not select another backend. An unset, empty or `off` value uses
ordinary lists. Invalid values are rejected.

Enabling either backend selects the automatic source frontend by default for
both AOT and JIT compilation. Use `PYIB_FRONTEND=source-only` to require it for
reproduction. Explicit `PYIB_FRONTEND=bytecode` and source fallback retain the
ordinary path. The runtime/collector defaults are otherwise unchanged.

## Ownership and boundary

The compiler creates an ordinary empty managed list as the owner. The C runtime
associates its full generation-bearing handle with a separate resizable buffer.
Each member is UTF-8 bytes prefixed by a ULEB byte length. There are no retained
Python child handles, per-element pins, offset tables or materialized replacement
lists. Formatting still creates temporary Pyib strings; normal liveness and
loop-region cleanup can release those after copying.

C allocates and owns the buffer and descriptor. Goose implements stateless
append and join kernels on borrowed byte slices. This is an optional Goose
component, not a second managed heap or a Goose replacement for the collector.
Independent and nested batches each have their own owner and storage. The
private registry is linear in the number of simultaneously active batches.

Joining writes directly into the usual C output allocation and releases the
batch buffer before publishing the final managed string. If construction exits
early, the normal list-release path releases the buffer when its owner is
reclaimed by a region or collection. `runtime/collect.c` is unchanged. Exception
cleanup follows the existing collector schedule; it does not require a new
exception unwinder or Python destructor.

The adapter checks ABI version 1 before initialization. A guard in the shared
library initializes Goose once even across repeated JIT modules. Goose calls
must use that initialization thread; foreign threads fail explicitly. The
library stays loaded for the process lifetime. Batch/output byte sizes are
limited to the existing signed 32-bit string domain. Unsupported size,
allocation and plugin failures terminate with a runtime diagnostic.

The kernels only write bytes. They avoid the packed `f64` stores that triggered
the pinned Goose compiler's [alignment issue](goose-runtime.md#correctness-and-the-pinned-compilers-alignment-issue).
They do not claim to fix that upstream issue or make arbitrary Goose records
safe. The earlier component benchmarks and collector-hook experiments are
documented in [Goose runtime components](goose-runtime.md); those hooks are not
used by this integration.

## Verification and measurement

After activating the optional library and building the release compiler:

```sh
make test-owned-batches
PYIB_OWNED_BATCH_SANITIZE=1 python3.12 tests/run_owned_batches.py
make bench-owned-batches
```

The sanitizer option needs GCC and its ASan/UBSan libraries. It compiles a
separate sanitized native runtime driver and Goose shared library before
running the same suite. Compiled Python AOT/JIT tests still use the ordinary
release runtime. Leak detection is disabled for existing process-lifetime
runtime tables; batch buffer release is asserted explicitly.

The suite compares actual AOT/JIT results with CPython, covers both runtime
linkages and GC stress, nested/interleaved batches, side effects, exceptions,
Unicode/NULs, byte-length prefix boundaries and abandoned buffers. It also
checks ineligible inputs, disabled optimizations, missing libraries, wrong ABI,
initialization-thread ownership and repeated JIT sessions.

`benchmarks/bench_owned_batches.py` compiles actual Python programs with
`off`, `c` and `goose`, all using the same source-only frontend and release
compiler. It completes builds and CPython full-output checks before seeded,
interleaved fresh-process measurements. Each sample checks every output byte.
The operation timer covers comprehension construction and join; whole-process
wall/RSS also include startup, first Goose initialization, full-result printing
and teardown. Small repeated batches expose per-batch overhead. Peak RSS comes
from the native monitor's polling and final `wait4`, including allocator slack
and touched shared-library pages, excluding untouched virtual reservations.

Raw samples, generated programs, exact commands and source/binary SHA-256s are
saved under ignored `tests/.bench_artifacts/owned-batches*`. The runner rejects
source or binary changes during measurement. Do not run builds or tests at the
same time as benchmarks.

## Local results, 2026-10-27

On AMD EPYC 9V74, Linux 6.18.55/glibc 2.41, Clang 22.1.8, Rust 1.95 and
Python 3.12.14, the runner completed 11 measured fresh processes per variant
after two warmups, 117 samples total. GC stress was off. Goose used the pinned
revision above, generated with `--standalone --stack-reserve 64M` and compiled
into the optional shared library with Clang `-O2 -fPIC -shared`. All AOT variants
used one `cargo build --locked --release` compiler, its default bitcode/LTO
runtime linkage and the same source-only frontend. No builds or tests ran
concurrently with measurement.

Times are medians in milliseconds; RSS is median per-process peak in MiB.
ASCII joins 200,000 `item{i:012d}` strings with `|`. Unicode joins 100,000
`é🙂item{i:012d}` strings. The small case performs 10,000 independent joins of
16 ASCII strings, retaining only the last result and accumulated lengths.

| Program | Storage | Construction + join ms | Process wall ms | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: |
| Large ASCII | Ordinary list | 15.229 | 20.008 | 17.88 |
| Large ASCII | Owned C | 12.424 | 16.786 | 7.38 |
| Large ASCII | Owned Goose | 15.289 | 18.920 | 7.38 |
| Unicode | Ordinary list | 8.196 | 12.122 | 9.88 |
| Unicode | Owned C | 7.418 | 11.089 | 5.25 |
| Unicode | Owned Goose | 7.493 | 10.058 | 5.25 |
| Small repeated | Ordinary list | 7.681 | 9.896 | 2.60 |
| Small repeated | Owned C | 9.553 | 11.142 | 1.64 |
| Small repeated | Owned Goose | 11.990 | 13.319 | 1.81 |

The large ASCII case saves about **59% peak RSS** with either packed backend.
Goose's construction/join time is approximately unchanged from the ordinary
list; the C control is faster on this input. Unicode saves about 47% RSS.
Small repeated joins pay extra packing, allocation and dispatch overhead:
Goose's operation-time median is about 56% higher than the ordinary path.
These results support an opt-in memory feature, not a general speed claim for
Goose or an automatic choice for every join.

Timing ranges overlap on the large cases. ASCII operation min/max was
14.251–25.035 ms for ordinary lists, 11.261–18.743 ms for owned C and
15.088–18.476 ms for Goose. Their respective peak RSS ranges were
17.75–17.92, 7.25–7.38 and 7.38–7.44 MiB. Small-case operation ranges were
7.134–11.912, 8.289–11.992 and 11.379–13.809 ms. Raw samples and hashes are
in the local report described above; results apply to this machine and workload.
