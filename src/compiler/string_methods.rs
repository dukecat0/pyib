use super::*;

// String methods over the heap string table (`heap_strings.rs`).
//
// Every method here is emitted inline rather than as a shared LLVM function:
// the string tables are module globals, so the code can live anywhere, and none
// of these sit in a recursive path the way `pyib_print_value` does.
//
// Lengths are byte counts and comparisons are on raw bytes, so all of this is
// ASCII-correct only -- consistent with `len()` and `pyib_string_cmp`.

/// A `while` loop with a caller-supplied condition and body. `emit_counted_loop`
/// only handles a fixed trip count with a step of one; scanning for a separator
/// advances by the separator's length instead.
pub(crate) fn emit_while_loop<'ctx, C, B>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    mut condition: C,
    mut body: B,
) -> Result<(), String>
where
    C: FnMut(&mut CompilerState<'ctx>) -> Result<IntValue<'ctx>, String>,
    B: FnMut(&mut CompilerState<'ctx>) -> Result<(), String>,
{
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| format!("missing current function before {name} loop"))?;
    let cond_bb = state
        .context
        .append_basic_block(function, &format!("{name}_cond"));
    let body_bb = state
        .context
        .append_basic_block(function, &format!("{name}_body"));
    let after_bb = state
        .context
        .append_basic_block(function, &format!("{name}_after"));

    state
        .builder
        .build_unconditional_branch(cond_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(cond_bb);
    let keep_going = condition(state)?;
    state
        .builder
        .build_conditional_branch(keep_going, body_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(body_bb);
    body(state)?;
    if !block_has_terminator(state) {
        state
            .builder
            .build_unconditional_branch(cond_bb)
            .map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    Ok(())
}

/// Byte at `ptr[index]`.
pub(crate) fn emit_byte_at<'ctx>(
    state: &CompilerState<'ctx>,
    ptr: PointerValue<'ctx>,
    index: IntValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.context.i8_type(), ptr, &[index], &format!("{name}_slot"))
            .map_err(builder_error)?
    };
    Ok(state
        .builder
        .build_load(state.context.i8_type(), slot, name)
        .map_err(builder_error)?
        .into_int_value())
}

pub(crate) fn emit_byte_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    ptr: PointerValue<'ctx>,
    offset: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    unsafe {
        state
            .builder
            .build_in_bounds_gep(state.context.i8_type(), ptr, &[offset], name)
            .map_err(builder_error)
    }
}

/// Allocate `length + 1` bytes, NUL-terminate at `length`, and register the
/// buffer as a new string. Callers fill the buffer before calling.
pub(crate) fn emit_finish_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    buffer: PointerValue<'ctx>,
    length: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let terminator = emit_byte_ptr(state, buffer, length, "str_terminator")?;
    state
        .builder
        .build_store(terminator, state.context.i8_type().const_zero())
        .map_err(builder_error)?;
    let id = emit_register_string(state, buffer, length)?;
    Ok(RuntimeValue {
        value: id,
        tag: tag_const(state, TAG_STRING),
    })
}

/// `s[start:start + length]` as a fresh heap string.
pub(crate) fn emit_substring<'ctx>(
    state: &mut CompilerState<'ctx>,
    source: PointerValue<'ctx>,
    start: IntValue<'ctx>,
    length: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let size = state
        .builder
        .build_int_add(length, state.i32_type.const_int(1, false), "substr_size")
        .map_err(builder_error)?;
    let buffer = emit_malloc(state, size, "substr_alloc")?;
    let from = emit_byte_ptr(state, source, start, "substr_from")?;
    state
        .builder
        .build_call(
            state.memcpy_fn,
            &[buffer.into(), from.into(), length.into()],
            "substr_copy",
        )
        .map_err(builder_error)?;
    emit_finish_string(state, buffer, length)
}

/// `s[index]` as a fresh one-character string -- the element iterating a string
/// yields. The caller has already established that `index` is in range, which
/// is what the iterator's end bound is for.
pub(crate) fn emit_string_char_at<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_string_index(state, value, "string_char_id")?;
    let source = emit_string_ptr(state, id)?;
    emit_substring(state, source, index, state.i32_type.const_int(1, false))
}

/// `s[i]` as a fresh one-character string, with CPython's negative indexing and
/// `IndexError` for anything outside the string.
///
/// A string is a container `BINARY_SUBSCR` has to recognise in its own right.
/// Falling through to the list path read the list tables with a string id,
/// which produced a wrong character rather than an error.
pub(crate) fn emit_string_subscript<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    subject: RuntimeValue<'ctx>,
    index: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_string_index(state, subject, "subscr_str_id")?;
    let length = emit_string_len(state, id)?;
    // Signed, unlike `float_to_i32`: `fptoui` on a negative index is poison,
    // and `s[-1]` has to survive the conversion to be wrapped below.
    let raw = state
        .builder
        .build_float_to_signed_int(index, state.i32_type, "subscr_str_raw")
        .map_err(builder_error)?;

    // A negative index counts back from the end. Out-of-range stays out of
    // range after the wrap, which is what the bounds check then catches.
    let negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            raw,
            state.i32_type.const_zero(),
            "subscr_str_negative",
        )
        .map_err(builder_error)?;
    let wrapped = state
        .builder
        .build_int_add(raw, length, "subscr_str_wrapped")
        .map_err(builder_error)?;
    let normalized = state
        .builder
        .build_select(negative, wrapped, raw, "subscr_str_index")
        .map_err(builder_error)?
        .into_int_value();

    emit_index_bounds_check(
        state,
        unit,
        instruction,
        normalized,
        length,
        "string index out of range",
    )?;
    emit_string_char_at(state, subject, normalized)
}

