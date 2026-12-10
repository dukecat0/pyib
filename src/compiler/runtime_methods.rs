//! Ordinary methods installed on native class objects at runtime.
//!
//! Slots contain only native functions/closures. They are published as tagged
//! module roots, so replacement and collection use the existing root lifecycle.
use super::*;

fn mutable_class(info: &ClassInfo) -> bool {
    !info.native_str && !info.native_local && info.enum_kind.is_none()
}

fn owns_member(info: &ClassInfo, name: &str) -> bool {
    info.methods.contains_key(name) || info.properties.contains_key(name)
        || info.class_consts.contains_key(name) || info.class_globals.contains_key(name)
        || info.unsupported.contains(name)
}

pub(crate) fn emit_runtime_method_slots(state: &mut CompilerState<'_>) -> Result<(), String> {
    let mut names: Vec<_> = state.runtime_method_names.iter().cloned().collect();
    names.sort();
    let mut classes: Vec<_> = state.classes.values().filter(|info| mutable_class(info))
        .map(|info| info.index).collect();
    classes.sort_unstable();
    for index in classes {
        for (member, name) in names.iter().enumerate() {
            let symbol = format!("pyib_runtime_method_{index}_{member}");
            let payload = state.module.add_global(state.f64_type, None, &symbol);
            payload.set_linkage(Linkage::Internal);
            payload.set_initializer(&state.f64_type.const_zero());
            let tag = state.module.add_global(state.i32_type, None, &format!("{symbol}_tag"));
            tag.set_linkage(Linkage::Internal);
            tag.set_initializer(&tag_const(state, TAG_UNSET));
            let slots = (payload.as_pointer_value(), tag.as_pointer_value());
            state.runtime_method_slots.insert((index, name.clone()), slots);
            // These keys cannot collide with a Python binding. emit_gc_init
            // registers their addresses alongside ordinary module globals.
            state.module_globals.insert(format!("$pyib$runtime_method${index}${member}"), slots);
        }
    }
    Ok(())
}

fn ordered_classes(state: &CompilerState<'_>) -> Vec<(u64, String)> {
    let mut classes: Vec<_> = state.classes.iter().map(|(name, info)| (info.index, name.clone())).collect();
    classes.sort_by_key(|(index, _)| *index);
    classes
}

/// A class receiver names itself; instances use their own storage layout.
fn lookup_class<'ctx>(state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, receiver: RuntimeValue<'ctx>)
    -> Result<IntValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent()).ok_or("method lookup outside function")?;
    let class = state.context.append_basic_block(function, "lookup_class_value");
    let enumeration = state.context.append_basic_block(function, "lookup_enum_value");
    let instance = state.context.append_basic_block(function, "lookup_instance");
    let after = state.context.append_basic_block(function, "lookup_class_ready");
    state.builder.build_switch(receiver.tag(), instance, &[(tag_const(state, TAG_CLASS), class),
        (tag_const(state, TAG_ENUM), enumeration)]).map_err(builder_error)?;
    state.builder.position_at_end(class);
    let class_id = float_to_i32(state, receiver.payload(), "lookup_class_id")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(enumeration);
    let packed = float_to_i32(state, receiver.payload(), "lookup_enum_packed")?;
    let enum_id = state.builder.build_right_shift(packed, state.i32_type.const_int(16, false), false,
        "lookup_enum_class").map_err(builder_error)?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(instance);
    let instance_id = emit_instance_dispatch_class(state, unit, receiver)?;
    let instance_end = state.builder.get_insert_block().unwrap();
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(after);
    let result = state.builder.build_phi(state.i32_type, "lookup_class").map_err(builder_error)?;
    result.add_incoming(&[(&class_id, class), (&enum_id, enumeration), (&instance_id, instance_end)]);
    Ok(result.as_basic_value().into_int_value())
}

