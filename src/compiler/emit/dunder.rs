use super::*;

// Dispatching the dunder methods a class defines.
//
// `Tag::Object` deliberately does not record *which* class an instance is --
// the attribute slot table is indexed by class id at run time, so codegen only
// ever needs to know it is an instance. That makes every dunder a runtime
// dispatch on the class id, the same switch `emit_method_call` builds for an
// ordinary method call.
//
// The part that is not obvious is *where* the dispatch has to live. `print(a)`
// could be decided at the call site, but `print([a, b])` renders its elements
// inside `runtime/print.c`, walking the list columns with the emitter long
// gone. So the module emits one function that takes an object and a repr flag
// and returns the id of the rendered string, registers it with the runtime
// before any module body runs, and the printer calls back into it. Both the
// direct and the nested case then go through the same code, which is the only
// way they cannot disagree.
//
// CPython's fallback order is reproduced exactly, because it is observable:
//
//   * `str(x)` uses `__str__`, falling back to `__repr__`, then to the default;
//   * `repr(x)` uses `__repr__`, then the default.
//
// The default is `<ClassName object>`. CPython writes
// `<__main__.C object at 0x7f...>`, which carries an address no compiled binary
// can reproduce, so a program printing an instance of a class with neither
// method cannot match CPython and is not meant to -- see `tests/dunder.py`,
// which only covers classes that define one.

