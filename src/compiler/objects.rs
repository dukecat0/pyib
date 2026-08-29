use super::*;

// Class instances.
//
// An instance is `TAG_OBJECT` whose payload is an object id indexing two
// module-global tables:
//   * `pyib_object_class` - i32*, the instance's class id
//   * `pyib_object_attrs` - double*, the id of the instance's attribute storage
//
// Attributes live in `pyib_slot_values` / `pyib_slot_tags`, two columns indexed
// by that id and by a slot fixed per class at compile time
// (`assign_attribute_slots`); an access indexes the constant slot found by
// `emit_attr_slot`.
//
// Attribute names are static -- `STORE_ATTR` always carries a constant and pyib
// models no `setattr` -- so there has never been anything to search for. That
// took two steps to act on. First the lookup went: `self.name` used to probe for
// the interned "name" through `pyib_dict_find`, so one read cost a string
// compare per attribute the instance had. Then the structure went: with slots
// fixed at compile time, the key column, the per-name hashes and the probe table
// were built at every construction and never read. Constructing an instance was
// six pool blocks and two hashes; it is two blocks and none.
//
// Classes themselves are compile-time only. `LOAD_BUILD_CLASS` is never
// executed; `collect_classes` scans for it and reads the method table off the
// class body. A class name resolves to `CallTarget::Class` the same way `print`
// resolves to `CallTarget::Print`, so classes are not first-class values -- they
// cannot be stored in a variable, passed to a function, or subclassed yet.

/// Method names that belong to `list`. Shared with `str` for `count`/`index`,
/// which is why those stay on the list path.
pub(crate) fn is_list_method(name: &str) -> bool {
    matches!(
        name,
        "append"
            | "pop"
            | "count"
            | "index"
            | "sort"
            | "reverse"
            | "insert"
            | "remove"
            | "clear"
            | "extend"
    )
}

/// Build one instance: an object row, and the attribute storage that goes with
/// it, as a packed id.
///
/// One runtime call. This used to be built inline -- load the next id, add one,
/// store it back, grow two columns, write the class, call `pyib_slots_new`,
/// write the attrs id -- because the object table was the *generated module's*
/// and only emitted code could reach it. That is what kept object ids
/// monotonic: there was no runtime function to hand a row back to a free list.
/// The table lives in `containers.c` beside the slots table now, so the whole
/// construction is `pyib_object_new` and an instance a region reclaims gives
/// back its row as well as its storage.
///
/// The slot count is a compile-time constant -- `assign_attribute_slots` fixed
/// the layout and a class cannot gain an attribute at run time -- so it goes
/// across as an argument rather than being looked up.
pub(crate) fn allocate_object<'ctx>(
    state: &mut CompilerState<'ctx>,
    class_index: u64,
) -> Result<FloatValue<'ctx>, String> {
    let count = state
        .classes
        .values()
        .find(|info| info.index == class_index)
        .map(|info| info.attr_slots.len())
        .unwrap_or_default();
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_object_new"),
            &[
                state.i32_type.const_int(class_index, false).into(),
                state.i32_type.const_int(count as u64, false).into(),
            ],
            "object_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_object_new returned void".to_owned())?
        .into_float_value())
}

pub(crate) fn emit_object_i32_slot<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(state, base, state.i32_type.into(), id, name)
}

/// The id of `object`'s attribute storage: a row in `pyib_slot_values` and
/// `pyib_slot_tags`, indexed from there by a compile-time slot.
///
/// A full double payload rather than a bare index: the generation is what
/// makes a stale attrs id trip `pyib_id_index_checked` when the row has been
/// recycled, and the callers that reach the slot tables extract it with
/// `emit_id_index`.
pub(crate) fn emit_object_slots<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    object: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let id = emit_id_index(state, object.payload(), "attrs_object_id")?;
    let slot = emit_id_table_slot(
        state,
        unit.object_attrs_ptr,
        state.f64_type.into(),
        id,
        "attrs_slot",
    )?;
    Ok(state
        .builder
        .build_load(state.f64_type, slot, "attrs_slots_id")
        .map_err(builder_error)?
        .into_float_value())
}

/// A pointer to one attribute's value, and to its tag.
///
/// The same two-level shape as a list or a dict column: the outer table is
/// indexed by the slots id, the inner by the slot.
pub(crate) fn emit_slot_value_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    slots_id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let base = emit_slot_base(state, state.slot_values_ptr, slots_id, "slot_values_base")?;
    emit_dict_value_gep(state, base, index, "slot_value_ptr")
}

pub(crate) fn emit_slot_tag_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    slots_id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let base = emit_slot_base(state, state.slot_tags_ptr, slots_id, "slot_tags_base")?;
    emit_dict_tag_gep(state, base, index, "slot_tag_ptr")
}

/// Load one row's buffer pointer out of a slot table.
fn emit_slot_base<'ctx>(
    state: &CompilerState<'ctx>,
    table: PointerValue<'ctx>,
    slots_id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    let slot = emit_id_table_slot(state, table, state.ptr_type.into(), slots_id, name)?;
    Ok(state
        .builder
        .build_load(state.ptr_type, slot, name)
        .map_err(builder_error)?
        .into_pointer_value())
}

/// The class id stored in `object`.
pub(crate) fn emit_object_class<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    object: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    // object table id
    let id = emit_id_index(state, object.payload(), "class_object_id")?;
    let slot = emit_object_i32_slot(state, unit.object_class_ptr, id, "class_slot")?;
    Ok(state
        .builder
        .build_load(state.i32_type, slot, "object_class_id")
        .map_err(builder_error)?
        .into_int_value())
}

/// The slot-per-class lookup table for `name`, built once and cached.
///
/// A constant `[class count x i32]` whose entry `c` is the slot holding `name`
/// on an instance of the class with id `c`, or -1 when that class has no such
/// attribute. Indexing it with the receiver's class id is the whole of attribute
/// resolution: one load from a constant array, which LLVM folds outright
/// wherever the class id is known.
///
/// The -1 entry is what replaces the failed dict probe. A class that never
/// assigns the attribute is the case CPython answers with AttributeError.
pub(crate) fn emit_attr_slot_table<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    if let Some(found) = state.attr_slot_tables.get(name) {
        return Ok(*found);
    }
    let mut slots = vec![-1i32; state.classes.len()];
    for info in state.classes.values() {
        if let Some(slot) = info.attr_slot(name) {
            slots[info.index as usize] = slot as i32;
        }
    }
    let values: Vec<_> = slots
        .iter()
        // Sign-extended, so the -1 miss survives as -1 rather than becoming a
        // huge positive index.
        .map(|slot| state.i32_type.const_int(*slot as i64 as u64, true))
        .collect();
    let table_type = state.i32_type.array_type(values.len() as u32);
    let global = state
        .module
        .add_global(table_type, None, &format!("pyib_attr_slots_{name}"));
    global.set_linkage(Linkage::Internal);
    global.set_constant(true);
    global.set_initializer(&state.i32_type.const_array(&values));
    let ptr = global.as_pointer_value();
    state.attr_slot_tables.insert(name.to_owned(), ptr);
    Ok(ptr)
}

/// The slot holding `name` on `object`, trapping when its class has none.
///
/// Leaves the builder in the block where the slot is known good, so callers can
/// go straight on to indexing with it.
pub(crate) fn emit_attr_slot<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    name: &str,
    object: RuntimeValue<'ctx>,
    label: &str,
) -> Result<IntValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| format!("missing function while resolving attribute '{name}'"))?;
    let table = emit_attr_slot_table(state, name)?;
    let class_id = emit_object_class(state, unit, object)?;
    let slot_ptr = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.i32_type,
                table,
                &[class_id],
                &format!("{label}_slot_ptr"),
            )
            .map_err(builder_error)?
    };
    let slot = state
        .builder
        .build_load(state.i32_type, slot_ptr, &format!("{label}_slot"))
        .map_err(builder_error)?
        .into_int_value();

    let has_slot = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGE,
            slot,
            state.i32_type.const_zero(),
            &format!("{label}_has_slot"),
        )
        .map_err(builder_error)?;
    let ok_bb = state
        .context
        .append_basic_block(function, &format!("{label}_slot_ok"));
    let miss_bb = state
        .context
        .append_basic_block(function, &format!("{label}_slot_miss"));
    state
        .builder
        .build_conditional_branch(has_slot, ok_bb, miss_bb)
        .map_err(builder_error)?;

    // CPython raises AttributeError; there is no exception to raise from here,
    // so exit non-zero -- the same answer the dict miss gave.
    state.builder.position_at_end(miss_bb);
    state
        .builder
        .build_call(
            state.exit_fn,
            &[state.i32_type.const_int(1, false).into()],
            &format!("{label}_slot_miss_exit"),
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(ok_bb);
    Ok(slot)
}

