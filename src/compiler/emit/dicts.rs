use super::*;

/// `pop` on an unsettled builtin receiver. In particular, a dictionary stored
/// on an object used by a hidden operator need not have an inferred attribute
/// tag. Test the runtime tag before interpreting its handle as a list index.
pub(crate) fn emit_dict_or_list_pop<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    if args.len() > 2 {
        return Err(error_at(instruction, "pop expects at most two arguments"));
    }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for pop dispatch"))?;
    let dict_bb = state.context.append_basic_block(function, "pop_dict");
    let list_bb = state.context.append_basic_block(function, "pop_list");
    let bad_bb = state.context.append_basic_block(function, "pop_bad_receiver");
    let after_bb = state.context.append_basic_block(function, "pop_dispatched");
    let value_ptr = entry_alloca(state, state.f64_type, "pop_dispatch_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "pop_dispatch_tag")?;
    state.builder.build_switch(receiver.tag(), bad_bb, &[
        (tag_const(state, TAG_DICT), dict_bb),
        (tag_const(state, TAG_LIST), list_bb),
    ]).map_err(builder_error)?;
    state.builder.position_at_end(bad_bb);
    if state.uses_exceptions {
        emit_raise_builtin(state, unit, instruction, EXC_CODE_ATTRIBUTE, "object has no such attribute")?;
    } else {
        emit_trap(state, "pyib: object has no such attribute")?;
    }
    for (block, is_dict) in [(dict_bb, true), (list_bb, false)] {
        state.builder.position_at_end(block);
        if (is_dict && args.is_empty()) || (!is_dict && args.len() > 1) {
            let message = if is_dict {
                "dict.pop() needs at least one argument"
            } else {
                "list.pop() takes at most one argument"
            };
            if state.uses_exceptions {
                emit_raise_builtin(state, unit, instruction, EXC_CODE_TYPE, message)?;
            } else {
                emit_trap(state, message)?;
            }
            continue;
        }
        // Reuse the checked dictionary operation and the ordinary list pops;
        // neither arm may interpret a handle owned by the other table.
        let result = if is_dict {
            push_value(state, unit, RuntimeValue::new(receiver.payload(), tag_const(state, TAG_DICT)))?;
            emit_dict_method(state, unit, instruction, "pop", args.clone())?;
            pop_value(state, unit)?
        } else if args.is_empty() {
            emit_list_pop_value(state, unit, instruction, receiver)?
        } else {
            emit_list_pop_at_index(state, unit, instruction, receiver, args[0].runtime)?
        };
        state.builder.build_store(value_ptr, result.payload()).map_err(builder_error)?;
        state.builder.build_store(tag_ptr, result.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    let value = state.builder.build_load(state.f64_type, value_ptr, "pop_dispatch_result")
        .map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag_ptr, "pop_dispatch_result_tag")
        .map_err(builder_error)?.into_int_value();
    push_value(state, unit, RuntimeValue::new(value, tag))
}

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
    let dict = RuntimeValue::new(id, tag_const(state, TAG_DICT));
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
    let dict = RuntimeValue::new(id, tag_const(state, TAG_DICT));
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
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get("pyib_dict_new"), &[], "dict_new")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
        .into_float_value())
}

pub(crate) fn emit_dict_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    // dict table id
    let id = emit_id_index(state, dict.payload(), "dict_len_id")?;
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
    unit: &mut UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    missing: Option<&PyInstruction>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_dict_load_key_index(state, unit, dict, key, missing).map(|(value, _)| value)
}

