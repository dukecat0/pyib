use super::*;

pub(crate) fn allocate_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let id = state
        .builder
        .build_load(state.i32_type, unit.next_list_id_ptr, "list_id")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "next_list_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.next_list_id_ptr, next)
        .map_err(builder_error)?;
    emit_grow_id_table(
        state,
        id,
        unit.list_table_capacity_ptr,
        &[unit.list_value_ptrs_ptr, unit.list_tag_ptrs_ptr],
        &[unit.list_lengths_ptr, unit.list_capacities_ptr],
        INITIAL_LIST_TABLE_CAPACITY,
        "list",
    )?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    state
        .builder
        .build_store(len_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    let capacity = state.i32_type.const_int(INITIAL_LIST_CAPACITY, false);
    let capacity_ptr = emit_list_capacity_ptr(state, unit, id)?;
    state
        .builder
        .build_store(capacity_ptr, capacity)
        .map_err(builder_error)?;

    let values_size = state.i32_type.const_int(INITIAL_LIST_CAPACITY * 8, false);
    let tags_size = state.i32_type.const_int(INITIAL_LIST_CAPACITY * 4, false);
    let values_ptr = emit_malloc(state, values_size, "list_values_alloc")?;
    let tags_ptr = emit_malloc(state, tags_size, "list_tags_alloc")?;
    let values_slot = emit_list_value_base_slot(state, unit, id)?;
    let tags_slot = emit_list_tag_base_slot(state, unit, id)?;
    state
        .builder
        .build_store(values_slot, values_ptr)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tags_slot, tags_ptr)
        .map_err(builder_error)?;
    Ok(id)
}

pub(crate) fn emit_unit_return<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    // A generator returning means it is exhausted, not that it produced a
    // value. The flag is what the driving loop reads to stop -- and a `for`
    // loop discards the value that comes with it. `yield from` does not: the
    // sub-generator's `return` value is what the expression evaluates to, so
    // the value travels rather than being flattened to None.
    if unit.gen_frame.is_some() {
        state
            .builder
            .build_store(state.gen_done_ptr, state.i32_type.const_int(1, false))
            .map_err(builder_error)?;
        return emit_tagged_return(state, value);
    }
    // Spill through allocas so the cleanup below cannot clobber the value.
    let ret_ptr = state
        .builder
        .build_alloca(state.f64_type, "return_value")
        .map_err(builder_error)?;
    let ret_tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "return_tag")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(ret_ptr, value.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(ret_tag_ptr, value.tag)
        .map_err(builder_error)?;
    if unit.cleanup_runtime_on_return {
        if state.uses_list {
            emit_free_lists(state, unit)?;
        }
        if state.uses_dict {
            emit_free_dicts(state, unit)?;
        }
    }
    let ret = state
        .builder
        .build_load(state.f64_type, ret_ptr, "return_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let ret_tag = state
        .builder
        .build_load(state.i32_type, ret_tag_ptr, "return_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    let packed = emit_pack_tagged(state, ret, ret_tag)?;
    state
        .builder
        .build_return(Some(&packed))
        .map_err(builder_error)?;
    Ok(())
}

/// Build the `{payload, tag}` struct a user function returns.
pub(crate) fn emit_pack_tagged<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
    tag: IntValue<'ctx>,
) -> Result<StructValue<'ctx>, String> {
    let packed = state
        .builder
        .build_insert_value(state.tagged_type.get_undef(), value, 0, "ret_pack_value")
        .map_err(builder_error)?;
    Ok(state
        .builder
        .build_insert_value(packed, tag, 1, "ret_pack_tag")
        .map_err(builder_error)?
        .into_struct_value())
}

pub(crate) fn emit_free_lists<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<(), String> {
    let count = state
        .builder
        .build_load(state.i32_type, unit.next_list_id_ptr, "list_free_count")
        .map_err(builder_error)?
        .into_int_value();
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_free_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_free", index_ptr, count, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_free_index")
            .map_err(builder_error)?
            .into_int_value();
        let value_ptr = emit_list_value_base(state, unit, index)?;
        let tag_ptr = emit_list_tag_base(state, unit, index)?;
        state
            .builder
            .build_call(state.free_fn, &[value_ptr.into()], "free_list_values")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(state.free_fn, &[tag_ptr.into()], "free_list_tags")
            .map_err(builder_error)?;
        Ok(())
    })?;
    emit_free_id_tables(
        state,
        unit.list_table_capacity_ptr,
        unit.next_list_id_ptr,
        &[
            unit.list_value_ptrs_ptr,
            unit.list_tag_ptrs_ptr,
            unit.list_lengths_ptr,
            unit.list_capacities_ptr,
        ],
        "list",
    )
}

pub(crate) fn emit_free_id_tables<'ctx>(
    state: &mut CompilerState<'ctx>,
    table_capacity_ptr: PointerValue<'ctx>,
    next_id_ptr: PointerValue<'ctx>,
    tables: &[PointerValue<'ctx>],
    label: &str,
) -> Result<(), String> {
    for table_ptr in tables {
        let base = state
            .builder
            .build_load(state.ptr_type, *table_ptr, &format!("{label}_table_free"))
            .map_err(builder_error)?
            .into_pointer_value();
        state
            .builder
            .build_call(state.free_fn, &[base.into()], "free_id_table")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(*table_ptr, state.ptr_type.const_null())
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_store(table_capacity_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(next_id_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_list_copy<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    source: RuntimeValue<'ctx>,
    reverse: bool,
    target_tag: u64,
) -> Result<(), String> {
    let target_id = allocate_list(state, unit)?;
    let target = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(target_id, state.f64_type, "copy_list_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, target_tag),
    };
    let length = emit_list_length(state, unit, source)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_copy_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_copy", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_copy_index")
            .map_err(builder_error)?
            .into_int_value();
        let source_index = if reverse {
            let last = state
                .builder
                .build_int_sub(length, state.i32_type.const_int(1, false), "copy_last")
                .map_err(builder_error)?;
            state
                .builder
                .build_int_sub(last, index, "copy_reverse_index")
                .map_err(builder_error)?
        } else {
            index
        };
        let item = emit_list_load_index(state, unit, source, source_index)?;
        emit_list_append_value(state, unit, target, item)
    })?;
    push_value(state, unit, target)
}

pub(crate) fn emit_push_iter_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iter_marker: StackValueInfo<'ctx>,
    current: FloatValue<'ctx>,
) -> Result<(), String> {
    let item = emit_iter_item(state, unit, iter_marker, current)?;
    push_value(state, unit, item)
}

