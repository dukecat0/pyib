use super::*;

// Call dispatch, emitted once per call shape instead of once per call site.
//
// A call whose target the compiler cannot settle -- `x.forward(h)` where a
// dozen classes define `forward`, or `self.fc(x)` through a value of unknown
// type -- expands into a switch with one arm per thing it could be calling,
// and every arm binds the arguments and makes the call inline. The switch
// depends on the call's *shape* (the method name, how many arguments, which
// keywords) and on nothing else about the site, yet it was emitted again at
// every site. A three-line `forward` carried tens of thousands of lines of IR,
// and in a program built from small modules that is most of the program.
//
// So the switch moves into an internal function per shape, `pyib_call_shape_N`,
// which takes the operands as `(payload, tag)` pairs and returns the
// `{payload, tag}` result like any user function. Each site is then a call and
// a propagation check. The body is the same emitter that ran inline, handed
// the helper's parameters in place of the site's values, so the two cannot
// disagree about what the dispatch does.
//
// What a site gives up is what it knew about its operands at compile time: a
// constant receiver tag, a known string. The dispatch is a run-time switch on
// those tags either way, so that knowledge only ever pruned dead arms.
//
// Exceptions cross the helper the way they cross any call. A raise inside it
// finds no handler (the helper unit has no exception table) and returns with
// the exception in flight; the site's propagation check then sends it to the
// enclosing handler or out of the caller, which is where the inline raise
// would have gone directly.
//
// Only sites inside functions are outlined. The collector may run in a direct
// callee of the module body (see runtime/collect.c), and it relies on that
// callee's caller having preserved its live values; the helper is a frame the
// collector does not know about, holding the callee and arguments in
// registers. Below a function frame the callee is at least two calls deep and
// never collects, so the helper changes nothing there. Module bodies run once,
// so keeping their sites inline costs little.

/// Operand stack slots a helper gets. The dispatch pushes the receiver and pops
/// a result; nothing in it comes near this, and the guard on every push would
/// trap if something did.
const HELPER_STACK_DEPTH: u32 = 32;

/// Whether a call site here should go through a shared helper.
pub(crate) fn outlines_calls(state: &CompilerState<'_>) -> bool {
    state.outline_calls
}

/// Emit `body` once per `key` as an internal function and call it here.
///
/// `key` must name everything about the call that `body` reads, other than the
/// operands themselves: the shape and, for a method, the name. The module is
/// added to it here, since name resolution inside the body is per module.
pub(crate) fn emit_outlined_call<'ctx, F>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    key: &str,
    operands: &[StackValueInfo<'ctx>],
    body: F,
) -> Result<RuntimeValue<'ctx>, String>
where
    F: FnOnce(
        &mut CompilerState<'ctx>,
        &mut UnitState<'ctx>,
        &PyInstruction,
        &[StackValueInfo<'ctx>],
    ) -> Result<RuntimeValue<'ctx>, String>,
{
    let key = format!("{}|{key}", unit.module);
    let helper = match state.outlined_calls.get(&key) {
        Some(helper) => *helper,
        None => emit_helper(state, unit, instruction, key, operands.len(), body)?,
    };
    let mut call_args: Vec<BasicMetadataValueEnum<'ctx>> = Vec::with_capacity(operands.len() * 2);
    for operand in operands {
        call_args.push(operand.runtime.payload().into());
        call_args.push(operand.runtime.tag().into());
    }
    let returned = state
        .builder
        .build_call(helper, &call_args, "call_shape")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "call shape returned void"))?
        .into_struct_value();
    let payload = state
        .builder
        .build_extract_value(returned, 0, "call_shape_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_extract_value(returned, 1, "call_shape_tag")
        .map_err(builder_error)?
        .into_int_value();
    emit_propagation_check(state, unit, instruction)?;
    Ok(RuntimeValue::new(payload, tag))
}

