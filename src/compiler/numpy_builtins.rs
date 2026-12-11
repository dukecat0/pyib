//! `numpy` codegen.
//!
//! Every emitter here is one call into runtime/arrays.c, for the reason
//! `sets.rs` gives: the behaviour that has to match numpy exactly -- dtype
//! promotion, broadcasting, the pairwise sum, the printed layout -- is checked
//! against numpy in C, by `tests/fuzz_numpy_arrays.py`, and a second
//! implementation built out of builder calls would be a second thing to keep in
//! step. So nothing here loops over elements. It marshals arguments and calls.
//!
//! WHAT THE DTYPE ARGUMENT IS DOING. numpy's dtype is visible in the output --
//! `np.arange(5)` prints `[0 1 2 3 4]` and `np.arange(5.0)` prints
//! `[0. 1. 2. 3. 4.]` -- and it is decided by the *static* types of the
//! arguments, not by their values. `np.arange(5)` is int64 because `5` is an
//! `int`, which is a question the lattice answers and the runtime cannot: by
//! the time a value reaches C it is a `double` either way. So the dtype is
//! chosen here, from the argument tags, and passed down.

use super::*;
use crate::ir::tags::Tag;

/// The dtype codes, matching `PYIB_DTYPE_*` in runtime/arrays.h.
const DTYPE_F64: u64 = 0;
const DTYPE_I64: u64 = 1;
const DTYPE_BOOL: u64 = 2;
const DTYPE_F16: u64 = 3;
const DTYPE_I8: u64 = 4;
const DTYPE_F32: u64 = 5;

/// What an out-of-range array index raises.
///
/// numpy's own message names the index and the axis size -- *index 5 is out of
/// bounds for axis 0 with size 3* -- and every message pyib raises is an
/// interned constant, so the numbers cannot be in it. Interned by
/// `exception_message_texts`.
pub(crate) const ARRAY_INDEX_MESSAGE: &str = "index is out of bounds for axis 0";

/// What `if a:` raises on an array that is not one element, word for word as
/// numpy raises it. Both are constants -- no index, no size -- which is why
/// these two *can* be numpy's exact text where the index message cannot.
pub(crate) const ARRAY_AMBIGUOUS_MESSAGE: &str =
    "The truth value of an array with more than one element is ambiguous. \
Use a.any() or a.all()";
pub(crate) const ARRAY_EMPTY_TRUTH_MESSAGE: &str =
    "The truth value of an empty array is ambiguous. \
Use `array.size > 0` to check that an array is not empty.";

/// Call a runtime function that hands back an array id.
fn call_array<'ctx>(
    state: &CompilerState<'ctx>,
    name: &str,
    args: &[BasicMetadataValueEnum<'ctx>],
    label: &str,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get(name), args, label)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value())
}

fn array_value<'ctx>(state: &mut CompilerState<'ctx>, id: FloatValue<'ctx>) -> RuntimeValue<'ctx> {
    let tag = tag_const(state, TAG_ARRAY);
    RuntimeValue::new(id, tag)
}

/// Whether every argument is statically an integer, which is what makes
/// `np.arange(0, 5)` an int64 array and `np.arange(0.0, 5.0)` a float64 one.
///
/// A tag that is merely `Number` -- numeric, kind unknown -- is not enough:
/// declaring int64 for a value that turns out to be a float would print
/// `[0 1 2]` where numpy prints `[0. 1. 2.]`. So anything short of a proven
/// `int` gives float64, which is the answer numpy gives for a float argument
/// and the safe direction when the tag is unknown.
fn all_integers(args: &[StackValueInfo<'_>]) -> bool {
    !args.is_empty() && args.iter().all(|arg| arg.known_tag == Some(TAG_INT))
}

fn dtype_const<'ctx>(state: &CompilerState<'ctx>, dtype: u64) -> BasicMetadataValueEnum<'ctx> {
    state.i32_type.const_int(dtype, false).into()
}

/// Optional positional/keyword arguments share one binder. Arity and allowed
/// names are checked by the registry; duplicate values are rejected here.
fn numpy_optional<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
    name: &str,
    position: Option<usize>,
    default: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let positional = args.len() - names.len();
    let by_position = position
        .filter(|index| *index < positional)
        .map(|index| args[index].runtime);
    let by_name = names
        .iter()
        .position(|key| key == name)
        .map(|index| args[positional + index].runtime);
    if by_position.is_some() && by_name.is_some() {
        return Err(format!("numpy: multiple values for '{name}'"));
    }
    let _ = state;
    Ok(by_position.or(by_name).unwrap_or(default))
}

fn numpy_none<'ctx>(state: &mut CompilerState<'ctx>) -> RuntimeValue<'ctx> {
    RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_NONE))
}

fn emit_np_fill<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
    fill: f64,
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let dtype = numpy_optional(state, args, names, "dtype", Some(1), none)?;
    let shape = args[0].runtime;
    let id = call_array(
        state,
        "pyib_numpy_full",
        &[
            shape.payload().into(),
            shape.tag().into(),
            state.f64_type.const_float(fill).into(),
            dtype.payload().into(),
            dtype.tag().into(),
        ],
        "numpy_fill",
    )?;
    Ok(array_value(state, id))
}

pub(crate) fn emit_np_zeros<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_np_fill(state, args, names, 0.0)
}

pub(crate) fn emit_np_ones<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_np_fill(state, args, names, 1.0)
}

/// Shared by the file loaders: a str or `pathlib.Path` argument (both carry a
/// string id) or a catchable TypeError; then the runtime call, whose status
/// raises OSError (1, cannot read) or ValueError (2, malformed file).
fn emit_file_loader<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    path: RuntimeValue<'ctx>,
    runtime: &str,
    messages: [&str; 3],
) -> Result<FloatValue<'ctx>, String> {
    let tag = path.tag();
    let is = |value: u64, label: &str| {
        state.builder.build_int_compare(inkwell::IntPredicate::EQ, tag,
            state.i32_type.const_int(value, false), label).map_err(builder_error)
    };
    let string = is(TAG_STRING, "loader_path_str")?;
    let pathlike = is(TAG_PATH, "loader_path_path")?;
    let accepted = state.builder.build_or(string, pathlike, "loader_path_ok").map_err(builder_error)?;
    let refused = state.builder.build_int_z_extend(
        state.builder.build_not(accepted, "loader_path_bad").map_err(builder_error)?,
        state.i32_type, "loader_path_status").map_err(builder_error)?;
    let type_error = state.exc_classes.builtin_code("TypeError").ok_or("missing TypeError")?;
    emit_runtime_status_check(state, unit, instruction, refused, 1, type_error, messages[0])?;
    let status_slot = entry_alloca(state, state.i32_type, "loader_status")?;
    let payload = call_array(state, runtime, &[path.payload().into(), status_slot.into()], "loaded")?;
    let status = state.builder.build_load(state.i32_type, status_slot, "loader_status_value")
        .map_err(builder_error)?.into_int_value();
    let os_error = state.exc_classes.builtin_code("OSError").ok_or("missing OSError")?;
    emit_runtime_status_check(state, unit, instruction, status, 1, os_error, messages[1])?;
    let value_error = state.exc_classes.builtin_code("ValueError").ok_or("missing ValueError")?;
    emit_runtime_status_check(state, unit, instruction, status, 2, value_error, messages[2])?;
    Ok(payload)
}

/// `safetensors.numpy.load_file(path)`: a dict of tensor name to array, keys
/// in sorted order. F32 tensors load widened to float64 until float32 is
/// stored; see `pyib_safetensors_load` for the dtype list and refusals.
pub(crate) fn emit_safetensors_load_file<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let payload = emit_file_loader(state, unit, instruction, args[0].runtime, "pyib_safetensors_load", [
        "load_file expects a str or pathlib.Path file name",
        "load_file: cannot read the file",
        "load_file: not a well-formed safetensors file",
    ])?;
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_DICT)))
}

/// `np.load(path)` of one `.npy` file, where `path` is a str or a
/// `pathlib.Path` (both carry a string id). Read failures raise OSError and a
/// malformed or non-`.npy` file raises ValueError, both catchable; formats pyib
/// has no storage for (.npz, structured or unsupported dtypes, byte-swapped
/// data) stop with a runtime message naming them. `mmap_mode`, `allow_pickle`
/// and the other keywords are not accepted.
pub(crate) fn emit_np_load<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let payload = emit_file_loader(state, unit, instruction, args[0].runtime, "pyib_numpy_load", [
        "np.load expects a str or pathlib.Path file name",
        "np.load: cannot read the file",
        "np.load: not a well-formed .npy file",
    ])?;
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_ARRAY)))
}

/// `np.arange(stop)`, `np.arange(start, stop)`, `np.arange(start, stop, step)`.
///
/// The one-argument form starts at zero, which is `range`'s rule and numpy's.
pub(crate) fn emit_np_arange<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    all_args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    // `dtype=` converts the range afterwards: the values are integers or
    // evenly stepped floats either way, so the cast is exact.
    let args = &all_args[..all_args.len() - names.len()];
    let dtype_arg = names.iter().position(|name| name == "dtype").map(|at| all_args[args.len() + at].runtime);
    let zero = state.f64_type.const_float(0.0);
    let one = state.f64_type.const_float(1.0);
    let (start, stop) = if args.len() == 1 {
        (zero, args[0].runtime.payload())
    } else {
        (args[0].runtime.payload(), args[1].runtime.payload())
    };
    let step = if args.len() >= 3 {
        args[2].runtime.payload()
    } else {
        one
    };
    // Integer bounds give an int64 range. Where a bound's tag is only known
    // at run time (`np.arange(start, end)` inside a helper), the choice is
    // made there: settling it as float64 made `torch.arange(n)` a float
    // index array.
    let dtype: BasicMetadataValueEnum<'ctx> = if all_integers(args) {
        dtype_const(state, DTYPE_I64)
    } else if args.iter().any(|arg| arg.known_tag.is_some_and(|tag| tag != TAG_INT)) {
        dtype_const(state, DTYPE_F64)
    } else {
        let mut integral = state.context.bool_type().const_int(1, false);
        for arg in args {
            let is_int = state.builder.build_int_compare(inkwell::IntPredicate::EQ, arg.runtime.tag(),
                tag_const(state, TAG_INT), "arange_bound_is_int").map_err(builder_error)?;
            integral = state.builder.build_and(integral, is_int, "arange_integral").map_err(builder_error)?;
        }
        state.builder.build_select(integral, state.i32_type.const_int(DTYPE_I64, false),
            state.i32_type.const_int(DTYPE_F64, false), "arange_dtype").map_err(builder_error)?.into()
    };
    let id = call_array(
        state,
        "pyib_array_arange",
        &[
            start.into(),
            stop.into(),
            step.into(),
            dtype,
        ],
        "np_arange",
    )?;
    let id = match dtype_arg {
        Some(dtype) => call_array(
            state,
            "pyib_numpy_astype",
            &[id.into(), dtype.payload().into(), dtype.tag().into()],
            "np_arange_dtype",
        )?,
        None => id,
    };
    Ok(array_value(state, id))
}

/// `np.linspace(start, stop, num)`. Always float64, as numpy's is.
pub(crate) fn emit_np_linspace<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let count = if args.len() >= 3 {
        args[2].runtime.payload()
    } else {
        state.f64_type.const_float(50.0)
    };
    let id = call_array(
        state,
        "pyib_array_linspace",
        &[
            args[0].runtime.payload().into(),
            args[1].runtime.payload().into(),
            count.into(),
        ],
        "np_linspace",
    )?;
    Ok(array_value(state, id))
}

