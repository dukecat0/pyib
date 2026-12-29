use super::*;

/// The first keyword naming no parameter of `qualname`, if there is one.
///
/// `None` when they all match, and also when the function has no recorded
/// parameter list -- there is nothing to check against, and the same call
/// through the emitter would report it.
/// Whether `obj.name(...)` is a dict method on a dict subclass instance: some
/// class here subclasses `dict`, the receiver is an instance, `name` is a dict
/// method, and no class here defines a method of that name.
pub(super) fn dict_base_method(state: &CompilerState<'_>, receiver: ir::tags::Tag, name: &str) -> bool {
    receiver == ir::tags::Tag::Object
        && state.classes.values().any(|info| info.dict_base)
        && ir::builtins::has_method(ir::tags::Tag::Dict, name)
        && !state.is_method_name(name)
}

/// The same for a receiver whose type is not known: the call branches at run
/// time between an instance's base dict and the ordinary dict method.
/// Only the methods no other builtin has (`copy`, `pop` and `update` are a
/// list's or a set's too), so the ordinary path is a dict's for certain.
pub(super) fn untyped_dict_base_method(state: &CompilerState<'_>, receiver: ir::tags::Tag, name: &str) -> bool {
    matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.classes.values().any(|info| info.dict_base)
        && matches!(name, "keys" | "values" | "items" | "get" | "setdefault" | "popitem")
        && !state.is_method_name(name)
}

/// Which bases can answer `obj.name(...)` on an instance whose classes here
/// do not define `name`: `(list, dict)`, from the list and dict subclasses the
/// program has. `None` when neither can.
pub(crate) fn builtin_base_method_kinds(state: &CompilerState<'_>, name: &str) -> Option<(bool, bool)> {
    let list = state.classes.values().any(|info| info.list_base)
        && ir::builtins::has_method(ir::tags::Tag::List, name);
    let dict = state.classes.values().any(|info| info.dict_base)
        && ir::builtins::has_method(ir::tags::Tag::Dict, name);
    (list || dict).then_some((list, dict))
}

/// `builtin_base_method_kinds` for a receiver the lattice settled as an
/// instance, when no class here defines `name`.
pub(super) fn list_base_method(state: &CompilerState<'_>, receiver: ir::tags::Tag, name: &str) -> bool {
    receiver == ir::tags::Tag::Object
        && !state.is_method_name(name)
        && builtin_base_method_kinds(state, name).is_some_and(|(list, _)| list)
}

/// Which builtin `super().name(...)` reaches in a dict or list subclass whose
/// own bases do not define `name`: the base's method, or one of the dunders
/// the runtime protocol answers for the base (`__repr__`, `__getitem__`, ...).
pub(super) fn builtin_base_super(info: &ClassInfo, name: &str) -> Option<ir::tags::Tag> {
    const DUNDERS: &[&str] = &["__repr__", "__str__", "__len__", "__getitem__", "__setitem__", "__contains__"];
    let kind = if info.list_base {
        ir::tags::Tag::List
    } else if info.dict_base {
        ir::tags::Tag::Dict
    } else {
        return None;
    };
    (ir::builtins::has_method(kind, name) || DUNDERS.contains(&name)).then_some(kind)
}

/// A str value for `text`, built at run time from a global constant (for
/// names that may not be in the compile-time string table).
pub(super) fn emit_static_str<'ctx>(state: &mut CompilerState<'ctx>, text: &str) -> Result<FloatValue<'ctx>, String> {
    let global = state.builder.build_global_string_ptr(text, "static_name").map_err(builder_error)?;
    Ok(state.builder.build_call(state.rt.get("pyib_str_new"), &[
        global.as_pointer_value().into(), state.i32_type.const_int(text.len() as u64, false).into(),
    ], "static_name_value").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_str_new returned void")?.into_float_value())
}

/// The keyword names in the shape `bind_call_arguments` wants: `None` where
/// there were none, so a call with no keywords takes exactly the path it took
/// before this existed.
pub(super) fn keywords(kwnames: &[String]) -> Option<&[String]> {
    match kwnames.is_empty() {
        true => None,
        false => Some(kwnames),
    }
}

/// `manager.__enter__()` / `manager.__exit__(type, value, tb)` as `with`
/// lowers them in a program with a context-manager class (`BEFORE_WITH`).
pub(super) fn is_context_call(name: &str, argc: usize, kwargc: usize) -> bool {
    kwargc == 0 && ((name == "__enter__" && argc == 0) || (name == "__exit__" && argc == 3))
}

/// The context-manager protocol on a receiver that may be an instance or a
/// file. An instance calls its class's method -- `__enter__`'s result is what
/// `as` binds, `__exit__`'s truth says whether an exception is swallowed. A
/// file is its own `__enter__`, and its exception-path `__exit__` suppresses
/// nothing; its normal exit (closing a write handle) stays `ContextExit`'s.
pub(super) fn emit_context_protocol<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    name: &str,
    receiver: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let file = |state: &mut CompilerState<'ctx>, _: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        if name == "__enter__" { return Ok(receiver.runtime); }
        // A write handle closes on the way out, as `ContextExit` closes it.
        if receiver.known_tag == Some(TAG_WFILE) {
            state.builder.build_call(state.rt.get("pyib_file_close"), &[receiver.runtime.payload().into()], "")
                .map_err(builder_error)?;
        }
        Ok(RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_BOOL)))
    };
    if !needs_instance_dunder(state, receiver, name) {
        return file(state, scratch);
    }
    emit_instance_dunder(state, scratch, &placeholder_instruction("BEFORE_WITH", 0), receiver, name, args,
        "object does not support the context manager protocol", file)
}

/// A synthetic instruction for the emitter helpers that take one only to build
/// an error message. Nothing reads its operands.
/// `obj.__setattr__(name, value)` -- an attribute store lowered through the
/// protocol (`lower_attribute_store`) or written out -- or the raw by-name
/// store `object.__setattr__` lowers to.
pub(super) fn is_attribute_store_call(name: &str, argc: usize, kwargc: usize) -> bool {
    kwargc == 0 && argc == 2 && (name == "__setattr__" || name == ir::lower::OBJECT_SETATTR)
}

/// `super().__setattr__(name, value)` in a class none of whose bases
/// overrides it: `object.__setattr__`, the raw store.
pub(super) fn raw_super_setattr(state: &CompilerState<'_>, func: &ir::Func, name: &str, argc: usize, kwargc: usize) -> bool {
    if name != "__setattr__" || argc != 2 || kwargc != 0 {
        return false;
    }
    let Some(class) = func.name.rsplit_once('.').map(|(class, _)| class) else { return false };
    let Some(info) = state.classes.get(class) else { return false };
    !info.bases.iter().any(|base| state.resolve_member(base, "__setattr__", false).is_some())
}

/// The ids of the classes whose own body or bases define `member` as a method,
/// property or class attribute -- what `hasattr(obj, "member")` finds on the
/// class rather than on the instance.
pub(super) fn classes_defining(state: &CompilerState<'_>, member: &str) -> Vec<u64> {
    let mut found: Vec<u64> = state.classes.iter().filter(|(class, _)| {
        state.mro(class).iter().any(|name| state.classes.get(name).is_some_and(|info| {
            info.methods.contains_key(member) || info.properties.contains_key(member)
                || info.class_consts.contains_key(member) || info.class_globals.contains_key(member)
        }))
    }).map(|(_, info)| info.index).collect();
    found.sort_unstable();
    found
}

/// The string constant `value` was defined as, if it was one.
pub(super) fn const_str_of(func: &ir::Func, value: ir::ValueId) -> Option<String> {
    func.blocks.iter().flat_map(|block| &block.insts).find_map(|inst| match inst {
        ir::Inst::Const { dst, value: ir::Const::Str(text) } if *dst == value => Some(text.clone()),
        _ => None,
    })
}

/// `type(receiver).__setattr__(receiver, key, value)`.
///
/// A receiver whose class overrides `__setattr__` -- in its own body or by
/// inheritance -- calls the override; anything else gets
/// `object.__setattr__`'s raw write. Which classes override it is fixed at
/// compile time, so the run-time question is one class-id switch, and a
/// program in which none does never reaches here: `lower_attribute_store`
/// keeps its stores plain `SetAttr`s. `hook` is false for the raw store itself
/// (`object.__setattr__`, or `super().__setattr__` reaching it).
#[allow(clippy::too_many_arguments)]
pub(super) fn emit_attribute_store_protocol<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver_tag: ir::tags::Tag,
    receiver: RuntimeValue<'ctx>,
    literal: Option<&str>,
    key: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
    hook: bool,
) -> Result<(), String> {
    let mut hooked: Vec<u64> = match hook {
        true => state.classes.iter()
            .filter(|(class, _)| state.resolve_member(class, "__setattr__", false).is_some())
            .map(|(_, info)| info.index)
            .collect(),
        false => Vec::new(),
    };
    hooked.sort_unstable();
    let may_be_instance = matches!(receiver_tag, ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom);
    if hooked.is_empty() || !may_be_instance {
        return emit_raw_attribute_store(state, unit, receiver_tag, receiver, literal, key, value);
    }
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("attribute store outside a function")?;
    let check_bb = state.context.append_basic_block(function, "setattr_class");
    let hook_bb = state.context.append_basic_block(function, "setattr_override");
    let raw_bb = state.context.append_basic_block(function, "setattr_raw");
    let after_bb = state.context.append_basic_block(function, "setattr_done");
    let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_OBJECT), "setattr_is_instance").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_object, check_bb, raw_bb).map_err(builder_error)?;
    state.builder.position_at_end(check_bb);
    let class_id = emit_object_class(state, unit, receiver)?;
    let cases: Vec<_> = hooked.iter().map(|index| (state.i32_type.const_int(*index, false), hook_bb)).collect();
    state.builder.build_switch(class_id, raw_bb, &cases).map_err(builder_error)?;

    state.builder.position_at_end(hook_bb);
    let instruction = placeholder_instruction("CALL", 0);
    let key_info = StackValueInfo { runtime: key, known_tag: None, known_string_id: None,
        known_argparser_id: None, known_global_name: None };
    let value_info = StackValueInfo { runtime: value, known_tag: None, known_string_id: None,
        known_argparser_id: None, known_global_name: None };
    push_value(state, unit, receiver)?;
    emit_method_call(state, unit, &instruction, "__setattr__", &[key_info, value_info], None, None)?;
    let _result = pop_value(state, unit)?;
    emit_propagation_check(state, unit, &instruction)?;
    if !block_has_terminator(state) {
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }

    state.builder.position_at_end(raw_bb);
    emit_raw_attribute_store(state, unit, ir::tags::Tag::Top, receiver, literal, key, value)?;
    if !block_has_terminator(state) {
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    Ok(())
}