/// The string id of a value, as an `i32` index into the table.
pub(crate) fn emit_string_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    float_to_i32(state, value.value, name)
}

/// `haystack[at .. at + needle_len] == needle`, assuming the caller has already
/// bounds-checked `at`.
pub(crate) fn emit_bytes_match<'ctx>(
    state: &CompilerState<'ctx>,
    haystack: PointerValue<'ctx>,
    at: IntValue<'ctx>,
    needle: PointerValue<'ctx>,
    needle_len: IntValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let from = emit_byte_ptr(state, haystack, at, &format!("{name}_from"))?;
    let cmp = state
        .builder
        .build_call(
            state.memcmp_fn,
            &[from.into(), needle.into(), needle_len.into()],
            &format!("{name}_memcmp"),
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "memcmp returned void".to_owned())?
        .into_int_value();
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            cmp,
            state.i32_type.const_zero(),
            name,
        )
        .map_err(builder_error)
}

/// `startswith` / `endswith`. A needle longer than the string is never a match,
/// which also keeps the offset arithmetic below from going negative.
pub(crate) fn emit_string_affix<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    affix: RuntimeValue<'ctx>,
    at_end: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let subject_idx = emit_string_index(state, subject, "affix_subject_idx")?;
    let affix_idx = emit_string_index(state, affix, "affix_needle_idx")?;
    let subject_len = emit_string_len(state, subject_idx)?;
    let affix_len = emit_string_len(state, affix_idx)?;
    let subject_ptr = emit_string_ptr(state, subject_idx)?;
    let affix_ptr = emit_string_ptr(state, affix_idx)?;

    let fits = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLE,
            affix_len,
            subject_len,
            "affix_fits",
        )
        .map_err(builder_error)?;
    let offset = if at_end {
        state
            .builder
            .build_int_sub(subject_len, affix_len, "affix_offset")
            .map_err(builder_error)?
    } else {
        state.i32_type.const_zero()
    };
    // Clamp so the out-of-range case still reads in bounds; `fits` discards it.
    let safe_offset = state
        .builder
        .build_select(fits, offset, state.i32_type.const_zero(), "affix_safe_offset")
        .map_err(builder_error)?
        .into_int_value();
    let safe_len = state
        .builder
        .build_select(fits, affix_len, state.i32_type.const_zero(), "affix_safe_len")
        .map_err(builder_error)?
        .into_int_value();
    let matches = emit_bytes_match(
        state,
        subject_ptr,
        safe_offset,
        affix_ptr,
        safe_len,
        "affix_match",
    )?;
    let result = state
        .builder
        .build_and(matches, fits, "affix_result")
        .map_err(builder_error)?;
    let out = state
        .builder
        .build_unsigned_int_to_float(result, state.f64_type, "affix_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue {
        value: out,
        tag: tag_const(state, TAG_BOOL),
    })
}

/// `lower()` / `upper()`, ASCII only.
pub(crate) fn emit_string_case<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    to_upper: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let subject_idx = emit_string_index(state, subject, "case_idx")?;
    let length = emit_string_len(state, subject_idx)?;
    let source = emit_string_ptr(state, subject_idx)?;
    let size = state
        .builder
        .build_int_add(length, state.i32_type.const_int(1, false), "case_size")
        .map_err(builder_error)?;
    let buffer = emit_malloc(state, size, "case_alloc")?;

    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "case_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    // Shift only the opposite case's range; every other byte passes through.
    let (low, high, delta) = if to_upper {
        (b'a', b'z', -32i64)
    } else {
        (b'A', b'Z', 32i64)
    };
    let i8_type = state.context.i8_type();
    emit_counted_loop(state, "case", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "case_index")
            .map_err(builder_error)?
            .into_int_value();
        let byte = emit_byte_at(state, source, index, "case_byte")?;
        let ge_low = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::UGE,
                byte,
                i8_type.const_int(low as u64, false),
                "case_ge_low",
            )
            .map_err(builder_error)?;
        let le_high = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::ULE,
                byte,
                i8_type.const_int(high as u64, false),
                "case_le_high",
            )
            .map_err(builder_error)?;
        let in_range = state
            .builder
            .build_and(ge_low, le_high, "case_in_range")
            .map_err(builder_error)?;
        let shifted = state
            .builder
            .build_int_add(byte, i8_type.const_int(delta as u64, true), "case_shifted")
            .map_err(builder_error)?;
        let converted = state
            .builder
            .build_select(in_range, shifted, byte, "case_converted")
            .map_err(builder_error)?
            .into_int_value();
        let slot = emit_byte_ptr(state, buffer, index, "case_out")?;
        state
            .builder
            .build_store(slot, converted)
            .map_err(builder_error)?;
        Ok(())
    })?;

    emit_finish_string(state, buffer, length)
}