/// Emit the function `runtime/print.c` calls to render an instance.
///
/// `double (*)(double object, int32_t repr) -> double string_id`.
pub(crate) fn emit_object_text_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    if state.classes.is_empty() {
        return Ok(None);
    }
    // Nothing to dispatch to and nothing to fall back from: every instance
    // would render as the default, which the runtime already does on its own
    // when no function is registered.
    if state.member_implementations("__str__", false).is_empty()
        && state.member_implementations("__repr__", false).is_empty()
    {
        return Ok(None);
    }

    let function = state.module.add_function(
        "pyib_object_text_dispatch",
        state
            .f64_type
            .fn_type(&[state.f64_type.into(), state.i32_type.into()], false),
        None,
    );
    function.set_linkage(Linkage::Internal);
    let entry_bb = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry_bb);

    let object = function
        .get_nth_param(0)
        .ok_or("object text dispatch is missing its object")?
        .into_float_value();
    let repr = function
        .get_nth_param(1)
        .ok_or("object text dispatch is missing its repr flag")?
        .into_int_value();
    let receiver = RuntimeValue::new(object, tag_const(state, TAG_OBJECT));

    // A scratch unit, because the method call machinery works through the
    // operand stack. Nothing on it survives this function.
    let mut unit = helper_unit_state(state)?;
    let instruction = placeholder_instruction("CALL", 0);
    let class_id = emit_object_class(state, &unit, receiver)?;

    // Every class that defines either method, in class-id order so the emitted
    // chain is deterministic.
    let mut classes: Vec<(u64, Option<String>, Option<String>)> = Vec::new();
    for (index, name) in state.classes.iter().map(|(name, info)| (info.index, name.clone())) {
        if state.classes[&name].native_tuple_fields.is_some() { continue; }
        if state.exc_classes.member_classes.values().any(|member| member == &name) { continue; }
        let str_impl = state.resolve_member(&name, "__str__", false);
        let repr_impl = state.resolve_member(&name, "__repr__", false);
        if str_impl.is_some() || repr_impl.is_some() {
            classes.push((index, str_impl, repr_impl));
        }
    }
    classes.sort_by_key(|(index, _, _)| *index);

    let default_bb = state.context.append_basic_block(function, "text_default");
    for (index, str_impl, repr_impl) in &classes {
        let hit_bb = state.context.append_basic_block(function, "text_hit");
        let next_bb = state.context.append_basic_block(function, "text_next");
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                class_id,
                state.i32_type.const_int(*index, false),
                "text_class_eq",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(matches, hit_bb, next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(hit_bb);
        // `repr` picks `__repr__` when the class has one; `str` prefers
        // `__str__` and falls back to `__repr__`, which is CPython's rule and
        // the reason a class defining only `__repr__` prints through it.
        let rendered = match (str_impl, repr_impl) {
            (Some(as_str), None) => emit_dunder_result(state, &mut unit, &instruction, as_str, receiver)?,
            (None, Some(as_repr)) => {
                emit_dunder_result(state, &mut unit, &instruction, as_repr, receiver)?
            }
            (Some(as_str), Some(as_repr)) => {
                let repr_bb = state.context.append_basic_block(function, "text_repr");
                let str_bb = state.context.append_basic_block(function, "text_str");
                let join_bb = state.context.append_basic_block(function, "text_join");
                let want_repr = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        repr,
                        state.i32_type.const_zero(),
                        "want_repr",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(want_repr, repr_bb, str_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(repr_bb);
                let from_repr = emit_dunder_result(state, &mut unit, &instruction, as_repr, receiver)?;
                let repr_from = state.builder.get_insert_block().unwrap();
                state
                    .builder
                    .build_unconditional_branch(join_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(str_bb);
                let from_str = emit_dunder_result(state, &mut unit, &instruction, as_str, receiver)?;
                let str_from = state.builder.get_insert_block().unwrap();
                state
                    .builder
                    .build_unconditional_branch(join_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(join_bb);
                let phi = state
                    .builder
                    .build_phi(state.f64_type, "text_choice")
                    .map_err(builder_error)?;
                phi.add_incoming(&[(&from_repr, repr_from), (&from_str, str_from)]);
                phi.as_basic_value().into_float_value()
            }
            (None, None) => unreachable!("only classes defining one are in the list"),
        };
        state
            .builder
            .build_return(Some(&rendered))
            .map_err(builder_error)?;
        state.builder.position_at_end(next_bb);
    }
    state
        .builder
        .build_unconditional_branch(default_bb)
        .map_err(builder_error)?;

    // A class with neither method: CPython's `<module.Name object at 0x...>`,
    // from the class-name registry (runtime/protocol.c).
    state.builder.position_at_end(default_bb);
    let object = function.get_nth_param(0).ok_or("missing object parameter")?.into_float_value();
    let value = state
        .builder
        .build_call(state.rt.get("pyib_object_default_repr"), &[object.into()], "default_repr")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_object_default_repr returned void")?
        .into_float_value();
    state
        .builder
        .build_return(Some(&value))
        .map_err(builder_error)?;
    Ok(Some(function))
}

/// Emit `pyib_exc_text_dispatch(exc_value, repr) -> string_id | -1.0` when any
/// member-bearing exception class defines `__str__` or `__repr__`. Passes the
/// `TAG_EXCEPTION` value itself as `self` so `__str__` can read `self.args`,
/// `self.__class__`, and backing-object attributes alike.
pub(crate) fn emit_exception_text_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    if !state.exc_classes.has_member_classes() {
        return Ok(None);
    }
    let mut classes: Vec<(u64, Option<String>, Option<String>)> = Vec::new();
    for (&code, class_name) in &state.exc_classes.member_classes {
        let str_impl = state.resolve_member(class_name, "__str__", false);
        let repr_impl = state.resolve_member(class_name, "__repr__", false);
        if str_impl.is_some() || repr_impl.is_some() {
            classes.push((code, str_impl, repr_impl));
        }
    }
    if classes.is_empty() {
        return Ok(None);
    }
    classes.sort_by_key(|(code, _, _)| *code);

    let function = state.module.add_function(
        "pyib_exc_text_dispatch",
        state
            .f64_type
            .fn_type(&[state.f64_type.into(), state.i32_type.into()], false),
        None,
    );
    function.set_linkage(Linkage::Internal);
    let entry_bb = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry_bb);

    let exc_payload = function
        .get_nth_param(0)
        .ok_or("exception text dispatch is missing its exception")?
        .into_float_value();
    let repr = function
        .get_nth_param(1)
        .ok_or("exception text dispatch is missing its repr flag")?
        .into_int_value();
    let receiver = RuntimeValue::new(exc_payload, tag_const(state, TAG_EXCEPTION));
    let mut unit = helper_unit_state(state)?;
    let instruction = placeholder_instruction("CALL", 0);
    let exc_code = emit_exception_code(state, exc_payload)?;
    let want_repr = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            repr,
            state.i32_type.const_zero(),
            "exc_want_repr",
        )
        .map_err(builder_error)?;

    let default_bb = state.context.append_basic_block(function, "exc_text_default");
    for (code, str_impl, repr_impl) in &classes {
        let hit_bb = state.context.append_basic_block(function, "exc_text_hit");
        let next_bb = state.context.append_basic_block(function, "exc_text_next");
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                exc_code,
                state.i32_type.const_int(*code, false),
                "exc_text_code_eq",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(matches, hit_bb, next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(hit_bb);
        let rendered = match (str_impl, repr_impl) {
            (Some(as_str), None) => {
                let repr_bb = state.context.append_basic_block(function, "exc_text_no_repr");
                let str_bb = state.context.append_basic_block(function, "exc_text_str_only");
                state
                    .builder
                    .build_conditional_branch(want_repr, repr_bb, str_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(repr_bb);
                state
                    .builder
                    .build_return(Some(&state.f64_type.const_float(-1.0)))
                    .map_err(builder_error)?;
                state.builder.position_at_end(str_bb);
                emit_dunder_result_with_tag(
                    state,
                    &mut unit,
                    &instruction,
                    as_str,
                    receiver,
                    TAG_EXCEPTION,
                )?
            }
            (None, Some(as_repr)) => emit_dunder_result_with_tag(
                state,
                &mut unit,
                &instruction,
                as_repr,
                receiver,
                TAG_EXCEPTION,
            )?,
            (Some(as_str), Some(as_repr)) => {
                let repr_bb = state.context.append_basic_block(function, "exc_text_repr");
                let str_bb = state.context.append_basic_block(function, "exc_text_str");
                let join_bb = state.context.append_basic_block(function, "exc_text_join");
                state
                    .builder
                    .build_conditional_branch(want_repr, repr_bb, str_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(repr_bb);
                let from_repr = emit_dunder_result_with_tag(
                    state,
                    &mut unit,
                    &instruction,
                    as_repr,
                    receiver,
                    TAG_EXCEPTION,
                )?;
                let repr_from = state.builder.get_insert_block().unwrap();
                state
                    .builder
                    .build_unconditional_branch(join_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(str_bb);
                let from_str = emit_dunder_result_with_tag(
                    state,
                    &mut unit,
                    &instruction,
                    as_str,
                    receiver,
                    TAG_EXCEPTION,
                )?;
                let str_from = state.builder.get_insert_block().unwrap();
                state
                    .builder
                    .build_unconditional_branch(join_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(join_bb);
                let phi = state
                    .builder
                    .build_phi(state.f64_type, "exc_text_choice")
                    .map_err(builder_error)?;
                phi.add_incoming(&[(&from_repr, repr_from), (&from_str, str_from)]);
                phi.as_basic_value().into_float_value()
            }
            (None, None) => unreachable!("only classes defining one are in the list"),
        };
        state
            .builder
            .build_return(Some(&rendered))
            .map_err(builder_error)?;
        state.builder.position_at_end(next_bb);
    }
    state
        .builder
        .build_unconditional_branch(default_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(default_bb);
    state
        .builder
        .build_return(Some(&state.f64_type.const_float(-1.0)))
        .map_err(builder_error)?;
    Ok(Some(function))
}

/// Emit the runtime equality callback. The runtime supplies an instance as
/// `lhs` and preserves the other operand's payload and tag, including when it
/// asks the right-hand instance for a reflected comparison.
pub(crate) fn emit_object_eq_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    let candidates = state.member_implementations("__eq__", false);
    if candidates.is_empty() {
        return Ok(None);
    }

    let function = state.module.add_function(
        "pyib_object_eq_dispatch",
        state
            .i32_type
            .fn_type(
                &[state.f64_type.into(), state.f64_type.into(), state.i32_type.into()],
                false,
            ),
        None,
    );
    function.set_linkage(Linkage::Internal);
    let entry_bb = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry_bb);

    let lhs = function
        .get_nth_param(0)
        .ok_or("object eq dispatch is missing its left operand")?
        .into_float_value();
    let rhs = function
        .get_nth_param(1)
        .ok_or("object eq dispatch is missing its right operand")?
        .into_float_value();
    let rhs_tag = function
        .get_nth_param(2)
        .ok_or("object eq dispatch is missing its right tag")?
        .into_int_value();
    let object_tag = tag_const(state, TAG_OBJECT);
    let receiver = RuntimeValue::new(lhs, object_tag);

    let mut unit = helper_unit_state(state)?;
    let instruction = placeholder_instruction("COMPARE_OP", 0);
    let class_id = emit_object_class(state, &unit, receiver)?;
    let default_bb = state.context.append_basic_block(function, "eq_default");

    for (index, qualname) in &candidates {
        let hit_bb = state.context.append_basic_block(function, "eq_hit");
        let next_bb = state.context.append_basic_block(function, "eq_next");
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                class_id,
                state.i32_type.const_int(*index, false),
                "eq_class_eq",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(matches, hit_bb, next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(hit_bb);
        let args = [
            StackValueInfo {
                runtime: receiver,
                known_string_id: None,
                known_tag: Some(TAG_OBJECT),
                known_argparser_id: None,
                known_global_name: None,
            },
            StackValueInfo {
                runtime: RuntimeValue::new(rhs, rhs_tag),
                known_string_id: None,
                known_tag: None,
                known_argparser_id: None,
                known_global_name: None,
            },
        ];
        let result = emit_direct_call(state, &mut unit, &instruction, qualname, &args, None)?;
        let is_ni = emit_is_not_implemented(state, result)?;
        let ni_bb = state.context.append_basic_block(function, "eq_not_impl");
        let bool_bb = state.context.append_basic_block(function, "eq_bool");
        state
            .builder
            .build_conditional_branch(is_ni, ni_bb, bool_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(ni_bb);
        let minus_one = state.i32_type.const_int(u64::from(u32::MAX), true);
        state
            .builder
            .build_return(Some(&minus_one))
            .map_err(builder_error)?;
        state.builder.position_at_end(bool_bb);
        // `__eq__` may return anything, and its *truthiness* is the answer --
        // returning a non-bool is legal Python, so this must not assume one.
        let truth = emit_truthy(
            state,
            &unit,
            StackValueInfo {
                runtime: result,
                known_string_id: None,
                known_tag: None,
                known_argparser_id: None,
                known_global_name: None,
            },
        )?;
        let truth_i32 = state
            .builder
            .build_int_z_extend(truth, state.i32_type, "eq_truth_i32")
            .map_err(builder_error)?;
        state
            .builder
            .build_return(Some(&truth_i32))
            .map_err(builder_error)?;
        state.builder.position_at_end(next_bb);
    }
    state
        .builder
        .build_unconditional_branch(default_bb)
        .map_err(builder_error)?;

    // A class with no `__eq__` returns -1 (NotImplemented) so the other operand
    // gets a chance to run its `__eq__` before `pyib_deep_equal` falls back to
    // builtin-base comparison or identity.
    state.builder.position_at_end(default_bb);
    let minus_one = state.i32_type.const_int(u64::from(u32::MAX), true);
    state
        .builder
        .build_return(Some(&minus_one))
        .map_err(builder_error)?;
    Ok(Some(function))
}

/// A class's `__hash__` (its own or inherited), called when a dict or set
/// hashes one of its instances or `hash()` asks: the method's int as a
/// double, NaN for a class with none (identity). `None` when no class here
/// defines one.
pub(crate) fn emit_object_hash_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    let mut implementations: Vec<(u64, String)> = state.classes.iter().filter_map(|(name, info)| {
        state.mro(name).iter().find_map(|base| {
            let own = &state.classes[base];
            if own.class_consts.contains_key("__hash__") { Some(None) }
            else if own.methods.contains_key("__hash__") { Some(state.resolve_member(base, "__hash__", false)) }
            else { None }
        }).flatten().map(|method| (info.index, method))
    }).collect();
    if implementations.is_empty() { return Ok(None); }
    implementations.sort();
    let function = state.module.add_function("pyib_object_hash_dispatch",
        state.f64_type.fn_type(&[state.f64_type.into()], false), None);
    function.set_linkage(Linkage::Internal);
    let entry = state.context.append_basic_block(function, "entry");
    let default = state.context.append_basic_block(function, "identity_hash");
    state.builder.position_at_end(entry);
    let object = function.get_nth_param(0).ok_or("hash dispatch missing object")?.into_float_value();
    let receiver = RuntimeValue::new(object, tag_const(state, TAG_OBJECT));
    let mut unit = helper_unit_state(state)?;
    let instruction = placeholder_instruction("CALL", 0);
    let class_id = emit_object_class(state, &unit, receiver)?;
    let blocks: Vec<_> = implementations.iter()
        .map(|_| state.context.append_basic_block(function, "own_hash")).collect();
    let cases: Vec<_> = implementations.iter().zip(&blocks)
        .map(|((index, _), block)| (state.i32_type.const_int(*index, false), *block)).collect();
    state.builder.build_switch(class_id, default, &cases).map_err(builder_error)?;
    for ((_, method), block) in implementations.iter().zip(blocks) {
        state.builder.position_at_end(block);
        let args = [StackValueInfo { runtime: receiver, known_string_id: None, known_tag: Some(TAG_OBJECT),
            known_argparser_id: None, known_global_name: None }];
        let result = emit_direct_call(state, &mut unit, &instruction, method, &args, None)?;
        emit_propagation_check(state, &unit, &instruction)?;
        state.builder.build_return(Some(&result.payload())).map_err(builder_error)?;
    }
    state.builder.position_at_end(default);
    state.builder.build_return(Some(&state.f64_type.const_float(f64::NAN))).map_err(builder_error)?;
    Ok(Some(function))
}

/// A class's `__index__` (its own or inherited), writing the returned value's
/// tag to `out_tag` (or `TAG_UNSET` when the class defines none).
pub(crate) fn emit_object_index_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    let implementations = state.member_implementations("__index__", false);
    if implementations.is_empty() {
        return Ok(None);
    }
    let function = state.module.add_function(
        "pyib_object_index_dispatch",
        state.f64_type.fn_type(&[state.f64_type.into(), state.ptr_type.into()], false),
        None,
    );
    function.set_linkage(Linkage::Internal);
    let entry = state.context.append_basic_block(function, "entry");
    let default = state.context.append_basic_block(function, "no_index");
    state.builder.position_at_end(entry);
    let object = function.get_nth_param(0).ok_or("index dispatch missing object")?.into_float_value();
    let out_tag = function.get_nth_param(1).ok_or("index dispatch missing out_tag")?.into_pointer_value();
    let receiver = RuntimeValue::new(object, tag_const(state, TAG_OBJECT));
    let mut unit = helper_unit_state(state)?;
    let instruction = placeholder_instruction("CALL", 0);
    let class_id = emit_object_class(state, &unit, receiver)?;
    let blocks: Vec<_> = implementations
        .iter()
        .map(|_| state.context.append_basic_block(function, "own_index"))
        .collect();
    let cases: Vec<_> = implementations
        .iter()
        .zip(&blocks)
        .map(|((index, _), block)| (state.i32_type.const_int(*index, false), *block))
        .collect();
    state.builder.build_switch(class_id, default, &cases).map_err(builder_error)?;
    for ((_, method), block) in implementations.iter().zip(blocks) {
        state.builder.position_at_end(block);
        let args = [StackValueInfo {
            runtime: receiver,
            known_string_id: None,
            known_tag: Some(TAG_OBJECT),
            known_argparser_id: None,
            known_global_name: None,
        }];
        let result = emit_direct_call(state, &mut unit, &instruction, method, &args, None)?;
        emit_propagation_check(state, &unit, &instruction)?;
        state.builder.build_store(out_tag, result.tag()).map_err(builder_error)?;
        state.builder.build_return(Some(&result.payload())).map_err(builder_error)?;
    }
    state.builder.position_at_end(default);
    state.builder.build_store(out_tag, tag_const(state, TAG_UNSET)).map_err(builder_error)?;
    state.builder.build_return(Some(&state.f64_type.const_float(0.0))).map_err(builder_error)?;
    Ok(Some(function))
}

/// Hashability is a class property even when a dict/set hashes the object
/// inside the C runtime. An explicit `__hash__ = None` must raise there too.
pub(crate) fn emit_object_hash_check_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    let mut classes: Vec<_> = state.classes.iter().filter_map(|(name, info)| {
        let unhashable = state.mro(name).iter().find_map(|base| {
            let own = &state.classes[base];
            if let Some(value) = own.class_consts.get("__hash__") { Some(value.is_null()) }
            else if own.methods.contains_key("__hash__") || own.properties.contains_key("__hash__")
                || own.class_globals.contains_key("__hash__") || own.unsupported.contains("__hash__") { Some(false) }
            else { None }
        }).unwrap_or(false);
        unhashable.then_some(info.index)
    }).collect();
    if classes.is_empty() { return Ok(None); }
    classes.sort_unstable();
    let function = state.module.add_function("pyib_object_hash_check_dispatch",
        state.context.void_type().fn_type(&[state.f64_type.into()], false), None);
    function.set_linkage(Linkage::Internal);
    let entry = state.context.append_basic_block(function, "entry");
    let bad = state.context.append_basic_block(function, "unhashable");
    let done = state.context.append_basic_block(function, "hashable");
    state.builder.position_at_end(entry);
    let object = function.get_nth_param(0).ok_or("hash check missing object")?.into_float_value();
    let unit = helper_unit_state(state)?;
    let class_id = emit_object_class(state, &unit, RuntimeValue::new(object, tag_const(state, TAG_OBJECT)))?;
    let cases: Vec<_> = classes.iter().map(|index| (state.i32_type.const_int(*index, false), bad)).collect();
    state.builder.build_switch(class_id, done, &cases).map_err(builder_error)?;
    state.builder.position_at_end(bad);
    if state.uses_exceptions {
        emit_raise_builtin(state, &unit, &placeholder_instruction("CALL", 0), EXC_CODE_TYPE, "unhashable type")?;
    } else {
        emit_trap(state, "pyib: unhashable type")?;
    }
    state.builder.position_at_end(done);
    state.builder.build_return(None).map_err(builder_error)?;
    Ok(Some(function))
}

/// Emit (or reuse) `pyib_object_truth_dispatch(double object) -> double`,
/// evaluating CPython's truthiness order for instances: `__bool__`, then
/// `__len__ != 0`, then `pyib_object_base_truth` (for dict/list subclasses,
/// or `1.0` otherwise).
pub(crate) fn emit_object_truth_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    if let Some(existing) = state.module.get_function("pyib_object_truth_dispatch") {
        return Ok(Some(existing));
    }
    let mut classes: Vec<(u64, Option<String>, Option<String>)> = Vec::new();
    for (index, name) in state.classes.iter().map(|(name, info)| (info.index, name.clone())) {
        if state.classes[&name].native_tuple_fields.is_some() { continue; }
        let bool_impl = state.resolve_member(&name, "__bool__", false);
        let len_impl = state.resolve_member(&name, "__len__", false);
        if bool_impl.is_some() || len_impl.is_some() {
            classes.push((index, bool_impl, len_impl));
        }
    }
    if classes.is_empty() {
        return Ok(None);
    }
    classes.sort_by_key(|(index, _, _)| *index);

    let saved_block = state.builder.get_insert_block();
    let function = state.module.add_function(
        "pyib_object_truth_dispatch",
        state.f64_type.fn_type(&[state.f64_type.into()], false),
        None,
    );
    function.set_linkage(Linkage::Internal);
    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);
    let object = function.get_nth_param(0).ok_or("object truth dispatch missing arg")?.into_float_value();
    let receiver = RuntimeValue::new(object, tag_const(state, TAG_OBJECT));
    let mut unit = helper_unit_state(state)?;
    let instruction = placeholder_instruction("CALL", 0);
    let class_id = emit_object_class(state, &unit, receiver)?;
    let default_bb = state.context.append_basic_block(function, "truth_default");
    let args = [StackValueInfo {
        runtime: receiver,
        known_string_id: None,
        known_tag: Some(TAG_OBJECT),
        known_argparser_id: None,
        known_global_name: None,
    }];
    for (index, bool_impl, len_impl) in &classes {
        let hit_bb = state.context.append_basic_block(function, "truth_hit");
        let next_bb = state.context.append_basic_block(function, "truth_next");
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                class_id,
                state.i32_type.const_int(*index, false),
                "truth_class_eq",
            )
            .map_err(builder_error)?;
        state.builder.build_conditional_branch(matches, hit_bb, next_bb).map_err(builder_error)?;
        state.builder.position_at_end(hit_bb);
        let method = bool_impl.as_deref().or(len_impl.as_deref()).unwrap();
        let result = emit_direct_call(state, &mut unit, &instruction, method, &args, None)?;
        let nonzero = state
            .builder
            .build_float_compare(
                FloatPredicate::ONE,
                result.payload(),
                state.f64_type.const_float(0.0),
                "truth_nonzero",
            )
            .map_err(builder_error)?;
        let out = state
            .builder
            .build_unsigned_int_to_float(nonzero, state.f64_type, "truth_f64")
            .map_err(builder_error)?;
        state.builder.build_return(Some(&out)).map_err(builder_error)?;
        state.builder.position_at_end(next_bb);
    }
    state.builder.build_unconditional_branch(default_bb).map_err(builder_error)?;
    state.builder.position_at_end(default_bb);
    let fallback = state
        .builder
        .build_call(state.rt.get("pyib_object_base_truth"), &[object.into()], "truth_base_fallback")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_object_base_truth returned void")?
        .into_float_value();
    state.builder.build_return(Some(&fallback)).map_err(builder_error)?;
    if let Some(block) = saved_block {
        state.builder.position_at_end(block);
    }
    Ok(Some(function))
}

