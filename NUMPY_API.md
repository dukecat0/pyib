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
| Binary operations | `pyib_array_binop` | Existing promotion, broadcasting and typed arithmetic |
| Reductions | `pyib_array_sum`, `pyib_array_mean`, `pyib_array_extreme` | Accumulation dtype, pairwise order and empty inputs |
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

Unary calls accept Python numeric scalars, ndarrays, and flat numeric lists or
tuples. Kernels handle contiguous, strided and transposed 0-D/1-D/2-D inputs.
The five stored dtypes are bool, int8, int64, float16 and float64. Lists infer
bool/int64/float64 as NumPy does; `array`, `zeros`, `ones` and `.astype` accept
supported dtype **strings**, such as `dtype="float16"`.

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
extract Python scalars. `len` and ordinary integer indexing of 0-D inputs are
errors rather than accessing an absent axis.

A unary ufunc's 0-D result is a NumPy scalar unless an ndarray is supplied as
`out`. Scalars share typed 0-D descriptors internally, preserving dtype,
shape, numeric operations and scalar `str`/`repr`; scalar class objects and
NumPy dtype objects are not modeled. Passing an output keeps its ndarray
identity, including a 0-D output.

### Output buffers and masks

Unary calls support a second positional output or `out=`, including `None`,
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

Nested sequences, dimensions above two, ufunc dtype/casting overrides,
first-class ufunc objects and ufunc methods such as `.reduce` remain unsupported.
Floating warning/settings machinery is also outside the subset: invalid,
division-by-zero and overflow from an executed kernel or output conversion
produce a named refusal. Ordinary inexact/underflow flags are ignored and the
caller’s floating environment is restored. Quiet NaN/Inf predicates work.
NumPy 2.5's warning for `where` without explicit `out` is not emitted by pyib.

## Next families

The next reusable addition would be an axis reduction interface: an axis plan
should determine output shape and stride traversal once, then invoke an
accumulation kernel. The same implementation could serve module functions and
ndarray methods for `sum`, `mean`, `min`, `max`, `any` and `all`. It needs tests
for negative axes, empty dimensions, accumulation dtype and `keepdims` before
public aliases are added.

Binary ufunc names can reuse the existing binary operation interface, but
scalar coercion and NumPy's promotion rules must be verified before exposing
them. Matrix multiplication and concatenation need their own shape operations;
they should not be squeezed into elementwise kernels.

## Verification

`tests/numpy_ufuncs.py` checks public imports/aliases, sequence coercion, dtypes,
predicates, wide integers, views, independent outputs and repeated allocation.
`tests/numpy_options.py` adds scalar/0-D extraction, output identity, masks,
broadcasting, dtype promotion and overlapping views. Both run in the executable
and archive/bitcode JIT suite with GC stress.
`tests/fuzz_numpy_arrays.py` exercises every catalog row against NumPy 2.5.2,
including zero-length inputs, views, transposes and masked outputs. It checks
all 65,536 half bit patterns as single-element arrays and 0-D values, and checks
named refusals before a zero-trip loop can hide an invalid operation.

Run with a Python interpreter that has NumPy installed:

```sh
RUSTFLAGS='-D warnings' CFLAGS='-Werror' cargo test -- --test-threads=1
cargo build --release
python3.12 tests/fuzz_numpy_arrays.py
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
