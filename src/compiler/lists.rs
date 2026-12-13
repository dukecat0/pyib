use super::*;

/// A fresh empty list, as its id. Allocation, table growth and the initial
/// element buffers are `pyib_list_new` in runtime/containers.c.
pub(crate) fn allocate_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get("pyib_list_new"), &[], "list_new")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_new returned void".to_owned())?
        .into_float_value())
}

/// The same, with the element buffers already sized for `room` elements.
/// Still empty -- the caller writes the elements and the length.
pub(crate) fn allocate_list_reserved<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    room: usize,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_list_new_reserved"),
            &[state.i32_type.const_int(room as u64, false).into()],
            "list_new_reserved",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_new_reserved returned void".to_owned())?
        .into_float_value())
}

/// A fresh sequence holding `items`, wearing `tag`, built in place.
///
/// This is what a list or tuple literal lowers to, and it replaces
/// `pyib_list_new` followed by one `pyib_list_append` per element. The appends
/// were the cost: each one unpacked the id again, checked its generation
/// again, reloaded the length, capacity and both base-pointer columns, and
/// called `pyib_list_reserve`, which checked the id a second time -- all of it
/// to decide something the construction site already knew, which is how many
/// elements there are. `tests/cases/benchmark_alloc.py` is four of those per
/// iteration.
///
/// So: one reservation for the whole literal, the two base pointers read once,
/// and the elements stored at constant offsets.
///
/// **The length is written last**, and that is what makes filling the buffers
/// by hand safe. Between the allocation and that store the row is a
/// zero-length list, so a collector walking the table -- or anything else that
/// reaches the row -- sees no element, rather than `items.len()` of them with
/// whatever the pool last left in the block. Nothing between the two can
/// allocate: the elements are already values here, and every instruction
/// emitted in the loop below is a `getelementptr` and a `store`.
pub(crate) fn emit_build_sequence_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    items: &[RuntimeValue<'ctx>],
    tag: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    if tag == TAG_TUPLE && items.is_empty() {
        let id = state.builder.build_call(state.rt.get("pyib_tuple_empty"), &[], "empty_tuple")
            .map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or_else(|| "pyib_tuple_empty returned void".to_owned())?.into_float_value();
        return Ok(RuntimeValue::new(id, tag_const(state, TAG_TUPLE)));
    }
    let id = if tag == TAG_TUPLE {
        state.builder.build_call(
            state.rt.get("pyib_tuple_new_reserved"),
            &[state.i32_type.const_int(items.len() as u64, false).into()],
            "tuple_new_reserved",
        ).map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or_else(|| "pyib_tuple_new_reserved returned void".to_owned())?.into_float_value()
    } else {
        allocate_list_reserved(state, unit, items.len())?
    };
    let sequence = RuntimeValue::new(id, tag_const(state, tag));
    if items.is_empty() {
        return Ok(sequence);
    }

    let index = emit_id_index(state, id, "seq_build_id")?;
    let value_base = emit_list_value_base(state, unit, index)?;
    let tag_base = emit_list_tag_base(state, unit, index)?;
    for (offset, item) in items.iter().enumerate() {
        let offset = state.i32_type.const_int(offset as u64, false);
        let value_ptr = unsafe {
            state
                .builder
                .build_in_bounds_gep(state.f64_type, value_base, &[offset], "seq_value_ptr")
                .map_err(builder_error)?
        };
        let tag_ptr = unsafe {
            state
                .builder
                .build_in_bounds_gep(state.i32_type, tag_base, &[offset], "seq_tag_ptr")
                .map_err(builder_error)?
        };
        state
            .builder
            .build_store(value_ptr, item.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, item.tag())
            .map_err(builder_error)?;
    }
    let length_ptr = emit_list_length_ptr(state, unit, index)?;
    state
        .builder
        .build_store(
            length_ptr,
            state.i32_type.const_int(items.len() as u64, false),
        )
        .map_err(builder_error)?;
    Ok(sequence)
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


/// Copy `source` into a fresh list and push it wearing `target_tag`.
/// `pyib_list_copy` in runtime/containers.c.
///
/// One walk serves `list(xs)`, `tuple(xs)`, `xs.copy()` and `reversed(xs)`:
/// the copy is the same either way, and only the tag the caller asks for and
/// the direction differ.
pub(crate) fn emit_list_copy<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    source: RuntimeValue<'ctx>,
    reverse: bool,
    target_tag: u64,
) -> Result<(), String> {
    let target_id = state
        .builder
        .build_call(
            state.rt.get("pyib_list_copy"),
            &[
                source.payload().into(),
                state.context.bool_type().const_int(reverse as u64, false).into(),
            ],
            "list_copy",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_copy returned void".to_owned())?
        .into_float_value();
    let target = RuntimeValue::new(target_id, tag_const(state, target_tag));
    push_value(state, unit, target)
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
        .or_else(|| iter_marker.runtime.tag().get_zero_extended_constant());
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
    let value_ptr = entry_alloca(state, state.f64_type, "iter_string_item_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "iter_string_item_tag")?;
    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            iter_marker.tag(),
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
            .build_store(value_ptr, item.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, item.tag())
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
    Ok(RuntimeValue::new(value, tag))
}

/// The element of a range, list, tuple, or dict at position `current`.
fn emit_sequence_iter_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iter_marker: RuntimeValue<'ctx>,
    current: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    if !state.uses_list && !state.uses_dict {
        // Nothing else can be iterated here, so this is a range counter: an int.
        return Ok(RuntimeValue::new(current, tag_const(state, TAG_INT)));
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
    let value_ptr = entry_alloca(state, state.f64_type, "iter_item_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "iter_item_tag")?;
    // Lists and tuples share the same storage; a dict's keys live in a
    // separate table entirely, so the wrong one is read at the same index --
    // hence the explicit tag check rather than falling through. Only ranges
    // yield the raw counter.
    let is_range = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            iter_marker.tag(),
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
                    iter_marker.tag(),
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
                .build_store(value_ptr, item.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag_ptr, item.tag())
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
        // dict table id
        let dict_id = emit_id_index(state, iter_marker.payload(), "dict_iter_id")?;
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
            .build_store(value_ptr, item.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, item.tag())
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
        .build_store(tag_ptr, tag_const(state, TAG_INT))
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
    Ok(RuntimeValue::new(value, tag))
}

pub(crate) fn emit_list_append_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_call(
            state.rt.get("pyib_list_append"),
            &[list.payload().into(), value.payload().into(), value.tag().into()],
            "list_append",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// `xs.pop()`, always from the end -- `pop(i)` is not supported.
///
/// Only the removal moves: the emptiness check has to stay here because it
/// raises, and reading the last element is two loads. `pyib_list_delete_at` on
/// the last index shifts nothing, so this is the same work it always was, with
/// one place that knows how a list shortens.
pub(crate) fn emit_list_pop_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let len = emit_list_length(state, unit, list)?;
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
        .build_call(
            state.rt.get("pyib_list_delete_at"),
            &[list.payload().into(), index.into()],
            "list_pop_delete",
        )
        .map_err(builder_error)?;
    Ok(value)
}

/// `xs.insert(i, v)`. The shift is `pyib_list_insert_at`.
///
/// The index conversion stays here and stays *unsigned*, which is what the
/// emitted version did -- so a negative index is not Python's clamp-to-zero but
/// a very large one. Preserved rather than fixed, because changing it is a
/// behaviour change that belongs with the other negative-index work.
pub(crate) fn emit_list_insert<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    super::ir_codegen::refuse_bigint(state, index, "list.insert() index")?;
    let insert_pos = float_to_i32(state, index.payload(), "insert_index")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_list_insert_at"),
            &[
                list.payload().into(),
                insert_pos.into(),
                value.payload().into(),
                value.tag().into(),
            ],
            "list_insert_at",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// `xs.remove(v)`. The scan is `pyib_list_find` and the shift
/// `pyib_list_delete_at`; what stays here is the raise, which the runtime
/// cannot do -- the same split `str.index` already uses.
pub(crate) fn emit_list_remove<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let found = state
        .builder
        .build_call(
            state.rt.get("pyib_list_find"),
            &[list.payload().into(), needle.payload().into(), needle.tag().into()],
            "remove_find",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_find returned void".to_owned())?
        .into_float_value();
    // Signed, so the -1 sentinel survives the conversion.
    let index = state
        .builder
        .build_float_to_signed_int(found, state.i32_type, "remove_index")
        .map_err(builder_error)?;
    let not_found = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            index,
            state.i32_type.const_zero(),
            "remove_not_found",
        )
        .map_err(builder_error)?;

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing current function for list remove".to_owned())?;
    let not_found_bb = state.context.append_basic_block(function, "remove_not_found");
    let shift_bb = state.context.append_basic_block(function, "remove_found");
    let after_bb = state.context.append_basic_block(function, "remove_after");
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
    state
        .builder
        .build_call(
            state.rt.get("pyib_list_delete_at"),
            &[list.payload().into(), index.into()],
            "list_delete_at",
        )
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
    // list table id
    let id = emit_id_index(state, list.payload(), "clear_list_id")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    state
        .builder
        .build_store(len_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    Ok(())
}

/// `xs.extend(ys)`. `pyib_list_extend` in runtime/containers.c.
pub(crate) fn emit_list_extend_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    source: RuntimeValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_call(
            state.rt.get("pyib_list_extend"),
            &[list.payload().into(), source.payload().into()],
            "list_extend",
        )
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_list_pop_at_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    super::ir_codegen::refuse_bigint(state, index, "list.pop() index")?;
    // list table id
    let id = emit_id_index(state, list.payload(), "pop_idx_list_id")?;
    let pop_idx = float_to_i32(state, index.payload(), "pop_idx_index")?;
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
    let shift_i_ptr = entry_alloca(state, state.i32_type, "pop_idx_shift_i")?;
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



/// How many elements equal `needle`. `pyib_list_count` in
/// runtime/containers.c, which compares with `pyib_deep_equal` -- the same rule
/// `emit_runtime_equal` reached anyway here, since an element's tag is a load
/// rather than a compile-time constant.
pub(crate) fn emit_list_count_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_list_count"),
            &[list.payload().into(), needle.payload().into(), needle.tag().into()],
            "list_count",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_count returned void".to_owned())?
        .into_float_value())
}

pub(crate) fn require_list_receiver<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>,
    instruction: &PyInstruction, value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let list = string_argument_has_tag(state, value, TAG_LIST)?;
    let tuple = string_argument_has_tag(state, value, TAG_TUPLE)?;
    let valid = state.builder.build_or(list, tuple, "sequence_receiver").map_err(builder_error)?;
    require_string_argument(state, unit, instruction, valid, EXC_CODE_ATTRIBUTE,
        "sequence method requires a list or tuple receiver")
}

