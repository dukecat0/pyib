use super::*;

// Process environment: `os.environ`, `os.getenv`, and `os.path.expanduser`.
//
// `os.environ` is built as an ordinary pyib dict at startup, walking libc's
// `char **environ`. Everything a program does with it -- `[]`, `in`, `.get`,
// iteration, `len` -- then comes from the dict machinery already in place,
// rather than from a bespoke mapping protocol. The copy is a snapshot: a
// compiled program cannot see changes made to its environment afterwards, but
// nothing here can make them either.

/// Populate `os.environ`. Emitted into `main` before any module body runs, so a
/// module-level `os.environ[...]` already sees it.
pub(crate) fn emit_environ_init<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    let unit = helper_unit_state(state)?;
    let dict_id = allocate_dict(state, &unit)?;
    let dict_index = emit_id_index(state, dict_id, "env_dict_index")?;
    state
        .builder
        .build_store(state.env_dict_ptr, dict_index)
        .map_err(builder_error)?;
    let dict = RuntimeValue::new(dict_id, tag_const(state, TAG_DICT));

    let index_ptr = entry_alloca(state, state.i32_type, "environ_i")?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    // `environ` is a null-terminated array of `KEY=VALUE` strings.
    let load_entry = |state: &mut CompilerState<'ctx>| -> Result<PointerValue<'ctx>, String> {
        let base = state
            .builder
            .build_load(state.ptr_type, state.environ_ptr, "environ_base")
            .map_err(builder_error)?
            .into_pointer_value();
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "environ_index")
            .map_err(builder_error)?
            .into_int_value();
        let slot = unsafe {
            state
                .builder
                .build_in_bounds_gep(state.ptr_type, base, &[index], "environ_slot")
                .map_err(builder_error)?
        };
        Ok(state
            .builder
            .build_load(state.ptr_type, slot, "environ_entry")
            .map_err(builder_error)?
            .into_pointer_value())
    };

    emit_while_loop(
        state,
        "environ",
        |state| {
            let entry = load_entry(state)?;
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::NE,
                    state
                        .builder
                        .build_ptr_to_int(entry, state.i32_type, "environ_entry_int")
                        .map_err(builder_error)?,
                    state.i32_type.const_zero(),
                    "environ_more",
                )
                .map_err(builder_error)
        },
        |state| {
            let entry = load_entry(state)?;
            let length = state
                .builder
                .build_call(state.strlen_fn, &[entry.into()], "environ_len")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "strlen returned void".to_owned())?
                .into_int_value();

            // Split at the first '='. A malformed entry without one is skipped
            // by treating the whole string as the key with an empty value.
            let split_ptr = entry_alloca(state, state.i32_type, "environ_split")?;
            state
                .builder
                .build_store(split_ptr, state.i32_type.const_zero())
                .map_err(builder_error)?;
            emit_while_loop(
                state,
                "environ_scan",
                |state| {
                    let cursor = state
                        .builder
                        .build_load(state.i32_type, split_ptr, "scan_cursor")
                        .map_err(builder_error)?
                        .into_int_value();
                    let in_range = state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::SLT,
                            cursor,
                            length,
                            "scan_in_range",
                        )
                        .map_err(builder_error)?;
                    let byte = emit_byte_at(state, entry, cursor, "scan_byte")?;
                    let is_eq = state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::EQ,
                            byte,
                            state.context.i8_type().const_int(b'=' as u64, false),
                            "scan_is_eq",
                        )
                        .map_err(builder_error)?;
                    let not_eq = state
                        .builder
                        .build_not(is_eq, "scan_not_eq")
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_and(in_range, not_eq, "scan_continue")
                        .map_err(builder_error)
                },
                |state| {
                    let cursor = state
                        .builder
                        .build_load(state.i32_type, split_ptr, "scan_step_cursor")
                        .map_err(builder_error)?
                        .into_int_value();
                    let next = state
                        .builder
                        .build_int_add(cursor, state.i32_type.const_int(1, false), "scan_step")
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_store(split_ptr, next)
                        .map_err(builder_error)?;
                    Ok(())
                },
            )?;

            let split = state
                .builder
                .build_load(state.i32_type, split_ptr, "environ_split_load")
                .map_err(builder_error)?
                .into_int_value();
            let key = emit_substring(state, entry, state.i32_type.const_zero(), split)?;
            // Skip the '=' itself; clamp so an entry without one yields "".
            let after = state
                .builder
                .build_int_add(split, state.i32_type.const_int(1, false), "environ_after")
                .map_err(builder_error)?;
            let past_end = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SGT,
                    after,
                    length,
                    "environ_past_end",
                )
                .map_err(builder_error)?;
            let value_start = state
                .builder
                .build_select(past_end, length, after, "environ_value_start")
                .map_err(builder_error)?
                .into_int_value();
            let value_len = state
                .builder
                .build_int_sub(length, value_start, "environ_value_len")
                .map_err(builder_error)?;
            let value = emit_substring(state, entry, value_start, value_len)?;
            emit_dict_store_key(state, &unit, dict, key, value)?;

            let index = state
                .builder
                .build_load(state.i32_type, index_ptr, "environ_next_index")
                .map_err(builder_error)?
                .into_int_value();
            let next = state
                .builder
                .build_int_add(index, state.i32_type.const_int(1, false), "environ_inc")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(index_ptr, next)
                .map_err(builder_error)?;
            Ok(())
        },
    )
}

