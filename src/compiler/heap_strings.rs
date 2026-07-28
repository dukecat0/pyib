use super::*;

// Heap-backed runtime strings.
//
// Every string value is `TAG_STRING` with its `value` slot holding an integer id
// into a pair of module-global tables:
//   * `pyib_string_ptrs`    - `char**`, each entry a NUL-terminated byte buffer
//   * `pyib_string_lengths` - `i32*`, the character count of each string
//
// Compile-time string constants occupy ids `0..num_string_constants` and are
// preloaded at program start (their buffers point at static globals). Values
// produced at runtime (`str(n)`, concatenation, f-strings) allocate a fresh
// buffer with `malloc` and are appended with ids `>= num_string_constants`; the
// tables grow via `realloc`, mirroring the list/dict id tables. Strings are
// immutable, so buffers are never mutated in place and are intentionally leaked
// (the process is short-lived).

/// Emit the body of `pyib_string_eq(lhs_id, rhs_id) -> i1`: content equality
/// for two string ids.
///
/// Ids are not canonical -- the same text can be interned as a constant *and*
/// built again on the heap -- so identical ids imply equality but differing ids
/// do not imply inequality. Compare lengths first (cheap, and rules out most
/// pairs), then the bytes.
pub(crate) fn emit_string_eq_function<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    let function = state.string_eq_fn;
    let entry_bb = state.context.append_basic_block(function, "entry");
    let check_len_bb = state.context.append_basic_block(function, "check_len");
    let compare_bb = state.context.append_basic_block(function, "compare");
    let done_bb = state.context.append_basic_block(function, "done");

    state.builder.position_at_end(entry_bb);
    let lhs = function
        .get_nth_param(0)
        .ok_or_else(|| "pyib_string_eq missing lhs parameter".to_owned())?
        .into_float_value();
    let rhs = function
        .get_nth_param(1)
        .ok_or_else(|| "pyib_string_eq missing rhs parameter".to_owned())?
        .into_float_value();
    let result_ptr = state
        .builder
        .build_alloca(state.context.bool_type(), "str_eq_result")
        .map_err(builder_error)?;
    // Same id: trivially equal, and skips the table loads.
    let same_id = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, lhs, rhs, "str_eq_same_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_int(1, false))
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(same_id, done_bb, check_len_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(check_len_bb);
    let lhs_idx = state
        .builder
        .build_float_to_unsigned_int(lhs, state.i32_type, "str_eq_lhs_idx")
        .map_err(builder_error)?;
    let rhs_idx = state
        .builder
        .build_float_to_unsigned_int(rhs, state.i32_type, "str_eq_rhs_idx")
        .map_err(builder_error)?;
    let lhs_len = emit_string_len(state, lhs_idx)?;
    let rhs_len = emit_string_len(state, rhs_idx)?;
    let len_eq = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs_len,
            rhs_len,
            "str_eq_len_eq",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(len_eq, compare_bb, done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(compare_bb);
    let lhs_ptr = emit_string_ptr(state, lhs_idx)?;
    let rhs_ptr = emit_string_ptr(state, rhs_idx)?;
    let cmp = state
        .builder
        .build_call(
            state.memcmp_fn,
            &[lhs_ptr.into(), rhs_ptr.into(), lhs_len.into()],
            "str_eq_memcmp",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "memcmp returned void".to_owned())?
        .into_int_value();
    let bytes_eq = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            cmp,
            state.i32_type.const_zero(),
            "str_eq_bytes_eq",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, bytes_eq)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(done_bb);
    let result = state
        .builder
        .build_load(state.context.bool_type(), result_ptr, "str_eq_load")
        .map_err(builder_error)?;
    state
        .builder
        .build_return(Some(&result))
        .map_err(builder_error)?;
    Ok(())
}