/// The element an iterator at position `current` produces, dispatched on the
/// marker's tag -- at compile time when it is known, at runtime otherwise.
///
/// Kept separate from the push because `SEND` cannot push here: its two edges
/// leave different values on the stack and the compile-time shadow stacks only
/// tolerate one push between them.
pub(crate) fn emit_iter_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iter_marker: StackValueInfo<'ctx>,
    current: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // A string yields one-character strings cut out of its buffer, and its
    // payload is an id into the *string* table -- so it is dispatched before
    // the sequence/dict dispatch below, which would read the same id out of the
    // list or dict tables. A known tag settles it here; otherwise the check has
    // to be a branch rather than a select, since taking the character means
    // allocating one.
    let known_tag = iter_marker
        .known_tag
        .or_else(|| iter_marker.runtime.tag.get_zero_extended_constant());
    if known_tag == Some(TAG_STRING) {
        let index = float_to_i32(state, current, "string_iter_index")?;
        return emit_string_char_at(state, iter_marker.runtime, index);
    }
    if known_tag.is_none() {
        return emit_maybe_string_iter_item(state, unit, iter_marker.runtime, current);
    }
    emit_sequence_iter_item(state, unit, iter_marker.runtime, current)
}

/// The element of an iterable whose tag is only known at runtime: a string if
/// it turns out to be one, and whatever `emit_sequence_iter_item` makes of it
/// otherwise.
fn emit_maybe_string_iter_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iter_marker: RuntimeValue<'ctx>,
    current: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while yielding iterator item".to_owned())?;
    let string_bb = state
        .context
        .append_basic_block(function, "iter_yield_string");
    let other_bb = state
        .context
        .append_basic_block(function, "iter_yield_not_string");
    let joined_bb = state
        .context
        .append_basic_block(function, "iter_yield_joined");
    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "iter_string_item_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "iter_string_item_tag")
        .map_err(builder_error)?;
    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            iter_marker.tag,
            tag_const(state, TAG_STRING),
            "iter_marker_is_string",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, string_bb, other_bb)
        .map_err(builder_error)?;

    let store_and_join = |state: &mut CompilerState<'ctx>,
                          item: RuntimeValue<'ctx>|
     -> Result<(), String> {
        state
            .builder
            .build_store(value_ptr, item.value)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, item.tag)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(joined_bb)
            .map_err(builder_error)?;
        Ok(())
    };

    state.builder.position_at_end(string_bb);
    let index = float_to_i32(state, current, "string_iter_index")?;
    let character = emit_string_char_at(state, iter_marker, index)?;
    store_and_join(state, character)?;

    state.builder.position_at_end(other_bb);
    let item = emit_sequence_iter_item(state, unit, iter_marker, current)?;
    store_and_join(state, item)?;

    state.builder.position_at_end(joined_bb);
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "iter_string_item_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "iter_string_item_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

/// The element of a range, list, tuple, or dict at position `current`.
fn emit_sequence_iter_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iter_marker: RuntimeValue<'ctx>,
    current: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    if !state.uses_list && !state.uses_dict {
        return Ok(RuntimeValue {
            value: current,
            tag: tag_const(state, TAG_NUMBER),
        });
    }

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block while yielding iterator item".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing function while yielding iterator item".to_owned())?;
    let range_bb = state
        .context
        .append_basic_block(function, "iter_yield_range");
    let after_bb = state
        .context
        .append_basic_block(function, "iter_yield_after");
    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "iter_item_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "iter_item_tag")
        .map_err(builder_error)?;
    // Lists and tuples share the same storage; a dict's keys live in a
    // separate table entirely, so the wrong one is read at the same index --
    // hence the explicit tag check rather than falling through. Only ranges
    // yield the raw counter.
    let is_range = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            iter_marker.tag,
            tag_const(state, TAG_RANGE),
            "iter_marker_is_range",
        )
        .map_err(builder_error)?;

    if state.uses_dict {
        let dict_bb = state
            .context
            .append_basic_block(function, "iter_yield_dict");
        if state.uses_list {
            let list_bb = state
                .context
                .append_basic_block(function, "iter_yield_list");
            let check_dict_bb = state
                .context
                .append_basic_block(function, "iter_yield_check_dict");
            let is_dict = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    iter_marker.tag,
                    tag_const(state, TAG_DICT),
                    "iter_marker_is_dict",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_range, range_bb, check_dict_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(check_dict_bb);
            state
                .builder
                .build_conditional_branch(is_dict, dict_bb, list_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(list_bb);
            let index = float_to_i32(state, current, "list_iter_index")?;
            let item = emit_list_load_index(state, unit, iter_marker, index)?;
            state
                .builder
                .build_store(value_ptr, item.value)
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag_ptr, item.tag)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        } else {
            state
                .builder
                .build_conditional_branch(is_range, range_bb, dict_bb)
                .map_err(builder_error)?;
        }

        state.builder.position_at_end(dict_bb);
        let index = float_to_i32(state, current, "dict_iter_index")?;
        let dict_id = float_to_i32(state, iter_marker.value, "dict_iter_id")?;
        let key_value = state
            .builder
            .build_load(
                state.f64_type,
                emit_dict_key_value_ptr(state, unit, dict_id, index)?,
                "dict_iter_key_value",
            )
            .map_err(builder_error)?
            .into_float_value();
        let key_tag = state
            .builder
            .build_load(
                state.i32_type,
                emit_dict_key_tag_ptr(state, unit, dict_id, index)?,
                "dict_iter_key_tag",
            )
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(value_ptr, key_value)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, key_tag)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    } else {
        // state.uses_dict is false here, so state.uses_list must be true (the
        // combined early-return above covers the case where neither is set).
        let list_bb = state
            .context
            .append_basic_block(function, "iter_yield_list");
        state
            .builder
            .build_conditional_branch(is_range, range_bb, list_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(list_bb);
        let index = float_to_i32(state, current, "list_iter_index")?;
        let item = emit_list_load_index(state, unit, iter_marker, index)?;
        state
            .builder
            .build_store(value_ptr, item.value)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, item.tag)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(range_bb);
    state
        .builder
        .build_store(value_ptr, current)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, tag_const(state, TAG_NUMBER))
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "iter_item_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "iter_item_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