/// Tuple callbacks use tuple storage and propagate exceptions before C reads
/// their payload. Missing overrides keep the generated representation/length.
pub(crate) fn emit_tuple_protocol_function<'ctx>(
    state: &mut CompilerState<'ctx>, name: &str,
) -> Result<Option<FunctionValue<'ctx>>, String> {
    let mut implementations: Vec<_> = state.classes.iter()
        .filter(|(_, info)| info.native_tuple_fields.is_some())
        .filter_map(|(class, info)| state.resolve_member(class, name, false).map(|method| (info.index, method)))
        .collect();
    if implementations.is_empty() { return Ok(None); }
    implementations.sort_by_key(|(index, _)| *index);
    let is_text = name == "__repr__" || name == "__str__";
    let fn_name = match name {
        "__repr__" => "pyib_tuple_text_dispatch",
        "__str__" => "pyib_tuple_str_dispatch",
        _ => "pyib_tuple_truth_dispatch",
    };
    let function = state.module.add_function(
        fn_name,
        state.f64_type.fn_type(&[state.f64_type.into()], false), None);
    function.set_linkage(Linkage::Internal);
    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);
    let value = function.get_nth_param(0).unwrap().into_float_value();
    let receiver = RuntimeValue::new(value, tag_const(state, TAG_TUPLE));
    let mut unit = helper_unit_state(state)?;
    let instruction = placeholder_instruction("CALL", 0);
    let class = state.builder.build_call(state.rt.get("pyib_tuple_type_id"), &[value.into()], "tuple_class")
        .map_err(builder_error)?.try_as_basic_value().basic().ok_or("tuple class returned void")?.into_int_value();
    for (index, method) in implementations {
        let hit = state.context.append_basic_block(function, "tuple_protocol_hit");
        let next = state.context.append_basic_block(function, "tuple_protocol_next");
        let matches = state.builder.build_int_compare(inkwell::IntPredicate::EQ, class,
            state.i32_type.const_int(index, false), "tuple_protocol_class").map_err(builder_error)?;
        state.builder.build_conditional_branch(matches, hit, next).map_err(builder_error)?;
        state.builder.position_at_end(hit);
        let args = [StackValueInfo { runtime: receiver, known_string_id: None, known_tag: Some(TAG_TUPLE),
            known_argparser_id: None, known_global_name: None }];
        let result = emit_direct_call(state, &mut unit, &instruction, &method, &args, None)?;
        emit_propagation_check(state, &unit, &instruction)?;
        let expected = if is_text { TAG_STRING } else { TAG_BOOL };
        let invalid = state.builder.build_int_compare(inkwell::IntPredicate::NE, result.tag(),
            tag_const(state, expected), "tuple_protocol_bad_return").map_err(builder_error)?;
        let err_msg = match name {
            "__repr__" => "__repr__ returned non-string",
            "__str__" => "__str__ returned non-string",
            _ => "__bool__ should return bool",
        };
        emit_condition_error_check(state, &unit, &instruction, invalid, EXC_CODE_TYPE, err_msg)?;
        state.builder.build_return(Some(&result.payload())).map_err(builder_error)?;
        state.builder.position_at_end(next);
    }
    let fallback = if is_text { state.f64_type.const_float(-1.0) } else {
        let length = emit_list_length(state, &unit, receiver)?;
        let nonempty = state.builder.build_int_compare(inkwell::IntPredicate::NE, length,
            state.i32_type.const_zero(), "tuple_nonempty").map_err(builder_error)?;
        state.builder.build_unsigned_int_to_float(nonempty, state.f64_type, "tuple_default_truth").map_err(builder_error)?
    };
    state.builder.build_return(Some(&fallback)).map_err(builder_error)?;
    Ok(Some(function))
}