/// `os.environ` as a dict value.
pub(crate) fn emit_environ_value<'ctx>(
    state: &CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_load(state.i32_type, state.env_dict_ptr, "env_dict_id")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(id, state.f64_type, "env_dict_value")
        .map_err(builder_error)?,
        tag_const(state, TAG_DICT),
    ))
}

/// Look up `name` in the environment, returning `(found, value)`.
///
/// Reads the `os.environ` dict rather than calling `getenv` directly, so a
/// program that assigns `os.environ["X"]` sees the new value from `os.getenv`
/// and `expanduser` too -- as it would in CPython, where the assignment calls
/// `setenv`. Going to libc for the read instead would make the two disagree
/// with nothing to indicate it.
pub(crate) fn emit_getenv_raw<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    name: RuntimeValue<'ctx>,
) -> Result<(IntValue<'ctx>, RuntimeValue<'ctx>), String> {
    let dict = emit_environ_value(state)?;
    // dict table id
    let id = emit_id_index(state, dict.payload(), "getenv_dict_id")?;
    let len = emit_dict_length(state, unit, dict)?;
    let index = emit_dict_find_index(state, unit, dict.payload(), name)?;
    // A miss is reported as u32::MAX, so the bounds check must be unsigned.
    let found = state
        .builder
        .build_int_compare(inkwell::IntPredicate::ULT, index, len, "getenv_found")
        .map_err(builder_error)?;
    let safe_index = state
        .builder
        .build_select(found, index, state.i32_type.const_zero(), "getenv_safe_index")
        .map_err(builder_error)?
        .into_int_value();
    let value_ptr = emit_dict_value_ptr(state, unit, id, safe_index)?;
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "getenv_value")
        .map_err(builder_error)?
        .into_float_value();
    Ok((
        found,
        RuntimeValue::new(value, tag_const(state, TAG_STRING)),
    ))
}

/// `os.getenv(name[, default])`, returning the default (or `None`) when unset.
pub(crate) fn emit_getenv<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.is_empty() || args.len() > 2 {
        return Err(error_at(
            instruction,
            format!("os.getenv() takes one or two arguments, got {}", args.len()),
        ));
    }
    let fallback = args
        .get(1)
        .map(|arg| arg.runtime)
        .unwrap_or_else(|| none_value(state));
    let (found, value) = emit_getenv_raw(state, unit, args[0].runtime)?;
    let selected = state
        .builder
        .build_select(found, value.payload(), fallback.payload(), "getenv_select")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_select(found, value.tag(), fallback.tag(), "getenv_select_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(selected, tag))
}