/// The normal checked read, also returning its successful entry for a store
/// whose block-local mutation proof is supplied by `ir::dict_updates`.
pub(crate) fn emit_dict_load_key_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    missing: Option<&PyInstruction>,
) -> Result<(RuntimeValue<'ctx>, IntValue<'ctx>), String> {
    if state.uses_thread_spawn {
        let value_ptr = entry_alloca(state, state.f64_type, "dict_mt_val")?;
        let tag_ptr = entry_alloca(state, state.i32_type, "dict_mt_tag")?;
        let found_i32 = state
            .builder
            .build_call(
                state.rt.get("pyib_dict_lookup"),
                &[
                    dict.payload().into(),
                    key.payload().into(),
                    key.tag().into(),
                    value_ptr.into(),
                    tag_ptr.into(),
                ],
                "dict_mt_lookup",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_dict_lookup returned void".to_owned())?
            .into_int_value();
        let miss_sentinel = state.i32_type.const_int(u32::MAX as u64, false);
        emit_propagation_check(state, unit, missing.unwrap_or(&placeholder_instruction("BINARY_SUBSCR", 0)))?;
        let is_found = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                found_i32,
                state.i32_type.const_zero(),
                "dict_mt_found",
            )
            .map_err(builder_error)?;
        let load_val = |state: &mut CompilerState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
            let value = state
                .builder
                .build_load(state.f64_type, value_ptr, "dict_mt_value")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, tag_ptr, "dict_mt_value_tag")
                .map_err(builder_error)?
                .into_int_value();
            Ok(RuntimeValue::new(value, tag))
        };
        if let (Some(instruction), true) = (missing, state.uses_collections) {
            let instruction = instruction.clone();
            let value = emit_branch_value(
                state,
                unit,
                is_found,
                |state, _unit| load_val(state),
                |state, unit| {
                    crate::compiler::builtins::collections::emit_dict_missing(
                        state,
                        unit,
                        &instruction,
                        dict,
                        key,
                        |state, unit| emit_missing_key_check(state, unit, &instruction, miss_sentinel, key),
                    )
                },
            )?;
            return Ok((value, miss_sentinel));
        }
        if let Some(instruction) = missing {
            let idx = state
                .builder
                .build_select(is_found, state.i32_type.const_zero(), miss_sentinel, "dict_mt_idx")
                .map_err(builder_error)?
                .into_int_value();
            emit_missing_key_check(state, unit, instruction, idx, key)?;
        }
        return Ok((load_val(state)?, miss_sentinel));
    }
    // dict table id
    let id = emit_id_index(state, dict.payload(), "dict_load_id")?;
    let index = emit_dict_find_index(state, unit, dict.payload(), key)?;
    emit_propagation_check(state, unit, missing.unwrap_or(&placeholder_instruction("BINARY_SUBSCR", 0)))?;
    // A program that imports `collections`: a miss is the row kind's to
    // answer (a Counter's 0, a defaultdict's default) before it is KeyError.
    // The entry index stays the miss sentinel, which is why such programs
    // never hand it on to a store (`dict_indices` in ir_codegen.rs).
    if let (Some(instruction), true) = (missing, state.uses_collections) {
        let is_missing = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                index,
                state.i32_type.const_int(u32::MAX as u64, false),
                "dict_read_missing",
            )
            .map_err(builder_error)?;
        let instruction = instruction.clone();
        let value = emit_branch_value(
            state,
            unit,
            state.builder.build_not(is_missing, "dict_read_found").map_err(builder_error)?,
            |state, unit| {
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
                Ok(RuntimeValue::new(value, tag))
            },
            |state, unit| {
                crate::compiler::builtins::collections::emit_dict_missing(
                    state,
                    unit,
                    &instruction,
                    dict,
                    key,
                    |state, unit| {
                        // A constant miss: always the raising branch.
                        let never = state.i32_type.const_int(u32::MAX as u64, false);
                        emit_missing_key_check(state, unit, &instruction, never, key)
                    },
                )
            },
        )?;
        return Ok((value, index));
    }
    emit_dict_read_found(state, unit, id, index, key, missing)
}

/// A dict read without the `collections` miss hook, for a dict pyib built
/// itself (keyword defaults), which is never a Counter or a defaultdict.
pub(crate) fn emit_plain_dict_load_key<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    missing: Option<&PyInstruction>,
) -> Result<RuntimeValue<'ctx>, String> {
    if state.uses_thread_spawn {
        let value_ptr = entry_alloca(state, state.f64_type, "pdict_mt_val")?;
        let tag_ptr = entry_alloca(state, state.i32_type, "pdict_mt_tag")?;
        let found_i32 = state
            .builder
            .build_call(
                state.rt.get("pyib_dict_lookup"),
                &[
                    dict.payload().into(),
                    key.payload().into(),
                    key.tag().into(),
                    value_ptr.into(),
                    tag_ptr.into(),
                ],
                "pdict_mt_lookup",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_dict_lookup returned void".to_owned())?
            .into_int_value();
        emit_propagation_check(state, unit, missing.unwrap_or(&placeholder_instruction("BINARY_SUBSCR", 0)))?;
        if let Some(instruction) = missing {
            let is_found = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::NE,
                    found_i32,
                    state.i32_type.const_zero(),
                    "pdict_mt_found",
                )
                .map_err(builder_error)?;
            let idx = state
                .builder
                .build_select(
                    is_found,
                    state.i32_type.const_zero(),
                    state.i32_type.const_int(u32::MAX as u64, false),
                    "pdict_mt_idx",
                )
                .map_err(builder_error)?
                .into_int_value();
            emit_missing_key_check(state, unit, instruction, idx, key)?;
        }
        let value = state
            .builder
            .build_load(state.f64_type, value_ptr, "pdict_mt_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, tag_ptr, "pdict_mt_value_tag")
            .map_err(builder_error)?
            .into_int_value();
        return Ok(RuntimeValue::new(value, tag));
    }
    let id = emit_id_index(state, dict.payload(), "dict_load_id")?;
    let index = emit_dict_find_index(state, unit, dict.payload(), key)?;
    emit_propagation_check(state, unit, missing.unwrap_or(&placeholder_instruction("BINARY_SUBSCR", 0)))?;
    emit_dict_read_found(state, unit, id, index, key, missing).map(|(value, _)| value)
}