/// Scalar/array-like construction and dtype selection live in the runtime.
pub(crate) fn emit_np_array<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let dtype = numpy_optional(state, args, names, "dtype", Some(1), none)?;
    let arg = args[0].runtime;
    let id = call_array(
        state,
        "pyib_numpy_array",
        &[
            arg.payload().into(),
            arg.tag().into(),
            dtype.payload().into(),
            dtype.tag().into(),
        ],
        "numpy_array",
    )?;
    Ok(array_value(state, id))
}

/// Call a runtime function that hands back a plain number.
fn call_number<'ctx>(
    state: &CompilerState<'ctx>,
    name: &str,
    args: &[BasicMetadataValueEnum<'ctx>],
    label: &str,
) -> Result<FloatValue<'ctx>, String> {
    call_array(state, name, args, label)
}

/// `pyib_array_dtype(id)` -- `PYIB_DTYPE_F64`, `_I64` or `_BOOL`.
fn dtype_of<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_array_dtype"),
            &[id.into()],
            "array_dtype",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_array_dtype returned void".to_owned())?
        .into_int_value())
}

/// `i1` for the array's dtype being `wanted`.
fn dtype_is<'ctx>(
    state: &CompilerState<'ctx>,
    dtype: IntValue<'ctx>,
    wanted: u64,
    label: &str,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            dtype,
            state.i32_type.const_int(wanted, false),
            label,
        )
        .map_err(builder_error)
}

/// `.item()` extracts a Python numeric value and follows the stored dtype.
fn scalar_item_tag<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let dtype = dtype_of(state, id)?;
    let is_double = dtype_is(state, dtype, DTYPE_F64, "array_dtype_is_double")?;
    let is_half = dtype_is(state, dtype, DTYPE_F16, "array_dtype_is_half")?;
    let is_single = dtype_is(state, dtype, DTYPE_F32, "array_dtype_is_single")?;
    let is_narrow = state
        .builder
        .build_or(is_half, is_single, "array_dtype_is_narrow")
        .map_err(builder_error)?;
    let is_float = state
        .builder
        .build_or(is_double, is_narrow, "array_dtype_is_float")
        .map_err(builder_error)?;
    let is_bool = dtype_is(state, dtype, DTYPE_BOOL, "array_dtype_is_bool")?;
    let integral = state
        .builder
        .build_select(
            is_bool,
            state.i32_type.const_int(TAG_BOOL, false),
            state.i32_type.const_int(TAG_INT, false),
            "array_item_integral_tag",
        )
        .map_err(builder_error)?
        .into_int_value();
    Ok(state
        .builder
        .build_select(
            is_float,
            state.i32_type.const_int(TAG_FLOAT, false),
            integral,
            "array_reduce_tag",
        )
        .map_err(builder_error)?
        .into_int_value())
}

/// `a.sum()`, `a.mean()`, `a.min()`, `a.max()`, `a.copy()`, `a.reshape(...)`.
///
/// The receiver comes off the scratch stack and the result goes back onto it,
/// which is the shape every builtin method emitter has.
pub(crate) fn emit_array_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
    names: &[String],
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    let id = receiver.payload();
    let arity = |wanted: usize| -> Result<(), String> {
        match args.len() == wanted {
            true => Ok(()),
            false => Err(error_at(
                instruction,
                format!(
                    "ndarray.{name}() takes {wanted} argument(s), got {}",
                    args.len()
                ),
            )),
        }
    };

    // `a.argmax(axis=None, keepdims=False)`: `np.argmax(a, ...)`; likewise
    // `a.var(...)` and `a.std(...)`.
    if matches!(name, "argmax" | "argmin" | "var" | "std") {
        let mut call_args = vec![StackValueInfo {
            runtime: receiver, known_tag: Some(TAG_ARRAY), known_string_id: None,
            known_argparser_id: None, known_global_name: None,
        }];
        call_args.extend(args);
        let result = match name {
            "argmax" => emit_np_arg_reduce::<1>(state, unit, instruction, &call_args, names)?,
            "argmin" => emit_np_arg_reduce::<0>(state, unit, instruction, &call_args, names)?,
            "var" => emit_np_var::<false>(state, unit, instruction, &call_args, names)?,
            _ => emit_np_var::<true>(state, unit, instruction, &call_args, names)?,
        };
        return push_value(state, unit, result);
    }
    // `a.transpose()`, `a.transpose(axes)`, `a.transpose(1, 0, 2)`,
    // `a.swapaxes(i, j)`: views, as `np.transpose`/`np.swapaxes` are.
    if name == "transpose" && names.is_empty() {
        let axes = match args.len() {
            0 => numpy_none(state),
            1 if args[0].known_tag != Some(TAG_INT) => args[0].runtime,
            _ => {
                let tuple = RuntimeValue::new(allocate_list(state, unit)?, tag_const(state, TAG_TUPLE));
                for arg in &args {
                    emit_list_append_value(state, unit, tuple, arg.runtime)?;
                }
                tuple
            }
        };
        let result = emit_transpose(state, receiver, axes)?;
        return push_value(state, unit, result);
    }
    // `a.squeeze(axis=None)`: `np.squeeze(a, axis)`.
    if name == "squeeze" {
        let mut call_args = vec![StackValueInfo {
            runtime: receiver, known_tag: Some(TAG_ARRAY), known_string_id: None,
            known_argparser_id: None, known_global_name: None,
        }];
        call_args.extend(args);
        if call_args.len() > 2 || names.iter().any(|key| key != "axis") {
            return Err(error_at(instruction, "ndarray.squeeze() takes only an axis"));
        }
        let result = emit_np_squeeze(state, unit, instruction, &call_args, names)?;
        return push_value(state, unit, result);
    }
    if name == "swapaxes" && names.is_empty() {
        arity(2)?;
        let result = emit_swapaxes(state, receiver, args[0].runtime, args[1].runtime)?;
        return push_value(state, unit, result);
    }
    if !names.is_empty() && !matches!(name, "sum" | "mean" | "min" | "max" | "any" | "all") {
        return Err(error_at(
            instruction,
            "keywords are not supported on this ndarray method",
        ));
    }
    let result = match name {
        "sum" | "mean" | "min" | "max" | "any" | "all" => {
            let op = match name {
                "sum" => 0,
                "mean" => 1,
                "min" => 2,
                "max" => 3,
                "any" => 4,
                _ => 5,
            };
            emit_numpy_reduction(state, receiver, &args, names, op)?
        }
        "item" => {
            arity(0)?;
            let value = call_number(state, "pyib_array_item_value", &[id.into()], "array_item")?;
            RuntimeValue::new(value, scalar_item_tag(state, id)?)
        }
        "astype" => {
            arity(1)?;
            let dtype = args[0].runtime;
            let value = call_array(
                state,
                "pyib_numpy_astype",
                &[id.into(), dtype.payload().into(), dtype.tag().into()],
                "array_astype",
            )?;
            array_value(state, value)
        }
        "copy" => {
            arity(0)?;
            let copied = call_array(state, "pyib_array_copy", &[id.into()], "array_copy")?;
            array_value(state, copied)
        }
        // `a.tolist()`: nested lists of Python numbers.
        "tolist" => {
            arity(0)?;
            let tag_slot = entry_alloca(state, state.i32_type, "tolist_tag")?;
            let value = state.builder.build_call(state.rt.get("pyib_array_tolist"),
                &[id.into(), tag_slot.into()], "array_tolist").map_err(builder_error)?
                .try_as_basic_value().basic().ok_or("pyib_array_tolist returned void")?.into_float_value();
            let tag = state.builder.build_load(state.i32_type, tag_slot, "tolist_tag_value")
                .map_err(builder_error)?.into_int_value();
            RuntimeValue::new(value, tag)
        }
        // `a.round(decimals=0)`.
        "round" => {
            if args.len() > 1 {
                return Err(error_at(instruction, "ndarray.round() takes at most one argument"));
            }
            let decimals = args
                .first()
                .map(|arg| arg.runtime)
                .unwrap_or_else(|| RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT)));
            let rounded = call_array(state, "pyib_numpy_round", &[
                id.into(), tag_const(state, TAG_ARRAY).into(), decimals.payload().into(), decimals.tag().into(),
            ], "array_round")?;
            array_value(state, rounded)
        }
        // Tuple/list shapes and separate dimensions share runtime validation.
        "reshape" => {
            if args.is_empty() || args.len() > 64 {
                return Err(error_at(
                    instruction,
                    format!(
                        "ndarray.reshape() takes between 1 and 64 arguments, got {}",
                        args.len()
                    ),
                ));
            }
            if args.len() == 1 {
                let shape = args[0].runtime;
                let reshaped = call_array(
                    state,
                    "pyib_numpy_reshape",
                    &[id.into(), shape.payload().into(), shape.tag().into()],
                    "array_reshape_shape",
                )?;
                let result = array_value(state, reshaped);
                return push_value(state, unit, result);
            }
            let shape = RuntimeValue::new(allocate_list(state, unit)?, tag_const(state, TAG_TUPLE));
            for arg in &args {
                emit_list_append_value(state, unit, shape, arg.runtime)?;
            }
            let reshaped = call_array(
                state,
                "pyib_numpy_reshape",
                &[id.into(), shape.payload().into(), shape.tag().into()],
                "array_reshape_shape",
            )?;
            array_value(state, reshaped)
        }
        // Unreachable: `ir::builtins::ARRAY` is what routed the call here, so a
        // name it does not list never arrives. Kept as an error rather than a
        // panic for the same reason every other emitter keeps one -- the table
        // and this match are two lists, and this is where they would disagree.
        _ => {
            return Err(error_at(
                instruction,
                format!("ndarray has no method '{name}'"),
            ))
        }
    };
    push_value(state, unit, result)
}

