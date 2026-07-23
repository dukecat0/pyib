fn emit_build_map<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "BUILD_MAP missing item count"))?;
    let mut items = Vec::with_capacity(count);
    for _ in 0..count {
        let value = pop_value(state, unit)?;
        let key = pop_value(state, unit)?;
        items.push((key, value));
    }
    items.reverse();

    let id = allocate_dict(state, unit)?;
    let dict = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(id, state.f64_type, "dict_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_DICT),
    };
    for (key, value) in items {
        emit_dict_store_key(state, unit, dict, key, value)?;
    }
    push_value(state, unit, dict)
}

fn emit_build_const_key_map<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "BUILD_CONST_KEY_MAP missing item count"))?;
    let keys = pop_value(state, unit)?;

    let mut values = Vec::with_capacity(count);
    for _ in 0..count {
        values.push(pop_value(state, unit)?);
    }
    values.reverse();

    let id = allocate_dict(state, unit)?;
    let dict = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(id, state.f64_type, "const_key_dict_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_DICT),
    };
    for (idx, value) in values.into_iter().enumerate() {
        let key = emit_list_load_index(
            state,
            unit,
            keys,
            state.i32_type.const_int(idx as u64, false),
        )?;
        emit_dict_store_key(state, unit, dict, key, value)?;
    }
    push_value(state, unit, dict)
}

fn allocate_dict<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let id = state
        .builder
        .build_load(state.i32_type, unit.next_dict_id_ptr, "dict_id")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "next_dict_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.next_dict_id_ptr, next)
        .map_err(builder_error)?;
    emit_grow_id_table(
        state,
        id,
        unit.dict_table_capacity_ptr,
        &[
            unit.dict_key_values_ptr,
            unit.dict_key_tags_ptr,
            unit.dict_values_ptr,
            unit.dict_value_tags_ptr,
        ],
        &[unit.dict_lengths_ptr, unit.dict_capacities_ptr],
        INITIAL_DICT_TABLE_CAPACITY,
        "dict",
    )?;
    let len_ptr = emit_dict_length_ptr(state, unit, id)?;
    state
        .builder
        .build_store(len_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    let capacity = state
        .i32_type
        .const_int(INITIAL_DICT_CAPACITY, false);
    let capacity_ptr = emit_dict_capacity_ptr(state, unit, id)?;
    state
        .builder
        .build_store(capacity_ptr, capacity)
        .map_err(builder_error)?;

    let value_bytes = state
        .i32_type
        .const_int(INITIAL_DICT_CAPACITY * 8, false);
    let tag_bytes = state
        .i32_type
        .const_int(INITIAL_DICT_CAPACITY * 4, false);
    let key_values = emit_malloc(state, value_bytes, "dict_key_values_alloc")?;
    let key_tags = emit_malloc(state, tag_bytes, "dict_key_tags_alloc")?;
    let values = emit_malloc(state, value_bytes, "dict_values_alloc")?;
    let value_tags = emit_malloc(state, tag_bytes, "dict_value_tags_alloc")?;
    state
        .builder
        .build_store(emit_dict_key_values_slot(state, unit, id)?, key_values)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_dict_key_tags_slot(state, unit, id)?, key_tags)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_dict_values_slot(state, unit, id)?, values)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_dict_value_tags_slot(state, unit, id)?, value_tags)
        .map_err(builder_error)?;
    Ok(id)
}

fn emit_dict_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let id = float_to_i32(state, dict.value, "dict_len_id")?;
    let ptr = emit_dict_length_ptr(state, unit, id)?;
    Ok(state
        .builder
        .build_load(state.i32_type, ptr, "dict_len")
        .map_err(builder_error)?
        .into_int_value())
}

fn emit_dict_load_key<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, dict.value, "dict_load_id")?;
    let len = emit_dict_length(state, unit, dict)?;
    let index = emit_dict_find_index(state, unit, id, len, key)?;
    let value_ptr = emit_dict_value_ptr(state, unit, id, index)?;
    let tag_ptr = emit_dict_value_tag_ptr(state, unit, id, index)?;
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "dict_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "dict_value_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