/// Class-level constants — `class C: RED = 1` — live in two parallel
/// `[class count]` globals, one of payloads (`double`) and one of tags (`i32`),
/// indexed by the receiver's class id. This mirrors `emit_attr_slot_table` but
/// holds the *value* rather than the slot index, so `C.RED` and the
/// `c.RED` fallback need not diverge.
pub(crate) fn emit_class_const_table<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
) -> Result<(PointerValue<'ctx>, PointerValue<'ctx>), String> {
    if let (Some(v), Some(t)) = (
        state.class_const_value_tables.get(name),
        state.class_const_tag_tables.get(name),
    ) {
        return Ok((*v, *t));
    }
    let class_count = state.classes.len() as u32;
    let mut ordered: Vec<(&String, &ClassInfo)> = state.classes.iter().collect();
    ordered.sort_by_key(|(_, info)| info.index);
    let mut payloads_const: Vec<inkwell::values::FloatValue<'ctx>> =
        Vec::with_capacity(class_count as usize);
    let mut tags_const: Vec<inkwell::values::IntValue<'ctx>> =
        Vec::with_capacity(class_count as usize);
    for (qualname, _) in &ordered {
        let value_opt = state.class_const(qualname, name);
        let (payload, tag) = match value_opt {
            Some(JsonValue::Number(n)) => {
                let is_f64 = n.is_f64();
                let f = n.as_f64().unwrap_or(0.0);
                let payload = state.f64_type.const_float(f);
                let tag = if is_f64 { TAG_FLOAT } else { TAG_INT };
                (payload, state.i32_type.const_int(tag, false))
            }
            Some(JsonValue::Bool(b)) => {
                let payload = state.f64_type.const_float(if b { 1.0 } else { 0.0 });
                (payload, state.i32_type.const_int(TAG_BOOL, false))
            }
            Some(JsonValue::Null) => {
                let payload = state.f64_type.const_float(0.0);
                (payload, state.i32_type.const_int(TAG_NONE, false))
            }
            Some(JsonValue::String(text)) => {
                let id = *state.string_ids.get(&text).ok_or_else(|| {
                    format!("class const string '{text}' missing from string table")
                })? as f64;
                let payload = state.f64_type.const_float(id);
                (payload, state.i32_type.const_int(TAG_STRING, false))
            }
            None => {
                let payload = state.f64_type.const_float(0.0);
                (payload, state.i32_type.const_int(TAG_UNSET, false))
            }
            Some(other) => {
                return Err(format!(
                    "unsupported class const type for '{name}': {other:?}"
                ));
            }
        };
        payloads_const.push(payload);
        tags_const.push(tag);
    }
    let values_type = state.f64_type.array_type(class_count);
    let values_global = state.module.add_global(
        values_type,
        None,
        &format!("pyib_class_const_values_{name}"),
    );
    values_global.set_linkage(Linkage::Internal);
    values_global.set_constant(true);
    values_global.set_initializer(&state.f64_type.const_array(&payloads_const));
    let values_ptr = values_global.as_pointer_value();
    let tags_type = state.i32_type.array_type(class_count);
    let tags_global =
        state
            .module
            .add_global(tags_type, None, &format!("pyib_class_const_tags_{name}"));
    tags_global.set_linkage(Linkage::Internal);
    tags_global.set_constant(true);
    tags_global.set_initializer(&state.i32_type.const_array(&tags_const));
    let tags_ptr = tags_global.as_pointer_value();
    state
        .class_const_value_tables
        .insert(name.to_owned(), values_ptr);
    state
        .class_const_tag_tables
        .insert(name.to_owned(), tags_ptr);
    Ok((values_ptr, tags_ptr))
}

pub(crate) fn emit_class_const_lookup<'ctx>(
    state: &mut CompilerState<'ctx>,
    class_id: IntValue<'ctx>,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let (values_table, tags_table) = emit_class_const_table(state, name)?;
    let value_ptr = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.f64_type,
                values_table,
                &[class_id],
                &format!("{name}_class_const_value_ptr"),
            )
            .map_err(builder_error)?
    };
    let tag_ptr = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.i32_type,
                tags_table,
                &[class_id],
                &format!("{name}_class_const_tag_ptr"),
            )
            .map_err(builder_error)?
    };
    let payload = state
        .builder
        .build_load(
            state.f64_type,
            value_ptr,
            &format!("{name}_class_const_value"),
        )
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, &format!("{name}_class_const_tag"))
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

pub(crate) fn emit_class_load_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    class_value: RuntimeValue<'ctx>,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or_else(|| format!("missing function while loading class const '{name}'"))?;
    let class_id = float_to_i32(state, class_value.payload(), &format!("{name}_class_id"))?;
    let looked = emit_class_const_lookup(state, class_id, name)?;
    let is_present = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            looked.tag(),
            state.i32_type.const_int(TAG_UNSET, false),
            &format!("{name}_class_const_present"),
        )
        .map_err(builder_error)?;
    let ok_bb = state
        .context
        .append_basic_block(function, &format!("{name}_class_const_ok"));
    let miss_bb = state
        .context
        .append_basic_block(function, &format!("{name}_class_const_miss"));
    state
        .builder
        .build_conditional_branch(is_present, ok_bb, miss_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(miss_bb);
    state
        .builder
        .build_call(
            state.exit_fn,
            &[state.i32_type.const_int(1, false).into()],
            &format!("{name}_class_const_miss_exit"),
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;
    state.builder.position_at_end(ok_bb);
    Ok(looked)
}

pub(crate) fn emit_enum_member_tables<'ctx>(
    state: &mut CompilerState<'ctx>,
    class_name: &str,
) -> Result<(PointerValue<'ctx>, PointerValue<'ctx>, PointerValue<'ctx>), String> {
    if let (Some(n), Some(v), Some(t)) = (
        state.enum_member_name_tables.get(class_name),
        state.enum_member_value_tables.get(class_name),
        state.enum_member_tag_tables.get(class_name),
    ) {
        return Ok((*n, *v, *t));
    }
    let info = state
        .classes
        .get(class_name)
        .ok_or_else(|| format!("enum class '{class_name}' not found"))?;
    let count = info.enum_members.len() as u32;
    if count == 0 {
        return Err(format!("enum class '{class_name}' has no members"));
    }
    let mut name_ids: Vec<FloatValue<'ctx>> = Vec::with_capacity(count as usize);
    let mut value_payloads: Vec<FloatValue<'ctx>> = Vec::with_capacity(count as usize);
    let mut value_tags: Vec<IntValue<'ctx>> = Vec::with_capacity(count as usize);
    for m in &info.enum_members {
        let name_id = *state
            .string_ids
            .get(&m.name)
            .ok_or_else(|| format!("enum member name '{}' not interned", m.name))? as f64;
        name_ids.push(state.f64_type.const_float(name_id));
        let (payload, tag) = match &m.value {
            JsonValue::Number(n) => {
                let is_f64 = n.is_f64();
                let f = n.as_f64().unwrap_or(0.0);
                (state.f64_type.const_float(f), if is_f64 { TAG_FLOAT } else { TAG_INT })
            }
            JsonValue::Bool(b) => (
                state.f64_type.const_float(if *b { 1.0 } else { 0.0 }),
                TAG_BOOL,
            ),
            JsonValue::Null => (state.f64_type.const_float(0.0), TAG_NONE),
            JsonValue::String(s) => {
                let id = *state
                    .string_ids
                    .get(s)
                    .ok_or_else(|| format!("enum value string '{s}' not interned"))? as f64;
                (state.f64_type.const_float(id), TAG_STRING)
            }
            other => {
                return Err(format!(
                    "unsupported enum value type for '{}': {:?}",
                    m.name, other
                ))
            }
        };
        value_payloads.push(payload);
        value_tags.push(state.i32_type.const_int(tag, false));
    }
    let names_type = state.f64_type.array_type(count);
    let names_global = state.module.add_global(
        names_type,
        None,
        &format!("pyib_enum_names_{}", sanitize_ident(class_name)),
    );
    names_global.set_linkage(Linkage::Internal);
    names_global.set_constant(true);
    names_global.set_initializer(&state.f64_type.const_array(&name_ids));
    let names_ptr = names_global.as_pointer_value();
    let values_type = state.f64_type.array_type(count);
    let values_global = state.module.add_global(
        values_type,
        None,
        &format!("pyib_enum_values_{}", sanitize_ident(class_name)),
    );
    values_global.set_linkage(Linkage::Internal);
    values_global.set_constant(true);
    values_global.set_initializer(&state.f64_type.const_array(&value_payloads));
    let values_ptr = values_global.as_pointer_value();
    let tags_type = state.i32_type.array_type(count);
    let tags_global = state.module.add_global(
        tags_type,
        None,
        &format!("pyib_enum_value_tags_{}", sanitize_ident(class_name)),
    );
    tags_global.set_linkage(Linkage::Internal);
    tags_global.set_constant(true);
    tags_global.set_initializer(&state.i32_type.const_array(&value_tags));
    let tags_ptr = tags_global.as_pointer_value();
    state
        .enum_member_name_tables
        .insert(class_name.to_owned(), names_ptr);
    state
        .enum_member_value_tables
        .insert(class_name.to_owned(), values_ptr);
    state
        .enum_member_tag_tables
        .insert(class_name.to_owned(), tags_ptr);
    Ok((names_ptr, values_ptr, tags_ptr))
}