/// True when `byte` is one of the ASCII whitespace characters `str.strip()`
/// removes: space, tab, newline, carriage return, vertical tab, form feed.
pub(crate) fn emit_is_space<'ctx>(
    state: &CompilerState<'ctx>,
    byte: IntValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let i8_type = state.context.i8_type();
    let mut result: Option<IntValue<'ctx>> = None;
    for candidate in [b' ', b'\t', b'\n', b'\r', 0x0b, 0x0c] {
        let is_match = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                byte,
                i8_type.const_int(candidate as u64, false),
                "space_eq",
            )
            .map_err(builder_error)?;
        result = Some(match result {
            Some(previous) => state
                .builder
                .build_or(previous, is_match, "space_or")
                .map_err(builder_error)?,
            None => is_match,
        });
    }
    result.ok_or_else(|| "no whitespace candidates".to_owned())
}

/// Whether `byte` is one of the characters in `chars`, for `strip(chars)`.
///
/// A linear scan: the argument is a handful of characters in every real use,
/// and a lookup table would cost more to build than the scan saves.
fn emit_byte_in_chars<'ctx>(
    state: &mut CompilerState<'ctx>,
    chars_ptr: PointerValue<'ctx>,
    chars_len: IntValue<'ctx>,
    byte: IntValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let bool_type = state.context.bool_type();
    let found_ptr = state
        .builder
        .build_alloca(bool_type, "strip_found")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(found_ptr, bool_type.const_zero())
        .map_err(builder_error)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "strip_set_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "strip_set", index_ptr, chars_len, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "strip_set_index")
            .map_err(builder_error)?
            .into_int_value();
        let candidate = emit_byte_at(state, chars_ptr, index, "strip_set_byte")?;
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                byte,
                candidate,
                "strip_set_eq",
            )
            .map_err(builder_error)?;
        let previous = state
            .builder
            .build_load(bool_type, found_ptr, "strip_set_prev")
            .map_err(builder_error)?
            .into_int_value();
        let next = state
            .builder
            .build_or(previous, matches, "strip_set_any")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(found_ptr, next)
            .map_err(builder_error)?;
        Ok(())
    })?;
    Ok(state
        .builder
        .build_load(bool_type, found_ptr, "strip_set_found")
        .map_err(builder_error)?
        .into_int_value())
}

/// `strip()` / `lstrip()` / `rstrip()`. With no argument this trims ASCII
/// whitespace; with one it trims any character in that string, as CPython does.
pub(crate) fn emit_string_strip<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    trim_left: bool,
    trim_right: bool,
    chars: Option<RuntimeValue<'ctx>>,
) -> Result<RuntimeValue<'ctx>, String> {
    let subject_idx = emit_string_index(state, subject, "strip_idx")?;
    let length = emit_string_len(state, subject_idx)?;
    let source = emit_string_ptr(state, subject_idx)?;

    // Resolved once, outside the loops, so the character set is not re-read per
    // byte examined.
    let char_set = match chars {
        Some(chars) => {
            let idx = emit_string_index(state, chars, "strip_chars_idx")?;
            Some((emit_string_ptr(state, idx)?, emit_string_len(state, idx)?))
        }
        None => None,
    };

    let start_ptr = state
        .builder
        .build_alloca(state.i32_type, "strip_start")
        .map_err(builder_error)?;
    let end_ptr = state
        .builder
        .build_alloca(state.i32_type, "strip_end")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(start_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(end_ptr, length)
        .map_err(builder_error)?;

    if trim_left {
        emit_while_loop(
            state,
            "strip_left",
            |state| {
                let start = state
                    .builder
                    .build_load(state.i32_type, start_ptr, "strip_l_start")
                    .map_err(builder_error)?
                    .into_int_value();
                let end = state
                    .builder
                    .build_load(state.i32_type, end_ptr, "strip_l_end")
                    .map_err(builder_error)?
                    .into_int_value();
                let in_range = state
                    .builder
                    .build_int_compare(inkwell::IntPredicate::SLT, start, end, "strip_l_in_range")
                    .map_err(builder_error)?;
                let byte = emit_byte_at(state, source, start, "strip_l_byte")?;
                let trimmed = match char_set {
                    Some((ptr, len)) => emit_byte_in_chars(state, ptr, len, byte)?,
                    None => emit_is_space(state, byte)?,
                };
                state
                    .builder
                    .build_and(in_range, trimmed, "strip_l_continue")
                    .map_err(builder_error)
            },
            |state| {
                let start = state
                    .builder
                    .build_load(state.i32_type, start_ptr, "strip_l_cur")
                    .map_err(builder_error)?
                    .into_int_value();
                let next = state
                    .builder
                    .build_int_add(start, state.i32_type.const_int(1, false), "strip_l_next")
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(start_ptr, next)
                    .map_err(builder_error)?;
                Ok(())
            },
        )?;
    }

    if trim_right {
        emit_while_loop(
            state,
            "strip_right",
            |state| {
                let start = state
                    .builder
                    .build_load(state.i32_type, start_ptr, "strip_r_start")
                    .map_err(builder_error)?
                    .into_int_value();
                let end = state
                    .builder
                    .build_load(state.i32_type, end_ptr, "strip_r_end")
                    .map_err(builder_error)?
                    .into_int_value();
                let in_range = state
                    .builder
                    .build_int_compare(inkwell::IntPredicate::SGT, end, start, "strip_r_in_range")
                    .map_err(builder_error)?;
                // Guard the read: when the range is empty, look at index 0
                // instead of -1. `in_range` discards the result either way.
                let probe = state
                    .builder
                    .build_int_sub(end, state.i32_type.const_int(1, false), "strip_r_probe")
                    .map_err(builder_error)?;
                let safe_probe = state
                    .builder
                    .build_select(in_range, probe, state.i32_type.const_zero(), "strip_r_safe")
                    .map_err(builder_error)?
                    .into_int_value();
                let byte = emit_byte_at(state, source, safe_probe, "strip_r_byte")?;
                let trimmed = match char_set {
                    Some((ptr, len)) => emit_byte_in_chars(state, ptr, len, byte)?,
                    None => emit_is_space(state, byte)?,
                };
                state
                    .builder
                    .build_and(in_range, trimmed, "strip_r_continue")
                    .map_err(builder_error)
            },
            |state| {
                let end = state
                    .builder
                    .build_load(state.i32_type, end_ptr, "strip_r_cur")
                    .map_err(builder_error)?
                    .into_int_value();
                let next = state
                    .builder
                    .build_int_sub(end, state.i32_type.const_int(1, false), "strip_r_next")
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(end_ptr, next)
                    .map_err(builder_error)?;
                Ok(())
            },
        )?;
    }

    let start = state
        .builder
        .build_load(state.i32_type, start_ptr, "strip_final_start")
        .map_err(builder_error)?
        .into_int_value();
    let end = state
        .builder
        .build_load(state.i32_type, end_ptr, "strip_final_end")
        .map_err(builder_error)?
        .into_int_value();
    let width = state
        .builder
        .build_int_sub(end, start, "strip_width")
        .map_err(builder_error)?;
    emit_substring(state, source, start, width)
}

