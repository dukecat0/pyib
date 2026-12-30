use super::*;

#[cfg(test)]
mod tests {
    use super::*;
    use crate::compiler::testing::{function, instruction as i};
    use inkwell::values::AnyValue;
    use serde_json::json;

    #[test]
    fn unknown_calls_share_one_dynamic_dispatch() {
        // Compiler options come from the environment. Isolate them in a child
        // test process rather than racing other tests with set_var.
        const WORKER: &str = "PYIB_TEST_UNKNOWN_DISPATCH_WORKER";
        if std::env::var_os(WORKER).is_none() {
            let output = std::process::Command::new(std::env::current_exe().unwrap())
                .args(["--exact", "compiler::emit::objects::tests::unknown_calls_share_one_dynamic_dispatch", "--nocapture"])
                .env(WORKER, "1")
                .env("PYIB_NO_OPT", "1")
                .output()
                .unwrap();
            assert!(output.status.success(), "{}\n{}",
                String::from_utf8_lossy(&output.stdout), String::from_utf8_lossy(&output.stderr));
            return;
        }

        for call_count in [1, 2] {
            let module = function("__main__:<module>", vec![
                i("LOAD_CONST").val(json!("<code object target at 0x1>")),
                i("MAKE_FUNCTION").count(0), i("STORE_NAME").val(json!("target")),
                i("LOAD_CONST").val(json!("<code object invoke at 0x2>")),
                i("MAKE_FUNCTION").count(0), i("STORE_NAME").val(json!("invoke")),
                i("PUSH_NULL"), i("LOAD_NAME").val(json!("invoke")),
                i("LOAD_NAME").val(json!("target")), i("CALL").count(1), i("POP_TOP"),
                // A second tag keeps the callee unknown to whole-program inference.
                i("PUSH_NULL"), i("LOAD_NAME").val(json!("invoke")),
                i("LOAD_CONST").val(json!(0)), i("CALL").count(1), i("POP_TOP"),
                i("LOAD_CONST"), i("RETURN_VALUE"),
            ]).as_module_body();
            let target = function("__main__:target", vec![
                i("LOAD_CONST").val(json!(42)), i("RETURN_VALUE"),
            ]);
            let mut calls = Vec::new();
            for _ in 0..call_count {
                calls.extend([i("PUSH_NULL"), i("LOAD_FAST").val(json!("callee")),
                    i("CALL").count(0), i("POP_TOP")]);
            }
            calls.extend([i("LOAD_CONST"), i("RETURN_VALUE")]);
            let invoke = function("__main__:invoke", calls).with_params(&["callee"]);
            let context = crate::backend::CompilationContext::new();
            let compiled = compile(&context, &[module, target, invoke], None,
                crate::runtime::Linkage::Archive, false, &SandboxConfig::default()).unwrap();
            compiled.module().verify().unwrap();
            let invoke = compiled.module().get_function("py_fn___main___invoke")
                .expect("invoke must be emitted");
            // Inside a function an unknown call goes through the shared helper
            // for its shape (`outline`): every site calls it, and the dispatch
            // is emitted once, in the helper, however many sites there are.
            let helpers: Vec<_> = compiled.module().get_functions()
                .filter(|function| function.get_name().to_bytes().starts_with(b"pyib_call_shape_"))
                .collect();
            assert_eq!(helpers.len(), 1, "one call shape, one helper");
            let helper = helpers[0];
            let helper_name = helper.get_name().to_str().unwrap().to_owned();
            let site_calls = invoke.get_basic_blocks().iter().flat_map(|block| block.get_instructions())
                .filter(|instruction| instruction.print_to_string().to_string().contains(&format!("@{helper_name}(")))
                .count();
            assert_eq!(site_calls, call_count, "each unknown call site calls the shared helper");

            let blocks = helper.get_basic_blocks();
            let dispatches = blocks.iter().filter(|block| {
                block.get_name().to_bytes().starts_with(b"func_call_switch")
            }).count();
            assert_eq!(dispatches, 1,
                "the helper emits one function-index dispatch, not one per callable tag");
            let unknown_calls = blocks.iter().filter(|block| {
                block.get_name().to_bytes().starts_with(b"value_call_function")
            }).count();
            assert_eq!(unknown_calls, 1, "the fixture must reach unknown-call dispatch");
            let mut joins = 0;
            let mut closure_stores = 0;
            for block in blocks {
                let is_closure = block.get_name().to_bytes().starts_with(b"value_call_closure");
                for instruction in block.get_instructions() {
                    let text = instruction.print_to_string().to_string();
                    if text.contains("value_call_function_index") && text.contains(" = phi double ") {
                        joins += 1;
                    }
                    if text.trim_start().starts_with("store ") && text.contains("@pyib_current_closure") {
                        assert!(is_closure, "only closure preparation may replace the current cells");
                        closure_stores += 1;
                    }
                }
            }
            assert_eq!(joins, 1, "the shared dispatch needs a function-index phi");
            assert_eq!(closure_stores, 1);
        }
    }
}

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
// Class layouts and method tables are described statically. Class identities
// are first-class native values, so decorators can receive them at module
// initialization. A decorated name has rooted global storage for the returned
// value; later calls dispatch through that binding rather than its raw layout.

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

/// Captured class assignments may carry data or user descriptor objects
/// (`__get__`/`__set__`/`__delete__`/`__set_name__`). Raw function/closure
/// values captured directly in class bodies are still refused.
pub(crate) fn emit_require_class_data<'ctx>(
    state: &mut CompilerState<'ctx>, _unit: &UnitState<'ctx>, value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("missing function for class data capture")?;
    let bad = state.context.append_basic_block(function, "class_descriptor_unsupported");
    let data = state.context.append_basic_block(function, "class_data");
    let cases = vec![(tag_const(state, TAG_FUNCTION), bad), (tag_const(state, TAG_CLOSURE), bad)];
    state.builder.build_switch(value.tag(), data, &cases).map_err(builder_error)?;
    state.builder.position_at_end(bad);
    emit_trap(state, "pyib: runtime functions in captured class assignments are not supported")?;
    state.builder.position_at_end(data);
    Ok(())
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
    if state.classes.values().any(|info| info.index == class_index && info.native_local) {
        let initialize = state.module.get_function(&format!("pyib_local_init_{class_index}"))
            .ok_or("missing native local initializer")?.as_global_value().as_pointer_value();
        return Ok(state.builder.build_call(state.rt.get("pyib_local_new"),
            &[state.i32_type.const_int(class_index, false).into(),
              state.i32_type.const_int(count as u64, false).into(), initialize.into()], "local_new")
            .map_err(builder_error)?.try_as_basic_value().basic().ok_or("local_new returned void")?.into_float_value());
    }
    let object = state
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
        .into_float_value();
    // A dict subclass's instance starts with an empty base dict.
    if state.classes.values().any(|info| info.index == class_index && info.dict_base) {
        state.builder.build_call(state.rt.get("pyib_dict_base_init"), &[object.into()], "")
            .map_err(builder_error)?;
    }
    if let Some(kind) = state.classes.values().find(|info| info.index == class_index && info.dict_kind != 0)
        .map(|info| info.dict_kind)
    {
        state.builder.build_call(state.rt.get("pyib_kinded_base_init"),
            &[object.into(), state.i32_type.const_int(u64::from(kind), false).into()], "")
            .map_err(builder_error)?;
    }
    if state.classes.values().any(|info| info.index == class_index && info.list_base) {
        state.builder.build_call(state.rt.get("pyib_list_base_init"), &[object.into()], "")
            .map_err(builder_error)?;
    }
    Ok(object)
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
    emit_require_object(state, unit, object)?;
    if state.classes.values().any(|info| info.native_local) {
        let attrs = state.builder.build_call(state.rt.get("pyib_object_storage"),
            &[object.payload().into()], "object_storage").map_err(builder_error)?
            .try_as_basic_value().basic().ok_or("object_storage returned void")?.into_float_value();
        emit_propagation_check(state, unit, &placeholder_instruction("LOAD_ATTR", 0))?;
        return Ok(attrs);
    }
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
    emit_require_object(state, unit, object)?;
    // object table id
    let id = emit_id_index(state, object.payload(), "class_object_id")?;
    let slot = emit_object_i32_slot(state, unit.object_class_ptr, id, "class_slot")?;
    Ok(state
        .builder
        .build_load(state.i32_type, slot, "object_class_id")
        .map_err(builder_error)?
        .into_int_value())
}

/// Static/class methods can receive either an instance or a class value,
/// including a class forwarded through a decorator's unknown-typed parameter.
fn emit_method_receiver_class<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, receiver: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("missing method dispatch function")?;
    let class_bb = state.context.append_basic_block(function, "method_receiver_class");
    let object_bb = state.context.append_basic_block(function, "method_receiver_object");
    let after = state.context.append_basic_block(function, "method_receiver_after");
    let result = entry_alloca(state, state.i32_type, "method_receiver_id")?;
    let is_class = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_CLASS), "method_receiver_is_class").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_class, class_bb, object_bb).map_err(builder_error)?;
    state.builder.position_at_end(class_bb);
    let id = float_to_i32(state, receiver.payload(), "method_class_id")?;
    state.builder.build_store(result, id).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(object_bb);
    let id = emit_instance_dispatch_class(state, unit, receiver)?;
    state.builder.build_store(result, id).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(after);
    Ok(state.builder.build_load(state.i32_type, result, "method_receiver_class_id")
        .map_err(builder_error)?.into_int_value())
}

/// Method/property dispatch accepts native tuple records without using their
/// tuple row ids as object row ids. Plain tuples have no user class (-1).
pub(crate) fn emit_instance_dispatch_class<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, receiver: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let receiver = if state.exc_classes.has_member_classes() {
        emit_exc_backing_or_self(state, receiver)?
    } else {
        receiver
    };
    if !state.classes.values().any(|info| info.native_tuple_fields.is_some()) {
        return emit_object_class(state, unit, receiver);
    }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent()).ok_or("missing instance dispatch function")?;
    let tuple_bb = state.context.append_basic_block(function, "dispatch_tuple_class");
    let object_bb = state.context.append_basic_block(function, "dispatch_object_class");
    let after = state.context.append_basic_block(function, "dispatch_instance_class");
    let is_tuple = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_TUPLE), "dispatch_is_tuple").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_tuple, tuple_bb, object_bb).map_err(builder_error)?;
    state.builder.position_at_end(tuple_bb);
    let tuple_class = state.builder.build_call(state.rt.get("pyib_tuple_type_id"), &[receiver.payload().into()], "tuple_class_id")
        .map_err(builder_error)?.try_as_basic_value().basic().ok_or("tuple_type_id returned void")?.into_int_value();
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(object_bb);
    let object_class = emit_object_class(state, unit, receiver)?;
    let object_end = state.builder.get_insert_block().ok_or("missing object dispatch block")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(after);
    let id = state.builder.build_phi(state.i32_type, "instance_dispatch_class").map_err(builder_error)?;
    id.add_incoming(&[(&tuple_class, tuple_bb), (&object_class, object_end)]);
    Ok(id.as_basic_value().into_int_value())
}

