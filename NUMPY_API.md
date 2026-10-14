# Native NumPy implementation

pyib implements NumPy operations over its own array descriptors. The descriptor
owns dtype, shape, strides, buffer ownership and generation checks. Public names
should adapt to these operations rather than each implement an element loop.
Linking NumPy's extension would require CPython's object model; it is not the
interface used by compiled programs here.

## Implement operation families

NumPy's [ufunc interface](https://numpy.org/doc/stable/reference/ufuncs.html)
separates elementwise operations from shape handling, casting and optional
outputs. That separation is useful for native implementation even when the
full NumPy interface is outside the supported subset.

| Family | Native interface | Where common behavior belongs |
| --- | --- | --- |
| Constructors | `pyib_numpy_array`, `pyib_numpy_full` | Scalar/sequence coercion, shape validation, dtype selection |
| Unary ufuncs | `pyib_numpy_unary`, `pyib_array_unary_into` | Coercion, broadcasting, masks, dtype policy, overlap, scalar kernel |
| Binary ufuncs | `pyib_numpy_binary`, `pyib_array_binary_into` | Scalar strength, promotion, broadcasting, masks, overlap and typed arithmetic |
| Reductions | `pyib_numpy_reduce`, `pyib_array_reduce` | Axis plan, retained dimensions, accumulation order/dtype, output and empty inputs |
| Array joins | `pyib_numpy_join`, `pyib_array_join` | Axis plan, shapes, promotion, casting, layout and sequential output writes |
| Matrix products | `pyib_numpy_matmul`, `pyib_array_matmul` | Core contraction, vector axes, batch broadcasting, calculation dtype and buffered output |
| Views | Slice, row, reshape and transpose descriptors | Strides, aliasing and keeping the owning buffer alive |

Unary operations now have one executable catalog:
[runtime/numpy_unary.def](runtime/numpy_unary.def). Each row declares a stable
opcode, public name, output dtype policy, floating kernel and integer kernel.
C expands the rows into its opcode enum, policy table and scalar dispatch.
`build.rs` generates Rust constants and registrations from those same rows.
Every public unary name uses one compiler emitter and the same runtime loop.
An alias adds a name without adding a kernel.

## Add a unary operation

1. Append one `NUMPY_UNARY_OP` row with the next opcode. Keep existing opcode
   numbers unchanged. Kernels receive one scalar named `value`.
2. Choose a policy: `SAME` preserves all five dtypes; `NUMERIC` preserves
   numeric dtypes and refuses bool; `REAL` promotes bool/int8 to float16 and
   int64 to float64, preserving floating inputs; `PREDICATE` returns bool.
   `SQUARE` preserves numeric dtypes and promotes bool to int8.
3. Supply an integer kernel that never rounds through double. Arithmetic that
   wraps must use unsigned operations, including negation of `INT64_MIN`.
4. Run the array fuzzer and add compiled examples or refusal cases when the
   operation has a special domain. The fuzzer reads the catalog's public name
   and invokes real NumPy independently; it does not copy native expressions.

For example, the `SIN` row supplies `sin(value)` and the `REAL` policy. Its
public registration, arity, array result tag, input coercion, strided traversal,
allocation and ownership are supplied by the shared implementation. A future
operation in this family does not need another Rust emitter or C element loop.

## Supported interface

Unary and binary calls accept Python numeric scalars, ndarrays, and rectangular
nested numeric lists or tuples. Kernels handle contiguous, strided and transposed
inputs with zero through 64 dimensions. The five stored dtypes are bool, int8,
int64, float16 and float64. Python numeric sequences infer bool/int64/float64; sequences of NumPy scalar
values retain/promote their stored dtypes and integer bits. Ragged
and object sequences receive a named refusal.

`np.dtype`, `.dtype`, and callable `np.float16`, `np.float64`, `np.int8`,
`np.int64`, `np.bool_` values model native dtype metadata. Aliases include
`half`, `double`, `byte`, `int_`, and `bool`. Scalar constructors accept zero or
one argument, including supported numeric strings and arrays. Classes can be
aliased, stored in containers, and passed into functions. Dtype attributes are
`name`, `kind`, `char`, `num`, `str`, `itemsize`, `alignment`, `byteorder`,
`isnative`, `hasobject` and callable `type`; class attributes include `__name__`
and `__module__`. `array`, `zeros`, `ones`, `.astype`, and typed reductions
accept dtype instances, scalar classes, or supported names/codes such as `f2`.
Native byte-order prefixes are accepted; other byte orders are refused.

