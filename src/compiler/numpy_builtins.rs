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
    state: &mut CompilerState<'ctx>, args: &[StackValueInfo<'ctx>], names: &[String],
    name: &str, position: Option<usize>, default: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let positional = args.len() - names.len();
    let by_position = position.filter(|index| *index < positional).map(|index| args[index].runtime);
    let by_name = names.iter().position(|key| key == name).map(|index| args[positional + index].runtime);
    if by_position.is_some() && by_name.is_some() {
        return Err(format!("numpy: multiple values for '{name}'"));
    }
    let _ = state;
    Ok(by_position.or(by_name).unwrap_or(default))
}

fn numpy_none<'ctx>(state: &mut CompilerState<'ctx>) -> RuntimeValue<'ctx> {
    RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_NONE))
}

fn emit_np_fill<'ctx>(state: &mut CompilerState<'ctx>, args: &[StackValueInfo<'ctx>],
                     names: &[String], fill: f64) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let dtype = numpy_optional(state, args, names, "dtype", Some(1), none)?;
    let shape = args[0].runtime;
    let id = call_array(state, "pyib_numpy_full", &[shape.payload().into(), shape.tag().into(),
        state.f64_type.const_float(fill).into(), dtype.payload().into(), dtype.tag().into()], "numpy_fill")?;
    Ok(array_value(state, id))
}

pub(crate) fn emit_np_zeros<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    emit_np_fill(state, args, names, 0.0)
}

pub(crate) fn emit_np_ones<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    emit_np_fill(state, args, names, 1.0)
}

/// `np.arange(stop)`, `np.arange(start, stop)`, `np.arange(start, stop, step)`.
///
/// The one-argument form starts at zero, which is `range`'s rule and numpy's.
pub(crate) fn emit_np_arange<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let zero = state.f64_type.const_float(0.0);
    let one = state.f64_type.const_float(1.0);
    let (start, stop) = if args.len() == 1 {
        (zero, args[0].runtime.payload())
    } else {
        (args[0].runtime.payload(), args[1].runtime.payload())
    };
    let step = if args.len() >= 3 { args[2].runtime.payload() } else { one };
    let dtype = if all_integers(args) { DTYPE_I64 } else { DTYPE_F64 };
    let id = call_array(
        state,
        "pyib_array_arange",
        &[
            start.into(),
            stop.into(),
            step.into(),
            dtype_const(state, dtype),
        ],
        "np_arange",
    )?;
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
        &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), count.into()],
        "np_linspace",
    )?;
    Ok(array_value(state, id))
}

/// Scalar/array-like construction and dtype selection live in the runtime.
pub(crate) fn emit_np_array<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    let none = numpy_none(state);
    let dtype = numpy_optional(state, args, names, "dtype", Some(1), none)?;
    let arg = args[0].runtime;
    let id = call_array(state, "pyib_numpy_array", &[arg.payload().into(), arg.tag().into(),
        dtype.payload().into(), dtype.tag().into()], "numpy_array")?;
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
        .build_call(state.rt.get("pyib_array_dtype"), &[id.into()], "array_dtype")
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