/// `object.__setattr__(receiver, key, value)`: a literal name writes the slot
/// (or the function-attribute table) the way a plain `SetAttr` does; a name
/// known only at run time goes to the runtime's by-name store.
pub(super) fn emit_raw_attribute_store<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver_tag: ir::tags::Tag,
    receiver: RuntimeValue<'ctx>,
    literal: Option<&str>,
    key: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let Some(name) = literal else {
        emit_attribute_call(state, unit, "pyib_object_setattr", &[
            receiver.payload().into(), receiver.tag().into(), key.payload().into(), key.tag().into(),
            value.payload().into(), value.tag().into(),
        ])?;
        return Ok(());
    };
    let function_store = |state: &mut CompilerState<'ctx>| -> Result<(), String> {
        let name_value = emit_static_str(state, name)?;
        state.builder.build_call(state.rt.get("pyib_function_attr_set"), &[
            receiver.payload().into(), receiver.tag().into(), name_value.into(),
            value.payload().into(), value.tag().into(),
        ], "").map_err(builder_error)?;
        Ok(())
    };
    let instance_store = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<(), String> {
        push_value(state, unit, value)?;
        push_value(state, unit, receiver)?;
        let mut instruction = placeholder_instruction("STORE_ATTR", 0);
        instruction.argval = JsonValue::String(name.to_owned());
        emit_store_attr(state, unit, &instruction)
    };
    match receiver_tag {
        ir::tags::Tag::Function | ir::tags::Tag::Closure => function_store(state),
        ir::tags::Tag::Top | ir::tags::Tag::Bottom if !state.function_indices.is_empty() => {
            let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
                .ok_or("attribute store outside a function")?;
            let function_bb = state.context.append_basic_block(function, "raw_store_function");
            let instance_bb = state.context.append_basic_block(function, "raw_store_instance");
            let after_bb = state.context.append_basic_block(function, "raw_store_done");
            let is_function = emit_tag_in(state, receiver.tag(), &[TAG_FUNCTION, TAG_CLOSURE])?;
            state.builder.build_conditional_branch(is_function, function_bb, instance_bb).map_err(builder_error)?;
            state.builder.position_at_end(function_bb);
            function_store(state)?;
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            state.builder.position_at_end(instance_bb);
            instance_store(state, unit)?;
            if !block_has_terminator(state) {
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            }
            state.builder.position_at_end(after_bb);
            Ok(())
        }
        _ => instance_store(state, unit),
    }
}

pub(super) fn has_getattr_override(state: &CompilerState<'_>) -> bool {
    !state.member_implementations("__getattr__", false).is_empty()
}

/// What `getattr`/`hasattr` with a run-time name answer when neither the
/// instance nor its class has the attribute and `__getattr__` did not supply it.
#[derive(Clone, Copy)]
pub(super) enum AttributeMiss<'ctx> {
    /// `getattr(obj, name)`: the AttributeError stands.
    Raise,
    /// `getattr(obj, name, default)`.
    Default(RuntimeValue<'ctx>),
    /// `hasattr(obj, name)`, which answers with a bool throughout.
    False,
}

/// `getattr`/`hasattr` with a run-time name, in a program where some class
/// defines `__getattr__`. The runtime's lookup (`runtime/protocol.c`) knows
/// slots, `$dict` and class members but not compiled methods, so a miss on an
/// instance of such a class calls the override, as CPython does. Only
/// AttributeError from it means "missing"; any other exception propagates.
pub(super) fn emit_lookup_with_getattr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver: RuntimeValue<'ctx>,
    name: RuntimeValue<'ctx>,
    miss: AttributeMiss<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let instruction = placeholder_instruction("CALL", 0);
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("attribute lookup outside a function")?;
    let payload_ptr = entry_alloca(state, state.f64_type, "getattr_override_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "getattr_override_tag")?;
    let store = |state: &CompilerState<'ctx>, value: RuntimeValue<'ctx>| -> Result<(), String> {
        state.builder.build_store(payload_ptr, value.payload()).map_err(builder_error)?;
        state.builder.build_store(tag_ptr, value.tag()).map_err(builder_error)?;
        Ok(())
    };
    let bool_value = |state: &CompilerState<'ctx>, value: bool| RuntimeValue::new(
        state.f64_type.const_float(f64::from(u8::from(value))), tag_const(state, TAG_BOOL));
    let found_bb = state.context.append_basic_block(function, "getattr_found");
    let missed_bb = state.context.append_basic_block(function, "getattr_missed");
    let class_bb = state.context.append_basic_block(function, "getattr_override_class");
    let hook_bb = state.context.append_basic_block(function, "getattr_override");
    let absent_bb = state.context.append_basic_block(function, "getattr_absent");
    let after_bb = state.context.append_basic_block(function, "getattr_done");

    let found = state.builder.build_call(state.rt.get("pyib_object_hasattr"), &[
        receiver.payload().into(), receiver.tag().into(), name.payload().into(), name.tag().into(),
    ], "getattr_present").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_object_hasattr returned void")?.into_float_value();
    let found = state.builder.build_float_compare(inkwell::FloatPredicate::ONE, found,
        state.f64_type.const_zero(), "getattr_is_present").map_err(builder_error)?;
    state.builder.build_conditional_branch(found, found_bb, missed_bb).map_err(builder_error)?;

    // The ordinary lookup, which can no longer miss.
    let runtime_getattr = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let none = none_value(state);
        let out_tag = entry_alloca(state, state.i32_type, "getattr_runtime_tag")?;
        let payload = emit_attribute_call(state, unit, "pyib_object_getattr", &[
            receiver.payload().into(), receiver.tag().into(), name.payload().into(), name.tag().into(),
            state.i32_type.const_zero().into(), none.payload().into(), none.tag().into(), out_tag.into(),
        ])?;
        let tag = state.builder.build_load(state.i32_type, out_tag, "getattr_runtime_tag_value")
            .map_err(builder_error)?.into_int_value();
        Ok(RuntimeValue::new(payload, tag))
    };
    state.builder.position_at_end(found_bb);
    let value = match miss {
        AttributeMiss::False => bool_value(state, true),
        _ => runtime_getattr(state, unit)?,
    };
    store(state, value)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(missed_bb);
    let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_OBJECT), "getattr_on_instance").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_object, class_bb, absent_bb).map_err(builder_error)?;
    state.builder.position_at_end(class_bb);
    let class_id = emit_object_class(state, unit, receiver)?;
    let mut overriding: Vec<u64> = state.classes.iter()
        .filter(|(class, _)| state.resolve_member(class, "__getattr__", false).is_some())
        .map(|(_, info)| info.index)
        .collect();
    overriding.sort_unstable();
    let cases: Vec<_> = overriding.iter().map(|index| (state.i32_type.const_int(*index, false), hook_bb)).collect();
    state.builder.build_switch(class_id, absent_bb, &cases).map_err(builder_error)?;

    state.builder.position_at_end(hook_bb);
    let name_info = StackValueInfo { runtime: name, known_tag: Some(TAG_STRING), known_string_id: None,
        known_argparser_id: None, known_global_name: None };
    push_value(state, unit, receiver)?;
    // An AttributeError from the override is caught below, so the call's own
    // propagation checks must not carry it out of the frame first.
    let catches = !matches!(miss, AttributeMiss::Raise) && state.uses_exceptions;
    let deferred = std::mem::replace(&mut state.defer_propagation, catches);
    let called = emit_method_call(state, unit, &instruction, "__getattr__", &[name_info], None, None);
    state.defer_propagation = deferred;
    called?;
    let supplied = pop_value(state, unit)?;
    let supplied = match miss {
        AttributeMiss::False => bool_value(state, true),
        _ => supplied,
    };
    if matches!(miss, AttributeMiss::Raise) || !state.uses_exceptions {
        emit_propagation_check(state, unit, &instruction)?;
        store(state, supplied)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    } else {
        let exc_ptr = emit_exec_field_ptr(state, ExecField::ExcType)?;
        let pending = state.builder.build_load(state.i32_type, exc_ptr, "getattr_raised")
            .map_err(builder_error)?.into_int_value();
        let pending = state.builder.build_int_compare(inkwell::IntPredicate::NE, pending,
            state.i32_type.const_zero(), "getattr_did_raise").map_err(builder_error)?;
        let supplied_bb = state.context.append_basic_block(function, "getattr_supplied");
        let raised_bb = state.context.append_basic_block(function, "getattr_raised");
        let other_bb = state.context.append_basic_block(function, "getattr_other_error");
        state.builder.build_conditional_branch(pending, raised_bb, supplied_bb).map_err(builder_error)?;
        state.builder.position_at_end(supplied_bb);
        store(state, supplied)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
        // AttributeError is "not there"; anything else goes back in flight.
        state.builder.position_at_end(raised_bb);
        let exception = emit_catch_current(state)?;
        let exception = StackValueInfo { runtime: exception, known_tag: Some(TAG_EXCEPTION), known_string_id: None,
            known_argparser_id: None, known_global_name: None };
        let attribute_error = StackValueInfo {
            runtime: RuntimeValue::new(state.f64_type.const_float(EXC_CODE_ATTRIBUTE as f64), tag_const(state, TAG_EXC_CLASS)),
            known_tag: Some(TAG_EXC_CLASS), known_string_id: None, known_argparser_id: None, known_global_name: None,
        };
        let matched = emit_exc_match_info(state, unit, exception, attribute_error)?;
        state.builder.build_conditional_branch(matched, absent_bb, other_bb).map_err(builder_error)?;
        state.builder.position_at_end(other_bb);
        emit_raise_value(state, unit, exception)?;
        emit_propagation_check(state, unit, &instruction)?;
        store(state, none_value(state))?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }

    state.builder.position_at_end(absent_bb);
    let absent = match miss {
        AttributeMiss::False => bool_value(state, false),
        AttributeMiss::Default(default) => default,
        AttributeMiss::Raise => runtime_getattr(state, unit)?,
    };
    store(state, absent)?;
    if !block_has_terminator(state) {
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    let payload = state.builder.build_load(state.f64_type, payload_ptr, "getattr_override_result")
        .map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag_ptr, "getattr_override_result_tag")
        .map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