fn emit_helper<'ctx, F>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    key: String,
    arity: usize,
    body: F,
) -> Result<FunctionValue<'ctx>, String>
where
    F: FnOnce(
        &mut CompilerState<'ctx>,
        &mut UnitState<'ctx>,
        &PyInstruction,
        &[StackValueInfo<'ctx>],
    ) -> Result<RuntimeValue<'ctx>, String>,
{
    let mut params: Vec<inkwell::types::BasicMetadataTypeEnum<'ctx>> = Vec::with_capacity(arity * 2);
    for _ in 0..arity {
        params.push(state.f64_type.into());
        params.push(state.i32_type.into());
    }
    let function = state.module.add_function(
        &format!("pyib_call_shape_{}", state.outlined_calls.len()),
        state.tagged_type.fn_type(&params, false),
        Some(Linkage::Internal),
    );
    // Registered before the body is emitted, so a dispatch that reaches its
    // own shape again (a decorated method calling through a value) calls the
    // helper rather than emitting a second copy of it.
    state.outlined_calls.insert(key, function);

    let resume = state.builder.get_insert_block();
    let pending_join = state.pending_compare_join.take();
    let deferred = std::mem::replace(&mut state.defer_propagation, false);
    let result = emit_helper_body(state, unit, instruction, function, arity, body);
    state.defer_propagation = deferred;
    state.pending_compare_join = pending_join;
    if let Some(block) = resume {
        state.builder.position_at_end(block);
    }
    if let Err(message) = result {
        // Some callers try a call shape and fall back on refusal; a half-built
        // helper left behind would fail verification for the whole module.
        state.outlined_calls.retain(|_, helper| *helper != function);
        // SAFETY: nothing calls the helper yet -- this site has not, and any
        // other site would have found it in the cache only after this returned.
        unsafe { function.delete() };
        return Err(message);
    }
    Ok(function)
}

fn emit_helper_body<'ctx, F>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    function: FunctionValue<'ctx>,
    arity: usize,
    body: F,
) -> Result<(), String>
where
    F: FnOnce(
        &mut CompilerState<'ctx>,
        &mut UnitState<'ctx>,
        &PyInstruction,
        &[StackValueInfo<'ctx>],
    ) -> Result<RuntimeValue<'ctx>, String>,
{
    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);
    let stack_type = state.f64_type.array_type(HELPER_STACK_DEPTH);
    let tag_stack_type = state.i32_type.array_type(HELPER_STACK_DEPTH);
    let mut helper_unit = helper_unit_state_sized(state, stack_type, tag_stack_type)?;
    helper_unit.module = unit.module.clone();
    state
        .builder
        .build_store(helper_unit.sp_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    let operands: Vec<StackValueInfo<'ctx>> = (0..arity)
        .map(|index| {
            let payload = function.get_nth_param((index * 2) as u32).ok_or("call shape is missing a payload")?;
            let tag = function.get_nth_param((index * 2 + 1) as u32).ok_or("call shape is missing a tag")?;
            Ok(StackValueInfo {
                runtime: RuntimeValue::new(payload.into_float_value(), tag.into_int_value()),
                known_string_id: None,
                known_tag: None,
                known_argparser_id: None,
                known_global_name: None,
            })
        })
        .collect::<Result<_, String>>()?;
    let result = body(state, &mut helper_unit, instruction, &operands)?;
    if !block_has_terminator(state) {
        let packed = emit_pack_tagged(state, result.payload(), result.tag())?;
        state.builder.build_return(Some(&packed)).map_err(builder_error)?;
    }
    Ok(())
}

// The same move for the two raises every fallible runtime call can end in.
//
// `emit_raise_builtin` (a fixed exception class and message) and a negative
// runtime status (`emit_negative_status_raise`) each built the exception
// inline: an args tuple, an append the optimiser then inlines, the instance,
// the in-flight globals. That is a cold path, repeated at every site that can
// fail, and after optimisation it was the largest share of what a numeric
// program's functions contained. Both now call one internal function that puts
// the exception in flight; only the transfer to a handler, which depends on
// where the site is, stays at the site.

/// Emit the internal function `name` once, with `body` building it, and
/// return it. The builder's position is restored afterwards.
fn shared_function<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    ty: inkwell::types::FunctionType<'ctx>,
    body: impl FnOnce(&mut CompilerState<'ctx>, FunctionValue<'ctx>) -> Result<(), String>,
) -> Result<FunctionValue<'ctx>, String> {
    let key = format!("shared:{name}");
    if let Some(function) = state.outlined_calls.get(&key) {
        return Ok(*function);
    }
    let function = state.module.add_function(name, ty, Some(Linkage::Internal));
    // Cold by construction: these only run when something has gone wrong.
    let cold = state.context.create_enum_attribute(inkwell::attributes::Attribute::get_named_enum_kind_id("cold"), 0);
    function.add_attribute(inkwell::attributes::AttributeLoc::Function, cold);
    state.outlined_calls.insert(key, function);
    let resume = state.builder.get_insert_block();
    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);
    let result = body(state, function);
    if let Some(block) = resume {
        state.builder.position_at_end(block);
    }
    result.map(|()| function)
}

