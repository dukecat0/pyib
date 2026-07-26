use super::*;

// `os.path`, POSIX semantics.
//
// These are pure byte-level string functions, so they build on the helpers in
// `string_methods.rs` (substring, byte access, while loops) rather than
// introducing new runtime machinery. `normpath` is the exception: it needs a
// component stack for `..`, so it reuses `split`/`join` and the list tables.
//
// The semantics being matched are CPython's `posixpath`, whose corner cases are
// easy to get subtly wrong -- an absolute component resets a join, `..` collapses
// only against a real component, and exactly two leading slashes are preserved.
// `tests/os_path.py` and the differential fuzzer cover these.

/// The `/` separator as a string value. Interned as `os.sep`.
pub(crate) fn emit_path_separator<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = string_id(state, "/")?;
    runtime_string_value(state, id)
}

/// Whether `value[index]` is `/`, given the string's length. Out-of-range
/// indices read within the buffer (every string is NUL-terminated) but the
/// caller must gate on the length.
pub(crate) fn emit_is_separator_at<'ctx>(
    state: &mut CompilerState<'ctx>,
    text: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let idx = emit_string_index(state, text, "path_idx")?;
    let ptr = emit_string_ptr(state, idx)?;
    let byte = emit_byte_at(state, ptr, index, "path_byte")?;
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            byte,
            state.context.i8_type().const_int(b'/' as u64, false),
            "path_is_sep",
        )
        .map_err(builder_error)
}

/// One step of `os.path.join`: fold `tail` onto `head`.
///
/// An absolute `tail` discards everything before it, which is the case most
/// often got wrong -- `join("a", "/b")` is `/b`, not `a//b`.
pub(crate) fn emit_path_join_step<'ctx>(
    state: &mut CompilerState<'ctx>,
    head: RuntimeValue<'ctx>,
    tail: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while joining paths".to_owned())?;

    let head_idx = emit_string_index(state, head, "join_head_idx")?;
    let tail_idx = emit_string_index(state, tail, "join_tail_idx")?;
    let head_len = emit_string_len(state, head_idx)?;
    let tail_len = emit_string_len(state, tail_idx)?;
    let zero = state.i32_type.const_zero();

    let tail_nonempty = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, tail_len, zero, "join_tail_nonempty")
        .map_err(builder_error)?;
    let tail_starts_sep = emit_is_separator_at(state, tail, zero)?;
    let tail_absolute = state
        .builder
        .build_and(tail_nonempty, tail_starts_sep, "join_tail_absolute")
        .map_err(builder_error)?;

    let head_empty = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLE, head_len, zero, "join_head_empty")
        .map_err(builder_error)?;
    // Guard the read: with an empty head, look at index 0 rather than -1.
    let last = state
        .builder
        .build_int_sub(head_len, state.i32_type.const_int(1, false), "join_head_last")
        .map_err(builder_error)?;
    let safe_last = state
        .builder
        .build_select(head_empty, zero, last, "join_head_safe_last")
        .map_err(builder_error)?
        .into_int_value();
    let head_ends_sep_raw = emit_is_separator_at(state, head, safe_last)?;
    let head_ends_sep = state
        .builder
        .build_and(
            head_ends_sep_raw,
            state
                .builder
                .build_not(head_empty, "join_head_nonempty")
                .map_err(builder_error)?,
            "join_head_ends_sep",
        )
        .map_err(builder_error)?;
    let no_separator_needed = state
        .builder
        .build_or(head_empty, head_ends_sep, "join_no_sep_needed")
        .map_err(builder_error)?;

    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "join_result")
        .map_err(builder_error)?;
    let absolute_bb = state.context.append_basic_block(function, "join_absolute");
    let relative_bb = state.context.append_basic_block(function, "join_relative");
    let direct_bb = state.context.append_basic_block(function, "join_direct");
    let sep_bb = state.context.append_basic_block(function, "join_with_sep");
    let after_bb = state.context.append_basic_block(function, "join_after");

    state
        .builder
        .build_conditional_branch(tail_absolute, absolute_bb, relative_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(absolute_bb);
    state
        .builder
        .build_store(result_ptr, tail.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(relative_bb);
    state
        .builder
        .build_conditional_branch(no_separator_needed, direct_bb, sep_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(direct_bb);
    let direct = emit_runtime_concat(state, head, tail)?;
    state
        .builder
        .build_store(result_ptr, direct.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(sep_bb);
    let separator = emit_path_separator(state)?;
    let with_sep = emit_runtime_concat(state, head, separator)?;
    let joined = emit_runtime_concat(state, with_sep, tail)?;
    state
        .builder
        .build_store(result_ptr, joined.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue {
        value: state
            .builder
            .build_load(state.f64_type, result_ptr, "join_result_load")
            .map_err(builder_error)?
            .into_float_value(),
        tag: tag_const(state, TAG_STRING),
    })
}

/// `os.path.join(a, b, ...)`. The argument count is known at the call site, so
/// the fold is unrolled rather than looped.
pub(crate) fn emit_path_join<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let mut result = args[0].runtime;
    for arg in &args[1..] {
        result = emit_path_join_step(state, result, arg.runtime)?;
    }
    Ok(result)
}

/// `os.path.join(*seq)`: the same fold, over a sequence whose length is only
/// known at runtime.
///
/// The call site normally knows how many arguments there are and unrolls the
/// fold. A star-unpacked call does not -- `os.path.join(base[0], *params)` is
/// how `platformdirs` assembles every one of its directories -- so the fold
/// becomes a loop over the sequence.
///
/// Seeding with the empty string is what makes one loop enough: joining `""`
/// with the first component yields that component, since `emit_path_join_step`
/// adds no separator when the head is empty. `os.path.join()` with nothing at
/// all returns `""` here where CPython raises `TypeError`.
pub(crate) fn emit_path_join_sequence<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    seq: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let empty = string_id(state, "")?;
    let seed = runtime_string_value(state, empty)?;
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "join_seq_result")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, seed.value)
        .map_err(builder_error)?;

    let length = emit_list_length(state, unit, seq)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "join_seq_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "join_seq", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "join_seq_index")
            .map_err(builder_error)?
            .into_int_value();
        let item = emit_list_load_index(state, unit, seq, index)?;
        let head_value = state
            .builder
            .build_load(state.f64_type, result_ptr, "join_seq_head")
            .map_err(builder_error)?
            .into_float_value();
        let head = RuntimeValue {
            value: head_value,
            tag: tag_const(state, TAG_STRING),
        };
        let joined = emit_path_join_step(state, head, item)?;
        state
            .builder
            .build_store(result_ptr, joined.value)
            .map_err(builder_error)?;
        Ok(())
    })?;

    let value = state
        .builder
        .build_load(state.f64_type, result_ptr, "join_seq_out")
        .map_err(builder_error)?
        .into_float_value();
    Ok(RuntimeValue {
        value,
        tag: tag_const(state, TAG_STRING),
    })
}