pub(crate) fn emit_list_index_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<FloatValue<'ctx>, String> {
    if !(1..=3).contains(&args.len()) {
        return Err(error_at(
            instruction,
            "list.index() takes one to three arguments",
        ));
    }
    require_list_receiver(state, unit, instruction, list)?;
    let needle = args[0].runtime;
    let mut bounds = [
        state.f64_type.const_zero(),
        state.f64_type.const_float(i32::MAX as f64),
    ];
    for (index, arg) in args.iter().skip(1).enumerate() {
        super::ir_codegen::refuse_bigint(state, arg.runtime, "list.index() bounds")?;
        bounds[index] = require_integer_argument(state, unit, instruction, arg.runtime)?;
    }
    let result = state
        .builder
        .build_call(
            state.rt.get("pyib_list_find_range"),
            &[
                list.payload().into(),
                needle.payload().into(),
                needle.tag().into(),
                bounds[0].into(),
                bounds[1].into(),
            ],
            "list_index",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_find_range returned void".to_owned())?
        .into_float_value();
    emit_propagation_check(state, unit, instruction)?;
    let found = state
        .builder
        .build_float_compare(
            FloatPredicate::OGE,
            result,
            state.f64_type.const_zero(),
            "list_index_found",
        )
        .map_err(builder_error)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .unwrap();
    let missing = state
        .context
        .append_basic_block(function, "list_index_missing");
    let ok = state.context.append_basic_block(function, "list_index_ok");
    state
        .builder
        .build_conditional_branch(found, ok, missing)
        .map_err(builder_error)?;
    state.builder.position_at_end(missing);
    if state.uses_exceptions {
        let tuple = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                list.tag(),
                tag_const(state, TAG_TUPLE),
                "index_receiver_tuple",
            )
            .map_err(builder_error)?;
        let tuple_error = state
            .context
            .append_basic_block(function, "tuple_index_missing");
        let list_error = state
            .context
            .append_basic_block(function, "list_index_message");
        state
            .builder
            .build_conditional_branch(tuple, tuple_error, list_error)
            .map_err(builder_error)?;
        state.builder.position_at_end(tuple_error);
        emit_raise_builtin(
            state,
            unit,
            instruction,
            EXC_CODE_VALUE,
            "tuple.index(x): x not in tuple",
        )?;
        state.builder.position_at_end(list_error);
        let repr = state
            .builder
            .build_call(
                state.rt.get("pyib_repr_of"),
                &[needle.payload().into(), needle.tag().into()],
                "index_needle_repr",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_repr_of returned void".to_owned())?
            .into_float_value();
        emit_propagation_check(state, unit, instruction)?;
        let suffix = runtime_string_value(state, string_id(state, " is not in list")?)?;
        let message = state
            .builder
            .build_call(
                state.rt.get("pyib_str_concat"),
                &[repr.into(), suffix.payload().into()],
                "index_error_message",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_str_concat returned void".to_owned())?
            .into_float_value();
        let code = state.i32_type.const_int(EXC_CODE_VALUE, false);
        let args_id = allocate_list(state, unit)?;
        emit_list_append_value(
            state,
            unit,
            RuntimeValue::new(args_id, tag_const(state, TAG_TUPLE)),
            RuntimeValue::new(message, tag_const(state, TAG_STRING)),
        )?;
        let instance = emit_new_exception_call(state, code, message, args_id)?;
        store_raised(state, code, instance)?;
        emit_raise_transfer(state, unit, instruction)?;
    } else {
        emit_trap(state, "list.index(): value is not in list")?;
    }
    state.builder.position_at_end(ok);
    Ok(result)
}

/// `xs.sort()`, in place. `pyib_list_sort` in runtime/containers.c.
///
/// This was a bubble sort emitted at every call site: `length` outer passes with
/// no early exit, so each one ran `length * length` comparisons and each
/// comparison was a call. The runtime does a stable merge instead.
pub(crate) fn emit_list_sort<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_call(state.rt.get("pyib_list_sort"), &[list.payload().into()], "list_sort")
        .map_err(builder_error)?;
    Ok(())
}

