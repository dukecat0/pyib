use super::*;


/// The end bound of a counted loop over `iterable`.
///
/// A kind the compiler settled -- the tag is a constant by the time a loop
/// asks -- reads its length inline: a sequence's from the list tables, a
/// dict's key count, a string's character count, a range's end from its row.
/// A kind only known at run time asks `pyib_value_iter_begin`, which answers
/// every tag: the length of what it walks natively, the length of the list it
/// makes of any other iterable, and CPython's TypeError for what is not
/// iterable. There is no runtime tag switch here any more, so no fallthrough
/// that reads the payload as a stop bound or a table id.
pub(crate) fn emit_runtime_iter_end<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iterable: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    match iterable.tag().get_zero_extended_constant() {
        Some(TAG_LIST | TAG_TUPLE | TAG_BYTES | TAG_BYTEARRAY) => {
            let length = emit_list_length(state, unit, iterable)?;
            state
                .builder
                .build_unsigned_int_to_float(length, state.f64_type, "seq_iter_len_f64")
                .map_err(builder_error)
        }
        Some(TAG_DICT) => {
            let length = emit_dict_length(state, unit, iterable)?;
            state
                .builder
                .build_unsigned_int_to_float(length, state.f64_type, "dict_iter_len_f64")
                .map_err(builder_error)
        }
        // Characters, matching what `pyib_str_char_at` indexes by: a byte
        // count yielded one item per *byte*.
        Some(TAG_STRING) => {
            let chars = emit_string_char_count(state, iterable.payload())?;
            state
                .builder
                .build_unsigned_int_to_float(chars, state.f64_type, "str_iter_len_f64")
                .map_err(builder_error)
        }
        Some(TAG_RANGE) => {
            let id = emit_id_index(state, iterable.payload(), "range_iter_id")?;
            let slot = emit_id_table_slot(state, state.range_ends_ptr, state.f64_type.into(), id, "range_end")?;
            Ok(state
                .builder
                .build_load(state.f64_type, slot, "range_iter_end")
                .map_err(builder_error)?
                .into_float_value())
        }
        _ => Ok(emit_protocol_iter_begin(state, unit, iterable)?.1 .1),
    }
}

/// One turn of a counted iterator: where it is now, whether that is still in
/// range, and where it goes next.
pub(crate) struct IterStep<'ctx> {
    pub(crate) has_next: IntValue<'ctx>,
    pub(crate) current: FloatValue<'ctx>,
    pub(crate) next: FloatValue<'ctx>,
}

/// A dict loop retains its original length in `end_ptr`. Check before every
/// step, including the exhaustion check: changing the final yielded key's
/// dictionary must raise on the following step too. Value replacements are
/// allowed because they leave the length unchanged.
pub(crate) fn emit_dict_iteration_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    iterable: RuntimeValue<'ctx>,
    end_ptr: PointerValue<'ctx>,
) -> Result<(), String> {
    if !state.uses_dict {
        return Ok(());
    }
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while checking a dict iterator".to_owned())?;
    let check = state.context.append_basic_block(function, "dict_iter_check");
    let after = state.context.append_basic_block(function, "dict_iter_checked");
    let is_dict = state.builder.build_int_compare(
        inkwell::IntPredicate::EQ, iterable.tag(), tag_const(state, TAG_DICT), "iter_is_dict",
    ).map_err(builder_error)?;
    state.builder.build_conditional_branch(is_dict, check, after).map_err(builder_error)?;
    state.builder.position_at_end(check);
    let length = emit_dict_length(state, unit, iterable)?;
    let current_length = state.builder.build_unsigned_int_to_float(
        length, state.f64_type, "dict_iter_current_length",
    ).map_err(builder_error)?;
    let original_length = state.builder.build_load(
        state.f64_type, end_ptr, "dict_iter_original_length",
    ).map_err(builder_error)?.into_float_value();
    let changed = state.builder.build_float_compare(
        FloatPredicate::ONE, current_length, original_length, "dict_iter_size_changed",
    ).map_err(builder_error)?;
    emit_condition_error_check(state, unit, &placeholder_instruction("FOR_ITER", 0),
        changed, EXC_CODE_RUNTIME, "dictionary changed size during iteration")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(after);
    Ok(())
}

pub(crate) fn emit_iter_step<'ctx>(
    state: &CompilerState<'ctx>,
    slots: IteratorSlots<'ctx>,
) -> Result<IterStep<'ctx>, String> {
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
    let has_next = state
        .builder
        .build_select(step_is_positive, in_range_pos, in_range_neg, "iter_has_next")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_float_add(current, step, "iter_next")
        .map_err(builder_error)?;
    Ok(IterStep {
        has_next,
        current,
        next,
    })
}



