use super::*;

pub(crate) fn check_thread_local_classes(classes: &mut HashMap<String, ClassInfo>) -> Result<(), String> {
    let mut locals = Vec::new();
    for name in classes.keys() {
        let mro = mro_over(classes, name);
        if !mro.iter().any(|base| classes[base].bases.iter()
            .any(|base| matches!(base.as_str(), "threading:local" | "_thread:_local"))) {
            continue;
        }
        for base in &mro {
            let info = &classes[base];
            if info.bases.len() != 1 {
                return Err(format!("native thread-local class '{name}': multiple inheritance is not supported"));
            }
            for member in ["__slots__", "__new__", "__getattribute__", "__getattr__",
                           "__setattr__", "__delattr__", "__init_subclass__"] {
                if info.methods.contains_key(member) || info.properties.contains_key(member)
                    || info.class_consts.contains_key(member) || info.class_globals.contains_key(member) || info.unsupported.contains(member) {
                    return Err(format!("native thread-local class '{name}': '{member}' is not supported"));
                }
            }
            if info.native_str || info.enum_kind.is_some() || info.statics.contains("__init__")
                || info.classmethods.contains("__init__") {
                return Err(format!("native thread-local class '{name}': custom builtin or initializer layout is not supported"));
            }
        }
        locals.push(name.clone());
    }
    for name in locals { classes.get_mut(&name).unwrap().native_local = true; }
    Ok(())
}

pub(crate) fn emit_ensure_local_receiver<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, object: RuntimeValue<'ctx>,
) -> Result<(), String> {
    if !state.classes.values().any(|info| info.native_local) { return Ok(()); }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent()).ok_or("local access outside function")?;
    let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ, object.tag(),
        tag_const(state, TAG_OBJECT), "local_receiver_is_object").map_err(builder_error)?;
    let check = state.context.append_basic_block(function, "local_receiver_check");
    let done = state.context.append_basic_block(function, "local_receiver_done");
    state.builder.build_conditional_branch(is_object, check, done).map_err(builder_error)?;
    state.builder.position_at_end(check);
    emit_object_slots(state, unit, object)?;
    state.builder.build_unconditional_branch(done).map_err(builder_error)?;
    state.builder.position_at_end(done);
    Ok(())
}

pub(crate) fn emit_local_initializers<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    let mut classes: Vec<_> = state.classes.iter().filter(|(_, info)| info.native_local)
        .map(|(name, info)| (info.index, name.clone())).collect();
    classes.sort_by_key(|(index, _)| *index);
    for (index, name) in classes {
        let function = state.module.add_function(&format!("pyib_local_init_{index}"),
            state.i32_type.fn_type(&[state.f64_type.into(), state.f64_type.into()], false), Some(Linkage::Internal));
        let entry = state.context.append_basic_block(function, "entry");
        state.builder.position_at_end(entry);
        if let Some(initializer) = state.resolve_member(&name, "__init__", false) {
            let unit = helper_unit_state(state)?;
            let object = function.get_nth_param(0).ok_or("local initializer missing receiver")?.into_float_value();
            if state.generators.contains_key(&initializer) {
                return Err(format!("native thread-local class '{name}': generator initializers are not supported"));
            }
            let callee = *state.functions.get(&initializer).ok_or("missing local initializer implementation")?;
            let count = callee.count_params() as usize / 2;
            if count == 0 { return Err(format!("native thread-local class '{name}': initializer requires a receiver")); }
            let captured = function.get_nth_param(1).ok_or("local initializer missing arguments")?.into_float_value();
            let mut args: Vec<BasicMetadataValueEnum<'ctx>> = vec![object.into(), tag_const(state, TAG_OBJECT).into()];
            for index in 0..count - 1 {
                let value = emit_list_load_index(state, &unit,
                    RuntimeValue::new(captured, tag_const(state, TAG_TUPLE)), state.i32_type.const_int(index as u64, false))?;
                args.push(value.payload().into());
                args.push(value.tag().into());
            }
            let result = state.builder.build_call(callee, &args, "local_initialize").map_err(builder_error)?
                .try_as_basic_value().basic().ok_or("local initializer returned void")?.into_struct_value();
            let tag = state.builder.build_extract_value(result, 1, "local_init_return_tag")
                .map_err(builder_error)?.into_int_value();
            let invalid = state.builder.build_int_compare(inkwell::IntPredicate::NE, tag,
                tag_const(state, TAG_NONE), "local_init_return_invalid").map_err(builder_error)?;
            emit_condition_error_check(state, &unit, &placeholder_instruction("CALL", 0), invalid,
                EXC_CODE_TYPE, "__init__() should return None")?;
        }
    let status = if state.uses_exceptions {
            let exc_ptr = emit_exec_field_ptr(state, ExecField::ExcType)?;
            state.builder.build_load(state.i32_type, exc_ptr, "local_exception")
                .map_err(builder_error)?.into_int_value()
        } else { state.i32_type.const_zero() };
        state.builder.build_return(Some(&status)).map_err(builder_error)?;
    }
    Ok(())
}

pub(crate) fn emit_local_base<'ctx>(
    _state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Err(error_at(instruction, "threading.local is supported as a native class base; direct local() construction is not supported"))
}

/// Fields of `PyibExecState` (offsets verified by `_Static_assert` in `runtime/core/sync.c`).
#[derive(Clone, Copy)]
pub(crate) enum ExecField {
    CurrentClosure,
    GenSentValue,
    GenDone,
    GenSentTag,
    ExcType,
    ExcValue,
    ExcCurrent,
    ExcCurrentValue,
}