pub(crate) fn emit_list_append_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "append_list_id")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value();
    emit_ensure_list_capacity(state, unit, list, len)?;
    emit_list_store_index(state, unit, list, len, value)?;
    let next_len = state
        .builder
        .build_int_add(len, state.i32_type.const_int(1, false), "list_len_inc")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(len_ptr, next_len)
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_list_pop_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, list.value, "pop_list_id")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value();
    // `[].pop()` would otherwise read index -1 and leave a negative length.
    emit_index_bounds_check(
        state,
        unit,
        instruction,
        state.i32_type.const_zero(),
        len,
        "pop from empty list",
    )?;
    let index = state
        .builder
        .build_int_sub(len, state.i32_type.const_int(1, false), "pop_index")
        .map_err(builder_error)?;
    let value = emit_list_load_index(state, unit, list, index)?;
    state
        .builder
        .build_store(len_ptr, index)
        .map_err(builder_error)?;
    Ok(value)
}

pub(crate) fn emit_list_insert<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "insert_list_id")?;
    let insert_pos = float_to_i32(state, index.value, "insert_index")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value();
    emit_ensure_list_capacity(state, unit, list, len)?;
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block for list insert".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function for list insert".to_owned())?;
    let shift_bb = state
        .context
        .append_basic_block(function, "insert_shift");
    let after_shift_bb = state
        .context
        .append_basic_block(function, "insert_after_shift");
    let at_end = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            insert_pos,
            len,
            "insert_at_end",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(at_end, after_shift_bb, shift_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(shift_bb);
    let shift_i_ptr = state
        .builder
        .build_alloca(state.i32_type, "insert_shift_i")
        .map_err(builder_error)?;
    let one = state.i32_type.const_int(1, false);
    let shift_start = state
        .builder
        .build_int_sub(len, one, "insert_shift_start")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(shift_i_ptr, shift_start)
        .map_err(builder_error)?;
    emit_counted_loop_reverse(state, "insert_shift", shift_i_ptr, insert_pos, |state| {
        let i = state
            .builder
            .build_load(state.i32_type, shift_i_ptr, "insert_shift_index")
            .map_err(builder_error)?
            .into_int_value();
        let src = emit_list_load_index(state, unit, list, i)?;
        let dst = state
            .builder
            .build_int_add(i, one, "insert_shift_dst")
            .map_err(builder_error)?;
        emit_list_store_index(state, unit, list, dst, src)
    })?;
    state
        .builder
        .build_unconditional_branch(after_shift_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(after_shift_bb);
    emit_list_store_index(state, unit, list, insert_pos, value)?;
    let next_len = state
        .builder
        .build_int_add(len, one, "list_len_inc")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(len_ptr, next_len)
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_list_remove<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "remove_list_id")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value();
    let i_ptr = state
        .builder
        .build_alloca(state.i32_type, "remove_i")
        .map_err(builder_error)?;
    let found_pos_ptr = state
        .builder
        .build_alloca(state.i32_type, "remove_found_pos")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(i_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(
            found_pos_ptr,
            state.i32_type.const_int(u32::MAX as u64, false),
        )
        .map_err(builder_error)?;
    let sentinel = state.i32_type.const_int(u32::MAX as u64, false);
    emit_counted_loop(state, "remove_scan", i_ptr, len, |state| {
        let i = state
            .builder
            .build_load(state.i32_type, i_ptr, "remove_scan_index")
            .map_err(builder_error)?
            .into_int_value();
        let item = emit_list_load_index(state, unit, list, i)?;
        let eq = emit_runtime_equal(state, item, needle)?;
        let prev_pos = state
            .builder
            .build_load(state.i32_type, found_pos_ptr, "remove_prev_pos")
            .map_err(builder_error)?
            .into_int_value();
        let not_yet_found = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                prev_pos,
                sentinel,
                "remove_not_yet_found",
            )
            .map_err(builder_error)?;
        let should_store = state
            .builder
            .build_and(not_yet_found, eq, "remove_should_store")
            .map_err(builder_error)?;
        let new_pos = state
            .builder
            .build_select(should_store, i, prev_pos, "remove_new_pos")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(found_pos_ptr, new_pos)
            .map_err(builder_error)?;
        Ok(())
    })?;
    let found_pos = state
        .builder
        .build_load(state.i32_type, found_pos_ptr, "remove_found_pos")
        .map_err(builder_error)?
        .into_int_value();
    let not_found = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            found_pos,
            sentinel,
            "remove_not_found_final",
        )
        .map_err(builder_error)?;
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block for list remove".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function for list remove".to_owned())?;
    let not_found_bb = state
        .context
        .append_basic_block(function, "remove_not_found");
    let shift_bb = state
        .context
        .append_basic_block(function, "remove_shift");
    let after_bb = state
        .context
        .append_basic_block(function, "remove_after");
    state
        .builder
        .build_conditional_branch(not_found, not_found_bb, shift_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(not_found_bb);
    if state.uses_exceptions {
        emit_raise_builtin(
            state,
            unit,
            instruction,
            EXC_CODE_VALUE,
            "list.remove(x): x not in list",
        )?;
    } else {
        // Without exception constructs there is nothing to catch it, so the
        // program still stops here -- silently, as it did before.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "remove_not_found_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }
    state.builder.position_at_end(shift_bb);
    let found_pos = state
        .builder
        .build_load(state.i32_type, found_pos_ptr, "remove_found_pos")
        .map_err(builder_error)?
        .into_int_value();
    let one = state.i32_type.const_int(1, false);
    let shift_start = state
        .builder
        .build_int_add(found_pos, one, "remove_shift_start")
        .map_err(builder_error)?;
    let next_len = state
        .builder
        .build_int_sub(len, one, "remove_next_len")
        .map_err(builder_error)?;
    let shift_i_ptr = state
        .builder
        .build_alloca(state.i32_type, "remove_shift_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(shift_i_ptr, shift_start)
        .map_err(builder_error)?;
    emit_counted_loop(state, "remove_shift", shift_i_ptr, len, |state| {
        let i = state
            .builder
            .build_load(state.i32_type, shift_i_ptr, "remove_shift_index")
            .map_err(builder_error)?
            .into_int_value();
        let src = emit_list_load_index(state, unit, list, i)?;
        let dst = state
            .builder
            .build_int_sub(i, one, "remove_shift_dst")
            .map_err(builder_error)?;
        emit_list_store_index(state, unit, list, dst, src)
    })?;
    state
        .builder
        .build_store(len_ptr, next_len)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    Ok(())
}

pub(crate) fn emit_list_clear<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "clear_list_id")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    state
        .builder
        .build_store(len_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_list_extend_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    source: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let src_len = emit_list_length(state, unit, source)?;
    let i_ptr = state
        .builder
        .build_alloca(state.i32_type, "extend_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(i_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "extend_loop", i_ptr, src_len, |state| {
        let i = state
            .builder
            .build_load(state.i32_type, i_ptr, "extend_index")
            .map_err(builder_error)?
            .into_int_value();
        let item = emit_list_load_index(state, unit, source, i)?;
        emit_list_append_value(state, unit, list, item)
    })
}

