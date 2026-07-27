use super::*;

/// Emit a `print(...)` call: values separated by a single space, one trailing
/// newline, matching CPython's default `sep=' '` / `end='\n'`.
pub(crate) fn emit_print_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<(), String> {
    for (index, arg) in args.iter().enumerate() {
        if index > 0 {
            let space = state
                .builder
                .build_global_string_ptr(" ", "print_sep")
                .map_err(builder_error)?;
            state
                .builder
                .build_call(
                    state.printf_fn,
                    &[space.as_pointer_value().into()],
                    "print_sep_call",
                )
                .map_err(builder_error)?;
        }
        // Top level uses str() semantics, so strings print unquoted (repr = 0).
        emit_print_value_call(state, arg.runtime, false)?;
    }
    let newline = state
        .builder
        .build_global_string_ptr("\n", "print_end")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[newline.as_pointer_value().into()],
            "print_end_call",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// Call the recursive runtime printer for one value. `repr` selects repr()
/// semantics (quoted strings), which CPython uses for container elements.
pub(crate) fn emit_print_value_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    repr: bool,
) -> Result<(), String> {
    state
        .builder
        .build_call(
            state.print_value_fn,
            &[
                value.value.into(),
                value.tag.into(),
                state.i32_type.const_int(repr as u64, false).into(),
            ],
            "print_value_call",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// Build a `UnitState` for use inside a runtime helper function
/// (`pyib_print_value`, `pyib_deep_equal`). These only touch the list/dict/string
/// id tables (module globals); the operand stack and local slots are never used,
/// so those get fresh throwaway allocas.
pub(crate) fn helper_unit_state<'ctx>(state: &CompilerState<'ctx>) -> Result<UnitState<'ctx>, String> {
    Ok(UnitState {
        stack_ptr: state
            .builder
            .build_alloca(state.stack_type, "print_stack")
            .map_err(builder_error)?,
        tag_stack_ptr: state
            .builder
            .build_alloca(state.tag_stack_type, "print_stack_tags")
            .map_err(builder_error)?,
        sp_ptr: state
            .builder
            .build_alloca(state.i32_type, "print_sp")
            .map_err(builder_error)?,
        local_reprs: HashMap::new(),
        list_value_ptrs_ptr: state.list_value_ptrs_ptr,
        list_tag_ptrs_ptr: state.list_tag_ptrs_ptr,
        list_lengths_ptr: state.list_lengths_ptr,
        list_capacities_ptr: state.list_capacities_ptr,
        next_list_id_ptr: state.next_list_id_ptr,
        list_table_capacity_ptr: state.list_table_capacity_ptr,
        dict_key_values_ptr: state.dict_key_values_ptr,
        dict_key_tags_ptr: state.dict_key_tags_ptr,
        dict_values_ptr: state.dict_values_ptr,
        dict_value_tags_ptr: state.dict_value_tags_ptr,
        dict_lengths_ptr: state.dict_lengths_ptr,
        dict_capacities_ptr: state.dict_capacities_ptr,
        next_dict_id_ptr: state.next_dict_id_ptr,
        dict_table_capacity_ptr: state.dict_table_capacity_ptr,
        object_class_ptr: state.object_class_ptr,
        object_attrs_ptr: state.object_attrs_ptr,
        next_object_id_ptr: state.next_object_id_ptr,
        object_table_capacity_ptr: state.object_table_capacity_ptr,
        gen_frame: None,
        unit_name: String::new(),
        is_module_body: false,
        module: "__main__".to_owned(),
        known_string_locals: HashMap::new(),
        known_tag_locals: HashMap::new(),
        known_argparser_id_locals: HashMap::new(),
        call_targets: Vec::new(),
        pending_kw_names: None,
        blocks: Vec::new(),
        offset_to_block: HashMap::new(),
        iter_successors: HashMap::new(),
        iterators: HashMap::new(),
        known_string_stack: Vec::new(),
        known_tag_stack: Vec::new(),
        known_argparser_id_stack: Vec::new(),
        range_for_iters: HashSet::new(),
        slice_slots: HashMap::new(),
        next_slice_id: 0,
        none_stack: Vec::new(),
        known_slice_stack: Vec::new(),
        range_args: None,
        cleanup_runtime_on_return: false,
        exc_table: Vec::new(),
        exc_landing_pads: HashMap::new(),
        exc_handler_info: HashMap::new(),
    })
}