/// `s.split(sep)` with an explicit, non-empty separator.
///
/// An empty separator is `ValueError` in CPython. pyib has no exception to raise
/// from a builtin here, so it yields `[s]` rather than looping forever.
pub(crate) fn emit_string_split<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    subject: RuntimeValue<'ctx>,
    separator: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let subject_idx = emit_string_index(state, subject, "split_subject_idx")?;
    let sep_idx = emit_string_index(state, separator, "split_sep_idx")?;
    let length = emit_string_len(state, subject_idx)?;
    let sep_len = emit_string_len(state, sep_idx)?;
    let source = emit_string_ptr(state, subject_idx)?;
    let sep_ptr = emit_string_ptr(state, sep_idx)?;

    let list_id = allocate_list(state, unit)?;
    let list = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(list_id, state.f64_type, "split_list_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };

    let start_ptr = state
        .builder
        .build_alloca(state.i32_type, "split_start")
        .map_err(builder_error)?;
    let cursor_ptr = state
        .builder
        .build_alloca(state.i32_type, "split_cursor")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(start_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(cursor_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    let sep_empty = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLE,
            sep_len,
            state.i32_type.const_zero(),
            "split_sep_empty",
        )
        .map_err(builder_error)?;

    emit_while_loop(
        state,
        "split_scan",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "split_cursor_load")
                .map_err(builder_error)?
                .into_int_value();
            let reach = state
                .builder
                .build_int_add(cursor, sep_len, "split_reach")
                .map_err(builder_error)?;
            let in_range = state
                .builder
                .build_int_compare(inkwell::IntPredicate::SLE, reach, length, "split_in_range")
                .map_err(builder_error)?;
            // An empty separator would match at every position forever.
            let not_empty = state
                .builder
                .build_not(sep_empty, "split_not_empty")
                .map_err(builder_error)?;
            state
                .builder
                .build_and(in_range, not_empty, "split_continue")
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "split_body_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let matches =
                emit_bytes_match(state, source, cursor, sep_ptr, sep_len, "split_match")?;
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function in split body".to_owned())?;
            let hit_bb = state.context.append_basic_block(function, "split_hit");
            let miss_bb = state.context.append_basic_block(function, "split_miss");
            let join_bb = state.context.append_basic_block(function, "split_next");
            state
                .builder
                .build_conditional_branch(matches, hit_bb, miss_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(hit_bb);
            let start = state
                .builder
                .build_load(state.i32_type, start_ptr, "split_hit_start")
                .map_err(builder_error)?
                .into_int_value();
            let width = state
                .builder
                .build_int_sub(cursor, start, "split_piece_width")
                .map_err(builder_error)?;
            let piece = emit_substring(state, source, start, width)?;
            emit_list_append_value(state, unit, list, piece)?;
            let after = state
                .builder
                .build_int_add(cursor, sep_len, "split_after")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(start_ptr, after)
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, after)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(join_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(miss_bb);
            let stepped = state
                .builder
                .build_int_add(cursor, state.i32_type.const_int(1, false), "split_step")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, stepped)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(join_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(join_bb);
            Ok(())
        },
    )?;

    // Whatever follows the last separator is always a piece, including "" when
    // the string ends with the separator.
    let start = state
        .builder
        .build_load(state.i32_type, start_ptr, "split_tail_start")
        .map_err(builder_error)?
        .into_int_value();
    let tail_width = state
        .builder
        .build_int_sub(length, start, "split_tail_width")
        .map_err(builder_error)?;
    let tail = emit_substring(state, source, start, tail_width)?;
    emit_list_append_value(state, unit, list, tail)?;
    Ok(list)
}