pub(crate) fn emit_list_pop_at_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, list.value, "pop_idx_list_id")?;
    let pop_idx = float_to_i32(state, index.value, "pop_idx_index")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value();
    let value = emit_list_load_index(state, unit, list, pop_idx)?;
    let one = state.i32_type.const_int(1, false);
    let next_len = state
        .builder
        .build_int_sub(len, one, "pop_idx_next_len")
        .map_err(builder_error)?;
    let shift_i_ptr = state
        .builder
        .build_alloca(state.i32_type, "pop_idx_shift_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(shift_i_ptr, pop_idx)
        .map_err(builder_error)?;
    emit_counted_loop(state, "pop_idx_shift", shift_i_ptr, next_len, |state| {
        let i = state
            .builder
            .build_load(state.i32_type, shift_i_ptr, "pop_idx_shift_index")
            .map_err(builder_error)?
            .into_int_value();
        let src = state
            .builder
            .build_int_add(i, one, "pop_idx_shift_src")
            .map_err(builder_error)?;
        let item = emit_list_load_index(state, unit, list, src)?;
        emit_list_store_index(state, unit, list, i, item)
    })?;
    state
        .builder
        .build_store(len_ptr, next_len)
        .map_err(builder_error)?;
    Ok(value)
}

pub(crate) fn emit_unpack_sequence<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "UNPACK_SEQUENCE missing element count"))?;
    if !state.uses_list {
        return Err(error_at(
            instruction,
            "UNPACK_SEQUENCE requires list support",
        ));
    }
    let sequence = pop_value(state, unit)?;
    // Elements are pushed right-to-left so the first element ends up on top.
    for index in (0..count).rev() {
        let item = emit_list_load_index(
            state,
            unit,
            sequence,
            state.i32_type.const_int(index as u64, false),
        )?;
        push_value(state, unit, item)?;
    }
    Ok(())
}

/// UNPACK_EX: `a, *rest, b = seq`. The operand packs the number of targets
/// before the star in its low byte and the number after it in the next, and the
/// star target collects everything in between into a fresh list.
///
/// The star slice is `seq[before : len - after]`, so its length is only known at
/// runtime -- which is the whole difference from `UNPACK_SEQUENCE`, where every
/// index is a constant. A sequence too short to fill the fixed targets leaves
/// the star list empty and the fixed ones reading past the end, the same way an
/// out-of-range index does today (CPython raises ValueError).
pub(crate) fn emit_unpack_ex<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let arg = instruction
        .arg
        .and_then(|value| u64::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "UNPACK_EX missing element counts"))?;
    let before = arg & 0xFF;
    let after = (arg >> 8) & 0xFF;
    if !state.uses_list {
        return Err(error_at(instruction, "UNPACK_EX requires list support"));
    }
    let sequence = pop_value(state, unit)?;
    let length = emit_list_length(state, unit, sequence)?;

    let star_id = allocate_list(state, unit)?;
    let star = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(star_id, state.f64_type, "unpack_star_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    // `len - before - after`, floored at zero so a short sequence cannot turn
    // into a huge unsigned loop count.
    let fixed = state.i32_type.const_int(before + after, false);
    let raw_count = state
        .builder
        .build_int_sub(length, fixed, "unpack_star_raw_count")
        .map_err(builder_error)?;
    let has_extra = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGT,
            raw_count,
            state.i32_type.const_zero(),
            "unpack_star_has_extra",
        )
        .map_err(builder_error)?;
    let count = state
        .builder
        .build_select(
            has_extra,
            raw_count,
            state.i32_type.const_zero(),
            "unpack_star_count",
        )
        .map_err(builder_error)?
        .into_int_value();
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "unpack_star_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    {
        let unit = &*unit;
        emit_counted_loop(state, "unpack_star", index_ptr, count, |state| {
            let index = state
                .builder
                .build_load(state.i32_type, index_ptr, "unpack_star_index")
                .map_err(builder_error)?
                .into_int_value();
            let source = state
                .builder
                .build_int_add(
                    index,
                    state.i32_type.const_int(before, false),
                    "unpack_star_source",
                )
                .map_err(builder_error)?;
            let item = emit_list_load_index(state, unit, sequence, source)?;
            emit_list_append_value(state, unit, star, item)
        })?;
    }

    // Pushed right-to-left, so the leftmost target ends up on top and the
    // stores that follow consume them in source order.
    for offset in 1..=after {
        let index = state
            .builder
            .build_int_sub(
                length,
                state.i32_type.const_int(offset, false),
                "unpack_tail_index",
            )
            .map_err(builder_error)?;
        let item = emit_list_load_index(state, unit, sequence, index)?;
        push_value(state, unit, item)?;
    }
    push_value(state, unit, star)?;
    for index in (0..before).rev() {
        let item = emit_list_load_index(
            state,
            unit,
            sequence,
            state.i32_type.const_int(index, false),
        )?;
        push_value(state, unit, item)?;
    }
    Ok(())
}

pub(crate) fn emit_list_count_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let length = emit_list_length(state, unit, list)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_count_i")
        .map_err(builder_error)?;
    let count_ptr = state
        .builder
        .build_alloca(state.f64_type, "list_count")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(count_ptr, state.f64_type.const_float(0.0))
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_count", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_count_index")
            .map_err(builder_error)?
            .into_int_value();
        let item = emit_list_load_index(state, unit, list, index)?;
        let eq = emit_runtime_equal(state, item, needle)?;
        let current = state
            .builder
            .build_load(state.f64_type, count_ptr, "list_count_current")
            .map_err(builder_error)?
            .into_float_value();
        let addend = state
            .builder
            .build_unsigned_int_to_float(eq, state.f64_type, "list_count_addend")
            .map_err(builder_error)?;
        let next = state
            .builder
            .build_float_add(current, addend, "list_count_next")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(count_ptr, next)
            .map_err(builder_error)?;
        Ok(())
    })?;
    Ok(state
        .builder
        .build_load(state.f64_type, count_ptr, "list_count_result")
        .map_err(builder_error)?
        .into_float_value())
}

