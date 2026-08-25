use super::*;

pub(crate) fn emit_random_seed<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() > 1 {
        return Err(format!("seed() takes at most 1 argument, got {}", args.len()));
    }
    if args.is_empty() {
        let zero = state.f64_type.const_float(0.0);
        let none_tag = tag_const(state, TAG_NONE);
        state
            .builder
            .build_call(
                state.rt.get("pyib_random_seed"),
                &[zero.into(), none_tag.into(), state.i32_type.const_int(0, false).into()],
                "random_seed",
            )
            .map_err(builder_error)?;
    } else {
        state
            .builder
            .build_call(
                state.rt.get("pyib_random_seed"),
                &[
                    args[0].runtime.payload().into(),
                    args[0].runtime.tag().into(),
                    state.i32_type.const_int(1, false).into(),
                ],
                "random_seed",
            )
            .map_err(builder_error)?;
    }
    Ok(none_value(state))
}

pub(crate) fn emit_random_random<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if !args.is_empty() {
        return Err(format!("random() takes no arguments, got {}", args.len()));
    }
    let v = state
        .builder
        .build_call(state.rt.get("pyib_random_random"), &[], "random_random")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_random_random returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_FLOAT)))
}

pub(crate) fn emit_random_uniform<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() != 2 {
        return Err(format!("uniform() takes exactly 2 arguments, got {}", args.len()));
    }
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_random_uniform"),
            &[args[0].runtime.payload().into(), args[1].runtime.payload().into()],
            "random_uniform",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_random_uniform returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_FLOAT)))
}

pub(crate) fn emit_random_randint<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() != 2 {
        return Err(format!("randint() takes exactly 2 arguments, got {}", args.len()));
    }
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_random_randint"),
            &[
                args[0].runtime.payload().into(),
                args[0].runtime.tag().into(),
                args[1].runtime.payload().into(),
                args[1].runtime.tag().into(),
            ],
            "random_randint",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_random_randint returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_random_randrange<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.is_empty() || args.len() > 3 {
        return Err(format!("randrange() takes 1 to 3 arguments, got {}", args.len()));
    }
    let start = args[0].runtime.payload();
    let stop = if args.len() >= 2 {
        args[1].runtime.payload()
    } else {
        state.f64_type.const_float(0.0)
    };
    let step = if args.len() == 3 {
        args[2].runtime.payload()
    } else {
        state.f64_type.const_float(1.0)
    };
    let has_stop = state.i32_type.const_int((args.len() >= 2) as u64, false);
    let has_step = state.i32_type.const_int((args.len() == 3) as u64, false);
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_random_randrange"),
            &[
                start.into(),
                stop.into(),
                step.into(),
                has_stop.into(),
                has_step.into(),
            ],
            "random_randrange",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_random_randrange returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_random_choice<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() != 1 {
        return Err(format!("choice() takes exactly 1 argument, got {}", args.len()));
    }
    let tag_slot = state
        .builder
        .build_alloca(state.i32_type, "choice_tag")
        .map_err(builder_error)?;
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_random_choice"),
            &[args[0].runtime.payload().into(), tag_slot.into()],
            "random_choice",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_random_choice returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "choice_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(v, tag))
}

pub(crate) fn emit_random_shuffle<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() != 1 {
        return Err(format!("shuffle() takes exactly 1 argument, got {}", args.len()));
    }
    state
        .builder
        .build_call(
            state.rt.get("pyib_random_shuffle"),
            &[args[0].runtime.payload().into()],
            "random_shuffle",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_random_sample<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() != 2 {
        return Err(format!("sample() takes exactly 2 arguments, got {}", args.len()));
    }
    // k is int
    let k = state
        .builder
        .build_float_to_signed_int(args[1].runtime.payload(), state.i32_type, "sample_k")
        .map_err(builder_error)?;
    let v = state
        .builder
        .build_call(
            state.rt.get("pyib_random_sample"),
            &[args[0].runtime.payload().into(), k.into()],
            "random_sample",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_random_sample returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_LIST)))
}

pub(crate) fn emit_random_getrandbits<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() != 1 {
        return Err(format!("getrandbits() takes exactly 1 argument, got {}", args.len()));
    }
    let k = state
        .builder
        .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "randbits_k")
        .map_err(builder_error)?;
    let v = state
        .builder
        .build_call(state.rt.get("pyib_random_getrandbits"), &[k.into()], "random_getrandbits")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_random_getrandbits returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(v, tag_const(state, TAG_INT)))
}