/// `sep.join(items)`. Elements are assumed to be strings; a non-string element
/// is `TypeError` in CPython but is read as a string id here.
pub(crate) fn emit_string_join<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    separator: RuntimeValue<'ctx>,
    items: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let sep_idx = emit_string_index(state, separator, "join_sep_idx")?;
    let sep_len = emit_string_len(state, sep_idx)?;
    let sep_ptr = emit_string_ptr(state, sep_idx)?;
    let count = emit_list_length(state, unit, items)?;

    // Pass one: total size, so the buffer is allocated exactly once.
    let total_ptr = state
        .builder
        .build_alloca(state.i32_type, "join_total")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(total_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "join_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "join_size", index_ptr, count, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "join_size_index")
            .map_err(builder_error)?
            .into_int_value();
        let element = emit_list_load_index(state, unit, items, index)?;
        let element_idx = emit_string_index(state, element, "join_size_element_idx")?;
        let element_len = emit_string_len(state, element_idx)?;
        let total = state
            .builder
            .build_load(state.i32_type, total_ptr, "join_size_total")
            .map_err(builder_error)?
            .into_int_value();
        let next = state
            .builder
            .build_int_add(total, element_len, "join_size_next")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(total_ptr, next)
            .map_err(builder_error)?;
        Ok(())
    })?;

    // Separators sit between elements, so there are `count - 1` of them.
    let gaps = state
        .builder
        .build_int_sub(count, state.i32_type.const_int(1, false), "join_gaps")
        .map_err(builder_error)?;
    let has_gaps = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGT,
            count,
            state.i32_type.const_zero(),
            "join_has_gaps",
        )
        .map_err(builder_error)?;
    let safe_gaps = state
        .builder
        .build_select(has_gaps, gaps, state.i32_type.const_zero(), "join_safe_gaps")
        .map_err(builder_error)?
        .into_int_value();
    let sep_total = state
        .builder
        .build_int_mul(safe_gaps, sep_len, "join_sep_total")
        .map_err(builder_error)?;
    let elements_total = state
        .builder
        .build_load(state.i32_type, total_ptr, "join_elements_total")
        .map_err(builder_error)?
        .into_int_value();
    let total = state
        .builder
        .build_int_add(elements_total, sep_total, "join_total_size")
        .map_err(builder_error)?;
    let size = state
        .builder
        .build_int_add(total, state.i32_type.const_int(1, false), "join_alloc_size")
        .map_err(builder_error)?;
    let buffer = emit_malloc(state, size, "join_alloc")?;

    // Pass two: copy.
    let pos_ptr = state
        .builder
        .build_alloca(state.i32_type, "join_pos")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(pos_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "join_copy", index_ptr, count, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "join_copy_index")
            .map_err(builder_error)?
            .into_int_value();
        let pos = state
            .builder
            .build_load(state.i32_type, pos_ptr, "join_copy_pos")
            .map_err(builder_error)?
            .into_int_value();
        // Emit the separator before every element except the first.
        let needs_sep = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::SGT,
                index,
                state.i32_type.const_zero(),
                "join_needs_sep",
            )
            .map_err(builder_error)?;
        let copy_len = state
            .builder
            .build_select(needs_sep, sep_len, state.i32_type.const_zero(), "join_sep_len")
            .map_err(builder_error)?
            .into_int_value();
        let sep_dest = emit_byte_ptr(state, buffer, pos, "join_sep_dest")?;
        state
            .builder
            .build_call(
                state.memcpy_fn,
                &[sep_dest.into(), sep_ptr.into(), copy_len.into()],
                "join_sep_copy",
            )
            .map_err(builder_error)?;
        let after_sep = state
            .builder
            .build_int_add(pos, copy_len, "join_after_sep")
            .map_err(builder_error)?;

        let element = emit_list_load_index(state, unit, items, index)?;
        let element_idx = emit_string_index(state, element, "join_copy_element_idx")?;
        let element_len = emit_string_len(state, element_idx)?;
        let element_ptr = emit_string_ptr(state, element_idx)?;
        let element_dest = emit_byte_ptr(state, buffer, after_sep, "join_element_dest")?;
        state
            .builder
            .build_call(
                state.memcpy_fn,
                &[element_dest.into(), element_ptr.into(), element_len.into()],
                "join_element_copy",
            )
            .map_err(builder_error)?;
        let next_pos = state
            .builder
            .build_int_add(after_sep, element_len, "join_next_pos")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(pos_ptr, next_pos)
            .map_err(builder_error)?;
        Ok(())
    })?;

    emit_finish_string(state, buffer, total)
}