/// Emit the body of `pyib_print_value(value, tag, repr)`. Prints one value with
/// no trailing newline, recursing into container elements at runtime.
pub(crate) fn emit_print_value_function<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    let function = state.print_value_fn;
    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);

    let value = RuntimeValue {
        value: function
            .get_nth_param(0)
            .ok_or_else(|| "print helper is missing its value parameter".to_owned())?
            .into_float_value(),
        tag: function
            .get_nth_param(1)
            .ok_or_else(|| "print helper is missing its tag parameter".to_owned())?
            .into_int_value(),
    };
    let repr = function
        .get_nth_param(2)
        .ok_or_else(|| "print helper is missing its repr parameter".to_owned())?
        .into_int_value();

    let unit = helper_unit_state(state)?;
    // Every branch below terminates by jumping here, which returns.
    let after_bb = state.context.append_basic_block(function, "print_ret");

    emit_print_dispatch(state, &unit, function, value, repr, after_bb)?;

    state.builder.position_at_end(after_bb);
    state.builder.build_return(None).map_err(builder_error)?;
    Ok(())
}

pub(crate) fn emit_print_dispatch<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    function: FunctionValue<'ctx>,
    value: RuntimeValue<'ctx>,
    repr: IntValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let bool_bb = state.context.append_basic_block(function, "print_bool");
    let string_bb = state.context.append_basic_block(function, "print_string");
    let number_bb = state.context.append_basic_block(function, "print_number");
    let none_bb = state.context.append_basic_block(function, "print_none");
    let path_bb = state.context.append_basic_block(function, "print_path");
    // Lists and tuples share the list id tables, and dicts the dict tables. When
    // the program never builds them the tables are dummy globals, so route those
    // tags at number (they can never occur) rather than emitting loads of a dummy.
    let list_bb = state
        .uses_list
        .then(|| state.context.append_basic_block(function, "print_list"));
    let tuple_bb = state
        .uses_list
        .then(|| state.context.append_basic_block(function, "print_tuple"));
    let dict_bb = state
        .uses_dict
        .then(|| state.context.append_basic_block(function, "print_dict"));
    // Only reachable in a program that has exceptions at all, and its args
    // tuple needs the list tables -- which `uses_exceptions` also turns on.
    let exception_bb = state
        .uses_exceptions
        .then(|| state.context.append_basic_block(function, "print_exception"));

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
    for (tag, target, label) in [
        (TAG_NONE, Some(none_bb), "none"),
        (TAG_PATH, Some(path_bb), "path"),
        (TAG_LIST, list_bb, "list"),
        (TAG_TUPLE, tuple_bb, "tuple"),
        (TAG_DICT, dict_bb, "dict"),
        (TAG_EXCEPTION, exception_bb, "exception"),
    ] {
        let Some(target) = target else { continue };
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                value.tag,
                tag_const(state, tag),
                &format!("is_{label}"),
            )
            .map_err(builder_error)?;
        let next = state
            .context
            .append_basic_block(function, &format!("print_dispatch_non_{label}"));
        state
            .builder
            .build_conditional_branch(matches, target, next)
            .map_err(builder_error)?;
        state.builder.position_at_end(next);
    }

    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_STRING),
            "is_string",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, string_bb, number_bb)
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
        .build_global_string_ptr("True", "true_text")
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
        .build_global_string_ptr("False", "false_text")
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

    state.builder.position_at_end(none_bb);
    let none_text = state
        .builder
        .build_global_string_ptr("None", "none_text")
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

    // `print(Path("/a"))` shows `/a`, but inside a container CPython uses repr:
    // `[PosixPath('/a')]`. The wrapper is emitted around the ordinary string
    // printer, which already handles the quoting.
    state.builder.position_at_end(path_bb);
    let wants_repr = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            repr,
            state.i32_type.const_zero(),
            "path_wants_repr",
        )
        .map_err(builder_error)?;
    let path_open_bb = state.context.append_basic_block(function, "print_path_open");
    let path_text_bb = state.context.append_basic_block(function, "print_path_text");
    let path_tail_bb = state.context.append_basic_block(function, "print_path_tail");
    let path_close_bb = state.context.append_basic_block(function, "print_path_close");
    state
        .builder
        .build_conditional_branch(wants_repr, path_open_bb, path_text_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(path_open_bb);
    let open_text = state
        .builder
        .build_global_string_ptr("PosixPath(", "path_open")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[open_text.as_pointer_value().into()],
            "print_path_open_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(path_text_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(path_text_bb);
    emit_print_string_value(state, function, value.value, repr, path_tail_bb)?;

    state.builder.position_at_end(path_tail_bb);
    state
        .builder
        .build_conditional_branch(wants_repr, path_close_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(path_close_bb);
    let close_text = state
        .builder
        .build_global_string_ptr(")", "path_close")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[close_text.as_pointer_value().into()],
            "print_path_close_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    emit_print_string_value(state, function, value.value, repr, after_bb)?;

    if let Some(list_bb) = list_bb {
        state.builder.position_at_end(list_bb);
        emit_print_sequence_value(state, unit, value, after_bb, false)?;
    }

    if let Some(tuple_bb) = tuple_bb {
        state.builder.position_at_end(tuple_bb);
        emit_print_sequence_value(state, unit, value, after_bb, true)?;
    }

    if let Some(dict_bb) = dict_bb {
        state.builder.position_at_end(dict_bb);
        emit_print_dict_value(state, unit, value, after_bb)?;
    }

    if let Some(exception_bb) = exception_bb {
        state.builder.position_at_end(exception_bb);
        emit_print_exception_value(state, unit, function, value, repr, after_bb)?;
    }

    state.builder.position_at_end(number_bb);
    let fmt = state
        .builder
        .build_global_string_ptr("%.15g", "fmt_print")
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

    Ok(())
}

pub(crate) fn emit_print_dict_value<'ctx>(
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
        emit_print_element_value(state, key)?;
        let colon = state
            .builder
            .build_global_string_ptr(": ", "dict_colon")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(state.printf_fn, &[colon.as_pointer_value().into()], "print_dict_colon")
            .map_err(builder_error)?;
        emit_print_element_value(state, value)
    })?;
    let close = state
        .builder
        .build_global_string_ptr("}", "dict_close")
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

