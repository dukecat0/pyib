use super::*;

pub(crate) fn push_bool<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<(), String> {
    push_value(
        state,
        unit,
        RuntimeValue {
            value,
            tag: tag_const(state, TAG_BOOL),
        },
    )
}

pub(crate) fn push_value<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let known_string_id = if is_const_string_tag(state, value.tag) {
        const_string_id(state, value.value)
    } else {
        None
    };
    let known_tag = value.tag.get_zero_extended_constant();
    let known_argparser_id = if known_tag == Some(TAG_ARGPARSER) {
        value.value.get_constant().map(|(raw, _)| raw as usize)
    } else {
        None
    };
    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: value,
            known_string_id,
            known_tag,
            known_argparser_id,
        },
    )
}

pub(crate) fn push_value_info<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value_info: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let value = value_info.runtime;
    let sp = state
        .builder
        .build_load(state.i32_type, unit.sp_ptr, "sp")
        .map_err(builder_error)?
        .into_int_value();
    let zero = state.i32_type.const_zero();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.stack_type, unit.stack_ptr, &[zero, sp], "push_slot")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(slot, value.value)
        .map_err(builder_error)?;
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.tag_stack_type,
                unit.tag_stack_ptr,
                &[zero, sp],
                "push_tag_slot",
            )
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(tag_slot, value.tag)
        .map_err(builder_error)?;
    let next_sp = state
        .builder
        .build_int_add(sp, state.i32_type.const_int(1, false), "sp_inc")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.sp_ptr, next_sp)
        .map_err(builder_error)?;
    unit.known_string_stack.push(value_info.known_string_id);
    unit.known_tag_stack.push(value_info.known_tag);
    unit.known_argparser_id_stack.push(value_info.known_argparser_id);
    unit.none_stack.push(false);
    unit.known_slice_stack.push(None);
    Ok(())
}

pub(crate) fn emit_swap<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let depth = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .filter(|value| *value >= 2)
        .ok_or_else(|| error_at(instruction, "SWAP has an invalid depth"))?;
    let mut items = Vec::with_capacity(depth);
    for _ in 0..depth {
        items.push(pop_value_info(state, unit)?);
    }
    items.swap(0, depth - 1);
    for item in items.into_iter().rev() {
        push_value_info(state, unit, item)?;
    }
    Ok(())
}

pub(crate) fn pop_value<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(pop_value_info(state, unit)?.runtime)
}

pub(crate) fn pop_value_info<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<StackValueInfo<'ctx>, String> {
    let known_string_id = unit.known_string_stack.pop().flatten();
    let known_tag = unit.known_tag_stack.pop().flatten();
    let known_argparser_id = unit.known_argparser_id_stack.pop().flatten();
    let _ = unit.none_stack.pop();
    let _ = unit.known_slice_stack.pop();
    let sp = state
        .builder
        .build_load(state.i32_type, unit.sp_ptr, "sp")
        .map_err(builder_error)?
        .into_int_value();
    let next_sp = state
        .builder
        .build_int_sub(sp, state.i32_type.const_int(1, false), "sp_dec")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.sp_ptr, next_sp)
        .map_err(builder_error)?;
    let zero = state.i32_type.const_zero();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.stack_type,
                unit.stack_ptr,
                &[zero, next_sp],
                "pop_slot",
            )
            .map_err(builder_error)?
    };
    let value = state
        .builder
        .build_load(state.f64_type, slot, "pop_val")
        .map_err(builder_error)?
        .into_float_value();
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.tag_stack_type,
                unit.tag_stack_ptr,
                &[zero, next_sp],
                "pop_tag_slot",
            )
            .map_err(builder_error)?
    };
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "pop_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(StackValueInfo {
        runtime: RuntimeValue { value, tag },
        known_string_id,
        known_tag,
        known_argparser_id,
    })
}
