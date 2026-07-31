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

/// Call the runtime printer for one value. `repr` selects repr() semantics
/// (quoted strings), which CPython uses for container elements.
///
/// The printer itself is `runtime/print.c`. It recurses into elements at
/// runtime, which is the only way to render a nested container whose element
/// tags are runtime values -- emitting that dispatch inline would not
/// terminate.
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

/// Build a `UnitState` for emitting outside any Python code unit -- the
/// `os.environ` setup in `env_builtins.rs` is what is left needing it, now that
/// the print and equality helpers are C.
///
/// Only the list/dict/string id table pointers are real; the operand stack and
/// local slots are never used, so those get fresh throwaway allocas.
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