pub(crate) fn emit_install_runtime_method<'ctx>(
    state: &mut CompilerState<'ctx>, receiver: RuntimeValue<'ctx>, name: &str, value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent()).ok_or("method store outside function")?;
    let valid = state.context.append_basic_block(function, "method_store_callable");
    let invalid = state.context.append_basic_block(function, "method_store_unsupported");
    let after = state.context.append_basic_block(function, "method_stored");
    state.builder.build_switch(value.tag(), invalid, &[(tag_const(state, TAG_FUNCTION), valid),
        (tag_const(state, TAG_CLOSURE), valid)]).map_err(builder_error)?;
    state.builder.position_at_end(valid);
    let id = float_to_i32(state, receiver.payload(), "method_store_class")?;
    let mut cases = Vec::new();
    for (index, class) in ordered_classes(state) {
        let info = &state.classes[&class];
        if !mutable_class(info) || info.native_tuple_fields.as_ref().is_some_and(|fields| fields.iter().any(|field| field == name)
            || matches!(name, "count" | "index") || name.starts_with('_')) { continue; }
        // Data descriptors and structural method wrappers have different
        // assignment/binding rules from ordinary function descriptors.
        let descriptor = state.mro(&class).iter().find_map(|base| {
            let info = &state.classes[base];
            owns_member(info, name).then_some(info.properties.contains_key(name)
                || info.statics.contains(name) || info.classmethods.contains(name) || info.unsupported.contains(name))
        }).unwrap_or(false);
        if descriptor { continue; }
        let Some(slots) = state.runtime_method_slots.get(&(index, name.to_owned())).copied() else { continue; };
        let hit = state.context.append_basic_block(function, "method_store_hit");
        cases.push((state.i32_type.const_int(index, false), hit, slots));
    }
    state.builder.build_switch(id, invalid, &cases.iter().map(|(id, block, _)| (*id, *block)).collect::<Vec<_>>())
        .map_err(builder_error)?;
    for (_, block, (payload, tag)) in cases {
        state.builder.position_at_end(block);
        state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
        state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    }
    state.builder.position_at_end(invalid);
    emit_trap(state, "pyib: class assignment supports native functions and closures on ordinary method names; other descriptors and layouts are not supported")?;
    state.builder.position_at_end(after);
    Ok(())
}

fn method_error<'ctx>(state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, instruction: &PyInstruction, code: u64, message: &str)
    -> Result<(), String> {
    if state.uses_exceptions { emit_raise_builtin(state, unit, instruction, code, message) }
    else { emit_trap(state, &format!("pyib: {message}")) }
}

/// Load-time access to an installed method would need a bound/unbound method
/// value. Until that representation exists, refuse it before returning a
/// folded class constant or an instance attribute with the wrong inferred tag.
pub(crate) fn emit_refuse_runtime_method_value<'ctx>(
    state: &mut CompilerState<'ctx>, class_id: IntValue<'ctx>, name: &str,
) -> Result<(), String> {
    if !state.runtime_method_names.contains(name) { return Ok(()); }
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent()).ok_or("method value outside function")?;
    let after = state.context.append_basic_block(function, "method_value_clear");
    let bad = state.context.append_basic_block(function, "method_value_unsupported");
    let classes = ordered_classes(state);
    let cases: Vec<_> = classes.iter().map(|(index, _)| (state.i32_type.const_int(*index, false),
        state.context.append_basic_block(function, "method_value_class"))).collect();
    state.builder.build_switch(class_id, after, &cases).map_err(builder_error)?;
    for ((_, class), (_, block)) in classes.iter().zip(cases) {
        state.builder.position_at_end(block);
        for base in state.mro(class) {
            let info = &state.classes[&base];
            let index = info.index;
            let masks = owns_member(info, name);
            if let Some((_, tag)) = state.runtime_method_slots.get(&(index, name.to_owned())).copied() {
                let next = state.context.append_basic_block(function, "method_value_base");
                let tag = state.builder.build_load(state.i32_type, tag, "method_value_tag").map_err(builder_error)?.into_int_value();
                let present = state.builder.build_int_compare(inkwell::IntPredicate::NE, tag, tag_const(state, TAG_UNSET), "method_value_present")
                    .map_err(builder_error)?;
                state.builder.build_conditional_branch(present, bad, next).map_err(builder_error)?;
                state.builder.position_at_end(next);
            }
            if masks { break; }
        }
        state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    }
    state.builder.position_at_end(bad);
    emit_trap(state, "pyib: bound and unbound values of runtime-installed methods are not supported; call the method directly")?;
    state.builder.position_at_end(after);
    Ok(())
}

