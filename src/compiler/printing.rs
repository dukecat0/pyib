fn emit_print_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current basic block while printing".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function while printing".to_owned())?;
    let bool_bb = state.context.append_basic_block(function, "print_bool");
    let string_bb = state.context.append_basic_block(function, "print_string");
    let list_bb = state.context.append_basic_block(function, "print_list");
    let tuple_bb = state.context.append_basic_block(function, "print_tuple");
    let dict_bb = state.context.append_basic_block(function, "print_dict");
    let none_bb = state.context.append_basic_block(function, "print_none");
    let number_bb = state.context.append_basic_block(function, "print_number");
    let after_bb = state.context.append_basic_block(function, "print_after");

    let is_bool = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_BOOL),
            "is_bool",
        )
        .map_err(builder_error)?;
    let dispatch_non_bool = state
        .context
        .append_basic_block(function, "print_dispatch_non_bool");
    state
        .builder
        .build_conditional_branch(is_bool, bool_bb, dispatch_non_bool)
        .map_err(builder_error)?;

    state.builder.position_at_end(dispatch_non_bool);
    let is_list = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_LIST),
            "is_list",
        )
        .map_err(builder_error)?;
    let dispatch_non_list = state
        .context
        .append_basic_block(function, "print_dispatch_non_list");
    state
        .builder
        .build_conditional_branch(is_list, list_bb, dispatch_non_list)
        .map_err(builder_error)?;

    state.builder.position_at_end(dispatch_non_list);
    let is_tuple = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_TUPLE),
            "is_tuple",
        )
        .map_err(builder_error)?;
    let dispatch_non_tuple = state
        .context
        .append_basic_block(function, "print_dispatch_non_tuple");
    state
        .builder
        .build_conditional_branch(is_tuple, tuple_bb, dispatch_non_tuple)
        .map_err(builder_error)?;

    state.builder.position_at_end(dispatch_non_tuple);
    let is_dict = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_DICT),
            "is_dict",
        )
        .map_err(builder_error)?;
    let dispatch_non_dict = state
        .context
        .append_basic_block(function, "print_dispatch_non_dict");
    state
        .builder
        .build_conditional_branch(is_dict, dict_bb, dispatch_non_dict)
        .map_err(builder_error)?;

    state.builder.position_at_end(dispatch_non_dict);
    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_STRING),
            "is_string",
        )
        .map_err(builder_error)?;
    let dispatch_non_string = state
        .context
        .append_basic_block(function, "print_dispatch_non_string");
    state
        .builder
        .build_conditional_branch(is_string, string_bb, dispatch_non_string)
        .map_err(builder_error)?;

    state.builder.position_at_end(dispatch_non_string);
    let is_none = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_NONE),
            "is_none",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_none, none_bb, number_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bool_bb);
    let is_true = state
        .builder
        .build_float_compare(
            FloatPredicate::ONE,
            value.value,
            state.f64_type.const_float(0.0),
            "bool_true",
        )
        .map_err(builder_error)?;
    let true_bb = state.context.append_basic_block(function, "print_true");
    let false_bb = state.context.append_basic_block(function, "print_false");
    state
        .builder
        .build_conditional_branch(is_true, true_bb, false_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(true_bb);
    let true_text = state
        .builder
        .build_global_string_ptr("True\n", "true_text")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[true_text.as_pointer_value().into()],
            "print_true_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(false_bb);
    let false_text = state
        .builder
        .build_global_string_ptr("False\n", "false_text")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[false_text.as_pointer_value().into()],
            "print_false_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    emit_print_string_value(state, value.value, after_bb)?;

    state.builder.position_at_end(list_bb);
    emit_print_sequence_value(state, unit, value, after_bb, false)?;

    state.builder.position_at_end(tuple_bb);
    emit_print_sequence_value(state, unit, value, after_bb, true)?;

    state.builder.position_at_end(dict_bb);
    emit_print_dict_value(state, unit, value, after_bb)?;

    state.builder.position_at_end(none_bb);
    let none_text = state
        .builder
        .build_global_string_ptr("None\n", "none_text")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[none_text.as_pointer_value().into()],
            "print_none_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(number_bb);
    let fmt = state
        .builder
        .build_global_string_ptr("%.15g\n", "fmt_print")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[fmt.as_pointer_value().into(), value.value.into()],
            "print_number_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let _ = unit;
    Ok(())
}