/// Emit the body of `pyib_string_cmp(lhs_id, rhs_id) -> i32`: Python's
/// lexicographic string ordering.
///
/// Compare the shared prefix with `memcmp`; if it is identical, the shorter
/// string sorts first (`"ab" < "abc"`). Bytes are compared unsigned, so this is
/// only correct for ASCII -- consistent with the byte-based `len()`.
pub(crate) fn emit_string_cmp_function<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    let function = state.string_cmp_fn;
    let entry_bb = state.context.append_basic_block(function, "entry");
    let by_length_bb = state.context.append_basic_block(function, "by_length");
    let done_bb = state.context.append_basic_block(function, "done");

    state.builder.position_at_end(entry_bb);
    let lhs = function
        .get_nth_param(0)
        .ok_or_else(|| "pyib_string_cmp missing lhs parameter".to_owned())?
        .into_float_value();
    let rhs = function
        .get_nth_param(1)
        .ok_or_else(|| "pyib_string_cmp missing rhs parameter".to_owned())?
        .into_float_value();
    let result_ptr = state
        .builder
        .build_alloca(state.i32_type, "str_cmp_result")
        .map_err(builder_error)?;
    let lhs_idx = state
        .builder
        .build_float_to_unsigned_int(lhs, state.i32_type, "str_cmp_lhs_idx")
        .map_err(builder_error)?;
    let rhs_idx = state
        .builder
        .build_float_to_unsigned_int(rhs, state.i32_type, "str_cmp_rhs_idx")
        .map_err(builder_error)?;
    let lhs_len = emit_string_len(state, lhs_idx)?;
    let rhs_len = emit_string_len(state, rhs_idx)?;
    let lhs_shorter = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::ULT,
            lhs_len,
            rhs_len,
            "str_cmp_lhs_shorter",
        )
        .map_err(builder_error)?;
    let min_len = state
        .builder
        .build_select(lhs_shorter, lhs_len, rhs_len, "str_cmp_min_len")
        .map_err(builder_error)?
        .into_int_value();
    let lhs_ptr = emit_string_ptr(state, lhs_idx)?;
    let rhs_ptr = emit_string_ptr(state, rhs_idx)?;
    let prefix = state
        .builder
        .build_call(
            state.memcmp_fn,
            &[lhs_ptr.into(), rhs_ptr.into(), min_len.into()],
            "str_cmp_memcmp",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "memcmp returned void".to_owned())?
        .into_int_value();
    state
        .builder
        .build_store(result_ptr, prefix)
        .map_err(builder_error)?;
    let prefix_equal = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            prefix,
            state.i32_type.const_zero(),
            "str_cmp_prefix_equal",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(prefix_equal, by_length_bb, done_bb)
        .map_err(builder_error)?;

    // Shared prefix is identical, so the shorter string sorts first.
    state.builder.position_at_end(by_length_bb);
    let len_diff = state
        .builder
        .build_int_sub(lhs_len, rhs_len, "str_cmp_len_diff")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, len_diff)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(done_bb);
    let result = state
        .builder
        .build_load(state.i32_type, result_ptr, "str_cmp_load")
        .map_err(builder_error)?;
    state
        .builder
        .build_return(Some(&result))
        .map_err(builder_error)?;
    Ok(())
}

/// Populate the string table with the compile-time constants. Emitted once at
/// the start of `main`, before `py_main` runs.
pub(crate) fn emit_string_table_init<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    let count = state.num_string_constants;
    if count == 0 {
        // No constants: the tables stay null with capacity 0 and grow lazily.
        return Ok(());
    }
    let capacity = state.i32_type.const_int(count as u64, false);
    let ptrs = emit_malloc(
        state,
        state.i32_type.const_int(count as u64 * 8, false),
        "string_ptrs_alloc",
    )?;
    let lengths = emit_malloc(
        state,
        state.i32_type.const_int(count as u64 * 4, false),
        "string_lengths_alloc",
    )?;
    state
        .builder
        .build_store(state.string_ptrs_ptr, ptrs)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.string_lengths_ptr, lengths)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.string_table_capacity_ptr, capacity)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.next_string_id_ptr, capacity)
        .map_err(builder_error)?;

    let string_values = state.string_values.clone();
    for (index, text) in string_values.iter().enumerate() {
        let global = state
            .builder
            .build_global_string_ptr(text, &format!("str_data_{index}"))
            .map_err(builder_error)?
            .as_pointer_value();
        let idx = state.i32_type.const_int(index as u64, false);
        let ptr_slot = unsafe {
            state
                .builder
                .build_in_bounds_gep(state.ptr_type, ptrs, &[idx], "string_init_ptr_slot")
                .map_err(builder_error)?
        };
        state
            .builder
            .build_store(ptr_slot, global)
            .map_err(builder_error)?;
        let len_slot = unsafe {
            state
                .builder
                .build_in_bounds_gep(state.i32_type, lengths, &[idx], "string_init_len_slot")
                .map_err(builder_error)?
        };
        state
            .builder
            .build_store(
                len_slot,
                state.i32_type.const_int(text.chars().count() as u64, false),
            )
            .map_err(builder_error)?;
    }
    Ok(())
}