Public names are `negative`, `positive`, `absolute`, `abs`, `sqrt`, `exp`,
`sin`, `cos`, `tan`, `log`, `log10`, `floor`, `ceil`, `square`, `isfinite`,
`isnan` and `isinf`. Predicates produce bool. `floor`/`ceil` preserve integer and
bool dtypes. Real math on bool/int8 produces float16; `square(bool)` produces
int8. Bool negation/positive remain invalid operations in NumPy. Integer
arithmetic wraps in its stored width; int64 kernels retain all stored bits.
Half kernels compute in float32, then round into actual two-byte half buffers.
Printing uses NumPy 2.5's dtype-specific notation and shortest half decimals.

### Scalars and zero dimensions

`np.array(1.0)`, `np.zeros(())`, `np.ones(())` and `.reshape(())` create 0-D
ndarrays with shape `()`, ndim 0 and size 1. Their `.T` and `.copy()` preserve
zero dimensions. Empty-tuple indexing (`a[()]`) extracts a NumPy scalar;
`a[()] = value` writes a 0-D ndarray. `.item()`, `float(...)` and `int(...)`
extract Python scalars. These extractions obey pyib's double-payload integer
limits; stored int64 values and NumPy scalar operations retain their bits.
`len` and ordinary integer indexing of 0-D inputs are
errors rather than accessing an absent axis.

A ufunc's 0-D result is a NumPy scalar unless an ndarray is supplied as
`out`. Scalars share typed 0-D descriptors internally, preserving dtype,
shape, numeric operations and scalar `str`/`repr`. Integer indexing returns
a typed scalar for a one-dimensional array and a view for higher ranks. Tuple
integer indices may select a scalar or a partial view; element assignment accepts
Python or NumPy scalars. Row, fancy, and boolean-index assignment remain unsupported. Passing an output keeps its ndarray
identity, including a 0-D output.

### Output buffers and masks

Unary calls support a second positional output; binary calls support a third.
Both accept `out=`, including `None`,
`(array,)` and `(None,)`. `where=` accepts Python numeric scalars, numeric
sequences, or bool ndarrays. An existing non-bool ndarray mask is refused by
NumPy's safe-casting rule. Input, mask and output broadcast across trailing
axes; the output must have the full broadcast shape. Default `same_kind`
casting allows integer results in floating buffers and narrowing within a kind,
but forbids floating results in integer/bool buffers.

Masked-off cells never execute their kernel and supplied outputs retain those
cells' previous values. A temporary result and mask snapshot protect
input/output/mask overlap, including shifted slices and transposes. Newly
allocated masked-off cells have unspecified contents in NumPy; pyib initializes
those cells to zero. Observe only selected cells or supply an initialized out.

```python
x = np.array([0.0, 1.0, 0.0, 2.0])
out = np.ones(4)
result = np.log(x, out=out, where=[False, True, False, True])
# result is out; zero inputs are never passed to log.
small = np.square([True, False])       # int8
half = np.sin([True, False])          # float16
scalar = np.sin(np.array(1.0))        # shape (), float64
```

Ufunc dtype/casting overrides, first-class ufunc objects and ufunc methods such
as `.reduce` remain unsupported.
Floating warning/settings machinery is also outside the subset: invalid,
division-by-zero and overflow from an executed kernel or output conversion
produce a named refusal. Ordinary inexact/underflow flags are ignored and the
caller’s floating environment is restored. Quiet NaN/Inf predicates work.
NumPy 2.5's warning for `where` without explicit `out` is not emitted by pyib.

## Binary ufuncs, axes and views

Public binary names are `add`, `subtract`, `multiply`, `divide`, `true_divide`,
`floor_divide`, `power`, `equal`, `not_equal`, `less`, `less_equal`, `greater`
and `greater_equal`. The shared ufunc traversal supplies `out`, `where`,
broadcasting and overlap protection. Python scalars follow weak promotion:
float16 arrays with Python numbers retain float16; Python integers outside
int8 bounds are refused. Strong int64/float16 operands promote to float64.
Integral comparisons retain all stored int64 bits.