fn emit_require_object<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    object: RuntimeValue<'ctx>,
) -> Result<(), String> {
    if object.tag().get_zero_extended_constant() == Some(TAG_OBJECT) {
        return Ok(());
    }
    let bad = state.builder.build_int_compare(inkwell::IntPredicate::NE,
        object.tag(), tag_const(state, TAG_OBJECT), "not_an_object").map_err(builder_error)?;
    let instruction = placeholder_instruction("LOAD_ATTR", 0);
    emit_condition_error_check(state, unit, &instruction, bad,
        EXC_CODE_ATTRIBUTE, "object has no such attribute")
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

/// The slot of `name` on `object`'s class -- or, when its class has none,
/// a branch to `miss` when given (the run-time lookup of a program with
/// dynamically named attributes) or CPython's AttributeError. Leaves the
/// builder where the slot is known good.
pub(crate) fn emit_attr_slot_or<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    name: &str,
    object: RuntimeValue<'ctx>,
    label: &str,
    miss: Option<inkwell::basic_block::BasicBlock<'ctx>>,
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

    // CPython's AttributeError -- or the caller's run-time lookup.
    state.builder.position_at_end(miss_bb);
    match miss {
        Some(target) => {
            state.builder.build_unconditional_branch(target).map_err(builder_error)?;
        }
        None => {
            emit_missing_object_attribute(state, unit)?;
            if !block_has_terminator(state) {
                state.builder.build_unreachable().map_err(builder_error)?;
            }
        }
    }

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
    // Builtin class values share TAG_CLASS, but never index these dense tables.
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function for class attribute lookup".to_owned())?;
    let valid = state.builder.build_int_compare(inkwell::IntPredicate::ULT, class_id,
        state.i32_type.const_int(state.classes.len() as u64, false), "user_class_in_range")
        .map_err(builder_error)?;
    let hit = state.context.append_basic_block(function, "user_class_attribute");
    let missing = state.context.append_basic_block(function, "builtin_class_attribute_missing");
    state.builder.build_conditional_branch(valid, hit, missing).map_err(builder_error)?;
    state.builder.position_at_end(missing);
    emit_trap(state, "pyib: built-in type has no supported class attribute with this name")?;
    state.builder.position_at_end(hit);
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
    let mut result = RuntimeValue::new(payload, tag);
    let mut captured: Vec<_> = state.classes.iter().filter_map(|(class, info)| {
        state.class_global(class, name).map(|global| (info.index, global))
    }).collect();
    captured.sort_by_key(|(index, _)| *index);
    for (index, global) in captured {
        let (value_ptr, tag_ptr) = state.module_globals.get(&global).copied()
            .ok_or_else(|| format!("class attribute '{global}' has no native storage"))?;
        let value = state.builder.build_load(state.f64_type, value_ptr, "class_data_value")
            .map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, tag_ptr, "class_data_tag")
            .map_err(builder_error)?.into_int_value();
        let matches = state.builder.build_int_compare(inkwell::IntPredicate::EQ, class_id,
            state.i32_type.const_int(index, false), "class_data_matches").map_err(builder_error)?;
        result = RuntimeValue::new(
            state.builder.build_select(matches, value, result.payload(), "class_data_selected")
                .map_err(builder_error)?.into_float_value(),
            state.builder.build_select(matches, tag, result.tag(), "class_data_selected_tag")
                .map_err(builder_error)?.into_int_value());
    }
    if state.classes.values().any(|info| info.metaclass.is_some()) {
        let raw = state
            .builder
            .build_global_string_ptr(name, "meta_cd_name")
            .map_err(builder_error)?
            .as_pointer_value();
        let meta_tag_slot = entry_alloca(state, state.i32_type, "meta_cd_tag")?;
        let meta_val = state
            .builder
            .build_call(
                state.rt.get("pyib_class_dict_get"),
                &[
                    class_id.into(),
                    raw.into(),
                    state.i32_type.const_int(name.len() as u64, false).into(),
                    meta_tag_slot.into(),
                ],
                "meta_cd_val",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_class_dict_get returned void".to_owned())?
            .into_float_value();
        let meta_tag = state
            .builder
            .build_load(state.i32_type, meta_tag_slot, "meta_cd_tag_val")
            .map_err(builder_error)?
            .into_int_value();
        result = emit_select_if_set(state, result, RuntimeValue::new(meta_val, meta_tag))?;
    }
    Ok(result)
}

fn descriptor_classes_with(state: &CompilerState<'_>, member: &str) -> Vec<(u64, String)> {
    let mut found: Vec<_> = state
        .classes
        .iter()
        .filter_map(|(name, info)| {
            state
                .resolve_member(name, member, false)
                .map(|target| (info.index, target))
        })
        .collect();
    found.sort_by_key(|(idx, _)| *idx);
    found
}

fn has_class_global_named(state: &CompilerState<'_>, name: &str) -> bool {
    state.classes.values().any(|info| info.class_globals.contains_key(name))
}

fn emit_class_id_value<'ctx>(
    state: &CompilerState<'ctx>,
    class_id: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let f = state
        .builder
        .build_signed_int_to_float(class_id, state.f64_type, "descr_owner_id")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(f, tag_const(state, TAG_CLASS)))
}

/// Call `descr.__get__(instance, owner)` if `descr` is a `TAG_OBJECT` whose
/// class defines `__get__`. Otherwise return `descr` unchanged.
pub(crate) fn emit_descriptor_get<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    descr: RuntimeValue<'ctx>,
    instance: RuntimeValue<'ctx>,
    owner_class_id: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let getters = descriptor_classes_with(state, "__get__");
    if getters.is_empty() {
        return Ok(descr);
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for descriptor __get__")?;
    let plain_bb = state.context.append_basic_block(function, "descr_get_plain");
    let done_bb = state.context.append_basic_block(function, "descr_get_done");
    let out_val = entry_alloca(state, state.f64_type, "descr_get_val")?;
    let out_tag = entry_alloca(state, state.i32_type, "descr_get_tag")?;
    let owner_val = emit_class_id_value(state, owner_class_id)?;
    let blocks: Vec<_> = getters
        .iter()
        .map(|_| state.context.append_basic_block(function, "descr_get_hit"))
        .collect();
    let cases: Vec<_> = getters
        .iter()
        .zip(&blocks)
        .map(|((idx, _), bb)| (*idx, *bb))
        .collect();
    emit_if_object_class_switch(state, unit, descr, plain_bb, &cases)?;

    state.builder.position_at_end(plain_bb);
    state.builder.build_store(out_val, descr.payload()).map_err(builder_error)?;
    state.builder.build_store(out_tag, descr.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;

    for ((_, target), bb) in getters.iter().zip(blocks) {
        state.builder.position_at_end(bb);
        let call_args = vec![
            StackValueInfo { runtime: descr, known_tag: Some(TAG_OBJECT), known_string_id: None, known_argparser_id: None, known_global_name: None },
            StackValueInfo { runtime: instance, known_tag: None, known_string_id: None, known_argparser_id: None, known_global_name: None },
            StackValueInfo { runtime: owner_val, known_tag: Some(TAG_CLASS), known_string_id: None, known_argparser_id: None, known_global_name: None },
        ];
        let res = emit_direct_call(state, unit, instruction, target, &call_args, None)?;
        emit_propagation_check(state, unit, instruction)?;
        state.builder.build_store(out_val, res.payload()).map_err(builder_error)?;
        state.builder.build_store(out_tag, res.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    }

    state.builder.position_at_end(done_bb);
    let p = state.builder.build_load(state.f64_type, out_val, "descr_val").map_err(builder_error)?.into_float_value();
    let t = state.builder.build_load(state.i32_type, out_tag, "descr_tag").map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(p, t))
}

/// If `class_globals[name]` on `class_id` holds a data descriptor (defining
/// `__get__` plus `__set__` or `__delete__`), call `__get__(object, owner)`,
/// store the result, and branch to `after_bb`. Otherwise fall through.
#[allow(clippy::too_many_arguments)]
fn emit_descriptor_try_data_get<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    object: RuntimeValue<'ctx>,
    class_id: IntValue<'ctx>,
    name: &str,
    result_value_ptr: PointerValue<'ctx>,
    result_tag_ptr: PointerValue<'ctx>,
    after_bb: inkwell::basic_block::BasicBlock<'ctx>,
) -> Result<(), String> {
    if !has_class_global_named(state, name) {
        return Ok(());
    }
    let getters = descriptor_classes_with(state, "__get__");
    let setters = descriptor_classes_with(state, "__set__");
    let deleters = descriptor_classes_with(state, "__delete__");
    if getters.is_empty() || (setters.is_empty() && deleters.is_empty()) {
        return Ok(());
    }
    let data_getters: Vec<_> = getters
        .into_iter()
        .filter(|(idx, _)| {
            setters.iter().any(|(s, _)| s == idx) || deleters.iter().any(|(d, _)| d == idx)
        })
        .collect();
    if data_getters.is_empty() {
        return Ok(());
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for data descriptor lookup")?;
    let descr = emit_class_const_lookup(state, class_id, name)?;
    let owner_val = emit_class_id_value(state, class_id)?;
    let slot_bb = state.context.append_basic_block(function, "data_descr_miss");
    let blocks: Vec<_> = data_getters
        .iter()
        .map(|_| state.context.append_basic_block(function, "data_descr_hit"))
        .collect();
    let cases: Vec<_> = data_getters
        .iter()
        .zip(&blocks)
        .map(|((idx, _), bb)| (*idx, *bb))
        .collect();
    emit_if_object_class_switch(state, unit, descr, slot_bb, &cases)?;
    for ((_, target), bb) in data_getters.iter().zip(blocks) {
        state.builder.position_at_end(bb);
        let call_args = vec![
            StackValueInfo { runtime: descr, known_tag: Some(TAG_OBJECT), known_string_id: None, known_argparser_id: None, known_global_name: None },
            StackValueInfo { runtime: object, known_tag: Some(TAG_OBJECT), known_string_id: None, known_argparser_id: None, known_global_name: None },
            StackValueInfo { runtime: owner_val, known_tag: Some(TAG_CLASS), known_string_id: None, known_argparser_id: None, known_global_name: None },
        ];
        let res = emit_direct_call(state, unit, instruction, target, &call_args, None)?;
        emit_propagation_check(state, unit, instruction)?;
        state.builder.build_store(result_value_ptr, res.payload()).map_err(builder_error)?;
        state.builder.build_store(result_tag_ptr, res.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(slot_bb);
    Ok(())
}

/// If `class_globals[name]` on `object`'s class holds a data descriptor,
/// dispatch `__set__(object, val)` or `__delete__(object)` (or raise
/// `AttributeError` if the descriptor lacks that hook) and jump to `done_bb`.
/// Otherwise falls through with insertion positioned at the miss block.
fn emit_descriptor_try_modify<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    object: RuntimeValue<'ctx>,
    name: &str,
    value: Option<RuntimeValue<'ctx>>,
) -> Result<Option<inkwell::basic_block::BasicBlock<'ctx>>, String> {
    if !has_class_global_named(state, name) {
        return Ok(None);
    }
    let setters = descriptor_classes_with(state, "__set__");
    let deleters = descriptor_classes_with(state, "__delete__");
    if setters.is_empty() && deleters.is_empty() {
        return Ok(None);
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for descriptor modify")?;
    let class_id = emit_object_class(state, unit, object)?;
    let descr = emit_class_const_lookup(state, class_id, name)?;
    let miss_bb = state.context.append_basic_block(function, "descr_mod_miss");
    let done_bb = state.context.append_basic_block(function, "descr_mod_done");
    let (primary, other, missing_msg) = if value.is_some() {
        (&setters, &deleters, format!("attribute '{name}' is read-only"))
    } else {
        (&deleters, &setters, format!("attribute '{name}' cannot be deleted"))
    };
    let mut cases = Vec::new();
    let mut primary_blocks = Vec::new();
    for (idx, target) in primary {
        let bb = state.context.append_basic_block(function, "descr_mod_hit");
        cases.push((*idx, bb));
        primary_blocks.push((bb, target));
    }
    let mut readonly_blocks = Vec::new();
    for (idx, _) in other {
        if primary.iter().any(|(p, _)| p == idx) {
            continue;
        }
        let bb = state.context.append_basic_block(function, "descr_mod_ro");
        cases.push((*idx, bb));
        readonly_blocks.push(bb);
    }
    emit_if_object_class_switch(state, unit, descr, miss_bb, &cases)?;
    for (bb, target) in primary_blocks {
        state.builder.position_at_end(bb);
        let mut call_args = vec![
            StackValueInfo { runtime: descr, known_tag: Some(TAG_OBJECT), known_string_id: None, known_argparser_id: None, known_global_name: None },
            StackValueInfo { runtime: object, known_tag: Some(TAG_OBJECT), known_string_id: None, known_argparser_id: None, known_global_name: None },
        ];
        if let Some(v) = value {
            call_args.push(StackValueInfo { runtime: v, known_tag: None, known_string_id: None, known_argparser_id: None, known_global_name: None });
        }
        emit_direct_call(state, unit, instruction, target, &call_args, None)?;
        emit_propagation_check(state, unit, instruction)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    }
    for bb in readonly_blocks {
        state.builder.position_at_end(bb);
        if state.uses_exceptions {
            emit_raise_builtin(state, unit, instruction, EXC_CODE_ATTRIBUTE, &missing_msg)?;
        } else {
            emit_trap(state, &format!("pyib: {missing_msg}"))?;
        }
        if !block_has_terminator(state) {
            state.builder.build_unreachable().map_err(builder_error)?;
        }
    }
    state.builder.position_at_end(miss_bb);
    Ok(Some(done_bb))
}

/// Invoke `descr.__set_name__(owner, attr_name)` for every class attribute
/// holding a descriptor that defines `__set_name__`.
pub(crate) fn emit_descriptor_set_name<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    class_name: &str,
    class_index: u64,
) -> Result<(), String> {
    let hooks = descriptor_classes_with(state, "__set_name__");
    if hooks.is_empty() {
        return Ok(());
    }
    let Some(globals) = state.classes.get(class_name).map(|info| info.class_globals.clone()) else {
        return Ok(());
    };
    if globals.is_empty() {
        return Ok(());
    }
    let instruction = placeholder_instruction("CALL", 0);
    let owner = RuntimeValue::new(
        state.f64_type.const_float(class_index as f64),
        tag_const(state, TAG_CLASS),
    );
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for __set_name__")?;
    for (attr_name, global) in globals {
        let Some((val_ptr, tag_ptr)) = state.module_globals.get(&global).copied() else {
            continue;
        };
        let payload = state.builder.build_load(state.f64_type, val_ptr, "sn_val").map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, tag_ptr, "sn_tag").map_err(builder_error)?.into_int_value();
        let descr = RuntimeValue::new(payload, tag);
        let next_bb = state.context.append_basic_block(function, "sn_next");
        let blocks: Vec<_> = hooks
            .iter()
            .map(|_| state.context.append_basic_block(function, "sn_hit"))
            .collect();
        let cases: Vec<_> = hooks
            .iter()
            .zip(&blocks)
            .map(|((idx, _), bb)| (*idx, *bb))
            .collect();
        emit_if_object_class_switch(state, unit, descr, next_bb, &cases)?;
        for ((_, target), bb) in hooks.iter().zip(blocks) {
            state.builder.position_at_end(bb);
            let name_val = runtime_string_value(state, string_id(state, &attr_name)?)?;
            let call_args = vec![
                StackValueInfo { runtime: descr, known_tag: Some(TAG_OBJECT), known_string_id: None, known_argparser_id: None, known_global_name: None },
                StackValueInfo { runtime: owner, known_tag: Some(TAG_CLASS), known_string_id: None, known_argparser_id: None, known_global_name: None },
                StackValueInfo { runtime: name_val, known_tag: Some(TAG_STRING), known_string_id: None, known_argparser_id: None, known_global_name: None },
            ];
            emit_direct_call(state, unit, &instruction, target, &call_args, None)?;
            emit_propagation_check(state, unit, &instruction)?;
            state.builder.build_unconditional_branch(next_bb).map_err(builder_error)?;
        }
        state.builder.position_at_end(next_bb);
    }
    Ok(())
}