pub(crate) fn emit_enum_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    receiver: RuntimeValue<'ctx>,
    attr: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let packed = float_to_i32(state, receiver.payload(), "enum_packed")?;
    let member_idx = state
        .builder
        .build_and(
            packed,
            state.i32_type.const_int(0xFFFF, false),
            "enum_member_idx",
        )
        .map_err(builder_error)?;
    let enum_classes: Vec<String> = state
        .classes
        .iter()
        .filter_map(|(name, info)| {
            if info.enum_kind.is_some() {
                Some(name.clone())
            } else {
                None
            }
        })
        .collect();
    if enum_classes.is_empty() {
        return Err("no enum classes in program".to_owned());
    }
    if enum_classes.len() == 1 {
        let cls = &enum_classes[0];
        let (names_ptr, values_ptr, tags_ptr) = emit_enum_member_tables(state, cls)?;
        match attr {
            "name" => {
                let ptr = unsafe {
                    state.builder.build_in_bounds_gep(
                        state.f64_type,
                        names_ptr,
                        &[member_idx],
                        "enum_name_ptr",
                    )
                    .map_err(builder_error)?
                };
                let name_id = state
                    .builder
                    .build_load(state.f64_type, ptr, "enum_name_id")
                    .map_err(builder_error)?
                    .into_float_value();
                Ok(RuntimeValue::new(name_id, tag_const(state, TAG_STRING)))
            }
            "value" => {
                let val_ptr = unsafe {
                    state.builder.build_in_bounds_gep(
                        state.f64_type,
                        values_ptr,
                        &[member_idx],
                        "enum_value_ptr",
                    )
                    .map_err(builder_error)?
                };
                let tag_ptr = unsafe {
                    state.builder.build_in_bounds_gep(
                        state.i32_type,
                        tags_ptr,
                        &[member_idx],
                        "enum_value_tag_ptr",
                    )
                    .map_err(builder_error)?
                };
                let payload = state
                    .builder
                    .build_load(state.f64_type, val_ptr, "enum_value_payload")
                    .map_err(builder_error)?
                    .into_float_value();
                let tag = state
                    .builder
                    .build_load(state.i32_type, tag_ptr, "enum_value_tag")
                    .map_err(builder_error)?
                    .into_int_value();
                Ok(RuntimeValue::new(payload, tag))
            }
            _ => Err(format!("unknown enum attribute '{attr}'")),
        }
    } else {
        let class_id = state
            .builder
            .build_right_shift(packed, state.i32_type.const_int(16, false), false, "enum_class_id")
            .map_err(builder_error)?;
        let function = state
            .builder
            .get_insert_block()
            .and_then(|b| b.get_parent())
            .ok_or_else(|| "missing function for enum attribute".to_owned())?;
        let result_value_ptr = state
            .builder
            .build_alloca(state.f64_type, "enum_attr_value")
            .map_err(builder_error)?;
        let result_tag_ptr = state
            .builder
            .build_alloca(state.i32_type, "enum_attr_tag")
            .map_err(builder_error)?;
        let after_bb = state.context.append_basic_block(function, "enum_attr_after");
        let mut cases = Vec::new();
        let mut case_blocks = Vec::new();
        for cls in &enum_classes {
            let info = state.classes.get(cls).unwrap();
            let bb = state
                .context
                .append_basic_block(function, &format!("enum_attr_{}", sanitize_ident(cls)));
            cases.push((state.i32_type.const_int(info.index, false), bb));
            case_blocks.push((cls.clone(), bb));
        }
        let default_bb = state
            .context
            .append_basic_block(function, "enum_attr_default");
        state
            .builder
            .build_switch(class_id, default_bb, &cases)
            .map_err(builder_error)?;
        for (cls, bb) in case_blocks {
            state.builder.position_at_end(bb);
            let (names_ptr, values_ptr, tags_ptr) = emit_enum_member_tables(state, &cls)?;
            let result = match attr {
                "name" => {
                    let ptr = unsafe {
                        state.builder.build_in_bounds_gep(
                            state.f64_type,
                            names_ptr,
                            &[member_idx],
                            "enum_name_ptr",
                        )
                        .map_err(builder_error)?
                    };
                    let name_id = state
                        .builder
                        .build_load(state.f64_type, ptr, "enum_name_id")
                        .map_err(builder_error)?
                        .into_float_value();
                    RuntimeValue::new(name_id, tag_const(state, TAG_STRING))
                }
                "value" => {
                    let val_ptr = unsafe {
                        state.builder.build_in_bounds_gep(
                            state.f64_type,
                            values_ptr,
                            &[member_idx],
                            "enum_value_ptr",
                        )
                        .map_err(builder_error)?
                    };
                    let tag_ptr = unsafe {
                        state.builder.build_in_bounds_gep(
                            state.i32_type,
                            tags_ptr,
                            &[member_idx],
                            "enum_value_tag_ptr",
                        )
                        .map_err(builder_error)?
                    };
                    let payload = state
                        .builder
                        .build_load(state.f64_type, val_ptr, "enum_value_payload")
                        .map_err(builder_error)?
                        .into_float_value();
                    let tag = state
                        .builder
                        .build_load(state.i32_type, tag_ptr, "enum_value_tag")
                        .map_err(builder_error)?
                        .into_int_value();
                    RuntimeValue::new(payload, tag)
                }
                _ => unreachable!(),
            };
            state
                .builder
                .build_store(result_value_ptr, result.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(result_tag_ptr, result.tag())
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
        state.builder.position_at_end(default_bb);
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "enum_attr_missing",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
        state.builder.position_at_end(after_bb);
        let payload = state
            .builder
            .build_load(state.f64_type, result_value_ptr, "enum_attr_payload")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, result_tag_ptr, "enum_attr_tag")
            .map_err(builder_error)?
            .into_int_value();
        Ok(RuntimeValue::new(payload, tag))
    }
}

/// A fresh list of `class`'s canonical members as packed `TAG_ENUM` values, in
/// definition order.
///
/// This is what iteration over an enum class materialises (`for c in Color`,
/// `list(Color)`, `sorted(Color)`) — ENUM.md Stage 2's "constant array of
/// ordinals". Aliases are not in it: `len(Color)` counts canonical members
/// only. Building a list rather than a bespoke iterator reuses the whole
/// counted-loop machinery unchanged; the list is built once per `GET_ITER`.
pub(crate) fn emit_enum_members_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    class_name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let info = state
        .classes
        .get(class_name)
        .ok_or_else(|| format!("enum class '{class_name}' not found"))?;
    if info.enum_kind.is_none() {
        return Err(format!("'{class_name}' is not an enum"));
    }
    let class_index = info.index;
    let count = info.enum_members.len();
    let mut call = state
        .builder
        .build_call(state.rt.get("pyib_list_new"), &[], "enum_members_list_new")
        .map_err(builder_error)?;
    let list = call
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_new returned void".to_owned())?
        .into_float_value();
    for idx in 0..count {
        let packed = (class_index << 16) | idx as u64;
        state
            .builder
            .build_call(
                state.rt.get("pyib_list_append"),
                &[
                    list.into(),
                    state.f64_type.const_float(packed as f64).into(),
                    tag_const(state, TAG_ENUM).into(),
                ],
                "enum_members_append",
            )
            .map_err(builder_error)?;
    }
    Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
}

/// A fresh list of every member *and* alias name of `class`, in class-body
/// order — the `__members__` view (ENUM.md Stage 2). A plain `TAG_LIST` of
/// strings rather than a mapping: every use pyib needs (`list(...)`,
/// iteration, `len`, `in`) reads the same off a list.
pub(crate) fn emit_enum_names_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    class_name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let info = state
        .classes
        .get(class_name)
        .ok_or_else(|| format!("enum class '{class_name}' not found"))?;
    let names: Vec<String> = info
        .enum_all_names
        .iter()
        .map(|(name, _)| name.clone())
        .collect();
    let mut call = state
        .builder
        .build_call(state.rt.get("pyib_list_new"), &[], "enum_names_list_new")
        .map_err(builder_error)?;
    let list = call
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_new returned void".to_owned())?
        .into_float_value();
    for name in &names {
        let id = *state
            .string_ids
            .get(name)
            .ok_or_else(|| format!("enum name '{name}' not interned"))?;
        state
            .builder
            .build_call(
                state.rt.get("pyib_list_append"),
                &[
                    list.into(),
                    state.f64_type.const_float(id as f64).into(),
                    tag_const(state, TAG_STRING).into(),
                ],
                "enum_names_append",
            )
            .map_err(builder_error)?;
    }
    Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
}