/// `a.shape`, `a.ndim`, `a.size`, `a.dtype`, `a.T`.
pub(crate) fn emit_array_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = receiver.payload();
    match name {
        // Shape and byte strides are tuples with one value per runtime axis.
        "shape" | "strides" => {
            let tuple = RuntimeValue::new(allocate_list(state, unit)?, tag_const(state, TAG_TUPLE));
            let ndim = emit_ndim(state, id)?;
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function while reading a shape".to_owned())?;
            let index_ptr = entry_alloca(state, state.i32_type, "shape_axis_index")?;
            state
                .builder
                .build_store(index_ptr, state.i32_type.const_zero())
                .map_err(builder_error)?;
            let cond = state.context.append_basic_block(function, "shape_cond");
            let body = state.context.append_basic_block(function, "shape_body");
            let done = state.context.append_basic_block(function, "shape_done");
            state
                .builder
                .build_unconditional_branch(cond)
                .map_err(builder_error)?;
            state.builder.position_at_end(cond);
            let axis = state
                .builder
                .build_load(state.i32_type, index_ptr, "shape_axis")
                .map_err(builder_error)?
                .into_int_value();
            let more = state
                .builder
                .build_int_compare(inkwell::IntPredicate::SLT, axis, ndim, "shape_more")
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(more, body, done)
                .map_err(builder_error)?;
            state.builder.position_at_end(body);
            let api = if name == "strides" {
                "pyib_array_stride_at"
            } else {
                "pyib_array_shape_at"
            };
            let extent = call_number(state, api, &[id.into(), axis.into()], "shape_extent")?;
            let item = RuntimeValue::new(extent, tag_const(state, TAG_INT));
            emit_list_append_value(state, unit, tuple, item)?;
            let next = state
                .builder
                .build_int_add(axis, state.i32_type.const_int(1, false), "shape_next")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(index_ptr, next)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(cond)
                .map_err(builder_error)?;
            state.builder.position_at_end(done);
            Ok(tuple)
        }
        "ndim" => {
            let ndim = emit_ndim(state, id)?;
            let value = state
                .builder
                .build_signed_int_to_float(ndim, state.f64_type, "array_ndim_f64")
                .map_err(builder_error)?;
            Ok(RuntimeValue::new(value, tag_const(state, TAG_INT)))
        }
        // `size` is the element count and `len` is `shape[0]`; they differ for
        // a 2-D array, and getting them the wrong way round is invisible until
        // something prints both.
        "size" | "itemsize" => {
            let api = if name == "itemsize" {
                "pyib_array_itemsize"
            } else {
                "pyib_array_size"
            };
            let size = call_number(state, api, &[id.into()], "array_size")?;
            Ok(RuntimeValue::new(size, tag_const(state, TAG_INT)))
        }
        "dtype" => {
            let dtype = dtype_of(state, id)?;
            let payload = state
                .builder
                .build_signed_int_to_float(dtype, state.f64_type, "numpy_dtype_value")
                .map_err(builder_error)?;
            Ok(RuntimeValue::new(
                payload,
                tag_const(state, TAG_NUMPY_DTYPE),
            ))
        }
        // A view, not a copy -- `runtime/arrays.c` returns a transposed
        // descriptor over the same buffer.
        "T" => {
            let transposed = call_array(
                state,
                "pyib_array_transpose",
                &[id.into()],
                "array_transpose",
            )?;
            Ok(array_value(state, transposed))
        }
        // Same argument as `emit_array_method`'s tail: unreachable through the
        // table, kept so the two lists disagreeing is an error rather than a
        // wrong answer.
        _ => Err(format!("ndarray has no attribute '{name}'")),
    }
}

/// `pyib_array_ndim(id)`.
fn emit_ndim<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get("pyib_array_ndim"), &[id.into()], "array_ndim")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_array_ndim returned void".to_owned())?
        .into_int_value())
}

/// `a.shape[axis]`, as a Python `int`.
pub(crate) fn emit_shape_at<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
    axis: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let extent = call_number(
        state,
        "pyib_array_shape_at",
        &[id.into(), state.i32_type.const_int(axis, false).into()],
        "array_shape_at",
    )?;
    Ok(RuntimeValue::new(extent, tag_const(state, TAG_INT)))
}

/// The array's first axis, as an `i32` -- what an index is checked against and
/// what `len(a)` answers.
fn emit_axis_length<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let extent = call_number(
        state,
        "pyib_array_shape_at",
        &[id.into(), state.i32_type.const_zero().into()],
        "array_axis_length",
    )?;
    state
        .builder
        .build_float_to_signed_int(extent, state.i32_type, "array_axis_length_i32")
        .map_err(builder_error)
}

/// An index normalised against the first axis and checked against it.
///
/// numpy's rules, which are Python's: a negative index counts from the end, and
/// anything outside the axis is an `IndexError`. The runtime does neither --
/// `array_get_at` computes an offset and reads it -- so the check has to be
/// here, and it is emitted whether or not the program models exceptions:
/// without one `emit_index_bounds_check` traps instead of raising, and a read
/// past the end is not an option either way.
///
/// The message is a constant, which is why it is not numpy's exact wording.
/// numpy says *index 5 is out of bounds for axis 0 with size 3*; every message
/// pyib raises is an interned constant, so the two numbers cannot be in it
/// without runtime string formatting that no other error in the compiler does.
fn emit_array_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    id: FloatValue<'ctx>,
    index: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let raw = state
        .builder
        .build_float_to_signed_int(index, state.i32_type, "array_index_raw")
        .map_err(builder_error)?;
    let length = emit_axis_length(state, id)?;
    let is_negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            raw,
            state.i32_type.const_zero(),
            "array_index_is_negative",
        )
        .map_err(builder_error)?;
    let from_end = state
        .builder
        .build_int_add(raw, length, "array_index_from_end")
        .map_err(builder_error)?;
    let index = state
        .builder
        .build_select(is_negative, from_end, raw, "array_index")
        .map_err(builder_error)?
        .into_int_value();
    emit_index_bounds_check(state, unit, instruction, index, length, ARRAY_INDEX_MESSAGE)?;
    Ok(index)
}

/// A 0-d integer array used as an index becomes the int it holds; a value
/// that may be an array is converted at run time, so `refuse_non_scalar_index`
/// sees an int and only a real mask or index array is refused.
fn emit_index_operand<'ctx>(
    state: &mut CompilerState<'ctx>,
    index: StackValueInfo<'ctx>,
) -> Result<StackValueInfo<'ctx>, String> {
    let settled = index.known_tag.or_else(|| index.runtime.tag().get_zero_extended_constant());
    if settled.is_some_and(|tag| tag != TAG_ARRAY) {
        return Ok(index);
    }
    let tag_slot = entry_alloca(state, state.i32_type, "index_operand_tag")?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_numpy_index_operand"),
            &[index.runtime.payload().into(), index.runtime.tag().into(), tag_slot.into()],
            "index_operand",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_numpy_index_operand returned void")?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "index_operand_tag_value")
        .map_err(builder_error)?
        .into_int_value();
    let mut index = index;
    index.runtime = RuntimeValue::new(payload, tag);
    index.known_tag = None;
    Ok(index)
}

/// Refuse a subscript that is not a single number.
///
/// `a[mask]` and `a[[0, 2]]` -- a boolean mask and fancy indexing -- are both
/// ordinary numpy and neither is in v0. Both *compiled* when indexing first
/// landed, because the emitter took whatever the index's payload held and used
/// it as a position: `np.arange(4)[np.arange(4) > 1]` printed `3` where numpy
/// prints `[2 3]`. That is the exact shape DESIGN.md's rule exists to prevent,
/// and the reason a refused feature has to be checked for rather than assumed
/// absent -- nothing refuses a syntax that is a *type* error.
///
/// The compile-time half catches a settled index; the runtime half catches the
/// rest, and folds away wherever the tag is a constant, which for a number it
/// is.
fn refuse_non_scalar_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    index: &StackValueInfo<'ctx>,
) -> Result<(), String> {
    match index.known_tag {
        Some(TAG_ARRAY) => {
            return Err(error_at(
                instruction,
                "a boolean mask or an array index is not supported: v0 indexes \
                 an array with a number or a slice"
                    .to_owned(),
            ))
        }
        Some(TAG_LIST) | Some(TAG_TUPLE) => {
            return Err(error_at(
                instruction,
                "fancy indexing is not supported: v0 indexes an array with a \
                 number or a slice"
                    .to_owned(),
            ))
        }
        _ => {}
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for an array index"))?;
    let mut bad = state.context.bool_type().const_zero();
    for tag in [TAG_ARRAY, TAG_LIST, TAG_TUPLE] {
        let is = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                index.runtime.tag(),
                tag_const(state, tag),
                "array_index_is_sequence",
            )
            .map_err(builder_error)?;
        bad = state
            .builder
            .build_or(bad, is, "array_index_not_scalar")
            .map_err(builder_error)?;
    }
    let bad_bb = state
        .context
        .append_basic_block(function, "array_index_bad_kind");
    let ok_bb = state
        .context
        .append_basic_block(function, "array_index_kind_ok");
    state
        .builder
        .build_conditional_branch(bad, bad_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad_bb);
    emit_trap(
        state,
        "pyib: array: a mask or a sequence index is not supported; use a number or a slice",
    )?;
    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// Refuse indexing a NumPy scalar (`a[0][0]`, `a.sum()[1:]`) the way NumPy
/// does, before the index is looked at: IndexError for a read, TypeError for
/// a store. Without it the 0-d descriptor reached the array indexer, which
/// stopped with an axis message instead of raising.
pub(crate) fn emit_numpy_scalar_index_guard<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    store: bool,
) -> Result<(), String> {
    let status = entry_alloca(state, state.i32_type, "scalar_index_status")?;
    let message = entry_alloca(state, state.f64_type, "scalar_index_message")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_numpy_scalar_index_check"),
            &[
                array.payload().into(),
                state.context.bool_type().const_int(store as u64, false).into(),
                status.into(),
                message.into(),
            ],
            "",
        )
        .map_err(builder_error)?;
    let code = state
        .builder
        .build_load(state.i32_type, status, "scalar_index_status_value")
        .map_err(builder_error)?
        .into_int_value();
    emit_negative_status_raise(state, unit, instruction, code, message, "IndexError")
}

/// `a[i]` -- an *element* of a 1-D array, a *row* of a 2-D one.
///
/// One syntax, two result types, and which one it is depends on the array's
/// `ndim`, which is a runtime fact: nothing in the tag lattice distinguishes a
/// 1-D array from a 2-D one. So the branch is emitted rather than decided, and
/// both branches return an Array descriptor: a row view or an independent
/// scalar preserving dtype and integer bits.
pub(crate) fn emit_array_subscript<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    index: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_numpy_scalar_index_guard(state, unit, instruction, array, false)?;
    // An index array or list (`embed[ids]`, `a[a > 0]`): advanced indexing.
    let index = emit_index_operand(state, index)?;
    let fancy = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let status = entry_alloca(state, state.i32_type, "fancy_status")?;
        let message = entry_alloca(state, state.f64_type, "fancy_message")?;
        let id = state.builder.build_call(state.rt.get("pyib_numpy_fancy_index"), &[
            array.payload().into(), index.runtime.payload().into(), index.runtime.tag().into(),
            status.into(), message.into(),
        ], "fancy_index").map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or("pyib_numpy_fancy_index returned void")?.into_float_value();
        let code = state.builder.build_load(state.i32_type, status, "fancy_status_value")
            .map_err(builder_error)?.into_int_value();
        emit_negative_status_raise(state, unit, instruction, code, message, "IndexError")?;
        Ok(array_value(state, id))
    };
    match index.known_tag {
        Some(TAG_ARRAY | TAG_LIST) => fancy(state, unit),
        Some(_) => emit_array_subscript_scalar(state, unit, instruction, array, index),
        None => {
            let is_fancy = emit_tag_in(state, index.runtime.tag(), &[TAG_ARRAY, TAG_LIST])?;
            emit_branch_value(state, unit, is_fancy, fancy, |state, unit| {
                emit_array_subscript_scalar(state, unit, instruction, array, index)
            })
        }
    }
}

/// `a[i]` with a number (or a tuple of them): an element or a row view.
fn emit_array_subscript_scalar<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    index: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let keyed = |state: &mut CompilerState<'ctx>, _: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let id = call_array(
            state,
            "pyib_numpy_scalar_index",
            &[
                array.payload().into(),
                index.runtime.payload().into(),
                index.runtime.tag().into(),
            ],
            "numpy_scalar_index",
        )?;
        Ok(array_value(state, id))
    };
    match index.known_tag {
        Some(TAG_TUPLE | TAG_SLICE) => return keyed(state, unit),
        // A key built at run time -- `self.data[key]` inside a `__getitem__`
        // handed a tuple or a slice object -- goes to the runtime indexer,
        // which reads its elements the way an index written in place is read.
        None => {
            let is_key = emit_tag_in(state, index.runtime.tag(), &[TAG_TUPLE, TAG_SLICE])?;
            return emit_branch_value(state, unit, is_key, keyed, |state, unit| {
                emit_array_subscript_number(state, unit, instruction, array, index)
            });
        }
        Some(_) => {}
    }
    emit_array_subscript_number(state, unit, instruction, array, index)
}