pub(crate) fn emit_list_index_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let length = emit_list_length(state, unit, list)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_index_i")
        .map_err(builder_error)?;
    let result_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_index_result")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.i32_type.const_int(u32::MAX as u64, false))
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_index", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_index_index")
            .map_err(builder_error)?
            .into_int_value();
        let result = state
            .builder
            .build_load(state.i32_type, result_ptr, "list_index_current")
            .map_err(builder_error)?
            .into_int_value();
        let not_found = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                result,
                state.i32_type.const_int(u32::MAX as u64, false),
                "list_index_not_found",
            )
            .map_err(builder_error)?;
        let item = emit_list_load_index(state, unit, list, index)?;
        let eq = emit_runtime_equal(state, item, needle)?;
        let should_store = state
            .builder
            .build_and(not_found, eq, "list_index_should_store")
            .map_err(builder_error)?;
        let next_result = state
            .builder
            .build_select(should_store, index, result, "list_index_next_result")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(result_ptr, next_result)
            .map_err(builder_error)?;
        Ok(())
    })?;
    let result = state
        .builder
        .build_load(state.i32_type, result_ptr, "list_index_result")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_signed_int_to_float(result, state.f64_type, "list_index_result_f64")
        .map_err(builder_error)
}

pub(crate) fn emit_list_sort<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let length = emit_list_length(state, unit, list)?;
    let i_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_sort_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(i_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_sort_outer", i_ptr, length, |state| {
        let j_ptr = state
            .builder
            .build_alloca(state.i32_type, "list_sort_j")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(j_ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
        emit_counted_loop(state, "list_sort_inner", j_ptr, length, |state| {
            let j = state
                .builder
                .build_load(state.i32_type, j_ptr, "list_sort_j_value")
                .map_err(builder_error)?
                .into_int_value();
            let next = state
                .builder
                .build_int_add(j, state.i32_type.const_int(1, false), "list_sort_j_next")
                .map_err(builder_error)?;
            let in_bounds = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::ULT,
                    next,
                    length,
                    "sort_next_in_bounds",
                )
                .map_err(builder_error)?;
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| "missing current block while sorting list".to_owned())?;
            let function = current_block
                .get_parent()
                .ok_or_else(|| "missing function while sorting list".to_owned())?;
            let compare_bb = state
                .context
                .append_basic_block(function, "list_sort_compare");
            let after_bb = state
                .context
                .append_basic_block(function, "list_sort_after_compare");
            state
                .builder
                .build_conditional_branch(in_bounds, compare_bb, after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(compare_bb);
            let lhs = emit_list_load_index(state, unit, list, j)?;
            let rhs = emit_list_load_index(state, unit, list, next)?;
            // Element tags are only known at runtime, so route through the
            // dynamic ordering: string elements have to be ordered by content,
            // not by their table id.
            let swap = emit_dynamic_ordering(state, ">", FloatPredicate::OGT, lhs, rhs)?;
            let swap_bb = state.context.append_basic_block(function, "list_sort_swap");
            state
                .builder
                .build_conditional_branch(swap, swap_bb, after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(swap_bb);
            emit_list_store_index(state, unit, list, j, rhs)?;
            emit_list_store_index(state, unit, list, next, lhs)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(after_bb);
            Ok(())
        })
    })
}

pub(crate) fn emit_list_reverse_in_place<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let length = emit_list_length(state, unit, list)?;
    let half = state
        .builder
        .build_int_unsigned_div(
            length,
            state.i32_type.const_int(2, false),
            "list_reverse_half",
        )
        .map_err(builder_error)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_reverse_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_reverse", index_ptr, half, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_reverse_index")
            .map_err(builder_error)?
            .into_int_value();
        let last = state
            .builder
            .build_int_sub(
                length,
                state.i32_type.const_int(1, false),
                "list_reverse_last",
            )
            .map_err(builder_error)?;
        let opposite = state
            .builder
            .build_int_sub(last, index, "list_reverse_opposite")
            .map_err(builder_error)?;
        let lhs = emit_list_load_index(state, unit, list, index)?;
        let rhs = emit_list_load_index(state, unit, list, opposite)?;
        emit_list_store_index(state, unit, list, index, rhs)?;
        emit_list_store_index(state, unit, list, opposite, lhs)
    })
}

pub(crate) fn emit_list_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let id = float_to_i32(state, list.value, "list_len_id")?;
    let ptr = emit_list_length_ptr(state, unit, id)?;
    Ok(state
        .builder
        .build_load(state.i32_type, ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value())
}

/// Convert a user-supplied subscript index to a concrete list offset,
/// applying Python's negative-index convention (`a[-1]` == `a[len - 1]`).
/// Uses a signed float->int conversion so negatives survive, then adds the
/// list length when the index is below zero. Non-negative indices are returned
/// unchanged, matching the previous `float_to_i32` behaviour.
/// Convert a subscript to a concrete offset, and -- when `bounds` names the
/// instruction and the message to use -- raise IndexError if it lands outside
/// the sequence. Callers that have already clamped the index (slices) pass
/// `None`.
pub(crate) fn emit_normalize_list_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index_val: FloatValue<'ctx>,
    name: &str,
    bounds: Option<(&PyInstruction, &str)>,
) -> Result<IntValue<'ctx>, String> {
    let raw = state
        .builder
        .build_float_to_signed_int(index_val, state.i32_type, &format!("{name}_raw"))
        .map_err(builder_error)?;
    let is_negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            raw,
            state.i32_type.const_zero(),
            &format!("{name}_is_neg"),
        )
        .map_err(builder_error)?;
    let len = emit_list_length(state, unit, list)?;
    let adjusted = state
        .builder
        .build_int_add(raw, len, &format!("{name}_plus_len"))
        .map_err(builder_error)?;
    let index = state
        .builder
        .build_select(is_negative, adjusted, raw, name)
        .map_err(builder_error)?
        .into_int_value();
    if let Some((instruction, message)) = bounds {
        emit_index_bounds_check(state, unit, instruction, index, len, message)?;
    }
    Ok(index)
}

pub(crate) fn emit_list_load_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, list.value, "list_load_id")?;
    let value_ptr = emit_list_value_ptr(state, unit, id, index)?;
    let tag_ptr = emit_list_tag_ptr(state, unit, id, index)?;
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "list_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "list_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