/// `Color(value)`: lookup by value, as a runtime switch over the canonical
/// members (ENUM.md Stage 2). Numeric members become switch cases; string
/// members are sequential compares. The result is the canonical packed id, so
/// an alias's value finds its canonical member and `is` stays a bare compare.
///
/// No match is CPython's `ValueError: <v> is not a valid <Class>` — rendered
/// into a buffer with the offending value and trapped, since pyib has no
/// catchable ValueError yet.
pub(crate) fn emit_enum_call_by_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    class_name: &str,
    arg: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or_else(|| "missing function for enum value lookup".to_owned())?;
    let info = state
        .classes
        .get(class_name)
        .ok_or_else(|| format!("enum class '{class_name}' not found"))?;
    let simple = class_name.rsplit(':').next().unwrap_or(class_name);
    // Numeric members first, as one switch over the argument's payload.
    let numeric: Vec<(i64, usize)> = info
        .enum_members
        .iter()
        .enumerate()
        .filter_map(|(idx, m)| {
            let JsonValue::Number(n) = &m.value else {
                return None;
            };
            n.as_i64().map(|v| (v, idx))
        })
        .collect();
    let string_members: Vec<(usize, String)> = info
        .enum_members
        .iter()
        .enumerate()
        .filter_map(|(idx, m)| {
            let JsonValue::String(s) = &m.value else {
                return None;
            };
            Some((idx, s.clone()))
        })
        .collect();
    let after_bb = state.context.append_basic_block(function, "enum_lookup_after");
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "enum_lookup_payload")
        .map_err(builder_error)?;
    if !numeric.is_empty() {
        let payload_i32 = float_to_i32(state, arg.payload(), "enum_lookup_arg")?;
        let cases: Vec<(inkwell::values::IntValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>)> =
            numeric
                .iter()
                .map(|(value, idx)| {
                    let bb = state
                        .context
                        .append_basic_block(function, "enum_lookup_case");
                    (state.i32_type.const_int(*value as u64, false), bb)
                })
                .collect();
        let default_bb = state
            .context
            .append_basic_block(function, "enum_lookup_not_int");
        state
            .builder
            .build_switch(payload_i32, default_bb, &cases)
            .map_err(builder_error)?;
        for ((_, idx), bb) in numeric.iter().zip(&cases) {
            state.builder.position_at_end(bb.1);
            let packed = (info.index << 16) | *idx as u64;
            state
                .builder
                .build_store(result_ptr, state.f64_type.const_float(packed as f64))
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
        state.builder.position_at_end(default_bb);
    }
    // String members, when any exist: sequential equality against each
    // interned value text.
    if !string_members.is_empty() {
        for (idx, text) in &string_members {
            let Some(text_id) = state.string_ids.get(text).copied() else {
                return Err(format!("enum value string '{text}' not interned"));
            };
            let matches = state
                .builder
                .build_call(
                    state.rt.get("pyib_string_eq"),
                    &[arg.payload().into(), state.f64_type.const_float(text_id as f64).into()],
                    "enum_lookup_str_eq",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_string_eq returned void".to_owned())?
                .into_int_value();
            let hit_bb = state
                .context
                .append_basic_block(function, "enum_lookup_str_hit");
            let next_bb = state
                .context
                .append_basic_block(function, "enum_lookup_str_next");
            state
                .builder
                .build_conditional_branch(matches, hit_bb, next_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(hit_bb);
            let packed = (info.index << 16) | *idx as u64;
            state
                .builder
                .build_store(result_ptr, state.f64_type.const_float(packed as f64))
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(next_bb);
        }
    }
    // Miss: `ValueError: <v> is not a valid <Class>`. snprintf renders the
    // value (%g covers ints and floats alike); write + exit is the trap shape
    // every other refusal here takes.
    let buffer = state
        .builder
        .build_array_alloca(state.i32_type, state.i32_type.const_int(96, false), "enum_lookup_msg")
        .map_err(builder_error)?;
    let format_ptr = state
        .builder
        .build_global_string_ptr("%g is not a valid %s\n", "enum_lookup_fmt")
        .map_err(builder_error)?
        .as_pointer_value();
    let class_ptr = state
        .builder
        .build_global_string_ptr(simple, "enum_lookup_cls")
        .map_err(builder_error)?
        .as_pointer_value();
    let buffer_ptr = buffer;
    let written = state
        .builder
        .build_call(
            state.snprintf_fn,
            &[
                buffer_ptr.into(),
                state.i32_type.const_int(384, false).into(),
                format_ptr.into(),
                arg.payload().into(),
                class_ptr.into(),
            ],
            "enum_lookup_msg_fmt",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "snprintf returned void".to_owned())?
        .into_int_value();
    let write_fn = state.module.get_function("write").unwrap_or_else(|| {
        state.module.add_function(
            "write",
            state
                .i32_type
                .fn_type(&[state.i32_type.into(), state.ptr_type.into(), state.i32_type.into()], false),
            None,
        )
    });
    state
        .builder
        .build_call(
            write_fn,
            &[
                state.i32_type.const_int(2, false).into(),
                buffer_ptr.into(),
                written.into(),
            ],
            "enum_lookup_write",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.exit_fn,
            &[state.i32_type.const_int(1, false).into()],
            "enum_lookup_exit",
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let payload = state
        .builder
        .build_load(state.f64_type, result_ptr, "enum_lookup_loaded")
        .map_err(builder_error)?
        .into_float_value();
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_ENUM)))
}

/// `Cls(args...)`: allocate the instance, then run `__init__` if the class has
/// one. Python returns the instance, not `__init__`'s value.
pub(crate) fn emit_instantiate<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    class_name: &str,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<(), String> {
    let info = state
        .classes
        .get(class_name)
        .cloned()
        .ok_or_else(|| error_at(instruction, format!("class '{class_name}' is undefined")))?;
    // Packed by the runtime, which is the only side that knows the generation
    // the row is wearing. It used to be packed here with a constant zero,
    // because the object table never recycled a row and so never had one.
    let object = RuntimeValue::new(
        allocate_object(state, info.index)?,
        tag_const(state, TAG_OBJECT),
    );

    // `__init__` may be inherited, so resolve it through the MRO rather than
    // reading this class's own table.
    match state.resolve_member(class_name, "__init__", false) {
        Some(qualname) => {
            let mut call_args = vec![StackValueInfo {
                runtime: object,
                known_string_id: None,
                known_tag: Some(TAG_OBJECT),
                known_argparser_id: None,
            known_global_name: None,
            }];
            call_args.extend_from_slice(args);
            let qualname = qualname.clone();
            emit_direct_call(state, unit, instruction, &qualname, &call_args, kw_names)?;
            emit_propagation_check(state, unit, instruction)?;
        }
        None if !args.is_empty() => {
            return Err(error_at(
                instruction,
                format!(
                    "class '{class_name}' takes no constructor arguments (it defines no __init__)"
                ),
            ));
        }
        None => {}
    }

    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: object,
            known_string_id: None,
            known_tag: Some(TAG_OBJECT),
            known_argparser_id: None,
            known_global_name: None,
        },
    )
}

