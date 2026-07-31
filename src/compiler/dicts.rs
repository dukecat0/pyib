use super::*;

pub(crate) fn emit_build_map<'ctx>(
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

pub(crate) fn emit_build_const_key_map<'ctx>(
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

/// A fresh empty dict, as its id. See `allocate_list` -- same shape, and the
/// implementation is `pyib_dict_new` in runtime/containers.c.
pub(crate) fn allocate_dict<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get("pyib_dict_new"), &[], "dict_new")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
        .into_int_value())
}

pub(crate) fn emit_dict_length<'ctx>(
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

/// `d[k]`. When `missing` names the instruction, a key that is not there raises
/// KeyError instead of reading whatever the not-found sentinel indexes; the
/// `.get()` path passes `None` because a miss is its normal outcome.
pub(crate) fn emit_dict_load_key<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    missing: Option<&PyInstruction>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, dict.value, "dict_load_id")?;
    let index = emit_dict_find_index(state, unit, id, key)?;
    if let Some(instruction) = missing {
        emit_missing_key_check(state, unit, instruction, index, key)?;
    }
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

pub(crate) fn emit_dict_store_key<'ctx>(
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
    let found = emit_dict_find_index(state, unit, id, key)?;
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

/// Index of `key`, or the not-found sentinel. `pyib_dict_find` in
/// runtime/containers.c.
///
/// It takes the dict's *payload* rather than the `i32` id the callers here hold,
/// so the id is widened for the call -- which is also what routes it through the
/// bounds check. `len` is no longer a parameter: the runtime reads the length
/// from the table, and every caller was passing exactly that.
pub(crate) fn emit_dict_find_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let id_value = state
        .builder
        .build_unsigned_int_to_float(id, state.f64_type, "dict_find_id")
        .map_err(builder_error)?;
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_dict_find"),
            &[id_value.into(), key.value.into(), key.tag.into()],
            "dict_find",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_find returned void".to_owned())?
        .into_int_value())
}

/// Builds a fresh list from a dict's key or value column, in insertion order
/// (index 0..len in the parallel arrays, which is exactly what
/// `emit_dict_store_key` appends to -- there is no deletion to reorder it).
pub(crate) fn emit_dict_keys_or_values<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    want_keys: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, dict.value, "dict_keys_values_id")?;
    let len = emit_dict_length(state, unit, dict)?;
    let out_id = allocate_list(state, unit)?;
    let out = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(out_id, state.f64_type, "dict_keys_values_out_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "dict_keys_values_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "dict_keys_values", index_ptr, len, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "dict_keys_values_index")
            .map_err(builder_error)?
            .into_int_value();
        let (value_ptr, tag_ptr) = if want_keys {
            (
                emit_dict_key_value_ptr(state, unit, id, index)?,
                emit_dict_key_tag_ptr(state, unit, id, index)?,
            )
        } else {
            (
                emit_dict_value_ptr(state, unit, id, index)?,
                emit_dict_value_tag_ptr(state, unit, id, index)?,
            )
        };
        let value = state
            .builder
            .build_load(state.f64_type, value_ptr, "dict_keys_values_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, tag_ptr, "dict_keys_values_tag")
            .map_err(builder_error)?
            .into_int_value();
        emit_list_append_value(state, unit, out, RuntimeValue { value, tag })
    })?;
    Ok(out)
}