/// `str(x)` where `x` is an instance.
///
/// Reaches the *same* dispatch function the printer was handed, looked up on
/// the module rather than rebuilt, so `str(a)` and `print(a)` cannot render an
/// instance differently. `None` when the program defines neither method, in
/// which case the caller keeps whatever it did before.
pub(crate) fn emit_dunder_str<'ctx>(
    state: &mut CompilerState<'ctx>,
    receiver: RuntimeValue<'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let Some(dispatch) = state.module.get_function("pyib_object_text_dispatch") else {
        return Ok(None);
    };
    let text = state
        .builder
        .build_call(
            dispatch,
            &[receiver.payload().into(), state.i32_type.const_zero().into()],
            "object_str",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "object text dispatch returned void".to_owned())?
        .into_float_value();
    Ok(Some(RuntimeValue::new(text, tag_const(state, TAG_STRING))))
}

/// `len(x)` where `x` is an instance: dispatch to `__len__`.
///
/// Emitted at the call site rather than registered with the runtime, because
/// nothing recurses into it — the printer walks a container's elements and the
/// comparer walks two, but neither ever needs an element's *length*.
pub(crate) fn emit_dunder_len<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    push_value(state, unit, receiver)?;
    // The receiver is an instance by construction here: `len(x)` reaches this
    // only where the lattice settled `x` as one.
    emit_method_call(state, unit, instruction, "__len__", &[], None, None)?;
    let result = pop_value(state, unit)?;
    // CPython requires `__len__` to return an int and raises otherwise; pyib has
    // no exception to raise, so the payload is taken as the length and retagged.
    Ok(RuntimeValue::new(result.payload(), tag_const(state, TAG_INT)))
}

/// Call one dunder and take its result as a string id.
///
/// Coerced through `pyib_str_of` rather than trusted: `__str__` returning a
/// non-string is a TypeError in CPython, and pyib has no exception to raise, so
/// rendering whatever came back beats reading a number as a string id.
fn emit_dunder_result<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    qualname: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    emit_dunder_result_with_tag(state, unit, instruction, qualname, receiver, TAG_OBJECT)
}

fn emit_dunder_result_with_tag<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    qualname: &str,
    receiver: RuntimeValue<'ctx>,
    self_tag: u64,
) -> Result<FloatValue<'ctx>, String> {
    let args = [StackValueInfo {
        runtime: receiver,
        known_string_id: None,
        known_tag: Some(self_tag),
        known_argparser_id: None,
        known_global_name: None,
    }];
    let result = emit_direct_call(state, unit, instruction, qualname, &args, None)?;
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_str_of"),
            &[result.payload().into(), result.tag().into()],
            "dunder_text",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_of returned void".to_owned())?
        .into_float_value())
}