pub(crate) fn emit_class_load_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    class_value: RuntimeValue<'ctx>,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or_else(|| format!("missing function while loading class const '{name}'"))?;
    let class_id = float_to_i32(state, class_value.payload(), &format!("{name}_class_id"))?;
    emit_refuse_runtime_method_value(state, class_id, name)?;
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
    let instruction = placeholder_instruction("LOAD_ATTR", 0);
    emit_descriptor_get(state, unit, &instruction, looked, none_value(state), class_id)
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
        // Empty enum classes are still iterable. Registration publishes a
        // zero count, so the runtime never reads these member pointers.
        let null = state.ptr_type.const_null();
        return Ok((null, null, null));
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
        let result_value_ptr = entry_alloca(state, state.f64_type, "enum_attr_value")?;
        let result_tag_ptr = entry_alloca(state, state.i32_type, "enum_attr_tag")?;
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
/// `list(Color)`, `sorted(Color)`) — DESIGN.md#enums Stage 2's "constant array of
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
    let call = state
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
/// order — the `__members__` view (DESIGN.md#enums Stage 2). A plain `TAG_LIST` of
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
    let call = state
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
/// members (DESIGN.md#enums Stage 2). Numeric members become switch cases; string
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
    let result_ptr = entry_alloca(state, state.f64_type, "enum_lookup_payload")?;
    if !numeric.is_empty() {
        let payload_i32 = float_to_i32(state, arg.payload(), "enum_lookup_arg")?;
        let cases: Vec<(inkwell::values::IntValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>)> =
            numeric
                .iter()
                .map(|(value, _idx)| {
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

/// Allocate an uninitialized instance for a runtime `TAG_CLASS` value
/// (`object.__new__(cls)` / `super().__new__(cls)`).
pub(crate) fn emit_allocate_for_class_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    cls: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for object.__new__")?;
    let class_id = state
        .builder
        .build_float_to_signed_int(cls.payload(), state.i32_type, "new_class_id")
        .map_err(builder_error)?;
    let done_bb = state.context.append_basic_block(function, "obj_new_done");
    let miss_bb = state.context.append_basic_block(function, "obj_new_miss");
    let out_slot = entry_alloca(state, state.f64_type, "obj_new_payload")?;
    let mut rows: Vec<(u64, String)> = state
        .classes
        .iter()
        .filter(|(_, info)| {
            !info.native_str && !info.tuple_base && info.native_tuple_fields.is_none() && info.enum_kind.is_none()
        })
        .map(|(name, info)| (info.index, name.clone()))
        .collect();
    rows.sort_by_key(|(idx, _)| *idx);
    let blocks: Vec<_> = rows
        .iter()
        .map(|_| state.context.append_basic_block(function, "obj_new_cls"))
        .collect();
    let cases: Vec<_> = rows
        .iter()
        .zip(&blocks)
        .map(|((idx, _), bb)| (state.i32_type.const_int(*idx, false), *bb))
        .collect();
    state
        .builder
        .build_switch(class_id, miss_bb, &cases)
        .map_err(builder_error)?;
    for ((idx, _), bb) in rows.iter().zip(blocks) {
        state.builder.position_at_end(bb);
        let obj = allocate_object(state, *idx)?;
        state.builder.build_store(out_slot, obj).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(miss_bb);
    emit_trap(state, "pyib: object.__new__() requires a supported user class")?;
    state.builder.position_at_end(done_bb);
    let payload = state
        .builder
        .build_load(state.f64_type, out_slot, "obj_new_result")
        .map_err(builder_error)?
        .into_float_value();
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_OBJECT)))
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
    if let Some(missing) = info.abstract_methods.as_ref().filter(|m| !m.is_empty()) {
        let short = class_name.rsplit(&[':', '.'][..]).next().unwrap_or(class_name);
        let noun = if missing.len() == 1 { "method" } else { "methods" };
        let quoted: Vec<String> = missing.iter().map(|n| format!("'{n}'")).collect();
        let message = format!(
            "Can't instantiate abstract class {short} without an implementation for abstract {noun} {}",
            quoted.join(", ")
        );
        if state.uses_exceptions {
            emit_raise_builtin(state, unit, instruction, EXC_CODE_TYPE, &message)?;
        } else {
            emit_trap(state, &format!("TypeError: {message}"))?;
        }
        if !block_has_terminator(state) {
            push_value(state, unit, none_value(state))?;
        }
        return Ok(());
    }
    if info.native_str {
        if !info.methods.is_empty() || !info.properties.is_empty()
            || info.class_consts.keys().any(|k| k != "__qualname__")
            || !info.class_globals.is_empty() || !info.unsupported.is_empty()
        {
            return Err(format!("class '{class_name}': constructing a native str subclass with custom members is not supported yet"));
        }
        if args.len() > 1 || kw_names.is_some() {
            return Err(error_at(instruction, format!("str subclass '{class_name}' supports zero or one positional argument")));
        }
        let text = emit_builtin_type_call(state, unit, instruction,
            crate::ir::builtin_types::BuiltinType::Str, args, None)?;
        if let Some(text) = text {
            let value = state.builder.build_call(state.rt.get("pyib_str_subclass"),
                &[text.payload().into(), state.i32_type.const_int(info.index, false).into()], "str_subclass")
                .map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or_else(|| "pyib_str_subclass returned void".to_owned())?.into_float_value();
            return push_value(state, unit, RuntimeValue::new(value, tag_const(state, TAG_STRING)));
        }
        return Ok(());
    }
    if info.tuple_base && info.native_tuple_fields.is_none() {
        if state.resolve_member(class_name, "__new__", false).is_some() {
            return Err(format!("class '{class_name}': constructing a tuple subclass with custom '__new__' is not supported yet"));
        }
        if let Some(tuple) = emit_builtin_type_call(
            state,
            unit,
            instruction,
            crate::ir::builtin_types::BuiltinType::Tuple,
            args,
            kw_names,
        )? {
            return push_value(state, unit, tuple);
        }
        return Ok(());
    }
    if info.native_tuple_fields.is_some() {
        let initializer = state.resolve_member(class_name, "__init__", false)
            .ok_or("native NamedTuple has no constructor signature")?;
        let mut call_args = vec![StackValueInfo {
            runtime: RuntimeValue::new(state.f64_type.const_float(info.index as f64), tag_const(state, TAG_CLASS)),
            known_tag: Some(TAG_CLASS), known_string_id: None, known_argparser_id: None, known_global_name: None,
        }];
        call_args.extend_from_slice(args);
        let tuple = emit_direct_call(state, unit, instruction, &initializer, &call_args, kw_names)?;
        emit_propagation_check(state, unit, instruction)?;
        let specification = info.class_consts["$pyib$namedtuple_layout$"].as_str().ok_or("invalid NamedTuple layout")?;
        let value = state.builder.build_call(state.rt.get("pyib_tuple_subclass"),
            &[tuple.payload().into(), state.i32_type.const_int(info.index, false).into(),
              state.f64_type.const_float(string_id(state, specification)? as f64).into()], "tuple_subclass")
            .map_err(builder_error)?.try_as_basic_value().basic().ok_or("tuple_subclass returned void")?.into_float_value();
        return push_value(state, unit, RuntimeValue::new(value, tag_const(state, TAG_TUPLE)));
    }
    if !info.native_local && info.enum_kind.is_none() {
        if let Some(new_fn) = state.resolve_member(class_name, "__new__", false) {
            let mut new_args = Vec::with_capacity(args.len() + 1);
            new_args.push(StackValueInfo {
                runtime: RuntimeValue::new(
                    state.f64_type.const_float(info.index as f64),
                    tag_const(state, TAG_CLASS),
                ),
                known_tag: Some(TAG_CLASS),
                known_string_id: None,
                known_argparser_id: None,
                known_global_name: None,
            });
            new_args.extend_from_slice(args);
            let created = emit_direct_call(state, unit, instruction, &new_fn, &new_args, kw_names)?;
            emit_propagation_check(state, unit, instruction)?;
            if let Some(init_fn) = state.resolve_member(class_name, "__init__", false) {
                let is_inst_f64 = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_isinstance"),
                        &[
                            created.payload().into(),
                            created.tag().into(),
                            state.f64_type.const_float(info.index as f64).into(),
                            tag_const(state, TAG_CLASS).into(),
                        ],
                        "new_is_instance",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or("pyib_isinstance returned void")?
                    .into_float_value();
                let is_inst = state
                    .builder
                    .build_float_compare(
                        inkwell::FloatPredicate::ONE,
                        is_inst_f64,
                        state.f64_type.const_float(0.0),
                        "new_run_init",
                    )
                    .map_err(builder_error)?;
                let function = state
                    .builder
                    .get_insert_block()
                    .and_then(|b| b.get_parent())
                    .ok_or_else(|| error_at(instruction, "no function for __new__"))?;
                let init_bb = state.context.append_basic_block(function, "new_init");
                let done_bb = state.context.append_basic_block(function, "new_done");
                state
                    .builder
                    .build_conditional_branch(is_inst, init_bb, done_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(init_bb);
                let mut init_args = Vec::with_capacity(args.len() + 1);
                init_args.push(StackValueInfo {
                    runtime: created,
                    known_tag: Some(TAG_OBJECT),
                    known_string_id: None,
                    known_argparser_id: None,
                    known_global_name: None,
                });
                init_args.extend_from_slice(args);
                emit_direct_call(state, unit, instruction, &init_fn, &init_args, kw_names)?;
                emit_propagation_check(state, unit, instruction)?;
                state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
                state.builder.position_at_end(done_bb);
            }
            return push_value(state, unit, created);
        }
    }
    // Packed by the runtime, which is the only side that knows the generation
    // the row is wearing. It used to be packed here with a constant zero,
    // because the object table never recycled a row and so never had one.
    let object = RuntimeValue::new(
        allocate_object(state, info.index)?,
        tag_const(state, TAG_OBJECT),
    );

    // `__init__` may be inherited, so resolve it through the MRO rather than
    // reading this class's own table.
    if info.native_local {
        let mut call_args = vec![StackValueInfo {
            runtime: object, known_tag: Some(TAG_OBJECT), known_string_id: None,
            known_argparser_id: None, known_global_name: None,
        }];
        call_args.extend_from_slice(args);
        let bound = if let Some(initializer) = state.resolve_member(class_name, "__init__", false) {
            bind_call_arguments(state, unit, instruction, &initializer, &call_args, kw_names)?
        } else {
            if !args.is_empty() {
                return Err(error_at(instruction, "native thread-local class without __init__ does not support initialization arguments"));
            }
            vec![object]
        };
        let saved: Vec<_> = bound.iter().skip(1).copied().collect();
        let captured = emit_build_sequence_value(state, unit, &saved, TAG_TUPLE)?;
        state.builder.build_call(state.rt.get("pyib_local_bind"),
            &[object.payload().into(), captured.payload().into()], "").map_err(builder_error)?;
        state.builder.build_call(state.rt.get("pyib_local_construct"),
            &[object.payload().into()], "local_construct").map_err(builder_error)?;
        emit_propagation_check(state, unit, instruction)?;
    } else { match state.resolve_member(class_name, "__init__", false) {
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
        // A dict subclass without `__init__` is `dict(source, **kw)`: the
        // base takes the arguments.
        None if !args.is_empty() && info.dict_base => {
            let keywords = kw_names.unwrap_or(&[]);
            let positional = args.len() - keywords.len();
            if positional > 1 || keywords.iter().any(|k| k == "*" || k == "**") {
                return Err(error_at(instruction, format!("dict subclass '{class_name}' with these arguments is not supported")));
            }
            let none = none_value(state);
            let source = if positional == 1 { args[0].runtime } else { none };
            let mapping = if keywords.is_empty() {
                none
            } else {
                let dict = state.builder.build_call(state.rt.get("pyib_dict_new"), &[], "dict_keywords")
                    .map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("pyib_dict_new returned void")?.into_float_value();
                for (keyword, value) in keywords.iter().zip(&args[positional..]) {
                    let key = runtime_string_value(state, string_id(state, keyword)?)?;
                    state.builder.build_call(state.rt.get("pyib_dict_store"), &[
                        dict.into(), key.payload().into(), key.tag().into(),
                        value.runtime.payload().into(), value.runtime.tag().into(),
                    ], "").map_err(builder_error)?;
                }
                RuntimeValue::new(dict, tag_const(state, TAG_DICT))
            };
            emit_attribute_call(state, unit, "pyib_dict_base_update", &[
                object.payload().into(), source.payload().into(), source.tag().into(),
                mapping.payload().into(), mapping.tag().into(),
            ])?;
        }
        // A list subclass without `__init__` is `list(iterable)`.
        None if !args.is_empty() && info.list_base => {
            if args.len() > 1 || kw_names.is_some_and(|names| !names.is_empty()) {
                return Err(error_at(instruction, format!("list subclass '{class_name}' takes at most one positional argument")));
            }
            emit_attribute_call(state, unit, "pyib_list_base_update", &[
                object.payload().into(), args[0].runtime.payload().into(), args[0].runtime.tag().into(),
            ])?;
        }
        // No `__init__` anywhere in the MRO: `object.__init__` takes nothing,
        // and CPython's TypeError names the class.
        None if !args.is_empty() => {
            let display = class_name.rsplit(':').next().unwrap_or(class_name);
            emit_call_type_error(state, unit, instruction, &format!("{display}() takes no arguments"))?;
        }
        None => {}
    } }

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
        if state.classes[&class_name].native_str {
            if args.len() <= 1 && kw_names.is_none() {
                constructible.push((index, class_name));
            } else {
                errors.push(format!("{class_name} requires zero or one positional argument"));
            }
            continue;
        }
        // Ask first whether this class could take the call, so a class that
        // cannot does not abort the whole compile.
        if let Some(qualname) = state.resolve_member(&class_name, "__init__", false) {
            let arity_ok = call_binds(state, &qualname, args.len() + 1, kw_names);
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
    if constructible.is_empty() && kw_names.is_some() {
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
    let result_ptr = entry_alloca(state, state.f64_type, "class_call_result")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "class_call_result_tag")?;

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
    let mut switch_cases: Vec<_> = cases
        .iter()
        .map(|(index, _, bb)| (state.i32_type.const_int(*index, false), *bb))
        .collect();
    let builtin_cases: Vec<_> = crate::ir::builtin_types::BuiltinType::CALLABLE.into_iter()
        .map(|ty| (ty, state.context.append_basic_block(function, "builtin_type_call")))
        .collect();
    switch_cases.extend(builtin_cases.iter().map(|(ty, bb)| (state.i32_type.const_int(ty.index(), false), *bb)));
    state
        .builder
        .build_switch(class_id, trap_bb, &switch_cases)
        .map_err(builder_error)?;

    for (_, class_name, case_bb) in &cases {
        state.builder.position_at_end(*case_bb);
        emit_instantiate(state, unit, instruction, class_name, args, kw_names)?;
        if !block_has_terminator(state) {
            let object = pop_value(state, unit)?;
            state
                .builder
                .build_store(result_ptr, object.payload())
                .map_err(builder_error)?;
            state.builder.build_store(tag_ptr, object.tag()).map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
    }

    for (ty, block) in builtin_cases {
        state.builder.position_at_end(block);
        if let Some(value) = emit_builtin_type_call(state, unit, instruction, ty, args, kw_names)? {
            state.builder.build_store(result_ptr, value.payload()).map_err(builder_error)?;
            state.builder.build_store(tag_ptr, value.tag()).map_err(builder_error)?;
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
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
    let tag = state.builder.build_load(state.i32_type, tag_ptr, "class_call_tag")
        .map_err(builder_error)?.into_int_value();
    push_value(state, unit, RuntimeValue::new(value, tag))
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
    kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_function_call_with_targets(state, unit, instruction, callee, args, kw_names, None)
}

/// Consume a finalized, complete target set only for a proved plain function.
/// Validate every qualified name before narrowing: a missing member means the
/// entire set is unknown, not permission to discard that possible callee.
pub(crate) fn emit_function_call_with_targets<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
    targets: Option<&BTreeSet<String>>,
) -> Result<RuntimeValue<'ctx>, String> {
    let known = targets.filter(|names| state.new_optimizations && !names.is_empty())
        .and_then(|names| names.iter().map(|name| {
            state.function_indices.get(name).map(|&index| (index, name.clone()))
        }).collect::<Option<Vec<_>>>());
    if let Some(candidates) = &known {
        if let [(_, name)] = candidates.as_slice() {
            // Preserve runtime arity/binding traps. The ordinary direct binder
            // would instead reject compilation for an unbindable invocation.
            if call_binds(state, name, args.len(), kw_names) {
                return emit_direct_call(state, unit, instruction, name, args, kw_names);
            }
        }
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for a function call"))?;

    let mut candidates: Vec<(u64, String)> = known.unwrap_or_else(|| state
        .function_indices
        .iter()
        .map(|(name, &index)| (index, name.clone()))
        .collect());
    candidates.sort_by_key(|(index, _)| *index);

    let after_bb = state
        .context
        .append_basic_block(function, "func_call_after");
    let value_ptr = entry_alloca(state, state.f64_type, "func_call_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "func_call_tag")?;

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
        let arity_ok = call_binds(state, name, args.len(), kw_names);
        if !arity_ok {
            // CPython's TypeError for this function, when the arguments are
            // all explicit; a `*`/`**` call keeps the trap.
            let keywords = kw_names.unwrap_or(&[]);
            let explicit = !keywords.iter().any(|key| key == "*" || key == "**");
            match call_bind_error(state, name, args.len() - keywords.len(), keywords).filter(|_| explicit) {
                Some(message) => {
                    emit_call_type_error(state, unit, instruction, &message)?;
                    state.builder.build_unreachable().map_err(builder_error)?;
                }
                None => emit_trap(
                    state,
                    &format!("pyib: function '{name}' cannot take {} argument(s)", args.len()),
                )?,
            }
            continue;
        }
        let result = emit_direct_call(state, unit, instruction, name, args, kw_names)?;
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
    emit_call_value(state, unit, instruction, callee, args, kw_names, false)
}

/// A call through a value the run time can only have made a function or a
/// closure: a method installed on a class (`C.m = f`), which the store
/// refuses for any other value. The class, instance and dtype arms of
/// `emit_call_unknown` are left out, because they cannot be taken -- and an
/// instance's `__call__` handed this call's receiver-bound arguments would
/// otherwise be refused at compile time for a call that never happens.
pub(crate) fn emit_call_function_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_call_value(state, unit, instruction, callee, args, kw_names, true)
}

pub(crate) fn emit_call_callable_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_call_value(state, unit, instruction, callee, args, kw_names, false)
}

#[allow(clippy::too_many_arguments)]
fn emit_call_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
    functions_only: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    if !outlines_calls(state) {
        return emit_call_value_inline(state, unit, instruction, callee, args, kw_names, functions_only);
    }
    // The dispatch reads the arity, the keyword names and which arms exist,
    // so those are the shape; the callee and the arguments are operands.
    let key = format!("value:{}:{kw_names:?}:{functions_only}", args.len());
    let mut operands = Vec::with_capacity(args.len() + 1);
    operands.push(callee);
    operands.extend_from_slice(args);
    let keywords = kw_names.map(<[String]>::to_vec);
    emit_outlined_call(state, unit, instruction, &key, &operands, |state, unit, instruction, operands| {
        emit_call_value_inline(state, unit, instruction, operands[0], &operands[1..], keywords.as_deref(), functions_only)
    })
}

#[allow(clippy::too_many_arguments)]
fn emit_call_value_inline<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
    functions_only: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for a call through a value"))?;

    let (constructible, class_errors) = match functions_only {
        true => (Vec::new(), Vec::new()),
        false => constructible_classes(state, args, kw_names),
    };
    // Class and function values use the same signature binder, including
    // keyword-only parameters, defaults, *args and **kwargs.
    let callable_functions = !state.function_indices.is_empty();
    // An *instance* is callable when its class defines `__call__`, and that is
    // an ordinary method call: `spl(t)` is `spl.__call__(t)`. It reaches here
    // rather than having its own path because the callee is a value like any
    // other, and the tag it carries is what says which of the four it is.
    let callable_objects = !functions_only && !state.member_implementations("__call__", false).is_empty();
    let callable_numpy = !functions_only && kw_names.is_none() && args.len() <= 1;
    let callable_builtin_types = !functions_only && kw_names.is_none();
    // Nothing a function value could name: the arm is dead, and stays a trap
    // rather than a compile error for a call that cannot happen.
    if functions_only && !callable_functions {
        emit_trap(state, "pyib: value is not callable")?;
        let dead = state.context.append_basic_block(function, "value_call_dead");
        state.builder.position_at_end(dead);
        return Ok(none_value(state));
    }
    if constructible.is_empty() && !callable_builtin_types && !callable_functions && !callable_objects && !callable_numpy {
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

    let value_ptr = entry_alloca(state, state.f64_type, "value_call_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "value_call_tag")?;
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
    let class_bb = (!constructible.is_empty() || callable_builtin_types).then(|| {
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

    let numpy_bb = callable_numpy.then(|| {
        let block = state.context.append_basic_block(function, "value_call_numpy");
        cases.push((tag_const(state, TAG_NUMPY_DTYPE), block));
        block
    });

    state
        .builder
        .build_switch(callee.runtime.tag(), trap_bb, &cases)
        .map_err(builder_error)?;

    if let Some(numpy_bb) = numpy_bb {
        state.builder.position_at_end(numpy_bb);
        let result = emit_numpy_scalar_call(state, instruction, callee.runtime, args, &[])?;
        store_call_result(state, value_ptr, tag_ptr, result)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }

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

    if let (Some(function_bb), Some(closure_bb)) = (function_bb, closure_bb) {
        let dispatch_bb = state
            .context
            .append_basic_block(function, "value_call_dispatch");
        state.builder.position_at_end(function_bb);
        state
            .builder
            .build_unconditional_branch(dispatch_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(closure_bb);
        // The same two steps the `Tag::Closure` arm takes: the cells go into
        // the global the callee reads at entry, and the index the function
        // switch needs is the closure's first element rather than its payload.
        let closure_ptr = emit_exec_field_ptr(state, ExecField::CurrentClosure)?;
        state
            .builder
            .build_store(closure_ptr, callee.runtime.payload())
            .map_err(builder_error)?;
        let index = emit_list_load_index(state, unit, callee.runtime, state.i32_type.const_zero())?;
        // A load helper may introduce blocks: the phi must name the actual
        // predecessor, not necessarily the closure arm's entry block.
        let closure_end = state
            .builder
            .get_insert_block()
            .ok_or_else(|| error_at(instruction, "missing closure preparation block"))?;
        state
            .builder
            .build_unconditional_branch(dispatch_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(dispatch_bb);
        let function_index = state
            .builder
            .build_phi(state.f64_type, "value_call_function_index")
            .map_err(builder_error)?;
        function_index.add_incoming(&[
            (&callee.runtime.payload(), function_bb),
            (&index.payload(), closure_end),
        ]);
        let as_function = StackValueInfo {
            runtime: RuntimeValue::new(
                function_index.as_basic_value().into_float_value(),
                tag_const(state, TAG_FUNCTION),
            ),
            known_tag: Some(TAG_FUNCTION),
            ..callee
        };
        let result = emit_dynamic_function_call(state, unit, instruction, as_function, args, kw_names)?;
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
        // The arm is a guess about a value of unknown type, so a `__call__`
        // no class could bind with these arguments is CPython's TypeError if
        // the guess comes true, not a reason to refuse the whole program.
        let binding = state.member_binding("__call__").map_err(|msg| error_at(instruction, msg))?;
        let argc = args.len() + usize::from(binding != MemberBinding::Static);
        let binds = state.member_implementations("__call__", false).iter().any(|(_, qualname)|
            arm_takes_call(state, qualname, argc, kw_names));
        if binds {
            push_value(state, unit, callee.runtime)?;
            emit_method_call(state, unit, instruction, "__call__", args, kw_names, None)?;
            let result = pop_value(state, unit)?;
            store_call_result(state, value_ptr, tag_ptr, result)?;
        } else if state.uses_exceptions {
            emit_raise_builtin(state, unit, instruction, EXC_CODE_TYPE, "__call__() cannot take these arguments")?;
        } else {
            emit_trap(state, "pyib: __call__() cannot take these arguments")?;
        }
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
    unit: &mut UnitState<'ctx>,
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

/// A method's definition-time decorator result is a rooted native callable.
/// Raw function-value calls continue to use emit_direct_call: decorators must
/// be able to call the undecorated function they received without recursing.
pub(crate) fn emit_method_implementation<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>, instruction: &PyInstruction,
    qualname: &str, args: &[StackValueInfo<'ctx>], kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    if let Some(global) = state.function_method_decorators.get(qualname).cloned() {
        let (payload, tag) = state.module_globals.get(&global).copied()
            .ok_or_else(|| format!("decorated method '{global}' has no native storage"))?;
        let payload = state.builder.build_load(state.f64_type, payload, "decorated_method")
            .map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, tag, "decorated_method_tag")
            .map_err(builder_error)?.into_int_value();
        return emit_call_unknown(state, unit, instruction, StackValueInfo {
            runtime: RuntimeValue::new(payload, tag), known_string_id: None, known_tag: None,
            known_argparser_id: None, known_global_name: None,
        }, args, kw_names);
    }
    emit_direct_call(state, unit, instruction, qualname, args, kw_names)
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
    emit_ensure_local_receiver(state, unit, receiver)?;
    // Class access returns a property descriptor rather than invoking its
    // getter. Class values now flow through decorators as unknown receivers;
    // do not let the single-candidate fast path run a getter on such a value.
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("missing property dispatch function")?;
    let class = state.context.append_basic_block(function, "property_class_unsupported");
    let instance = state.context.append_basic_block(function, "property_instance");
    let is_class = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        receiver.tag(), tag_const(state, TAG_CLASS), "property_is_class").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_class, class, instance).map_err(builder_error)?;
    state.builder.position_at_end(class);
    emit_trap(state, "pyib: property descriptor values on class objects are not supported")?;
    state.builder.position_at_end(instance);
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
        known_tag: if all_enum { Some(TAG_ENUM) } else { receiver.tag().get_zero_extended_constant() },
        known_argparser_id: None,
            known_global_name: None,
    }];

    if candidates.len() == 1 && state.classes.len() == 1 && !state.classes.values().any(|info| info.native_tuple_fields.is_some()) {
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
        emit_instance_dispatch_class(state, unit, receiver)?
    };
    let result_ptr = entry_alloca(state, state.f64_type, "property_value")?;
    let result_tag_ptr = entry_alloca(state, state.i32_type, "property_tag")?;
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

    if all_enum {
        emit_trap(state, "pyib: enum has no such property")?;
    } else {
        // Other classes may have a plain field with this name. A descriptor
        // in one class must not change attribute reads on an unrelated class.
        let value = if state.classes.values().any(|info| info.native_tuple_fields.is_some()) {
            emit_namedtuple_attribute(state, unit, name, receiver)?
        } else {
            emit_object_load_attr(state, unit, name, receiver)?
        };
        state.builder.build_store(result_ptr, value.payload()).map_err(builder_error)?;
        state.builder.build_store(result_tag_ptr, value.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }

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

fn emit_missing_object_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<(), String> {
    if state.uses_exceptions {
        let instruction = placeholder_instruction("LOAD_ATTR", 0);
        emit_raise_builtin(state, unit, &instruction, EXC_CODE_ATTRIBUTE, "object has no such attribute")
    } else {
        emit_trap(state, "pyib: object has no such attribute")
    }
}

pub(crate) fn has_namedtuple_field(state: &CompilerState<'_>, name: &str) -> bool {
    state.classes.values().any(|info| info.native_tuple_fields.as_ref().is_some_and(|fields|
        fields.iter().any(|field| field == name)))
}

/// A field read with an unsettled receiver must retain ordinary object/property
/// dispatch on its other arm. Tuple rows never index the object slot table.
pub(crate) fn emit_namedtuple_attribute<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>,
    name: &str, receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent()).ok_or("missing tuple field function")?;
    let tuple_bb = state.context.append_basic_block(function, "tuple_field");
    let object_bb = state.context.append_basic_block(function, "tuple_field_object");
    let after = state.context.append_basic_block(function, "tuple_field_after");
    let is_tuple = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        receiver.tag(), tag_const(state, TAG_TUPLE), "field_is_tuple").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_tuple, tuple_bb, object_bb).map_err(builder_error)?;
    state.builder.position_at_end(tuple_bb);
    let name_id = state.f64_type.const_float(string_id(state, name)? as f64);
    let args = [receiver.payload().into(), name_id.into()];
    let tag = state.builder.build_call(state.rt.get("pyib_tuple_attr_tag"), &args, "tuple_field_tag")
        .map_err(builder_error)?.try_as_basic_value().basic().ok_or("tuple_attr_tag returned void")?.into_int_value();
    let unsupported = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        tag, state.i32_type.const_int((-2i32) as u64, true), "tuple_field_unsupported").map_err(builder_error)?;
    let unsupported_bb = state.context.append_basic_block(function, "tuple_metadata_unsupported");
    let field_bb = state.context.append_basic_block(function, "tuple_field_supported");
    state.builder.build_conditional_branch(unsupported, unsupported_bb, field_bb).map_err(builder_error)?;
    state.builder.position_at_end(unsupported_bb);
    emit_trap(state, "pyib: NamedTuple metadata, private attributes, and inherited method values are not supported")?;
    state.builder.position_at_end(field_bb);
    let missing = state.builder.build_int_compare(inkwell::IntPredicate::SLT,
        tag, state.i32_type.const_zero(), "tuple_field_missing").map_err(builder_error)?;
    let instruction = placeholder_instruction("LOAD_ATTR", 0);
    emit_condition_error_check(state, unit, &instruction, missing, EXC_CODE_ATTRIBUTE, "object has no such attribute")?;
    let payload = state.builder.build_call(state.rt.get("pyib_tuple_attr_value"), &args, "tuple_field_value")
        .map_err(builder_error)?.try_as_basic_value().basic().ok_or("tuple_attr_value returned void")?.into_float_value();
    let tuple_end = state.builder.get_insert_block().ok_or("missing tuple field block")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(object_bb);
    let other = emit_object_load_attr(state, unit, name, receiver)?;
    let other_end = state.builder.get_insert_block().ok_or("missing object field block")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(after);
    let value_phi = state.builder.build_phi(state.f64_type, "field_value").map_err(builder_error)?;
    value_phi.add_incoming(&[(&payload, tuple_end), (&other.payload(), other_end)]);
    let tag_phi = state.builder.build_phi(state.i32_type, "field_tag").map_err(builder_error)?;
    tag_phi.add_incoming(&[(&tag, tuple_end), (&other.tag(), other_end)]);
    Ok(RuntimeValue::new(value_phi.as_basic_value().into_float_value(), tag_phi.as_basic_value().into_int_value()))
}

