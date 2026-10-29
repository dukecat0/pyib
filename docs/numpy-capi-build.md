# Upstream NumPy C API build assessment

NumPy 2.5.4's unchanged `_dummy` module compiles, links into a standalone pyib
executable and imports successfully. Its name, documentation and repeated-import
identity match CPython, with forced collection in both compiler frontends.
This is an empty build-configuration module, with no array or numerical methods.
The unchanged `lapack_litemodule.c` wrapper and its nine bundled companion
sources now compile and statically link into standalone programs. A native QR
check and its parameter-error callback match the same sources built against
CPython. **Real and complex QR and least-squares calls now work from compiled Python when the wrapper is rebuilt
against pyib's opt-in NumPy source header.** `call_numpy` returns mutated
arguments as new native arrays. This supports a small source API, not the full
upstream ndarray implementation or `_ARRAY_API` capsule. The build using NumPy's
own headers still fails initialization at that missing capsule provider.

The first actual source build exposed missing multi-phase module initialization.
The compatibility layer now accepts `PyModuleDef_Init`, default module creation,
ordered `Py_mod_exec` callbacks and interpreter declarations as metadata. See
[C API compatibility](../DESIGN.md#c-api-compatibility) for its precise limits.

The larger probes use the compiler commands and generated headers from NumPy's
own configured Meson build. Each source must compile against CPython first.
The pyib probe removes CPython's include directories and substitutes our header;
it does not mix their object layouts or use installed NumPy headers to mask gaps.
The core probes build individual translation units. The optional LAPACK link
probe builds its complete bundled extension source set and standalone programs;
it does not build or import the full upstream NumPy package in pyib.

| Unmodified source | CPython control | pyib result |
| --- | --- | --- |
| `numpy/_core/src/dummymodule.c` | Builds and imports | Builds, links and imports; output matches CPython |
| `numpy/linalg/lapack_litemodule.c` | Builds and imports | Statically links with its companions; initialization refuses missing ndarray API |
| Same wrapper using pyib's `numpy/arrayobject.h` | Numerical control uses real NumPy | Real/complex QR and least-squares, workspace queries and errors work through `call_numpy` |
| `numpy/linalg/lapack_lite/*.c` (nine companions) | Builds with wrapper | Compiles and links; native QR and error callback checks pass |
| `numpy/_core/src/multiarray/alloc.c` | Compiles | Compiles; selected allocation and context-aware handler paths link and match CPython. Ndarray-dependent helpers still need upstream `PyArray_Type` |
| `numpy/_core/src/multiarray/multiarraymodule.c` | Compiles | Blocked by missing object layouts, protocols and interpreter APIs |

The source compatibility layer now supplies abstract sequence/mapping operations,
owned custom protocol tables, iteration, list slices, instance/subclass checks,
exception normalization and explicit chaining, file-descriptor conversion,
FASTCALL/vectorcall calls, rich comparisons, and hashable tuple/custom dictionary
keys. These have direct CPython controls and native ownership/sanitizer checks.
The expanded type layout is source ABI **version 3**: rebuild earlier objects.
This removes specific prerequisites for core but does not provide a full ndarray
runtime, arbitrary-precision integers, CPython compact Unicode layouts, GC/weakrefs,
multiple inheritance, interpreter configuration/frames, or package imports.

The NumPy 2.5.4 audit in this configured Linux build currently records **59 of
133 target/dependency translation units compiling, with 74 blocked**. The main
multiarray module reports 101 compiler diagnostics after adding nanosecond
conversions and real clock helpers. Diagnostic counts include repeated/cascading
errors and are not a count of missing APIs. The 59 compiled sources do not
establish an independently working core module. Its linked CPython control
builds successfully; pyib core linking, initialization and runtime checks remain
unassessed because source compilation is still blocked.

Native primitive locks, owned 1/2/4-byte Unicode storage and tagged base-2^30
integer digits now support additional core source helpers. Direct CPython
comparisons cover raw digit access, bounded construction, native character data,
wide/UTF-8 conversions, surrogate handling, ownership and non-owner locking.
The character layout is pyib's own source layout; compact CPython allocations,
general codecs, arbitrary-precision arithmetic and interpreter services remain
unavailable. Growable Unicode writers, supported printf-style/object conversions
and repr/str callbacks now cover another shared source surface. Comparisons
exercise buffer growth/promotion, readonly-input ownership, failed growth,
recursive containers, Unicode/bytes escaping, numeric boundaries, inherited
callbacks and malformed callback results. PyErr_Format formats object values
through those APIs and propagates formatting errors. Byte construction from
buffers/iterators, C-order strided copies, joining, destructive resize,
concatenation and byte-specific C formatting now supply the primitives used by
NumPy's compatibility bytes writer. CPython comparisons cover exported-buffer
cleanup, list mutation callbacks, shared references, invalid inputs and raw
non-UTF-8 data. This does not provide CPython's bytes object layout or bytearray
objects. Dictionary setdefault, pop, mapping updates, merging and iterable-pair
updates now provide another shared container surface. Exact-dictionary merges
reuse cached hashes, empty-target copies skip comparison callbacks, and mapping
key iterators are materialized before applying updates. Comparisons cover
borrowed/owned result references, duplicate/overwrite policy, partial failures,
callback errors and reentrant destruction. Active merge-source key mutation is
explicitly refused.

The shared time wrappers now use signed nanosecond timestamps and real POSIX
system, monotonic and performance clocks. Checked object conversions, all four
rounding modes, saturating arithmetic and monotonic deadlines have direct
CPython comparisons; native checks include detached reads and retained error
state. This subset does not add calendar/timeval/timespec conversions or timed
primitive locks. The remaining core gaps still include interpreter
configuration, frames, weakrefs/GC and type layouts.

### Executing upstream packed-string storage

`--require-string-link` builds unchanged
`numpy/_core/src/multiarray/stringdtype/static_string.c` and executes its raw
packed-string storage through a separate adapter. It compares empty, short,
arena and heap strings; 15/16- and 255/256-byte boundaries; growth/shrink; UTF-8
and embedded NULs; copies between allocators; missing-value packing; oversized
allocation refusal; and complete allocator cleanup. Both compiler frontends run
the same operations twice under stress GC against a CPython control.

The adapter allocates aligned raw packed slots and calls the real storage
functions. It creates no ndarray or StringDType objects and supplies no array
API capsule. Unused dtype-dependent helpers are removed with section garbage
collection, so this is selected upstream storage support, not full StringDType
array support. The separate primitive-lock fixture checks contention, release
from another thread and detached access; raw storage uses its own allocators
without sharing them between threads.

### Auditing the entire configured core target

```sh
python tests/probe_numpy_capi.py \
  --numpy-source /tmp/numpy-2.5.4 \
  --numpy-build /tmp/pyib-numpy-meson-build \
  --report-dir /tmp/pyib-numpy-capi-report --audit-core
```

This first builds the real CPython `_multiarray_umath` target. It then obtains
all configured compiler commands reachable from that target in Ninja's graph,
including linked static-library kernels and generated Meson sources. Every
source is compiled with pyib headers and recorded with a digest, command and
complete diagnostic log. CPython include directories are removed, and the
original NumPy sources are unchanged. Up to four compiler processes run at once.
The `core_support` report records source counts and separately records module
linking, initialization and runtime validation; compilation success never marks
core support complete. `--require-core-objects` enables the audit and exits with
an error if any translation unit is blocked. It is a compilation gate, not a
claim that NumPy core imports or runs. Full support requires the complete core
to link without unresolved runtime APIs, initialize its real types and capsule
tables, and pass numerical/dtype/ownership checks through compiled Python.

The first LAPACK build identified `Py_hash_t`, `PyHeapTypeObject`, `Py_intptr_t`,
`PyExc_ModuleNotFoundError`, `PyCapsule_CheckExact`, `PyThreadState`,
`PyEval_SaveThread`, `PyEval_RestoreThread`, `PyErr_NewException` and
`Py_USING_UNICODE`. Those gaps are now implemented, with native and CPython
comparisons covering exception inheritance, class/instance ownership and saved
thread state. `PyHeapTypeObject` exposes the supported `ht_type` header only;
CPython's other heap fields and inline protocol tables are not provided.
Thread-state attachment does not supply a GIL or authorize concurrent access
to extension objects or the tagged runtime.

The wrapper object's native external symbols are:

```text
dgelsd_ dgeqrf_ dorgqr_ xerbla_ zgelsd_ zgeqrf_ zungqr_
```

NumPy's bundled companion sources now supply all seven. The probe builds an
archive from the ten unchanged source files, including `python_xerbla.c`, and
links both a native driver and pyib-compiled programs without libpython. Native
`dgeqrf`/`dorgqr` operate on a 3-by-2 raw C buffer; reconstruction and
orthogonality must hold within `1e-12`. An invalid `dgeqrf` argument invokes the
real NumPy error callback from a detached region and preserves its `ValueError`
after the caller reattaches. Both checks match the CPython extension control.
This is one native numerical smoke test, not broad validation of LAPACK.

`PyGILState_Ensure`/`Release` now implement nested callback attachment scopes,
and `PyGILState_Check` reports attachment. They do not implement a GIL or permit
concurrent access. `PyOS_snprintf`/`vsnprintf` provide the C formatting used by
the callback. Regression checks cover nested scopes, restoration of a detached
caller, pending errors, truncated/one-byte buffers and invalid scope operations.

Both compiler frontends statically link the same archive through
`PYIB_CAPI_MODULES`. Running the compiled Python entry point with forced
collection prints the missing `numpy.core._multiarray_umath` diagnostic and
returns `ImportError: numpy._core.multiarray failed to import`. This is NumPy's
own initialization path: its header prints the underlying `ModuleNotFoundError`
and replaces it with `ImportError`. The native driver also checks that the
upstream process-global initialization guard refuses a retry after failure.
The probe does not install a fake `_ARRAY_API` capsule or bypass initialization.

## NumPy source API and copied outputs

A separate wrapper build selects the `numpy_include_dir` reported by
`pyib --capi-config` before NumPy's own include directories. The original
`lapack_litemodule.c` remains unchanged. This header supplies direct source API
functions backed by pyib-owned arrays, including real data, dtype, size and
buffer semantics; API initialization checks pyib's own source version. It
does not construct or advertise an upstream capsule table. Unsupported API
names remain absent, so this is not a general replacement for NumPy headers.
The original-header build and its expected initialization refusal remain in
the same probe as a separate compatibility assessment.

`pyib_capi.call_numpy` returns `(result, positional_outputs, keyword_outputs)`.
The last element is None when no keyword dictionary was supplied. Array
arguments become owned, writable, C-contiguous copies. After the call, results
and mutated arguments are copied to new native values; original inputs and
argument aliases are not shared. For example, with the rebuilt source archive
registered as `lapack_lite`:

```python
import numpy as np
from pyib_capi import call_numpy

a = np.array([1., 2., 3., 4., 5., 7.])
status, outputs, keywords = call_numpy(
    'lapack_lite', 'dgeqrf', (3, 2, a, 3, np.zeros(2), np.zeros(128), 128, 0))
packed, tau, work = outputs[2], outputs[4], outputs[5]
status, outputs, keywords = call_numpy(
    'lapack_lite', 'dorgqr', (3, 2, 2, packed, 3, tau, work, 128, 0))
q_flat = outputs[3]
```

The flat buffer uses LAPACK's column-major indexing, while satisfying the
upstream wrapper's C-contiguity check. Tests reconstruct the original matrices
and check orthogonality for 3-by-2, 2-by-2, 4-by-1 and empty inputs. Workspace
queries and invalid dtype/native-parameter errors also match CPython in both
frontends under forced collection. `fuzz_numpy_capi.py` separately checks all
five native dtypes, scalar/empty shapes, transposes, slices, positional and
keyword mutation outputs, and scalar arithmetic. Dynamically returned array
scalars are normalized for scalar operations; large int64 scalars are refused
before rounding. Full dynamically typed arrays should use explicit NumPy
operations such as `np.add` rather than the generic scalar fallback.

The source array API supports native float64/int64/float16/bool/int8 buffer
storage plus signed int32 and complex128 C buffers. It refuses read-only,
non-native-endian, structured and other complex buffer formats. LAPACK real QR
and real-valued least-squares accept float64 data; complex QR and least-squares use the explicit
pair encoding below. Ordinary `pyib_capi.call` retains its memoryview
input behavior and returns only the method result.

### Checked integer work buffers for least-squares

`call_numpy` accepts an optional fifth argument, `array_dtypes`, mapping
nonnegative positional indices or keyword names to a buffer encoding. Pass None for
the fourth argument when the extension takes no keyword arguments. Only signed
integer arrays are accepted for the `"int32"` override, and every element must fit
`[-2147483648, 2147483647]`; overflow, float input and invalid bindings fail
before the extension is called. This is an explicit C buffer conversion, not
native `np.int32` dtype support. Returned int32 buffers widen to native int64
arrays without losing values or shape. Applying an override again recreates
an int32 work buffer for a subsequent call.

NumPy's unchanged `dgelsd` wrapper uses the buffer at positional index 12 as its
integer workspace. For a small 3-by-2 system, with the source API archive
registered as `lapack_lite`:

```python
a = np.array([1., 1., 1., 0., 1., 2.])
b = np.array([2., 5., 8.])
arguments = (3, 2, 1, a, 3, b, 3, np.zeros(2), -1.0, 0,
             np.zeros(4096), 4096, np.zeros(256, dtype='int64'), 0)
status, outputs, keywords = call_numpy(
    'lapack_lite', 'dgelsd', arguments, None, {12: 'int32'})
solution = outputs[5][:2]  # Approximately [2., 3.]
integer_workspace = outputs[12]  # Copied back as a native int64 array.
```

Use LAPACK workspace requirements for other dimensions. The current probe
uses the bundled LP64 implementation, checks coefficients and normal-equation
residuals within `1e-10`, and compares ranks and integer work outputs against
CPython. Cases include multiple right-hand sides, nonzero residuals,
rank-deficient and underdetermined systems. Workspace queries and invalid
parameter/dtype errors are compared as well. Generic source API tests cover
int32 boundaries, checked narrowing, positional/keyword overrides, widening,
and lengths/slices of returned arrays; native sanitizer checks exercise owned
buffer lifetimes, strided conversion and failure cleanup.

### Complex QR with real/imaginary pairs

The `"complex128_pairs"` override accepts a float64 array with shape `(..., 2)`.
Each final-axis pair stores a complex value's real and imaginary parts. The C
copy drops that axis and exposes `NPY_CDOUBLE` storage with the `Zd` buffer
format and 16-byte items. Strided carriers are gathered first. Complex outputs
are copied back to float64 arrays with an added final pair axis; complex scalar
outputs have shape `(2,)`. This is an explicit buffer encoding; pyib's native
NumPy backend still has no complex array dtype.

NumPy's unchanged `zgeqrf` and `zungqr` wrappers can use these buffers:

```python
# Three rows, two columns, flattened in LAPACK column-major order.
a = np.array([[1., 1.], [2., 2.], [3., 3.],
              [2., -1.], [5., 0.], [7., 1.]])
status, outputs, keywords = call_numpy(
    'lapack_lite', 'zgeqrf',
    (3, 2, a, 3, np.zeros((2, 2)), np.zeros((128, 2)), 128, 0),
    None, {2: 'complex128_pairs', 4: 'complex128_pairs', 5: 'complex128_pairs'})
packed, tau, work = outputs[2], outputs[4], outputs[5]
status, outputs, keywords = call_numpy(
    'lapack_lite', 'zungqr', (3, 2, 2, packed, 3, tau, work, 128, 0),
    None, {3: 'complex128_pairs', 5: 'complex128_pairs', 6: 'complex128_pairs'})
q_pairs = outputs[3]  # Shape (6, 2); original a is unchanged.
```

The probe checks reconstruction and conjugate orthogonality within `1e-10`
for rectangular, square, single-column and empty matrices with nonzero imaginary
parts. Both frontends match CPython's NumPy under forced collection, including
workspace queries and invalid native arguments/dtypes. Generic buffer checks
cover scalar/empty shapes, strided and named arguments, copy ownership, exact
floating-point bit preservation and malformed pair shapes. Other complex
formats, such as complex64, remain unsupported.

### Complex least-squares with mixed workspaces

The unchanged `zgelsd` wrapper uses the same complex128 pair encoding for
`a`, `b` and `work` (argument indices 3, 5 and 10), ordinary float64 arrays for
singular values and the real workspace, and the `"int32"` override for the
integer workspace at index 13. A workspace query returns all three sizes.
They can be read from copied outputs and used to allocate the solve buffers:

```python
# A has rows [1+i, 0], [1+i, 1-i], [1+i, 2-2i].
# The exact solution is [2+i, 3-i]. Buffers use column-major order.
a = np.array([[1., 1.], [1., 1.], [1., 1.],
              [0., 0.], [1., -1.], [2., -2.]])
b = np.array([[1., 3.], [3., -1.], [5., -5.]])
formats = {3: 'complex128_pairs', 5: 'complex128_pairs',
           10: 'complex128_pairs', 13: 'int32'}
status, query, keywords = call_numpy(
    'lapack_lite', 'zgelsd',
    (3, 2, 1, a, 3, b, 3, np.zeros(2), -1.0, 0,
     np.zeros((1, 2)), -1, np.zeros(1), np.zeros(1, dtype='int64'), 0),
    None, formats)
lwork = int(query[10][0][0])
lrwork = int(query[12][0])
liwork = int(query[13][0])
status, outputs, keywords = call_numpy(
    'lapack_lite', 'zgelsd',
    (3, 2, 1, a, 3, b, 3, np.zeros(2), -1.0, 0,
     np.zeros((lwork, 2)), lwork, np.zeros(lrwork),
     np.zeros(liwork, dtype='int64'), 0), None, formats)
solution_pairs = outputs[5][:2]  # Approximately [[2., 1.], [3., -1.]].
rank = status['rank']
singular_values = outputs[7]
```

The bundled LP64 implementation is compared with CPython in both frontends
under forced collection. Tests cover multiple right-hand sides, nonzero
residuals, rank-deficient and underdetermined minimum-norm solutions, zero rank
and empty systems. Coefficients and conjugate normal-equation residuals must
agree within `1e-10`; singular values must be nonnegative and ordered. The
rank-deficient case uses an explicit `rcond=1e-12` cutoff. Workspace queries,
query-sized allocation, copied outputs and invalid workspace/dtype/parameter
errors are also checked. As with the upstream wrapper, callers must provide
buffers large enough for their chosen dimensions and leading dimensions.

### Source array metadata

The source header also provides `PyArray_NDIM`, `PyArray_DIMS`/`PyArray_SHAPE`,
`PyArray_DIM`, `PyArray_STRIDES`, `PyArray_STRIDE`, `PyArray_ITEMSIZE` and
`PyArray_NBYTES`. These describe the owned C-contiguous copy, including any
dtype conversion; complex buffers have 16-byte items and omit the carrier's
pair axis. Shapes and strides for transposed/sliced inputs describe the gathered
copy. Empty copies have zero bytes and zero strides, and scalars have rank zero.
Metadata pointers are borrowed for the lifetime of the array; callers must not
modify the shape or strides. The source API does not expose upstream ndarray
object layouts or support resizing through these pointers.

The core source still requires embedded `PyUnicodeObject` layouts, complete
heap-type protocol storage, `Py_UCS4`, general numeric and sequence protocols,
additional type slots, garbage collection and interpreter facilities. Its many
compiler diagnostics include cascading errors and are not a count of distinct
missing APIs. Common call helpers used by NumPy's compatibility headers are
implemented, including `PyObject_CallFunction`/`PyObject_CallMethod`, object-vararg
and no/one-argument forms, and `Py_VaBuildValue`. They are compared with CPython
for calls to C functions and instances, tuple argument handling, callback errors
and temporary-reference ownership. File objects and the other runtime services
used by those headers remain separate gaps.

NumPy's integer compatibility helpers now have overflow-reporting long and
long-long conversions and index-to-ssize conversion. Bounded C integers support
unsigned 64-bit values; custom C types can supply an inherited/static/heap
`nb_index` callback. CPython comparisons cover integer boundaries, directional
overflow flags, ssize clipping and supplied error classes, index argument/float
conversion, wrong callback results and deprecation-as-error behavior. Other
numeric slots are declared as table storage but refused if non-NULL; this does
not establish NumPy scalar arithmetic or arbitrary-precision integer support.

The capsule context adapters in `npy_3kcompat.h` now have working
`PyCapsule_GetContext`/`PyCapsule_SetContext` implementations. The source API
also supplies name/pointer/destructor getters and setters and capsule imports
through registered modules. Shared tests cover borrowed metadata, mutation
failures, destructor replacement/disablement and direct/nested imports. These
APIs handle user capsule data; they do not provide NumPy's `_ARRAY_API` table.

The allocation source now gets past its `pymem.h` include. The
shipped header has working default RAW, MEM and OBJ allocation families, checked
size/product limits, typed allocation macros and legacy aliases. The same
edge-case tests run against CPython and pyib, covering zero sizes, zeroed memory,
growth/shrink, failed realloc ownership, overflow, detached RAW calls and
exception preservation. MEM/OBJ calls require thread attachment. This removes
an initial source-build blocker; it does not establish allocation-module
support. `PyExc_RuntimeWarning`, `PyErr_WarnEx` and `PyErr_WriteUnraisable` now
cover the source's warning/cleanup path. Warning emission, default suppression,
global default/always/ignore/error policies and warning-to-error cleanup are
compared with CPython in both frontends. The same source API also supports
explicit warning locations and standard warning categories. It does not
provide Python warning hooks/filters, interpreter frames or
`sys.unraisablehook`; see [the exact warning subset](../DESIGN.md#c-api-compatibility).
The C context APIs now support defaults, owned lookups, sets and token resets,
context copying and Enter/Exit on each OS thread. Copied contexts isolate
allocator policies, and thread exit releases implicit bindings. Disabled
tracing calls return -2 without changing the error indicator; a trace collector
and tracing start API remain unavailable. The Linux header now selects the
libc features needed for `madvise`. With these changes, the complete unchanged
allocation translation unit compiles against NumPy's original generated headers.

### Running selected upstream allocator paths

Add `--require-alloc-link` to the source probe to build and execute the selected
paths through `pyib_capi.call` in both frontends. It checks raw allocation,
zeroed buffers, growth, overflow and failed realloc ownership; default and
custom data-memory handlers; and copied/empty contexts with independent
allocator policies. Allocator callbacks receive their context pointer, and
capsule metadata/destructor checks verify that policy copies keep the handler
alive until its final release. Callback counts and results match a CPython control built
from the same unchanged `alloc.c` and the same adapter. The adapter runs twice
to check cleanup and reinitialization. Assertions remain enabled in both builds.

This probe uses the original NumPy headers, defines the helper's global state
with huge-page hints disabled, and links with section garbage collection.
Unused ndarray-dependent functions are removed. It does not define a fake
`PyArray_Type` or array API capsule: the complete allocation object still has
that unresolved ndarray dependency, recorded in `report.json`. Context and
disabled-tracing behavior are separately compared with CPython, including
token reuse/errors, out-of-order resets, owned references and serial thread
isolation. Native ownership checks run under ASan/UBSan.

```sh
python tests/probe_numpy_capi.py \
  --numpy-source /tmp/numpy-2.5.4 \
  --numpy-build /tmp/pyib-numpy-meson-build \
  --report-dir /tmp/pyib-numpy-capi-report \
  --require-lapack-bridge --require-alloc-link --require-string-link
```

Full upstream compatibility still requires an initialized ndarray provider exposing
`_ARRAY_API` and the object layouts consumed by the wrapper. Running numerical
methods built with upstream NumPy headers remains a separate milestone. Custom numeric/sequence
protocols, supported heap-type layouts and interpreter facilities are needed
to compile the much larger upstream core.

## Reproduce

Use Python 3.12+, CPython development headers, Rust/LLVM for pyib, a C/C++
toolchain (including `nm`), Cython 3.1+, Ninja and installed NumPy 2.5.4 for the
CPython numerical control. The probe never downloads or rewrites sources.
The source archive used here was downloaded from PyPI and verified against:

```text
numpy-2.5.4.tar.gz
sha256: 9a94cf751c9ad8ebaa835bcd3d40dacf8534ad086b88c38029b65123c7999d2a
```

```sh
curl -fL https://files.pythonhosted.org/packages/95/b0/c7453d0b6e2073c3264468b106ee1563750cecc910965e67357e3698c83e/numpy-2.5.4.tar.gz -o /tmp/numpy-2.5.4.tar.gz
python - <<'PY'
import hashlib
from pathlib import Path
assert hashlib.sha256(Path('/tmp/numpy-2.5.4.tar.gz').read_bytes()).hexdigest() == '9a94cf751c9ad8ebaa835bcd3d40dacf8534ad086b88c38029b65123c7999d2a'
PY
tar -xzf /tmp/numpy-2.5.4.tar.gz -C /tmp
python -m pip install 'Cython>=3.1.0' ninja 'numpy==2.5.4'
# NumPy's bundled Meson fork supplies its CPU feature module.
python /tmp/numpy-2.5.4/vendored-meson/meson/meson.py setup \
  /tmp/pyib-numpy-meson-build /tmp/numpy-2.5.4 --wrap-mode=nofallback \
  -Dblas= -Dlapack= -Dcpu-dispatch=none \
  -Ddisable-highway=true -Ddisable-intel-sort=true
cargo build --release
python tests/probe_numpy_capi.py \
  --numpy-source /tmp/numpy-2.5.4 \
  --numpy-build /tmp/pyib-numpy-meson-build \
  --report-dir /tmp/pyib-numpy-capi-report --require-lapack-bridge
```

`report.json` contains source SHA-256 hashes, compiler commands, control results,
pyib diagnostics, identifiers mentioned in errors, undefined object symbols and
unresolved C API symbols after comparison with runtime exports. Separate logs retain the
complete compiler output. `--require-lapack-object` checks wrapper compilation
and C API symbol availability only. `--require-lapack-link` additionally requires
the bundled source build, native kernel/control checks and both frontend
initialization diagnostics. `--require-lapack-bridge` additionally builds the source-header wrapper and
requires the compiled numerical calls, copied outputs and error comparisons.
A blocked core probe is an assessment result; a
failed CPython control or a mismatch in `_dummy` output fails the harness.
The `_dummy` comparison uses a separate test adapter because that module exports
no callable methods. NumPy's original module source is not patched.

The self-contained regression suite needs no NumPy source checkout:

```sh
python tests/fuzz_capi.py
CC=cc PYIB_SANITIZE=1 python tests/fuzz_capi_protocol.py
python tests/fuzz_numpy_capi.py
```
