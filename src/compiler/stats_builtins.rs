//! `statistics` emitters. Thin on purpose: the module's whole substance is
//! exact-rational arithmetic, which lives in runtime/stats.c so it can be
//! reasoned about (and fuzzed) as C rather than as builder calls. Each
//! function here checks nothing the registry has not already checked --
//! arity arrives pre-validated -- and hands the sequence payload across,
//! reading the result tag back through an out-slot where CPython's answer
//! can be an int or a float depending on the data.

use super::*;

/// The shared shape: one call, one sequence argument, tag through an
/// out-slot. `fmean`/`stdev`/`pstdev` need no slot -- they are always
/// floats -- but going through the same helper costs an alloca and keeps
/// six wrappers from being six copies of the same eight lines.
fn call_stats_with_tag<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    symbol: &str,
    extra: &[BasicMetadataValueEnum<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = state
        .builder
        .build_alloca(state.i32_type, "stats_tag")
        .map_err(builder_error)?;
    let mut params: Vec<BasicMetadataValueEnum<'ctx>> =
        vec![args[0].runtime.payload().into(), tag_slot.into()];
    params.extend_from_slice(extra);
    let v = state
        .builder
        .build_call(state.rt.get(symbol), &params, "stats_call")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{symbol} returned void"))?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "stats_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(v, tag))
}

pub(crate) fn call_stats_mean<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_stats_with_tag(state, args, "pyib_stats_mean", &[])
}

pub(crate) fn call_stats_fmean<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_stats_fmean"),
            &[args[0].runtime.payload().into()],
            "stats_fmean",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_stats_fmean returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_FLOAT)))
}

pub(crate) fn call_stats_median<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_stats_with_tag(
        state,
        args,
        "pyib_stats_median",
        &[state.i32_type.const_int(0, false).into()],
    )
}

pub(crate) fn call_stats_median_low<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_stats_with_tag(
        state,
        args,
        "pyib_stats_median",
        &[state.i32_type.const_int(1, false).into()],
    )
}

pub(crate) fn call_stats_median_high<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_stats_with_tag(
        state,
        args,
        "pyib_stats_median",
        &[state.i32_type.const_int(2, false).into()],
    )
}

pub(crate) fn call_stats_mode<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_stats_with_tag(state, args, "pyib_stats_mode", &[])
}

pub(crate) fn call_stats_variance<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_stats_with_tag(
        state,
        args,
        "pyib_stats_variance",
        &[state.context.bool_type().const_int(1, false).into()],
    )
}

pub(crate) fn call_stats_pvariance<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_stats_with_tag(
        state,
        args,
        "pyib_stats_variance",
        &[state.context.bool_type().const_int(0, false).into()],
    )
}

pub(crate) fn call_stats_stdev<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_stats_stdev"),
            &[
                args[0].runtime.payload().into(),
                state.context.bool_type().const_int(1, false).into(),
            ],
            "stats_stdev",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_stats_stdev returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_FLOAT)))
}

pub(crate) fn call_stats_pstdev<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_stats_stdev"),
            &[
                args[0].runtime.payload().into(),
                state.context.bool_type().const_int(0, false).into(),
            ],
            "stats_pstdev",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_stats_pstdev returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_FLOAT)))
}