pub(crate) fn emit_print_sequence_value<'ctx>(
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
        emit_print_element_value(state, item)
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
        .build_global_string_ptr(if as_tuple { ")" } else { "]" }, "seq_close")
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

/// Print an exception instance. `str()` shows the message CPython would --
/// nothing for no arguments, the single argument for one, and the args tuple
/// for several -- while `repr()` (used for container elements) shows
/// `ClassName(args...)`.
pub(crate) fn emit_print_exception_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    function: FunctionValue<'ctx>,
    value: RuntimeValue<'ctx>,
    repr: IntValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, value.value, "print_exc_id")?;
    let code = emit_exc_field(state, state.exc_codes_ptr, id, "print_exc_code")?;
    let message = emit_exc_field(state, state.exc_messages_ptr, id, "print_exc_message")?;
    let args_id = emit_exc_field(state, state.exc_args_ptr, id, "print_exc_args")?;
    let args = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(args_id, state.f64_type, "print_exc_args_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_TUPLE),
    };
    let arg_count = emit_list_length(state, unit, args)?;

    let repr_bb = state.context.append_basic_block(function, "print_exc_repr");
    let str_bb = state.context.append_basic_block(function, "print_exc_str");
    let use_repr = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            repr,
            state.i32_type.const_zero(),
            "print_exc_use_repr",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(use_repr, repr_bb, str_bb)
        .map_err(builder_error)?;

    // repr(): `ValueError('boom')`, `ValueError()`, `ValueError('a', 'b')`.
    state.builder.position_at_end(repr_bb);
    let args_bb = state.context.append_basic_block(function, "print_exc_repr_args");
    emit_print_exception_name(state, function, code, args_bb)?;
    state.builder.position_at_end(args_bb);
    let open = state
        .builder
        .build_global_string_ptr("(", "exc_repr_open")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[open.as_pointer_value().into()],
            "print_exc_open",
        )
        .map_err(builder_error)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "print_exc_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "print_exc_args", index_ptr, arg_count, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "print_exc_index")
            .map_err(builder_error)?
            .into_int_value();
        let is_first = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                index,
                state.i32_type.const_zero(),
                "print_exc_is_first",
            )
            .map_err(builder_error)?;
        let function = state
            .builder
            .get_insert_block()
            .and_then(|block| block.get_parent())
            .ok_or_else(|| "missing function while printing exception args".to_owned())?;
        let comma_bb = state.context.append_basic_block(function, "print_exc_comma");
        let item_bb = state.context.append_basic_block(function, "print_exc_item");
        state
            .builder
            .build_conditional_branch(is_first, item_bb, comma_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(comma_bb);
        let comma = state
            .builder
            .build_global_string_ptr(", ", "exc_repr_comma")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[comma.as_pointer_value().into()],
                "print_exc_comma_call",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(item_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(item_bb);
        let item = emit_list_load_index(state, unit, args, index)?;
        emit_print_element_value(state, item)
    })?;
    let close = state
        .builder
        .build_global_string_ptr(")", "exc_repr_close")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[close.as_pointer_value().into()],
            "print_exc_close",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    // str(): several arguments render as the args tuple, `(1, 2)`; otherwise
    // the message rendered when the instance was built.
    state.builder.position_at_end(str_bb);
    let tuple_bb = state.context.append_basic_block(function, "print_exc_tuple");
    let message_bb = state
        .context
        .append_basic_block(function, "print_exc_message");
    let many_args = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::UGT,
            arg_count,
            state.i32_type.const_int(1, false),
            "print_exc_many_args",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(many_args, tuple_bb, message_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(tuple_bb);
    emit_print_sequence_value(state, unit, args, after_bb, true)?;

    state.builder.position_at_end(message_bb);
    let message_f64 = state
        .builder
        .build_unsigned_int_to_float(message, state.f64_type, "print_exc_message_f64")
        .map_err(builder_error)?;
    emit_print_string_value(
        state,
        function,
        message_f64,
        state.i32_type.const_zero(),
        after_bb,
    )
}