/// Index just past the last `/` in `text`, or 0 when it has none.
pub(crate) fn emit_after_last_separator<'ctx>(
    state: &mut CompilerState<'ctx>,
    text: RuntimeValue<'ctx>,
    length: IntValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let cursor_ptr = state
        .builder
        .build_alloca(state.i32_type, &format!("{name}_cursor"))
        .map_err(builder_error)?;
    state
        .builder
        .build_store(cursor_ptr, length)
        .map_err(builder_error)?;
    emit_while_loop(
        state,
        name,
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "scan_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let in_range = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SGT,
                    cursor,
                    state.i32_type.const_zero(),
                    "scan_in_range",
                )
                .map_err(builder_error)?;
            let probe = state
                .builder
                .build_int_sub(cursor, state.i32_type.const_int(1, false), "scan_probe")
                .map_err(builder_error)?;
            let safe_probe = state
                .builder
                .build_select(in_range, probe, state.i32_type.const_zero(), "scan_safe")
                .map_err(builder_error)?
                .into_int_value();
            let is_sep = emit_is_separator_at(state, text, safe_probe)?;
            let not_sep = state
                .builder
                .build_not(is_sep, "scan_not_sep")
                .map_err(builder_error)?;
            state
                .builder
                .build_and(in_range, not_sep, "scan_continue")
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "scan_step_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let next = state
                .builder
                .build_int_sub(cursor, state.i32_type.const_int(1, false), "scan_step")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, next)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;
    Ok(state
        .builder
        .build_load(state.i32_type, cursor_ptr, &format!("{name}_result"))
        .map_err(builder_error)?
        .into_int_value())
}

/// `os.path.basename(p)`: everything after the last `/`.
pub(crate) fn emit_path_basename<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let text = args[0].runtime;
    let idx = emit_string_index(state, text, "basename_idx")?;
    let length = emit_string_len(state, idx)?;
    let source = emit_string_ptr(state, idx)?;
    let start = emit_after_last_separator(state, text, length, "basename_scan")?;
    let width = state
        .builder
        .build_int_sub(length, start, "basename_width")
        .map_err(builder_error)?;
    emit_substring(state, source, start, width)
}