/// Which classes could be constructed with `args`, in id order, paired with the
/// reason each rejected one was rejected.
///
/// Asked before any block is emitted, because both callers need the answer
/// before they know whether to emit a class arm at all: a dynamic instantiation
/// fails the compile when nothing can be constructed, and a call through a
/// value of unknown tag simply leaves the class arm out.
fn constructible_classes(
    state: &CompilerState<'_>,
    args: &[StackValueInfo<'_>],
    kw_names: Option<&[String]>,
) -> (Vec<(u64, String)>, Vec<String>) {
    // Classes in id order, so the switch cases are stable.
    let mut candidates: Vec<(u64, String)> = state
        .classes
        .iter()
        .map(|(name, info)| (info.index, name.clone()))
        .collect();
    candidates.sort_by_key(|(index, _)| *index);

    let mut constructible = Vec::new();
    let mut errors = Vec::new();
    for (index, class_name) in candidates {
        // Ask first whether this class could take the call, so a class that
        // cannot does not abort the whole compile.
        if let Some(qualname) = state.resolve_member(&class_name, "__init__", false) {
            let params = state.function_params.get(&qualname).cloned();
            let arity_ok = params.is_some_and(|params| {
                let keywords = kw_names.map_or(0, <[String]>::len);
                // Both ends, not just the top. The upper bound was the only
                // check here, and `cls()` inside a classmethod is what made the
                // gap reachable: a switch over every constructible class
                // included one whose `__init__` needs arguments, and the arm
                // failed at *emission* with "missing a value for parameter" --
                // a compile error about a class the call could never have
                // named. `self` is bound by the constructor, hence the +1.
                let defaults = state
                    .function_defaults
                    .get(&qualname)
                    .map(Vec::len)
                    .or_else(|| state.function_runtime_defaults.get(&qualname).copied())
                    .unwrap_or(0);
                let required = params.len().saturating_sub(defaults);
                args.len() + 1 - keywords <= params.len()
                    && args.len() + 1 + keywords >= required
                    && kw_names.is_none_or(|names| names.iter().all(|name| params.contains(name)))
            });
            if !arity_ok {
                errors.push(format!("{class_name} cannot take these arguments"));
                continue;
            }
        } else if !args.is_empty() {
            errors.push(format!("{class_name} defines no __init__"));
            continue;
        }
        constructible.push((index, class_name));
    }
    (constructible, errors)
}

/// `cls(args...)` where `cls` is a class *value* rather than a name.
///
/// The class is only known at runtime -- `PlatformDirs = _set_platform_dir_class()`
/// picks one and every later construction goes through the variable -- so this
/// switches on the class id the value carries and instantiates in each arm,
/// mirroring how a method call dispatches on its receiver's class.
///
/// Only classes whose `__init__` accepts these arguments get an arm. A class
/// that does not is not a compile error, because the value may never hold that
/// class: it gets an arm that reports and exits, the same trade the rest of the
/// compiler makes for code it cannot prove is reachable. If *no* class can
/// accept them, that is a genuine error and is reported as one.
pub(crate) fn emit_instantiate_dynamic<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<(), String> {
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "missing block for class call"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| error_at(instruction, "missing function for class call"))?;

    let (constructible, errors) = constructible_classes(state, args, kw_names);
    if constructible.is_empty() {
        return Err(error_at(
            instruction,
            format!(
                "no class in this program can be constructed with these arguments ({})",
                errors.join("; ")
            ),
        ));
    }

    let after_bb = state
        .context
        .append_basic_block(function, "class_call_after");
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "class_call_result")
        .map_err(builder_error)?;

    // A value that is not a class at all reaches the default arm too.
    let trap_bb = state
        .context
        .append_basic_block(function, "class_call_not_callable");

    let cases: Vec<(u64, String, inkwell::basic_block::BasicBlock<'ctx>)> = constructible
        .into_iter()
        .map(|(index, class_name)| {
            let case_bb = state
                .context
                .append_basic_block(function, "class_call_case");
            (index, class_name, case_bb)
        })
        .collect();

    let class_id = float_to_i32(state, callee.runtime.payload(), "class_call_id")?;
    // A non-class value shares the switch's default arm: its payload is not a
    // class id, so it either misses every case or is caught by the tag check.
    let is_class = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            callee.runtime.tag(),
            tag_const(state, TAG_CLASS),
            "class_call_is_class",
        )
        .map_err(builder_error)?;
    let switch_bb = state
        .context
        .append_basic_block(function, "class_call_switch");
    state
        .builder
        .build_conditional_branch(is_class, switch_bb, trap_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(switch_bb);
    let switch_cases: Vec<_> = cases
        .iter()
        .map(|(index, _, bb)| (state.i32_type.const_int(*index, false), *bb))
        .collect();
    state
        .builder
        .build_switch(class_id, trap_bb, &switch_cases)
        .map_err(builder_error)?;

    for (_, class_name, case_bb) in &cases {
        state.builder.position_at_end(*case_bb);
        emit_instantiate(state, unit, instruction, class_name, args, kw_names)?;
        let object = pop_value(state, unit)?;
        state
            .builder
            .build_store(result_ptr, object.payload())
            .map_err(builder_error)?;
        if !block_has_terminator(state) {
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
    }

    state.builder.position_at_end(trap_bb);
    emit_trap(
        state,
        "pyib: value is not a class this program can construct",
    )?;

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, result_ptr, "class_call_object")
        .map_err(builder_error)?
        .into_float_value();
    // Every arm produced an instance, so the tag is known even though the
    // class was not.
    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: RuntimeValue::new(value, tag_const(state, TAG_OBJECT)),
            known_string_id: None,
            known_tag: Some(TAG_OBJECT),
            known_argparser_id: None,
            known_global_name: None,
        },
    )
}