fn emit_dict_store_key<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, dict.value, "dict_store_id")?;
    let len_ptr = emit_dict_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "dict_len")
        .map_err(builder_error)?
        .into_int_value();
    let found = emit_dict_find_index(state, unit, id, len, key)?;
    let not_found = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            found,
            state.i32_type.const_int(u32::MAX as u64, false),
            "dict_not_found",
        )
        .map_err(builder_error)?;
    emit_ensure_dict_capacity(state, unit, id, len)?;
    let index = state
        .builder
        .build_select(not_found, len, found, "dict_store_index")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_store(emit_dict_key_value_ptr(state, unit, id, index)?, key.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_dict_key_tag_ptr(state, unit, id, index)?, key.tag)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_dict_value_ptr(state, unit, id, index)?, value.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_dict_value_tag_ptr(state, unit, id, index)?, value.tag)
        .map_err(builder_error)?;
    let new_len = state
        .builder
        .build_int_add(len, state.i32_type.const_int(1, false), "dict_len_inc")
        .map_err(builder_error)?;
    let next_len = state
        .builder
        .build_select(not_found, new_len, len, "dict_next_len")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_store(len_ptr, next_len)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_dict_find_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    len: IntValue<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "dict_find_i")
        .map_err(builder_error)?;
    let result_ptr = state
        .builder
        .build_alloca(state.i32_type, "dict_find_result")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.i32_type.const_int(u32::MAX as u64, false))
        .map_err(builder_error)?;
    emit_counted_loop(state, "dict_find", index_ptr, len, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "dict_find_index")
            .map_err(builder_error)?
            .into_int_value();
        let result = state
            .builder
            .build_load(state.i32_type, result_ptr, "dict_find_current")
            .map_err(builder_error)?
            .into_int_value();
        let not_found_yet = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                result,
                state.i32_type.const_int(u32::MAX as u64, false),
                "dict_find_not_found_yet",
            )
            .map_err(builder_error)?;
        let candidate = RuntimeValue {
            value: state
                .builder
                .build_load(
                    state.f64_type,
                    emit_dict_key_value_ptr(state, unit, id, index)?,
                    "dict_key_value",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_key_tag_ptr(state, unit, id, index)?,
                    "dict_key_tag",
                )
                .map_err(builder_error)?
                .into_int_value(),
        };
        let eq = emit_runtime_equal(state, candidate, key)?;
        let should_store = state
            .builder
            .build_and(not_found_yet, eq, "dict_find_should_store")
            .map_err(builder_error)?;
        let next_result = state
            .builder
            .build_select(should_store, index, result, "dict_find_next_result")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(result_ptr, next_result)
            .map_err(builder_error)?;
        Ok(())
    })?;
    Ok(state
        .builder
        .build_load(state.i32_type, result_ptr, "dict_find_result")
        .map_err(builder_error)?
        .into_int_value())
}

fn emit_dict_key_at<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_load(state.f64_type, emit_dict_key_value_ptr(state, unit, id, index)?, "dict_iter_key")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, emit_dict_key_tag_ptr(state, unit, id, index)?, "dict_iter_key_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

fn emit_dict_value_at<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_load(state.f64_type, emit_dict_value_ptr(state, unit, id, index)?, "dict_iter_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, emit_dict_value_tag_ptr(state, unit, id, index)?, "dict_iter_value_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

/// Lowers `dict.keys()`/`.values()`/`.items()`/`.get()`. The receiver has
/// already been re-pushed by `emit_load_attr`, so pop it back off here.
fn emit_dict_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    match name {
        "keys" | "values" => {
            if !args.is_empty() {
                return Err(error_at(instruction, format!("{name} expects no arguments")));
            }
            emit_dict_collect(state, unit, receiver, name == "values")
        }
        "items" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "items expects no arguments"));
            }
            emit_dict_items(state, unit, receiver)
        }
        "get" => {
            if args.is_empty() || args.len() > 2 {
                return Err(error_at(instruction, "get expects one or two arguments"));
            }
            let default = if args.len() == 2 {
                args[1].runtime
            } else {
                RuntimeValue {
                    value: state.f64_type.const_float(0.0),
                    tag: tag_const(state, TAG_NONE),
                }
            };
            let value = emit_dict_get(state, unit, receiver, args[0].runtime, default)?;
            push_value(state, unit, value)
        }
        _ => Err(error_at(
            instruction,
            format!("dict method '{name}' is not supported"),
        )),
    }
}