/// Load the byte-buffer pointer for string `id`.
pub(crate) fn emit_string_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let base = state
        .builder
        .build_load(state.ptr_type, state.string_ptrs_ptr, "string_ptrs_base")
        .map_err(builder_error)?
        .into_pointer_value();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.ptr_type, base, &[id], "string_ptr_slot")
            .map_err(builder_error)?
    };
    Ok(state
        .builder
        .build_load(state.ptr_type, slot, "string_ptr")
        .map_err(builder_error)?
        .into_pointer_value())
}

/// Load the character length of string `id`.
pub(crate) fn emit_string_len<'ctx>(
    state: &CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let base = state
        .builder
        .build_load(state.ptr_type, state.string_lengths_ptr, "string_lengths_base")
        .map_err(builder_error)?
        .into_pointer_value();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.i32_type, base, &[id], "string_len_slot")
            .map_err(builder_error)?
    };
    Ok(state
        .builder
        .build_load(state.i32_type, slot, "string_len")
        .map_err(builder_error)?
        .into_int_value())
}

/// Append a freshly built buffer to the string table, returning the new id as a
/// float (ready to store in a `TAG_STRING` value slot).
pub(crate) fn emit_register_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    buffer: PointerValue<'ctx>,
    length: IntValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let id = state
        .builder
        .build_load(state.i32_type, state.next_string_id_ptr, "new_string_id")
        .map_err(builder_error)?
        .into_int_value();
    emit_grow_id_table(
        state,
        id,
        state.string_table_capacity_ptr,
        &[state.string_ptrs_ptr],
        &[state.string_lengths_ptr],
        INITIAL_STRING_TABLE_CAPACITY,
        "string",
    )?;
    let ptr_base = state
        .builder
        .build_load(state.ptr_type, state.string_ptrs_ptr, "string_ptrs_store_base")
        .map_err(builder_error)?
        .into_pointer_value();
    let ptr_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.ptr_type, ptr_base, &[id], "string_store_ptr_slot")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(ptr_slot, buffer)
        .map_err(builder_error)?;
    let len_base = state
        .builder
        .build_load(state.ptr_type, state.string_lengths_ptr, "string_lengths_store_base")
        .map_err(builder_error)?
        .into_pointer_value();
    let len_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.i32_type, len_base, &[id], "string_store_len_slot")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(len_slot, length)
        .map_err(builder_error)?;
    let next = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "next_string_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.next_string_id_ptr, next)
        .map_err(builder_error)?;
    state
        .builder
        .build_unsigned_int_to_float(id, state.f64_type, "new_string_id_f64")
        .map_err(builder_error)
}

/// Format a numeric value as a decimal string (matching `print`'s `%.15g`).
pub(crate) fn emit_number_to_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let buffer = emit_malloc(state, state.i32_type.const_int(32, false), "num_str_buf")?;
    let fmt = state
        .builder
        .build_global_string_ptr("%.15g", "num_str_fmt")
        .map_err(builder_error)?;
    let written = state
        .builder
        .build_call(
            state.snprintf_fn,
            &[
                buffer.into(),
                state.i32_type.const_int(32, false).into(),
                fmt.as_pointer_value().into(),
                value.into(),
            ],
            "num_str_len",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "snprintf returned void".to_owned())?
        .into_int_value();
    let id = emit_register_string(state, buffer, written)?;
    Ok(RuntimeValue {
        value: id,
        tag: tag_const(state, TAG_STRING),
    })
}