/// `os.path.dirname(p)`: everything up to the last `/`, with trailing
/// separators stripped -- unless the head is *all* separators, where `/` and
/// `//` are returned as they are.
pub(crate) fn emit_path_dirname<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let text = args[0].runtime;
    let idx = emit_string_index(state, text, "dirname_idx")?;
    let length = emit_string_len(state, idx)?;
    let source = emit_string_ptr(state, idx)?;
    let head_end = emit_after_last_separator(state, text, length, "dirname_scan")?;

    // Strip the trailing separators of the head.
    let stripped_ptr = state
        .builder
        .build_alloca(state.i32_type, "dirname_stripped")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(stripped_ptr, head_end)
        .map_err(builder_error)?;
    emit_while_loop(
        state,
        "dirname_strip",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, stripped_ptr, "strip_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let in_range = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SGT,
                    cursor,
                    state.i32_type.const_zero(),
                    "strip_in_range",
                )
                .map_err(builder_error)?;
            let probe = state
                .builder
                .build_int_sub(cursor, state.i32_type.const_int(1, false), "strip_probe")
                .map_err(builder_error)?;
            let safe_probe = state
                .builder
                .build_select(in_range, probe, state.i32_type.const_zero(), "strip_safe")
                .map_err(builder_error)?
                .into_int_value();
            let is_sep = emit_is_separator_at(state, text, safe_probe)?;
            state
                .builder
                .build_and(in_range, is_sep, "strip_continue")
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, stripped_ptr, "strip_step_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let next = state
                .builder
                .build_int_sub(cursor, state.i32_type.const_int(1, false), "strip_step")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(stripped_ptr, next)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;
    let stripped = state
        .builder
        .build_load(state.i32_type, stripped_ptr, "dirname_stripped_load")
        .map_err(builder_error)?
        .into_int_value();

    // A head of only separators (`/`, `//`) is kept whole.
    let all_separators = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            stripped,
            state.i32_type.const_zero(),
            "dirname_all_seps",
        )
        .map_err(builder_error)?;
    let width = state
        .builder
        .build_select(all_separators, head_end, stripped, "dirname_width")
        .map_err(builder_error)?
        .into_int_value();
    emit_substring(state, source, state.i32_type.const_zero(), width)
}