/// `obj.name` where `obj` is an instance: a load from its attribute slots.
pub(crate) fn emit_object_load_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    object: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let object = if state.exc_classes.has_member_classes() {
        emit_exc_backing_or_self(state, object)?
    } else {
        object
    };
    // `obj.__dict__`: a fresh dict of the instance's attributes.
    if name == "__dict__" {
        let dict = emit_attribute_call(state, unit, "pyib_object_dict", &[object.payload().into(), object.tag().into()])?;
        return Ok(RuntimeValue::new(dict, tag_const(state, TAG_DICT)));
    }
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
    emit_missing_object_attribute(state, unit)?;

    state.builder.position_at_end(object_bb);
    let slots_payload = emit_object_slots(state, unit, object)?;
    let slots_id = emit_id_index(state, slots_payload, "slots_id")?;
    let has_class_const = state.has_class_const(name);
    if has_class_const {
        let class_id = emit_object_class(state, unit, object)?;
        let result_value_ptr = entry_alloca(state, state.f64_type, "attr_result_value")?;
        let result_tag_ptr = entry_alloca(state, state.i32_type, "attr_result_tag")?;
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
        let load_instruction = placeholder_instruction("LOAD_ATTR", 0);
        emit_descriptor_try_data_get(
            state,
            unit,
            &load_instruction,
            object,
            class_id,
            name,
            result_value_ptr,
            result_tag_ptr,
            after_bb,
        )?;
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
        emit_refuse_runtime_method_value(state, class_id, name)?;
        let captured = emit_class_const_lookup(state, class_id, name)?;
        let cc_tag = captured.tag();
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
        let resolved_cc = emit_descriptor_get(
            state,
            unit,
            &load_instruction,
            captured,
            object,
            class_id,
        )?;
        state
            .builder
            .build_store(result_value_ptr, resolved_cc.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, resolved_cc.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(missing_bb);
        if state.runtime_method_names.contains(name) {
            let class = emit_object_class(state, unit, object)?;
            emit_refuse_runtime_method_value(state, class, name)?;
        }
        emit_missing_object_attribute(state, unit)?;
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
        // A miss looks further when attributes can be named at run time
        // (`$dict`) or some class defines `__getattr__`.
        let has_getattr = !state.member_implementations("__getattr__", false).is_empty() && name != "__getattr__";
        let dynamic_bb = (state.uses_dynamic_attributes || has_getattr)
            .then(|| state.context.append_basic_block(function, "attr_dynamic"));
        let index = emit_attr_slot_or(state, unit, name, object, "attr", dynamic_bb)?;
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
        if let Some(dynamic_bb) = dynamic_bb {
            // Not in a slot: perhaps set by name (`setattr`), in `$dict`.
            state.builder.build_unconditional_branch(dynamic_bb).map_err(builder_error)?;
            let after_bb = state.context.append_basic_block(function, "attr_after");
            let value_slot = entry_alloca(state, state.f64_type, "attr_dynamic_value")?;
            let tag_slot = entry_alloca(state, state.i32_type, "attr_dynamic_tag")?;
            state.builder.position_at_end(found_bb);
            let found = state.builder.build_load(state.f64_type, value_ptr, "attr_value").map_err(builder_error)?;
            state.builder.build_store(value_slot, found).map_err(builder_error)?;
            state.builder.build_store(tag_slot, tag).map_err(builder_error)?;
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            state.builder.position_at_end(dynamic_bb);
            let text = state.builder.build_global_string_ptr(name, "attr_name_text").map_err(builder_error)?;
            let name_value = state.builder.build_call(state.rt.get("pyib_str_new"), &[
                text.as_pointer_value().into(), state.i32_type.const_int(name.len() as u64, false).into(),
            ], "attr_name").map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or("pyib_str_new returned void")?.into_float_value();
            let out_tag = entry_alloca(state, state.i32_type, "attr_dynamic_out_tag")?;
            // The `$dict` first (with `__getattr__` to come, a miss there is
            // the sentinel tag UNSET rather than AttributeError).
            let unset = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_UNSET));
            let (payload, dynamic_tag) = if state.uses_dynamic_attributes {
                let payload = emit_attribute_call(state, unit, "pyib_object_getattr", &[
                    object.payload().into(), object.tag().into(), name_value.into(), tag_const(state, TAG_STRING).into(),
                    state.i32_type.const_int(u64::from(has_getattr), false).into(),
                    unset.payload().into(), unset.tag().into(), out_tag.into(),
                ])?;
                let tag = state.builder.build_load(state.i32_type, out_tag, "attr_dynamic_tag_value")
                    .map_err(builder_error)?.into_int_value();
                (payload, tag)
            } else {
                (unset.payload(), unset.tag())
            };
            state.builder.build_store(value_slot, payload).map_err(builder_error)?;
            state.builder.build_store(tag_slot, dynamic_tag).map_err(builder_error)?;
            if has_getattr {
                // `obj.__getattr__(name)`.
                let missed = state.builder.build_int_compare(inkwell::IntPredicate::EQ, dynamic_tag,
                    tag_const(state, TAG_UNSET), "attr_missed").map_err(builder_error)?;
                let hook_bb = state.context.append_basic_block(function, "attr_getattr_hook");
                state.builder.build_conditional_branch(missed, hook_bb, after_bb).map_err(builder_error)?;
                state.builder.position_at_end(hook_bb);
                let instruction = placeholder_instruction("CALL", 0);
                push_value(state, unit, object)?;
                let argument = StackValueInfo {
                    runtime: RuntimeValue::new(name_value, tag_const(state, TAG_STRING)),
                    known_tag: Some(TAG_STRING),
                    known_string_id: None,
                    known_argparser_id: None,
                    known_global_name: None,
                };
                emit_method_call(state, unit, &instruction, "__getattr__", &[argument], None, None)?;
                let hooked = pop_value(state, unit)?;
                emit_propagation_check(state, unit, &instruction)?;
                state.builder.build_store(value_slot, hooked.payload()).map_err(builder_error)?;
                state.builder.build_store(tag_slot, hooked.tag()).map_err(builder_error)?;
            }
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            state.builder.position_at_end(after_bb);
            let payload = state.builder.build_load(state.f64_type, value_slot, "attr_result").map_err(builder_error)?.into_float_value();
            let tag = state.builder.build_load(state.i32_type, tag_slot, "attr_result_tag").map_err(builder_error)?.into_int_value();
            return Ok(RuntimeValue::new(payload, tag));
        }
        if state.runtime_method_names.contains(name) {
            let class = emit_object_class(state, unit, object)?;
            emit_refuse_runtime_method_value(state, class, name)?;
        }
        emit_missing_object_attribute(state, unit)?;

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
/// A class constant's name may also be an instance slot. Test the receiver's
/// runtime tag before interpreting its payload as a class index.
pub(crate) fn emit_class_or_object_load_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or_else(|| "class/instance attribute outside a function".to_owned())?;
    let class_bb = state.context.append_basic_block(function, "attr_class_receiver");
    let object_bb = state.context.append_basic_block(function, "attr_instance_receiver");
    let after_bb = state.context.append_basic_block(function, "attr_receiver_join");
    let is_class = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        receiver.tag(), tag_const(state, TAG_CLASS), "attr_is_class").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_class, class_bb, object_bb).map_err(builder_error)?;
    state.builder.position_at_end(class_bb);
    let class_value = if name == "__name__" {
        emit_native_class_name(state, receiver)?
    } else {
        emit_class_load_const(state, unit, receiver, name)?
    };
    let class_end = state.builder.get_insert_block().unwrap();
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(object_bb);
    let object_value = if name == "__name__" {
        let is_obj = emit_is_object(state, receiver)?;
        emit_branch_value(
            state,
            unit,
            is_obj,
            |state, unit| emit_object_load_attr(state, unit, name, receiver),
            |state, unit| {
                let raw = state
                    .builder
                    .build_global_string_ptr(name, "meta_attr_name")
                    .map_err(builder_error)?
                    .as_pointer_value();
                let name_id = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_str_new"),
                        &[raw.into(), state.i32_type.const_int(name.len() as u64, false).into()],
                        "meta_attr_str",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                    .into_float_value();
                let none = none_value(state);
                let out_tag = entry_alloca(state, state.i32_type, "meta_attr_tag")?;
                let payload = emit_attribute_call(
                    state,
                    unit,
                    "pyib_object_getattr",
                    &[
                        receiver.payload().into(),
                        receiver.tag().into(),
                        name_id.into(),
                        tag_const(state, TAG_STRING).into(),
                        state.i32_type.const_zero().into(),
                        none.payload().into(),
                        none.tag().into(),
                        out_tag.into(),
                    ],
                )?;
                let tag = state
                    .builder
                    .build_load(state.i32_type, out_tag, "meta_attr_tag_val")
                    .map_err(builder_error)?
                    .into_int_value();
                Ok(RuntimeValue::new(payload, tag))
            },
        )?
    } else {
        emit_object_load_attr(state, unit, name, receiver)?
    };
    let object_end = state.builder.get_insert_block().unwrap();
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let payload = state.builder.build_phi(state.f64_type, "attr_receiver_value").map_err(builder_error)?;
    payload.add_incoming(&[(&class_value.payload(), class_end), (&object_value.payload(), object_end)]);
    let tag = state.builder.build_phi(state.i32_type, "attr_receiver_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&class_value.tag(), class_end), (&object_value.tag(), object_end)]);
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(), tag.as_basic_value().into_int_value()))
}