/// `int(s)` / `float(s)`: parse a string's bytes into a number.
///
/// Both used to truncate the payload as a float, and a string's payload is its
/// table id -- so `int("42")` gave back whichever id `"42"` happened to occupy.
/// libc does the parsing; the work here is deciding whether it consumed the
/// whole string, since a partial parse is a `ValueError` in CPython rather than
/// the prefix's value.
pub(crate) fn emit_string_to_number<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    subject: RuntimeValue<'ctx>,
    want_int: bool,
) -> Result<FloatValue<'ctx>, String> {
    let id = float_to_i32(state, subject.value, "parse_id")?;
    let text = emit_string_ptr(state, id)?;
    let end_slot = state
        .builder
        .build_alloca(state.ptr_type, "parse_end")
        .map_err(builder_error)?;

    // strtol/strtod skip leading whitespace themselves and leave `end` at the
    // first byte they did not consume.
    let parsed = if want_int {
        let raw = state
            .builder
            .build_call(
                state.strtol_fn,
                &[
                    text.into(),
                    end_slot.into(),
                    state.i32_type.const_int(10, false).into(),
                ],
                "parse_strtol",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "strtol returned void".to_owned())?
            .into_int_value();
        state
            .builder
            .build_signed_int_to_float(raw, state.f64_type, "parse_int_f64")
            .map_err(builder_error)?
    } else {
        state
            .builder
            .build_call(
                state.strtod_fn,
                &[text.into(), end_slot.into()],
                "parse_strtod",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "strtod returned void".to_owned())?
            .into_float_value()
    };

    let end = state
        .builder
        .build_load(state.ptr_type, end_slot, "parse_end_load")
        .map_err(builder_error)?
        .into_pointer_value();
    // `end == text` means nothing was converted: an empty string, or one that
    // starts with something that is not a number.
    let consumed_something = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            state
                .builder
                .build_ptr_to_int(end, state.context.i64_type(), "parse_end_int")
                .map_err(builder_error)?,
            state
                .builder
                .build_ptr_to_int(text, state.context.i64_type(), "parse_text_int")
                .map_err(builder_error)?,
            "parse_consumed",
        )
        .map_err(builder_error)?;

    // CPython allows whitespace on both sides, so skip any that trails the
    // number; anything else left over makes the whole literal invalid.
    let cursor_slot = state
        .builder
        .build_alloca(state.ptr_type, "parse_cursor")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(cursor_slot, end)
        .map_err(builder_error)?;
    emit_while_loop(
        state,
        "parse_tail",
        |state| {
            let cursor = state
                .builder
                .build_load(state.ptr_type, cursor_slot, "parse_tail_cursor")
                .map_err(builder_error)?
                .into_pointer_value();
            let byte = emit_byte_at(state, cursor, state.i32_type.const_zero(), "parse_tail_byte")?;
            emit_is_space(state, byte)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.ptr_type, cursor_slot, "parse_tail_step")
                .map_err(builder_error)?
                .into_pointer_value();
            let next = emit_byte_ptr(
                state,
                cursor,
                state.i32_type.const_int(1, false),
                "parse_tail_next",
            )?;
            state
                .builder
                .build_store(cursor_slot, next)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;
    let cursor = state
        .builder
        .build_load(state.ptr_type, cursor_slot, "parse_tail_final")
        .map_err(builder_error)?
        .into_pointer_value();
    let last = emit_byte_at(state, cursor, state.i32_type.const_zero(), "parse_last_byte")?;
    let at_end = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            last,
            state.context.i8_type().const_zero(),
            "parse_at_end",
        )
        .map_err(builder_error)?;
    let valid = state
        .builder
        .build_and(consumed_something, at_end, "parse_valid")
        .map_err(builder_error)?;

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for a numeric conversion"))?;
    let bad_bb = state.context.append_basic_block(function, "parse_bad");
    let ok_bb = state.context.append_basic_block(function, "parse_ok");
    state
        .builder
        .build_conditional_branch(valid, ok_bb, bad_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bad_bb);
    if state.uses_exceptions {
        // CPython names the offending text, so the message is built here rather
        // than interned whole.
        let prefix = runtime_string_value(
            state,
            string_id(
                state,
                if want_int {
                    "invalid literal for int() with base 10: "
                } else {
                    "could not convert string to float: "
                },
            )?,
        )?;
        let quote = runtime_string_value(state, string_id(state, "'")?)?;
        let opened = emit_runtime_concat(state, prefix, quote)?;
        let with_text = emit_runtime_concat(state, opened, subject)?;
        let message = emit_runtime_concat(state, with_text, quote)?;
        let code = state.i32_type.const_int(EXC_CODE_VALUE, false);
        let instance = emit_construct_exception(
            state,
            unit,
            code,
            &[StackValueInfo {
                runtime: message,
                known_tag: Some(TAG_STRING),
                known_string_id: None,
                known_argparser_id: None,
            }],
        )?;
        let instance_id = float_to_i32(state, instance.value, "parse_error_instance")?;
        store_raised(state, code, instance_id)?;
        emit_raise_transfer(state, unit, instruction)?;
    } else {
        // Nothing could catch it, so the program stops here -- silently, the
        // same way `list.remove` of an absent value does.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "parse_bad_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(ok_bb);
    Ok(parsed)
}