/// `s.replace(old, new)`, replacing every occurrence.
///
/// Two passes, like `join`: count the hits to size the buffer, then rebuild. An
/// empty `old` is a no-op here rather than CPython's insert-between-every-char.
pub(crate) fn emit_string_replace<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    old: RuntimeValue<'ctx>,
    new: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let subject_idx = emit_string_index(state, subject, "replace_subject_idx")?;
    let old_idx = emit_string_index(state, old, "replace_old_idx")?;
    let new_idx = emit_string_index(state, new, "replace_new_idx")?;
    let length = emit_string_len(state, subject_idx)?;
    let old_len = emit_string_len(state, old_idx)?;
    let new_len = emit_string_len(state, new_idx)?;
    let source = emit_string_ptr(state, subject_idx)?;
    let old_ptr = emit_string_ptr(state, old_idx)?;
    let new_ptr = emit_string_ptr(state, new_idx)?;

    let old_empty = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLE,
            old_len,
            state.i32_type.const_zero(),
            "replace_old_empty",
        )
        .map_err(builder_error)?;
    let scanning = state
        .builder
        .build_not(old_empty, "replace_scanning")
        .map_err(builder_error)?;

    let cursor_ptr = state
        .builder
        .build_alloca(state.i32_type, "replace_cursor")
        .map_err(builder_error)?;
    let hits_ptr = state
        .builder
        .build_alloca(state.i32_type, "replace_hits")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(cursor_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(hits_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    // Pass one: count occurrences.
    emit_while_loop(
        state,
        "replace_count",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "replace_count_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let reach = state
                .builder
                .build_int_add(cursor, old_len, "replace_count_reach")
                .map_err(builder_error)?;
            let in_range = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SLE,
                    reach,
                    length,
                    "replace_count_in_range",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_and(in_range, scanning, "replace_count_continue")
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "replace_count_body_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let matches =
                emit_bytes_match(state, source, cursor, old_ptr, old_len, "replace_count_match")?;
            let hits = state
                .builder
                .build_load(state.i32_type, hits_ptr, "replace_count_hits")
                .map_err(builder_error)?
                .into_int_value();
            let bumped = state
                .builder
                .build_int_add(hits, state.i32_type.const_int(1, false), "replace_count_bump")
                .map_err(builder_error)?;
            let next_hits = state
                .builder
                .build_select(matches, bumped, hits, "replace_count_next_hits")
                .map_err(builder_error)?
                .into_int_value();
            state
                .builder
                .build_store(hits_ptr, next_hits)
                .map_err(builder_error)?;
            // Skip the whole match so overlapping needles are not double-counted.
            let skip = state
                .builder
                .build_select(matches, old_len, state.i32_type.const_int(1, false), "replace_count_skip")
                .map_err(builder_error)?
                .into_int_value();
            let advanced = state
                .builder
                .build_int_add(cursor, skip, "replace_count_advance")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, advanced)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;

    let hits = state
        .builder
        .build_load(state.i32_type, hits_ptr, "replace_final_hits")
        .map_err(builder_error)?
        .into_int_value();
    let delta = state
        .builder
        .build_int_sub(new_len, old_len, "replace_delta")
        .map_err(builder_error)?;
    let growth = state
        .builder
        .build_int_mul(hits, delta, "replace_growth")
        .map_err(builder_error)?;
    let total = state
        .builder
        .build_int_add(length, growth, "replace_total")
        .map_err(builder_error)?;
    let size = state
        .builder
        .build_int_add(total, state.i32_type.const_int(1, false), "replace_size")
        .map_err(builder_error)?;
    let buffer = emit_malloc(state, size, "replace_alloc")?;

    // Pass two: copy, substituting as we go.
    let pos_ptr = state
        .builder
        .build_alloca(state.i32_type, "replace_pos")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(pos_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(cursor_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_while_loop(
        state,
        "replace_build",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "replace_build_cursor")
                .map_err(builder_error)?
                .into_int_value();
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SLT,
                    cursor,
                    length,
                    "replace_build_continue",
                )
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "replace_build_body_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let pos = state
                .builder
                .build_load(state.i32_type, pos_ptr, "replace_build_pos")
                .map_err(builder_error)?
                .into_int_value();
            let reach = state
                .builder
                .build_int_add(cursor, old_len, "replace_build_reach")
                .map_err(builder_error)?;
            let fits = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SLE,
                    reach,
                    length,
                    "replace_build_fits",
                )
                .map_err(builder_error)?;
            let can_match = state
                .builder
                .build_and(fits, scanning, "replace_build_can_match")
                .map_err(builder_error)?;
            // Clamp the compare length so the guarded read stays in bounds.
            let probe_len = state
                .builder
                .build_select(can_match, old_len, state.i32_type.const_zero(), "replace_build_probe_len")
                .map_err(builder_error)?
                .into_int_value();
            let bytes_equal =
                emit_bytes_match(state, source, cursor, old_ptr, probe_len, "replace_build_match")?;
            let matches = state
                .builder
                .build_and(bytes_equal, can_match, "replace_build_matches")
                .map_err(builder_error)?;

            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function in replace body".to_owned())?;
            let hit_bb = state.context.append_basic_block(function, "replace_hit");
            let miss_bb = state.context.append_basic_block(function, "replace_miss");
            let join_bb = state.context.append_basic_block(function, "replace_next");
            state
                .builder
                .build_conditional_branch(matches, hit_bb, miss_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(hit_bb);
            let dest = emit_byte_ptr(state, buffer, pos, "replace_hit_dest")?;
            state
                .builder
                .build_call(
                    state.memcpy_fn,
                    &[dest.into(), new_ptr.into(), new_len.into()],
                    "replace_hit_copy",
                )
                .map_err(builder_error)?;
            let hit_pos = state
                .builder
                .build_int_add(pos, new_len, "replace_hit_pos")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(pos_ptr, hit_pos)
                .map_err(builder_error)?;
            let hit_cursor = state
                .builder
                .build_int_add(cursor, old_len, "replace_hit_cursor")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, hit_cursor)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(join_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(miss_bb);
            let byte = emit_byte_at(state, source, cursor, "replace_miss_byte")?;
            let slot = emit_byte_ptr(state, buffer, pos, "replace_miss_dest")?;
            state
                .builder
                .build_store(slot, byte)
                .map_err(builder_error)?;
            let miss_pos = state
                .builder
                .build_int_add(pos, state.i32_type.const_int(1, false), "replace_miss_pos")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(pos_ptr, miss_pos)
                .map_err(builder_error)?;
            let miss_cursor = state
                .builder
                .build_int_add(cursor, state.i32_type.const_int(1, false), "replace_miss_cursor")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, miss_cursor)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(join_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(join_bb);
            Ok(())
        },
    )?;

    emit_finish_string(state, buffer, total)
}