pub(crate) fn placeholder_instruction(name: &str, offset: usize) -> PyInstruction {
    PyInstruction {
        opname: name.to_owned(),
        arg: None,
        argval: JsonValue::Null,
        argrepr: String::new(),
        offset,
    }
}

/// Which builtin's method table a receiver's tag settles, if any.
///
/// The tag-settled arms of `emit_load_attr`, in its order. Only the tags the
/// lattice can actually produce are here: a Path, a file and an argparser all
/// arrive as `Top`, so they fall through to the user-method rules exactly as
/// they do in the emitter when the tag is unknown.
/// Whether some builtin type *this program uses* has a member of this name.
///
/// The table knows which types claim a name; only the compile knows which of
/// those types the program can actually produce. Without the second half, a
/// class attribute called `name` would be refused in a program that never
/// touches `pathlib`.
pub(super) fn ambiguous_builtin_member(state: &CompilerState<'_>, name: &str) -> Option<ir::tags::Tag> {
    use ir::tags::Tag;
    [
        (Tag::Path, state.uses_paths),
        (Tag::File, state.uses_paths),
        (Tag::Exception, state.uses_exceptions),
    ]
    .into_iter()
    .find(|(tag, present)| {
        *present && ir::builtins::attribute_of(*tag, name).is_some()
    })
    .map(|(tag, _)| tag)
}

/// Whether an attribute read on an unsettled receiver has to ask the runtime
/// tag whether it is an ndarray: arrays are in use, the name is one of an
/// array's attributes, and no other builtin kind claims it.
/// Whether a read of `start`, `stop` or `step` on an unsettled receiver may
/// be a slice object's: the lattice has no slice tag, so the bound is read
/// from the row under a run-time tag test (`emit_untyped_slice_attribute`).
pub(super) fn untyped_slice_attribute(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && matches!(name, "start" | "stop" | "step")
        && state.uses_slice_objects()
}

/// `s.start`, `s.stop`, `s.step` where `s` may be a slice object: a slice
/// reads its row's element, anything else takes `other`. In a program
/// without classes there is nothing else such a read can be, so the other
/// arm traps with CPython's complaint.
pub(super) fn emit_untyped_slice_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    other: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
) -> Result<RuntimeValue<'ctx>, String> {
    let position = match name {
        "start" => 0,
        "stop" => 1,
        _ => 2,
    };
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("slice attribute outside a function")?;
    let slice_bb = state.context.append_basic_block(function, "untyped_attr_slice");
    let other_bb = state.context.append_basic_block(function, "untyped_attr_not_slice");
    let after_bb = state.context.append_basic_block(function, "untyped_attr_slice_after");
    let is_slice = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_SLICE), "untyped_attr_is_slice").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_slice, slice_bb, other_bb).map_err(builder_error)?;
    state.builder.position_at_end(slice_bb);
    let bound = emit_list_load_index(state, unit, receiver, state.i32_type.const_int(position, false))?;
    let slice_end = state.builder.get_insert_block().ok_or("no block after slice attribute")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(other_bb);
    if !state.uses_objects() {
        emit_trap(state, &format!("pyib: '{name}' read on a value that is not a slice"))?;
        state.builder.position_at_end(after_bb);
        return Ok(bound);
    }
    let other = other(state, unit)?;
    let other_end = state.builder.get_insert_block().ok_or("no block after attribute")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let payload = state.builder.build_phi(state.f64_type, "slice_attr_value").map_err(builder_error)?;
    payload.add_incoming(&[(&bound.payload(), slice_end), (&other.payload(), other_end)]);
    let tag = state.builder.build_phi(state.i32_type, "slice_attr_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&bound.tag(), slice_end), (&other.tag(), other_end)]);
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(), tag.as_basic_value().into_int_value()))
}

pub(super) fn untyped_array_attribute(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.uses_arrays()
        && ir::builtins::attribute_of(ir::tags::Tag::Array, name).is_some()
        && ambiguous_builtin_member(state, name).is_none()
}

/// Whether a method call on an unsettled receiver names both an ndarray
/// method and a user class's method -- the shape of a wrapper class, whose
/// `sum` calls `self.data.sum`. `untyped_array_method` leaves these to the
/// instance dispatch, which on its own would send the ndarray there too.
pub(super) fn untyped_array_collision(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.uses_arrays()
        && state.uses_objects()
        && state.is_method_name(name)
        && ir::builtins::has_method(ir::tags::Tag::Array, name)
}

/// Whether `emit_dynamic_load_attr` has an arm for this receiver type.
///
/// It branches Path against instance and traps on anything else, so an
/// Exception whose tag the lattice lost cannot go through it: the emitter reads
/// `args` and `__cause__` off the exception tables from a *known* tag, and the
/// dynamic helper would send it to the attribute storage and trap. Better tags are
/// the fix there, not a wider dispatch.
pub(super) fn dynamic_attr_covers(claimed: ir::tags::Tag) -> bool {
    matches!(claimed, ir::tags::Tag::Path | ir::tags::Tag::Exception)
}

pub(super) fn builtin_method_kind(tag: ir::tags::Tag, name: &str) -> Option<BuiltinMethod> {
    use ir::tags::Tag;
    // Which *type* has the method is the table's answer; which emitter handles
    // it is this function's. Splitting it that way is what keeps the table free
    // of codegen and keeps this from carrying a second copy of every method
    // name -- the copy that drifted and cost `mkdir` an emission failure.
    if !ir::builtins::has_method(tag, name) {
        return None;
    }
    match tag {
        Tag::Str => Some(BuiltinMethod::Str),
        Tag::List | Tag::Tuple => Some(BuiltinMethod::List),
        Tag::Dict => Some(BuiltinMethod::Dict),
        Tag::Set => Some(BuiltinMethod::Set),
        Tag::Path => Some(BuiltinMethod::Path),
        Tag::Bytes | Tag::Bytearray | Tag::Memoryview => Some(BuiltinMethod::Bytes),
        Tag::File => Some(BuiltinMethod::File),
        Tag::WFile => Some(BuiltinMethod::WFile),
        Tag::CsvWriter => Some(BuiltinMethod::CsvWriter),
        Tag::Pattern => Some(BuiltinMethod::Pattern),
        Tag::Match => Some(BuiltinMethod::Match),
        Tag::Argparser => Some(BuiltinMethod::Argparser),
        Tag::Array => Some(BuiltinMethod::Array),
        Tag::NumpyDtype => Some(BuiltinMethod::NumpyDtype),
        Tag::Widget => Some(BuiltinMethod::Widget),
        Tag::Var => Some(BuiltinMethod::Var),
        Tag::Image => Some(BuiltinMethod::Image),
        Tag::Generator => Some(BuiltinMethod::Generator),
        _ => None,
    }
}

#[derive(Clone, Copy)]
pub(super) enum BuiltinMethod {
    Str,
    List,
    Dict,
    Set,
    /// `count`/`index`, which both `str` and `list` define: the emitter defers
    /// the choice to a runtime tag test rather than assuming list.
    Shared,
    /// `Path.exists`, `Path.open`, `Path.mkdir`.
    Path,
    /// `b.decode()`.
    Bytes,
    /// `file.read`, `file.close`.
    File,
    /// `file.write`, `file.writelines`, `file.close` on a file open for writing.
    WFile,
    /// `writer.writerow`, `.writerows`, `.writeheader`.
    CsvWriter,
    /// `p.search`, `.match`, `.fullmatch`, `.findall`, `.sub`, `.subn`, `.split`.
    Pattern,
    /// `m.group`, `.groups`, `.start`, `.end`, `.span`.
    Match,
    /// `parser.add_argument`, `parser.parse_args`.
    Argparser,
    /// `a.sum`, `a.mean`, `a.min`, `a.max`, `a.copy`, `a.reshape`.
    Array,
    NumpyDtype,
    /// A Tk widget: `w.pack()`, `w.grid()`, `root.mainloop()`. `DESIGN.md#tkinter`.
    Widget,
    /// A Tk variable: `v.get()`/`v.set(x)`/`v.trace_add(...)`.
    Var,
    /// `g.send(x)`, `g.close()`, `g.throw(E)` on a suspended generator.
    Generator,
    Image,
    /// `"{}".format(x)`. Not a string method in pyib's sense -- it substitutes
    /// into a template that must be a compile-time constant -- so the emitter
    /// gives it its own call target and so does this.
    Format,
}