/// `a[i]` for an index already known not to be a tuple or a slice object.
fn emit_array_subscript_number<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    index: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let index = emit_index_operand(state, index)?;
    refuse_non_scalar_index(state, instruction, &index)?;
    let id = array.payload();
    let position = emit_array_index(state, unit, instruction, id, index.runtime.payload())?;
    let position_f64 = state
        .builder
        .build_signed_int_to_float(position, state.f64_type, "array_index_f64")
        .map_err(builder_error)?;

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for an array subscript"))?;
    let row_bb = state
        .context
        .append_basic_block(function, "array_index_row");
    let element_bb = state
        .context
        .append_basic_block(function, "array_index_element");
    let join_bb = state
        .context
        .append_basic_block(function, "array_index_done");

    let ndim = emit_ndim(state, id)?;
    let is_2d = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGE,
            ndim,
            state.i32_type.const_int(2, false),
            "array_index_is_2d",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_2d, row_bb, element_bb)
        .map_err(builder_error)?;

    // `grid[1]` is a *view* of the row, so writing through it writes into the
    // base -- which is the escape rule's problem, not this one's.
    state.builder.position_at_end(row_bb);
    let row = call_array(
        state,
        "pyib_array_row",
        &[id.into(), position_f64.into()],
        "array_row",
    )?;
    state
        .builder
        .build_unconditional_branch(join_bb)
        .map_err(builder_error)?;
    let row_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "no block after an array row"))?;

    state.builder.position_at_end(element_bb);
    let element = call_number(
        state,
        "pyib_array_scalar_element",
        &[id.into(), position_f64.into()],
        "array_scalar_element",
    )?;
    state
        .builder
        .build_unconditional_branch(join_bb)
        .map_err(builder_error)?;
    let element_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "no block after an array element"))?;

    state.builder.position_at_end(join_bb);
    let payload = state
        .builder
        .build_phi(state.f64_type, "array_index_value")
        .map_err(builder_error)?;
    payload.add_incoming(&[(&row, row_end), (&element, element_end)]);
    Ok(RuntimeValue::new(
        payload.as_basic_value().into_float_value(),
        tag_const(state, TAG_ARRAY),
    ))
}

/// `a[i] = x`, on a 1-D array.
///
/// numpy's `grid[1] = x` assigns a whole *row*, which is a broadcast rather
/// than an element store, so it is refused -- at runtime, because `ndim` is
/// only known there, and with the message `runtime/arrays.c` would give.
pub(crate) fn emit_array_store<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    index: StackValueInfo<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    emit_numpy_scalar_index_guard(state, unit, instruction, array, true)?;
    if index.known_tag == Some(TAG_TUPLE) {
        state
            .builder
            .build_call(
                state.rt.get("pyib_numpy_scalar_set"),
                &[
                    array.payload().into(),
                    index.runtime.payload().into(),
                    index.runtime.tag().into(),
                    value.payload().into(),
                    value.tag().into(),
                ],
                "numpy_scalar_set",
            )
            .map_err(builder_error)?;
        return Ok(());
    }
    let index = emit_index_operand(state, index)?;
    refuse_non_scalar_index(state, instruction, &index)?;
    let id = array.payload();
    emit_array_dimension_guard(
        state,
        instruction,
        id,
        "pyib: array: assigning to a row of a 2-D array is not supported",
    )?;
    let position = emit_array_index(state, unit, instruction, id, index.runtime.payload())?;
    let position_f64 = state
        .builder
        .build_signed_int_to_float(position, state.f64_type, "array_store_index_f64")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_numpy_set_element"),
            &[
                id.into(),
                position_f64.into(),
                value.payload().into(),
                value.tag().into(),
            ],
            "",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// Trap unless the array is 1-D.
fn emit_array_dimension_guard<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    id: FloatValue<'ctx>,
    message: &str,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for an array guard"))?;
    let ndim = emit_ndim(state, id)?;
    let is_1d = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            ndim,
            state.i32_type.const_int(1, false),
            "array_is_1d",
        )
        .map_err(builder_error)?;
    let bad_bb = state.context.append_basic_block(function, "array_dim_bad");
    let ok_bb = state.context.append_basic_block(function, "array_dim_ok");
    state
        .builder
        .build_conditional_branch(is_1d, ok_bb, bad_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad_bb);
    emit_trap(state, message)?;
    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// `a[i:j]` and `a[i:j:k]` -- a *view*, sharing the base's buffer.
///
/// The bounds are numpy's, which are Python's, and `array_slice_at` already
/// clamps them; what this adds is the defaults an omitted bound stands for and
/// the refusal below.
///
/// **A negative step is refused.** `a[::-1]` is ordinary numpy and it is not
/// here, because the runtime's clamping is only right for a forward step -- it
/// pins a negative `stop` at 0, which drops the last element of a reversed
/// slice -- and nothing has checked a reversed slice against numpy:
/// `tests/fuzz_numpy_arrays.py` generates steps of 1, 2 and 3. Refusing beats
/// an off-by-one nobody would see, and the fuzzer is where the fix starts.
pub(crate) fn emit_array_slice<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_numpy_scalar_index_guard(state, unit, instruction, array, false)?;
    let id = array.payload();
    let length = call_number(
        state,
        "pyib_array_shape_at",
        &[id.into(), state.i32_type.const_zero().into()],
        "array_slice_length",
    )?;
    // Both helpers take `state` rather than capturing it: the trap below needs
    // it mutably, and a closure holding it immutably would outlive that.
    let omitted = |state: &CompilerState<'ctx>,
                   flag: IntValue<'ctx>,
                   label: &str|
     -> Result<IntValue<'ctx>, String> {
        state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                flag,
                state.i32_type.const_zero(),
                label,
            )
            .map_err(builder_error)
    };
    let pick = |state: &CompilerState<'ctx>,
                condition: IntValue<'ctx>,
                when_omitted: FloatValue<'ctx>,
                given: FloatValue<'ctx>,
                label: &str|
     -> Result<FloatValue<'ctx>, String> {
        Ok(state
            .builder
            .build_select(condition, when_omitted, given, label)
            .map_err(builder_error)?
            .into_float_value())
    };

    let step_omitted = omitted(state, operands.step_none, "array_slice_step_omitted")?;
    let step = pick(
        state,
        step_omitted,
        state.f64_type.const_float(1.0),
        operands.step_val,
        "array_slice_step",
    )?;
    let negative_step = state
        .builder
        .build_float_compare(
            inkwell::FloatPredicate::OLT,
            step,
            state.f64_type.const_float(0.0),
            "array_slice_step_negative",
        )
        .map_err(builder_error)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for an array slice"))?;
    let bad_bb = state
        .context
        .append_basic_block(function, "array_slice_bad_step");
    let ok_bb = state.context.append_basic_block(function, "array_slice_ok");
    state
        .builder
        .build_conditional_branch(negative_step, bad_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad_bb);
    emit_trap(state, "pyib: array: a negative slice step is not supported")?;
    state.builder.position_at_end(ok_bb);

    let start_omitted = omitted(state, operands.start_none, "array_slice_start_omitted")?;
    let start = pick(
        state,
        start_omitted,
        state.f64_type.const_float(0.0),
        operands.start_val,
        "array_slice_start",
    )?;
    let end_omitted = omitted(state, operands.end_none, "array_slice_end_omitted")?;
    let stop = pick(
        state,
        end_omitted,
        length,
        operands.end_val,
        "array_slice_stop",
    )?;

    let view = call_array(
        state,
        "pyib_array_slice",
        &[id.into(), start.into(), stop.into(), step.into()],
        "array_slice",
    )?;
    Ok(array_value(state, view))
}

/// `if a:` on an array -- which for anything but exactly one element is an
/// error, not an answer.
///
/// **This was the last silent wrong answer in the compiler.** A comparison
/// between arrays gives an *array*, so `if a == b:` asks an array for its truth
/// value; nothing routed it, so it fell through `emit_truthy`'s tail, which
/// answers `true` for a tag it has no rule for. Every such branch took the true
/// arm whatever the arrays held. numpy raises instead, and so does this: with
/// `ValueError` where the program models exceptions, and with a trap carrying
/// the same words where it does not -- the shape `emit_index_bounds_check`
/// established.
///
/// The size is read at runtime because it has to be: nothing in the tag lattice
/// knows how many elements an array has.
pub(crate) fn emit_array_truthy<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    array: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let instruction = placeholder_instruction("POP_JUMP_IF_TRUE", 0);
    let id = array.payload();
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function for an array truth value".to_owned())?;
    let size = call_number(state, "pyib_array_size", &[id.into()], "array_truth_size")?;

    // Two messages rather than one, because numpy has two: an empty array is
    // its own wording and points at `size > 0` instead of `any`/`all`.
    for (predicate, bound, message, label) in [
        (
            inkwell::FloatPredicate::OEQ,
            0.0,
            ARRAY_EMPTY_TRUTH_MESSAGE,
            "array_truth_empty",
        ),
        (
            inkwell::FloatPredicate::OGT,
            1.0,
            ARRAY_AMBIGUOUS_MESSAGE,
            "array_truth_many",
        ),
    ] {
        let bad = state
            .builder
            .build_float_compare(predicate, size, state.f64_type.const_float(bound), label)
            .map_err(builder_error)?;
        let bad_bb = state.context.append_basic_block(function, label);
        let ok_bb = state
            .context
            .append_basic_block(function, &format!("{label}_ok"));
        state
            .builder
            .build_conditional_branch(bad, bad_bb, ok_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(bad_bb);
        if state.uses_exceptions {
            emit_raise_builtin(state, unit, &instruction, EXC_CODE_VALUE, message)?;
        } else {
            emit_trap(state, &format!("pyib: {message}"))?;
        }
        state.builder.position_at_end(ok_bb);
    }

    // Exactly one element, which is the only case numpy answers: its
    // truthiness is the element's.
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_array_is_truthy"),
            &[id.into()],
            "array_truthy",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_array_is_truthy returned void".to_owned())?
        .into_int_value())
}

/// Public unary names and opcode-specialized adapters are generated from the
/// runtime catalog. The compiler knows only argument/result contracts; the C
/// module owns dtype selection, view traversal and scalar arithmetic.
struct UnaryUfunc {
    name: &'static str,
    emit: super::stdlib::StdlibCallEmitter,
}
include!(concat!(env!("OUT_DIR"), "/numpy_unary_api.rs"));

fn emit_numpy_type<'ctx, const CODE: u64>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue::new(
        state.f64_type.const_float((CODE + 32) as f64),
        tag_const(state, TAG_NUMPY_DTYPE),
    ))
}

/// `np.ndarray`: the class value `type(a)` answers for an array, so
/// `isinstance(x, np.ndarray)` and `type(x) is np.ndarray` work.
fn emit_ndarray_class<'ctx>(state: &mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
    let identity = crate::ir::builtin_types::BuiltinType::NdArray.index();
    Ok(RuntimeValue::new(state.f64_type.const_float(identity as f64), tag_const(state, TAG_CLASS)))
}