Module functions and ndarray methods share `sum`, `mean`, `min`, `max`, `any`
and `all`; module aliases include `amin` and `amax`. `axis` accepts an integer,
negative integer, tuple, empty tuple, or `None`. `keepdims` retains reduced axes
as size one. Sum and mean support `dtype`. An `out` ndarray must have exactly
the result shape and keeps its identity, including overlapping input views.
Sum widens bool/int8 to int64 by default; integer/bool mean produces float64.
Float accumulation follows NumPy's contiguous inner chunks and pairwise order;
float16 sum rounds between chunks, and default float16 mean accumulates in
float32. Empty sums, any, and all use their identities. Empty min/max are
refused; empty mean's warning machinery remains unsupported.

Shapes and element strides cover 64 axes. `.shape`, `.strides` (in bytes),
`.ndim`, `.size` and `.itemsize` expose their metadata. `.T` reverses every axis
without copying. `.reshape` accepts a shape tuple/list or separate dimensions,
including one inferred `-1`. Compatible contiguous or strided blocks share
storage; incompatible views are gathered into a copy. Positive-step slicing selects the leading axis.
All elementwise broadcasting aligns trailing axes, including singleton and
empty dimensions. Array text retains NumPy's spacing, row wrapping and corner
summaries at higher ranks.

Structured, complex, object, float32 and other stored dtypes, newaxis/ellipsis,
tuple slices, fancy indexing, custom transpose permutations, other linear algebra,
and reductions with `initial`/`where` remain future families.
Their shape or iterator behavior should get a dedicated shared operation rather
than be squeezed into elementwise kernels.

## Array joins

`np.concatenate` (alias `np.concat`) joins along an existing axis;
`np.stack` inserts a new axis. Both accept lists/tuples of array-like inputs or
an ndarray interpreted as a sequence along its leading axis. Stack accepts
scalar inputs. Concatenate accepts `axis=None` to flatten all inputs in logical
C order, including scalars. Ordinary axes may be negative; shapes must match
outside the join axis, and stack inputs must have identical shapes.

Both support a positional/keyword `axis` and `out`, plus keyword-only `dtype`
and `casting`. An output must have exactly the resulting shape and preserves
its identity and strides. `dtype` cannot be combined with `out`. All five
stored dtypes participate in strong promotion. Cast rules `no`, `equiv`,
`safe`, `same_kind` (default), and `unsafe` are checked against every input,
including empty inputs. Unsupported dtypes and casting warnings receive named
refusals. Stored integer bits never pass through double for integer copies.

Fresh results own a separate buffer. Their axis layout follows the input
strides with a C-order preference when inputs disagree; empty results have
zero strides. Joining into `out` follows NumPy's sequential operand writes:
each operand is gathered before its writes, while later operands can observe
earlier writes through aliases. This differs from the ufunc loop's complete
input/mask snapshot.

```python
x = np.arange(6).reshape(2, 3)
a = np.concatenate([x, x], axis=1)        # shape (2, 6)
b = np.stack([x, x], axis=-1)             # shape (2, 3, 2)
c = np.concatenate([x.T, [9]], axis=None) # logical flatten, shape (7,)
```

The common join plan is the place to adapt future `vstack`, `hstack` and
`column_stack` entry points; they should normalize operand shapes and axes
before calling it, rather than duplicate element-copy loops.

## Matrix products

`np.matmul(a, b, out=None, *, dtype=None, casting='same_kind')` and `a @ b`
share a contraction plan. Inputs may be ndarrays or rectangular numeric
lists/tuples. Both inputs need at least one dimension. Vector/vector returns a
typed NumPy scalar; matrix/vector and vector/matrix omit the corresponding
size-one result axis. Matrix batches broadcast along their preceding axes,
including singleton/empty dimensions and ranks up to 64. The contraction
dimensions must agree. Strided and transposed inputs use their logical values.