/// Call a function held as a value: a runtime switch over the program's plain
/// functions, each case a *direct* call, with a trap on the default.
///
/// The mirror of `emit_instantiate_dynamic`, and a switch for the same reason:
/// functions of different arities have different LLVM signatures, so there is no
/// one pointer type to call through, and a switch keeps every call direct -- a
/// pointer call would defeat the inliner at every indirect site. The cases are
/// in index order, so the emitted module is deterministic.
///
/// A wrong arity is caught per case, since only the case knows its function's
/// parameter list; it traps naming the function and the count.
pub(crate) fn emit_dynamic_function_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for a function call"))?;

    let mut candidates: Vec<(u64, String)> = state
        .function_indices
        .iter()
        .map(|(name, &index)| (index, name.clone()))
        .collect();
    candidates.sort_by_key(|(index, _)| *index);

    let after_bb = state
        .context
        .append_basic_block(function, "func_call_after");
    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "func_call_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "func_call_tag")
        .map_err(builder_error)?;

    let trap_bb = state
        .context
        .append_basic_block(function, "func_call_not_callable");
    let is_function = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            callee.runtime.tag(),
            tag_const(state, TAG_FUNCTION),
            "func_call_is_function",
        )
        .map_err(builder_error)?;
    let switch_bb = state
        .context
        .append_basic_block(function, "func_call_switch");
    state
        .builder
        .build_conditional_branch(is_function, switch_bb, trap_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(switch_bb);
    let func_id = float_to_i32(state, callee.runtime.payload(), "func_call_id")?;
    let mut cases = Vec::new();
    for (index, name) in &candidates {
        let case_bb = state.context.append_basic_block(function, "func_call_case");
        cases.push((
            state.i32_type.const_int(*index, false),
            case_bb,
            name.clone(),
        ));
    }
    state
        .builder
        .build_switch(
            func_id,
            trap_bb,
            &cases
                .iter()
                .map(|(value, block, _)| (*value, *block))
                .collect::<Vec<_>>(),
        )
        .map_err(builder_error)?;

    for (_, case_bb, name) in &cases {
        state.builder.position_at_end(*case_bb);
        // Each case knows its own function's arity, so the wrong-arity trap is
        // per case. Checked at compile time because `args.len()` is constant --
        // the check still becomes a runtime trap, in the case body that is only
        // reached when the runtime index names this function.
        let params = state
            .function_params
            .get(name)
            .map(|p| p.len())
            .unwrap_or(0);
        let defaults = state
            .function_defaults
            .get(name)
            .map(|d| d.len())
            .or_else(|| state.function_runtime_defaults.get(name).copied())
            .unwrap_or(0);
        let minimum = params.saturating_sub(defaults);
        let maximum = if state.function_varargs.contains_key(name) {
            None
        } else {
            Some(params)
        };
        let arity_ok = args.len() >= minimum && maximum.is_none_or(|max| args.len() <= max);
        if !arity_ok {
            emit_trap(
                state,
                &format!(
                    "pyib: function '{name}' cannot take {} argument(s)",
                    args.len()
                ),
            )?;
            continue;
        }
        let result = emit_direct_call(state, unit, instruction, name, args, None)?;
        state
            .builder
            .build_store(value_ptr, result.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, result.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(trap_bb);
    emit_trap(state, "pyib: value is not a callable function")?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue::new(
        state
            .builder
            .build_load(state.f64_type, value_ptr, "func_call_result")
            .map_err(builder_error)?
            .into_float_value(),
        state
            .builder
            .build_load(state.i32_type, tag_ptr, "func_call_result_tag")
            .map_err(builder_error)?
            .into_int_value(),
    ))
}

/// Call a value whose tag the lattice could not settle: dispatch on the tag it
/// turns out to be carrying, then hand off to whichever of the three callable
/// shapes it names.
///
/// The shape that made this necessary is a *decorator*. A captured value
/// arrives as an element of a cell, and an element load has no tag -- which is
/// harmless for data, since every operation on a value dispatches at runtime
/// anyway, and fatal for a callable, because the call was the one thing that
/// still demanded a tag it could switch on at compile time. `Top` had the same
/// problem from the other end: it was routed straight to the class arm, so a
/// program whose unknown callee turned out to be a function had no arm to reach.
///
/// So the compile-time question "which of the three is it?" becomes a runtime
/// one, asked once, over the tag the value is already carrying. Each arm is the
/// emitter that arm's tag already had; nothing here duplicates a dispatch,
/// because the class switch, the function switch and the closure's rebinding
/// are all reused as they stand.
///
/// A class arm is emitted only when some class could take these arguments --
/// unlike `emit_instantiate_dynamic`, where none being constructible is an
/// error, here it just means the value cannot have been a class, and the
/// function and closure arms remain.
pub(crate) fn emit_call_unknown<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for a call through a value"))?;

    let (constructible, class_errors) = constructible_classes(state, args, kw_names);
    // Keywords reach a class through `__init__`'s parameter names; a function
    // held as a value is called positionally, exactly as `Tag::Function` is.
    // So a keyword call can only be a construction, and if no class can take it
    // there is nothing left to dispatch to.
    let callable_functions = !state.function_indices.is_empty() && kw_names.is_none();
    // An *instance* is callable when its class defines `__call__`, and that is
    // an ordinary method call: `spl(t)` is `spl.__call__(t)`. It reaches here
    // rather than having its own path because the callee is a value like any
    // other, and the tag it carries is what says which of the four it is.
    let callable_objects = !state.member_implementations("__call__", false).is_empty();
    if constructible.is_empty() && !callable_functions && !callable_objects {
        return Err(error_at(
            instruction,
            match kw_names.is_some() {
                true => format!(
                    "a call with keyword arguments through a value of unknown type, and no class \
                     in this program can take them ({})",
                    class_errors.join("; ")
                ),
                false => format!(
                    "a call through a value of unknown type, and this program has nothing it \
                     could be calling ({})",
                    class_errors.join("; ")
                ),
            },
        ));
    }

    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "value_call_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "value_call_tag")
        .map_err(builder_error)?;
    let after_bb = state
        .context
        .append_basic_block(function, "value_call_after");
    let trap_bb = state
        .context
        .append_basic_block(function, "value_call_not_callable");

    let mut cases: Vec<(
        inkwell::values::IntValue<'ctx>,
        inkwell::basic_block::BasicBlock<'ctx>,
    )> = Vec::new();
    let class_bb = (!constructible.is_empty()).then(|| {
        let block = state
            .context
            .append_basic_block(function, "value_call_class");
        cases.push((tag_const(state, TAG_CLASS), block));
        block
    });
    let function_bb = callable_functions.then(|| {
        let block = state
            .context
            .append_basic_block(function, "value_call_function");
        cases.push((tag_const(state, TAG_FUNCTION), block));
        block
    });
    let closure_bb = callable_functions.then(|| {
        let block = state
            .context
            .append_basic_block(function, "value_call_closure");
        cases.push((tag_const(state, TAG_CLOSURE), block));
        block
    });
    let object_bb = callable_objects.then(|| {
        let block = state
            .context
            .append_basic_block(function, "value_call_object");
        cases.push((tag_const(state, TAG_OBJECT), block));
        block
    });

    state
        .builder
        .build_switch(callee.runtime.tag(), trap_bb, &cases)
        .map_err(builder_error)?;

    if let Some(class_bb) = class_bb {
        state.builder.position_at_end(class_bb);
        emit_instantiate_dynamic(state, unit, instruction, callee, args, kw_names)?;
        let object = pop_value(state, unit)?;
        store_call_result(state, value_ptr, tag_ptr, object)?;
        if !block_has_terminator(state) {
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
    }

    if let Some(function_bb) = function_bb {
        state.builder.position_at_end(function_bb);
        let result = emit_dynamic_function_call(state, unit, instruction, callee, args)?;
        store_call_result(state, value_ptr, tag_ptr, result)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    if let Some(closure_bb) = closure_bb {
        state.builder.position_at_end(closure_bb);
        // The same two steps the `Tag::Closure` arm takes: the cells go into
        // the global the callee reads at entry, and the index the function
        // switch needs is the closure's first element rather than its payload.
        state
            .builder
            .build_store(state.current_closure_ptr, callee.runtime.payload())
            .map_err(builder_error)?;
        let index = emit_list_load_index(state, unit, callee.runtime, state.i32_type.const_zero())?;
        let as_function = StackValueInfo {
            runtime: RuntimeValue::new(index.payload(), tag_const(state, TAG_FUNCTION)),
            known_tag: Some(TAG_FUNCTION),
            ..callee
        };
        let result = emit_dynamic_function_call(state, unit, instruction, as_function, args)?;
        store_call_result(state, value_ptr, tag_ptr, result)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    if let Some(object_bb) = object_bb {
        state.builder.position_at_end(object_bb);
        // `emit_method_call` takes its receiver off the scratch stack and
        // leaves its result there, the same way an ordinary `obj.m()` does --
        // so the callee goes on and the result comes off. Which class's
        // `__call__` runs is its own dispatch, over the object's class id.
        push_value(state, unit, callee.runtime)?;
        emit_method_call(state, unit, instruction, "__call__", args, kw_names, None)?;
        let result = pop_value(state, unit)?;
        store_call_result(state, value_ptr, tag_ptr, result)?;
        if !block_has_terminator(state) {
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
    }

    state.builder.position_at_end(trap_bb);
    emit_trap(state, "pyib: value is not callable")?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue::new(
        state
            .builder
            .build_load(state.f64_type, value_ptr, "value_call_result")
            .map_err(builder_error)?
            .into_float_value(),
        state
            .builder
            .build_load(state.i32_type, tag_ptr, "value_call_result_tag")
            .map_err(builder_error)?
            .into_int_value(),
    ))
}

/// Spill one arm's result into the pair the join below the switch reads back.
fn store_call_result<'ctx>(
    state: &CompilerState<'ctx>,
    value_ptr: PointerValue<'ctx>,
    tag_ptr: PointerValue<'ctx>,
    result: RuntimeValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_store(value_ptr, result.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, result.tag())
        .map_err(builder_error)?;
    Ok(())
}

/// Call a known function unit by qualname, binding arguments the same way a
/// normal call does. Returns the `{payload, tag}` pair.
pub(crate) fn emit_direct_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    qualname: &str,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    let bound = bind_call_arguments(state, unit, instruction, qualname, args, kw_names)?;
    // A generator *method* is built rather than called, exactly like a
    // generator function -- and it has to be caught here too, or the call
    // would pass a pair per parameter to a step function that takes only an id.
    if state.generators.contains_key(qualname) {
        return emit_make_generator(state, unit, qualname, &bound);
    }
    let callee = *state
        .functions
        .get(qualname)
        .ok_or_else(|| error_at(instruction, format!("function '{qualname}' is undefined")))?;
    let mut call_args = Vec::with_capacity(bound.len() * 2);
    for arg in &bound {
        call_args.push(arg.payload().into());
        call_args.push(arg.tag().into());
    }
    let ret = state
        .builder
        .build_call(callee, &call_args, "method_call")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "function returned void"))?
        .into_struct_value();
    Ok(RuntimeValue::new(
        state
            .builder
            .build_extract_value(ret, 0, "method_value")
            .map_err(builder_error)?
            .into_float_value(),
        state
            .builder
            .build_extract_value(ret, 1, "method_tag")
            .map_err(builder_error)?
            .into_int_value(),
    ))
}