fn emit_np_dtype<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let value = args[0].runtime;
    let id = call_array(
        state,
        "pyib_numpy_dtype",
        &[value.payload().into(), value.tag().into()],
        "numpy_dtype",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_NUMPY_DTYPE)))
}

pub(crate) fn emit_numpy_scalar_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    kind: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() > 1 || !names.is_empty() {
        return Err(error_at(
            instruction,
            "NumPy scalar constructors take zero or one positional argument",
        ));
    }
    let value = args.first().map(|arg| arg.runtime).unwrap_or_else(|| {
        RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT))
    });
    let result = call_array(
        state,
        "pyib_numpy_scalar_construct",
        &[
            kind.payload().into(),
            value.payload().into(),
            value.tag().into(),
        ],
        "numpy_scalar_construct",
    )?;
    Ok(array_value(state, result))
}

pub(crate) fn emit_numpy_dtype_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let name = state
        .builder
        .build_global_string_ptr(name, "numpy_dtype_attribute_name")
        .map_err(builder_error)?;
    let tag = entry_alloca(state, state.i32_type, "numpy_dtype_attribute_tag")?;
    let payload = call_array(
        state,
        "pyib_numpy_dtype_attribute",
        &[
            value.payload().into(),
            name.as_pointer_value().into(),
            tag.into(),
        ],
        "numpy_dtype_attribute",
    )?;
    let kind = state
        .builder
        .build_load(state.i32_type, tag, "numpy_dtype_attribute_kind")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, kind))
}

pub(crate) fn numpy_members() -> Vec<super::stdlib::StdlibMember> {
    use super::stdlib::{function, number, value, Arity};
    let mut members = vec![
        number("nan", f64::NAN),
        number("inf", f64::INFINITY),
        number("pi", std::f64::consts::PI),
        number("e", std::f64::consts::E),
        function("dtype", Arity::Exactly(1), TAG_NUMPY_DTYPE, emit_np_dtype),
        value("ndarray", TAG_CLASS, emit_ndarray_class),
        value("float64", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_F64>),
        value("double", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_F64>),
        value("float16", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_F16>),
        value("half", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_F16>),
        value("float32", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_F32>),
        value("single", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_F32>),
        value("int64", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_I64>),
        value("int_", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_I64>),
        value("int8", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_I8>),
        value("byte", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_I8>),
        value("bool_", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_BOOL>),
        value("bool", TAG_NUMPY_DTYPE, emit_numpy_type::<DTYPE_BOOL>),
        function("array", Arity::Between(1, 2), TAG_ARRAY, emit_np_array)
            .keywords(&["dtype"])
            .with_lists(),
        function("zeros", Arity::Between(1, 2), TAG_ARRAY, emit_np_zeros)
            .keywords(&["dtype"])
            .with_lists(),
        function("ones", Arity::Between(1, 2), TAG_ARRAY, emit_np_ones)
            .keywords(&["dtype"])
            .with_lists(),
        function("matmul", Arity::Between(2, 3), TAG_ARRAY, emit_np_matmul)
            .keywords(&["out", "dtype", "casting"])
            .with_lists(),
        function("arange", Arity::Between(1, 4), TAG_ARRAY, emit_np_arange).keywords(&["dtype"]),
        function("load", Arity::Exactly(1), TAG_ARRAY, emit_np_load),
        function(
            "linspace",
            Arity::Between(2, 3),
            TAG_ARRAY,
            emit_np_linspace,
        ),
    ];
    for (name, emit) in [
        (
            "concatenate",
            emit_np_join::<false> as super::stdlib::StdlibCallEmitter,
        ),
        ("concat", emit_np_join::<false>),
        ("stack", emit_np_join::<true>),
    ] {
        members.push(
            function(name, Arity::Between(1, 3), TAG_ARRAY, emit)
                .keywords(&["axis", "out", "dtype", "casting"])
                .with_lists(),
        );
    }
    let reductions = [
        (
            "sum",
            emit_np_reduce::<0> as super::stdlib::StdlibCallEmitter,
        ),
        ("mean", emit_np_reduce::<1>),
        ("min", emit_np_reduce::<2>),
        ("amin", emit_np_reduce::<2>),
        ("max", emit_np_reduce::<3>),
        ("amax", emit_np_reduce::<3>),
        ("any", emit_np_reduce::<4>),
        ("all", emit_np_reduce::<5>),
    ];
    members.extend(reductions.into_iter().map(|(name, emit)| {
        function(name, Arity::Between(1, 5), TAG_ARRAY, emit)
            .keywords(&["axis", "dtype", "out", "keepdims"])
            .with_lists()
    }));
    let binary = [
        (
            "add",
            emit_np_binary::<0> as super::stdlib::StdlibCallEmitter,
        ),
        ("subtract", emit_np_binary::<1>),
        ("multiply", emit_np_binary::<2>),
        ("divide", emit_np_binary::<3>),
        ("true_divide", emit_np_binary::<3>),
        ("floor_divide", emit_np_binary::<4>),
        ("power", emit_np_binary::<5>),
        ("equal", emit_np_binary::<6>),
        ("not_equal", emit_np_binary::<7>),
        ("less", emit_np_binary::<8>),
        ("less_equal", emit_np_binary::<9>),
        ("greater", emit_np_binary::<10>),
        ("greater_equal", emit_np_binary::<11>),
        ("maximum", emit_np_binary::<12>),
        ("minimum", emit_np_binary::<13>),
        ("remainder", emit_np_binary::<14>),
        ("mod", emit_np_binary::<14>),
        ("bitwise_and", emit_np_binary::<15>),
        ("bitwise_or", emit_np_binary::<16>),
        ("bitwise_xor", emit_np_binary::<17>),
    ];
    members.extend(binary.into_iter().map(|(name, emit)| {
        function(name, Arity::Between(2, 3), TAG_ARRAY, emit)
            .keywords(&["out", "where"])
            .with_lists()
    }));
    members.extend([
        function("argmax", Arity::Between(1, 3), TAG_ARRAY, emit_np_arg_reduce::<1>)
            .keywords(&["axis", "keepdims", "out"])
            .with_lists(),
        function("argmin", Arity::Between(1, 3), TAG_ARRAY, emit_np_arg_reduce::<0>)
            .keywords(&["axis", "keepdims", "out"])
            .with_lists(),
        function("round", Arity::Between(1, 2), TAG_ARRAY, emit_np_round)
            .keywords(&["decimals"])
            .with_lists(),
        function("around", Arity::Between(1, 2), TAG_ARRAY, emit_np_round)
            .keywords(&["decimals"])
            .with_lists(),
        function("argsort", Arity::Between(1, 3), TAG_ARRAY, emit_np_argsort)
            .keywords(&["axis", "kind"])
            .with_lists(),
        function("where", Arity::Between(1, 3), TAG_ARRAY, emit_np_where).with_lists(),
        function("tril", Arity::Between(1, 2), TAG_ARRAY, emit_np_tril)
            .keywords(&["k"])
            .with_lists(),
        function("triu", Arity::Between(1, 2), TAG_ARRAY, emit_np_triu)
            .keywords(&["k"])
            .with_lists(),
        function("full", Arity::Between(1, 3), TAG_ARRAY, emit_np_full)
            .keywords(&["fill_value", "dtype"])
            .with_lists(),
        function("full_like", Arity::Between(1, 3), TAG_ARRAY, emit_np_full_like)
            .keywords(&["fill_value", "dtype"])
            .with_lists(),
        function("zeros_like", Arity::Between(1, 2), TAG_ARRAY, emit_np_fill_like::<0>)
            .keywords(&["dtype"])
            .with_lists(),
        function("ones_like", Arity::Between(1, 2), TAG_ARRAY, emit_np_fill_like::<1>)
            .keywords(&["dtype"])
            .with_lists(),
        function("transpose", Arity::Between(1, 2), TAG_ARRAY, emit_np_transpose)
            .keywords(&["axes"])
            .with_lists(),
        function("swapaxes", Arity::Exactly(3), TAG_ARRAY, emit_np_swapaxes).with_lists(),
        function("expand_dims", Arity::Between(1, 2), TAG_ARRAY, emit_np_expand_dims)
            .keywords(&["axis"])
            .with_lists(),
        function("squeeze", Arity::Between(1, 2), TAG_ARRAY, emit_np_squeeze)
            .keywords(&["axis"])
            .with_lists(),
        function("broadcast_to", Arity::Between(1, 2), TAG_ARRAY, emit_np_broadcast_to)
            .keywords(&["shape"])
            .with_lists(),
        function("isclose", Arity::Between(2, 5), TAG_ARRAY, emit_np_isclose::<false>)
            .keywords(&["rtol", "atol", "equal_nan"])
            .with_lists(),
        function("allclose", Arity::Between(2, 5), TAG_BOOL, emit_np_isclose::<true>)
            .keywords(&["rtol", "atol", "equal_nan"])
            .with_lists(),
        function("invert", Arity::Exactly(1), TAG_ARRAY, emit_np_invert).with_lists(),
        function("bitwise_not", Arity::Exactly(1), TAG_ARRAY, emit_np_invert).with_lists(),
        function("logical_not", Arity::Exactly(1), TAG_ARRAY, emit_np_logical_not).with_lists(),
        function("logical_and", Arity::Exactly(2), TAG_ARRAY, emit_np_logical::<15>).with_lists(),
        function("logical_or", Arity::Exactly(2), TAG_ARRAY, emit_np_logical::<16>).with_lists(),
        function("logical_xor", Arity::Exactly(2), TAG_ARRAY, emit_np_logical::<17>).with_lists(),
        function("split", Arity::Between(2, 3), TAG_LIST, emit_np_split)
            .keywords(&["axis"])
            .with_lists(),
        function("var", Arity::Between(1, 4), TAG_ARRAY, emit_np_var::<false>)
            .keywords(&["axis", "ddof", "keepdims"])
            .with_lists(),
        function("std", Arity::Between(1, 4), TAG_ARRAY, emit_np_var::<true>)
            .keywords(&["axis", "ddof", "keepdims"])
            .with_lists(),
    ]);
    members.extend(UNARY_UFUNCS.iter().map(|op| {
        function(op.name, Arity::Between(1, 2), TAG_ARRAY, op.emit)
            .keywords(&["out", "where"])
            .with_lists()
    }));
    members
}

fn numpy_casting_rule<'ctx>(state: &mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
    let text = state
        .builder
        .build_global_string_ptr("same_kind", "numpy_default_casting")
        .map_err(builder_error)?;
    let id = call_array(
        state,
        "pyib_str_new",
        &[
            text.as_pointer_value().into(),
            state.i32_type.const_int(9, false).into(),
        ],
        "numpy_casting_rule",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

fn emit_matmul<'ctx>(
    state: &mut CompilerState<'ctx>,
    left: RuntimeValue<'ctx>,
    right: RuntimeValue<'ctx>,
    out: RuntimeValue<'ctx>,
    dtype: RuntimeValue<'ctx>,
    casting: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let result = call_array(
        state,
        "pyib_numpy_matmul",
        &[
            left.payload().into(),
            left.tag().into(),
            right.payload().into(),
            right.tag().into(),
            out.payload().into(),
            out.tag().into(),
            dtype.payload().into(),
            dtype.tag().into(),
            casting.payload().into(),
            casting.tag().into(),
        ],
        "numpy_matmul",
    )?;
    Ok(array_value(state, result))
}