/// Where `receiver.name(...)` goes when the lattice did *not* settle the
/// receiver -- `emit_load_attr`'s tail, in its order.
///
/// The receiver's tag is unknown here but known at *runtime*, which is the whole
/// reason the emitter has these arms: `def hits(x, n): return x.count(n)` serves
/// a string and a list alike. Reproducing the order matters, because a name a
/// class also defines must not be routed to a builtin.
///
/// `None` means no rule applies and the call is a user method (or a refusal,
/// which `can_emit` decides).
/// A method call whose receiver could be an instance or a builtin container,
/// decided where the answer actually is: at runtime, on the tag.
///
/// Two names meeting is ordinary Python -- a class with an `add` and a `set`
/// with one -- and until this existed the compiler picked the class whenever a
/// class defined the name, whatever the receiver turned out to be. That is a
/// wrong answer rather than a refusal: `self.items.add(x)` inside a class that
/// defines `add` called *itself*, and only ran out of stack because the
/// recursion was infinite. `tests/method_name_collision.py` is that program.
///
/// The shape is the one `emit_object_or_builtin_method`'s two callees already
/// have: each pops the receiver and pushes one result, so each arm pushes its
/// own copy and the merge reads a slot both wrote. `TAG_OBJECT` is the only
/// thing tested, because an instance is the only receiver a *class* method can
/// have; everything else is the builtin's.
#[allow(clippy::too_many_arguments)]
pub(super) fn emit_object_or_builtin_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    kind: BuiltinMethod,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kwnames: Option<&[String]>,
) -> Result<(), String> {
    // The receiver the caller pushed for the single-arm path: this one pushes
    // its own in each branch, so the stack it left has to come back off.
    let _ = pop_value(state, scratch)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function for a method dispatch".to_owned())?;
    let payload_slot = entry_alloca(state, state.f64_type, "method_result")?;
    let tag_slot = entry_alloca(state, state.i32_type, "method_result_tag")?;
    let is_object = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            receiver.tag(),
            tag_const(state, TAG_OBJECT),
            "receiver_is_object",
        )
        .map_err(builder_error)?;
    let is_class = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        receiver.tag(), tag_const(state, TAG_CLASS), "receiver_is_class").map_err(builder_error)?;
    let is_tuple = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        receiver.tag(), tag_const(state, TAG_TUPLE), "receiver_is_tuple").map_err(builder_error)?;
    let is_object = state.builder.build_or(is_object, is_class, "receiver_object_or_class").map_err(builder_error)?;
    let is_object = state.builder.build_or(is_object, is_tuple, "receiver_native_class").map_err(builder_error)?;
    let object_bb = state.context.append_basic_block(function, "method_object");
    let builtin_bb = state.context.append_basic_block(function, "method_builtin");
    let merge_bb = state.context.append_basic_block(function, "method_dispatched");
    state
        .builder
        .build_conditional_branch(is_object, object_bb, builtin_bb)
        .map_err(builder_error)?;

    let arm = |state: &mut CompilerState<'ctx>,
                   scratch: &mut UnitState<'ctx>,
                   block: inkwell::basic_block::BasicBlock<'ctx>,
                   emit: &mut dyn FnMut(
        &mut CompilerState<'ctx>,
        &mut UnitState<'ctx>,
    ) -> Result<(), String>|
     -> Result<(), String> {
        state.builder.position_at_end(block);
        push_value(state, scratch, receiver)?;
        emit(state, scratch)?;
        if block_has_terminator(state) { return Ok(()); }
        let result = pop_value(state, scratch)?;
        state
            .builder
            .build_store(payload_slot, result.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_slot, result.tag())
            .map_err(builder_error)?;
        // Whichever block the arm ended in -- both callees may have split it.
        state
            .builder
            .build_unconditional_branch(merge_bb)
            .map_err(builder_error)?;
        Ok(())
    };

    let owned: Vec<StackValueInfo<'ctx>> = args.to_vec();
    let kw = kwnames.map(|names| names.to_vec());
    // Whether any class's `name` can take this call. When none can -- a
    // `Loader.get(self, name)` beside a `config.get(key, default)` on a decoded
    // document -- the builtin arm is the call's only meaning, and an instance
    // reaching the object arm is CPython's TypeError at run time rather than
    // a compile error for a branch the program may never take.
    let object_binds = match state.member_binding(name) {
        Ok(binding) => {
            let argc = owned.len() + usize::from(binding != MemberBinding::Static);
            state.member_implementations(name, false).iter().any(|(_, qualname)| {
                crate::compiler::emit::objects::arm_takes_call(state, qualname, argc, kw.as_deref())
            })
        }
        Err(_) => true,
    };
    arm(state, scratch, object_bb, &mut |state, scratch| {
        if object_binds {
            return emit_method_call(state, scratch, instruction, name, &owned, kw.as_deref(), None);
        }
        let message = "method does not take these arguments";
        let _ = pop_value(state, scratch)?;
        if state.uses_exceptions {
            emit_raise_builtin(state, scratch, instruction, EXC_CODE_TYPE, message)?;
        } else {
            emit_trap(state, message)?;
        }
        Ok(())
    })?;
    arm(state, scratch, builtin_bb, &mut |state, scratch| {
        if matches!(kind, BuiltinMethod::Str)
            && kw.as_ref().is_some_and(|names| !names.is_empty())
            && !string_keywords_supported(name, owned.len(), kw.as_deref().unwrap_or(&[]))
        {
            let message = "string method does not accept these keyword arguments";
            let _ = pop_value(state, scratch)?;
            if state.uses_exceptions {
                emit_raise_builtin(state, scratch, instruction, EXC_CODE_TYPE, message)?;
            } else {
                emit_trap(state, message)?;
            }
            return Ok(());
        }
        emit_builtin_method(state, scratch, instruction, name, kind, owned.clone(), kw.as_deref().unwrap_or(&[]))
    })?;

    state.builder.position_at_end(merge_bb);
    let payload = state
        .builder
        .build_load(state.f64_type, payload_slot, "method_result_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "method_result_tag_value")
        .map_err(builder_error)?
        .into_int_value();
    push_value(state, scratch, RuntimeValue::new(payload, tag))
}

/// One builtin method emitter, chosen by the kind rather than by the tag.
///
/// The arms are the same ones the `CallMethod` match has; they are here so the
/// dispatch above can reach one without repeating that match.
pub(super) fn emit_builtin_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    kind: BuiltinMethod,
    args: Vec<StackValueInfo<'ctx>>,
    kwnames: &[String],
) -> Result<(), String> {
    match kind {
        BuiltinMethod::Shared => emit_shared_method(state, scratch, instruction, name, args),
        BuiltinMethod::List => emit_list_method(state, scratch, instruction, name, args),
        BuiltinMethod::Str => emit_string_method(state, scratch, instruction, name, args, kwnames),
        BuiltinMethod::Dict => emit_dict_method(state, scratch, instruction, name, args),
        BuiltinMethod::Set => emit_set_method(state, scratch, instruction, name, args),
        BuiltinMethod::NumpyDtype => emit_numpy_dtype_method(state, scratch, instruction, name, args),
        BuiltinMethod::Array => emit_array_method(state, scratch, instruction, name, args, &[]),
        BuiltinMethod::Bytes => {
            let receiver = pop_value(state, scratch)?;
            emit_receiver_tags_guard(state, scratch, instruction, receiver, &[TAG_BYTES, TAG_BYTEARRAY, TAG_MEMORYVIEW])?;
            let value = emit_bytes_method(state, scratch, instruction, name, receiver, &args, kwnames)?;
            push_value(state, scratch, value)
        }
        // `sole_builtin_kind` only ever names the six above; a kind that needs
        // more than the receiver and its arguments -- a path, a parser, a
        // widget -- cannot be one arm of a two-way branch, and is refused in
        // `can_emit` before reaching here.
        _ => Err(format!("'{name}' has no runtime-dispatchable builtin emitter")),
    }
}

/// The builtin emitter this *name* picks out on its own, when exactly one does.
///
/// The question `dynamic_method_kind` asks after it has decided no class claims
/// the name; asked separately here because the interesting case is the one where
/// a class *does* claim it and the receiver's type is unknown. Then neither
/// answer can be chosen at compile time and the emitter dispatches on the
/// runtime tag -- which it can only do if it knows which builtin emitter the
/// other arm would be.
///
pub(super) fn string_keywords_supported(name: &str, argc: usize, names: &[String]) -> bool {
    (name == "encode" && argc <= 2
        && names.iter().all(|n| matches!(n.as_str(), "encoding" | "errors")))
        || (name == "expandtabs" && argc == 1 && names == ["tabsize"])
        || (matches!(name, "split" | "rsplit") && argc <= 2
            && names.iter().all(|n| matches!(n.as_str(), "sep" | "maxsplit")))
}

/// `None` unless *this* call can be sent to a builtin emitter without knowing
/// the receiver's type, which is a narrower question than "does a builtin have
/// this name".
///
/// Two things have to hold, and the second is the reason this is a short list
/// rather than a scan of the registry. **One** builtin in this program can
/// claim the name: a Tk menu has an `add` and so does a set, but a program that
/// never imports tkinter cannot produce a widget, so `add` is not ambiguous in
/// it. And the call's **arity** has to be one that builtin takes — because both
/// arms of the dispatch are emitted, so a builtin emitter that refuses these
/// arguments would fail the compile for a branch the program may never reach.
/// `class_attr_slots.py` is that program: its class has a `get()` and a dict's
/// `get` wants an argument, so the dict arm cannot be built at all.
///
/// The registry records names and result types, not arities, so the arities
/// below are stated here and are the ones checked against their emitters. Every
/// name not in this list keeps the behaviour it has always had — the class
/// method — which is right whenever the receiver is an instance and is what the
/// rest of the corpus depends on.
pub(super) fn dispatchable_builtin(
    state: &CompilerState<'_>,
    name: &str,
    argc: usize,
) -> Option<BuiltinMethod> {
    // A set's mutators, all of which take exactly the one element. `add` is the
    // one that matters: `self.items.add(x)` inside a class that also defines
    // `add` is ordinary Python, and it used to call itself.
    if matches!(name, "add" | "discard") && argc == 1 && !tk_types_reachable(state) {
        return Some(BuiltinMethod::Set);
    }
    // A class can define these names too. For an unsettled receiver, retain
    // both the class and string arms instead of calling the class on a string.
    if (matches!(name, "removeprefix" | "removesuffix") && argc == 1)
        || (matches!(name, "casefold" | "isidentifier") && argc == 0)
        || (name == "expandtabs" && argc <= 1)
        || (name == "translate" && argc == 1)
        || (matches!(name, "split" | "rsplit") && argc <= 2)
        || (name == "replace" && (2..=3).contains(&argc))
        || (matches!(name, "find" | "rfind" | "rindex") && (1..=3).contains(&argc))
        // A tokenizer class has an `encode` and a `decode` of its own, and
        // calls `piece.encode("utf-8")` on a str it got from a list -- which
        // used to call the class's `encode` on the str, recursing until the
        // stack ran out.
        || (name == "encode" && argc <= 2)
    {
        return Some(BuiltinMethod::Str);
    }
    if name == "decode" && argc <= 2 {
        return Some(BuiltinMethod::Bytes);
    }
    // A dict's readers. The receiver is unsettled whenever it came out of
    // `json.loads`, and a class with a `get` of its own -- a weight loader,
    // a cache -- is common enough that `config.get("key", default)` used to
    // be bound to it and refused. Tk's `get` is the other claimant (an
    // `Entry` or `Text`), so not when Tk types can exist.
    if ((name == "get" && (1..=2).contains(&argc))
        || (matches!(name, "keys" | "values" | "items") && argc == 0))
        && !tk_types_reachable(state)
    {
        return Some(BuiltinMethod::Dict);
    }
    None
}

pub(super) fn dynamic_method_kind(state: &CompilerState<'_>, name: &str) -> Option<BuiltinMethod> {
    if state.uses_objects() && state.is_method_name(name) {
        return None;
    }
    builtin_method_kind_by_name(state, name)
}