/// Return a pointer to the requested per-thread execution-state field.
/// Programs that never spawn threads read/write the static LLVM global directly
/// with zero overhead; programs that spawn threads route through `pyib_exec_state()`.
pub(crate) fn emit_exec_field_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    field: ExecField,
) -> Result<PointerValue<'ctx>, String> {
    if !state.uses_thread_spawn {
        return Ok(match field {
            ExecField::CurrentClosure => state.current_closure_ptr,
            ExecField::GenSentValue => state.gen_sent_value_ptr,
            ExecField::GenDone => state.gen_done_ptr,
            ExecField::GenSentTag => state.gen_sent_tag_ptr,
            ExecField::ExcType => state.exc_type_ptr,
            ExecField::ExcValue => state.exc_value_ptr,
            ExecField::ExcCurrent => state.exc_current_ptr,
            ExecField::ExcCurrentValue => state.exc_current_value_ptr,
        });
    }
    let (offset, label) = match field {
        ExecField::CurrentClosure => (0u64, "tls_current_closure"),
        ExecField::GenSentValue => (8u64, "tls_gen_sent_value"),
        ExecField::GenDone => (16u64, "tls_gen_done"),
        ExecField::GenSentTag => (20u64, "tls_gen_sent_tag"),
        ExecField::ExcType => (24u64, "tls_exc_type"),
        ExecField::ExcValue => (28u64, "tls_exc_value"),
        ExecField::ExcCurrent => (32u64, "tls_exc_current"),
        ExecField::ExcCurrentValue => (36u64, "tls_exc_current_value"),
    };
    let base = state
        .builder
        .build_call(state.rt.get("pyib_exec_state"), &[], "exec_state")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_exec_state returned void")?
        .into_pointer_value();
    if offset == 0 {
        return Ok(base);
    }
    let i8_type = state.context.i8_type();
    unsafe {
        state
            .builder
            .build_in_bounds_gep(i8_type, base, &[state.i32_type.const_int(offset, false)], label)
            .map_err(builder_error)
    }
}

/// Emit the C-to-Python trampoline called by spawned OS threads in
/// `runtime/stdlib/thread_rt.c`. Reuses `emit_call_function_value` so no new
/// runtime `TAG_*` switch is introduced.
pub(crate) fn emit_thread_dispatch<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<FunctionValue<'ctx>, String> {
    let fn_type = state.context.void_type().fn_type(
        &[
            state.f64_type.into(),
            state.i32_type.into(),
            state.f64_type.into(),
            state.i32_type.into(),
        ],
        false,
    );
    let inner = state.module.add_function("pyib_thread_dispatch", fn_type, Some(Linkage::Internal));
    let entry = state.context.append_basic_block(inner, "entry");
    let saved_block = state.builder.get_insert_block();
    state.builder.position_at_end(entry);

    let mut unit = helper_unit_state(state)?;
    state
        .builder
        .build_store(unit.sp_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    let fn_val = inner.get_nth_param(0).ok_or("thread dispatch missing fn")?.into_float_value();
    let fn_tag = inner.get_nth_param(1).ok_or("thread dispatch missing fn tag")?.into_int_value();
    let args_val = inner.get_nth_param(2).ok_or("thread dispatch missing args")?.into_float_value();
    let args_tag = inner.get_nth_param(3).ok_or("thread dispatch missing args tag")?.into_int_value();

    let callee = StackValueInfo {
        runtime: RuntimeValue::new(fn_val, fn_tag),
        known_tag: None,
        known_string_id: None,
        known_argparser_id: None,
        known_global_name: None,
    };
    let args_tuple = RuntimeValue::new(args_val, args_tag);
    let len = emit_list_length(state, &unit, args_tuple)?;

    let done_bb = state.context.append_basic_block(inner, "thread_done");
    let bad_bb = state.context.append_basic_block(inner, "thread_bad_arity");
    let mut cases = Vec::new();
    for arity in 0u64..=8u64 {
        let case_bb = state.context.append_basic_block(inner, &format!("thread_arity_{arity}"));
        cases.push((state.i32_type.const_int(arity, false), case_bb));
    }
    state
        .builder
        .build_switch(len, bad_bb, &cases)
        .map_err(builder_error)?;

    for (arity, (_, case_bb)) in cases.iter().enumerate() {
        state.builder.position_at_end(*case_bb);
        let mut loaded = Vec::with_capacity(arity);
        for idx in 0..arity {
            let elem = emit_list_load_index(
                state,
                &unit,
                args_tuple,
                state.i32_type.const_int(idx as u64, false),
            )?;
            loaded.push(StackValueInfo {
                runtime: elem,
                known_tag: None,
                known_string_id: None,
                known_argparser_id: None,
                known_global_name: None,
            });
        }
        let call_instr = placeholder_instruction("CALL", 0);
        emit_call_callable_value(state, &mut unit, &call_instr, callee, &loaded, None)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    }

    state.builder.position_at_end(bad_bb);
    emit_trap(state, "pyib: _thread.start_new_thread supports at most 8 arguments")?;

    state.builder.position_at_end(done_bb);
    if state.uses_exceptions {
        let exc_ptr = emit_exec_field_ptr(state, ExecField::ExcType)?;
        state
            .builder
            .build_store(exc_ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
    }
    state.builder.build_return(None).map_err(builder_error)?;

    if let Some(bb) = saved_block {
        state.builder.position_at_end(bb);
    }
    Ok(inner)
}