/// Dispatch `obj.<member>` over the classes that implement it, calling each
/// implementation with `receiver` as its only argument. Used for `@property`
/// reads, which look like attribute loads but run a method body.
pub(crate) fn emit_property_load<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let candidates = state.member_implementations(name, true);
    let enum_indices: std::collections::HashSet<u64> = state
        .classes
        .values()
        .filter(|info| info.enum_kind.is_some())
        .map(|info| info.index)
        .collect();
    let all_enum = !candidates.is_empty() && candidates.iter().all(|(idx, _)| enum_indices.contains(idx));
    let any_enum = candidates.iter().any(|(idx, _)| enum_indices.contains(idx));
    if any_enum && !all_enum {
        return Err(error_at(
            instruction,
            format!(
                "'{name}' is a property of both enum and non-enum classes; one site cannot handle both"
            ),
        ));
    }
    let call_args = [StackValueInfo {
        runtime: receiver,
        known_string_id: None,
        known_tag: Some(if all_enum { TAG_ENUM } else { TAG_OBJECT }),
        known_argparser_id: None,
            known_global_name: None,
    }];

    if candidates.len() == 1 {
        let result =
            emit_direct_call(state, unit, instruction, &candidates[0].1, &call_args, None)?;
        emit_propagation_check(state, unit, instruction)?;
        return push_value(state, unit, result);
    }

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function while reading a property"))?;
    let class_id = if all_enum {
        let packed = float_to_i32(state, receiver.payload(), "property_enum_packed")?;
        state
            .builder
            .build_right_shift(
                packed,
                state.i32_type.const_int(16, false),
                false,
                "property_enum_class_id",
            )
            .map_err(builder_error)?
    } else {
        emit_object_class(state, unit, receiver)?
    };
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "property_value")
        .map_err(builder_error)?;
    let result_tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "property_tag")
        .map_err(builder_error)?;
    let after_bb = state.context.append_basic_block(function, "property_after");

    for (index, qualname) in &candidates {
        let hit_bb = state.context.append_basic_block(function, "property_hit");
        let next_bb = state.context.append_basic_block(function, "property_next");
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                class_id,
                state.i32_type.const_int(*index, false),
                "property_class_eq",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(matches, hit_bb, next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(hit_bb);
        let result = emit_direct_call(state, unit, instruction, qualname, &call_args, None)?;
        state
            .builder
            .build_store(result_ptr, result.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, result.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(next_bb);
    }

    state
        .builder
        .build_call(
            state.exit_fn,
            &[state.i32_type.const_int(1, false).into()],
            "property_miss_exit",
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, result_ptr, "property_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, result_tag_ptr, "property_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    emit_propagation_check(state, unit, instruction)?;
    push_value(state, unit, RuntimeValue::new(value, tag))
}

/// `obj.name` where `obj` is an instance: a load from its attribute slots.
pub(crate) fn emit_object_load_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    object: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // The receiver's tag is usually unknown here, so this path can be reached
    // with something that is not an instance at all -- a Path returned from a
    // function, say. Indexing the object tables with that payload reads far out
    // of bounds and segfaults, so check the tag first and trap instead.
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while loading an attribute".to_owned())?;
    let is_object = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            object.tag(),
            tag_const(state, TAG_OBJECT),
            "attr_receiver_is_object",
        )
        .map_err(builder_error)?;
    let object_bb = state.context.append_basic_block(function, "attr_on_object");
    let not_object_bb = state
        .context
        .append_basic_block(function, "attr_not_object");
    state
        .builder
        .build_conditional_branch(is_object, object_bb, not_object_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(not_object_bb);
    state
        .builder
        .build_call(
            state.exit_fn,
            &[state.i32_type.const_int(1, false).into()],
            "attr_not_object_exit",
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(object_bb);
    let slots_payload = emit_object_slots(state, unit, object)?;
    let slots_id = emit_id_index(state, slots_payload, "slots_id")?;
    let has_class_const = state.has_class_const(name);
    if has_class_const {
        let class_id = emit_object_class(state, unit, object)?;
        let result_value_ptr = state
            .builder
            .build_alloca(state.f64_type, "attr_result_value")
            .map_err(builder_error)?;
        let result_tag_ptr = state
            .builder
            .build_alloca(state.i32_type, "attr_result_tag")
            .map_err(builder_error)?;
        let after_bb = state.context.append_basic_block(function, "attr_after");
        let has_slot_bb = state.context.append_basic_block(function, "attr_has_slot");
        let no_slot_bb = state.context.append_basic_block(function, "attr_no_slot");
        let class_const_bb = state
            .context
            .append_basic_block(function, "attr_class_const");
        let found_bb = state.context.append_basic_block(function, "attr_found");
        let missing_bb = state.context.append_basic_block(function, "attr_missing");
        let class_found_bb = state
            .context
            .append_basic_block(function, "attr_class_found");
        let slot_table = emit_attr_slot_table(state, name)?;
        let slot_ptr = unsafe {
            state
                .builder
                .build_in_bounds_gep(state.i32_type, slot_table, &[class_id], "attr_slot_ptr")
                .map_err(builder_error)?
        };
        let slot = state
            .builder
            .build_load(state.i32_type, slot_ptr, "attr_slot")
            .map_err(builder_error)?
            .into_int_value();
        let has_slot = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::SGE,
                slot,
                state.i32_type.const_zero(),
                "attr_has_slot_flag",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(has_slot, has_slot_bb, no_slot_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(has_slot_bb);
        let value_ptr = emit_slot_value_ptr(state, slots_id, slot)?;
        let tag_ptr = emit_slot_tag_ptr(state, slots_id, slot)?;
        let instance_tag = state
            .builder
            .build_load(state.i32_type, tag_ptr, "attr_tag")
            .map_err(builder_error)?
            .into_int_value();
        let is_set = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                instance_tag,
                tag_const(state, TAG_UNSET),
                "attr_is_set",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(is_set, found_bb, class_const_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(no_slot_bb);
        state
            .builder
            .build_unconditional_branch(class_const_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(found_bb);
        let instance_value = state
            .builder
            .build_load(state.f64_type, value_ptr, "attr_value")
            .map_err(builder_error)?
            .into_float_value();
        state
            .builder
            .build_store(result_value_ptr, instance_value)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, instance_tag)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(class_const_bb);
        let (values_table, tags_table) = emit_class_const_table(state, name)?;
        let cc_value_ptr = unsafe {
            state
                .builder
                .build_in_bounds_gep(
                    state.f64_type,
                    values_table,
                    &[class_id],
                    "attr_class_const_value_ptr",
                )
                .map_err(builder_error)?
        };
        let cc_tag_ptr = unsafe {
            state
                .builder
                .build_in_bounds_gep(
                    state.i32_type,
                    tags_table,
                    &[class_id],
                    "attr_class_const_tag_ptr",
                )
                .map_err(builder_error)?
        };
        let cc_payload = state
            .builder
            .build_load(state.f64_type, cc_value_ptr, "attr_class_const_value")
            .map_err(builder_error)?
            .into_float_value();
        let cc_tag = state
            .builder
            .build_load(state.i32_type, cc_tag_ptr, "attr_class_const_tag")
            .map_err(builder_error)?
            .into_int_value();
        let cc_present = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                cc_tag,
                tag_const(state, TAG_UNSET),
                "attr_class_const_present",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(cc_present, class_found_bb, missing_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(class_found_bb);
        state
            .builder
            .build_store(result_value_ptr, cc_payload)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, cc_tag)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(missing_bb);
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "attr_missing_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
        state.builder.position_at_end(after_bb);
        let final_value = state
            .builder
            .build_load(state.f64_type, result_value_ptr, "attr_result_value")
            .map_err(builder_error)?
            .into_float_value();
        let final_tag = state
            .builder
            .build_load(state.i32_type, result_tag_ptr, "attr_result_tag")
            .map_err(builder_error)?
            .into_int_value();
        Ok(RuntimeValue::new(final_value, final_tag))
    } else {
        // The slot is fixed by the class, so this is a load at a known index rather
        // than the `pyib_dict_find` scan it used to be -- which compared every key
        // through `pyib_deep_equal`, making one attribute read cost a string compare
        // per attribute the instance had. `emit_attr_slot` traps when the receiver's
        // class has no such attribute.
        let index = emit_attr_slot(state, unit, name, object, "attr")?;
        let value_ptr = emit_slot_value_ptr(state, slots_id, index)?;
        let tag_ptr = emit_slot_tag_ptr(state, slots_id, index)?;
        let tag = state
            .builder
            .build_load(state.i32_type, tag_ptr, "attr_tag")
            .map_err(builder_error)?
            .into_int_value();

        // Having a slot is not having a value: every slot exists from construction,
        // so an attribute read before `__init__` assigns it lands here still tagged
        // `TAG_UNSET`. That is the other half of the miss the dict probe used to
        // report by failing to find the key at all.
        let is_set = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                tag,
                tag_const(state, TAG_UNSET),
                "attr_is_set",
            )
            .map_err(builder_error)?;
        let found_bb = state.context.append_basic_block(function, "attr_found");
        let missing_bb = state.context.append_basic_block(function, "attr_missing");
        state
            .builder
            .build_conditional_branch(is_set, found_bb, missing_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(missing_bb);
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "attr_missing_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;

        state.builder.position_at_end(found_bb);
        Ok(RuntimeValue::new(
            state
                .builder
                .build_load(state.f64_type, value_ptr, "attr_value")
                .map_err(builder_error)?
                .into_float_value(),
            tag,
        ))
    }
}
/// `obj.<name>` where the receiver's tag is only known at runtime.
///
/// The compile-time tag decides which path an attribute load takes, and when it
/// is unknown the load used to assume an instance -- so a `Path` read back from
/// a function or method return went to the attribute slots, which indexed the
/// object tables with a string id. Branch on the tag instead and merge the two
/// results, so each kind of receiver reaches its own attributes.
pub(crate) fn emit_dynamic_load_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while loading an attribute".to_owned())?;
    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "dynattr_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "dynattr_tag")
        .map_err(builder_error)?;
    let path_bb = state.context.append_basic_block(function, "dynattr_path");
    let object_bb = state.context.append_basic_block(function, "dynattr_object");
    let after_bb = state.context.append_basic_block(function, "dynattr_after");
    let is_path = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            receiver.tag(),
            tag_const(state, TAG_PATH),
            "dynattr_is_path",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_path, path_bb, object_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(path_bb);
    let path_value = emit_path_attribute(state, unit, instruction, name, receiver)?;
    state
        .builder
        .build_store(value_ptr, path_value.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, path_value.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(object_bb);
    if state.uses_objects() {
        // `emit_object_load_attr` traps if this is not an instance either.
        let object_value = emit_object_load_attr(state, unit, name, receiver)?;
        state
            .builder
            .build_store(value_ptr, object_value.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, object_value.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    } else {
        // No classes in this program, so the receiver cannot be an instance and
        // the object tables are dummies. Trap rather than read them.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "dynattr_not_path_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    let value = RuntimeValue::new(
        state
            .builder
            .build_load(state.f64_type, value_ptr, "dynattr_value_load")
            .map_err(builder_error)?
            .into_float_value(),
        state
            .builder
            .build_load(state.i32_type, tag_ptr, "dynattr_tag_load")
            .map_err(builder_error)?
            .into_int_value(),
    );
    push_value(state, unit, value)
}

/// `obj.name = value`. Stack order is [value, obj] with the object on top.
pub(crate) fn emit_store_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let name = extract_name(instruction)
        .ok_or_else(|| error_at(instruction, "unable to resolve attribute name"))?;
    // Only `@property` getters are modelled, so there is never a setter to run.
    // Writing the attribute slot instead would shadow the property on reads,
    // where CPython raises AttributeError.
    if state.is_property_name(&name) {
        return Err(error_at(
            instruction,
            format!("'{name}' is a read-only property; assigning to it is not supported"),
        ));
    }
    let object = pop_value_info(state, unit)?;
    let value = pop_value(state, unit)?;
    if !state.uses_objects() {
        return Err(error_at(
            instruction,
            "attribute assignment requires a class instance",
        ));
    }
    if let Some(tag) = object
        .known_tag
        .or_else(|| object.runtime.tag().get_zero_extended_constant())
    {
        if tag != TAG_OBJECT {
            return Err(error_at(
                instruction,
                format!("cannot set attribute '{name}' on a value with tag {tag}"),
            ));
        }
    }
    // The slot already exists -- `pyib_slots_new` laid the whole row out at
    // construction -- so this is a store at a known index, with none of the
    // probe-then-append `emit_dict_store_key` does.
    let slots_payload = emit_object_slots(state, unit, object.runtime)?;
    let slots_id = emit_id_index(state, slots_payload, "slots_id")?;
    let index = emit_attr_slot(state, unit, &name, object.runtime, "attr_store")?;
    let value_ptr = emit_slot_value_ptr(state, slots_id, index)?;
    let tag_ptr = emit_slot_tag_ptr(state, slots_id, index)?;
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

/// `obj.m(args...)`. The receiver's class is only known at runtime, so this
/// emits a chain of class-id comparisons over exactly those classes that define
/// `m`. A receiver whose class defines no such method falls through to a trap.
pub(crate) fn emit_method_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
    // The class the call *named*, for `C.m()`. `None` for an ordinary receiver.
    receiver_class: Option<&str>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    // `C.m()` resolves from the class it names rather than dispatching: there
    // is no instance to read a class column from, and two classes defining `m`
    // is not an ambiguity here -- the call said which one.
    let mut candidates = match receiver_class {
        Some(class) => match state.resolve_member(class, name, false) {
            Some(qualname) => vec![(0, qualname)],
            None => {
                return Err(error_at(
                    instruction,
                    format!("'{class}' has no member named '{name}'"),
                ))
            }
        },
        None => state.member_implementations(name, false),
    };
    if candidates.is_empty() {
        return Err(error_at(
            instruction,
            format!("no class defines a method named '{name}'"),
        ));
    }

    // What the call binds first, which is the whole of what `@staticmethod` and
    // `@classmethod` change. An ordinary method takes the receiver; a static
    // method takes nothing; a classmethod takes the receiver's *class*, which
    // for a class receiver is the value itself and for an instance is a read of
    // its class column -- the same read the dispatch below makes.
    let binding = state
        .member_binding(name)
        .map_err(|msg| error_at(instruction, msg))?;
    // Only the classes whose implementation can bind *this* call keep an arm.
    //
    // Two classes may define one name with different signatures -- `go` has an
    // `add(self, pos)` and an `add(self)` -- and every implementation used to
    // get an arm at every call site, so whichever of the two the call did not
    // suit failed the compile. The receiver's class is not known here, so the
    // honest answer is the one `constructible_classes` gives for a dynamic
    // instantiation: leave out the arms this call could not have meant, and let
    // the dispatch's own miss arm catch a receiver that turns out to be one of
    // them. A call *no* class can bind is still an error, because then there is
    // nothing it could have meant.
    //
    // `C.m()` named its class, so an arity mismatch there is a real error and
    // is left to `bind_call_arguments` to report with the parameter's name.
    if receiver_class.is_none() {
        let argc = args.len() + usize::from(binding != MemberBinding::Static);
        let bindable: Vec<(u64, String)> = candidates
            .iter()
            .filter(|(_, qualname)| call_binds(state, qualname, argc, kw_names))
            .cloned()
            .collect();
        if bindable.is_empty() {
            return Err(error_at(
                instruction,
                format!(
                    "no class's '{name}' takes these arguments ({})",
                    candidates
                        .iter()
                        .map(|(_, qualname)| qualname.as_str())
                        .collect::<Vec<_>>()
                        .join(", ")
                ),
            ));
        }
        candidates = bindable;
    }
    let enum_indices: std::collections::HashSet<u64> = state
        .classes
        .values()
        .filter(|info| info.enum_kind.is_some())
        .map(|info| info.index)
        .collect();
    let all_enum = receiver_class.is_none()
        && !candidates.is_empty()
        && candidates.iter().all(|(idx, _)| enum_indices.contains(idx));
    let any_enum = candidates.iter().any(|(idx, _)| enum_indices.contains(idx));
    if any_enum && !all_enum && receiver_class.is_none() {
        return Err(error_at(
            instruction,
            format!(
                "'{name}' is a method of both enum and non-enum classes; one site cannot handle both"
            ),
        ));
    }
    let mut call_args = match binding {
        MemberBinding::Static => Vec::new(),
        MemberBinding::Instance => vec![StackValueInfo {
            runtime: receiver,
            known_string_id: None,
            known_tag: Some(if all_enum { TAG_ENUM } else { TAG_OBJECT }),
            known_argparser_id: None,
            known_global_name: None,
        }],
        MemberBinding::Class => {
            // `C.m()` hands the class straight over; `C().m()` has to read the
            // instance's class column, which is the same read the dispatch
            // below makes. Which of the two this is comes from the *lattice* --
            // a receiver popped off the operand stack carries a loaded tag
            // rather than a constant one, so asking the value read a class
            // index as an object id and crashed.
            let class = match receiver_class.is_some() {
                true => receiver.payload(),
                false => {
                    if all_enum {
                        let packed = float_to_i32(state, receiver.payload(), "classmethod_enum_packed")?;
                        let id = state
                            .builder
                            .build_right_shift(
                                packed,
                                state.i32_type.const_int(16, false),
                                false,
                                "classmethod_enum_class",
                            )
                            .map_err(builder_error)?;
                        state
                            .builder
                            .build_unsigned_int_to_float(id, state.f64_type, "classmethod_class")
                            .map_err(builder_error)?
                    } else {
                        let id = emit_object_class(state, unit, receiver)?;
                        state
                            .builder
                            .build_unsigned_int_to_float(id, state.f64_type, "classmethod_class")
                            .map_err(builder_error)?
                    }
                }
            };
            vec![StackValueInfo {
                runtime: RuntimeValue::new(class, tag_const(state, TAG_CLASS)),
                known_string_id: None,
                known_tag: Some(TAG_CLASS),
                known_argparser_id: None,
            known_global_name: None,
            }]
        }
    };
    call_args.extend_from_slice(args);

    // When every implementation is a generator, so is the result -- and saying
    // so matters: a loop needs the tag at compile time to know it is driving a
    // generator rather than indexing a sequence, and dispatch would otherwise
    // merge the branches into an untagged value.
    let all_generators = candidates
        .iter()
        .all(|(_, qualname)| state.generators.contains_key(qualname));
    let known_tag = all_generators.then_some(TAG_GENERATOR);

    // Exactly one implementation: no dispatch needed.
    if candidates.len() == 1 {
        let result = emit_direct_call(
            state,
            unit,
            instruction,
            &candidates[0].1,
            &call_args,
            kw_names,
        )?;
        emit_propagation_check(state, unit, instruction)?;
        return push_value_info(
            state,
            unit,
            StackValueInfo {
                runtime: result,
                known_string_id: None,
                known_tag,
                known_argparser_id: None,
            known_global_name: None,
            },
        );
    }

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function while dispatching a method"))?;
    let class_id = if all_enum {
        let packed = float_to_i32(state, receiver.payload(), "dispatch_enum_packed")?;
        state
            .builder
            .build_right_shift(
                packed,
                state.i32_type.const_int(16, false),
                false,
                "dispatch_enum_class_id",
            )
            .map_err(builder_error)?
    } else {
        emit_object_class(state, unit, receiver)?
    };
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "dispatch_value")
        .map_err(builder_error)?;
    let result_tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "dispatch_tag")
        .map_err(builder_error)?;
    let after_bb = state.context.append_basic_block(function, "dispatch_after");

    for (index, qualname) in &candidates {
        let hit_bb = state.context.append_basic_block(function, "dispatch_hit");
        let next_bb = state.context.append_basic_block(function, "dispatch_next");
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                class_id,
                state.i32_type.const_int(*index, false),
                "dispatch_class_eq",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(matches, hit_bb, next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(hit_bb);
        let result = emit_direct_call(state, unit, instruction, qualname, &call_args, kw_names)?;
        state
            .builder
            .build_store(result_ptr, result.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, result.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(next_bb);
    }

    // Receiver's class has no such method, or has one this call could not
    // bind. CPython raises AttributeError; there is no exception to raise from
    // here, so exit non-zero rather than call a wrong function -- but say so
    // first. It exited silently until `go` landed here and gave nothing at all
    // to go on, which is the failure mode the whole list is ordered against: a
    // message naming the member costs a line of rodata and is the difference
    // between a diagnosis and a guess.
    emit_trap(
        state,
        &format!("pyib: this object has no '{name}' taking these arguments"),
    )?;

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, result_ptr, "dispatch_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, result_tag_ptr, "dispatch_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    emit_propagation_check(state, unit, instruction)?;
    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: RuntimeValue::new(value, tag),
            known_string_id: None,
            known_tag,
            known_argparser_id: None,
            known_global_name: None,
        },
    )
}