/// Builds a fresh list containing every key (or value) of `dict`, in insertion
/// order. Backs `.keys()` and `.values()`; the result is a plain list so it can
/// be iterated, `len`'d, or converted with `list(...)`.
fn emit_dict_collect<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    want_values: bool,
) -> Result<(), String> {
    let target_id = allocate_list(state, unit)?;
    let target = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(target_id, state.f64_type, "dict_view_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    let length = emit_dict_length(state, unit, dict)?;
    let id = float_to_i32(state, dict.value, "dict_view_id")?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "dict_view_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "dict_view", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "dict_view_index")
            .map_err(builder_error)?
            .into_int_value();
        let item = if want_values {
            emit_dict_value_at(state, unit, id, index)?
        } else {
            emit_dict_key_at(state, unit, id, index)?
        };
        emit_list_append_value(state, unit, target, item)
    })?;
    push_value(state, unit, target)
}

/// Builds a list of `(key, value)` tuples for `.items()`, one two-element tuple
/// per entry in insertion order.
fn emit_dict_items<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let target_id = allocate_list(state, unit)?;
    let target = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(target_id, state.f64_type, "dict_items_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    let length = emit_dict_length(state, unit, dict)?;
    let id = float_to_i32(state, dict.value, "dict_items_id")?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "dict_items_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "dict_items", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "dict_items_index")
            .map_err(builder_error)?
            .into_int_value();
        let key = emit_dict_key_at(state, unit, id, index)?;
        let value = emit_dict_value_at(state, unit, id, index)?;
        let tuple_id = allocate_list(state, unit)?;
        let tuple = RuntimeValue {
            value: state
                .builder
                .build_unsigned_int_to_float(tuple_id, state.f64_type, "dict_item_tuple_id_f64")
                .map_err(builder_error)?,
            tag: tag_const(state, TAG_TUPLE),
        };
        emit_list_append_value(state, unit, tuple, key)?;
        emit_list_append_value(state, unit, tuple, value)?;
        emit_list_append_value(state, unit, target, tuple)
    })?;
    push_value(state, unit, target)
}

/// Lowers `dict.get(key[, default])`. Returns the stored value when the key is
/// present, otherwise `default` (None when omitted). The value buffers are
/// always allocated with a non-zero capacity, so loading at a clamped index is
/// safe even on a miss and lets us avoid a branch.
fn emit_dict_get<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    default: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, dict.value, "dict_get_id")?;
    let len = emit_dict_length(state, unit, dict)?;
    let index = emit_dict_find_index(state, unit, id, len, key)?;
    let not_found = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            index,
            state.i32_type.const_int(u32::MAX as u64, false),
            "dict_get_not_found",
        )
        .map_err(builder_error)?;
    let safe_index = state
        .builder
        .build_select(not_found, state.i32_type.const_zero(), index, "dict_get_index")
        .map_err(builder_error)?
        .into_int_value();
    let found = emit_dict_value_at(state, unit, id, safe_index)?;
    let value = state
        .builder
        .build_select(not_found, default.value, found.value, "dict_get_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_select(not_found, default.tag, found.tag, "dict_get_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

fn emit_free_dicts<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<(), String> {
    let count = state
        .builder
        .build_load(state.i32_type, unit.next_dict_id_ptr, "dict_free_count")
        .map_err(builder_error)?
        .into_int_value();
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "dict_free_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "dict_free", index_ptr, count, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "dict_free_index")
            .map_err(builder_error)?
            .into_int_value();
        for ptr in [
            emit_dict_key_values_base(state, unit, index)?,
            emit_dict_key_tags_base(state, unit, index)?,
            emit_dict_values_base(state, unit, index)?,
            emit_dict_value_tags_base(state, unit, index)?,
        ] {
            state
                .builder
                .build_call(state.free_fn, &[ptr.into()], "free_dict_buffer")
                .map_err(builder_error)?;
        }
        Ok(())
    })?;
    emit_free_id_tables(
        state,
        unit.dict_table_capacity_ptr,
        unit.next_dict_id_ptr,
        &[
            unit.dict_key_values_ptr,
            unit.dict_key_tags_ptr,
            unit.dict_values_ptr,
            unit.dict_value_tags_ptr,
            unit.dict_lengths_ptr,
            unit.dict_capacities_ptr,
        ],
        "dict",
    )
}