/// An unsettled receiver can be either a Path or an ordinary instance.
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
    let value_ptr = entry_alloca(state, state.f64_type, "dynattr_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "dynattr_tag")?;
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
    // Descriptor writes must arrive as explicit accessor calls, so escape and
    // effect analysis see the invoked code. A legacy SetAttr cannot bypass a
    // descriptor by writing the ordinary attribute slot.
    if state.is_property_name(&name) {
        return Err(error_at(
            instruction,
            format!("'{name}' is a read-only property; assigning to it is not supported"),
        ));
    }
    let object = pop_value_info(state, unit)?;
    let value = pop_value(state, unit)?;
    if state.runtime_method_names.contains(&name) {
        if let Some(tag) = object.known_tag.or_else(|| object.runtime.tag().get_zero_extended_constant()) {
            if tag == TAG_CLASS { return emit_install_runtime_method(state, object.runtime, &name, value); }
            return emit_store_plain_attr(state, unit, instruction, &name, object, value);
        }
        let function = state.builder.get_insert_block().and_then(|block| block.get_parent()).ok_or("method assignment outside function")?;
        let class = state.context.append_basic_block(function, "attr_store_class_method");
        let instance = state.context.append_basic_block(function, "attr_store_plain_instance");
        let after = state.context.append_basic_block(function, "attr_store_complete");
        let is_class = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            object.runtime.tag(), tag_const(state, TAG_CLASS), "attr_store_is_class").map_err(builder_error)?;
        state.builder.build_conditional_branch(is_class, class, instance).map_err(builder_error)?;
        state.builder.position_at_end(class);
        emit_install_runtime_method(state, object.runtime, &name, value)?;
        state.builder.build_unconditional_branch(after).map_err(builder_error)?;
        state.builder.position_at_end(instance);
        emit_store_plain_attr(state, unit, instruction, &name, object, value)?;
        if !block_has_terminator(state) { state.builder.build_unconditional_branch(after).map_err(builder_error)?; }
        state.builder.position_at_end(after);
        return Ok(());
    }
    emit_store_plain_attr(state, unit, instruction, &name, object, value)
}

