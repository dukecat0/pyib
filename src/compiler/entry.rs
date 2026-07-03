pub fn compile_units_to_llvm_ir(units: &[CodeUnit], _script_path: &Path) -> Result<String, String> {
    let context = Context::create();
    let module = context.create_module("pyib");
    let builder = context.create_builder();
    let f64_type = context.f64_type();
    let i32_type = context.i32_type();
    let ptr_type = context.ptr_type(AddressSpace::default());
    let stack_type = f64_type.array_type(STACK_DEPTH);
    let tag_stack_type = i32_type.array_type(STACK_DEPTH);
    let list_ptrs_type = ptr_type.array_type(MAX_LISTS);
    let list_lengths_type = i32_type.array_type(MAX_LISTS);
    let dict_ptrs_type = ptr_type.array_type(MAX_DICTS);
    let dict_lengths_type = i32_type.array_type(MAX_DICTS);

    let floor_fn = module.add_function(
        "llvm.floor.f64",
        f64_type.fn_type(&[f64_type.into()], false),
        None,
    );
    let printf_fn = module.add_function("printf", i32_type.fn_type(&[ptr_type.into()], true), None);
    let malloc_fn = module.add_function(
        "malloc",
        ptr_type.fn_type(&[i32_type.into()], false),
        None,
    );
    let realloc_fn = module.add_function(
        "realloc",
        ptr_type.fn_type(&[ptr_type.into(), i32_type.into()], false),
        None,
    );
    let free_fn = module.add_function(
        "free",
        context.void_type().fn_type(&[ptr_type.into()], false),
        None,
    );
    let exit_fn = module.add_function(
        "exit",
        context.void_type().fn_type(&[i32_type.into()], false),
        None,
    );
    let (string_ids, string_values) = collect_string_constants(units);

    let function_names: HashSet<String> = units
        .iter()
        .filter(|unit| unit.name != "<module>")
        .map(|unit| unit.name.clone())
        .collect();

    let mut functions = HashMap::new();
    for unit in units {
        let function_name = if unit.name == "<module>" {
            "py_main".to_owned()
        } else {
            format!("py_fn_{}", sanitize_ident(&unit.name))
        };
        let params = vec![f64_type.into(); unit.arg_count];
        let function = module.add_function(&function_name, f64_type.fn_type(&params, false), None);
        functions.insert(unit.name.clone(), function);
    }

    if !functions.contains_key("<module>") {
        let function = module.add_function("py_main", f64_type.fn_type(&[], false), None);
        functions.insert("<module>".to_owned(), function);
    }

    let function_return_tags = infer_function_return_tags(units);
    let unit_specializations = analyze_units(units, &function_names, &function_return_tags);

    let mut state = CompilerState {
        context: &context,
        module,
        builder,
        f64_type,
        i32_type,
        stack_type,
        tag_stack_type,
        ptr_type,
        list_ptrs_type,
        list_lengths_type,
        dict_ptrs_type,
        dict_lengths_type,
        floor_fn,
        printf_fn,
        malloc_fn,
        realloc_fn,
        free_fn,
        exit_fn,
        functions,
        function_names,
        function_return_tags,
        string_ids,
        string_values,
    };

    for unit in units {
        let spec = unit_specializations
            .get(&unit.name)
            .cloned()
            .unwrap_or_default();
        emit_code_unit(&mut state, unit, spec)?;
    }

    let main_fn = state
        .module
        .add_function("main", state.i32_type.fn_type(&[], false), None);
    let entry = state.context.append_basic_block(main_fn, "entry");
    state.builder.position_at_end(entry);
    let py_main = *state
        .functions
        .get("<module>")
        .ok_or_else(|| "missing <module> function".to_owned())?;
    state
        .builder
        .build_call(py_main, &[], "py_main_ret")
        .map_err(builder_error)?;
    state
        .builder
        .build_return(Some(&state.i32_type.const_zero()))
        .map_err(builder_error)?;

    state
        .module
        .verify()
        .map_err(|msg| format!("LLVM verification failed: {msg}"))?;
    Ok(state.module.print_to_string().to_string())
}