/// Runtime lookup follows C3 and stops at the first namespace owning the name.
/// A child override wins; otherwise a later replacement on a base is visible.
pub(crate) fn emit_runtime_method_call<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>, instruction: &PyInstruction,
    name: &str, receiver: RuntimeValue<'ctx>, args: &[StackValueInfo<'ctx>], keywords: Option<&[String]>,
    named_class: Option<&str>, super_owner: Option<&str>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_ensure_local_receiver(state, unit, receiver)?;
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent()).ok_or("method call outside function")?;
    let id = match named_class {
        Some(class) => state.i32_type.const_int(state.classes[class].index, false),
        None => lookup_class(state, unit, receiver)?,
    };
    let result_ptr = entry_alloca(state, state.f64_type, "runtime_method_result")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "runtime_method_result_tag")?;
    let after = state.context.append_basic_block(function, "runtime_method_after");
    let missing = state.context.append_basic_block(function, "runtime_method_missing");
    let classes = ordered_classes(state);
    let cases: Vec<_> = classes.iter().map(|(index, _)| (state.i32_type.const_int(*index, false),
        state.context.append_basic_block(function, "runtime_method_class"))).collect();
    state.builder.build_switch(id, missing, &cases).map_err(builder_error)?;
    // Every arm that finds a callable in a field or through `__getattr__`
    // stores it here and joins one call through a value. That call is a
    // dispatch over every constructor, function and `__call__` in the
    // program; emitted once per class arm it grew a three-line `forward`
    // to half a million lines of IR.
    let field_payload = entry_alloca(state, state.f64_type, "method_field_callee")?;
    let field_tag = entry_alloca(state, state.i32_type, "method_field_callee_tag")?;
    let field_call = state.context.append_basic_block(function, "method_field_call");
    let mut field_used = false;
    // A method installed at run time (`C.m = f`) is called the same way
    // whichever class holds it, so it too is one shared call.
    let installed_payload = entry_alloca(state, state.f64_type, "installed_method_callee")?;
    let installed_tag = entry_alloca(state, state.i32_type, "installed_method_callee_tag")?;
    let installed_call = state.context.append_basic_block(function, "installed_method_call");
    let mut installed_used = false;
    for ((index, class), (_, block)) in classes.iter().zip(cases) {
        state.builder.position_at_end(block);
        // Instance fields shadow ordinary function descriptors. Calls through
        // such fields are a separate feature, not calls to the class method.
        if super_owner.is_none() && state.classes[class].native_tuple_fields.is_none() {
            if let Some(slot) = state.classes[class].attr_slots.iter().position(|attribute| attribute == name) {
                let check = state.context.append_basic_block(function, "method_shadow_check");
                let next = state.context.append_basic_block(function, "method_shadow_clear");
                let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(), tag_const(state, TAG_OBJECT), "method_shadow_instance")
                    .map_err(builder_error)?;
                state.builder.build_conditional_branch(is_object, check, next).map_err(builder_error)?;
                state.builder.position_at_end(check);
                let slots = emit_object_slots(state, unit, receiver)?;
                let slots = emit_id_index(state, slots, "method_shadow_slots")?;
                let tag = emit_slot_tag_ptr(state, slots, state.i32_type.const_int(slot as u64, false))?;
                let tag = state.builder.build_load(state.i32_type, tag, "method_shadow_tag").map_err(builder_error)?.into_int_value();
                let present = state.builder.build_int_compare(inkwell::IntPredicate::NE, tag, tag_const(state, TAG_UNSET), "method_shadow_present")
                    .map_err(builder_error)?;
                // The field holds the callable -- `self.fc1(x)` with an
                // instance (`__call__`), a function or a class in `fc1` --
                // and is called as a value, not as the class's method.
                let load = state.context.append_basic_block(function, "method_field_load");
                state.builder.build_conditional_branch(present, load, next).map_err(builder_error)?;
                state.builder.position_at_end(load);
                let value_ptr = emit_slot_value_ptr(state, slots, state.i32_type.const_int(slot as u64, false))?;
                let payload = state.builder.build_load(state.f64_type, value_ptr, "method_field_value")
                    .map_err(builder_error)?.into_float_value();
                state.builder.build_store(field_payload, payload).map_err(builder_error)?;
                state.builder.build_store(field_tag, tag).map_err(builder_error)?;
                state.builder.build_unconditional_branch(field_call).map_err(builder_error)?;
                field_used = true;
                state.builder.position_at_end(next);
            }
        }
        let mro = state.mro(class);
        let start = match super_owner {
            Some(owner) => match mro.iter().position(|base| base == owner) { Some(position) => position + 1, None => mro.len() },
            None => 0,
        };
        let mut found = false;
        for base in mro.iter().skip(start) {
            let info = state.classes[base].clone();
            if let Some((payload, tag)) = state.runtime_method_slots.get(&(info.index, name.to_owned())).copied() {
                let hit = state.context.append_basic_block(function, "runtime_method_override");
                let next = state.context.append_basic_block(function, "runtime_method_base");
                let tag = state.builder.build_load(state.i32_type, tag, "runtime_method_tag").map_err(builder_error)?.into_int_value();
                let present = state.builder.build_int_compare(inkwell::IntPredicate::NE, tag, tag_const(state, TAG_UNSET), "runtime_method_present")
                    .map_err(builder_error)?;
                state.builder.build_conditional_branch(present, hit, next).map_err(builder_error)?;
                state.builder.position_at_end(hit);
                let payload = state.builder.build_load(state.f64_type, payload, "runtime_method_callable").map_err(builder_error)?.into_float_value();
                state.builder.build_store(installed_payload, payload).map_err(builder_error)?;
                state.builder.build_store(installed_tag, tag).map_err(builder_error)?;
                state.builder.build_unconditional_branch(installed_call).map_err(builder_error)?;
                installed_used = true;
                state.builder.position_at_end(next);
            }
            if let Some(implementation) = info.methods.get(name) {
                let binding = if info.statics.contains(name) { MemberBinding::Static }
                    else if info.classmethods.contains(name) { MemberBinding::Class } else { MemberBinding::Instance };
                emit_method_call_branches(state, unit, instruction, receiver, args, keywords, *index,
                    binding, Some(implementation), None, result_ptr, tag_ptr, after)?;
                found = true;
                break;
            }
            if owns_member(&info, name) { break; }
        }
        if !found { state.builder.build_unconditional_branch(missing).map_err(builder_error)?; }
    }
    state.builder.position_at_end(missing);
    // No slot value and no method: `obj.m(...)` is still `getattr(obj, "m")(...)`,
    // and the attribute may live in `$dict` or come from `__getattr__` --
    // `self.fc(x)` on a torch-style module, whose `__setattr__` put `fc` in a
    // registry dict and whose `__getattr__` reads it back.
    let has_getattr = !state.member_implementations("__getattr__", false).is_empty();
    if super_owner.is_none() && (state.uses_dynamic_attributes || has_getattr) {
        let instance = state.context.append_basic_block(function, "runtime_method_attribute");
        let refused = state.context.append_basic_block(function, "runtime_method_refused");
        let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
            tag_const(state, TAG_OBJECT), "runtime_method_on_instance").map_err(builder_error)?;
        state.builder.build_conditional_branch(is_object, instance, refused).map_err(builder_error)?;
        state.builder.position_at_end(instance);
        let callee = emit_object_load_attr(state, unit, name, receiver)?;
        emit_propagation_check(state, unit, instruction)?;
        if !block_has_terminator(state) {
            state.builder.build_store(field_payload, callee.payload()).map_err(builder_error)?;
            state.builder.build_store(field_tag, callee.tag()).map_err(builder_error)?;
            state.builder.build_unconditional_branch(field_call).map_err(builder_error)?;
            field_used = true;
        }
        state.builder.position_at_end(refused);
    }
    method_error(state, unit, instruction, EXC_CODE_ATTRIBUTE, "object has no such attribute")?;
    state.builder.position_at_end(installed_call);
    if installed_used {
        let payload = state.builder.build_load(state.f64_type, installed_payload, "installed_method_callee_value")
            .map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, installed_tag, "installed_method_callee_value_tag")
            .map_err(builder_error)?.into_int_value();
        emit_method_call_branches(state, unit, instruction, receiver, args, keywords, 0,
            MemberBinding::Instance, None, Some(RuntimeValue::new(payload, tag)), result_ptr, tag_ptr, after)?;
    } else {
        state.builder.build_unreachable().map_err(builder_error)?;
    }
    state.builder.position_at_end(field_call);
    if field_used {
        let payload = state.builder.build_load(state.f64_type, field_payload, "method_field_callee_value")
            .map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, field_tag, "method_field_callee_value_tag")
            .map_err(builder_error)?.into_int_value();
        let callee = StackValueInfo { runtime: RuntimeValue::new(payload, tag), known_tag: None,
            known_string_id: None, known_argparser_id: None, known_global_name: None };
        let result = emit_call_unknown(state, unit, instruction, callee, args, keywords)?;
        if !block_has_terminator(state) {
            state.builder.build_store(result_ptr, result.payload()).map_err(builder_error)?;
            state.builder.build_store(tag_ptr, result.tag()).map_err(builder_error)?;
            state.builder.build_unconditional_branch(after).map_err(builder_error)?;
        }
    } else {
        state.builder.build_unreachable().map_err(builder_error)?;
    }
    state.builder.position_at_end(after);
    let payload = state.builder.build_load(state.f64_type, result_ptr, "runtime_method_value").map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag_ptr, "runtime_method_value_tag").map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