fn emit_store_plain_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    object: StackValueInfo<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    if object.known_tag.or_else(|| object.runtime.tag().get_zero_extended_constant()) == Some(TAG_TUPLE) {
        return emit_raise_builtin(state, unit, instruction, EXC_CODE_ATTRIBUTE, "object has no such attribute");
    }
    if state.classes.values().any(|info| info.native_tuple_fields.is_some()) {
        let immutable = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            object.runtime.tag(), tag_const(state, TAG_TUPLE), "immutable_tuple_field").map_err(builder_error)?;
        emit_condition_error_check(state, unit, instruction, immutable, EXC_CODE_ATTRIBUTE, "object has no such attribute")?;
    }
    if !state.uses_objects() {
        return Err(error_at(
            instruction,
            "attribute assignment requires a class instance",
        ));
    }
    let object = emit_store_receiver(state, object)?;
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
    } else {
        // An unknown receiver may be a class forwarded through a decorator.
        // Never use its class id as an instance row when mutation is unsupported.
        let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
            .ok_or("missing function for attribute assignment")?;
        let instance = state.context.append_basic_block(function, "attr_store_instance");
        let unsupported = state.context.append_basic_block(function, "attr_store_unsupported");
        let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            object.runtime.tag(), tag_const(state, TAG_OBJECT), "attr_store_is_instance").map_err(builder_error)?;
        state.builder.build_conditional_branch(is_object, instance, unsupported).map_err(builder_error)?;
        state.builder.position_at_end(unsupported);
        emit_trap(state, "pyib: runtime class mutation and attribute stores on non-instance values are not supported")?;
        state.builder.position_at_end(instance);
    }
    let descr_done = emit_descriptor_try_modify(state, unit, instruction, object.runtime, name, Some(value))?;
    // The slot already exists -- `pyib_slots_new` laid the whole row out at
    // construction -- so this is a store at a known index, with none of the
    // probe-then-append `emit_dict_store_key` does.
    let slots_payload = emit_object_slots(state, unit, object.runtime)?;
    let slots_id = emit_id_index(state, slots_payload, "slots_id")?;
    // A class with no slot for `name`, in a program with dynamically named
    // attributes: the store goes to the instance's `$dict` by name.
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("missing function for attribute assignment")?;
    let has_slot_restricted = state.classes.values().any(|info| info.slot_restricted);
    let dynamic_bb = (state.uses_dynamic_attributes || has_slot_restricted)
        .then(|| state.context.append_basic_block(function, "attr_store_dynamic"));
    let index = emit_attr_slot_or(state, unit, &name, object.runtime, "attr_store", dynamic_bb)?;
    let value_ptr = emit_slot_value_ptr(state, slots_id, index)?;
    let tag_ptr = emit_slot_tag_ptr(state, slots_id, index)?;
    if state.uses_dynamic_attributes {
        // A first assignment goes on the instance's `$order`, which is what
        // `__dict__` lists in (CPython's insertion order).
        let old = state.builder.build_load(state.i32_type, tag_ptr, "attr_store_old_tag")
            .map_err(builder_error)?.into_int_value();
        let first = state.builder.build_int_compare(inkwell::IntPredicate::EQ, old,
            tag_const(state, TAG_UNSET), "attr_store_first").map_err(builder_error)?;
        let note_bb = state.context.append_basic_block(function, "attr_store_note");
        let write_bb = state.context.append_basic_block(function, "attr_store_write");
        state.builder.build_conditional_branch(first, note_bb, write_bb).map_err(builder_error)?;
        state.builder.position_at_end(note_bb);
        state.builder.build_call(state.rt.get("pyib_object_note_slot"),
            &[object.runtime.payload().into(), index.into()], "").map_err(builder_error)?;
        state.builder.build_unconditional_branch(write_bb).map_err(builder_error)?;
        state.builder.position_at_end(write_bb);
    }
    state
        .builder
        .build_store(value_ptr, value.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, value.tag())
        .map_err(builder_error)?;
    if let Some(dynamic_bb) = dynamic_bb {
        let after_bb = state.context.append_basic_block(function, "attr_store_after");
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
        state.builder.position_at_end(dynamic_bb);
        let text = state.builder.build_global_string_ptr(&name, "attr_name_text").map_err(builder_error)?;
        let name_value = state.builder.build_call(state.rt.get("pyib_str_new"), &[
            text.as_pointer_value().into(), state.i32_type.const_int(name.len() as u64, false).into(),
        ], "attr_name").map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or("pyib_str_new returned void")?.into_float_value();
        emit_attribute_call(state, unit, "pyib_object_setattr", &[
            object.runtime.payload().into(), object.runtime.tag().into(), name_value.into(),
            tag_const(state, TAG_STRING).into(), value.payload().into(), value.tag().into(),
        ])?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
        state.builder.position_at_end(after_bb);
    }
    if let Some(done_bb) = descr_done {
        if !block_has_terminator(state) {
            state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        }
        state.builder.position_at_end(done_bb);
    }
    Ok(())
}