/// The KeyError check (when `missing` names the read) and the entry's load.
fn emit_dict_read_found<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
    key: RuntimeValue<'ctx>,
    missing: Option<&PyInstruction>,
) -> Result<(RuntimeValue<'ctx>, IntValue<'ctx>), String> {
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
    Ok((RuntimeValue::new(value, tag), index))
}

/// Replace an existing entry after a checked read and a proof that nothing
/// moved it. Reload the column bases: a builtin allocation may have run since
/// the read. This never inserts a key or changes the hash index.
pub(crate) fn emit_dict_store_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = emit_id_index(state, dict.payload(), "dict_update_id")?;
    let value_ptr = emit_dict_value_ptr(state, unit, id, index)?;
    let tag_ptr = emit_dict_value_tag_ptr(state, unit, id, index)?;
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

/// `d[k] = v`. `pyib_dict_store` in runtime/containers.c.
///
/// This used to be emitted in full: probe, select between the found index and
/// the length, write four columns, bump the length -- at every store site. It
/// moved for the same reason the scans did, and for one more: the dict's index
/// table and hash column need a single writer to keep them in step, and that
/// cannot be generated IR.
///
/// Takes the dict's *payload* rather than the `i32` id, like
/// `emit_dict_find_index`, which is what routes it through the bounds check.
pub(crate) fn emit_dict_store_key<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_call(
            state.rt.get("pyib_dict_store"),
            &[
                dict.payload().into(),
                key.payload().into(),
                key.tag().into(),
                value.payload().into(),
                value.tag().into(),
            ],
            "dict_store",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// Index of `key`, or the not-found sentinel. `pyib_dict_find` in
/// runtime/containers.c.
///
/// Takes the dict's full payload double (index + generation) so the runtime's
/// generation check sees the id the dict was issued under.
pub(crate) fn emit_dict_find_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict_payload: FloatValue<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let result = state
        .builder
        .build_call(
            state.rt.get("pyib_dict_find"),
            &[dict_payload.into(), key.payload().into(), key.tag().into()],
            "dict_find",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_find returned void".to_owned())?
        .into_int_value();
    // IR emission installs the active handler on the scratch unit. Check the
    // callback sentinel before any caller interprets it as an absent key.
    emit_propagation_check(state, unit, &placeholder_instruction("BINARY_SUBSCR", 0))?;
    Ok(result)
}

/// Builds a fresh list from a dict's key or value column, in insertion order
/// (index 0..len in the parallel arrays, which is exactly what
/// `emit_dict_store_key` appends to -- there is no deletion to reorder it).
/// `.keys()` / `.values()` as a fresh list, in insertion order.
/// `pyib_dict_keys_or_values` in runtime/containers.c.
///
/// Insertion order is just the entry columns walked 0..length: the index table
/// added for lookup sits beside them and never reorders them.
pub(crate) fn emit_dict_keys_or_values<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    want_keys: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let out_id = state
        .builder
        .build_call(
            state.rt.get("pyib_dict_keys_or_values"),
            &[
                dict.payload().into(),
                state.context.bool_type().const_int(want_keys as u64, false).into(),
            ],
            "dict_keys_values",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_keys_or_values returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(out_id, tag_const(state, TAG_LIST)))
}

/// `.items()` as a fresh list of `(key, value)` tuples, in the same insertion
/// order. `pyib_dict_items` in runtime/containers.c.
pub(crate) fn emit_dict_items<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let out_id = state
        .builder
        .build_call(
            state.rt.get("pyib_dict_items"),
            &[dict.payload().into()],
            "dict_items",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_items returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(out_id, tag_const(state, TAG_LIST)))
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