#[allow(clippy::too_many_arguments)]
fn emit_method_call_branches<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>, instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>, args: &[StackValueInfo<'ctx>], keywords: Option<&[String]>, index: u64,
    binding: MemberBinding, original: Option<&String>, installed: Option<RuntimeValue<'ctx>>,
    result_ptr: PointerValue<'ctx>, tag_ptr: PointerValue<'ctx>, after: BasicBlock<'ctx>,
) -> Result<(), String> {
    let function = after.get_parent().unwrap();
    let class = state.context.append_basic_block(function, "method_bind_class");
    let instance = state.context.append_basic_block(function, "method_bind_instance");
    let is_class = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(), tag_const(state, TAG_CLASS), "method_unbound")
        .map_err(builder_error)?;
    state.builder.build_conditional_branch(is_class, class, instance).map_err(builder_error)?;
    for (block, unbound) in [(class, true), (instance, false)] {
        state.builder.position_at_end(block);
        let mut bound = Vec::new();
        if binding == MemberBinding::Class {
            bound.push(StackValueInfo { runtime: RuntimeValue::new(state.f64_type.const_float(index as f64), tag_const(state, TAG_CLASS)),
                known_tag: Some(TAG_CLASS), known_string_id: None, known_argparser_id: None, known_global_name: None });
        } else if binding == MemberBinding::Instance && !unbound {
            bound.push(StackValueInfo { runtime: receiver, known_tag: receiver.tag().get_zero_extended_constant(),
                known_string_id: None, known_argparser_id: None, known_global_name: None });
        }
        bound.extend_from_slice(args);
        let result = if let Some(callable) = installed {
            emit_call_function_value(state, unit, instruction, StackValueInfo { runtime: callable, known_tag: None,
                known_string_id: None, known_argparser_id: None, known_global_name: None }, &bound, keywords)?
        } else {
            let original = original.ok_or("method has no implementation")?;
            if !state.function_method_decorators.contains_key(original) && !call_binds(state, original, bound.len(), keywords) {
                method_error(state, unit, instruction, EXC_CODE_TYPE, "method cannot bind these arguments")?;
                continue;
            }
            emit_method_implementation(state, unit, instruction, original, &bound, keywords)?
        };
        emit_propagation_check(state, unit, instruction)?;
        state.builder.build_store(result_ptr, result.payload()).map_err(builder_error)?;
        state.builder.build_store(tag_ptr, result.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    }
    Ok(())
}
