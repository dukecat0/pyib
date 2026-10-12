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
| Constructors | `pyib_array_new`, `pyib_array_from_list` | Shape validation, dtype inference, allocation |
| Unary ufuncs | `pyib_numpy_array_operand`, `pyib_array_unary` | Array-like coercion, dtype policy, view traversal, scalar kernel |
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
2. Choose a policy: `SAME` preserves all three dtypes; `NUMERIC` preserves
   int64/float64 and refuses bool; `REAL` promotes int64 to float64 and refuses
   bool's unavailable float16 result; `PREDICATE` returns bool.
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

Unary calls accept an ndarray, flat numeric list or tuple. An ndarray view
keeps its strides; a sequence creates an array with NumPy's bool/int64/float64
inference. Outputs are fresh arrays with the input's logical shape. Kernels
work on contiguous, strided and transposed 1-D/2-D inputs.

Public names are `negative`, `positive`, `absolute`, `abs`, `sqrt`, `exp`,
`sin`, `cos`, `tan`, `log`, `log10`, `floor`, `ceil`, `square`, `isfinite`,
`isnan` and `isinf`. Predicates produce bool arrays; integer-preserving kernels
retain the full stored int64 value, including wrapping overflow.

This is the NumPy 2.5 behavior for the supported dtypes. `floor` and `ceil`
preserve integer/bool dtypes, while real math on bool generally selects
float16. `square(bool)` selects int8, and bool negation/positive are invalid.
The latter combinations receive named refusals because those result dtypes or
operations are outside the subset. Bool `absolute` and predicates are supported.

Scalar/0-D inputs, nested sequences, `out=`, `where=`, dtype/casting overrides,
ufunc objects as first-class values, and ufunc methods such as `.reduce` remain
unsupported. Floating-point warning/settings machinery is also unsupported:
invalid, division-by-zero or overflow flags from a kernel produce a named
refusal. Ordinary inexact and underflow flags are ignored; the caller's floating
environment is restored. Quiet NaN/Inf inputs to predicates work normally.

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
It runs in the executable and archive/bitcode JIT suite with GC stress.
`tests/fuzz_numpy_arrays.py` exercises every catalog row against NumPy 2.5.2,
including zero-length inputs, views and transposes, and checks named refusals
before a zero-trip loop can hide an invalid operation.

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