pub(crate) fn emit_list_store_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "list_store_id")?;
    let value_ptr = emit_list_value_ptr(state, unit, id, index)?;
    let tag_ptr = emit_list_tag_ptr(state, unit, id, index)?;
    state
        .builder
        .build_store(value_ptr, value.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, value.tag)
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_id_table_slot<'ctx>(
    state: &CompilerState<'ctx>,
    table_ptr: PointerValue<'ctx>,
    element_type: BasicTypeEnum<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    let base = state
        .builder
        .build_load(state.ptr_type, table_ptr, &format!("{name}_base"))
        .map_err(builder_error)?
        .into_pointer_value();
    unsafe {
        state
            .builder
            .build_in_bounds_gep(element_type, base, &[id], name)
            .map_err(builder_error)
    }
}

pub(crate) fn emit_list_length_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(
        state,
        unit.list_lengths_ptr,
        state.i32_type.into(),
        id,
        "list_length_ptr",
    )
}

pub(crate) fn emit_list_capacity_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(
        state,
        unit.list_capacities_ptr,
        state.i32_type.into(),
        id,
        "list_capacity_ptr",
    )
}

pub(crate) fn emit_list_value_base_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(
        state,
        unit.list_value_ptrs_ptr,
        state.ptr_type.into(),
        id,
        "list_value_base_slot",
    )
}

pub(crate) fn emit_list_tag_base_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(
        state,
        unit.list_tag_ptrs_ptr,
        state.ptr_type.into(),
        id,
        "list_tag_base_slot",
    )
}

pub(crate) fn emit_list_value_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let slot = emit_list_value_base_slot(state, unit, id)?;
    Ok(state
        .builder
        .build_load(state.ptr_type, slot, "list_value_base")
        .map_err(builder_error)?
        .into_pointer_value())
}

pub(crate) fn emit_list_tag_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let slot = emit_list_tag_base_slot(state, unit, id)?;
    Ok(state
        .builder
        .build_load(state.ptr_type, slot, "list_tag_base")
        .map_err(builder_error)?
        .into_pointer_value())
}

pub(crate) fn emit_list_value_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let base = emit_list_value_base(state, unit, id)?;
    unsafe {
        state
            .builder
            .build_in_bounds_gep(state.f64_type, base, &[index], "list_value_ptr")
            .map_err(builder_error)
    }
}

pub(crate) fn emit_list_tag_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let base = emit_list_tag_base(state, unit, id)?;
    unsafe {
        state
            .builder
            .build_in_bounds_gep(state.i32_type, base, &[index], "list_tag_ptr")
            .map_err(builder_error)
    }
}

pub(crate) fn emit_ensure_list_capacity<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "capacity_list_id")?;
    let capacity_ptr = emit_list_capacity_ptr(state, unit, id)?;
    let capacity = state
        .builder
        .build_load(state.i32_type, capacity_ptr, "list_capacity")
        .map_err(builder_error)?
        .into_int_value();
    let needs_growth = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::UGE,
            index,
            capacity,
            "list_needs_growth",
        )
        .map_err(builder_error)?;
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block while growing list".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function while growing list".to_owned())?;
    let grow_bb = state.context.append_basic_block(function, "list_grow");
    let after_bb = state
        .context
        .append_basic_block(function, "list_grow_after");
    state
        .builder
        .build_conditional_branch(needs_growth, grow_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(grow_bb);
    let doubled = state
        .builder
        .build_int_mul(
            capacity,
            state.i32_type.const_int(2, false),
            "list_capacity_doubled",
        )
        .map_err(builder_error)?;
    let required = state
        .builder
        .build_int_add(
            index,
            state.i32_type.const_int(1, false),
            "list_required_capacity",
        )
        .map_err(builder_error)?;
    let doubled_enough = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::UGE,
            doubled,
            required,
            "list_doubled_enough",
        )
        .map_err(builder_error)?;
    let new_capacity = state
        .builder
        .build_select(doubled_enough, doubled, required, "list_new_capacity")
        .map_err(builder_error)?
        .into_int_value();
    let value_bytes = state
        .builder
        .build_int_mul(
            new_capacity,
            state.i32_type.const_int(8, false),
            "list_value_bytes",
        )
        .map_err(builder_error)?;
    let tag_bytes = state
        .builder
        .build_int_mul(
            new_capacity,
            state.i32_type.const_int(4, false),
            "list_tag_bytes",
        )
        .map_err(builder_error)?;
    let value_slot = emit_list_value_base_slot(state, unit, id)?;
    let tag_slot = emit_list_tag_base_slot(state, unit, id)?;
    let old_values = state
        .builder
        .build_load(state.ptr_type, value_slot, "old_list_values")
        .map_err(builder_error)?
        .into_pointer_value();
    let old_tags = state
        .builder
        .build_load(state.ptr_type, tag_slot, "old_list_tags")
        .map_err(builder_error)?
        .into_pointer_value();
    let new_values = emit_realloc(state, old_values, value_bytes, "new_list_values")?;
    let new_tags = emit_realloc(state, old_tags, tag_bytes, "new_list_tags")?;
    state
        .builder
        .build_store(value_slot, new_values)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_slot, new_tags)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(capacity_ptr, new_capacity)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(())
}

pub(crate) struct SliceOperands<'ctx> {
    pub(crate) start_val: FloatValue<'ctx>,
    pub(crate) start_none: IntValue<'ctx>,
    pub(crate) end_val: FloatValue<'ctx>,
    pub(crate) end_none: IntValue<'ctx>,
    pub(crate) step_val: FloatValue<'ctx>,
    pub(crate) step_none: IntValue<'ctx>,
}

pub(crate) fn resolve_slice_slots<'ctx>(
    unit: &UnitState<'ctx>,
    slice_marker: RuntimeValue<'ctx>,
    known_slice_id: Option<u32>,
) -> Option<SliceSlots<'ctx>> {
    slice_marker
        .value
        .get_constant()
        .map(|(value, _)| value as u32)
        .or(known_slice_id)
        .and_then(|id| unit.slice_slots.get(&id).copied())
}

pub(crate) fn emit_load_slice_operands<'ctx>(
    state: &CompilerState<'ctx>,
    slots: SliceSlots<'ctx>,
) -> Result<SliceOperands<'ctx>, String> {
    let start_val = state
        .builder
        .build_load(state.f64_type, slots.start_val, "slice_start_val")
        .map_err(builder_error)?
        .into_float_value();
    let end_val = state
        .builder
        .build_load(state.f64_type, slots.end_val, "slice_end_val")
        .map_err(builder_error)?
        .into_float_value();
    let step_val = state
        .builder
        .build_load(state.f64_type, slots.step_val, "slice_step_val")
        .map_err(builder_error)?
        .into_float_value();
    let start_none = state
        .builder
        .build_load(state.i32_type, slots.start_none, "slice_start_none")
        .map_err(builder_error)?
        .into_int_value();
    let end_none = state
        .builder
        .build_load(state.i32_type, slots.end_none, "slice_end_none")
        .map_err(builder_error)?
        .into_int_value();
    let step_none = state
        .builder
        .build_load(state.i32_type, slots.step_none, "slice_step_none")
        .map_err(builder_error)?
        .into_int_value();
    Ok(SliceOperands {
        start_val,
        start_none,
        end_val,
        end_none,
        step_val,
        step_none,
    })
}

