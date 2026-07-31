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

/// Call a runtime function whose result is a string id, and tag it.
///
/// Everything below is a thin wrapper of this shape. The bodies these replaced
/// were 60-300 lines of builder calls each; they now live in
/// `runtime/strings.c`, where a `#[test]` can call them directly.
fn emit_rt_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
    tag: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(state.rt.get(name), args, name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    Ok(RuntimeValue {
        value,
        tag: tag_const(state, tag),
    })
}

/// Call a runtime predicate, widening the `i1` it returns into a bool value.
fn emit_rt_bool<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let raw = state
        .builder
        .build_call(state.rt.get(name), args, name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_int_value();
    let value = state
        .builder
        .build_unsigned_int_to_float(raw, state.f64_type, "rt_bool_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue {
        value,
        tag: tag_const(state, TAG_BOOL),
    })
}

/// `strip()` / `lstrip()` / `rstrip()`. With no argument this trims ASCII
/// whitespace; with one it trims any character in that string, as CPython does.
fn emit_string_strip<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    trim_left: bool,
    trim_right: bool,
    chars: Option<RuntimeValue<'ctx>>,
) -> Result<RuntimeValue<'ctx>, String> {
    let bool_type = state.context.bool_type();
    let left = bool_type.const_int(trim_left as u64, false);
    let right = bool_type.const_int(trim_right as u64, false);
    match chars {
        Some(chars) => emit_rt_string(
            state,
            "pyib_str_strip_chars",
            &[
                subject.value.into(),
                chars.value.into(),
                left.into(),
                right.into(),
            ],
            TAG_STRING,
        ),
        None => emit_rt_string(
            state,
            "pyib_str_strip_ws",
            &[subject.value.into(), left.into(), right.into()],
            TAG_STRING,
        ),
    }
}

/// `s.index(sub)`: the offset of the first occurrence, or `ValueError` when
/// there is none.
///
/// The search is `pyib_str_find`, which reports a miss as -1; raising stays
/// here because it needs the unit's handler and the instruction's location,
/// neither of which the runtime has.
pub(crate) fn emit_string_index_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let found = emit_rt_string(
        state,
        "pyib_str_find",
        &[subject.value.into(), needle.value.into()],
        TAG_NUMBER,
    )?;
    let absent = state
        .builder
        .build_float_compare(
            FloatPredicate::OEQ,
            found.value,
            state.f64_type.const_float(-1.0),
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
    Ok(found)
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

/// `s.count(sub)`, served by the C runtime. This thin wrapper exists so the
/// shared string/list dispatch in `calls.rs` can call `count` by name; the
/// direct method path reaches `pyib_str_count` through `emit_rt_string`.
pub(crate) fn emit_string_count<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rt_string(
        state,
        "pyib_str_count",
        &[subject.value.into(), needle.value.into()],
        TAG_NUMBER,
    )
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
            emit_rt_bool(
                state,
                "pyib_str_startswith",
                &[receiver.value.into(), args[0].runtime.value.into()],
            )?
        }
        "endswith" => {
            expect(1)?;
            emit_rt_bool(
                state,
                "pyib_str_endswith",
                &[receiver.value.into(), args[0].runtime.value.into()],
            )?
        }
        "lower" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_lower", &[receiver.value.into()], TAG_STRING)?
        }
        "upper" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_upper", &[receiver.value.into()], TAG_STRING)?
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
            emit_rt_string(
                state,
                "pyib_str_replace",
                &[
                    receiver.value.into(),
                    args[0].runtime.value.into(),
                    args[1].runtime.value.into(),
                ],
                TAG_STRING,
            )?
        }
        // CPython also takes optional `start`/`end` bounds; `expect` rejects
        // those rather than ignoring them.
        "count" => {
            expect(1)?;
            emit_rt_string(
                state,
                "pyib_str_count",
                &[receiver.value.into(), args[0].runtime.value.into()],
                TAG_NUMBER,
            )?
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