/// `os.path.normpath(p)`.
///
/// Collapses `.`, empty components, and `..` against a preceding real
/// component. Leading separators are preserved: exactly two stay two (POSIX
/// leaves `//` implementation-defined and CPython keeps it), one or three or
/// more collapse to one. An empty result is `.`.
pub(crate) fn emit_path_normpath<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while normalising a path".to_owned())?;
    let text = args[0].runtime;
    let idx = emit_string_index(state, text, "norm_idx")?;
    let length = emit_string_len(state, idx)?;
    let zero = state.i32_type.const_zero();
    let one = state.i32_type.const_int(1, false);
    let two = state.i32_type.const_int(2, false);

    // Count leading separators, capped at the three cases that matter.
    let has_first = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, length, zero, "norm_has_first")
        .map_err(builder_error)?;
    let first_sep_raw = emit_is_separator_at(state, text, zero)?;
    let first_sep = state
        .builder
        .build_and(has_first, first_sep_raw, "norm_first_sep")
        .map_err(builder_error)?;
    let has_second = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, length, one, "norm_has_second")
        .map_err(builder_error)?;
    let second_sep_raw = emit_is_separator_at(state, text, one)?;
    let second_sep = state
        .builder
        .build_and(has_second, second_sep_raw, "norm_second_sep")
        .map_err(builder_error)?;
    let has_third = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, length, two, "norm_has_third")
        .map_err(builder_error)?;
    let third_sep_raw = emit_is_separator_at(state, text, two)?;
    let third_sep = state
        .builder
        .build_and(has_third, third_sep_raw, "norm_third_sep")
        .map_err(builder_error)?;
    let not_third = state
        .builder
        .build_not(third_sep, "norm_not_third")
        .map_err(builder_error)?;
    let exactly_two = state
        .builder
        .build_and(second_sep, not_third, "norm_exactly_two")
        .map_err(builder_error)?;
    let leading_when_absolute = state
        .builder
        .build_select(exactly_two, two, one, "norm_leading_abs")
        .map_err(builder_error)?
        .into_int_value();
    let leading = state
        .builder
        .build_select(first_sep, leading_when_absolute, zero, "norm_leading")
        .map_err(builder_error)?
        .into_int_value();

    // Components, via the existing split/join machinery.
    let separator = emit_path_separator(state)?;
    let parts = emit_string_split(state, unit, text, separator)?;
    let kept_id = allocate_list(state, unit)?;
    let kept = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(kept_id, state.f64_type, "norm_kept_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    let dot = runtime_string_value(state, string_id(state, ".")?)?;
    let dotdot = runtime_string_value(state, string_id(state, "..")?)?;
    let empty = runtime_string_value(state, string_id(state, "")?)?;
    let is_absolute = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, leading, zero, "norm_absolute")
        .map_err(builder_error)?;

    let count = emit_list_length(state, unit, parts)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "norm_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, zero)
        .map_err(builder_error)?;
    emit_counted_loop(state, "norm", index_ptr, count, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "norm_index")
            .map_err(builder_error)?
            .into_int_value();
        let part = emit_list_load_index(state, unit, parts, index)?;
        let is_empty = emit_string_eq_call(state, part.value, empty.value)?;
        let is_dot = emit_string_eq_call(state, part.value, dot.value)?;
        let skip = state
            .builder
            .build_or(is_empty, is_dot, "norm_skip")
            .map_err(builder_error)?;
        let is_dotdot = emit_string_eq_call(state, part.value, dotdot.value)?;

        let body = state.builder.get_insert_block().unwrap().get_parent().unwrap();
        let skip_bb = state.context.append_basic_block(body, "norm_skip_part");
        let keep_bb = state.context.append_basic_block(body, "norm_consider");
        let dotdot_bb = state.context.append_basic_block(body, "norm_dotdot");
        let append_bb = state.context.append_basic_block(body, "norm_append");
        let pop_bb = state.context.append_basic_block(body, "norm_pop");
        let next_bb = state.context.append_basic_block(body, "norm_next");
        state
            .builder
            .build_conditional_branch(skip, skip_bb, keep_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(skip_bb);
        state
            .builder
            .build_unconditional_branch(next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(keep_bb);
        state
            .builder
            .build_conditional_branch(is_dotdot, dotdot_bb, append_bb)
            .map_err(builder_error)?;

        // `..` pops a real component. It is *kept* when there is nothing to pop
        // and the path is relative (`../a` stays), and when the previous
        // component is itself `..` (`../../a`).
        state.builder.position_at_end(dotdot_bb);
        let kept_len = emit_list_length(state, unit, kept)?;
        let kept_empty = state
            .builder
            .build_int_compare(inkwell::IntPredicate::SLE, kept_len, zero, "norm_kept_empty")
            .map_err(builder_error)?;
        let last_index = state
            .builder
            .build_int_sub(kept_len, one, "norm_last_index")
            .map_err(builder_error)?;
        let safe_last = state
            .builder
            .build_select(kept_empty, zero, last_index, "norm_safe_last")
            .map_err(builder_error)?
            .into_int_value();
        let last = emit_list_load_index(state, unit, kept, safe_last)?;
        let last_is_dotdot_raw = emit_string_eq_call(state, last.value, dotdot.value)?;
        let not_empty = state
            .builder
            .build_not(kept_empty, "norm_kept_nonempty")
            .map_err(builder_error)?;
        let last_is_dotdot = state
            .builder
            .build_and(last_is_dotdot_raw, not_empty, "norm_last_dotdot")
            .map_err(builder_error)?;
        // Nothing to pop: keep it only when the path is relative.
        let relative = state
            .builder
            .build_not(is_absolute, "norm_relative")
            .map_err(builder_error)?;
        let keep_at_root = state
            .builder
            .build_and(kept_empty, relative, "norm_keep_at_root")
            .map_err(builder_error)?;
        let keep_dotdot = state
            .builder
            .build_or(keep_at_root, last_is_dotdot, "norm_keep_dotdot")
            .map_err(builder_error)?;
        // An absolute path with nothing to pop drops the `..` entirely.
        let can_pop = state
            .builder
            .build_and(
                not_empty,
                state
                    .builder
                    .build_not(last_is_dotdot, "norm_last_real")
                    .map_err(builder_error)?,
                "norm_can_pop",
            )
            .map_err(builder_error)?;
        let pop_or_drop = state
            .builder
            .build_or(can_pop, kept_empty, "norm_pop_or_drop")
            .map_err(builder_error)?;
        let _ = pop_or_drop;
        state
            .builder
            .build_conditional_branch(keep_dotdot, append_bb, pop_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(pop_bb);
        // Drop the last component when there is one; at the root of an absolute
        // path there is nothing to drop and `..` simply vanishes.
        let pop_len = state
            .builder
            .build_select(kept_empty, zero, last_index, "norm_pop_len")
            .map_err(builder_error)?
            .into_int_value();
        let kept_id_i32 = float_to_i32(state, kept.value, "norm_kept_id")?;
        let len_ptr = emit_list_length_ptr(state, unit, kept_id_i32)?;
        state
            .builder
            .build_store(len_ptr, pop_len)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(append_bb);
        emit_list_append_value(state, unit, kept, part)?;
        state
            .builder
            .build_unconditional_branch(next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(next_bb);
        Ok(())
    })?;

    let body = emit_string_join(state, unit, separator, kept)?;

    // Re-attach the leading separators, then fall back to "." for an empty
    // relative result.
    let prefix_ptr = state
        .builder
        .build_alloca(state.f64_type, "norm_prefix")
        .map_err(builder_error)?;
    let single = runtime_string_value(state, string_id(state, "/")?)?;
    let double = runtime_string_value(state, string_id(state, "//")?)?;
    let two_bb = state.context.append_basic_block(function, "norm_lead_two");
    let check_one_bb = state.context.append_basic_block(function, "norm_check_one");
    let one_bb = state.context.append_basic_block(function, "norm_lead_one");
    let none_bb = state.context.append_basic_block(function, "norm_lead_none");
    let joined_bb = state.context.append_basic_block(function, "norm_joined");

    let lead_two = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, leading, two, "norm_lead_is_two")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(lead_two, two_bb, check_one_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(two_bb);
    let two_result = emit_runtime_concat(state, double, body)?;
    state
        .builder
        .build_store(prefix_ptr, two_result.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(check_one_bb);
    state
        .builder
        .build_conditional_branch(is_absolute, one_bb, none_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(one_bb);
    let one_result = emit_runtime_concat(state, single, body)?;
    state
        .builder
        .build_store(prefix_ptr, one_result.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    // Relative: the joined body stands alone.
    state.builder.position_at_end(none_bb);
    state
        .builder
        .build_store(prefix_ptr, body.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(joined_bb);
    let combined = RuntimeValue {
        value: state
            .builder
            .build_load(state.f64_type, prefix_ptr, "norm_prefix_load")
            .map_err(builder_error)?
            .into_float_value(),
        tag: tag_const(state, TAG_STRING),
    };
    let combined_idx = emit_string_index(state, combined, "norm_combined_idx")?;
    let combined_len = emit_string_len(state, combined_idx)?;
    let is_blank = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLE, combined_len, zero, "norm_blank")
        .map_err(builder_error)?;
    let final_value = state
        .builder
        .build_select(is_blank, dot.value, combined.value, "norm_final")
        .map_err(builder_error)?
        .into_float_value();
    Ok(RuntimeValue {
        value: final_value,
        tag: tag_const(state, TAG_STRING),
    })
}

/// Dispatch a natively provided function call.
pub(crate) fn emit_builtin_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let expect_one = |args: &[StackValueInfo<'ctx>]| -> Result<(), String> {
        if args.len() == 1 {
            Ok(())
        } else {
            Err(error_at(
                instruction,
                format!("{name}() takes exactly one argument, got {}", args.len()),
            ))
        }
    };

    match name {
        "os.getenv" => emit_getenv(state, unit, instruction, args),
        "os.getuid" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("os.getuid() takes no arguments, got {}", args.len()),
                ));
            }
            let uid = state
                .builder
                .build_call(state.getuid_fn, &[], "getuid")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| error_at(instruction, "getuid returned void"))?
                .into_int_value();
            Ok(RuntimeValue {
                value: state
                    .builder
                    .build_unsigned_int_to_float(uid, state.f64_type, "getuid_f64")
                    .map_err(builder_error)?,
                tag: tag_const(state, TAG_NUMBER),
            })
        }
        "pathlib.Path" => emit_pathlib_new(state, unit, instruction, args),
        "os.path.expanduser" => {
            expect_one(args)?;
            emit_path_expanduser(state, unit, args)
        }
        "os.path.join" => {
            if args.is_empty() {
                return Err(error_at(
                    instruction,
                    "os.path.join() needs at least one argument",
                ));
            }
            emit_path_join(state, args)
        }
        "os.path.basename" => {
            expect_one(args)?;
            emit_path_basename(state, args)
        }
        "os.path.dirname" => {
            expect_one(args)?;
            emit_path_dirname(state, args)
        }
        "os.path.normpath" => {
            expect_one(args)?;
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "os.path.normpath() needs list support, which this program does not enable",
                ));
            }
            emit_path_normpath(state, unit, args)
        }
        _ => Err(error_at(
            instruction,
            format!("builtin '{name}' is not implemented"),
        )),
    }
}