fn emit_np_matmul<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let out = numpy_optional(state, args, names, "out", Some(2), none)?;
    let dtype = numpy_optional(state, args, names, "dtype", None, none)?;
    let rule = numpy_casting_rule(state)?;
    let casting = numpy_optional(state, args, names, "casting", None, rule)?;
    emit_matmul(state, args[0].runtime, args[1].runtime, out, dtype, casting)
}

fn emit_np_join<'ctx, const STACK: bool>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let axis = numpy_optional(state, args, names, "axis", Some(1), zero)?;
    let out = numpy_optional(state, args, names, "out", Some(2), none)?;
    let dtype = numpy_optional(state, args, names, "dtype", None, none)?;
    let rule = numpy_casting_rule(state)?;
    let casting = numpy_optional(state, args, names, "casting", None, rule)?;
    let input = args[0].runtime;
    let result = call_array(
        state,
        "pyib_numpy_join",
        &[
            input.payload().into(),
            input.tag().into(),
            state
                .context
                .bool_type()
                .const_int(STACK as u64, false)
                .into(),
            axis.payload().into(),
            axis.tag().into(),
            out.payload().into(),
            out.tag().into(),
            dtype.payload().into(),
            dtype.tag().into(),
            casting.payload().into(),
            casting.tag().into(),
        ],
        "numpy_join",
    )?;
    Ok(array_value(state, result))
}

fn emit_numpy_reduction<'ctx>(
    state: &mut CompilerState<'ctx>,
    input: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
    op: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let typed = op <= 1;
    let allowed = if typed {
        &["axis", "dtype", "out", "keepdims"][..]
    } else {
        &["axis", "out", "keepdims"][..]
    };
    if names.iter().any(|name| !allowed.contains(&name.as_str()))
        || args.len() - names.len() > allowed.len()
    {
        return Err("numpy: unsupported reduction arguments".to_owned());
    }
    let none = numpy_none(state);
    let axis = numpy_optional(state, args, names, "axis", Some(0), none)?;
    let dtype = if typed {
        numpy_optional(state, args, names, "dtype", Some(1), none)?
    } else {
        none
    };
    let out = numpy_optional(
        state,
        args,
        names,
        "out",
        Some(if typed { 2 } else { 1 }),
        none,
    )?;
    let no = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_BOOL));
    let keep = numpy_optional(
        state,
        args,
        names,
        "keepdims",
        Some(if typed { 3 } else { 2 }),
        no,
    )?;
    let value = call_array(
        state,
        "pyib_numpy_reduce",
        &[
            input.payload().into(),
            input.tag().into(),
            state.i32_type.const_int(op, false).into(),
            axis.payload().into(),
            axis.tag().into(),
            keep.payload().into(),
            keep.tag().into(),
            dtype.payload().into(),
            dtype.tag().into(),
            out.payload().into(),
            out.tag().into(),
        ],
        "numpy_reduce",
    )?;
    Ok(array_value(state, value))
}
fn emit_np_reduce<'ctx, const OP: u64>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_numpy_reduction(state, args[0].runtime, &args[1..], names, OP)
}

/// `np.argmax(a, axis=None, keepdims=False)` and `np.argmin`: `MAX` picks.
fn emit_np_arg_reduce<'ctx, const MAX: u64>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if names.iter().any(|name| name == "out") {
        return Err("numpy: argmax/argmin with out= is not supported".to_owned());
    }
    let none = numpy_none(state);
    let axis = numpy_optional(state, args, names, "axis", Some(1), none)?;
    let no = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_BOOL));
    let keepdims = numpy_optional(state, args, names, "keepdims", None, no)?;
    let a = args[0].runtime;
    let result = call_array(
        state,
        "pyib_numpy_arg_reduce",
        &[
            a.payload().into(),
            a.tag().into(),
            state.i32_type.const_int(MAX, false).into(),
            axis.payload().into(),
            axis.tag().into(),
            keepdims.payload().into(),
            keepdims.tag().into(),
        ],
        "numpy_arg_reduce",
    )?;
    Ok(array_value(state, result))
}

/// `np.round(a, decimals=0)` (and `np.around`).
fn emit_np_round<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let decimals = numpy_optional(state, args, names, "decimals", Some(1), zero)?;
    let a = args[0].runtime;
    let result = call_array(state, "pyib_numpy_round", &[
        a.payload().into(), a.tag().into(), decimals.payload().into(), decimals.tag().into(),
    ], "numpy_round")?;
    Ok(array_value(state, result))
}

/// `np.argsort(a, axis=-1, kind=None)`. Every `kind` sorts stably: NumPy
/// leaves the order of equal elements unspecified for its default quicksort,
/// and `"stable"`/`"mergesort"` are exactly this.
fn emit_np_argsort<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let last = RuntimeValue::new(state.f64_type.const_float(-1.0), tag_const(state, TAG_INT));
    let axis = numpy_optional(state, args, names, "axis", Some(1), last)?;
    let a = args[0].runtime;
    let result = call_array(
        state,
        "pyib_numpy_argsort",
        &[a.payload().into(), a.tag().into(), axis.payload().into(), axis.tag().into()],
        "numpy_argsort",
    )?;
    Ok(array_value(state, result))
}

/// `np.where(condition, x, y)`. The one-argument form is `nonzero`, a tuple
/// of index arrays, and is refused by name.
fn emit_np_where<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() - names.len() != 3 || !names.is_empty() {
        return Err("numpy: only the three-argument np.where(condition, x, y) is supported".to_owned());
    }
    let (c, x, y) = (args[0].runtime, args[1].runtime, args[2].runtime);
    let result = call_array(
        state,
        "pyib_numpy_where",
        &[
            c.payload().into(),
            c.tag().into(),
            x.payload().into(),
            x.tag().into(),
            y.payload().into(),
            y.tag().into(),
        ],
        "numpy_where",
    )?;
    Ok(array_value(state, result))
}

/// `np.tril(m, k=0)`.
fn emit_np_tril<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let k = numpy_optional(state, args, names, "k", Some(1), zero)?;
    let m = args[0].runtime;
    let result = call_array(
        state,
        "pyib_numpy_tril",
        &[m.payload().into(), m.tag().into(), k.payload().into(), k.tag().into()],
        "numpy_tril",
    )?;
    Ok(array_value(state, result))
}

fn emit_np_triu<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let k = numpy_optional(state, args, names, "k", Some(1), zero)?;
    let m = args[0].runtime;
    let result = call_array(
        state,
        "pyib_numpy_triu",
        &[m.payload().into(), m.tag().into(), k.payload().into(), k.tag().into()],
        "numpy_triu",
    )?;
    Ok(array_value(state, result))
}

/// A required argument, by position or by name.
fn numpy_required<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
    function: &str,
    name: &str,
    position: usize,
) -> Result<RuntimeValue<'ctx>, String> {
    let missing = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_NONE));
    let positional = args.len() - names.len();
    if position >= positional && !names.iter().any(|key| key == name) {
        return Err(format!("numpy: {function}() missing required argument '{name}'"));
    }
    numpy_optional(state, args, names, name, Some(position), missing)
}

/// `np.full(shape, fill_value, dtype=None)`: the dtype follows the fill
/// value (bool, int64, float64) unless one is given.
fn emit_np_full<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fill = numpy_required(state, args, names, "full", "fill_value", 1)?;
    let none = numpy_none(state);
    let dtype = numpy_optional(state, args, names, "dtype", Some(2), none)?;
    let shape = args[0].runtime;
    let id = call_array(
        state,
        "pyib_numpy_full_value",
        &[
            shape.payload().into(), shape.tag().into(),
            fill.payload().into(), fill.tag().into(),
            dtype.payload().into(), dtype.tag().into(),
        ],
        "numpy_full",
    )?;
    Ok(array_value(state, id))
}

fn emit_full_like<'ctx>(
    state: &mut CompilerState<'ctx>,
    source: RuntimeValue<'ctx>,
    fill: RuntimeValue<'ctx>,
    dtype: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(
        state,
        "pyib_numpy_full_like",
        &[
            source.payload().into(), source.tag().into(),
            fill.payload().into(), fill.tag().into(),
            dtype.payload().into(), dtype.tag().into(),
        ],
        "numpy_full_like",
    )?;
    Ok(array_value(state, id))
}

/// `np.full_like(a, fill_value, dtype=None)`.
fn emit_np_full_like<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fill = numpy_required(state, args, names, "full_like", "fill_value", 1)?;
    let none = numpy_none(state);
    let dtype = numpy_optional(state, args, names, "dtype", Some(2), none)?;
    emit_full_like(state, args[0].runtime, fill, dtype)
}

/// `np.zeros_like(a, dtype=None)` (FILL 0) and `np.ones_like` (FILL 1).
fn emit_np_fill_like<'ctx, const FILL: u64>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fill = RuntimeValue::new(state.f64_type.const_float(FILL as f64), tag_const(state, TAG_INT));
    let none = numpy_none(state);
    let dtype = numpy_optional(state, args, names, "dtype", Some(1), none)?;
    emit_full_like(state, args[0].runtime, fill, dtype)
}

/// `np.transpose(a, axes=None)`: a view with the axes reversed or permuted.
fn emit_np_transpose<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let axes = numpy_optional(state, args, names, "axes", Some(1), none)?;
    emit_transpose(state, args[0].runtime, axes)
}

fn emit_transpose<'ctx>(
    state: &mut CompilerState<'ctx>,
    source: RuntimeValue<'ctx>,
    axes: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(
        state,
        "pyib_numpy_transpose",
        &[source.payload().into(), source.tag().into(), axes.payload().into(), axes.tag().into()],
        "numpy_transpose",
    )?;
    Ok(array_value(state, id))
}

fn emit_swapaxes<'ctx>(
    state: &mut CompilerState<'ctx>,
    source: RuntimeValue<'ctx>,
    first: RuntimeValue<'ctx>,
    second: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(
        state,
        "pyib_numpy_swapaxes",
        &[
            source.payload().into(), source.tag().into(),
            first.payload().into(), first.tag().into(),
            second.payload().into(), second.tag().into(),
        ],
        "numpy_swapaxes",
    )?;
    Ok(array_value(state, id))
}

/// `np.swapaxes(a, axis1, axis2)`: a view.
fn emit_np_swapaxes<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_swapaxes(state, args[0].runtime, args[1].runtime, args[2].runtime)
}

/// `np.expand_dims(a, axis)`: a view with length-one axes inserted.
fn emit_np_expand_dims<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let axis = numpy_required(state, args, names, "expand_dims", "axis", 1)?;
    emit_axis_view(state, "pyib_numpy_expand_dims", args[0].runtime, axis)
}

/// `np.squeeze(a, axis=None)`: a view without length-one axes.
fn emit_np_squeeze<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let axis = numpy_optional(state, args, names, "axis", Some(1), none)?;
    emit_axis_view(state, "pyib_numpy_squeeze", args[0].runtime, axis)
}

/// `np.broadcast_to(a, shape)`: see `pyib_numpy_broadcast_to`, which copies.
fn emit_np_broadcast_to<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let shape = numpy_required(state, args, names, "broadcast_to", "shape", 1)?;
    emit_axis_view(state, "pyib_numpy_broadcast_to", args[0].runtime, shape)
}