/// `s.count(sub)`. Occurrences do not overlap, so a hit steps over the whole
/// needle rather than one byte. An empty needle matches at every position
/// including the one past the end, which is CPython's `len(s) + 1`.
pub(crate) fn emit_string_count<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let subject_idx = emit_string_index(state, subject, "count_subject_idx")?;
    let needle_idx = emit_string_index(state, needle, "count_needle_idx")?;
    let length = emit_string_len(state, subject_idx)?;
    let needle_len = emit_string_len(state, needle_idx)?;
    let source = emit_string_ptr(state, subject_idx)?;
    let needle_ptr = emit_string_ptr(state, needle_idx)?;

    let one = state.i32_type.const_int(1, false);
    let needle_empty = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLE,
            needle_len,
            state.i32_type.const_zero(),
            "count_needle_empty",
        )
        .map_err(builder_error)?;
    // An empty needle matches without consuming anything, so it has to advance
    // by one or the scan would never end.
    let hit_step = state
        .builder
        .build_select(needle_empty, one, needle_len, "count_hit_step")
        .map_err(builder_error)?
        .into_int_value();

    let cursor_ptr = state
        .builder
        .build_alloca(state.i32_type, "count_cursor")
        .map_err(builder_error)?;
    let total_ptr = state
        .builder
        .build_alloca(state.i32_type, "count_total")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(cursor_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(total_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    emit_while_loop(
        state,
        "count_scan",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "count_cursor_load")
                .map_err(builder_error)?
                .into_int_value();
            let reach = state
                .builder
                .build_int_add(cursor, needle_len, "count_reach")
                .map_err(builder_error)?;
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SLE,
                    reach,
                    length,
                    "count_in_range",
                )
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "count_body_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let matches =
                emit_bytes_match(state, source, cursor, needle_ptr, needle_len, "count_match")?;
            let total = state
                .builder
                .build_load(state.i32_type, total_ptr, "count_total_load")
                .map_err(builder_error)?
                .into_int_value();
            let bumped = state
                .builder
                .build_int_add(total, one, "count_bump")
                .map_err(builder_error)?;
            let next_total = state
                .builder
                .build_select(matches, bumped, total, "count_next_total")
                .map_err(builder_error)?
                .into_int_value();
            state
                .builder
                .build_store(total_ptr, next_total)
                .map_err(builder_error)?;
            let step = state
                .builder
                .build_select(matches, hit_step, one, "count_step")
                .map_err(builder_error)?
                .into_int_value();
            let advanced = state
                .builder
                .build_int_add(cursor, step, "count_advance")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, advanced)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;

    let total = state
        .builder
        .build_load(state.i32_type, total_ptr, "count_result")
        .map_err(builder_error)?
        .into_int_value();
    let out = state
        .builder
        .build_signed_int_to_float(total, state.f64_type, "count_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue {
        value: out,
        tag: tag_const(state, TAG_NUMBER),
    })
}

/// The offset of the first occurrence of `needle` in `subject`, or `-1`.
///
/// The scan behind both `s.index(sub)` and `sub in s`: only the *first* hit is
/// wanted, so unlike `count` the cursor steps one byte at a time and overlap
/// never arises. An empty needle matches at 0, which is what makes
/// `"" in "abc"` true and `"abc".index("")` zero, as in CPython.
pub(crate) fn emit_string_find<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let subject_idx = emit_string_index(state, subject, "find_subject_idx")?;
    let needle_idx = emit_string_index(state, needle, "find_needle_idx")?;
    let length = emit_string_len(state, subject_idx)?;
    let needle_len = emit_string_len(state, needle_idx)?;
    let source = emit_string_ptr(state, subject_idx)?;
    let needle_ptr = emit_string_ptr(state, needle_idx)?;

    let missing_marker = state.i32_type.const_int(u32::MAX as u64, false);
    let cursor_ptr = state
        .builder
        .build_alloca(state.i32_type, "find_cursor")
        .map_err(builder_error)?;
    let found_ptr = state
        .builder
        .build_alloca(state.i32_type, "find_found")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(cursor_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(found_ptr, missing_marker)
        .map_err(builder_error)?;

    emit_while_loop(
        state,
        "find_scan",
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "find_cursor_load")
                .map_err(builder_error)?
                .into_int_value();
            let reach = state
                .builder
                .build_int_add(cursor, needle_len, "find_reach")
                .map_err(builder_error)?;
            let in_range = state
                .builder
                .build_int_compare(inkwell::IntPredicate::SLE, reach, length, "find_in_range")
                .map_err(builder_error)?;
            let found = state
                .builder
                .build_load(state.i32_type, found_ptr, "find_found_load")
                .map_err(builder_error)?
                .into_int_value();
            // Stop at the first hit; a later one would only overwrite it.
            let still_missing = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    found,
                    missing_marker,
                    "find_still_missing",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_and(in_range, still_missing, "find_continue")
                .map_err(builder_error)
        },
        |state| {
            let cursor = state
                .builder
                .build_load(state.i32_type, cursor_ptr, "find_body_cursor")
                .map_err(builder_error)?
                .into_int_value();
            let matches =
                emit_bytes_match(state, source, cursor, needle_ptr, needle_len, "find_match")?;
            let found = state
                .builder
                .build_load(state.i32_type, found_ptr, "find_body_found")
                .map_err(builder_error)?
                .into_int_value();
            let next_found = state
                .builder
                .build_select(matches, cursor, found, "find_next_found")
                .map_err(builder_error)?
                .into_int_value();
            state
                .builder
                .build_store(found_ptr, next_found)
                .map_err(builder_error)?;
            let advanced = state
                .builder
                .build_int_add(cursor, state.i32_type.const_int(1, false), "find_advance")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(cursor_ptr, advanced)
                .map_err(builder_error)?;
            Ok(())
        },
    )?;

    let found = state
        .builder
        .build_load(state.i32_type, found_ptr, "find_result")
        .map_err(builder_error)?
        .into_int_value();
    Ok(found)
}

