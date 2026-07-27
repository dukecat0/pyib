use super::*;

/// `argparse.ArgumentParser()` — creates a new argument parser.
///
/// The parser is identified at compile time by an integer id that indexes
/// `state.argparse_defs`.  At runtime it is just a TAG_ARGPARSER float.
pub(crate) fn emit_argparser_create<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state.next_argparse_id;
    state.next_argparse_id += 1;
    while state.argparse_defs.len() <= id {
        state.argparse_defs.push(Vec::new());
    }
    Ok(RuntimeValue {
        value: state.f64_type.const_float(id as f64),
        tag: tag_const(state, TAG_ARGPARSER),
    })
}

/// `parser.add_argument(name, ...)` — register argument names.
///
/// Names starting with `-` are flags; others are positional.  All names must be
/// compile-time string constants (literal strings in the source).
pub(crate) fn emit_argparser_add_argument<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    parser_id: usize,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.is_empty() {
        return Err(error_at(
            instruction,
            "add_argument() requires at least one argument",
        ));
    }
    if parser_id >= state.argparse_defs.len() {
        return Err(error_at(instruction, "argparser: unknown parser"));
    }
    for arg in args {
        let name_id = arg.known_string_id.ok_or_else(|| {
            error_at(
                instruction,
                "add_argument() names must be string constants",
            )
        })?;
        let name = &state.string_values[name_id];
        let kind = if name.starts_with('-') { b'f' } else { b'p' };
        state.argparse_defs[parser_id].push(ArgparserDef { name_id, kind });
    }
    Ok(none_value(state))
}