/// A runtime entry taking an operand and one more argument, returning an array.
fn emit_axis_view<'ctx>(
    state: &mut CompilerState<'ctx>,
    entry: &str,
    source: RuntimeValue<'ctx>,
    argument: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(
        state,
        entry,
        &[source.payload().into(), source.tag().into(), argument.payload().into(), argument.tag().into()],
        "numpy_axis_view",
    )?;
    Ok(array_value(state, id))
}

/// `np.isclose(a, b, rtol=1e-05, atol=1e-08, equal_nan=False)` (a bool array)
/// and, with ALL, `np.allclose` (a Python bool).
fn emit_np_isclose<'ctx, const ALL: bool>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let rtol_default = RuntimeValue::new(state.f64_type.const_float(1e-5), tag_const(state, TAG_FLOAT));
    let atol_default = RuntimeValue::new(state.f64_type.const_float(1e-8), tag_const(state, TAG_FLOAT));
    let nan_default = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_BOOL));
    let rtol = numpy_optional(state, args, names, "rtol", Some(2), rtol_default)?;
    let atol = numpy_optional(state, args, names, "atol", Some(3), atol_default)?;
    let equal_nan = numpy_optional(state, args, names, "equal_nan", Some(4), nan_default)?;
    let (a, b) = (args[0].runtime, args[1].runtime);
    let value = call_array(
        state,
        "pyib_numpy_isclose",
        &[
            a.payload().into(), a.tag().into(),
            b.payload().into(), b.tag().into(),
            rtol.payload().into(), rtol.tag().into(),
            atol.payload().into(), atol.tag().into(),
            equal_nan.payload().into(), equal_nan.tag().into(),
            state.i32_type.const_int(ALL as u64, false).into(),
        ],
        if ALL { "numpy_allclose" } else { "numpy_isclose" },
    )?;
    Ok(if ALL { RuntimeValue::new(value, tag_const(state, TAG_BOOL)) } else { array_value(state, value) })
}

/// `~a`, `np.invert(a)`, `np.bitwise_not(a)`: see `pyib_numpy_invert`.
pub(crate) fn emit_array_invert<'ctx>(
    state: &mut CompilerState<'ctx>,
    operand: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(state, "pyib_numpy_invert", &[operand.payload().into(), operand.tag().into()],
        "numpy_invert")?;
    Ok(array_value(state, id))
}

fn emit_np_invert<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_array_invert(state, args[0].runtime)
}

/// `np.logical_and/or/xor(a, b)` (OP is the bitwise operator code applied to
/// both operands' truth).
fn emit_np_logical<'ctx, const OP: u64>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let (a, b) = (args[0].runtime, args[1].runtime);
    let id = call_array(state, "pyib_numpy_logical", &[
        a.payload().into(), a.tag().into(), b.payload().into(), b.tag().into(),
        state.i32_type.const_int(OP, false).into(),
    ], "numpy_logical")?;
    Ok(array_value(state, id))
}

/// `np.logical_not(a)`: the truth of each element, inverted -- `a == False`
/// once a is bool, which is what `logical_xor(a, True)` computes.
fn emit_np_logical_not<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let a = args[0].runtime;
    let truth = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL));
    let id = call_array(state, "pyib_numpy_logical", &[
        a.payload().into(), a.tag().into(), truth.payload().into(), truth.tag().into(),
        state.i32_type.const_int(17, false).into(),
    ], "numpy_logical_not")?;
    Ok(array_value(state, id))
}

/// `np.split(a, indices_or_sections, axis=0)`: a list of views.
fn emit_np_split<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() - names.len() < 2 {
        return Err("numpy: split() takes the array and indices_or_sections positionally".to_owned());
    }
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let axis = numpy_optional(state, args, names, "axis", Some(2), zero)?;
    let (source, sections) = (args[0].runtime, args[1].runtime);
    let list = call_array(
        state,
        "pyib_numpy_split",
        &[
            source.payload().into(), source.tag().into(),
            sections.payload().into(), sections.tag().into(),
            axis.payload().into(), axis.tag().into(),
        ],
        "numpy_split",
    )?;
    Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
}

/// `np.var(a, axis=None, ddof=0, keepdims=False)`; `dtype`, `out`, `where`
/// and `mean` are not accepted.
fn emit_np_var<'ctx, const STD: bool>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() - names.len() > 2 {
        return Err(format!("numpy: np.{} takes the array and an axis positionally; pass ddof and keepdims by name",
            if STD { "std" } else { "var" }));
    }
    let none = numpy_none(state);
    let axis = numpy_optional(state, args, names, "axis", Some(1), none)?;
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let ddof = numpy_optional(state, args, names, "ddof", None, zero)?;
    let no = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_BOOL));
    let keepdims = numpy_optional(state, args, names, "keepdims", None, no)?;
    let a = args[0].runtime;
    let result = call_array(
        state,
        if STD { "pyib_numpy_std" } else { "pyib_numpy_var" },
        &[
            a.payload().into(),
            a.tag().into(),
            axis.payload().into(),
            axis.tag().into(),
            ddof.payload().into(),
            ddof.tag().into(),
            keepdims.payload().into(),
            keepdims.tag().into(),
        ],
        "numpy_var",
    )?;
    Ok(array_value(state, result))
}

fn emit_np_binary<'ctx, const OP: u64>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let out = numpy_optional(state, args, names, "out", Some(2), none)?;
    let yes = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL));
    let mask = numpy_optional(state, args, names, "where", None, yes)?;
    let a = args[0].runtime;
    let b = args[1].runtime;
    let result = call_array(
        state,
        "pyib_numpy_binary",
        &[
            a.payload().into(),
            a.tag().into(),
            b.payload().into(),
            b.tag().into(),
            state.i32_type.const_int(OP, false).into(),
            out.payload().into(),
            out.tag().into(),
            mask.payload().into(),
            mask.tag().into(),
        ],
        "numpy_binary",
    )?;
    Ok(array_value(state, result))
}

fn emit_np_unary<'ctx, const OP: u64>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let out = numpy_optional(state, args, names, "out", Some(1), none)?;
    let yes = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL));
    let mask = numpy_optional(state, args, names, "where", None, yes)?;
    let arg = args[0].runtime;
    let id = call_array(
        state,
        "pyib_numpy_unary",
        &[
            arg.payload().into(),
            arg.tag().into(),
            state.i32_type.const_int(OP, false).into(),
            out.payload().into(),
            out.tag().into(),
            mask.payload().into(),
            mask.tag().into(),
        ],
        "numpy_unary",
    )?;
    Ok(array_value(state, id))
}

/// The binary op codes, matching `PYIB_OP_*` in runtime/arrays.h.
fn binary_op_code(symbol: &str) -> Option<u64> {
    Some(match symbol {
        "+" => 0,
        "-" => 1,
        "*" => 2,
        "/" => 3,
        "//" => 4,
        "**" => 5,
        "%" => 14,
        "&" => 15,
        "|" => 16,
        "^" => 17,
        "==" => 6,
        "!=" => 7,
        "<" => 8,
        "<=" => 9,
        ">" => 10,
        ">=" => 11,
        _ => return None,
    })
}

/// Wrap a scalar operand in a one-element array so the runtime's broadcasting
/// handles it.
///
/// `a * 2` is not a special case in numpy -- a scalar *is* a shape-() operand
/// that broadcasts -- so making one here means `pyib_array_binop` needs no
/// scalar path, and the dtype promotion that decides `np.arange(3) * 2` stays
/// int64 while `np.arange(3) * 2.0` becomes float64 happens in exactly one
/// place. The dtype comes from the operand's static tag, for the reason the
/// module header gives: by the time the value reaches C it is a double either
/// way.
fn scalar_as_array<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    tag: Tag,
) -> Result<FloatValue<'ctx>, String> {
    let dtype = if tag == Tag::Int {
        DTYPE_I64
    } else if tag == Tag::Bool {
        DTYPE_BOOL
    } else {
        DTYPE_F64
    };
    let one = state.f64_type.const_float(1.0);
    let zero = state.f64_type.const_float(0.0);
    let id = call_array(
        state,
        "pyib_array_new",
        &[
            state.i32_type.const_int(dtype, false).into(),
            state.i32_type.const_int(0, false).into(),
            one.into(),
            zero.into(),
        ],
        "scalar_array",
    )?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_array_set"),
            &[id.into(), zero.into(), value.payload().into()],
            "scalar_store",
        )
        .map_err(builder_error)?;
    Ok(id)
}

/// A proven single-use `(array * Python float) + array` expression.
pub(crate) fn emit_array_scale_add<'ctx>(
    state: &mut CompilerState<'ctx>,
    array: RuntimeValue<'ctx>,
    scale: RuntimeValue<'ctx>,
    addend: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(state, "pyib_array_scale_add",
        &[array.payload().into(), scale.payload().into(), addend.payload().into()],
        "array_scale_add")?;
    Ok(array_value(state, id))
}

/// `float(a[i])` / `int(a[i])` with no NumPy scalar in between; the plan is
/// `ir::numpy_fusion::ElementNumber`. The index is wrapped and bounds-checked
/// exactly as `emit_array_subscript` does it, the runtime read refuses what
/// the unfused conversion would refuse (a row of a 2-D array, an int64 above
/// 2^53), and the conversion itself is the ordinary one applied to a float.
pub(crate) fn emit_array_element_number<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    array: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
    want_int: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let instruction = placeholder_instruction("BINARY_SUBSCR", 0);
    let id = array.payload();
    let position = emit_array_index(state, unit, &instruction, id, index.payload())?;
    let position_f64 = state
        .builder
        .build_signed_int_to_float(position, state.f64_type, "array_element_index")
        .map_err(builder_error)?;
    let element = call_number(state, "pyib_array_element_number",
        &[id.into(), position_f64.into()], "array_element")?;
    let float_tag = tag_const(state, TAG_FLOAT);
    let converted = emit_numeric_conversion(state, unit, &instruction, StackValueInfo {
        runtime: RuntimeValue::new(element, float_tag),
        known_string_id: None,
        known_tag: Some(TAG_FLOAT),
        known_argparser_id: None,
        known_global_name: None,
    }, want_int)?;
    Ok(RuntimeValue::new(converted, tag_const(state, if want_int { TAG_INT } else { TAG_FLOAT })))
}