/// `sub in s`. An `i1`, like the list and dict membership tests.
pub(crate) fn emit_string_contains<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let found = emit_string_find(state, subject, needle)?;
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            found,
            state.i32_type.const_int(u32::MAX as u64, false),
            "str_contains",
        )
        .map_err(builder_error)
}

/// `s.index(sub)`: the offset of the first occurrence, or `ValueError` when
/// there is none.
pub(crate) fn emit_string_index_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let found = emit_string_find(state, subject, needle)?;
    let absent = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            found,
            state.i32_type.const_int(u32::MAX as u64, false),
            "find_absent",
        )
        .map_err(builder_error)?;

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for str.index()"))?;
    let absent_bb = state.context.append_basic_block(function, "find_absent_raise");
    let ok_bb = state.context.append_basic_block(function, "find_ok");
    state
        .builder
        .build_conditional_branch(absent, absent_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(absent_bb);
    if state.uses_exceptions {
        emit_raise_builtin(
            state,
            unit,
            instruction,
            EXC_CODE_VALUE,
            "substring not found",
        )?;
    } else {
        // Nothing could catch it, so the program stops here -- silently, the
        // same way `list.remove` of an absent value does.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "find_absent_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(ok_bb);
    let out = state
        .builder
        .build_signed_int_to_float(found, state.f64_type, "find_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue {
        value: out,
        tag: tag_const(state, TAG_NUMBER),
    })
}

/// Method names that only ever belong to `str`.
pub(crate) fn is_string_method(name: &str) -> bool {
    matches!(
        name,
        "startswith"
            | "endswith"
            | "lower"
            | "upper"
            | "strip"
            | "lstrip"
            | "rstrip"
            | "split"
            | "join"
            | "replace"
    )
}

/// Method names `str` shares with `list`. Dispatching on the name alone cannot
/// tell the two receivers apart, so these reach the string path only where the
/// receiver's tag is known to be a string; anywhere else they stay on the list
/// path, which is where a receiver of unknown type has always gone.
pub(crate) fn is_shared_string_method(name: &str) -> bool {
    matches!(name, "count" | "index")
}

pub(crate) fn emit_string_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    let expect = |count: usize| -> Result<(), String> {
        if args.len() == count {
            Ok(())
        } else {
            Err(error_at(
                instruction,
                format!(
                    "str.{name}() expects {count} argument(s), got {}",
                    args.len()
                ),
            ))
        }
    };

    let result = match name {
        "startswith" => {
            expect(1)?;
            emit_string_affix(state, receiver, args[0].runtime, false)?
        }
        "endswith" => {
            expect(1)?;
            emit_string_affix(state, receiver, args[0].runtime, true)?
        }
        "lower" => {
            expect(0)?;
            emit_string_case(state, receiver, false)?
        }
        "upper" => {
            expect(0)?;
            emit_string_case(state, receiver, true)?
        }
        "strip" | "lstrip" | "rstrip" => {
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    format!("str.{name}() takes at most one argument, got {}", args.len()),
                ));
            }
            let chars = args.first().map(|arg| arg.runtime);
            emit_string_strip(state, receiver, name != "rstrip", name != "lstrip", chars)?
        }
        "split" => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    "str.split() requires an explicit separator".to_owned(),
                ));
            }
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.split() needs list support, which this program does not enable",
                ));
            }
            emit_string_split(state, unit, receiver, args[0].runtime)?
        }
        "join" => {
            expect(1)?;
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.join() needs list support, which this program does not enable",
                ));
            }
            emit_string_join(state, unit, receiver, args[0].runtime)?
        }
        "replace" => {
            expect(2)?;
            emit_string_replace(state, receiver, args[0].runtime, args[1].runtime)?
        }
        // CPython also takes optional `start`/`end` bounds; `expect` rejects
        // those rather than ignoring them.
        "count" => {
            expect(1)?;
            emit_string_count(state, receiver, args[0].runtime)?
        }
        "index" => {
            expect(1)?;
            emit_string_index_of(state, unit, instruction, receiver, args[0].runtime)?
        }
        _ => {
            return Err(error_at(
                instruction,
                format!("str.{name}() is not supported by native lowering"),
            ));
        }
    };
    push_value(state, unit, result)
}