fn emit_print_dict_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let open = state
        .builder
        .build_global_string_ptr("{", "dict_open")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(state.printf_fn, &[open.as_pointer_value().into()], "print_dict_open")
        .map_err(builder_error)?;
    let length = emit_dict_length(state, unit, dict)?;
    let id = float_to_i32(state, dict.value, "print_dict_id")?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "print_dict_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "print_dict", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "print_dict_index")
            .map_err(builder_error)?
            .into_int_value();
        let is_first = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                index,
                state.i32_type.const_zero(),
                "print_dict_is_first",
            )
            .map_err(builder_error)?;
        let current_block = state
            .builder
            .get_insert_block()
            .ok_or_else(|| "missing current block while printing dict".to_owned())?;
        let function = current_block
            .get_parent()
            .ok_or_else(|| "missing function while printing dict".to_owned())?;
        let comma_bb = state.context.append_basic_block(function, "print_dict_comma");
        let value_bb = state.context.append_basic_block(function, "print_dict_value");
        state
            .builder
            .build_conditional_branch(is_first, value_bb, comma_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(comma_bb);
        let comma = state
            .builder
            .build_global_string_ptr(", ", "dict_comma")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[comma.as_pointer_value().into()],
                "print_dict_comma_call",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(value_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(value_bb);
        let key = RuntimeValue {
            value: state
                .builder
                .build_load(
                    state.f64_type,
                    emit_dict_key_value_ptr(state, unit, id, index)?,
                    "print_dict_key",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_key_tag_ptr(state, unit, id, index)?,
                    "print_dict_key_tag",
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
                    "print_dict_value",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_value_tag_ptr(state, unit, id, index)?,
                    "print_dict_value_tag",
                )
                .map_err(builder_error)?
                .into_int_value(),
        };
        emit_print_inline_value(state, unit, key)?;
        let colon = state
            .builder
            .build_global_string_ptr(": ", "dict_colon")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(state.printf_fn, &[colon.as_pointer_value().into()], "print_dict_colon")
            .map_err(builder_error)?;
        emit_print_inline_value(state, unit, value)
    })?;
    let close = state
        .builder
        .build_global_string_ptr("}\n", "dict_close")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[close.as_pointer_value().into()],
            "print_dict_close",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_print_sequence_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
    as_tuple: bool,
) -> Result<(), String> {
    let open = state
        .builder
        .build_global_string_ptr(if as_tuple { "(" } else { "[" }, "seq_open")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(state.printf_fn, &[open.as_pointer_value().into()], "print_list_open")
        .map_err(builder_error)?;
    let length = emit_list_length(state, unit, list)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "print_list_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "print_list", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "print_list_index")
            .map_err(builder_error)?
            .into_int_value();
        let is_first = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                index,
                state.i32_type.const_zero(),
                "print_list_is_first",
            )
            .map_err(builder_error)?;
        let current_block = state
            .builder
            .get_insert_block()
            .ok_or_else(|| "missing current block while printing list".to_owned())?;
        let function = current_block
            .get_parent()
            .ok_or_else(|| "missing function while printing list".to_owned())?;
        let comma_bb = state.context.append_basic_block(function, "print_list_comma");
        let value_bb = state.context.append_basic_block(function, "print_list_value");
        state
            .builder
            .build_conditional_branch(is_first, value_bb, comma_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(comma_bb);
        let comma = state
            .builder
            .build_global_string_ptr(", ", "list_comma")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[comma.as_pointer_value().into()],
                "print_list_comma_call",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(value_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(value_bb);
        let item = emit_list_load_index(state, unit, list, index)?;
        emit_print_inline_value(state, unit, item)
    })?;
    if as_tuple {
        // CPython renders single-element tuples with a trailing comma: (1,)
        let current_block = state
            .builder
            .get_insert_block()
            .ok_or_else(|| "missing current block while printing tuple".to_owned())?;
        let function = current_block
            .get_parent()
            .ok_or_else(|| "missing function while printing tuple".to_owned())?;
        let comma_bb = state
            .context
            .append_basic_block(function, "print_tuple_single_comma");
        let close_bb = state.context.append_basic_block(function, "print_tuple_close");
        let is_single = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                length,
                state.i32_type.const_int(1, false),
                "print_tuple_is_single",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(is_single, comma_bb, close_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(comma_bb);
        let comma = state
            .builder
            .build_global_string_ptr(",", "tuple_single_comma")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[comma.as_pointer_value().into()],
                "print_tuple_single_comma_call",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(close_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(close_bb);
    }
    let close = state
        .builder
        .build_global_string_ptr(if as_tuple { ")\n" } else { "]\n" }, "seq_close")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[close.as_pointer_value().into()],
            "print_seq_close",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_print_inline_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let fmt = state
        .builder
        .build_global_string_ptr("%.15g", "fmt_print_inline")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[fmt.as_pointer_value().into(), value.value.into()],
            "print_inline_number_call",
        )
        .map_err(builder_error)?;
    Ok(())
}