/// `parser.parse_args(args_list)` — parse an explicit argument list and return
/// a tuple of values in registration order.
///
/// Flags (names starting with `-`) are matched against the input; a
/// double-dash flag consumes the next element as its value, while a
/// single-dash flag is treated as a boolean store_true.  Positional
/// arguments are filled in order from non-flag elements.
pub(crate) fn emit_argparser_parse_args<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    parser_id: usize,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.len() != 1 {
        return Err(error_at(
            instruction,
            "parse_args() takes exactly one argument (the args list)",
        ));
    }
    if parser_id >= state.argparse_defs.len() {
        return Err(error_at(instruction, "argparser: unknown parser"));
    }
    // Copy needed data out of the borrow before any mutable calls on state.
    let defs_len = state.argparse_defs[parser_id].len();
    if defs_len == 0 {
        return Err(error_at(
            instruction,
            "parse_args() called on a parser with no arguments",
        ));
    }
    let num_positionals = state.argparse_defs[parser_id]
        .iter()
        .filter(|d| d.kind == b'p')
        .count();
    let optional_indices: Vec<(usize, usize)> = state.argparse_defs[parser_id]
        .iter()
        .enumerate()
        .filter(|(_, d)| d.kind == b'f')
        .map(|(i, d)| (i, d.name_id))
        .collect();

    let input_list = args[0].runtime;

    // Build the result tuple (TAG_TUPLE), one slot per registered argument,
    // initialised to None.
    let result = allocate_list(state, unit)?;
    let result_rv = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(result, state.f64_type, "argparse_result_id")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_TUPLE),
    };
    let none = none_value(state);
    for _ in 0..defs_len {
        emit_list_append_value(state, unit, result_rv, none)?;
    }

    let input_len = emit_list_length(state, unit, input_list)?;

    let one = state.i32_type.const_int(1, false);
    let two = state.i32_type.const_int(2, false);

    // Positional-fill pointer: tracks the next positional slot in the result.
    let pos_ptr = state
        .builder
        .build_alloca(state.i32_type, "argparse_pos")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(pos_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    // Loop index.
    let idx_ptr = state
        .builder
        .build_alloca(state.i32_type, "argparse_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(idx_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    let function = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "argparse: no current block".to_owned())?
        .get_parent()
        .ok_or_else(|| "argparse: no parent function".to_owned())?;

    let cond_bb = state.context.append_basic_block(function, "ap_cond");
    let body_bb = state.context.append_basic_block(function, "ap_body");
    let flag_entry_bb = state
        .context
        .append_basic_block(function, "ap_flag_entry");
    let no_match_bb = state
        .context
        .append_basic_block(function, "ap_no_match");
    let pos_bb = state.context.append_basic_block(function, "ap_pos");
    let after_bb = state
        .context
        .append_basic_block(function, "ap_after");

    // ── Entry → cond ─────────────────────────────────────────────
    state
        .builder
        .build_unconditional_branch(cond_bb)
        .map_err(builder_error)?;

    // ── cond ──────────────────────────────────────────────────────
    state.builder.position_at_end(cond_bb);
    let idx = state
        .builder
        .build_load(state.i32_type, idx_ptr, "ap_idx")
        .map_err(builder_error)?
        .into_int_value();
    let keep = state
        .builder
        .build_int_compare(inkwell::IntPredicate::ULT, idx, input_len, "ap_keep")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(keep, body_bb, after_bb)
        .map_err(builder_error)?;

    // ── body ──────────────────────────────────────────────────────
    state.builder.position_at_end(body_bb);
    let element = emit_list_load_index(state, unit, input_list, idx)?;
    // Check first byte == '-'
    let is_flag = emit_is_byte_at(
        state,
        element,
        state.i32_type.const_zero(),
        b'-',
        "ap_is_flag",
    )?;
    state
        .builder
        .build_conditional_branch(is_flag, flag_entry_bb, pos_bb)
        .map_err(builder_error)?;

    // ── flag matching chain ───────────────────────────────────────

    if optional_indices.is_empty() {
        state.builder.position_at_end(flag_entry_bb);
        state
            .builder
            .build_unconditional_branch(no_match_bb)
            .map_err(builder_error)?;
    } else {
        state.builder.position_at_end(flag_entry_bb);
    }

    for (fi, &(def_idx, name_id)) in optional_indices.iter().enumerate() {
        let check_bb = state
            .context
            .append_basic_block(function, &format!("ap_fc_{fi}"));
        let match_bb = state
            .context
            .append_basic_block(function, &format!("ap_fm_{fi}"));
        let next_bb = if fi + 1 < optional_indices.len() {
            state
                .context
                .append_basic_block(function, &format!("ap_fn_{fi}"))
        } else {
            no_match_bb
        };

        // Branch from previous block to this check.
        // For fi == 0, previous is flag_entry_bb (which has no terminator
        // because we positioned at it above and the branch was added before
        // the loop). For fi > 0, previous is the previous iteration's next_bb
        // (which has no terminator).
        state
            .builder
            .build_unconditional_branch(check_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(check_bb);

        // Compare element against flag name.
        let name_f64 = state.f64_type.const_float(name_id as f64);
        let eq = state
            .builder
            .build_call(
                state.string_eq_fn,
                &[element.value.into(), name_f64.into()],
                &format!("ap_eq_{fi}"),
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_string_eq returned void".to_owned())?
            .into_int_value();
        let matched = eq;
        state
            .builder
            .build_conditional_branch(matched, match_bb, next_bb)
            .map_err(builder_error)?;

        // ── match: store value at result[def_idx] ─────────────────
        state.builder.position_at_end(match_bb);
        let name_text = &state.string_values[name_id];
        let is_single_dash = name_text.len() == 2 && name_text.starts_with('-');
        if is_single_dash {
            // store_true: write True (1.0)
            let true_val = RuntimeValue {
                value: state.f64_type.const_float(1.0),
                tag: tag_const(state, TAG_BOOL),
            };
            let ri = state.i32_type.const_int(def_idx as u64, false);
            emit_list_store_index(state, unit, result_rv, ri, true_val)?;
            let next = state
                .builder
                .build_int_add(idx, one, "ap_skip1")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(idx_ptr, next)
                .map_err(builder_error)?;
        } else {
            // double-dash: consume next element as value.
            let value_pos = state
                .builder
                .build_int_add(idx, one, "ap_value_pos")
                .map_err(builder_error)?;
            let safe = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::ULT,
                    value_pos,
                    input_len,
                    "ap_safe",
                )
                .map_err(builder_error)?;
            let value_idx = state
                .builder
                .build_select(safe, value_pos, idx, "ap_vidx")
                .map_err(builder_error)?
                .into_int_value();
            let value = emit_list_load_index(state, unit, input_list, value_idx)?;
            let ri = state.i32_type.const_int(def_idx as u64, false);
            emit_list_store_index(state, unit, result_rv, ri, value)?;
            // Skip past both the flag and its value.
            let next_pos = state
                .builder
                .build_int_add(idx, two, "ap_next_pos")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(idx_ptr, next_pos)
                .map_err(builder_error)?;
        }
        state
            .builder
            .build_unconditional_branch(cond_bb)
            .map_err(builder_error)?;

        // After match_bb (which has a terminator), the builder is left at
        // match_bb.  We reposition to next_bb so the next iteration's
        // unconditional branch targets a block without a terminator.
        state.builder.position_at_end(next_bb);
    }

    // ── no_match: advance idx by 1 (unknown flag) ─────────────────
    state.builder.position_at_end(no_match_bb);
    let next_nomatch = state
        .builder
        .build_int_add(idx, one, "ap_nomatch")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(idx_ptr, next_nomatch)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(cond_bb)
        .map_err(builder_error)?;

    // ── positional handling ───────────────────────────────────────
    state.builder.position_at_end(pos_bb);
    let pos = state
        .builder
        .build_load(state.i32_type, pos_ptr, "ap_pos_val")
        .map_err(builder_error)?
        .into_int_value();
    let within = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::ULT,
            pos,
            state
                .i32_type
                .const_int(num_positionals as u64, false),
            "ap_pos_within",
        )
        .map_err(builder_error)?;
    // Store element at result[pos] using the runtime position counter.
    // The list was pre-sized, so this is safe.
    emit_list_store_index(state, unit, result_rv, pos, element)?;
    // Advance positional pointer (only if within bounds, but storing
    // beyond the list length would be a bug in user code).
    let new_pos = state
        .builder
        .build_int_add(pos, one, "ap_new_pos")
        .map_err(builder_error)?;
    let store_pos = state
        .builder
        .build_select(within, new_pos, pos, "ap_store_pos")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_store(pos_ptr, store_pos)
        .map_err(builder_error)?;
    // Advance loop index.
    let next_pos = state
        .builder
        .build_int_add(idx, one, "ap_next_pos_idx")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(idx_ptr, next_pos)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(cond_bb)
        .map_err(builder_error)?;

    // ── after loop ────────────────────────────────────────────────
    state.builder.position_at_end(after_bb);
    Ok(result_rv)
}