/// `os.path.expanduser(path)`.
///
/// Only `~` and `~/...` are expanded, using `HOME`. CPython falls back to the
/// password database when `HOME` is unset, and resolves `~user` through it too;
/// reading `struct passwd` means depending on its layout, so instead of
/// guessing a wrong home directory those two cases exit non-zero. Everything
/// not starting with `~` is returned unchanged, as in CPython.
pub(crate) fn emit_path_expanduser<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while expanding a path".to_owned())?;
    let path = args[0].runtime;
    let idx = emit_string_index(state, path, "expand_idx")?;
    let length = emit_string_len(state, idx)?;
    let source = emit_string_ptr(state, idx)?;
    let zero = state.i32_type.const_zero();
    let one = state.i32_type.const_int(1, false);

    let result_ptr = entry_alloca(state, state.f64_type, "expand_result")?;
    state
        .builder
        .build_store(result_ptr, path.payload())
        .map_err(builder_error)?;

    let nonempty = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, length, zero, "expand_nonempty")
        .map_err(builder_error)?;
    let first = emit_byte_at(state, source, zero, "expand_first")?;
    let is_tilde_raw = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            first,
            state.context.i8_type().const_int(b'~' as u64, false),
            "expand_is_tilde",
        )
        .map_err(builder_error)?;
    let is_tilde = state
        .builder
        .build_and(nonempty, is_tilde_raw, "expand_tilde")
        .map_err(builder_error)?;

    let expand_bb = state.context.append_basic_block(function, "expand_home");
    let done_bb = state.context.append_basic_block(function, "expand_done");
    state
        .builder
        .build_conditional_branch(is_tilde, expand_bb, done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(expand_bb);
    // The tail starts at the first '/' after the tilde, or at the end.
    let tail_ptr = entry_alloca(state, state.i32_type, "expand_tail")?;
    state
        .builder
        .build_store(tail_ptr, one)
        .map_err(builder_error)?;
    emit_while_loop(
        state,
        "expand_scan",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, tail_ptr, "expand_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let in_range = state
                .builder
                .build_int_compare(inkwell::IntPredicate::SLT, cursor, length, "expand_in_range")
                .map_err(builder_error)?;
            let is_sep = emit_is_separator_at(state, path, cursor)?;
            let not_sep = state
                .builder
                .build_not(is_sep, "expand_not_sep")
                .map_err(builder_error)?;
            state
                .builder
                .build_and(in_range, not_sep, "expand_continue")
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, tail_ptr, "expand_step_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let next = state
                .builder
                .build_int_add(cursor, one, "expand_step")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tail_ptr, next)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;
    let tail_start = state
        .builder
        .build_load(state.i32_type, tail_ptr, "expand_tail_load")
        .map_err(builder_error)?
        .into_int_value();

    // Anything between the tilde and the separator names another user.
    let named_user = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, tail_start, one, "expand_named")
        .map_err(builder_error)?;
    let home_bb = state.context.append_basic_block(function, "expand_own_home");
    let unsupported_bb = state
        .context
        .append_basic_block(function, "expand_unsupported");
    state
        .builder
        .build_conditional_branch(named_user, unsupported_bb, home_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(unsupported_bb);
    state
        .builder
        .build_call(
            state.exit_fn,
            &[one.into()],
            "expand_named_user_exit",
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(home_bb);
    let home_name = runtime_string_value(state, string_id(state, "HOME")?)?;
    let (found, home) = emit_getenv_raw(state, unit, home_name)?;
    let have_home_bb = state.context.append_basic_block(function, "expand_have_home");
    let no_home_bb = state.context.append_basic_block(function, "expand_no_home");
    state
        .builder
        .build_conditional_branch(found, have_home_bb, no_home_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(no_home_bb);
    state
        .builder
        .build_call(state.exit_fn, &[one.into()], "expand_no_home_exit")
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(have_home_bb);
    // CPython strips trailing separators from the home directory before
    // appending, so `HOME=/` gives `/x` rather than `//x`.
    let home_idx = emit_string_index(state, home, "expand_home_idx")?;
    let home_len = emit_string_len(state, home_idx)?;
    let home_src = emit_string_ptr(state, home_idx)?;
    let keep_ptr = entry_alloca(state, state.i32_type, "expand_home_keep")?;
    state
        .builder
        .build_store(keep_ptr, home_len)
        .map_err(builder_error)?;
    emit_while_loop(
        state,
        "expand_home_strip",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, keep_ptr, "hstrip_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let in_range = state
                .builder
                .build_int_compare(inkwell::IntPredicate::SGT, cursor, zero, "hstrip_in_range")
                .map_err(builder_error)?;
            let probe = state
                .builder
                .build_int_sub(cursor, one, "hstrip_probe")
                .map_err(builder_error)?;
            let safe = state
                .builder
                .build_select(in_range, probe, zero, "hstrip_safe")
                .map_err(builder_error)?
                .into_int_value();
            let is_sep = emit_is_separator_at(state, home, safe)?;
            state
                .builder
                .build_and(in_range, is_sep, "hstrip_continue")
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, keep_ptr, "hstrip_step_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let next = state
                .builder
                .build_int_sub(cursor, one, "hstrip_step")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(keep_ptr, next)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;
    let keep = state
        .builder
        .build_load(state.i32_type, keep_ptr, "expand_home_keep_load")
        .map_err(builder_error)?
        .into_int_value();
    let home_head = emit_substring(state, home_src, zero, keep)?;
    let tail_len = state
        .builder
        .build_int_sub(length, tail_start, "expand_tail_len")
        .map_err(builder_error)?;
    let tail = emit_substring(state, source, tail_start, tail_len)?;
    let combined = emit_runtime_concat(state, home_head, tail)?;

    // `~` with `HOME=/` collapses to nothing, which CPython reports as "/".
    let combined_idx = emit_string_index(state, combined, "expand_combined_idx")?;
    let combined_len = emit_string_len(state, combined_idx)?;
    let blank = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLE, combined_len, zero, "expand_blank")
        .map_err(builder_error)?;
    let root = runtime_string_value(state, string_id(state, "/")?)?;
    let final_value = state
        .builder
        .build_select(blank, root.payload(), combined.payload(), "expand_final")
        .map_err(builder_error)?
        .into_float_value();
    state
        .builder
        .build_store(result_ptr, final_value)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(done_bb);
    Ok(RuntimeValue::new(
        state
        .builder
        .build_load(state.f64_type, result_ptr, "expand_result_load")
        .map_err(builder_error)?
        .into_float_value(),
        tag_const(state, TAG_STRING),
    ))
}


/// `d.get(key[, default])`: the value, or the default (`None` when omitted).
/// `d.keys()`/`d.values()`/`d.items()`: a fresh list, in insertion order --
/// `.items()` elements are `(key, value)` tuples, which existing list
/// iteration and `UNPACK_SEQUENCE` already handle, so `for k, v in d.items()`
/// and `list(d.keys())` need no special casing beyond building the list.
pub(crate) fn emit_dict_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    if name == "$merge" {
        let source = args[0].runtime;
        let status = entry_alloca(state, state.i32_type, "merge_status")?;
        let message = entry_alloca(state, state.f64_type, "merge_message")?;
        state
            .builder
            .build_call(
                state.rt.get("pyib_dict_merge"),
                &[receiver.payload().into(), source.payload().into(), source.tag().into(), status.into(), message.into()],
                "dict_merge",
            )
            .map_err(builder_error)?;
        let code = state.builder.build_load(state.i32_type, status, "merge_status_value")
            .map_err(builder_error)?.into_int_value();
        emit_negative_status_raise(state, unit, instruction, code, message, "TypeError")?;
        return push_value(state, unit, none_value(state));
    }
    // `popitem` is a plain dict method too; the rest are Counter's and
    // OrderedDict's, and `update` adds counts on a Counter.
    if state.uses_collections || name == "popitem" {
        if name == "update" && args.len() == 1 {
            crate::compiler::builtins::collections::emit_counter_aware_update(
                state, unit, instruction, receiver, args[0],
            )?;
            return push_value(state, unit, none_value(state));
        }
        if let Some(value) = crate::compiler::builtins::collections::emit_collections_method(
            state, unit, instruction, name, receiver, &args,
        )? {
            return push_value(state, unit, value);
        }
    }
    match name {
        "get" => {
            if args.is_empty() || args.len() > 2 {
                return Err(error_at(
                    instruction,
                    format!("dict.get() takes one or two arguments, got {}", args.len()),
                ));
            }
            let fallback = args
                .get(1)
                .map(|arg| arg.runtime)
                .unwrap_or_else(|| none_value(state));
            if state.uses_thread_spawn {
                let value_ptr = entry_alloca(state, state.f64_type, "get_lookup_val")?;
                let tag_ptr = entry_alloca(state, state.i32_type, "get_lookup_tag")?;
                let found_i32 = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_dict_lookup"),
                        &[
                            receiver.payload().into(),
                            args[0].runtime.payload().into(),
                            args[0].runtime.tag().into(),
                            value_ptr.into(),
                            tag_ptr.into(),
                        ],
                        "dict_lookup",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_dict_lookup returned void".to_owned())?
                    .into_int_value();
                emit_propagation_check(state, unit, instruction)?;
                let found = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        found_i32,
                        state.i32_type.const_zero(),
                        "get_found",
                    )
                    .map_err(builder_error)?;
                let value = state
                    .builder
                    .build_load(state.f64_type, value_ptr, "get_value")
                    .map_err(builder_error)?
                    .into_float_value();
                let tag = state
                    .builder
                    .build_load(state.i32_type, tag_ptr, "get_tag")
                    .map_err(builder_error)?
                    .into_int_value();
                let selected = state
                    .builder
                    .build_select(found, value, fallback.payload(), "get_select")
                    .map_err(builder_error)?
                    .into_float_value();
                let selected_tag = state
                    .builder
                    .build_select(found, tag, fallback.tag(), "get_select_tag")
                    .map_err(builder_error)?
                    .into_int_value();
                return push_value(
                    state,
                    unit,
                    RuntimeValue::new(selected, selected_tag),
                );
            }
            // dict table id
            let id = emit_id_index(state, receiver.payload(), "get_dict_id")?;
            let len = emit_dict_length(state, unit, receiver)?;
            let index = emit_dict_find_index(state, unit, receiver.payload(), args[0].runtime)?;
            // `emit_dict_find_index` reports a miss as u32::MAX, so the bounds
            // check must be unsigned -- as a signed i32 that sentinel is -1.
            let found = state
                .builder
                .build_int_compare(inkwell::IntPredicate::ULT, index, len, "get_found")
                .map_err(builder_error)?;
            let safe_index = state
                .builder
                .build_select(found, index, state.i32_type.const_zero(), "get_safe_index")
                .map_err(builder_error)?
                .into_int_value();
            let value_ptr = emit_dict_value_ptr(state, unit, id, safe_index)?;
            let tag_ptr = emit_dict_value_tag_ptr(state, unit, id, safe_index)?;
            let value = state
                .builder
                .build_load(state.f64_type, value_ptr, "get_value")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, tag_ptr, "get_tag")
                .map_err(builder_error)?
                .into_int_value();
            let selected = state
                .builder
                .build_select(found, value, fallback.payload(), "get_select")
                .map_err(builder_error)?
                .into_float_value();
            let selected_tag = state
                .builder
                .build_select(found, tag, fallback.tag(), "get_select_tag")
                .map_err(builder_error)?
                .into_int_value();
            push_value(
                state,
                unit,
                RuntimeValue::new(selected, selected_tag),
            )
        }
        "update" => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("dict.update() takes one argument, got {}", args.len()),
                ));
            }
            // `update` accepts a dict here and nothing else. CPython also takes
            // an iterable of pairs and keyword arguments; both are refused.
            // Keywords were refused upstream by `can_emit`; a non-dict argument
            // is refused here -- at compile time when its tag is known, at
            // runtime otherwise.
            if let Some(tag) = args[0].known_tag {
                if tag != TAG_DICT {
                    return Err(error_at(
                        instruction,
                        "dict.update() here takes a dict, not an iterable of pairs",
                    ));
                }
            } else {
                let function = state
                    .builder
                    .get_insert_block()
                    .and_then(|block| block.get_parent())
                    .ok_or_else(|| error_at(instruction, "no current function for dict.update"))?;
                let is_dict = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        args[0].runtime.tag(),
                        tag_const(state, TAG_DICT),
                        "update_is_dict",
                    )
                    .map_err(builder_error)?;
                let ok_bb = state.context.append_basic_block(function, "update_dict_ok");
                let bad_bb = state.context.append_basic_block(function, "update_dict_bad");
                state
                    .builder
                    .build_conditional_branch(is_dict, ok_bb, bad_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(bad_bb);
                emit_trap(state, "pyib: dict.update() here takes a dict, not an iterable of pairs")?;
                state.builder.position_at_end(ok_bb);
            }
            state
                .builder
                .build_call(
                    state.rt.get("pyib_dict_update"),
                    &[receiver.payload().into(), args[0].runtime.payload().into()],
                    "dict_update",
                )
                .map_err(builder_error)?;
            push_value(state, unit, none_value(state))
        }
        "setdefault" => {
            if args.is_empty() || args.len() > 2 {
                return Err(error_at(
                    instruction,
                    format!(
                        "dict.setdefault() takes one or two arguments, got {}",
                        args.len()
                    ),
                ));
            }
            let default = args
                .get(1)
                .map(|arg| arg.runtime)
                .unwrap_or_else(|| none_value(state));
            // `pyib_dict_setdefault` returns the payload and writes the tag
            // through an out-parameter, the same shape as `list.sum`.
            let tag_slot = entry_alloca(state, state.i32_type, "setdefault_tag")?;
            let value = state
                .builder
                .build_call(
                    state.rt.get("pyib_dict_setdefault"),
                    &[
                        receiver.payload().into(),
                        args[0].runtime.payload().into(),
                        args[0].runtime.tag().into(),
                        default.payload().into(),
                        default.tag().into(),
                        tag_slot.into(),
                    ],
                    "dict_setdefault",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_dict_setdefault returned void".to_owned())?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, tag_slot, "setdefault_tag_load")
                .map_err(builder_error)?
                .into_int_value();
            push_value(state, unit, RuntimeValue::new(value, tag))
        }
        "pop" => {
            if args.is_empty() || args.len() > 2 {
                return Err(error_at(
                    instruction,
                    format!("dict.pop() takes one or two arguments, got {}", args.len()),
                ));
            }
            if state.uses_thread_spawn {
                let value_ptr = entry_alloca(state, state.f64_type, "pop_mt_val")?;
                let tag_ptr = entry_alloca(state, state.i32_type, "pop_mt_tag")?;
                let found_i32 = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_dict_pop_key"),
                        &[
                            receiver.payload().into(),
                            args[0].runtime.payload().into(),
                            args[0].runtime.tag().into(),
                            value_ptr.into(),
                            tag_ptr.into(),
                        ],
                        "dict_pop_key",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_dict_pop_key returned void".to_owned())?
                    .into_int_value();
                emit_propagation_check(state, unit, instruction)?;
                let found = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        found_i32,
                        state.i32_type.const_zero(),
                        "pop_mt_found",
                    )
                    .map_err(builder_error)?;
                return match args.get(1) {
                    Some(default) => {
                        let value = state
                            .builder
                            .build_load(state.f64_type, value_ptr, "pop_mt_value")
                            .map_err(builder_error)?
                            .into_float_value();
                        let tag = state
                            .builder
                            .build_load(state.i32_type, tag_ptr, "pop_mt_tag_load")
                            .map_err(builder_error)?
                            .into_int_value();
                        let selected = state
                            .builder
                            .build_select(found, value, default.runtime.payload(), "pop_mt_select")
                            .map_err(builder_error)?
                            .into_float_value();
                        let selected_tag = state
                            .builder
                            .build_select(found, tag, default.runtime.tag(), "pop_mt_select_tag")
                            .map_err(builder_error)?
                            .into_int_value();
                        push_value(state, unit, RuntimeValue::new(selected, selected_tag))
                    }
                    None => {
                        let idx = state
                            .builder
                            .build_select(
                                found,
                                state.i32_type.const_zero(),
                                state.i32_type.const_int(u32::MAX as u64, false),
                                "pop_mt_idx",
                            )
                            .map_err(builder_error)?
                            .into_int_value();
                        emit_missing_key_check(state, unit, instruction, idx, args[0].runtime)?;
                        let value = state
                            .builder
                            .build_load(state.f64_type, value_ptr, "pop_mt_value")
                            .map_err(builder_error)?
                            .into_float_value();
                        let tag = state
                            .builder
                            .build_load(state.i32_type, tag_ptr, "pop_mt_tag_load")
                            .map_err(builder_error)?
                            .into_int_value();
                        push_value(state, unit, RuntimeValue::new(value, tag))
                    }
                };
            }
            // dict table id
            let id = emit_id_index(state, receiver.payload(), "pop_dict_id")?;
            let index = emit_dict_find_index(state, unit, receiver.payload(), args[0].runtime)?;
            match args.get(1) {
                Some(default) => {
                    // The miss sentinel is u32::MAX, so the found check must be
                    // unsigned -- as a signed i32 that sentinel is -1.
                    let len = emit_dict_length(state, unit, receiver)?;
                    let found = state
                        .builder
                        .build_int_compare(inkwell::IntPredicate::ULT, index, len, "pop_found")
                        .map_err(builder_error)?;
                    let function = state
                        .builder
                        .get_insert_block()
                        .and_then(|block| block.get_parent())
                        .ok_or_else(|| error_at(instruction, "no current function for dict.pop"))?;
                    let result_ptr = entry_alloca(state, state.f64_type, "pop_result")?;
                    let result_tag_ptr = entry_alloca(state, state.i32_type, "pop_result_tag")?;
                    let found_bb = state.context.append_basic_block(function, "pop_found");
                    let miss_bb = state.context.append_basic_block(function, "pop_miss");
                    let after_bb = state.context.append_basic_block(function, "pop_after");
                    state
                        .builder
                        .build_conditional_branch(found, found_bb, miss_bb)
                        .map_err(builder_error)?;

                    state.builder.position_at_end(found_bb);
                    let value_ptr = emit_dict_value_ptr(state, unit, id, index)?;
                    let tag_ptr = emit_dict_value_tag_ptr(state, unit, id, index)?;
                    let value = state
                        .builder
                        .build_load(state.f64_type, value_ptr, "pop_value")
                        .map_err(builder_error)?
                        .into_float_value();
                    let tag = state
                        .builder
                        .build_load(state.i32_type, tag_ptr, "pop_tag")
                        .map_err(builder_error)?
                        .into_int_value();
                    state
                        .builder
                        .build_store(result_ptr, value)
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_store(result_tag_ptr, tag)
                        .map_err(builder_error)?;
                    // Only the found branch removes the entry.
                    state
                        .builder
                        .build_call(
                            state.rt.get("pyib_dict_remove_at"),
                            &[receiver.payload().into(), index.into()],
                            "dict_pop_remove",
                        )
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_unconditional_branch(after_bb)
                        .map_err(builder_error)?;

                    state.builder.position_at_end(miss_bb);
                    state
                        .builder
                        .build_store(result_ptr, default.runtime.payload())
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_store(result_tag_ptr, default.runtime.tag())
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_unconditional_branch(after_bb)
                        .map_err(builder_error)?;

                    state.builder.position_at_end(after_bb);
                    let result = state
                        .builder
                        .build_load(state.f64_type, result_ptr, "pop_result_load")
                        .map_err(builder_error)?
                        .into_float_value();
                    let result_tag = state
                        .builder
                        .build_load(state.i32_type, result_tag_ptr, "pop_result_tag_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    push_value(state, unit, RuntimeValue::new(result, result_tag))
                }
                None => {
                    // A miss without a default raises KeyError (or traps). The
                    // check leaves the builder at the ok block with `index`
                    // valid, just like `emit_dict_load_key`.
                    emit_missing_key_check(state, unit, instruction, index, args[0].runtime)?;
                    let value_ptr = emit_dict_value_ptr(state, unit, id, index)?;
                    let tag_ptr = emit_dict_value_tag_ptr(state, unit, id, index)?;
                    let value = state
                        .builder
                        .build_load(state.f64_type, value_ptr, "pop_value")
                        .map_err(builder_error)?
                        .into_float_value();
                    let tag = state
                        .builder
                        .build_load(state.i32_type, tag_ptr, "pop_tag")
                        .map_err(builder_error)?
                        .into_int_value();
                    state
                        .builder
                        .build_call(
                            state.rt.get("pyib_dict_remove_at"),
                            &[receiver.payload().into(), index.into()],
                            "dict_pop_remove",
                        )
                        .map_err(builder_error)?;
                    push_value(state, unit, RuntimeValue::new(value, tag))
                }
            }
        }
        "keys" | "values" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("dict.{name}() takes no arguments, got {}", args.len()),
                ));
            }
            let result = emit_dict_keys_or_values(state, unit, receiver, name == "keys")?;
            push_value(state, unit, result)
        }
        "items" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("dict.items() takes no arguments, got {}", args.len()),
                ));
            }
            let result = emit_dict_items(state, unit, receiver)?;
            push_value(state, unit, result)
        }
        // A shallow copy that keeps a defaultdict's, Counter's or
        // OrderedDict's kind; `clear()` empties in place.
        "copy" | "clear" => {
            if !args.is_empty() {
                return Err(error_at(instruction, format!("dict.{name}() takes no arguments, got {}", args.len())));
            }
            if name == "clear" {
                state.builder.build_call(state.rt.get("pyib_dict_clear"), &[receiver.payload().into()], "")
                    .map_err(builder_error)?;
                return push_value(state, unit, none_value(state));
            }
            let copy = state.builder.build_call(state.rt.get("pyib_dict_copy"), &[receiver.payload().into()], "dict_copy")
                .map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or("pyib_dict_copy returned void")?.into_float_value();
            push_value(state, unit, RuntimeValue::new(copy, tag_const(state, TAG_DICT)))
        }
        _ => Err(error_at(
            instruction,
            format!("dict.{name}() is not supported by native lowering"),
        )),
    }
}