/// Convert any value to its `str()` representation.
pub(crate) fn emit_to_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let known = value
        .known_tag
        .or_else(|| value.runtime.tag.get_zero_extended_constant());
    match known {
        // A Path's payload is a string id, so its text is the value itself.
        Some(TAG_STRING) | Some(TAG_PATH) => Ok(RuntimeValue {
            value: value.runtime.value,
            tag: tag_const(state, TAG_STRING),
        }),
        Some(TAG_BOOL) => Ok(RuntimeValue {
            value: emit_bool_string_id(state, value.runtime.value)?,
            tag: tag_const(state, TAG_STRING),
        }),
        Some(TAG_NUMBER) => emit_number_to_string(state, value.runtime.value),
        Some(TAG_NONE) => Ok(RuntimeValue {
            value: state.f64_type.const_float(state.none_string_id as f64),
            tag: tag_const(state, TAG_STRING),
        }),
        // An exception renders as its message, which was built when the
        // instance was. Several constructor arguments render as the args tuple
        // in CPython, which needs a list to format: those keep an empty
        // message here, and only `print(e)` shows them.
        Some(TAG_EXCEPTION) => {
            let id = float_to_i32(state, value.runtime.value, "str_exc_id")?;
            let message = emit_exc_field(state, state.exc_messages_ptr, id, "str_exc_message")?;
            Ok(RuntimeValue {
                value: state
                    .builder
                    .build_unsigned_int_to_float(message, state.f64_type, "str_exc_message_f64")
                    .map_err(builder_error)?,
                tag: tag_const(state, TAG_STRING),
            })
        }
        Some(other) => Err(format!(
            "str() of a value with tag {other} is not supported"
        )),
        None => emit_to_string_runtime(state, value.runtime),
    }
}

pub(crate) fn emit_bool_string_id<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let is_true = state
        .builder
        .build_float_compare(FloatPredicate::ONE, value, state.f64_type.const_float(0.0), "bool_str_true")
        .map_err(builder_error)?;
    Ok(state
        .builder
        .build_select(
            is_true,
            state.f64_type.const_float(state.true_string_id as f64),
            state.f64_type.const_float(state.false_string_id as f64),
            "bool_str_id",
        )
        .map_err(builder_error)?
        .into_float_value())
}