/// Print the class name for an exception code. The names are compile-time
/// constants, so this is a switch over the code with one global per class.
fn emit_print_exception_name<'ctx>(
    state: &mut CompilerState<'ctx>,
    function: FunctionValue<'ctx>,
    code: IntValue<'ctx>,
    continue_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let mut cases = Vec::new();
    for value in 1..state.exc_classes.len() as u64 {
        let name = state.exc_classes.name(value).to_owned();
        let case_bb = state.context.append_basic_block(function, "print_exc_name");
        cases.push((state.i32_type.const_int(value, false), case_bb, name));
    }
    let default_bb = state
        .context
        .append_basic_block(function, "print_exc_name_default");
    let switch_cases: Vec<_> = cases.iter().map(|(value, bb, _)| (*value, *bb)).collect();
    state
        .builder
        .build_switch(code, default_bb, &switch_cases)
        .map_err(builder_error)?;
    for (case_bb, name) in cases
        .into_iter()
        .map(|(_, bb, name)| (bb, name))
        .chain(std::iter::once((default_bb, "BaseException".to_owned())))
    {
        state.builder.position_at_end(case_bb);
        let text = state
            .builder
            .build_global_string_ptr(&name, "exc_name_text")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[text.as_pointer_value().into()],
                "print_exc_name_call",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(continue_bb)
            .map_err(builder_error)?;
    }
    Ok(())
}