/// `xs.reverse()`, in place. `pyib_list_reverse` in runtime/containers.c.
pub(crate) fn emit_list_reverse_in_place<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_call(
            state.rt.get("pyib_list_reverse"),
            &[list.payload().into()],
            "list_reverse",
        )
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_list_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    // list table id
    let id = emit_id_index(state, list.payload(), "list_len_id")?;
    let ptr = emit_list_length_ptr(state, unit, id)?;
    Ok(state
        .builder
        .build_load(state.i32_type, ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value())
}

/// Convert a user-supplied subscript index to a concrete list offset,
/// applying Python's negative-index convention (`a[-1]` == `a[len - 1]`).
/// Keep the full supported integer width until after bounds validation: an
/// out-of-range float-to-i32 conversion is LLVM poison, not a checked error.
/// When `bounds` names the instruction and message, raise IndexError if the
/// offset lands outside the sequence. Already-clamped slice indices pass None.
pub(crate) fn emit_normalize_list_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index_val: FloatValue<'ctx>,
    name: &str,
    bounds: Option<(&PyInstruction, &str)>,
) -> Result<IntValue<'ctx>, String> {
    let wide_type = state.context.i64_type();
    let raw = state
        .builder
        .build_float_to_signed_int(index_val, wide_type, &format!("{name}_raw"))
        .map_err(builder_error)?;
    let is_negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            raw,
            wide_type.const_zero(),
            &format!("{name}_is_neg"),
        )
        .map_err(builder_error)?;
    let len = emit_list_length(state, unit, list)?;
    let len = state
        .builder
        .build_int_s_extend(len, wide_type, &format!("{name}_length"))
        .map_err(builder_error)?;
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
    state
        .builder
        .build_int_truncate(index, state.i32_type, &format!("{name}_offset"))
        .map_err(builder_error)
}