/// The tag a reduction's result wears, read from the array's dtype at runtime.
///
/// numpy's answer follows the dtype -- `np.arange(4).sum()` prints `6` and
/// `np.arange(4.0).sum()` prints `6.0` -- and pyib has one number type, so the
/// difference lives entirely in the tag. It cannot be decided here: the dtype
/// is a property of the array, and an array's dtype is not in the tag lattice.
/// So it is two `select`s over one load, which is also why the lattice row says
/// `Number` for these rather than picking a side.
///
/// `bool_is_int` is what separates the two reductions that exist: summing a
/// bool array gives an int in numpy (`np.array([True, True]).sum()` is 2),
/// while `min`/`max` give a bool back (`np.True_`, which prints `True`).
fn reduction_tag<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
    bool_is_int: bool,
) -> Result<IntValue<'ctx>, String> {
    let dtype = dtype_of(state, id)?;
    let is_double = dtype_is(state, dtype, DTYPE_F64, "array_dtype_is_double")?;
    let is_half = dtype_is(state, dtype, DTYPE_F16, "array_dtype_is_half")?;
    let is_float = state.builder.build_or(is_double, is_half, "array_dtype_is_float").map_err(builder_error)?;
    let integral = match bool_is_int {
        true => state.i32_type.const_int(TAG_INT, false),
        false => {
            let is_bool = dtype_is(state, dtype, DTYPE_BOOL, "array_dtype_is_bool")?;
            state
                .builder
                .build_select(
                    is_bool,
                    state.i32_type.const_int(TAG_BOOL, false),
                    state.i32_type.const_int(TAG_INT, false),
                    "array_reduce_integral_tag",
                )
                .map_err(builder_error)?
                .into_int_value()
        }
    };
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
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    let id = receiver.payload();
    let arity = |wanted: usize| -> Result<(), String> {
        match args.len() == wanted {
            true => Ok(()),
            false => Err(error_at(
                instruction,
                format!("ndarray.{name}() takes {wanted} argument(s), got {}", args.len()),
            )),
        }
    };

    let result = match name {
        // Reductions. `sum` of an empty array is 0 and `mean` of one is `nan`
        // with a RuntimeWarning on stderr, which is why the corpus keeps empty
        // arrays out of `mean` rather than reproducing numpy's warning
        // machinery -- see tests/numpy_arrays.py.
        "sum" | "mean" | "min" | "max" => {
            arity(0)?;
            let (value, tag) = match name {
                "sum" => (
                    call_number(state, "pyib_array_sum", &[id.into()], "array_sum")?,
                    reduction_tag(state, id, true)?,
                ),
                "mean" => (
                    call_number(state, "pyib_array_mean", &[id.into()], "array_mean")?,
                    tag_const(state, TAG_FLOAT),
                ),
                _ => {
                    let want_max = state.context.bool_type().const_int((name == "max") as u64, false);
                    (
                        call_number(
                            state,
                            "pyib_array_extreme",
                            &[id.into(), want_max.into()],
                            "array_extreme",
                        )?,
                        reduction_tag(state, id, false)?,
                    )
                }
            };
            RuntimeValue::new(value, tag)
        }
        // Whole-array predicates rather than reductions: the answer is a bool
        // for every dtype, so there is no dtype to read.
        "any" | "all" => {
            arity(0)?;
            let answer = state
                .builder
                .build_call(
                    state
                        .rt
                        .get(if name == "any" { "pyib_array_any" } else { "pyib_array_all" }),
                    &[id.into()],
                    "array_predicate",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| format!("pyib_array_{name} returned void"))?
                .into_int_value();
            let payload = state
                .builder
                .build_unsigned_int_to_float(answer, state.f64_type, "array_predicate_f64")
                .map_err(builder_error)?;
            RuntimeValue::new(payload, tag_const(state, TAG_BOOL))
        }
        "item" => {
            arity(0)?;
            let value = call_number(state, "pyib_array_item_value", &[id.into()], "array_item")?;
            RuntimeValue::new(value, reduction_tag(state, id, false)?)
        }
        "astype" => {
            arity(1)?;
            let dtype = args[0].runtime;
            let value = call_array(state, "pyib_numpy_array", &[id.into(), tag_const(state, TAG_ARRAY).into(),
                dtype.payload().into(), dtype.tag().into()], "array_astype")?;
            array_value(state, value)
        }
        "copy" => {
            arity(0)?;
            let copied = call_array(state, "pyib_array_copy", &[id.into()], "array_copy")?;
            array_value(state, copied)
        }
        // `a.reshape(n)` and `a.reshape(rows, columns)`. numpy also takes the
        // shape as a *tuple* -- `a.reshape((2, 3))` -- which is refused rather
        // than guessed: a tuple argument arrives as a list id, and reading it
        // back would mean a runtime unpack for a shape that is a compile-time
        // constant in every program worth compiling.
        "reshape" => {
            if args.is_empty() || args.len() > 2 {
                return Err(error_at(
                    instruction,
                    format!("ndarray.reshape() takes 1 or 2 arguments, got {}", args.len()),
                ));
            }
            if args.len() == 1 {
                let shape = args[0].runtime;
                let reshaped = call_array(state, "pyib_numpy_reshape", &[id.into(), shape.payload().into(), shape.tag().into()], "array_reshape_shape")?;
                let result = array_value(state, reshaped);
                return push_value(state, unit, result);
            }
            let ndim = state.i32_type.const_int(args.len() as u64, false);
            let columns = match args.len() {
                2 => args[1].runtime.payload(),
                _ => state.f64_type.const_float(0.0),
            };
            let reshaped = call_array(
                state,
                "pyib_array_reshape",
                &[id.into(), ndim.into(), args[0].runtime.payload().into(), columns.into()],
                "array_reshape",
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
        // A *tuple*, so it needs the list machinery: `(3,)` for a 1-D array,
        // trailing comma and all, and `(2, 3)` for a 2-D one. v0 has no arrays
        // past two dimensions (DESIGN.md, *Arrays*), so the second axis is one
        // conditional append rather than a loop.
        "shape" => {
            let tuple = RuntimeValue::new(allocate_list(state, unit)?, tag_const(state, TAG_TUPLE));
            let ndim = emit_ndim(state, id)?;
            let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function while reading a shape".to_owned())?;
            for axis in 0..2 {
                let present = state.builder.build_int_compare(inkwell::IntPredicate::SGT, ndim,
                    state.i32_type.const_int(axis, false), "array_shape_axis_present").map_err(builder_error)?;
                let axis_bb = state.context.append_basic_block(function, "array_shape_axis");
                let after_bb = state.context.append_basic_block(function, "array_shape_next");
                state.builder.build_conditional_branch(present, axis_bb, after_bb).map_err(builder_error)?;
                state.builder.position_at_end(axis_bb);
                let extent = emit_shape_at(state, id, axis)?;
                emit_list_append_value(state, unit, tuple, extent)?;
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
                state.builder.position_at_end(after_bb);
            }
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
        "size" => {
            let size = call_number(state, "pyib_array_size", &[id.into()], "array_size")?;
            Ok(RuntimeValue::new(size, tag_const(state, TAG_INT)))
        }
        // A *string*, which is what numpy prints (`float64`), and deliberately
        // not a dtype object: `a.dtype == np.float64` therefore does not
        // compare equal -- and does not quietly answer `False` either, because
        // `np.float64` is not a member numpy's registry here has, so naming it
        // is a compile error.
        "dtype" => {
            let dtype = dtype_of(state, id)?;
            let mut text = runtime_string_value(state, string_id(state, "float64")?)?.payload();
            for (code, name) in [(DTYPE_I64, "int64"), (DTYPE_BOOL, "bool"), (DTYPE_F16, "float16"), (DTYPE_I8, "int8")] {
                let candidate = runtime_string_value(state, string_id(state, name)?)?.payload();
                let matches = dtype_is(state, dtype, code, "array_dtype_matches")?;
                text = state.builder.build_select(matches, candidate, text, "array_dtype_text")
                    .map_err(builder_error)?.into_float_value();
            }
            Ok(RuntimeValue::new(text, tag_const(state, TAG_STRING)))
        }
        // A view, not a copy -- `runtime/arrays.c` returns a transposed
        // descriptor over the same buffer.
        "T" => {
            let transposed =
                call_array(state, "pyib_array_transpose", &[id.into()], "array_transpose")?;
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
    emit_index_bounds_check(
        state,
        unit,
        instruction,
        index,
        length,
        ARRAY_INDEX_MESSAGE,
    )?;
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
                 an array with a number or a slice".to_owned(),
            ))
        }
        Some(TAG_LIST) | Some(TAG_TUPLE) => {
            return Err(error_at(
                instruction,
                "fancy indexing is not supported: v0 indexes an array with a \
                 number or a slice".to_owned(),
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
    let bad_bb = state.context.append_basic_block(function, "array_index_bad_kind");
    let ok_bb = state.context.append_basic_block(function, "array_index_kind_ok");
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

/// `a[i]` -- an *element* of a 1-D array, a *row* of a 2-D one.
///
/// One syntax, two result types, and which one it is depends on the array's
/// `ndim`, which is a runtime fact: nothing in the tag lattice distinguishes a
/// 1-D array from a 2-D one. So the branch is emitted rather than decided, and
/// the value's tag comes off a phi -- `TAG_ARRAY` on the row edge, and on the
/// element edge whatever the dtype says, the same rule the reductions use.
pub(crate) fn emit_array_subscript<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    index: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    if index.known_tag == Some(TAG_TUPLE) {
        let id = call_array(state, "pyib_numpy_scalar_index", &[array.payload().into(),
            index.runtime.payload().into(), index.runtime.tag().into()], "numpy_scalar_index")?;
        return Ok(array_value(state, id));
    }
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
    let row_bb = state.context.append_basic_block(function, "array_index_row");
    let element_bb = state.context.append_basic_block(function, "array_index_element");
    let join_bb = state.context.append_basic_block(function, "array_index_done");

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
    let row_tag = tag_const(state, TAG_ARRAY);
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
        "pyib_array_get",
        &[id.into(), position_f64.into()],
        "array_get",
    )?;
    let element_tag = reduction_tag(state, id, false)?;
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
    let tag = state
        .builder
        .build_phi(state.i32_type, "array_index_tag")
        .map_err(builder_error)?;
    tag.add_incoming(&[(&row_tag, row_end), (&element_tag, element_end)]);
    Ok(RuntimeValue::new(
        payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value(),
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
    if index.known_tag == Some(TAG_TUPLE) {
        state.builder.build_call(state.rt.get("pyib_numpy_scalar_set"), &[array.payload().into(),
            index.runtime.payload().into(), index.runtime.tag().into(), value.payload().into(), value.tag().into()],
            "numpy_scalar_set").map_err(builder_error)?;
        return Ok(());
    }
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
            state.rt.get("pyib_array_set"),
            &[id.into(), position_f64.into(), value.payload().into()],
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
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    array: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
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
    let bad_bb = state.context.append_basic_block(function, "array_slice_bad_step");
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
    let stop = pick(state, end_omitted, length, operands.end_val, "array_slice_stop")?;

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

pub(crate) fn numpy_members() -> Vec<super::stdlib::StdlibMember> {
    use super::stdlib::{function, Arity};
    let mut members = vec![
        function("array", Arity::Between(1, 2), TAG_ARRAY, emit_np_array).keywords(&["dtype"]).with_lists(),
        function("zeros", Arity::Between(1, 2), TAG_ARRAY, emit_np_zeros).keywords(&["dtype"]).with_lists(),
        function("ones", Arity::Between(1, 2), TAG_ARRAY, emit_np_ones).keywords(&["dtype"]).with_lists(),
        function("arange", Arity::Between(1, 3), TAG_ARRAY, emit_np_arange),
        function("linspace", Arity::Between(2, 3), TAG_ARRAY, emit_np_linspace),
    ];
    members.extend(UNARY_UFUNCS.iter().map(|op|
        function(op.name, Arity::Between(1, 2), TAG_ARRAY, op.emit).keywords(&["out", "where"]).with_lists()));
    members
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
    let id = call_array(state, "pyib_numpy_unary", &[arg.payload().into(), arg.tag().into(),
        state.i32_type.const_int(OP, false).into(), out.payload().into(), out.tag().into(),
        mask.payload().into(), mask.tag().into()], "numpy_unary")?;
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
    let dtype = if tag == Tag::Int { DTYPE_I64 } else if tag == Tag::Bool { DTYPE_BOOL } else { DTYPE_F64 };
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

/// `a + b` and friends, where at least one side is an array.
///
/// `None` for an operator arrays do not have, which leaves the caller to emit
/// its ordinary path and fail there with the message it would have given --
/// rather than this inventing one for an operator it does not recognise.
pub(crate) fn emit_array_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: (RuntimeValue<'ctx>, Tag),
    rhs: (RuntimeValue<'ctx>, Tag),
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let Some(code) = binary_op_code(symbol) else {
        return Ok(None);
    };
    let (left_value, left_tag) = lhs;
    let (right_value, right_tag) = rhs;

    if (left_tag == Tag::Array) != (right_tag == Tag::Array) {
        let (array, scalar, scalar_tag, scalar_left) = if left_tag == Tag::Array {
            (left_value, right_value, right_tag, false)
        } else { (right_value, left_value, left_tag, true) };
        if scalar_tag.is_number() || scalar_tag == Tag::Bool {
            let id = call_array(state, "pyib_numpy_binop_scalar", &[array.payload().into(), scalar.payload().into(),
                scalar.tag().into(), state.i32_type.const_int(code, false).into(),
                state.context.bool_type().const_int(scalar_left as u64, false).into()], "numpy_binop_scalar")?;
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