fn emit_print_string_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: FloatValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    // Look the string's buffer up in the heap table and print it followed by a
    // newline. Using "%s\n" (rather than the buffer as the format string) is
    // also safe for text that contains '%'.
    let id = state
        .builder
        .build_float_to_unsigned_int(value, state.i32_type, "string_id")
        .map_err(builder_error)?;
    let ptr = emit_string_ptr(state, id)?;
    let fmt = state
        .builder
        .build_global_string_ptr("%s\n", "print_string_fmt")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[fmt.as_pointer_value().into(), ptr.into()],
            "print_string_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_string_concat<'ctx>(
    state: &CompilerState<'ctx>,
    lhs: StackValueInfo<'ctx>,
    rhs: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(lhs_id) = lhs
        .known_string_id
        .or_else(|| const_string_id(state, lhs.runtime.value))
    else {
        return Err("left string operand must be a known string constant".to_owned());
    };
    let Some(rhs_id) = rhs
        .known_string_id
        .or_else(|| const_string_id(state, rhs.runtime.value))
    else {
        return Err("right string operand must be a known string constant".to_owned());
    };
    let combined = format!(
        "{}{}",
        state.string_values[lhs_id], state.string_values[rhs_id]
    );
    runtime_string_value(state, string_id(state, &combined)?)
}

fn emit_percent_string_format<'ctx>(
    state: &mut CompilerState<'ctx>,
    template: StackValueInfo<'ctx>,
    arg: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(template_id) = template
        .known_string_id
        .or_else(|| const_string_id(state, template.runtime.value))
    else {
        return Err("format template must be a known string constant".to_owned());
    };
    if let Some(arg_id) = arg
        .known_string_id
        .or_else(|| const_string_id(state, arg.runtime.value))
    {
        let rendered = state.string_values[template_id].replace("%s", &state.string_values[arg_id]);
        return runtime_string_value(state, string_id(state, &rendered)?);
    }
    // The argument is only known at runtime; substitute on the heap.
    let template_text = state.string_values[template_id].clone();
    emit_format_substitute(state, &template_text, "%s", arg)
}

fn emit_string_format<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    template: StackValueInfo<'ctx>,
    arg: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(template_id) = template
        .known_string_id
        .or_else(|| const_string_id(state, template.runtime.value))
    else {
        return Err(error_at(
            instruction,
            "format template must be a known string constant",
        ));
    };
    if let Some(arg_id) = arg
        .known_string_id
        .or_else(|| const_string_id(state, arg.runtime.value))
    {
        let rendered =
            state.string_values[template_id].replacen("{}", &state.string_values[arg_id], 1);
        return runtime_string_value(state, string_id(state, &rendered)?);
    }
    // The argument is only known at runtime; substitute on the heap.
    let template_text = state.string_values[template_id].clone();
    emit_format_substitute(state, &template_text, "{}", arg)
}

fn push_string_id<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    id: usize,
) -> Result<(), String> {
    push_value(state, unit, runtime_string_value(state, id)?)
}

fn runtime_string_value<'ctx>(
    state: &CompilerState<'ctx>,
    id: usize,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue {
        value: state.f64_type.const_float(id as f64),
        tag: tag_const(state, TAG_STRING),
    })
}

fn string_id(state: &CompilerState<'_>, value: &str) -> Result<usize, String> {
    state
        .string_ids
        .get(value)
        .copied()
        .ok_or_else(|| format!("string value '{value}' is missing from string table"))
}

fn const_string_id(state: &CompilerState<'_>, value: FloatValue<'_>) -> Option<usize> {
    let (raw, _) = value.get_constant()?;
    if raw < 0.0 || raw.fract() != 0.0 {
        return None;
    }
    let id = raw as usize;
    (id < state.string_values.len()).then_some(id)
}

fn is_const_string_tag(_state: &CompilerState<'_>, tag: IntValue<'_>) -> bool {
    tag.get_zero_extended_constant() == Some(TAG_STRING)
}