pub(crate) fn emit_list_load_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // list table id
    let id = emit_id_index(state, list.payload(), "list_load_id")?;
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
    Ok(RuntimeValue::new(value, tag))
}

pub(crate) fn emit_list_store_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    // list table id
    let id = emit_id_index(state, list.payload(), "list_store_id")?;
    let value_ptr = emit_list_value_ptr(state, unit, id, index)?;
    let tag_ptr = emit_list_tag_ptr(state, unit, id, index)?;
    state
        .builder
        .build_store(value_ptr, value.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, value.tag())
        .map_err(builder_error)?;
    Ok(())
}

/// One table slot, indexed by an id that has already had its generation masked
/// off at the conversion site (`emit_id_index`).
///
/// Deliberately unchecked: the emitter does no bounds or generation check here,
/// because the runtime's own accessors do both (`pyib_id_index_checked`), and a
/// second check in generated code is the same cost paid twice. This is a cost
/// decision, not an oversight -- Task 5 measures whether the fast path should
/// check for itself.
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


#[derive(Clone, Copy)]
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
        .payload()
        .get_constant()
        .map(|(value, _)| value as u32)
        .or(known_slice_id)
        .and_then(|id| unit.slice_slots.get(&id).copied())
}

/// The six slice operands read out of a slice *object*: its row holds start,
/// stop and step, each None when it was omitted.
pub(crate) fn emit_slice_object_operands<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<SliceOperands<'ctx>, String> {
    let mut parts = Vec::with_capacity(3);
    for position in 0..3u64 {
        let part = emit_list_load_index(state, unit, key, state.i32_type.const_int(position, false))?;
        let none = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            part.tag(), tag_const(state, TAG_NONE), "slice_part_none").map_err(builder_error)?;
        let none = state.builder.build_int_z_extend(none, state.i32_type, "slice_part_none_i32")
            .map_err(builder_error)?;
        parts.push((part.payload(), none));
    }
    Ok(SliceOperands {
        start_val: parts[0].0,
        start_none: parts[0].1,
        end_val: parts[1].0,
        end_none: parts[1].1,
        step_val: parts[2].0,
        step_none: parts[2].1,
    })
}