/// The builtin method kind a name picks out when the receiver's type is
/// unknown and no class claims the name as a method, but some class stores an
/// *attribute* of that name (`self.lower = True` beside `text.lower()`): the
/// attribute puts the name among the runtime method names, which made every
/// such call go to instance dispatch and fail on a str. `None` unless the
/// kind is one `emit_builtin_method` can emit.
pub(super) fn attribute_shadowed_builtin_kind(state: &CompilerState<'_>, name: &str) -> Option<BuiltinMethod> {
    if !state.runtime_method_names.contains(name)
        || state.classes.keys().any(|class| state.resolve_member(class, name, false).is_some())
    {
        return None;
    }
    builtin_method_kind_by_name(state, name).filter(|kind| matches!(kind,
        BuiltinMethod::Shared | BuiltinMethod::List | BuiltinMethod::Str | BuiltinMethod::Dict
            | BuiltinMethod::Set | BuiltinMethod::Bytes))
}

pub(super) fn builtin_method_kind_by_name(state: &CompilerState<'_>, name: &str) -> Option<BuiltinMethod> {
    if name == "format" {
        return Some(BuiltinMethod::Format);
    }
    if is_shared_string_method(name) {
        return Some(BuiltinMethod::Shared);
    }
    // A match or a pattern, before the string and list arms: `re.search` answers
    // a match *or* `None`, so its receiver is never settled and every
    // `m.group()` arrives here. `group`, `groups`, `span` and `fullmatch` are
    // names nothing else in this list claims, and `match`/`sub`/`subn` are
    // claimed by nothing but a pattern -- `split` and `findall` are left to the
    // string and list arms, which is why a pattern's are only reached through a
    // settled `Tag::Pattern` receiver.
    if re_types_reachable(state) {
        for (tag, kind) in [
            (ir::tags::Tag::Match, BuiltinMethod::Match),
            (ir::tags::Tag::Pattern, BuiltinMethod::Pattern),
        ] {
            if ir::builtins::has_method(tag, name)
                && !is_shared_string_method(name)
                && !is_list_method(name)
                && !is_string_method(name)
            {
                return Some(kind);
            }
        }
    }
    if is_list_method(name) {
        return Some(BuiltinMethod::List);
    }
    if is_string_method(name) {
        return Some(BuiltinMethod::Str);
    }
    // The tkinter types, and only in a program that imports tkinter. Without
    // the guard a *set* attribute's `s.add(x)` was emitted as a Tk menu's
    // `add`: `add` is not a list or string method, so the widget arm was the
    // first to claim it, and the answer came back wrong in a program with no
    // GUI in it at all.
    if tk_types_reachable(state) {
        for (tag, kind) in [
            (ir::tags::Tag::Widget, BuiltinMethod::Widget),
            (ir::tags::Tag::Var, BuiltinMethod::Var),
            (ir::tags::Tag::Image, BuiltinMethod::Image),
        ] {
            if ir::builtins::has_method(tag, name) {
                return Some(kind);
            }
        }
    }
    // Then the two container types the order above never reached. Last,
    // deliberately: a name `list` claims as well -- `pop`, `remove`, `clear`,
    // `update` -- keeps resolving the way it always has, so nothing that
    // compiles today changes its mind. What this adds is the names *only* a
    // set or a dict has.
    for (tag, kind) in [
        (ir::tags::Tag::Set, BuiltinMethod::Set),
        (ir::tags::Tag::Dict, BuiltinMethod::Dict),
        // A path or bytes reached through an untyped parameter --
        // `def load(path): path.open()`. Their emitters read the payload as
        // a string or list id, so the call site checks the tag first
        // (`emit_receiver_tag_guard`).
        (ir::tags::Tag::Path, BuiltinMethod::Path),
        (ir::tags::Tag::Bytes, BuiltinMethod::Bytes),
        (ir::tags::Tag::Bytearray, BuiltinMethod::Bytes),
        (ir::tags::Tag::Memoryview, BuiltinMethod::Bytes),
    ] {
        if ir::builtins::has_method(tag, name) {
            return Some(kind);
        }
    }
    if !state.generators.is_empty()
        && !state.is_method_name(name)
        && ir::builtins::has_method(ir::tags::Tag::Generator, name)
    {
        return Some(BuiltinMethod::Generator);
    }
    None
}

/// Before a builtin emitter that reads its receiver's payload as one table's
/// id, check that an unsettled receiver really carries `tag`: AttributeError
/// otherwise, as CPython raises for a method the object does not have.
pub(super) fn emit_receiver_tag_guard<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>,
    tag: u64,
) -> Result<(), String> {
    if receiver.tag().get_zero_extended_constant() == Some(tag) {
        return Ok(());
    }
    let other = state
        .builder
        .build_int_compare(inkwell::IntPredicate::NE, receiver.tag(), tag_const(state, tag), "receiver_other_tag")
        .map_err(builder_error)?;
    let status = state
        .builder
        .build_int_z_extend(other, state.i32_type, "receiver_tag_status")
        .map_err(builder_error)?;
    emit_runtime_status_check(state, scratch, instruction, status, 1, EXC_CODE_ATTRIBUTE, "object has no such attribute")
}

/// Like `emit_receiver_tag_guard`, accepting any tag in `tags`.
pub(super) fn emit_receiver_tags_guard<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>,
    tags: &[u64],
) -> Result<(), String> {
    if receiver.tag().get_zero_extended_constant().is_some_and(|tag| tags.contains(&tag)) {
        return Ok(());
    }
    let status = emit_tag_not_in_status(state, receiver.tag(), tags)?;
    emit_runtime_status_check(state, scratch, instruction, status, 1, EXC_CODE_ATTRIBUTE, "object has no such attribute")
}

/// Whether a Tk widget, variable or image can exist in this program at all.
///
/// Asked of the *imports*, not of `known_modules`, which holds every builtin
/// module name whatever the program did with them.
/// Whether this program imports `re`, which is what lets a method name below
/// resolve to a pattern or a match.
///
/// The same guard `tk_types_reachable` is, and for the same reason: `match`,
/// `group` and `split` are ordinary words, and claiming them in a program with
/// no regular expressions in it would take a name away from something else.
pub(crate) fn re_types_reachable(state: &CompilerState<'_>) -> bool {
    state
        .import_names
        .values()
        .any(|module| module == "re")
}

pub(super) fn tk_types_reachable(state: &CompilerState<'_>) -> bool {
    state
        .import_names
        .values()
        .any(|module| module == "tkinter" || module.starts_with("tkinter."))
}

/// Which emitter a method call reaches: the tag-settled arms first, then the
/// runtime-dispatch ones. One function so `can_emit` and emission cannot
/// disagree about a call they both have to classify.
pub(super) fn method_kind(
    state: &CompilerState<'_>,
    tag: ir::tags::Tag,
    name: &str,
) -> Option<BuiltinMethod> {
    // `format` is reached whatever the receiver's tag says, because the emitter
    // reaches it after every tag-settled arm has declined -- a string receiver
    // included, since `format` is not in `is_string_method`.
    if name == "format" && !(state.uses_objects() && state.is_method_name(name)) {
        return Some(BuiltinMethod::Format);
    }
    builtin_method_kind(tag, name).or_else(|| match known_tag_of(tag) {
        // A settled tag that reached no arm above is not a builtin receiver at
        // all -- an object, a number -- so the runtime rules must not apply.
        Some(_) => None,
        None => dynamic_method_kind(state, name),
    })
}

/// Whether a method call on an untyped receiver goes through
/// `emit_untyped_array_method`: the program has arrays, the name is an array
/// method, and no user class claims it (that keeps its own class-or-builtin
/// dispatch). The other arm -- what the name resolves to without an array --
/// must be a kind `emit_builtin_method` can emit, or nothing.
pub(super) fn untyped_array_method(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.uses_arrays()
        && ir::builtins::has_method(ir::tags::Tag::Array, name)
        && !(state.uses_objects() && state.is_method_name(name))
        && match method_kind(state, tag, name) {
            None => true,
            Some(kind) => matches!(kind, BuiltinMethod::Shared | BuiltinMethod::List
                | BuiltinMethod::Str | BuiltinMethod::Dict | BuiltinMethod::Set | BuiltinMethod::Bytes),
        }
}