/// Print one container element. CPython renders elements with `repr()`, so this
/// recurses into the runtime printer with `repr = 1` — which is also what lets
/// containers nest arbitrarily deep (`[[1, 2]]`) with a finite amount of IR.
pub(crate) fn emit_print_element_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    emit_print_value_call(state, value, true)
}

pub(crate) fn emit_print_string_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    function: FunctionValue<'ctx>,
    value: FloatValue<'ctx>,
    repr: IntValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    // Look the string's buffer up in the heap table. Passing the buffer as a
    // "%s" argument (rather than as the format string) keeps text containing
    // '%' safe. Under repr() semantics the text is single-quoted, matching how
    // CPython renders strings inside containers.
    let id = state
        .builder
        .build_float_to_unsigned_int(value, state.i32_type, "string_id")
        .map_err(builder_error)?;
    let ptr = emit_string_ptr(state, id)?;

    let quoted_bb = state
        .context
        .append_basic_block(function, "print_string_quoted");
    let plain_bb = state
        .context
        .append_basic_block(function, "print_string_plain");
    let use_repr = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            repr,
            state.i32_type.const_zero(),
            "print_string_use_repr",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(use_repr, quoted_bb, plain_bb)
        .map_err(builder_error)?;

    for (bb, template, name) in [
        (quoted_bb, "'%s'", "print_string_quoted_fmt"),
        (plain_bb, "%s", "print_string_plain_fmt"),
    ] {
        state.builder.position_at_end(bb);
        let fmt = state
            .builder
            .build_global_string_ptr(template, name)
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
    }
    Ok(())
}

/// Id of the interned constant for an already-computed fold result, or `None`
/// when that exact string was never collected into the table.
///
/// `collect_string_constants` scans the constant pool before any unit is
/// compiled, and `emit_string_table_init` freezes the table at that size, so a
/// fold is only legal for combinations it already reserved. It cannot see every
/// string a fold can produce -- a `None` substitution, for instance, renders via
/// the reserved "None" constant and yields a combination that appears nowhere in
/// the pool. Callers must fall back to building the string on the heap.
pub(crate) fn interned_fold_id(state: &CompilerState<'_>, combined: &str) -> Option<usize> {
    state.string_ids.get(combined).copied()
}

/// The constant string a `lhs + rhs` fold would produce, when both sides are
/// compile-time constants.
pub(crate) fn const_concat_text(
    state: &CompilerState<'_>,
    lhs: StackValueInfo<'_>,
    rhs: StackValueInfo<'_>,
) -> Option<String> {
    let lhs_id = lhs
        .known_string_id
        .or_else(|| const_string_id(state, lhs.runtime.value))?;
    let rhs_id = rhs
        .known_string_id
        .or_else(|| const_string_id(state, rhs.runtime.value))?;
    Some(format!(
        "{}{}",
        state.string_values[lhs_id], state.string_values[rhs_id]
    ))
}

pub(crate) fn emit_percent_string_format<'ctx>(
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

pub(crate) fn emit_string_format<'ctx>(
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

pub(crate) fn push_string_id<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    id: usize,
) -> Result<(), String> {
    push_value(state, unit, runtime_string_value(state, id)?)
}

pub(crate) fn runtime_string_value<'ctx>(
    state: &CompilerState<'ctx>,
    id: usize,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue {
        value: state.f64_type.const_float(id as f64),
        tag: tag_const(state, TAG_STRING),
    })
}

pub(crate) fn string_id(state: &CompilerState<'_>, value: &str) -> Result<usize, String> {
    state
        .string_ids
        .get(value)
        .copied()
        .ok_or_else(|| format!("string value '{value}' is missing from string table"))
}

pub(crate) fn const_string_id(state: &CompilerState<'_>, value: FloatValue<'_>) -> Option<usize> {
    let (raw, _) = value.get_constant()?;
    if raw < 0.0 || raw.fract() != 0.0 {
        return None;
    }
    let id = raw as usize;
    (id < state.string_values.len()).then_some(id)
}

pub(crate) fn is_const_string_tag(_state: &CompilerState<'_>, tag: IntValue<'_>) -> bool {
    tag.get_zero_extended_constant() == Some(TAG_STRING)
}