/// A slice object for `start:stop:step`, the key `__getitem__` receives.
/// An omitted bound is None, as CPython's `slice` stores it.
pub(crate) fn emit_slice_object<'ctx>(
    state: &mut CompilerState<'ctx>,
    bounds: [(RuntimeValue<'ctx>, bool); 3],
) -> Result<RuntimeValue<'ctx>, String> {
    let mut args = Vec::with_capacity(6);
    for (value, omitted) in bounds {
        if omitted {
            args.push(state.f64_type.const_zero().into());
            args.push(tag_const(state, TAG_NONE).into());
        } else {
            args.push(value.payload().into());
            args.push(value.tag().into());
        }
    }
    let id = state.builder.build_call(state.rt.get("pyib_slice_new"), &args, "slice_new")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_slice_new returned void")?.into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_SLICE)))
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

/// Kinds no emitted slice handles: `pyib_value_getslice` slices a range,
/// fails a dict's key lookup, and raises "not subscriptable" for the rest.
const PROTOCOL_SLICE_TAGS: [u64; 10] = [
    TAG_NONE, TAG_INT, TAG_FLOAT, TAG_BOOL, TAG_SET, TAG_OBJECT, TAG_RANGE, TAG_BIGINT, TAG_COMPLEX,
    TAG_DICT,
];

pub(crate) fn emit_list_slice_operands<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // A string slices in characters through its own runtime helper; the list
    // machinery below would read the list tables with a string id and hand
    // back whichever list row that id names. Settled at compile time where
    // the tag is a constant, and branched on at runtime where it is not, so an
    // unsettled value that turns out to be a string still gets a string.
    match list.tag().get_zero_extended_constant() {
        Some(TAG_STRING) => return emit_str_slice_operands(state, list, operands),
        Some(tag) if PROTOCOL_SLICE_TAGS.contains(&tag) => {
            return emit_protocol_getslice(state, unit, list, operands)
        }
        Some(_) => return emit_sequence_slice_operands(state, unit, instruction, list, operands),
        None => {}
    }
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("missing function for untyped slice")?;
    let string_bb = state.context.append_basic_block(function, "slice_untyped_string");
    let other_bb = state.context.append_basic_block(function, "slice_untyped_other");
    let done_bb = state.context.append_basic_block(function, "slice_untyped_done");
    let payload = entry_alloca(state, state.f64_type, "untyped_slice")?;
    let tag = entry_alloca(state, state.i32_type, "untyped_slice_tag")?;
    let is_string = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        list.tag(), tag_const(state, TAG_STRING), "slice_untyped_is_string").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_string, string_bb, other_bb).map_err(builder_error)?;
    state.builder.position_at_end(string_bb);
    let string = emit_str_slice_operands(state, list, operands)?;
    state.builder.build_store(payload, string.payload()).map_err(builder_error)?;
    state.builder.build_store(tag, string.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    state.builder.position_at_end(other_bb);
    let slow = emit_tag_in(state, list.tag(), &PROTOCOL_SLICE_TAGS)?;
    let fast = state.builder.build_not(slow, "slice_is_sequence").map_err(builder_error)?;
    let other = emit_branch_value(
        state,
        unit,
        fast,
        |state, unit| emit_sequence_slice_operands(state, unit, instruction, list, operands),
        |state, unit| emit_protocol_getslice(state, unit, list, operands),
    )?;
    state.builder.build_store(payload, other.payload()).map_err(builder_error)?;
    state.builder.build_store(tag, other.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    state.builder.position_at_end(done_bb);
    let payload = state.builder.build_load(state.f64_type, payload, "untyped_slice_result")
        .map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag, "untyped_slice_result_tag")
        .map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// `s[a:b:c]` on a string, through `pyib_str_slice`, which counts in
/// characters as CPython does. The result is a fresh heap string.
pub(crate) fn emit_str_slice_operands<'ctx>(
    state: &mut CompilerState<'ctx>,
    string: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let zero = state.i32_type.const_zero();
    let omitted = |flag: IntValue<'ctx>, name: &str| {
        state.builder.build_int_compare(inkwell::IntPredicate::NE, flag, zero, name)
            .map_err(builder_error)
    };
    let start_none = omitted(operands.start_none, "str_slice_start_none")?;
    let end_none = omitted(operands.end_none, "str_slice_end_none")?;
    let step_none = omitted(operands.step_none, "str_slice_step_none")?;
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_str_slice"),
            &[
                string.payload().into(),
                operands.start_val.into(),
                start_none.into(),
                operands.end_val.into(),
                end_none.into(),
                operands.step_val.into(),
                step_none.into(),
            ],
            "str_slice",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_slice returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// Every non-string sequence: a list, tuple or bytes through the list