/// `w[:, a:b]`: a NumPy basic index with at least one slice, as a view. Three
/// tagged values per axis go to the runtime in stack arrays, with the
/// container's runtime tag -- a `load_file` dict value is untyped here and is
/// checked there. See `ir::Inst::IndexTuple` for the layout.
pub(crate) fn emit_array_index_parts<'ctx>(
    state: &mut CompilerState<'ctx>,
    container: RuntimeValue<'ctx>,
    items: &[RuntimeValue<'ctx>],
    kinds: &[u8],
) -> Result<RuntimeValue<'ctx>, String> {
    let count = kinds.len() as u32;
    let i8_type = state.context.i8_type();
    let flags = entry_alloca(state, i8_type.array_type(count.max(1)), "index_slices")?;
    let values = entry_alloca(state, state.f64_type.array_type((count * 3).max(1)), "index_values")?;
    let tags = entry_alloca(state, state.i32_type.array_type((count * 3).max(1)), "index_tags")?;
    for (axis, kind) in kinds.iter().enumerate() {
        let at = state.i32_type.const_int(axis as u64, false);
        let flag = unsafe {
            state.builder.build_in_bounds_gep(i8_type, flags, &[at], "index_slice_ptr")
                .map_err(builder_error)?
        };
        state.builder.build_store(flag, i8_type.const_int(u64::from(*kind), false))
            .map_err(builder_error)?;
    }
    for (position, item) in items.iter().enumerate() {
        let at = state.i32_type.const_int(position as u64, false);
        let value = unsafe {
            state.builder.build_in_bounds_gep(state.f64_type, values, &[at], "index_value_ptr")
                .map_err(builder_error)?
        };
        state.builder.build_store(value, item.payload()).map_err(builder_error)?;
        let tag = unsafe {
            state.builder.build_in_bounds_gep(state.i32_type, tags, &[at], "index_tag_ptr")
                .map_err(builder_error)?
        };
        state.builder.build_store(tag, item.tag()).map_err(builder_error)?;
    }
    let id = call_array(state, "pyib_numpy_index_parts", &[
        container.payload().into(),
        container.tag().into(),
        state.i32_type.const_int(u64::from(count), false).into(),
        flags.into(),
        values.into(),
        tags.into(),
    ], "array_index_parts")?;
    Ok(array_value(state, id))
}

/// `a + b` and friends, where at least one side is an array.
/// Returns None for operators handled by the ordinary diagnostic path.
/// `a op= b` with `a` an array: the ufunc writes into `a` (`np.subtract(a, b,
/// out=a)`), so every alias of `a` sees it and NumPy's same-kind casting rule
/// for the output applies. The result is `a` itself.
pub(crate) fn emit_array_inplace<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let Some(code) = binary_op_code(symbol.trim_end_matches('=')) else {
        return Ok(None);
    };
    // An ndarray comes back as itself, updated in place; a NumPy scalar is
    // immutable and comes back as a fresh value (`pyib_numpy_inplace`).
    let result = call_array(state, "pyib_numpy_inplace", &[
        lhs.payload().into(), lhs.tag().into(), rhs.payload().into(), rhs.tag().into(),
        state.i32_type.const_int(code, false).into(),
    ], "array_inplace")?;
    Ok(Some(array_value(state, result)))
}

pub(crate) fn emit_array_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: (RuntimeValue<'ctx>, Tag),
    rhs: (RuntimeValue<'ctx>, Tag),
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    if symbol == "@" {
        let none = numpy_none(state);
        let rule = numpy_casting_rule(state)?;
        return emit_matmul(state, lhs.0, rhs.0, none, none, rule).map(Some);
    }
    let Some(code) = binary_op_code(symbol) else {
        return Ok(None);
    };
    let (left_value, mut left_tag) = lhs;
    let (right_value, mut right_tag) = rhs;
    // An int that might be a bigint (`step + 1`): an int to the array
    // arithmetic, with a bigint refused at run time rather than read as one.
    for (value, tag) in [(left_value, &mut left_tag), (right_value, &mut right_tag)] {
        if *tag == Tag::Integer {
            super::ir_codegen::refuse_bigint(state, value, "array arithmetic")?;
            *tag = Tag::Int;
        }
    }

    if (left_tag == Tag::Array) != (right_tag == Tag::Array) {
        let (array, scalar, scalar_tag, scalar_left) = if left_tag == Tag::Array {
            (left_value, right_value, right_tag, false)
        } else {
            (right_value, left_value, left_tag, true)
        };
        if scalar_tag.is_number() || scalar_tag == Tag::Bool {
            let id = call_array(
                state,
                "pyib_numpy_binop_scalar",
                &[
                    array.payload().into(),
                    scalar.payload().into(),
                    scalar.tag().into(),
                    state.i32_type.const_int(code, false).into(),
                    state
                        .context
                        .bool_type()
                        .const_int(scalar_left as u64, false)
                        .into(),
                ],
                "numpy_binop_scalar",
            )?;
            return Ok(Some(array_value(state, id)));
        }
    }
    // A non-array operand has to be a number: `[1, 2] * arr` is not something
    // numpy would broadcast either, and refusing by name beats guessing.
    let left = if left_tag == Tag::Array {
        left_value.payload()
    } else if left_tag.is_number() || left_tag == Tag::Bool {
        scalar_as_array(state, left_value, left_tag)?
    } else {
        return Ok(None);
    };
    let right = if right_tag == Tag::Array {
        right_value.payload()
    } else if right_tag.is_number() || right_tag == Tag::Bool {
        scalar_as_array(state, right_value, right_tag)?
    } else {
        return Ok(None);
    };

    let id = call_array(
        state,
        "pyib_array_binop",
        &[
            left.into(),
            right.into(),
            state.i32_type.const_int(code, false).into(),
        ],
        "array_binop",
    )?;
    Ok(Some(array_value(state, id)))
}

/// `abs(x)` where `x` is or may be an array: `np.absolute` on the array,
/// `scalar` (already computed for the non-array case) otherwise. `known`
/// says the compiler proved an array, so no runtime test is needed.
pub(crate) fn emit_array_abs<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    scalar: RuntimeValue<'ctx>,
    known: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let absolute = |state: &mut CompilerState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let none = numpy_none(state);
        let yes = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL));
        let id = call_array(state, "pyib_numpy_unary", &[
            value.payload().into(), value.tag().into(),
            state.i32_type.const_int(UNARY_ABS, false).into(),
            none.payload().into(), none.tag().into(), yes.payload().into(), yes.tag().into(),
        ], "array_abs")?;
        Ok(array_value(state, id))
    };
    if known {
        return absolute(state);
    }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("abs outside a function")?;
    let scalar_end = state.builder.get_insert_block().ok_or("no block for abs")?;
    let array_bb = state.context.append_basic_block(function, "abs_array");
    let merge_bb = state.context.append_basic_block(function, "abs_merge");
    let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ, value.tag(),
        tag_const(state, TAG_ARRAY), "abs_is_array").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_array, array_bb, merge_bb).map_err(builder_error)?;
    state.builder.position_at_end(array_bb);
    let array = absolute(state)?;
    let array_end = state.builder.get_insert_block().ok_or("no block after array abs")?;
    state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
    state.builder.position_at_end(merge_bb);
    let payload = state.builder.build_phi(state.f64_type, "abs_value").map_err(builder_error)?;
    payload.add_incoming(&[(&array.payload(), array_end), (&scalar.payload(), scalar_end)]);
    let tag = state.builder.build_phi(state.i32_type, "abs_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&array.tag(), array_end), (&scalar.tag(), scalar_end)]);
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value()))
}

/// Whether an infix operator has an elementwise array form.
pub(crate) fn has_array_operator(symbol: &str) -> bool {
    symbol == "@" || binary_op_code(symbol).is_some()
}

/// `a op b` where at least one operand is an array at run time but neither is
/// statically known to be one -- a value read out of a dict from
/// `safetensors.numpy.load_file`, say. The operands go to the same runtime
/// entry `np.add` and friends use, which dispatches on their actual tags, so
/// the result is what the typed path computes for the same values.
pub(crate) fn emit_runtime_array_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    if symbol == "@" {
        let rule = numpy_casting_rule(state)?;
        return emit_matmul(state, lhs, rhs, none, none, rule);
    }
    let code = binary_op_code(symbol).ok_or_else(|| format!("no array form for {symbol}"))?;
    let yes = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL));
    let result = call_array(state, "pyib_numpy_binary", &[
        lhs.payload().into(), lhs.tag().into(), rhs.payload().into(), rhs.tag().into(),
        state.i32_type.const_int(code, false).into(),
        none.payload().into(), none.tag().into(), yes.payload().into(), yes.tag().into(),
    ], "untyped_array_binop")?;
    Ok(array_value(state, result))
}

/// An array attribute (`.T`, `.shape`, `.dtype`, ...) read off a receiver the
/// compiler could not type. Arrays take `emit_array_attribute`; anything else
/// takes the instance path when the program has classes, and otherwise stops
/// with a message naming the attribute rather than reading the object tables
/// with some other table's id.
pub(crate) fn emit_untyped_array_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    other: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("array attribute outside a function")?;
    let array_bb = state.context.append_basic_block(function, "untyped_attr_array");
    let other_bb = state.context.append_basic_block(function, "untyped_attr_other");
    let after_bb = state.context.append_basic_block(function, "untyped_attr_after");
    let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_ARRAY), "untyped_attr_is_array").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_array, array_bb, other_bb).map_err(builder_error)?;
    state.builder.position_at_end(array_bb);
    let array = emit_array_attribute(state, unit, name, receiver)?;
    let array_end = state.builder.get_insert_block().ok_or("no block after array attribute")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(other_bb);
    if !state.uses_objects() {
        emit_trap(state, &format!("pyib: '{name}' read on a value that is not an array"))?;
        state.builder.position_at_end(after_bb);
        return Ok(array);
    }
    let other = other(state, unit)?;
    let other_end = state.builder.get_insert_block().ok_or("no block after attribute")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let payload = state.builder.build_phi(state.f64_type, "untyped_attr_value").map_err(builder_error)?;
    payload.add_incoming(&[(&array.payload(), array_end), (&other.payload(), other_end)]);
    let tag = state.builder.build_phi(state.i32_type, "untyped_attr_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&array.tag(), array_end), (&other.tag(), other_end)]);
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value()))
}

/// `x[a:b]` on a value the compiler could not type, in a program with arrays --
/// a `load_file` dict value, say. Arrays take the array slice, which is a view;
/// anything else keeps the sequence path, which picks list, tuple, string or
/// bytes from the runtime tag itself. Without this branch an array reached the
/// list machinery and was sliced as a list row.
pub(crate) fn emit_untyped_slice<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    source: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("slice outside a function")?;
    let array_bb = state.context.append_basic_block(function, "untyped_slice_array");
    let other_bb = state.context.append_basic_block(function, "untyped_slice_other");
    let after_bb = state.context.append_basic_block(function, "untyped_slice_after");
    let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ, source.tag(),
        tag_const(state, TAG_ARRAY), "untyped_slice_is_array").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_array, array_bb, other_bb).map_err(builder_error)?;
    state.builder.position_at_end(array_bb);
    let array = emit_array_slice(state, unit, instruction, source, operands)?;
    let array_end = state.builder.get_insert_block().ok_or("no block after array slice")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(other_bb);
    let other = emit_list_slice_operands(state, unit, instruction, source, operands)?;
    let other_end = state.builder.get_insert_block().ok_or("no block after slice")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let payload = state.builder.build_phi(state.f64_type, "untyped_slice_value").map_err(builder_error)?;
    payload.add_incoming(&[(&array.payload(), array_end), (&other.payload(), other_end)]);
    let tag = state.builder.build_phi(state.i32_type, "untyped_slice_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&array.tag(), array_end), (&other.tag(), other_end)]);
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value()))
}

pub(crate) fn emit_numpy_dtype_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    let kind = emit_numpy_dtype_attribute(state, name, receiver)?;
    let result = emit_numpy_scalar_call(state, instruction, kind, &args, &[])?;
    push_value(state, unit, result)
}

pub(crate) fn emit_numpy_numeric_operand<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    if matches!(value.known_tag, Some(TAG_FLOAT | TAG_INT | TAG_BOOL)) {
        return Ok(value.runtime.payload());
    }
    call_number(
        state,
        "pyib_numpy_scalar_number",
        &[value.runtime.payload().into(), value.runtime.tag().into()],
        "numpy_numeric_operand",
    )
}