/// A property write is lowered as a call so argument escape and GC rooting
/// remain visible in IR. Dispatch includes classes with ordinary fields of the
/// same name and classes whose overriding getter removed an inherited setter.
pub(crate) fn emit_property_modify<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    value: Option<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let target = if state.exc_classes.has_member_classes() {
        emit_exc_backing_or_self(state, receiver)?
    } else {
        receiver
    };
    let bad = state.builder.build_int_compare(
        inkwell::IntPredicate::NE, target.tag(), tag_const(state, TAG_OBJECT), "property_bad_receiver",
    ).map_err(builder_error)?;
    emit_condition_error_check(state, unit, instruction, bad, EXC_CODE_ATTRIBUTE, "property requires an object")?;
    let descr_done = emit_descriptor_try_modify(state, unit, instruction, target, name, value.map(|v| v.runtime))?;
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no function for property assignment"))?;
    let class_id = emit_object_class(state, unit, target)?;
    let after = state.context.append_basic_block(function, "property_store_after");
    let mut classes: Vec<_> = state.classes.iter().map(|(name, info)| (name.clone(), info.index)).collect();
    classes.sort_by_key(|(_, index)| *index);
    let operation = if value.is_some() { "set" } else { "del" };
    let missing = if value.is_some() { "property has no setter" } else { "property has no deleter" };
    for (class, index) in classes {
        let hit = state.context.append_basic_block(function, "property_store_hit");
        let next = state.context.append_basic_block(function, "property_store_next");
        let matches = state.builder.build_int_compare(
            inkwell::IntPredicate::EQ, class_id, state.i32_type.const_int(index, false), "property_store_class",
        ).map_err(builder_error)?;
        state.builder.build_conditional_branch(matches, hit, next).map_err(builder_error)?;
        state.builder.position_at_end(hit);
        if state.resolve_member(&class, name, true).is_some() {
            if let Some(setter) = state.resolve_property_accessor(&class, name, operation) {
                let object = StackValueInfo { runtime: receiver, known_tag: receiver.tag().get_zero_extended_constant(),
                    known_string_id: None, known_argparser_id: None, known_global_name: None };
                let mut args = vec![object];
                args.extend(value);
                emit_direct_call(state, unit, instruction, &setter, &args, None)?;
                emit_propagation_check(state, unit, instruction)?;
            } else if state.uses_exceptions {
                emit_raise_builtin(state, unit, instruction, EXC_CODE_ATTRIBUTE, missing)?;
            } else {
                emit_trap(state, &format!("pyib: {missing}"))?;
            }
        } else if let Some(slot) = state.classes[&class].attr_slots.iter().position(|attribute| attribute == name) {
            let object = StackValueInfo { runtime: target, known_tag: Some(TAG_OBJECT),
                known_string_id: None, known_argparser_id: None, known_global_name: None };
            if let Some(value) = value {
                emit_store_plain_attr(state, unit, instruction, name, object, value.runtime)?;
            } else {
                let slots = emit_object_slots(state, unit, target)?;
                let slots_id = emit_id_index(state, slots, "delete_slots")?;
                let slot = state.i32_type.const_int(slot as u64, false);
                let tag_ptr = emit_slot_tag_ptr(state, slots_id, slot)?;
                let current = state.builder.build_load(state.i32_type, tag_ptr, "delete_tag").map_err(builder_error)?.into_int_value();
                let absent = state.builder.build_int_compare(inkwell::IntPredicate::EQ, current, tag_const(state, TAG_UNSET), "delete_absent").map_err(builder_error)?;
                emit_condition_error_check(state, unit, instruction, absent, EXC_CODE_ATTRIBUTE, "object has no such attribute")?;
                state.builder.build_store(tag_ptr, tag_const(state, TAG_UNSET)).map_err(builder_error)?;
            }
        } else if state.uses_exceptions {
            emit_raise_builtin(state, unit, instruction, EXC_CODE_ATTRIBUTE, "object has no such attribute")?;
        } else {
            emit_trap(state, "pyib: object has no such attribute")?;
        }
        if state.builder.get_insert_block().is_some_and(|block| block.get_terminator().is_none()) {
            state.builder.build_unconditional_branch(after).map_err(builder_error)?;
        }
        state.builder.position_at_end(next);
    }
    emit_trap(state, "pyib: invalid class in property assignment")?;
    state.builder.position_at_end(after);
    if let Some(done_bb) = descr_done {
        if !block_has_terminator(state) {
            state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        }
        state.builder.position_at_end(done_bb);
    }
    Ok(())
}