/// machinery, and an array as a view.
fn emit_sequence_slice_operands<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    list: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    if list.tag().get_zero_extended_constant().is_none()
        && state.import_names.values().any(|module| module == "pyib_capi")
    {
        let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
            .ok_or("missing function for extension array slice")?;
        let array_bb = state.context.append_basic_block(function, "slice_extension_array");
        let other_bb = state.context.append_basic_block(function, "slice_extension_other");
        let done_bb = state.context.append_basic_block(function, "slice_extension_done");
        let payload = entry_alloca(state, state.f64_type, "extension_slice")?;
        let tag = entry_alloca(state, state.i32_type, "extension_slice_tag")?;
        let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            list.tag(), tag_const(state, TAG_ARRAY), "slice_extension_is_array").map_err(builder_error)?;
        state.builder.build_conditional_branch(is_array, array_bb, other_bb).map_err(builder_error)?;
        state.builder.position_at_end(array_bb);
        let array = emit_array_slice(state, unit, instruction, list, operands)?;
        state.builder.build_store(payload, array.payload()).map_err(builder_error)?;
        state.builder.build_store(tag, array.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        state.builder.position_at_end(other_bb);
        let other = emit_plain_list_slice_operands(state, unit, instruction, list, operands)?;
        state.builder.build_store(payload, other.payload()).map_err(builder_error)?;
        state.builder.build_store(tag, other.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        state.builder.position_at_end(done_bb);
        let payload = state.builder.build_load(state.f64_type, payload, "extension_slice_result")
            .map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, tag, "extension_slice_result_tag")
            .map_err(builder_error)?.into_int_value();
        return Ok(RuntimeValue::new(payload, tag));
    }
    emit_plain_list_slice_operands(state, unit, instruction, list, operands)
}

