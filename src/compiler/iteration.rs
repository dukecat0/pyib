use super::*;

pub(crate) fn emit_get_iter<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let iterable = pop_value_info(state, unit)?;
    let for_iter_offset = *unit
        .get_iter_to_for_iter
        .get(&instruction.offset)
        .ok_or_else(|| error_at(instruction, "GET_ITER is not followed by FOR_ITER"))?;
    let is_known_range = unit.range_for_iters.contains(&for_iter_offset)
        || known_or_const_tag(iterable, TAG_RANGE);

    let current_ptr = state
        .builder
        .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_current"))
        .map_err(builder_error)?;
    let end_ptr = state
        .builder
        .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_end"))
        .map_err(builder_error)?;
    let step_ptr = state
        .builder
        .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_step"))
        .map_err(builder_error)?;

    let (start_value, end_value, step_value) = if is_known_range {
        if let Some((start, stop, step)) = unit.range_args.take() {
            (start, stop, step)
        } else {
            (
                state.f64_type.const_float(0.0),
                iterable.runtime.value,
                state.f64_type.const_float(1.0),
            )
        }
    } else if state.uses_list || state.uses_dict {
        // Runtime dispatch on the iterable's tag: a sequence ends at its
        // length, a dict ends at its key count, and anything else falls back
        // to treating the raw value as a range whose tag wasn't known at
        // compile time (a range not recognised by the specializer still
        // stores its stop bound directly, as `is_known_range` does above).
        // Each length read is only emitted when the corresponding table
        // exists (`uses_list`/`uses_dict`), so a program that never builds
        // the other kind never touches its dummy globals.
        let mut end = iterable.runtime.value;
        if state.uses_list {
            let list_len = emit_list_length(state, unit, iterable.runtime)?;
            let list_len_f64 = state
                .builder
                .build_unsigned_int_to_float(list_len, state.f64_type, "list_iter_len_f64")
                .map_err(builder_error)?;
            let is_list = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    iterable.runtime.tag,
                    tag_const(state, TAG_LIST),
                    "iterable_is_list",
                )
                .map_err(builder_error)?;
            let is_tuple = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    iterable.runtime.tag,
                    tag_const(state, TAG_TUPLE),
                    "iterable_is_tuple",
                )
                .map_err(builder_error)?;
            let is_sequence = state
                .builder
                .build_or(is_list, is_tuple, "iterable_is_sequence")
                .map_err(builder_error)?;
            end = state
                .builder
                .build_select(is_sequence, list_len_f64, end, "iter_end_value_seq")
                .map_err(builder_error)?
                .into_float_value();
        }
        if state.uses_dict {
            let dict_len = emit_dict_length(state, unit, iterable.runtime)?;
            let dict_len_f64 = state
                .builder
                .build_unsigned_int_to_float(dict_len, state.f64_type, "dict_iter_len_f64")
                .map_err(builder_error)?;
            let is_dict = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    iterable.runtime.tag,
                    tag_const(state, TAG_DICT),
                    "iterable_is_dict",
                )
                .map_err(builder_error)?;
            end = state
                .builder
                .build_select(is_dict, dict_len_f64, end, "iter_end_value_dict")
                .map_err(builder_error)?
                .into_float_value();
        }
        (
            state.f64_type.const_float(0.0),
            end,
            state.f64_type.const_float(1.0),
        )
    } else {
        (
            state.f64_type.const_float(0.0),
            iterable.runtime.value,
            state.f64_type.const_float(1.0),
        )
    };

    state
        .builder
        .build_store(current_ptr, start_value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(end_ptr, end_value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(step_ptr, step_value)
        .map_err(builder_error)?;

    unit.iterators.insert(
        for_iter_offset,
        IteratorSlots {
            current_ptr,
            end_ptr,
            step_ptr,
        },
    );

    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: iterable.runtime,
            known_string_id: iterable.known_string_id,
            known_tag: if is_known_range {
                Some(TAG_RANGE)
            } else {
                iterable.known_tag
            },
        },
    )
}

pub(crate) fn emit_for_iter<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let iter_marker_info = pop_value_info(state, unit)?;
    let iter_marker = iter_marker_info.runtime;
    let slots = *unit
        .iterators
        .get(&instruction.offset)
        .ok_or_else(|| error_at(instruction, "FOR_ITER missing iterator state"))?;
    let body_bb = next_bb.ok_or_else(|| error_at(instruction, "FOR_ITER has no body block"))?;
    let end_offset = jump_target(instruction)?;
    let end_bb = *unit.offset_to_block.get(&end_offset).ok_or_else(|| {
        error_at(
            instruction,
            format!("FOR_ITER target offset {end_offset} not found"),
        )
    })?;

    let current = state
        .builder
        .build_load(state.f64_type, slots.current_ptr, "iter_current")
        .map_err(builder_error)?
        .into_float_value();
    let end = state
        .builder
        .build_load(state.f64_type, slots.end_ptr, "iter_end")
        .map_err(builder_error)?
        .into_float_value();
    let step = state
        .builder
        .build_load(state.f64_type, slots.step_ptr, "iter_step")
        .map_err(builder_error)?
        .into_float_value();

    let zero = state.f64_type.const_float(0.0);
    let step_is_positive = state
        .builder
        .build_float_compare(FloatPredicate::OGT, step, zero, "iter_step_positive")
        .map_err(builder_error)?;
    let in_range_pos = state
        .builder
        .build_float_compare(FloatPredicate::OLT, current, end, "iter_has_next_pos")
        .map_err(builder_error)?;
    let in_range_neg = state
        .builder
        .build_float_compare(FloatPredicate::OGT, current, end, "iter_has_next_neg")
        .map_err(builder_error)?;
    let in_range = state
        .builder
        .build_select(step_is_positive, in_range_pos, in_range_neg, "iter_has_next")
        .map_err(builder_error)?
        .into_int_value();

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "missing current block for FOR_ITER"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| error_at(instruction, "missing current function for FOR_ITER"))?;
    let yield_bb = state
        .context
        .append_basic_block(function, &format!("for{}_yield", instruction.offset));
    state
        .builder
        .build_conditional_branch(in_range, yield_bb, end_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(yield_bb);
    let next = state
        .builder
        .build_float_add(current, step, "iter_next")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(slots.current_ptr, next)
        .map_err(builder_error)?;
    push_value(state, unit, iter_marker)?;
    if unit.range_for_iters.contains(&instruction.offset)
        || iter_marker_info.known_tag == Some(TAG_RANGE)
    {
        push_value_info(
            state,
            unit,
            StackValueInfo {
                runtime: RuntimeValue {
                    value: current,
                    tag: tag_const(state, TAG_NUMBER),
                },
                known_string_id: None,
                known_tag: Some(TAG_NUMBER),
            },
        )?;
    } else {
        emit_push_iter_item(state, unit, iter_marker, current)?;
    }
    state
        .builder
        .build_unconditional_branch(body_bb)
        .map_err(builder_error)?;
    Ok(())
}