/// An array method on a receiver the compiler could not type. Resolving by
/// name alone sent `x.copy()` on an array to the *set* emitter, which read the
/// set tables with an array id. Test the tag instead: an array takes the
/// array emitter; anything else takes what the name resolved to before, or
/// stops with a message when nothing claims it. Pushes the result.
pub(super) fn emit_untyped_array_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: Vec<StackValueInfo<'ctx>>,
    kwnames: &[String],
    other: Option<BuiltinMethod>,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("method call outside a function")?;
    let payload_slot = entry_alloca(state, state.f64_type, "untyped_method_result")?;
    let tag_slot = entry_alloca(state, state.i32_type, "untyped_method_result_tag")?;
    let array_bb = state.context.append_basic_block(function, "untyped_method_array");
    let other_bb = state.context.append_basic_block(function, "untyped_method_other");
    let merge_bb = state.context.append_basic_block(function, "untyped_method_merge");
    let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_ARRAY), "untyped_method_is_array").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_array, array_bb, other_bb).map_err(builder_error)?;
    for (block, array) in [(array_bb, true), (other_bb, false)] {
        state.builder.position_at_end(block);
        if !array && other.is_none() {
            emit_trap(state, &format!("pyib: '{name}' called on a value that is not an array"))?;
            continue;
        }
        // The name chose `other` without seeing the value. Confirm the tag
        // before using that emitter: a list reaching the set's `copy` read the
        // set tables with a list id. Shared names already branch inside.
        // `copy()`/`clear()` are a list's, a set's and a dict's alike, and the
        // name alone picked one: test the tag and take whichever it is.
        if !array && args.is_empty() && matches!(name, "copy" | "clear")
            && matches!(other, Some(BuiltinMethod::Set | BuiltinMethod::List | BuiltinMethod::Dict))
        {
            let bad_bb = state.context.append_basic_block(function, "untyped_container_bad");
            let mut cases = Vec::new();
            let kinds = [(BuiltinMethod::List, TAG_LIST, ir::tags::Tag::List),
                (BuiltinMethod::Set, TAG_SET, ir::tags::Tag::Set), (BuiltinMethod::Dict, TAG_DICT, ir::tags::Tag::Dict)];
            for (kind, tag, lattice) in kinds {
                if ir::builtins::has_method(lattice, name) {
                    cases.push((kind, tag, state.context.append_basic_block(function, "untyped_container_kind")));
                }
            }
            let switch_cases: Vec<_> = cases.iter().map(|(_, tag, block)| (tag_const(state, *tag), *block)).collect();
            state.builder.build_switch(receiver.tag(), bad_bb, &switch_cases).map_err(builder_error)?;
            state.builder.position_at_end(bad_bb);
            emit_trap(state, &format!(
                "pyib: '{name}' on a value whose type pyib could not determine is not supported"))?;
            for (kind, tag, block) in cases {
                state.builder.position_at_end(block);
                push_value(state, scratch, RuntimeValue::new(receiver.payload(), tag_const(state, tag)))?;
                emit_builtin_method(state, scratch, instruction, name, kind, Vec::new(), kwnames)?;
                if block_has_terminator(state) { continue; }
                let result = pop_value(state, scratch)?;
                state.builder.build_store(payload_slot, result.payload()).map_err(builder_error)?;
                state.builder.build_store(tag_slot, result.tag()).map_err(builder_error)?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
            }
            continue;
        }
        if !array {
            let expected: &[u64] = match other {
                Some(BuiltinMethod::Set) => &[TAG_SET],
                Some(BuiltinMethod::Dict) => &[TAG_DICT],
                Some(BuiltinMethod::List) => &[TAG_LIST, TAG_TUPLE],
                Some(BuiltinMethod::Str) => &[TAG_STRING],
                _ => &[],
            };
            if !expected.is_empty() {
                let mut matches = state.context.bool_type().const_zero();
                for tag in expected {
                    let same = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
                        tag_const(state, *tag), "untyped_method_other_tag").map_err(builder_error)?;
                    matches = state.builder.build_or(matches, same, "untyped_method_other_ok")
                        .map_err(builder_error)?;
                }
                let ok_bb = state.context.append_basic_block(function, "untyped_method_other_ok");
                let bad_bb = state.context.append_basic_block(function, "untyped_method_other_bad");
                state.builder.build_conditional_branch(matches, ok_bb, bad_bb).map_err(builder_error)?;
                state.builder.position_at_end(bad_bb);
                emit_trap(state, &format!(
                    "pyib: '{name}' on a value whose type pyib could not determine is not supported"))?;
                state.builder.position_at_end(ok_bb);
            }
        }
        push_value(state, scratch, receiver)?;
        if array {
            emit_array_method(state, scratch, instruction, name, args.clone(), kwnames)?;
        } else {
            emit_builtin_method(state, scratch, instruction, name, other.unwrap_or(BuiltinMethod::Array),
                args.clone(), kwnames)?;
        }
        if block_has_terminator(state) { continue; }
        let result = pop_value(state, scratch)?;
        state.builder.build_store(payload_slot, result.payload()).map_err(builder_error)?;
        state.builder.build_store(tag_slot, result.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(merge_bb);
    let payload = state.builder.build_load(state.f64_type, payload_slot, "untyped_method_value")
        .map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag_slot, "untyped_method_tag")
        .map_err(builder_error)?.into_int_value();
    push_value(state, scratch, RuntimeValue::new(payload, tag))
}

/// The class a value names, where it is a `ClassRef` this function built.
///
/// `C.m()` lowers the class to a value so both call forms meet in one place;
/// this reads the name back out, which is what lets the member be resolved from
/// the class the call named rather than dispatched over every class defining
/// it.
pub(super) fn class_ref_name(func: &ir::Func, value: ir::ValueId) -> Option<String> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            ir::Inst::ClassRef { dst, name } if *dst == value => Some(name.clone()),
            _ => None,
        })
}

/// The qualified enum class a `Class`-tagged value names, where it is one.
///
/// A `ClassRef` carries the bare source name (`Color`), so it is resolved
/// against the defining module exactly as the `Construct` and `ClassRef`
/// codegen arms do. A class that reached here any other way -- through a
/// variable holding it -- has no `ClassRef` to read, and no name to resolve,
/// so this answers `None` rather than guess: a `Top` receiver may equally be
/// the list `Color.__members__` produced, and treating that as its class would
/// answer `len()` with the wrong count.
pub(super) fn enum_receiver_class(
    state: &CompilerState<'_>,
    func: &ir::Func,
    obj: ir::ValueId,
) -> Option<String> {
    if !state.classes.values().any(|info| info.enum_kind.is_some()) {
        return None;
    }
    for block in &func.blocks {
        for inst in &block.insts {
            if let ir::Inst::ClassRef { dst, name } = inst {
                if *dst == obj {
                    let module = func
                        .name
                        .split_once(':')
                        .map(|(m, _)| m)
                        .unwrap_or("__main__");
                    let mut qual = resolve_ir_name(state, module, name);
                    if !state.classes.contains_key(&qual) {
                        qual = format!("{module}:{name}");
                    }
                    return state.is_enum(&qual).then_some(qual);
                }
            }
        }
    }
    None
}

/// The emitter's compile-time tag for a lattice tag, where there is one.
///
/// This is the bridge that lets an emitter helper take the *same* decision it
/// would have taken on its own path. `emit_binary_subscr` routes on
/// `known_tag`, falling back to a runtime dispatch when there is none -- so
/// handing it what the lattice proved is the difference between the IR path
/// emitting the same code and emitting a slower shape that merely agrees.
pub(super) fn known_tag_of(tag: ir::tags::Tag) -> Option<u64> {
    use ir::tags::Tag;
    match tag {
        Tag::Str => Some(TAG_STRING),
        Tag::Bytes => Some(TAG_BYTES),
        Tag::Bytearray => Some(TAG_BYTEARRAY),
        Tag::Memoryview => Some(TAG_MEMORYVIEW),
        Tag::BigInt => Some(TAG_BIGINT),
        Tag::List => Some(TAG_LIST),
        Tag::Tuple => Some(TAG_TUPLE),
        Tag::Dict => Some(TAG_DICT),
        Tag::Set => Some(TAG_SET),
        Tag::Array => Some(TAG_ARRAY),
        Tag::NumpyDtype => Some(TAG_NUMPY_DTYPE),
        Tag::Object => Some(TAG_OBJECT),
        Tag::Bool => Some(TAG_BOOL),
        Tag::Range => Some(TAG_RANGE),
        Tag::None => Some(TAG_NONE),
        Tag::NotImplemented => Some(TAG_NOTIMPLEMENTED),
        Tag::Int => Some(TAG_INT),
        Tag::Float => Some(TAG_FLOAT),
        Tag::Complex => Some(TAG_COMPLEX),
        // Numeric but of unknown kind, so there is no single tag to hand out.
        // All three answered TAG_FLOAT while that was the only number tag.
        Tag::Number => None,
        // What routes `e.args` to the exception tables rather than to an
        // attribute slot, and what makes a `CALL` on a class build an exception
        // rather than an object -- both decisions the emitter takes off exactly
        // these two tags.
        Tag::Exception => Some(TAG_EXCEPTION),
        Tag::ExcClass => Some(TAG_EXC_CLASS),
        // What a `CallValue`'s runtime dispatch reads to tell a class value
        // from anything else -- the same tag the emitter checks first.
        Tag::Class | Tag::BuiltinType => Some(TAG_CLASS),
        // What a `CallValue`'s runtime dispatch switches on to run a function
        // held as a value, the same shape a class value uses.
        Tag::Function => Some(TAG_FUNCTION),
        Tag::Closure => Some(TAG_CLOSURE),
        // What `emit_get_iter` reads to drive a generator rather than count.
        Tag::Generator => Some(TAG_GENERATOR),
        // What routes `p.name` to the path emitters rather than to an attribute
        // slot, and what lets `with` see the file it requires.
        Tag::Path => Some(TAG_PATH),
        Tag::File => Some(TAG_FILE),
        // The payload is a handle in runtime/files.c rather than the contents,
        // so this is what keeps `.write()` off the read-file arm.
        Tag::WFile => Some(TAG_WFILE),
        // What routes `.writerow()` to the csv emitters rather than to a user
        // method, the same way the argparser tag routes `add_argument`.
        Tag::CsvWriter => Some(TAG_CSVWRITER),
        Tag::Pattern => Some(TAG_PATTERN),
        Tag::Match => Some(TAG_MATCH),
        Tag::Argparser => Some(TAG_ARGPARSER),
        Tag::Widget => Some(TAG_WIDGET),
        Tag::Var => Some(TAG_VAR),
        Tag::Enum => Some(TAG_ENUM),
        Tag::Image => Some(TAG_IMAGE),
        // Either an inline int or a heap BigInt: the tag is read at runtime.
        Tag::Integer | Tag::Top | Tag::Bottom => None,
    }
}

/// Resolve a name the IR carries, honouring the qualified-name convention.
///
/// A name containing `:` came from a module reference and already names its
/// module (`shapes.base:Rect`); anything else is bare and resolves against the
/// unit reading it. Without the split, `resolve_symbol` would qualify an
/// already-qualified name and produce `__main__:shapes.base:Rect`, which matches
/// nothing and would fall back for every cross-module reference.
/// The composite marker bit in a Flag member's low half (DESIGN.md#enums Stage 4).
///
/// A declared member's index sits below it; a folded combination (`P.R |
/// `P.W`) carries the *value bitmask* of its set members above it. That keeps
/// `is` a bare payload compare -- two identical combinations pack identically
/// -- without allocating rows for combinations the source never named. Fifteen
/// bits cap a class at fifteen flags worth of foldable combinations; beyond
/// that the bitwise arms decline and the generic path answers.
pub(super) const ENUM_FLAG_COMPOSITE: u64 = 0x8000;

/// The value bits of a compile-time `Flag`/`IntFlag` constant, with its class.
///
/// A declared member contributes its own value (validated as a power of two
/// that fits the mask); a composite carries its mask directly. `None` for
/// every non-flag shape, which is what lets each caller fall through.
pub(super) fn enum_flag_const(
    state: &CompilerState<'_>,
    value: RuntimeValue<'_>,
) -> Option<(String, u64)> {
    if value.tag().get_zero_extended_constant() != Some(TAG_ENUM) {
        return None;
    }
    let (payload, _) = value.payload().get_constant()?;
    let packed = payload as u64;
    let class_index = packed >> 16;
    let low = packed & 0xFFFF;
    let (qual, info) = state
        .classes
        .iter()
        .find(|(_, info)| info.index == class_index)?;
    match info.enum_kind.as_ref()? {
        crate::compiler::EnumKind::Flag | crate::compiler::EnumKind::IntFlag => {}
        _ => return None,
    }
    if low & ENUM_FLAG_COMPOSITE != 0 {
        return Some((qual.clone(), low & (ENUM_FLAG_COMPOSITE - 1)));
    }
    let member = info.enum_members.get(low as usize)?;
    let member_value = match &member.value {
        JsonValue::Number(number) => number.as_u64()?,
        _ => return None,
    };
    if member_value == 0 || member_value >= ENUM_FLAG_COMPOSITE || !member_value.is_power_of_two()
    {
        return None;
    }
    Some((qual.clone(), member_value))
}

