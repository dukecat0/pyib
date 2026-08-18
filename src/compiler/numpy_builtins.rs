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

/// `np.zeros(n)`.
pub(crate) fn emit_np_zeros<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(state, "pyib_array_zeros", &[args[0].runtime.payload().into()], "np_zeros")?;
    Ok(array_value(state, id))
}

/// `np.ones(n)`.
pub(crate) fn emit_np_ones<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(state, "pyib_array_ones", &[args[0].runtime.payload().into()], "np_ones")?;
    Ok(array_value(state, id))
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

/// `np.array(xs)`, from a pyib list.
///
/// The dtype is the list's: all-int gives int64, anything else float64, which
/// is numpy's rule for a Python list of numbers. That decision cannot be taken
/// here -- the elements are only known at runtime -- so it is taken in C by
/// `pyib_array_from_list`, which walks the tags it was handed.
pub(crate) fn emit_np_array<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(
        state,
        "pyib_array_from_list",
        &[args[0].runtime.payload().into()],
        "np_array",
    )?;
    Ok(array_value(state, id))
}

/// The float ufuncs: one runtime op code each, all giving float64.
fn emit_unary<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    op: u64,
    label: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_array(
        state,
        "pyib_array_unary",
        &[args[0].runtime.payload().into(), state.i32_type.const_int(op, false).into()],
        label,
    )?;
    Ok(array_value(state, id))
}

/// The unary op codes, matching `PYIB_UNARY_*` in runtime/arrays.h.
const UNARY_ABS: u64 = 1;
const UNARY_SQRT: u64 = 2;
const UNARY_EXP: u64 = 3;

pub(crate) fn emit_np_sqrt<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_unary(state, args, UNARY_SQRT, "np_sqrt")
}

pub(crate) fn emit_np_exp<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_unary(state, args, UNARY_EXP, "np_exp")
}

pub(crate) fn emit_np_abs<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_unary(state, args, UNARY_ABS, "np_abs")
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
    let dtype = if tag == Tag::Int { DTYPE_I64 } else { DTYPE_F64 };
    let one = state.f64_type.const_float(1.0);
    let zero = state.f64_type.const_float(0.0);
    let id = call_array(
        state,
        "pyib_array_new",
        &[
            state.i32_type.const_int(dtype, false).into(),
            state.i32_type.const_int(1, false).into(),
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