The calculation dtype follows strong promotion unless explicitly selected.
The five stored dtypes and all five casting rules are supported. Integer
products/sums wrap in their calculation dtype; bool uses AND products and OR
accumulation. Half products accumulate in float32 and round once to float16.
Float64 gathers strided inputs once and dispatches sufficiently large matrix
products to an optional LP64 CBLAS backend. macOS uses Accelerate; Linux probes
OpenBLAS and the system BLAS. Small matrices, unavailable libraries, nonfinite
inputs and potentially overflowing contractions use the tiled native kernel.
Both paths retain float64 precision; accumulation order can differ in
the last few bits between backends. Numerical differential tests use a tolerance
only for non-exact float64 contraction inputs; exactly representable, integer,
bool and half cases are compared exactly. Vector contractions use a native
16-lane reduction, with hardware FMA where available. This avoids a separate
input scan and keeps floating-point status on the calling thread.

`out` retains its identity, accepts a one-entry tuple, and may add broadcast
batch dimensions. Its core dimensions must match, and it cannot reduce batch
dimensions. The calculation dtype is resolved independently of `out`.
The full result is buffered before any output writes, protecting overlapping
inputs across batches. Fresh outputs own their buffer, keep core axes in
C-order and choose batch stride order from the inputs. Empty contractions
produce zeros. Scalar/0-D inputs, `@=`, `where`, alternate core axes/signatures,
explicit memory-order options and floating-point warning handling are refused.

## Verification

Contiguous float64 arithmetic and unmasked ufuncs dispatch outside the element
loop. Binary broadcasting walks contiguous inner rows and advances outer
coordinates without integer division; independent contiguous
`out` buffers can be written directly, while overlapping inputs retain a
temporary snapshot. Contiguous float64 reduction chunks use direct buffer
access with the same pairwise summation order. One-dimensional float64 views
use their strides directly, avoiding temporary gathers for arithmetic and
unmasked ufuncs. Other dtypes, masks and layouts retain the general kernels.
Owned array buffers also contribute to the collector's allocation budget, so
large temporary results are reclaimed at existing safepoints sooner.

The compiler also fuses `(array * python_float) + array` when the intermediate
is used only by the addition and plain loads/constants separate the operations.
Calls, mutations, escaping intermediates, generators and exception-handler
blocks retain eager evaluation. Equal-shape float64 contiguous arrays and 1-D
views compute one output in one pass. Other dtypes/layouts use the ordinary
two-operation kernels, preserving weak scalar promotion and half rounding.
The fused loop retains separate multiplication/addition rounding, rather than
contracting into an FMA. `PYIB_DISABLE_NEW_OPTIMIZATIONS=1` disables this compiler
rewrite for comparisons.

The default `PYIB_NUMPY_BACKEND=auto` discovers BLAS once on the first eligible
matrix product and falls back to native kernels if none is available.
`PYIB_NUMPY_BACKEND=native` disables BLAS. Set `PYIB_BLAS_LIBRARY` to an explicit
shared-library path to use another LP64 implementation; a missing library,
missing `cblas_dgemm`, or an OpenBLAS ILP64 configuration is refused when an
eligible product first loads it. These settings apply when the generated
executable or JIT program runs. No NumPy/CPython dependency is introduced.
BLAS thread counts follow the library's own environment settings.

Measure computation separately from Python imports and process startup with:

```sh
cargo build --release
python3.12 tests/numpy_support/bench.py
# Interleave an older compiler build to measure an optimization:
python3.12 tests/numpy_support/bench.py --baseline /path/to/old/pyib
```

The benchmark uses identical float64 workloads for native pyib and installed
NumPy, checks result checksums, and saves repeated samples under
`tests/.bench_artifacts/numpy_compare/current`. Result allocation and loop
overhead are included; compilation, input setup and imports are excluded.

On macOS arm64 with NumPy 2.5.2, seven interleaved runs measured these medians
on 2026-10-14. The baseline includes the contiguous native kernels; the changes
measured here add BLAS, direct strided loops and the buffer allocation budget.
Times include result allocation and loop overhead, in milliseconds per operation.