/// The full claimed bitset of a flag class: the union of every canonical
/// member's value. This is what `~` inverts within -- CPython masks the
/// complement to the bits the class claims, so `~P.R` names the *other*
/// members rather than an infinite field of ones.
pub(super) fn enum_flag_claimed_bits(state: &CompilerState<'_>, qual: &str) -> u64 {
    state
        .classes
        .get(qual)
        .map(|info| {
            info.enum_members
                .iter()
                .filter_map(|m| match &m.value {
                    JsonValue::Number(n) => n.as_u64(),
                    _ => None,
                })
                .fold(0u64, |acc, v| acc | v)
        })
        .unwrap_or(0)
}

/// Fold `lhs op rhs` between two compile-time flag constants of one class.
///
/// The result is a composite pseudo-member: `(class << 16) | COMPOSITE |
/// mask`, whose value *is* the mask. `None` when either side is not a flag
/// constant or the classes differ -- the generic paths answer those.
pub(super) fn emit_enum_flag_bitop<'ctx>(
    state: &CompilerState<'ctx>,
    op: ir::types::BinOp,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let (Some((lq, lbits)), Some((rq, rbits))) = (
        enum_flag_const(state, lhs),
        enum_flag_const(state, rhs),
    ) else {
        return Ok(None);
    };
    if lq != rq {
        return Ok(None);
    }
    let mask = match op {
        ir::types::BinOp::BitOr => lbits | rbits,
        ir::types::BinOp::BitAnd => lbits & rbits,
        ir::types::BinOp::BitXor => lbits ^ rbits,
        _ => return Ok(None),
    };
    let class_index = state
        .classes
        .get(&lq)
        .ok_or_else(|| format!("enum class '{lq}' vanished"))?
        .index;
    let packed = (class_index << 16) | ENUM_FLAG_COMPOSITE | mask;
    Ok(Some(RuntimeValue::new(
        state.f64_type.const_float(packed as f64),
        tag_const(state, TAG_ENUM),
    )))
}

pub(super) fn resolve_ir_name(state: &CompilerState<'_>, module: &str, name: &str) -> String {
    match name.contains(':') {
        true => state.resolve_symbol_key(name),
        false => state.resolve_symbol(module, name),
    }
}

/// The member value behind a compile-time enum constant of an `IntEnum` /
/// `StrEnum` (or Flag family), with its kind.
///
/// `DESIGN.md#enums` Stage 3: an `IntEnum`/`StrEnum` member *is* its value wherever a
/// value is consumed -- arithmetic, concatenation, comparison against a bare
/// number or string -- while a plain `Enum` member equals nothing but itself,
/// so a plain member never unwraps and `Color.RED == 1` stays `False`. This
/// recovers the value from the folded payload, which is why it only answers
/// for constants; a member read out of a list has no class to consult here
/// and stays tagged, which the runtime registry handles.
///
/// `None` means "not unwrappable": plain kind, or a non-constant payload.
pub(super) fn enum_const_member<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Option<(crate::compiler::EnumKind, RuntimeValue<'ctx>)> {
    if value.tag().get_zero_extended_constant() != Some(TAG_ENUM) {
        return None;
    }
    let (payload, _) = value.payload().get_constant()?;
    let packed = payload as u64;
    let class_index = packed >> 16;
    let member_index = (packed & 0xFFFF) as usize;
    let (_, info) = state
        .classes
        .iter()
        .find(|(_, info)| info.index == class_index)?;
    let kind = info.enum_kind.as_ref()?.clone();
    // Only the value-carrying kinds unwrap: a plain `Enum` member equals
    // nothing but itself, and a `Flag` member answers bitwise operators
    // rather than arithmetic (`enum_flag_const` handles those).
    if !matches!(
        kind,
        crate::compiler::EnumKind::Int | crate::compiler::EnumKind::Str
    ) {
        return None;
    }
    let member = info.enum_members.get(member_index)?;
    let unwrapped = match &member.value {
        JsonValue::Number(number) => {
            let tag = if number.is_f64() { TAG_FLOAT } else { TAG_INT };
            RuntimeValue::new(
                state.f64_type.const_float(number.as_f64()?),
                tag_const(state, tag),
            )
        }
        JsonValue::Bool(flag) => RuntimeValue::new(
            state.f64_type.const_float(i64::from(*flag) as f64),
            tag_const(state, TAG_BOOL),
        ),
        JsonValue::Null => RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_NONE),
        ),
        JsonValue::String(text) => {
            let id = *state.string_ids.get(text)?;
            RuntimeValue::new(
                state.f64_type.const_float(id as f64),
                tag_const(state, TAG_STRING),
            )
        }
        _ => return None,
    };
    Some((kind, unwrapped))
}

/// The absolute module an `IMPORT_NAME` names.
///
/// `collect_import_names` resolved it once, against the importing module, and
/// everything else reads that map -- which is what stops the alias pass and the
/// lowering from disagreeing about which module `from .api import X` means. The
/// written name is the fallback for an import the map does not carry, exactly as
/// in the emitter.
pub(super) fn import_source(state: &CompilerState<'_>, unit_name: &str, module: &str, offset: usize) -> String {
    state
        .import_names
        .get(&(unit_name.to_owned(), offset))
        .cloned()
        .unwrap_or_else(|| module.to_owned())
}

/// Whether `emit_to_string` has an answer for a value the lattice settled.
///
/// Its known-tag arms, read the other way round. `None` from `known_tag_of` is a
/// tag it does not carry, which routes to the runtime dispatch -- and that
/// handles every tag, so it is safe rather than merely unproven.
/// Whether this builtin reads its argument by walking it, which is what decides
/// whether a set has to be materialised into a list before the call.
///
/// `len` is deliberately not here: a set's length is a field, so converting for
/// it would allocate a list to throw away.
pub(super) fn walks_a_sequence(builtin: &ir::Builtin) -> bool {
    matches!(
        builtin,
        ir::Builtin::Sorted
            | ir::Builtin::Any
            | ir::Builtin::All
            | ir::Builtin::Enumerate
            | ir::Builtin::Zip
            | ir::Builtin::Sum
            | ir::Builtin::Min
            | ir::Builtin::Max
            | ir::Builtin::List
            | ir::Builtin::Reversed
            | ir::Builtin::Map
            | ir::Builtin::Set
            | ir::Builtin::Frozenset
    )
}

pub(super) fn can_stringify(_state: &CompilerState<'_>, tag: ir::tags::Tag) -> bool {
    // A class value renders as `<class '...'>` (`pyib_class_display_name`).
    if matches!(tag, ir::tags::Tag::BuiltinType | ir::tags::Tag::Class) {
        return true;
    }
    match known_tag_of(tag) {
        // An instance stringifies when some class defines `__str__` or
        // `__repr__`; the dispatch function is emitted only then.
        // An instance renders through `__str__`/`__repr__`, or as
        // `<module.Class object at 0x...>` when its class defines neither.
        Some(TAG_STRING) | Some(TAG_PATH) | Some(TAG_BOOL) | Some(TAG_FLOAT) | Some(TAG_INT)
        | Some(TAG_BIGINT) | Some(TAG_NONE) | Some(TAG_EXCEPTION) | Some(TAG_ENUM) | Some(TAG_LIST)
        | Some(TAG_TUPLE) | Some(TAG_DICT) | Some(TAG_SET) | Some(TAG_RANGE) | Some(TAG_OBJECT)
        | Some(TAG_BYTES) | Some(TAG_BYTEARRAY) | Some(TAG_MEMORYVIEW) | Some(TAG_MODULE) | Some(TAG_ARRAY) | Some(TAG_COMPLEX) | Some(TAG_NOTIMPLEMENTED) => true,
        Some(_) => false,
        None => true,
    }
}

pub(super) fn format_spec_text<'a>(func: &'a ir::Func, id: ir::ValueId) -> Option<&'a str> {
    func.blocks.iter().flat_map(|block| block.insts.iter()).find_map(|inst| {
        match inst {
            ir::Inst::Const { dst, value: ir::Const::Str(text) } if *dst == id => Some(text.as_str()),
            // CPython 3.12 encodes the empty spec in f"{value:}" as
            // BUILD_STRING 0, not LOAD_CONST "". It is still a constant spec.
            ir::Inst::BuildString { dst, parts } if *dst == id && parts.is_empty() => Some(""),
            _ => None,
        }
    })
}

/// A value carrying whatever the lattice proved about it.
pub(super) fn tagged_by<'ctx>(
    runtime: RuntimeValue<'ctx>,
    tags: &ir::tags::TagInfo,
    id: ir::ValueId,
) -> StackValueInfo<'ctx> {
    StackValueInfo {
        runtime,
        known_string_id: None,
        known_tag: known_tag_of(tags.tag(id)),
        known_global_name: None,
        // An argparser's payload is a compile-time id, and the methods are
        // emitted from the registry it indexes -- so it has to survive the trip
        // through an SSA value the same way it survives the emitter's stack,
        // which is by reading it back off the constant.
        known_argparser_id: match known_tag_of(tags.tag(id)) {
            Some(TAG_ARGPARSER) => runtime.payload().get_constant().map(|(raw, _)| raw as usize),
            _ => None,
        },
    }
}