/// Builds a fresh list of `(key, value)` tuples, in the same insertion order
/// as `emit_dict_keys_or_values`.
pub(crate) fn emit_dict_items<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, dict.value, "dict_items_id")?;
    let len = emit_dict_length(state, unit, dict)?;
    let out_id = allocate_list(state, unit)?;
    let out = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(out_id, state.f64_type, "dict_items_out_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "dict_items_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "dict_items", index_ptr, len, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "dict_items_index")
            .map_err(builder_error)?
            .into_int_value();
        let key = RuntimeValue {
            value: state
                .builder
                .build_load(
                    state.f64_type,
                    emit_dict_key_value_ptr(state, unit, id, index)?,
                    "dict_items_key_value",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_key_tag_ptr(state, unit, id, index)?,
                    "dict_items_key_tag",
                )
                .map_err(builder_error)?
                .into_int_value(),
        };
        let value = RuntimeValue {
            value: state
                .builder
                .build_load(
                    state.f64_type,
                    emit_dict_value_ptr(state, unit, id, index)?,
                    "dict_items_value_value",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_value_tag_ptr(state, unit, id, index)?,
                    "dict_items_value_tag",
                )
                .map_err(builder_error)?
                .into_int_value(),
        };
        let pair_id = allocate_list(state, unit)?;
        let pair = RuntimeValue {
            value: state
                .builder
                .build_unsigned_int_to_float(pair_id, state.f64_type, "dict_items_pair_id_f64")
                .map_err(builder_error)?,
            tag: tag_const(state, TAG_TUPLE),
        };
        emit_list_append_value(state, unit, pair, key)?;
        emit_list_append_value(state, unit, pair, value)?;
        emit_list_append_value(state, unit, out, pair)
    })?;
    Ok(out)
}

/// Release every dict buffer. `pyib_dict_free_all` in runtime/containers.c.
pub(crate) fn emit_free_dicts<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_call(state.rt.get("pyib_dict_free_all"), &[], "dict_free_all")
        .map_err(builder_error)?;
    Ok(())
}

/// See `emit_ensure_list_capacity`. The id arrives as an `i32` here rather than
/// inside a `RuntimeValue`, so it is widened for the call -- the runtime takes
/// payloads, and that is what routes it through the bounds check.
pub(crate) fn emit_ensure_dict_capacity<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<(), String> {
    let id_value = state
        .builder
        .build_unsigned_int_to_float(id, state.f64_type, "dict_reserve_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_dict_reserve"),
            &[id_value.into(), index.into()],
            "dict_reserve",
        )
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_dict_length_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_i32_slot(state, unit.dict_lengths_ptr, id, "dict_length_ptr")
}


pub(crate) fn emit_dict_i32_slot<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(state, base, state.i32_type.into(), id, name)
}

pub(crate) fn emit_dict_key_values_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_key_values_ptr, id, "dict_key_values_slot")
}

pub(crate) fn emit_dict_key_tags_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_key_tags_ptr, id, "dict_key_tags_slot")
}

pub(crate) fn emit_dict_values_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_values_ptr, id, "dict_values_slot")
}

pub(crate) fn emit_dict_value_tags_slot<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_ptr_slot(state, unit.dict_value_tags_ptr, id, "dict_value_tags_slot")
}

pub(crate) fn emit_dict_ptr_slot<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(state, base, state.ptr_type.into(), id, name)
}

pub(crate) fn emit_dict_key_values_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_key_values_slot(state, unit, id)?, "dict_key_values_base")
}

pub(crate) fn emit_dict_key_tags_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_key_tags_slot(state, unit, id)?, "dict_key_tags_base")
}

pub(crate) fn emit_dict_values_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_values_slot(state, unit, id)?, "dict_values_base")
}

pub(crate) fn emit_dict_value_tags_base<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_base(state, emit_dict_value_tags_slot(state, unit, id)?, "dict_value_tags_base")
}

pub(crate) fn emit_dict_base<'ctx>(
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

pub(crate) fn emit_dict_key_value_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_value_gep(state, emit_dict_key_values_base(state, unit, id)?, index, "dict_key_value_ptr")
}

pub(crate) fn emit_dict_key_tag_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_tag_gep(state, emit_dict_key_tags_base(state, unit, id)?, index, "dict_key_tag_ptr")
}

pub(crate) fn emit_dict_value_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_value_gep(state, emit_dict_values_base(state, unit, id)?, index, "dict_value_ptr")
}

pub(crate) fn emit_dict_value_tag_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    emit_dict_tag_gep(state, emit_dict_value_tags_base(state, unit, id)?, index, "dict_value_tag_ptr")
}

pub(crate) fn emit_dict_value_gep<'ctx>(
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

pub(crate) fn emit_dict_tag_gep<'ctx>(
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