/// Runtime `str()` dispatch when the value's tag is not known at compile time.
pub(crate) fn emit_to_string_runtime<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while converting to string".to_owned())?;
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "str_result_id")
        .map_err(builder_error)?;

    let string_bb = state.context.append_basic_block(function, "str_is_string");
    let bool_bb = state.context.append_basic_block(function, "str_is_bool");
    let none_bb = state.context.append_basic_block(function, "str_is_none");
    let number_bb = state.context.append_basic_block(function, "str_is_number");
    let after_bb = state.context.append_basic_block(function, "str_after");
    let check_bool_bb = state.context.append_basic_block(function, "str_check_bool");
    let check_none_bb = state.context.append_basic_block(function, "str_check_none");

    let is_string_tag = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, value.tag, tag_const(state, TAG_STRING), "str_tag_is_string")
        .map_err(builder_error)?;
    // A Path carries a string id too, so it renders the same way.
    let is_path_tag = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, value.tag, tag_const(state, TAG_PATH), "str_tag_is_path")
        .map_err(builder_error)?;
    let is_string = state
        .builder
        .build_or(is_string_tag, is_path_tag, "str_tag_texty")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, string_bb, check_bool_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(check_bool_bb);
    let is_bool = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, value.tag, tag_const(state, TAG_BOOL), "str_tag_is_bool")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_bool, bool_bb, check_none_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(check_none_bb);
    let is_none = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, value.tag, tag_const(state, TAG_NONE), "str_tag_is_none")
        .map_err(builder_error)?;
    let check_exception_bb = state
        .context
        .append_basic_block(function, "str_check_exception");
    state
        .builder
        .build_conditional_branch(is_none, none_bb, check_exception_bb)
        .map_err(builder_error)?;

    // An exception's text is the message it was built with, so `str(e)` on a
    // value whose tag only shows up at runtime -- `e.__cause__`, or an
    // exception read out of a container -- still renders.
    state.builder.position_at_end(check_exception_bb);
    let exception_bb = state.context.append_basic_block(function, "str_is_exception");
    let is_exception = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_EXCEPTION),
            "str_tag_is_exception",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_exception, exception_bb, number_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(exception_bb);
    let exc_id = float_to_i32(state, value.value, "str_exc_runtime_id")?;
    let exc_message = emit_exc_field(state, state.exc_messages_ptr, exc_id, "str_exc_runtime_msg")?;
    let exc_message_f64 = state
        .builder
        .build_unsigned_int_to_float(exc_message, state.f64_type, "str_exc_runtime_msg_f64")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, exc_message_f64)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(none_bb);
    state
        .builder
        .build_store(
            result_ptr,
            state.f64_type.const_float(state.none_string_id as f64),
        )
        .map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    state.builder.build_store(result_ptr, value.value).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(bool_bb);
    let bool_id = emit_bool_string_id(state, value.value)?;
    state.builder.build_store(result_ptr, bool_id).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(number_bb);
    let number = emit_number_to_string(state, value.value)?;
    state.builder.build_store(result_ptr, number.value).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let id = state
        .builder
        .build_load(state.f64_type, result_ptr, "str_result")
        .map_err(builder_error)?
        .into_float_value();
    Ok(RuntimeValue {
        value: id,
        tag: tag_const(state, TAG_STRING),
    })
}