fn emit_plain_list_slice_operands<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>, instruction: &PyInstruction,
    list: RuntimeValue<'ctx>, operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // A slice of an array is a *view* rather than a copy, and it comes out of
    // the array table -- so it leaves here before any of the list machinery
    // below. Routed off the runtime tag, which is a constant wherever the
    // lattice settled the receiver.
    if list.tag().get_zero_extended_constant() == Some(TAG_ARRAY) {
        return emit_array_slice(state, unit, instruction, list, operands);
    }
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

    let step_is_positive = state.builder
        .build_float_compare(FloatPredicate::OGT, actual_step, zero_f64, "step_positive")
        .map_err(builder_error)?;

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
            list.tag(),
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
    let source_is_bytes = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        list.tag(), tag_const(state, TAG_BYTES), "slice_source_is_bytes").map_err(builder_error)?;
    let target_tag = state.builder.build_select(source_is_bytes, tag_const(state, TAG_BYTES),
        target_tag, "slice_bytes_tag").map_err(builder_error)?.into_int_value();
    let target = RuntimeValue::new(target_id, target_tag);

    let step_i32 = state
        .builder
        .build_float_to_signed_int(actual_step, state.i32_type, "step_i32")
        .map_err(builder_error)?;

    let current_ptr = entry_alloca(state, state.i32_type, "slice_current")?;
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

/// `bytes` of storage for a buffer that will become a string.
///
/// Not `emit_malloc`: a string buffer is freed by `pyib_str_release`, which
/// reads the size-class header `pyib_str_alloc` writes ahead of it. A buffer
/// from plain `malloc` has no such header, so releasing one would push a block
/// onto a free list chosen by whatever bytes happened to precede it. Container
/// storage does not come through here: lists and dicts are allocated by the
/// runtime, which reaches the pool directly.
pub(crate) fn emit_str_alloc<'ctx>(
    state: &mut CompilerState<'ctx>,
    bytes: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get("pyib_str_alloc"), &[bytes.into()], name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_alloc returned void".to_owned())?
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

/// An iterable argument as a list row, for the emitters whose runtime half
/// reads one (`str.join`, `list.extend`). A list passes through. A generator
/// -- `"".join(f(x) for x in xs)`, the commonest shape -- is drained here,
/// since that runs emitted code; anything else (a tuple, set, dict, str) is
/// materialised by `pyib_iterable_borrow`. When the kind is only known at run
/// time, both are emitted behind a tag test. Handing a non-list payload over
/// as a list id read another table's row: "list id 0 is out of range".
pub(crate) fn emit_iterable_as_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    match value.known_tag {
        Some(TAG_LIST) => Ok(value.runtime),
        Some(TAG_GENERATOR) => emit_drain_generator(state, unit, value.runtime),
        // Everything else -- settled or not -- through the protocol, which
        // hands a list back as itself, materialises the other iterables, and
        // raises CPython's TypeError for what cannot be iterated. A generator
        // that arrives untyped is drained first, in programs that have one.
        _ => {
            let list = emit_dynamic_iterable(state, unit, value.runtime, "pyib_value_iter_list", None)?;
            Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
        }
    }
}