fn emit_ensure_dict_capacity<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<(), String> {
    let capacity_ptr = emit_dict_capacity_ptr(state, unit, id)?;
    let capacity = state
        .builder
        .build_load(state.i32_type, capacity_ptr, "dict_capacity")
        .map_err(builder_error)?
        .into_int_value();
    let needs_growth = state
        .builder
        .build_int_compare(inkwell::IntPredicate::UGE, index, capacity, "dict_needs_growth")
        .map_err(builder_error)?;
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block while growing dict".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function while growing dict".to_owned())?;
    let grow_bb = state.context.append_basic_block(function, "dict_grow");
    let after_bb = state.context.append_basic_block(function, "dict_grow_after");
    state
        .builder
        .build_conditional_branch(needs_growth, grow_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(grow_bb);
    let doubled = state
        .builder
        .build_int_mul(capacity, state.i32_type.const_int(2, false), "dict_capacity_doubled")
        .map_err(builder_error)?;
    let value_bytes = state
        .builder
        .build_int_mul(doubled, state.i32_type.const_int(8, false), "dict_value_bytes")
        .map_err(builder_error)?;
    let tag_bytes = state
        .builder
        .build_int_mul(doubled, state.i32_type.const_int(4, false), "dict_tag_bytes")
        .map_err(builder_error)?;
    for (slot, bytes, name) in [
        (emit_dict_key_values_slot(state, unit, id)?, value_bytes, "dict_key_values"),
        (emit_dict_key_tags_slot(state, unit, id)?, tag_bytes, "dict_key_tags"),
        (emit_dict_values_slot(state, unit, id)?, value_bytes, "dict_values"),
        (emit_dict_value_tags_slot(state, unit, id)?, tag_bytes, "dict_value_tags"),
    ] {
        let old = state
            .builder
            .build_load(state.ptr_type, slot, name)
            .map_err(builder_error)?
            .into_pointer_value();
        let new = emit_realloc(state, old, bytes, name)?;
        state
            .builder
            .build_store(slot, new)
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_store(capacity_ptr, doubled)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    Ok(())
}

fn emit_dict_length_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_i32_slot(state, unit.dict_lengths_ptr, id, "dict_length_ptr")
}

fn emit_dict_capacity_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_i32_slot(state, unit.dict_capacities_ptr, id, "dict_capacity_ptr")
}

fn emit_dict_i32_slot<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(state, base, state.i32_type.into(), id, name)
}

fn emit_dict_key_values_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_key_values_ptr, id, "dict_key_values_slot")
}

fn emit_dict_key_tags_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_key_tags_ptr, id, "dict_key_tags_slot")
}

fn emit_dict_values_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_values_ptr, id, "dict_values_slot")
}

fn emit_dict_value_tags_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_value_tags_ptr, id, "dict_value_tags_slot")
}

fn emit_dict_ptr_slot<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(state, base, state.ptr_type.into(), id, name)
}

fn emit_dict_key_values_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_key_values_slot(state, unit, id)?, "dict_key_values_base")
}

fn emit_dict_key_tags_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_key_tags_slot(state, unit, id)?, "dict_key_tags_base")
}

fn emit_dict_values_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_values_slot(state, unit, id)?, "dict_values_base")
}

fn emit_dict_value_tags_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_value_tags_slot(state, unit, id)?, "dict_value_tags_base")
}

fn emit_dict_base<'ctx>(
    state: &CompilerState<'ctx>,
    slot: PointerValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    Ok(state
        .builder
        .build_load(state.ptr_type, slot, name)
        .map_err(builder_error)?
        .into_pointer_value())
}

fn emit_dict_key_value_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_value_gep(state, emit_dict_key_values_base(state, unit, id)?, index, "dict_key_value_ptr")
}

fn emit_dict_key_tag_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_tag_gep(state, emit_dict_key_tags_base(state, unit, id)?, index, "dict_key_tag_ptr")
}

fn emit_dict_value_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_value_gep(state, emit_dict_values_base(state, unit, id)?, index, "dict_value_ptr")
}

fn emit_dict_value_tag_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_tag_gep(state, emit_dict_value_tags_base(state, unit, id)?, index, "dict_value_tag_ptr")
}

fn emit_dict_value_gep<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    index: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    unsafe {
        state
            .builder
            .build_in_bounds_gep(state.f64_type, base, &[index], name)
            .map_err(builder_error)
    }
}

fn emit_dict_tag_gep<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    index: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    unsafe {
        state
            .builder
            .build_in_bounds_gep(state.i32_type, base, &[index], name)
            .map_err(builder_error)
    }
}