| Workload | Native baseline | Current pyib | NumPy | Speedup |
| --- | ---: | ---: | ---: | ---: |
| Float64 256×256 matrix product | 1.6504 | 0.1393 | 0.1114 | 11.84× |
| Float64 million-element add | 0.9509 | 0.4829 | 0.4478 | 1.97× |
| Float64 million-element square root | 0.8622 | 0.3699 | 0.3480 | 2.33× |
| Float64 `a * 2.0 + b`, million elements | 1.8603 | 0.8920 | 0.8218 | 2.09× |
| Float64 strided add, 500,000 elements | 1.0484 | 0.4316 | 0.3440 | 2.43× |
| Float64 million-element dot | 0.9918 | 0.6484 | 0.2756 | 1.53× |

These figures precede compiler expression fusion and the native SIMD dot
reduction. Performance varies by hardware and BLAS implementation.

After expression fusion, division-free broadcast traversal and the SIMD dot
reduction, nine interleaved runs on the same machine measured:

| Workload | Previous pyib | Current pyib | NumPy | Current vs NumPy |
| --- | ---: | ---: | ---: | ---: |
| Float64 `a * 2.0 + b`, million elements | 0.8166 | 0.4920 | 0.7147 | 1.45× faster |
| Same expression over 500,000 strided elements | 0.5547 | 0.3734 | 0.5345 | 1.43× faster |
| Broadcast add, million elements | 0.5367 | 0.2306 | 0.4142 | 1.80× faster |
| Float64 million-element dot | 0.6365 | 0.2769 | 0.2764 | About equal |

Dot is 2.30× faster than the previous pyib implementation. Simple full-size
addition/multiplication remain near NumPy's memory-bandwidth limit; the largest
compiler advantage is removing passes and allocations across operations.
The 256×256 matrix product still takes 0.1387 ms versus NumPy's 0.1102 ms.

`tests/numpy_ufuncs.py` checks public imports/aliases, sequence coercion, dtypes,
predicates, wide integers, views, independent outputs and repeated allocation.
`tests/numpy_options.py` adds scalar/0-D extraction, output identity, masks,
broadcasting, dtype promotion and overlapping views. The new `numpy_dtypes.py`,
`numpy_binary.py`, `numpy_reductions.py`, and
`numpy_ndim.py` cover dtype, elementwise, reduction and dimensional support.
`numpy_join.py` covers joins, casts, layout, sequential aliases and output identity.
`numpy_matmul.py` covers vector/matrix/batch products, casts, empty dimensions,
wide integers and buffered output aliases. These run in the executable
and archive/bitcode JIT suite with GC stress.
`numpy_fusion.py` covers dtype/layout fallbacks, explicit multiply/add rounding,
observable intermediates, mutations and handler blocks. The JIT suite checks
that the runtime call appears only in eligible expressions and that disabling
the compiler rewrite restores eager emission.
`tests/fuzz_numpy_arrays.py` exercises every catalog row against NumPy 2.5.2,
including zero-length inputs, views, transposes and masked outputs. Random
three- through six-dimensional programs check every reduction, exact element
values, binary broadcasting and masked aliasing; fixed cases reach 64 axes and
summarized layouts. Random join and matrix-product programs compare layouts, casts, zero axes and
output buffers; fixed cases observe mutations through overlapping outputs. It checks
all 65,536 half bit patterns as single-element arrays and 0-D values, and checks
named refusals before a zero-trip loop can hide an invalid operation.

Run with a Python interpreter that has NumPy installed:

```sh
RUSTFLAGS='-D warnings' CFLAGS='-Werror' cargo test -- --test-threads=1
cargo build --release
python3.12 tests/fuzz_numpy_arrays.py
python3.12 tests/numpy_support/check_backend.py
python3.12 tests/run_jit.py
```

The standalone C fuzzer accepts `CC` and `CFLAGS` for compiler selection and
sanitizers. Make sanitizer findings fail the process; the harness compares
successful runs' output and checks nonzero exit codes:

```sh
CC=clang \
CFLAGS='-fsanitize=address,undefined -fno-omit-frame-pointer -fno-sanitize-recover=all' \
ASAN_OPTIONS=detect_leaks=0 \
python3.12 tests/fuzz_numpy_arrays.py
```

The standalone driver does not tear down its global descriptor tables on exit,
so this check disables exit-time leak reporting. The versioned-bytecode checks
can compile the same NumPy fixture
with CPython 3.12–3.15 and compare with a NumPy-enabled reference interpreter;
NumPy is not needed by the bytecode extraction subprocess.