/// `obj.m(args...)`. The receiver's class is only known at runtime, so this
/// emits a chain of class-id comparisons over exactly those classes that define
/// `m`. A receiver whose class defines no such method falls through to a trap.
/// Whether some class's `name` can bind a call with `argc` positional
/// arguments and these keyword names -- the filter `emit_method_call` applies
/// before it dispatches, asked ahead of time.
pub(crate) fn any_class_binds(state: &CompilerState<'_>, name: &str, argc: usize, kw_names: &[String]) -> bool {
    let Ok(binding) = state.member_binding(name) else { return true };
    let argc = argc + usize::from(binding != MemberBinding::Static);
    let kw_names = (!kw_names.is_empty()).then_some(kw_names);
    state.member_implementations(name, false).iter().any(|(_, qualname)| arm_takes_call(state, qualname, argc, kw_names))
}

/// Whether a dispatch arm for method `qualname` is worth emitting for a call
/// of `argc` arguments (the receiver included) and these keywords.
///
/// One that binds, or a decorated one, which binds its own way. One that
/// cannot bind still gets its arm when every argument is explicit: there
/// `bind_call_arguments` raises CPython's TypeError, naming this method, when
/// a receiver of this class takes the arm. A `*`/`**` call and a generator
/// are left out, as they were before.
pub(crate) fn arm_takes_call(state: &CompilerState<'_>, qualname: &str, argc: usize, kw_names: Option<&[String]>) -> bool {
    if state.function_method_decorators.contains_key(qualname) || call_binds(state, qualname, argc, kw_names) {
        return true;
    }
    let explicit = !kw_names.unwrap_or(&[]).iter().any(|key| key == "*" || key == "**");
    explicit && state.function_params.contains_key(qualname) && !state.generators.contains_key(qualname)
}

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
    if receiver_class.is_none() && outlines_calls(state) && method_dispatch_is_shared(state, name) {
        let receiver = pop_value(state, unit)?;
        let key = format!("method:{name}:{}:{kw_names:?}", args.len());
        let mut operands = Vec::with_capacity(args.len() + 1);
        operands.push(StackValueInfo { runtime: receiver, known_string_id: None, known_tag: None,
            known_argparser_id: None, known_global_name: None });
        operands.extend_from_slice(args);
        let keywords = kw_names.map(<[String]>::to_vec);
        let result = emit_outlined_call(state, unit, instruction, &key, &operands, |state, unit, instruction, operands| {
            push_value_info(state, unit, operands[0])?;
            emit_method_call_inline(state, unit, instruction, name, &operands[1..], keywords.as_deref(), None)?;
            pop_value(state, unit)
        })?;
        return push_value(state, unit, result);
    }
    emit_method_call_inline(state, unit, instruction, name, args, kw_names, receiver_class)
}

/// Whether `obj.name(...)` dispatches over enough to be worth a shared helper:
/// a method installed at run time, or two or more classes defining it. A
/// dispatch whose every arm is a generator stays inline, since the site needs
/// the generator tag at compile time to drive it.
fn method_dispatch_is_shared(state: &CompilerState<'_>, name: &str) -> bool {
    if state.runtime_method_names.contains(name) {
        return true;
    }
    let implementations = state.member_implementations(name, false);
    implementations.len() >= 2
        && !implementations.iter().all(|(_, qualname)| state.generators.contains_key(qualname)
            && !state.function_method_decorators.contains_key(qualname))
}

fn emit_method_call_inline<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
    receiver_class: Option<&str>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    if state.runtime_method_names.contains(name) {
        let result = emit_runtime_method_call(state, unit, instruction, name, receiver, args, kw_names, receiver_class, None)?;
        return push_value(state, unit, result);
    }
    // `C.m()` resolves from the class it names rather than dispatching: there
    // is no instance to read a class column from, and two classes defining `m`
    // is not an ambiguity here -- the call said which one.
    if receiver_class.is_none() { emit_ensure_local_receiver(state, unit, receiver)?; }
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
            .filter(|(_, qualname)| arm_takes_call(state, qualname, argc, kw_names))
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
        MemberBinding::Instance if receiver_class.is_some() => Vec::new(),
        MemberBinding::Instance => vec![StackValueInfo {
            runtime: receiver,
            known_string_id: None,
            known_tag: if all_enum { Some(TAG_ENUM) } else { receiver.tag().get_zero_extended_constant() },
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
                        let id = emit_method_receiver_class(state, unit, receiver)?;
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
        .all(|(_, qualname)| state.generators.contains_key(qualname) && !state.function_method_decorators.contains_key(qualname));
    let known_tag = all_generators.then_some(TAG_GENERATOR);

    // A sole implementation does not establish the receiver's class.
    if candidates.len() == 1 && (receiver_class.is_some() || state.classes.len() == 1
        && !state.classes.values().any(|info| info.native_tuple_fields.is_some())) {
        let result = emit_method_implementation(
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
    } else if binding != MemberBinding::Instance {
        emit_method_receiver_class(state, unit, receiver)?
    } else {
        emit_instance_dispatch_class(state, unit, receiver)?
    };
    let result_ptr = entry_alloca(state, state.f64_type, "dispatch_value")?;
    let result_tag_ptr = entry_alloca(state, state.i32_type, "dispatch_tag")?;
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
        let result = emit_method_implementation(state, unit, instruction, qualname, &call_args, kw_names)?;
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
    // A list or dict subclass whose class does not define the method: the
    // method of its base, as in CPython (`pyib_list_base_for` raises
    // AttributeError for an instance with no such base).
    let base_kinds = if binding == MemberBinding::Instance && kw_names.is_none_or(|names| names.is_empty()) {
        builtin_base_method_kinds(state, name)
    } else {
        None
    };
    // `obj[k] = v` / `del obj[k]` on an instance whose class has no such
    // dunder: the runtime protocol, which takes a dict or list base or raises
    // CPython's TypeError.
    // The reads: `obj[k]`, `k in obj` and `len(obj)` go to the protocol too,
    // which answers from a builtin base or raises CPython's TypeError.
    let read_protocol = match (name, args.len()) {
        ("__getitem__", 1) => Some("getitem"),
        ("__contains__", 1) => Some("contains"),
        ("__len__", 0) => Some("len"),
        _ => None,
    };
    if let Some(kind) = read_protocol {
        let result = match kind {
            "getitem" => emit_protocol_getitem(state, unit, receiver, args[0].runtime)?,
            "contains" => {
                emit_protocol_contains_check(state, unit, receiver, args[0].runtime)?;
                let found = emit_protocol_contains(state, unit, receiver, args[0].runtime)?;
                let value = state.builder.build_unsigned_int_to_float(found, state.f64_type, "miss_contains")
                    .map_err(builder_error)?;
                RuntimeValue::new(value, tag_const(state, TAG_BOOL))
            }
            _ => {
                let length = emit_protocol_call(state, unit, "pyib_value_len", receiver)?;
                RuntimeValue::new(length, tag_const(state, TAG_INT))
            }
        };
        state.builder.build_store(result_ptr, result.payload()).map_err(builder_error)?;
        state.builder.build_store(result_tag_ptr, result.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    } else if matches!(name, "__setitem__" | "__delitem__") && args.len() == 2 - usize::from(name == "__delitem__") {
        let helper = if name == "__setitem__" { "pyib_value_setitem" } else { "pyib_value_delitem" };
        let mut call_args: Vec<inkwell::values::BasicMetadataValueEnum<'ctx>> = vec![
            receiver.payload().into(), receiver.tag().into(),
        ];
        for arg in args {
            call_args.push(arg.runtime.payload().into());
            call_args.push(arg.runtime.tag().into());
        }
        emit_attribute_call(state, unit, helper, &call_args)?;
        let none = none_value(state);
        state.builder.build_store(result_ptr, none.payload()).map_err(builder_error)?;
        state.builder.build_store(result_tag_ptr, none.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    } else if let Some(kinds) = base_kinds {
        let result = emit_builtin_base_method(state, unit, instruction, receiver, name, args.to_vec(), kinds)?;
        state.builder.build_store(result_ptr, result.payload()).map_err(builder_error)?;
        state.builder.build_store(result_tag_ptr, result.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    } else {
        emit_trap(
            state,
            &format!("pyib: this object has no '{name}' taking these arguments"),
        )?;
    }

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