/// Build a string by substituting `arg` (converted with `str()`) into a
/// compile-time-constant `template` at its first `placeholder` occurrence.
/// Used for `"..%s.." % x` and `"..{}..".format(x)` when the argument is only
/// known at runtime.
pub(crate) fn emit_format_substitute<'ctx>(
    state: &mut CompilerState<'ctx>,
    template: &str,
    placeholder: &str,
    arg: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(split) = template.find(placeholder) else {
        return Err(format!("format template has no '{placeholder}' placeholder"));
    };
    let prefix = &template[..split];
    let suffix = &template[split + placeholder.len()..];

    let arg_string = emit_to_string(state, arg)?;
    let arg_id = float_to_i32(state, arg_string.value, "fmt_arg_id")?;
    let arg_ptr = emit_string_ptr(state, arg_id)?;
    let arg_len = emit_string_len(state, arg_id)?;

    let prefix_len = state.i32_type.const_int(prefix.len() as u64, false);
    let suffix_len = state.i32_type.const_int(suffix.len() as u64, false);
    let prefix_chars = prefix.chars().count() as u64;
    let suffix_chars = suffix.chars().count() as u64;

    let total_bytes = state
        .builder
        .build_int_add(
            state
                .builder
                .build_int_add(prefix_len, arg_len, "fmt_prefix_arg")
                .map_err(builder_error)?,
            suffix_len,
            "fmt_total_bytes",
        )
        .map_err(builder_error)?;
    let buf_size = state
        .builder
        .build_int_add(total_bytes, state.i32_type.const_int(1, false), "fmt_buf_size")
        .map_err(builder_error)?;
    let buffer = emit_malloc(state, buf_size, "fmt_buf")?;

    let i8 = state.context.i8_type();
    if !prefix.is_empty() {
        let prefix_global = state
            .builder
            .build_global_string_ptr(prefix, "fmt_prefix")
            .map_err(builder_error)?
            .as_pointer_value();
        state
            .builder
            .build_call(state.memcpy_fn, &[buffer.into(), prefix_global.into(), prefix_len.into()], "fmt_copy_prefix")
            .map_err(builder_error)?;
    }
    let after_prefix = unsafe {
        state
            .builder
            .build_in_bounds_gep(i8, buffer, &[prefix_len], "fmt_after_prefix")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_call(state.memcpy_fn, &[after_prefix.into(), arg_ptr.into(), arg_len.into()], "fmt_copy_arg")
        .map_err(builder_error)?;
    if !suffix.is_empty() {
        let prefix_arg_len = state
            .builder
            .build_int_add(prefix_len, arg_len, "fmt_prefix_arg_len")
            .map_err(builder_error)?;
        let after_arg = unsafe {
            state
                .builder
                .build_in_bounds_gep(i8, buffer, &[prefix_arg_len], "fmt_after_arg")
                .map_err(builder_error)?
        };
        let suffix_global = state
            .builder
            .build_global_string_ptr(suffix, "fmt_suffix")
            .map_err(builder_error)?
            .as_pointer_value();
        state
            .builder
            .build_call(state.memcpy_fn, &[after_arg.into(), suffix_global.into(), suffix_len.into()], "fmt_copy_suffix")
            .map_err(builder_error)?;
    }
    let terminator = unsafe {
        state
            .builder
            .build_in_bounds_gep(i8, buffer, &[total_bytes], "fmt_terminator")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(terminator, i8.const_zero())
        .map_err(builder_error)?;

    // Character length: constant prefix/suffix plus the runtime argument length.
    let char_len = state
        .builder
        .build_int_add(
            arg_len,
            state.i32_type.const_int(prefix_chars + suffix_chars, false),
            "fmt_char_len",
        )
        .map_err(builder_error)?;
    let id = emit_register_string(state, buffer, char_len)?;
    Ok(RuntimeValue {
        value: id,
        tag: tag_const(state, TAG_STRING),
    })
}

/// Concatenate two runtime strings into a freshly allocated buffer.
pub(crate) fn emit_runtime_concat<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let lhs_id = float_to_i32(state, lhs.value, "concat_lhs_id")?;
    let rhs_id = float_to_i32(state, rhs.value, "concat_rhs_id")?;
    let lhs_ptr = emit_string_ptr(state, lhs_id)?;
    let lhs_len = emit_string_len(state, lhs_id)?;
    let rhs_ptr = emit_string_ptr(state, rhs_id)?;
    let rhs_len = emit_string_len(state, rhs_id)?;
    let total = state
        .builder
        .build_int_add(lhs_len, rhs_len, "concat_len")
        .map_err(builder_error)?;
    let buf_size = state
        .builder
        .build_int_add(total, state.i32_type.const_int(1, false), "concat_buf_size")
        .map_err(builder_error)?;
    let buffer = emit_malloc(state, buf_size, "concat_buf")?;
    state
        .builder
        .build_call(state.memcpy_fn, &[buffer.into(), lhs_ptr.into(), lhs_len.into()], "concat_copy_lhs")
        .map_err(builder_error)?;
    let second = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.context.i8_type(), buffer, &[lhs_len], "concat_second")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_call(state.memcpy_fn, &[second.into(), rhs_ptr.into(), rhs_len.into()], "concat_copy_rhs")
        .map_err(builder_error)?;
    let terminator = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.context.i8_type(), buffer, &[total], "concat_terminator")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(terminator, state.context.i8_type().const_zero())
        .map_err(builder_error)?;
    let id = emit_register_string(state, buffer, total)?;
    Ok(RuntimeValue {
        value: id,
        tag: tag_const(state, TAG_STRING),
    })
}