fn emit_code_unit<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &CodeUnit,
    spec: SpecializationInfo,
) -> Result<(), String> {
    validate_supported_unit(unit)?;

    let function = *state
        .functions
        .get(&unit.name)
        .ok_or_else(|| format!("missing function for code unit {}", unit.name))?;

    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);

    let stack_ptr = state
        .builder
        .build_alloca(state.stack_type, "stack")
        .map_err(builder_error)?;
    let tag_stack_ptr = state
        .builder
        .build_alloca(state.tag_stack_type, "stack_tags")
        .map_err(builder_error)?;
    let sp_ptr = state
        .builder
        .build_alloca(state.i32_type, "sp")
        .map_err(builder_error)?;
    let list_value_ptrs_ptr = state
        .builder
        .build_alloca(state.list_ptrs_type, "list_value_ptrs")
        .map_err(builder_error)?;
    let list_tag_ptrs_ptr = state
        .builder
        .build_alloca(state.list_ptrs_type, "list_tag_ptrs")
        .map_err(builder_error)?;
    let list_lengths_ptr = state
        .builder
        .build_alloca(state.list_lengths_type, "list_lengths")
        .map_err(builder_error)?;
    let list_capacities_ptr = state
        .builder
        .build_alloca(state.list_lengths_type, "list_capacities")
        .map_err(builder_error)?;
    let next_list_id_ptr = state
        .builder
        .build_alloca(state.i32_type, "next_list_id")
        .map_err(builder_error)?;
    let dict_key_values_ptr = state
        .builder
        .build_alloca(state.dict_ptrs_type, "dict_key_values")
        .map_err(builder_error)?;
    let dict_key_tags_ptr = state
        .builder
        .build_alloca(state.dict_ptrs_type, "dict_key_tags")
        .map_err(builder_error)?;
    let dict_values_ptr = state
        .builder
        .build_alloca(state.dict_ptrs_type, "dict_values")
        .map_err(builder_error)?;
    let dict_value_tags_ptr = state
        .builder
        .build_alloca(state.dict_ptrs_type, "dict_value_tags")
        .map_err(builder_error)?;
    let dict_lengths_ptr = state
        .builder
        .build_alloca(state.dict_lengths_type, "dict_lengths")
        .map_err(builder_error)?;
    let dict_capacities_ptr = state
        .builder
        .build_alloca(state.dict_lengths_type, "dict_capacities")
        .map_err(builder_error)?;
    let next_dict_id_ptr = state
        .builder
        .build_alloca(state.i32_type, "next_dict_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(sp_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(next_list_id_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(next_dict_id_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    let mut local_reprs = HashMap::new();
    for name in collect_variable_names(unit) {
        let ident = sanitize_ident(&name);
        if spec.number_locals.contains(&name) {
            let value = state
                .builder
                .build_alloca(state.f64_type, &format!("{ident}_num"))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(value, state.f64_type.const_float(0.0))
                .map_err(builder_error)?;
            local_reprs.insert(name, LocalRepr::Number { value });
        } else {
            let value = state
                .builder
                .build_alloca(state.f64_type, &format!("{ident}_ptr"))
                .map_err(builder_error)?;
            let tag = state
                .builder
                .build_alloca(state.i32_type, &format!("{ident}_tag_ptr"))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(value, state.f64_type.const_float(0.0))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag, tag_const(state, TAG_NUMBER))
                .map_err(builder_error)?;
            local_reprs.insert(name, LocalRepr::Tagged { value, tag });
        }
    }

    let fast_names = collect_fast_index_names(unit);
    for (index, arg) in function.get_param_iter().enumerate() {
        if let Some(name) = fast_names.get(&index) {
            if let Some(repr) = local_reprs.get(name) {
                match repr {
                    LocalRepr::Number { value } => {
                        state
                            .builder
                            .build_store(*value, arg.into_float_value())
                            .map_err(builder_error)?;
                    }
                    LocalRepr::Tagged { value, tag } => {
                        state
                            .builder
                            .build_store(*value, arg.into_float_value())
                            .map_err(builder_error)?;
                        state
                            .builder
                            .build_store(*tag, tag_const(state, TAG_NUMBER))
                            .map_err(builder_error)?;
                    }
                }
            }
        }
    }

    if unit.instructions.is_empty() {
        let empty_unit = UnitState {
            stack_ptr,
            tag_stack_ptr,
            sp_ptr,
            local_reprs,
            list_value_ptrs_ptr,
            list_tag_ptrs_ptr,
            list_lengths_ptr,
            list_capacities_ptr,
            next_list_id_ptr,
            dict_key_values_ptr,
            dict_key_tags_ptr,
            dict_values_ptr,
            dict_value_tags_ptr,
            dict_lengths_ptr,
            dict_capacities_ptr,
            next_dict_id_ptr,
            known_string_locals: HashMap::new(),
            known_tag_locals: HashMap::new(),
            call_targets: Vec::new(),
            blocks: Vec::new(),
            offset_to_block: HashMap::new(),
            get_iter_to_for_iter: HashMap::new(),
            iterators: HashMap::new(),
            known_string_stack: Vec::new(),
            known_tag_stack: Vec::new(),
            range_for_iters: spec.range_for_iters.clone(),
        };
        emit_unit_return(state, &empty_unit, state.f64_type.const_float(0.0))?;
        return Ok(());
    }

    let leaders = build_cfg_leaders(&unit.instructions);
    let blocks = split_blocks(&unit.instructions, &leaders);
    let mut llvm_blocks = Vec::with_capacity(blocks.len());
    let mut offset_to_block = HashMap::new();
    for block in &blocks {
        let offset = block
            .first()
            .map(|instruction| instruction.offset)
            .unwrap_or(0);
        let bb = state
            .context
            .append_basic_block(function, &format!("b{offset}"));
        llvm_blocks.push(bb);
        offset_to_block.entry(offset).or_insert(bb);
    }

    let first_offset = unit
        .instructions
        .first()
        .map(|instruction| instruction.offset)
        .ok_or_else(|| format!("code unit {} has no instructions", unit.name))?;
    let first_bb = *offset_to_block
        .get(&first_offset)
        .ok_or_else(|| format!("missing first basic block for offset {first_offset}"))?;
    state
        .builder
        .build_unconditional_branch(first_bb)
        .map_err(builder_error)?;

    let mut unit_state = UnitState {
        stack_ptr,
        tag_stack_ptr,
        sp_ptr,
        local_reprs,
        list_value_ptrs_ptr,
        list_tag_ptrs_ptr,
        list_lengths_ptr,
        list_capacities_ptr,
        next_list_id_ptr,
        dict_key_values_ptr,
        dict_key_tags_ptr,
        dict_values_ptr,
        dict_value_tags_ptr,
        dict_lengths_ptr,
        dict_capacities_ptr,
        next_dict_id_ptr,
        known_string_locals: HashMap::new(),
        known_tag_locals: HashMap::new(),
        call_targets: Vec::new(),
        blocks: llvm_blocks,
        offset_to_block,
        get_iter_to_for_iter: collect_get_iter_successors(&unit.instructions),
        iterators: HashMap::new(),
        known_string_stack: Vec::new(),
        known_tag_stack: Vec::new(),
        range_for_iters: spec.range_for_iters,
    };

    for (block_index, block) in blocks.iter().enumerate() {
        let bb = unit_state.blocks[block_index];
        let next_bb = unit_state.blocks.get(block_index + 1).copied();
        state.builder.position_at_end(bb);

        for instruction in block {
            if block_has_terminator(state) {
                break;
            }
            emit_instruction(state, &mut unit_state, instruction, next_bb)?;
        }

        if !block_has_terminator(state) {
            if let Some(next_bb) = next_bb {
                state
                    .builder
                    .build_unconditional_branch(next_bb)
                    .map_err(builder_error)?;
            } else {
                emit_unit_return(state, &unit_state, state.f64_type.const_float(0.0))?;
            }
        }
    }

    Ok(())
}