pub(crate) fn emit_binary_slice<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let end_none = unit.none_stack.last().copied().unwrap_or(false);
    let end = pop_value_info(state, unit)?;
    let start_none = unit.none_stack.last().copied().unwrap_or(false);
    let start = pop_value_info(state, unit)?;
    let container = pop_value_info(state, unit)?;

    let operands = SliceOperands {
        start_val: start.runtime.value,
        start_none: state.i32_type.const_int(start_none as u64, false),
        end_val: end.runtime.value,
        end_none: state.i32_type.const_int(end_none as u64, false),
        step_val: state.f64_type.const_float(1.0),
        step_none: state.i32_type.const_int(1, false),
    };
    let value = emit_list_slice_operands(state, unit, instruction, container.runtime, operands)?;
    push_value(state, unit, value)
}

pub(crate) fn emit_list_slice<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
    slice_marker: RuntimeValue<'ctx>,
    known_slice_id: Option<u32>,
) -> Result<RuntimeValue<'ctx>, String> {
    let slots = resolve_slice_slots(unit, slice_marker, known_slice_id)
        .ok_or_else(|| error_at(instruction, "slice state not found"))?;
    let operands = emit_load_slice_operands(state, slots)?;
    emit_list_slice_operands(state, unit, instruction, list, operands)
}

pub(crate) fn emit_list_slice_operands<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let SliceOperands {
        start_val,
        start_none,
        end_val,
        end_none,
        step_val,
        step_none,
    } = operands;

    let len = emit_list_length(state, unit, list)?;
    let len_f64 = state
        .builder
        .build_unsigned_int_to_float(len, state.f64_type, "len_f64")
        .map_err(builder_error)?;

    let zero_f64 = state.f64_type.const_float(0.0);
    let one_f64 = state.f64_type.const_float(1.0);
    let zero_i32 = state.i32_type.const_zero();
    let one_i32 = state.i32_type.const_int(1, false);

    let step_is_positive = state
        .builder
        .build_float_compare(FloatPredicate::OGT, step_val, zero_f64, "step_positive")
        .map_err(builder_error)?;
    let actual_step = state
        .builder
        .build_select(
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::NE,
                    step_none,
                    zero_i32,
                    "step_is_none",
                )
                .map_err(builder_error)?,
            one_f64,
            step_val,
            "actual_step",
        )
        .map_err(builder_error)?
        .into_float_value();

    let default_start = state
        .builder
        .build_select(
            step_is_positive,
            zero_f64,
            state
                .builder
                .build_float_sub(len_f64, one_f64, "default_start_sub")
                .map_err(builder_error)?,
            "default_start",
        )
        .map_err(builder_error)?
        .into_float_value();
    let raw_start = state
        .builder
        .build_select(
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::NE,
                    start_none,
                    zero_i32,
                    "start_is_none",
                )
                .map_err(builder_error)?,
            default_start,
            start_val,
            "raw_start",
        )
        .map_err(builder_error)?
        .into_float_value();
    let raw_start_neg = state
        .builder
        .build_float_compare(FloatPredicate::OLT, raw_start, zero_f64, "start_negative")
        .map_err(builder_error)?;
    let adjusted_start = state
        .builder
        .build_select(
            raw_start_neg,
            state
                .builder
                .build_float_add(raw_start, len_f64, "start_plus_len")
                .map_err(builder_error)?,
            raw_start,
            "adjusted_start",
        )
        .map_err(builder_error)?
        .into_float_value();
    let actual_start_i32 = state
        .builder
        .build_float_to_signed_int(adjusted_start, state.i32_type, "actual_start")
        .map_err(builder_error)?;
    let actual_start = state
        .builder
        .build_select(
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SLT,
                    actual_start_i32,
                    zero_i32,
                    "start_lt_zero",
                )
                .map_err(builder_error)?,
            zero_i32,
            actual_start_i32,
            "clamped_start",
        )
        .map_err(builder_error)?
        .into_int_value();

    let default_end = state
        .builder
        .build_select(
            step_is_positive,
            len_f64,
            state.f64_type.const_float(-1.0),
            "default_end",
        )
        .map_err(builder_error)?
        .into_float_value();
    let raw_end = state
        .builder
        .build_select(
            state
                .builder
                .build_int_compare(inkwell::IntPredicate::NE, end_none, zero_i32, "end_is_none")
                .map_err(builder_error)?,
            default_end,
            end_val,
            "raw_end",
        )
        .map_err(builder_error)?
        .into_float_value();
    let raw_end_neg = state
        .builder
        .build_float_compare(FloatPredicate::OLT, raw_end, zero_f64, "end_negative")
        .map_err(builder_error)?;
    let should_adjust_end = state
        .builder
        .build_and(
            raw_end_neg,
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    end_none,
                    zero_i32,
                    "end_not_none",
                )
                .map_err(builder_error)?,
            "should_adjust_end",
        )
        .map_err(builder_error)?;
    let adjusted_end = state
        .builder
        .build_select(
            should_adjust_end,
            state
                .builder
                .build_float_add(raw_end, len_f64, "end_plus_len")
                .map_err(builder_error)?,
            raw_end,
            "adjusted_end",
        )
        .map_err(builder_error)?
        .into_float_value();
    let actual_end_i32 = state
        .builder
        .build_float_to_signed_int(adjusted_end, state.i32_type, "actual_end")
        .map_err(builder_error)?;
    let end_clamped_lo = state
        .builder
        .build_select(
            state
                .builder
                .build_and(
                    state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::SLT,
                            actual_end_i32,
                            zero_i32,
                            "end_lt_zero",
                        )
                        .map_err(builder_error)?,
                    state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::EQ,
                            end_none,
                            zero_i32,
                            "end_not_none_lo",
                        )
                        .map_err(builder_error)?,
                    "end_clamp_lo_cond",
                )
                .map_err(builder_error)?,
            zero_i32,
            actual_end_i32,
            "clamped_end_lo",
        )
        .map_err(builder_error)?
        .into_int_value();
    let actual_end = state
        .builder
        .build_select(
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SGT,
                    end_clamped_lo,
                    len,
                    "end_gt_len",
                )
                .map_err(builder_error)?,
            len,
            end_clamped_lo,
            "clamped_end_hi",
        )
        .map_err(builder_error)?
        .into_int_value();
    let target_id = allocate_list(state, unit)?;
    // Slicing a tuple gives a tuple; slicing a list gives a list. The source
    // tag is only known at runtime in general, so the choice is a select rather
    // than a constant -- and it is a *choice* rather than a copy of the source
    // tag, because a source that is neither must not end up labelled as
    // something holding a list id.
    let source_is_tuple = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            list.tag,
            tag_const(state, TAG_TUPLE),
            "slice_source_is_tuple",
        )
        .map_err(builder_error)?;
    let target_tag = state
        .builder
        .build_select(
            source_is_tuple,
            tag_const(state, TAG_TUPLE),
            tag_const(state, TAG_LIST),
            "slice_result_tag",
        )
        .map_err(builder_error)?
        .into_int_value();
    let target = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(target_id, state.f64_type, "slice_list_id_f64")
            .map_err(builder_error)?,
        tag: target_tag,
    };

    let step_i32 = state
        .builder
        .build_float_to_signed_int(actual_step, state.i32_type, "step_i32")
        .map_err(builder_error)?;

    let current_ptr = state
        .builder
        .build_alloca(state.i32_type, "slice_current")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(current_ptr, actual_start)
        .map_err(builder_error)?;

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "missing current block for slice loop"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| error_at(instruction, "missing function for slice loop"))?;
    let loop_cond = state
        .context
        .append_basic_block(function, "slice_loop_cond");
    let loop_body = state
        .context
        .append_basic_block(function, "slice_loop_body");
    let loop_after = state
        .context
        .append_basic_block(function, "slice_loop_after");

    state
        .builder
        .build_unconditional_branch(loop_cond)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_cond);
    let current = state
        .builder
        .build_load(state.i32_type, current_ptr, "slice_current_load")
        .map_err(builder_error)?
        .into_int_value();
    let in_range_positive = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            current,
            actual_end,
            "slice_in_range_pos",
        )
        .map_err(builder_error)?;
    let in_range_negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGT,
            current,
            actual_end,
            "slice_in_range_neg",
        )
        .map_err(builder_error)?;
    let in_range = state
        .builder
        .build_select(
            step_is_positive,
            in_range_positive,
            in_range_negative,
            "slice_in_range",
        )
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_conditional_branch(in_range, loop_body, loop_after)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_body);
    let item = emit_list_load_index(state, unit, list, current)?;
    emit_list_append_value(state, unit, target, item)?;
    let next = state
        .builder
        .build_int_add(current, step_i32, "slice_next")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(current_ptr, next)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(loop_cond)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_after);
    Ok(target)
}