/// Put a builtin exception with a constant message in flight: `code` and the
/// message's string id. The caller transfers.
pub(crate) fn emit_raise_builtin_in_flight<'ctx>(
    state: &mut CompilerState<'ctx>,
    code: IntValue<'ctx>,
    message_id: FloatValue<'ctx>,
) -> Result<(), String> {
    let ty = state.context.void_type().fn_type(&[state.i32_type.into(), state.f64_type.into()], false);
    let function = shared_function(state, "pyib_raise_builtin_shared", ty, |state, function| {
        let code = function.get_nth_param(0).ok_or("raise helper has no code")?.into_int_value();
        let message = function.get_nth_param(1).ok_or("raise helper has no message")?.into_float_value();
        let unit = helper_unit_state_sized(state, state.f64_type.array_type(1), state.i32_type.array_type(1))?;
        let args_id = allocate_list(state, &unit)?;
        let args_tuple = RuntimeValue::new(args_id, tag_const(state, TAG_TUPLE));
        emit_list_append_value(state, &unit, args_tuple, RuntimeValue::new(message, tag_const(state, TAG_STRING)))?;
        let instance = emit_new_exception_call(state, code, message, args_tuple.payload())?;
        store_raised(state, code, instance)?;
        state.builder.build_return(None).map_err(builder_error)?;
        Ok(())
    })?;
    state.builder.build_call(function, &[code.into(), message_id.into()], "").map_err(builder_error)?;
    Ok(())
}

/// Put the exception a negative runtime status names in flight: -1
/// ValueError, -2 TypeError, -3 IndexError, -4 KeyError, -5 AttributeError,
/// carrying `message` (a string id). The caller transfers.
pub(crate) fn emit_status_raise_in_flight<'ctx>(
    state: &mut CompilerState<'ctx>,
    status: IntValue<'ctx>,
    message: FloatValue<'ctx>,
) -> Result<(), String> {
    let ty = state.context.void_type().fn_type(&[state.i32_type.into(), state.f64_type.into()], false);
    let function = shared_function(state, "pyib_raise_status_shared", ty, |state, function| {
        let status = function.get_nth_param(0).ok_or("status helper has no status")?.into_int_value();
        let message = function.get_nth_param(1).ok_or("status helper has no message")?.into_float_value();
        let unit = helper_unit_state_sized(state, state.f64_type.array_type(4), state.i32_type.array_type(4))?;
        state.builder.build_store(unit.sp_ptr, state.i32_type.const_zero()).map_err(builder_error)?;
        let classes = ["TypeError", "IndexError", "KeyError", "AttributeError"]
            .map(|name| state.exc_classes.builtin_code(name).ok_or(format!("missing {name}")));
        let mut code = state.i32_type.const_int(EXC_CODE_VALUE, false);
        for (status_value, class) in [-2i64, -3, -4, -5].into_iter().zip(classes) {
            let matches = state
                .builder
                .build_int_compare(inkwell::IntPredicate::EQ, status,
                    state.i32_type.const_int(status_value as u64, true), "status_kind")
                .map_err(builder_error)?;
            code = state
                .builder
                .build_select(matches, state.i32_type.const_int(class?, false), code, "status_error_code")
                .map_err(builder_error)?
                .into_int_value();
        }
        let instance = emit_construct_exception(state, &unit, code, &[StackValueInfo {
            runtime: RuntimeValue::new(message, tag_const(state, TAG_STRING)),
            known_tag: Some(TAG_STRING),
            known_string_id: None,
            known_argparser_id: None,
            known_global_name: None,
        }])?;
        let instance_id = emit_id_index(state, instance.payload(), "status_error_instance")?;
        store_raised(state, code, instance_id)?;
        state.builder.build_return(None).map_err(builder_error)?;
        Ok(())
    })?;
    state.builder.build_call(function, &[status.into(), message.into()], "").map_err(builder_error)?;
    Ok(())
}