/// Call the native-integer variant of `qualname`, when one exists and this site
/// can prove every argument is an integer, bool, or list handle.
///
/// `None` means "no variant applies here", and the caller falls through to the
/// ordinary tagged call. When the variant is fallible (checked `i64` arithmetic)
/// or any argument has tag `Tag::Integer` (may be a heap `BigInt`), we guard
/// the incoming arguments at runtime and replay on the tagged function if any
/// guard fails, if the `i64` variant signals overflow, or if an `int` return
/// exceeds the exact `double` small-integer domain.
#[allow(clippy::too_many_arguments)]
pub(super) fn emit_int_variant_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    qualname: &str,
    args: &[ir::ValueId],
    kwnames: &[String],
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    tags: &ir::tags::TagInfo,
    unit: &str,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let Some(variant) = state.int_functions.get(qualname) else {
        return Ok(None);
    };
    let function = variant.function;
    let params = variant.params;
    let returns_bool = variant.returns_bool;
    let return_tag = variant.return_tag;
    let fallible = variant.fallible;
    if !kwnames.is_empty() || args.len() != params {
        return Ok(None);
    }
    // A list argument travels as its id, which is an integer under 2^53 -- the
    // same `fptosi` an int takes below recovers it exactly, so the variant needs
    // no second parameter kind. `plan` has already established this callee
    // treats that parameter as a list and nothing else.
    if !args.iter().all(|arg| {
        matches!(
            tags.tag(*arg),
            ir::tags::Tag::Int
                | ir::tags::Tag::Integer
                | ir::tags::Tag::Bool
                | ir::tags::Tag::List
        )
    }) {
        return Ok(None);
    }
    let i64_type = state.context.i64_type();
    let has_integer_arg = args
        .iter()
        .any(|arg| tags.tag(*arg) == ir::tags::Tag::Integer);
    let needs_fallback = fallible || has_integer_arg;

    if !needs_fallback {
        let mut arguments: Vec<inkwell::values::BasicMetadataValueEnum> = Vec::new();
        for arg in args {
            let value = lookup(values, *arg, unit)?;
            arguments.push(
                state
                    .builder
                    .build_float_to_signed_int(value.payload(), i64_type, "int_arg")
                    .map_err(builder_error)?
                    .into(),
            );
        }
        let raw = state
            .builder
            .build_call(function, &arguments, "int_call")
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| format!("{qualname}'s i64 variant returned void"))?
            .into_int_value();
        let raw = if returns_bool {
            state
                .builder
                .build_int_z_extend(raw, i64_type, "int_result")
                .map_err(builder_error)?
        } else {
            raw
        };
        let payload = state
            .builder
            .build_signed_int_to_float(raw, state.f64_type, "int_result")
            .map_err(builder_error)?;
        return Ok(Some(RuntimeValue::new(payload, tag_const(state, return_tag))));
    }

    let caller_fn = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| format!("{unit}: no parent function for i64 variant call"))?;
    let fast_bb = state.context.append_basic_block(caller_fn, "i64_call_fast");
    let box_bb = state.context.append_basic_block(caller_fn, "i64_call_box");
    let fallback_bb = state
        .context
        .append_basic_block(caller_fn, "i64_call_fallback");
    let merge_bb = state.context.append_basic_block(caller_fn, "i64_call_merge");

    // Guard every non-list argument: must be an inline small int or bool within
    // `[-SMALL_INTEGER_MAX, SMALL_INTEGER_MAX]` so `fptosi` is exact and never
    // sees a BigInt handle, legacy wide double, or NaN/inf.
    let small_max_f = state
        .f64_type
        .const_float(crate::numeric::SMALL_INTEGER_MAX as f64);
    let small_min_f = state
        .f64_type
        .const_float(-(crate::numeric::SMALL_INTEGER_MAX as f64));
    let mut args_ok = state.context.bool_type().const_int(1, false);
    let mut arg_values = Vec::with_capacity(args.len());
    for arg in args {
        let value = lookup(values, *arg, unit)?;
        arg_values.push(value);
        if tags.tag(*arg) == ir::tags::Tag::List {
            continue;
        }
        let is_int = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                value.tag(),
                tag_const(state, TAG_INT),
                "i64_arg_is_int",
            )
            .map_err(builder_error)?;
        let is_bool = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                value.tag(),
                tag_const(state, TAG_BOOL),
                "i64_arg_is_bool",
            )
            .map_err(builder_error)?;
        let tag_ok = state
            .builder
            .build_or(is_int, is_bool, "i64_arg_tag_ok")
            .map_err(builder_error)?;
        let le_max = state
            .builder
            .build_float_compare(
                inkwell::FloatPredicate::OLE,
                value.payload(),
                small_max_f,
                "i64_arg_le_max",
            )
            .map_err(builder_error)?;
        let ge_min = state
            .builder
            .build_float_compare(
                inkwell::FloatPredicate::OGE,
                value.payload(),
                small_min_f,
                "i64_arg_ge_min",
            )
            .map_err(builder_error)?;
        let range_ok = state
            .builder
            .build_and(le_max, ge_min, "i64_arg_range_ok")
            .map_err(builder_error)?;
        let ok = state
            .builder
            .build_and(tag_ok, range_ok, "i64_arg_ok")
            .map_err(builder_error)?;
        args_ok = state
            .builder
            .build_and(args_ok, ok, "i64_args_ok")
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_conditional_branch(args_ok, fast_bb, fallback_bb)
        .map_err(builder_error)?;

    // Fast path: convert arguments to i64 and invoke the specialized variant.
    state.builder.position_at_end(fast_bb);
    let mut arguments: Vec<inkwell::values::BasicMetadataValueEnum> =
        Vec::with_capacity(arg_values.len());
    for value in &arg_values {
        arguments.push(
            state
                .builder
                .build_float_to_signed_int(value.payload(), i64_type, "int_arg")
                .map_err(builder_error)?
                .into(),
        );
    }
    let call_val = state
        .builder
        .build_call(function, &arguments, "int_call")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{qualname}'s i64 variant returned void"))?;
    let (raw, mut failed) = if fallible {
        let pair = call_val.into_struct_value();
        let val = state
            .builder
            .build_extract_value(pair, 0, "int_call_val")
            .map_err(builder_error)?
            .into_int_value();
        let ovf = state
            .builder
            .build_extract_value(pair, 1, "int_call_ovf")
            .map_err(builder_error)?
            .into_int_value();
        (val, ovf)
    } else {
        (call_val.into_int_value(), state.context.bool_type().const_zero())
    };
    if !returns_bool && return_tag == TAG_INT {
        let high = i64_type.const_int(crate::numeric::SMALL_INTEGER_MAX as u64, false);
        let low = i64_type.const_int((-crate::numeric::SMALL_INTEGER_MAX) as u64, true);
        let above = state
            .builder
            .build_int_compare(inkwell::IntPredicate::SGT, raw, high, "int_ret_above")
            .map_err(builder_error)?;
        let below = state
            .builder
            .build_int_compare(inkwell::IntPredicate::SLT, raw, low, "int_ret_below")
            .map_err(builder_error)?;
        let outside = state
            .builder
            .build_or(above, below, "int_ret_outside")
            .map_err(builder_error)?;
        failed = state
            .builder
            .build_or(failed, outside, "int_call_failed")
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_conditional_branch(failed, fallback_bb, box_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(box_bb);
    let raw_i64 = if returns_bool {
        state
            .builder
            .build_int_z_extend(raw, i64_type, "int_result")
            .map_err(builder_error)?
    } else {
        raw
    };
    let fast_payload = state
        .builder
        .build_signed_int_to_float(raw_i64, state.f64_type, "int_result")
        .map_err(builder_error)?;
    let fast_tag = tag_const(state, return_tag);
    state
        .builder
        .build_unconditional_branch(merge_bb)
        .map_err(builder_error)?;

    // Fallback path: call the ordinary tagged function (exact BigInt / exception semantics).
    state.builder.position_at_end(fallback_bb);
    let bound: Vec<StackValueInfo<'ctx>> = arg_values.into_iter().map(tagged).collect();
    let instruction = placeholder_instruction("CALL", 0);
    let fb_result = emit_direct_call(
        state,
        scratch,
        &instruction,
        qualname,
        &bound,
        keywords(kwnames),
    )?;
    emit_propagation_check(state, scratch, &instruction)?;
    let fallback_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| format!("{unit}: lost fallback block for i64 variant call"))?;
    state
        .builder
        .build_unconditional_branch(merge_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(merge_bb);
    let merged_payload = state
        .builder
        .build_phi(state.f64_type, "i64_merged_payload")
        .map_err(builder_error)?;
    merged_payload.add_incoming(&[(&fast_payload, box_bb), (&fb_result.payload(), fallback_end)]);
    let merged_tag = state
        .builder
        .build_phi(state.i32_type, "i64_merged_tag")
        .map_err(builder_error)?;
    merged_tag.add_incoming(&[(&fast_tag, box_bb), (&fb_result.tag(), fallback_end)]);

    Ok(Some(RuntimeValue::new(
        merged_payload.as_basic_value().into_float_value(),
        merged_tag.as_basic_value().into_int_value(),
    )))
}

/// Fill in the constant string id `tagged_by` cannot know about.
///
/// `tagged_by` reads the *lattice*, which says a value is a string without
/// saying which one; `push_value` reads the *payload*, which names the constant
/// but only when the tag operand is itself constant. An operand that has to be
/// recognised as a particular string literal -- a `%` format template is the
/// one -- needs both.
pub(super) fn with_const_string<'ctx>(
    state: &CompilerState<'ctx>,
    mut info: StackValueInfo<'ctx>,
) -> StackValueInfo<'ctx> {
    if info.known_string_id.is_none() && is_const_string_tag(state, info.runtime.tag()) {
        info.known_string_id = const_string_id(state, info.runtime.payload());
    }
    info
}

pub(super) fn tagged(runtime: RuntimeValue<'_>) -> StackValueInfo<'_> {
    StackValueInfo {
        runtime,
        known_string_id: None,
        known_tag: None,
        known_argparser_id: None,
            known_global_name: None,
    }
}

/// Whether `value` is where an argparser was built, and built early enough.
///
/// Two questions, and the second one is only a question because blocks are
/// emitted in index order: the registry entry a use reads is written when the
/// construction is emitted, so a construction in a *later* block would not be
/// there yet. Nothing in the corpus builds a parser after using it -- it would
/// have to be a loop that used one before creating it -- but the difference
/// between refusing and not asking is a hard failure during emission, which this
/// path cannot take.
pub(super) fn builds_argparser(func: &ir::Func, value: ir::ValueId, used_in: usize) -> bool {
    func.blocks
        .iter()
        .enumerate()
        .take(used_in + 1)
        .any(|(_, block)| {
            block.insts.iter().any(|inst| {
                matches!(
                    inst,
                    ir::Inst::CallStdlib { dst, member, .. }
                        if *dst == value && member == "argparse.ArgumentParser"
                )
            })
        })
}

/// The registry index `ArgumentParser()` handed back, off the payload it is
/// still a constant in.
pub(super) fn argparser_id(value: RuntimeValue<'_>) -> Option<usize> {
    if value.tag().get_zero_extended_constant() != Some(TAG_ARGPARSER) {
        return None;
    }
    let (raw, _) = value.payload().get_constant()?;
    (raw >= 0.0 && raw.fract() == 0.0).then_some(raw as usize)
}