pub(crate) fn emit_malloc<'ctx>(
    state: &mut CompilerState<'ctx>,
    bytes: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.malloc_fn, &[bytes.into()], name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "malloc returned void".to_owned())?
        .into_pointer_value())
}

pub(crate) fn emit_realloc<'ctx>(
    state: &mut CompilerState<'ctx>,
    ptr: PointerValue<'ctx>,
    bytes: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.realloc_fn, &[ptr.into(), bytes.into()], name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "realloc returned void".to_owned())?
        .into_pointer_value())
}

// The id tables start out null with capacity 0; realloc(null, n) behaves as
// malloc, so the first allocation also takes this path. Freshly grown slots
// need no zeroing because allocate_list/allocate_dict initialize every field
// of a new id before it is read.
pub(crate) fn emit_grow_id_table<'ctx>(
    state: &mut CompilerState<'ctx>,
    id: IntValue<'ctx>,
    table_capacity_ptr: PointerValue<'ctx>,
    ptr_tables: &[PointerValue<'ctx>],
    i32_tables: &[PointerValue<'ctx>],
    initial_capacity: u64,
    label: &str,
) -> Result<(), String> {
    let capacity = state
        .builder
        .build_load(
            state.i32_type,
            table_capacity_ptr,
            &format!("{label}_table_capacity"),
        )
        .map_err(builder_error)?
        .into_int_value();
    let needs_growth = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::UGE,
            id,
            capacity,
            &format!("{label}_table_needs_growth"),
        )
        .map_err(builder_error)?;
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| format!("missing current block while growing {label} table"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| format!("missing current function while growing {label} table"))?;
    let grow_bb = state
        .context
        .append_basic_block(function, &format!("{label}_table_grow"));
    let after_bb = state
        .context
        .append_basic_block(function, &format!("{label}_table_grow_after"));
    state
        .builder
        .build_conditional_branch(needs_growth, grow_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(grow_bb);
    let is_empty = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            capacity,
            state.i32_type.const_zero(),
            &format!("{label}_table_is_empty"),
        )
        .map_err(builder_error)?;
    let doubled = state
        .builder
        .build_int_mul(
            capacity,
            state.i32_type.const_int(2, false),
            &format!("{label}_table_doubled"),
        )
        .map_err(builder_error)?;
    let new_capacity = state
        .builder
        .build_select(
            is_empty,
            state.i32_type.const_int(initial_capacity, false),
            doubled,
            &format!("{label}_table_new_capacity"),
        )
        .map_err(builder_error)?
        .into_int_value();
    let ptr_bytes = state
        .builder
        .build_int_mul(
            new_capacity,
            state.i32_type.const_int(8, false),
            &format!("{label}_table_ptr_bytes"),
        )
        .map_err(builder_error)?;
    let i32_bytes = state
        .builder
        .build_int_mul(
            new_capacity,
            state.i32_type.const_int(4, false),
            &format!("{label}_table_i32_bytes"),
        )
        .map_err(builder_error)?;
    for (tables, bytes) in [(ptr_tables, ptr_bytes), (i32_tables, i32_bytes)] {
        for table_ptr in tables {
            let old = state
                .builder
                .build_load(state.ptr_type, *table_ptr, &format!("{label}_table_old"))
                .map_err(builder_error)?
                .into_pointer_value();
            let new = emit_realloc(state, old, bytes, &format!("{label}_table_new"))?;
            state
                .builder
                .build_store(*table_ptr, new)
                .map_err(builder_error)?;
        }
    }
    state
        .builder
        .build_store(table_capacity_ptr, new_capacity)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(())
}
