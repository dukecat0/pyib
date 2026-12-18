use super::*;

// `pathlib.Path`.
//
// A `Path` is a string with a different set of operations, so rather than build
// machinery for native classes it gets its own tag: `TAG_PATH`, whose payload is
// a string id like `TAG_STRING`. Everything that already works on string ids --
// content equality, the `os.path` helpers, printing -- applies directly, and the
// tag is what makes `Path("/a") == "/a"` false and `print` render it as a path.
//
// Only the pure parts are here. Anything touching the filesystem (`mkdir`,
// `exists`, `is_dir`, `open`) is rejected by name: those need syscalls whose
// error reporting pyib has no way to surface, and `is_dir`/`is_file` would mean
// depending on `struct stat`'s layout.

/// `Path(...)` normalisation, which is *not* `normpath`: empty and `.`
/// components are dropped and repeated separators collapse, but `..` is kept.
/// CPython gives `Path("a/./b") == PosixPath("a/b")` and
/// `Path("a/../b") == PosixPath("a/../b")`.
pub(crate) fn emit_pathlib_normalize<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    text: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while building a Path".to_owned())?;
    let idx = emit_string_index(state, text, "pathnew_idx")?;
    let length = emit_string_len(state, idx)?;
    let zero = state.i32_type.const_zero();
    let one = state.i32_type.const_int(1, false);
    let two = state.i32_type.const_int(2, false);

    // Leading separators, with the same POSIX rule `normpath` uses: exactly two
    // are preserved, one or three-or-more collapse to one.
    let has_first = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, length, zero, "pn_has_first")
        .map_err(builder_error)?;
    let first_raw = emit_is_separator_at(state, text, zero)?;
    let first_sep = state
        .builder
        .build_and(has_first, first_raw, "pn_first")
        .map_err(builder_error)?;
    let has_second = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, length, one, "pn_has_second")
        .map_err(builder_error)?;
    let second_raw = emit_is_separator_at(state, text, one)?;
    let second_sep = state
        .builder
        .build_and(has_second, second_raw, "pn_second")
        .map_err(builder_error)?;
    let has_third = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, length, two, "pn_has_third")
        .map_err(builder_error)?;
    let third_raw = emit_is_separator_at(state, text, two)?;
    let third_sep = state
        .builder
        .build_and(has_third, third_raw, "pn_third")
        .map_err(builder_error)?;
    let not_third = state
        .builder
        .build_not(third_sep, "pn_not_third")
        .map_err(builder_error)?;
    let exactly_two = state
        .builder
        .build_and(second_sep, not_third, "pn_exactly_two")
        .map_err(builder_error)?;
    let when_absolute = state
        .builder
        .build_select(exactly_two, two, one, "pn_lead_abs")
        .map_err(builder_error)?
        .into_int_value();
    let leading = state
        .builder
        .build_select(first_sep, when_absolute, zero, "pn_leading")
        .map_err(builder_error)?
        .into_int_value();

    let separator = emit_path_separator(state)?;
    let parts = emit_string_split(state, unit, text, separator)?;
    let kept_id = allocate_list(state, unit)?;
    let kept = RuntimeValue::new(kept_id, tag_const(state, TAG_LIST));
    let dot = runtime_string_value(state, string_id(state, ".")?)?;
    let empty = runtime_string_value(state, string_id(state, "")?)?;

    let count = emit_list_length(state, unit, parts)?;
    let index_ptr = entry_alloca(state, state.i32_type, "pn_i")?;
    state
        .builder
        .build_store(index_ptr, zero)
        .map_err(builder_error)?;
    emit_counted_loop(state, "pn", index_ptr, count, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "pn_index")
            .map_err(builder_error)?
            .into_int_value();
        let part = emit_list_load_index(state, unit, parts, index)?;
        let is_empty = emit_string_eq_call(state, part.payload(), empty.payload())?;
        let is_dot = emit_string_eq_call(state, part.payload(), dot.payload())?;
        let skip = state
            .builder
            .build_or(is_empty, is_dot, "pn_skip")
            .map_err(builder_error)?;
        let body = state.builder.get_insert_block().unwrap().get_parent().unwrap();
        let keep_bb = state.context.append_basic_block(body, "pn_keep");
        let next_bb = state.context.append_basic_block(body, "pn_next");
        state
            .builder
            .build_conditional_branch(skip, next_bb, keep_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(keep_bb);
        emit_list_append_value(state, unit, kept, part)?;
        state
            .builder
            .build_unconditional_branch(next_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(next_bb);
        Ok(())
    })?;

    let body = emit_string_join(state, unit, separator, kept)?;

    // Re-attach the leading separators.
    let prefix_ptr = entry_alloca(state, state.f64_type, "pn_prefix")?;
    let single = runtime_string_value(state, string_id(state, "/")?)?;
    let double = runtime_string_value(state, string_id(state, "//")?)?;
    let two_bb = state.context.append_basic_block(function, "pn_lead_two");
    let check_one_bb = state.context.append_basic_block(function, "pn_check_one");
    let one_bb = state.context.append_basic_block(function, "pn_lead_one");
    let none_bb = state.context.append_basic_block(function, "pn_lead_none");
    let joined_bb = state.context.append_basic_block(function, "pn_joined");

    let lead_two = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, leading, two, "pn_lead_is_two")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(lead_two, two_bb, check_one_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(two_bb);
    let two_result = emit_runtime_concat(state, double, body)?;
    state
        .builder
        .build_store(prefix_ptr, two_result.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(check_one_bb);
    let is_absolute = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, leading, zero, "pn_absolute")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_absolute, one_bb, none_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(one_bb);
    let one_result = emit_runtime_concat(state, single, body)?;
    state
        .builder
        .build_store(prefix_ptr, one_result.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(none_bb);
    state
        .builder
        .build_store(prefix_ptr, body.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(joined_bb);
    let combined = RuntimeValue::new(
        state
        .builder
        .build_load(state.f64_type, prefix_ptr, "pn_prefix_load")
        .map_err(builder_error)?
        .into_float_value(),
        tag_const(state, TAG_STRING),
    );
    // An empty result is `.`, as CPython reports for `Path("")`.
    let combined_idx = emit_string_index(state, combined, "pn_combined_idx")?;
    let combined_len = emit_string_len(state, combined_idx)?;
    let blank = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLE, combined_len, zero, "pn_blank")
        .map_err(builder_error)?;
    let final_value = state
        .builder
        .build_select(blank, dot.payload(), combined.payload(), "pn_final")
        .map_err(builder_error)?
        .into_float_value();
    Ok(RuntimeValue::new(final_value, tag_const(state, TAG_STRING)))
}

/// Wrap a string value as a `Path` without re-normalising it.
pub(crate) fn as_path_value<'ctx>(state: &CompilerState<'ctx>, text: RuntimeValue<'ctx>) -> RuntimeValue<'ctx> {
    RuntimeValue::new(text.payload(), tag_const(state, TAG_PATH))
}

/// The string behind a `Path`, for operations that work on the text.
pub(crate) fn path_as_string<'ctx>(
    state: &CompilerState<'ctx>,
    path: RuntimeValue<'ctx>,
) -> RuntimeValue<'ctx> {
    RuntimeValue::new(path.payload(), tag_const(state, TAG_STRING))
}

/// `Path(a, b, ...)`: join the arguments, then normalise.
pub(crate) fn emit_pathlib_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.is_empty() {
        return Err(error_at(
            instruction,
            "Path() with no arguments is not supported",
        ));
    }
    // Arguments may themselves be Paths; the payload is a string id either way.
    let mut joined = path_as_string(state, args[0].runtime);
    for arg in &args[1..] {
        let text = path_as_string(state, arg.runtime);
        joined = emit_path_join_step(state, joined, text)?;
    }
    let normalised = emit_pathlib_normalize(state, unit, joined)?;
    Ok(as_path_value(state, normalised))
}

/// `path / other`, which joins and re-normalises.
pub(crate) fn emit_path_truediv<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    left: RuntimeValue<'ctx>,
    right: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // Only a str or another Path joins. Any other right side -- `p / 2` --
    // is CPython's TypeError from the protocol, never its payload read as a
    // string id.
    let joinable = [TAG_STRING, TAG_PATH];
    if let Some(tag) = right.tag().get_zero_extended_constant() {
        if !joinable.contains(&tag) {
            return crate::compiler::emit::protocol::emit_protocol_binary_fallback(state, unit, left, right, "/");
        }
        return emit_path_join(state, unit, left, right);
    }
    let is_text = crate::compiler::emit::protocol::emit_tag_in(state, right.tag(), &joinable)?;
    crate::compiler::emit::protocol::emit_branch_value(
        state,
        unit,
        is_text,
        |state, unit| emit_path_join(state, unit, left, right),
        |state, unit| crate::compiler::emit::protocol::emit_protocol_binary_fallback(state, unit, left, right, "/"),
    )
}

fn emit_path_join<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    left: RuntimeValue<'ctx>,
    right: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let head = path_as_string(state, left);
    let tail = path_as_string(state, right);
    let joined = emit_path_join_step(state, head, tail)?;
    let normalised = emit_pathlib_normalize(state, unit, joined)?;
    Ok(as_path_value(state, normalised))
}

/// `/` when the left tag is only known at runtime: join if it turns out to be a
/// Path, divide otherwise.
///
/// Without this, a Path reaching `/` with an unknown tag -- read back from an
/// instance attribute, a container, or a mixed-return function -- took the
/// numeric path and divided the two string *ids*, producing a plausible-looking
/// number instead of a path.
pub(crate) fn emit_dynamic_truediv<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while dividing".to_owned())?;
    let result_ptr = entry_alloca(state, state.f64_type, "div_result")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "div_result_tag")?;
    let path_bb = state.context.append_basic_block(function, "div_path");
    let numeric_bb = state.context.append_basic_block(function, "div_numeric");
    let after_bb = state.context.append_basic_block(function, "div_after");

    let is_path = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag(),
            tag_const(state, TAG_PATH),
            "div_lhs_is_path",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_path, path_bb, numeric_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(path_bb);
    let joined = emit_path_truediv(state, unit, lhs, rhs)?;
    state
        .builder
        .build_store(result_ptr, joined.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, joined.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    // Two plain numbers divide inline. Anything else -- a complex, None, a
    // container -- asks the protocol, which divides a complex and raises
    // CPython's TypeError for the rest. This arm used to divide any two
    // payloads, so `z / 2` on an untyped complex divided its table id.
    state.builder.position_at_end(numeric_bb);
    const NUMBERS: [u64; 3] = [TAG_INT, TAG_FLOAT, TAG_BOOL];
    let lhs_number = crate::compiler::emit::protocol::emit_tag_in(state, lhs.tag(), &NUMBERS)?;
    let rhs_number = crate::compiler::emit::protocol::emit_tag_in(state, rhs.tag(), &NUMBERS)?;
    let numbers = state.builder.build_and(lhs_number, rhs_number, "div_numbers").map_err(builder_error)?;
    let quotient = crate::compiler::emit::protocol::emit_branch_value(
        state,
        unit,
        numbers,
        |state, _| {
            let quotient = state
                .builder
                .build_float_div(lhs.payload(), rhs.payload(), "div_numeric_result")
                .map_err(builder_error)?;
            Ok(RuntimeValue::new(quotient, tag_const(state, TAG_FLOAT)))
        },
        |state, unit| crate::compiler::emit::protocol::emit_protocol_binary_fallback(state, unit, lhs, rhs, "/"),
    )?;
    state
        .builder
        .build_store(result_ptr, quotient.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, quotient.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue::new(
        state
        .builder
        .build_load(state.f64_type, result_ptr, "div_result_load")
        .map_err(builder_error)?
        .into_float_value(),
        state
        .builder
        .build_load(state.i32_type, tag_ptr, "div_tag_load")
        .map_err(builder_error)?
        .into_int_value(),
    ))
}


/// `path.name` (a plain string) and `path.parent` (another `Path`). Returns the
/// value rather than pushing it, so the caller can merge it with the instance
/// path when the receiver's tag is only known at runtime.
pub(crate) fn emit_path_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    path: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let text = path_as_string(state, path);
    let arg = [StackValueInfo {
        runtime: text,
        known_string_id: None,
        known_tag: Some(TAG_STRING),
        known_argparser_id: None,
            known_global_name: None,
    }];
    match name {
        "name" => emit_path_basename(state, &arg),
        "parent" => {
            let head = emit_path_dirname(state, &arg)?;
            // dirname("a") is "", which as a Path is ".".
            let normalised = emit_pathlib_normalize(state, unit, head)?;
            Ok(as_path_value(state, normalised))
        }
        _ => Err(error_at(
            instruction,
            format!(
                "'Path.{name}' is not supported; only .name and .parent are read as \
                 attributes, and .mkdir()/.exists() as methods"
            ),
        )),
    }
}


/// `Path.open()`: read the whole file and return it as a `TAG_FILE`.
///
/// The file is slurped here rather than kept as a handle, so no descriptor
/// outlives this call and `.read()` becomes a retag. `ftell` gives the size,
/// which keeps this to stdio and away from `struct stat`. A file that cannot be
/// opened traps: there is no `OSError` to raise.
pub(crate) fn emit_path_open<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    path: RuntimeValue<'ctx>,
    binary: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for open"))?;
    let i64_type = state.context.i64_type();

    let text = path_as_string(state, path);
    let (name_buffer, _) = emit_c_string(state, text)?;
    let (mode, _) = intern_cstr_global(state, "rb\0");
    let handle = state
        .builder
        .build_call(state.fopen_fn, &[name_buffer.into(), mode.into()], "fopen")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "fopen returned void"))?
        .into_pointer_value();
    state
        .builder
        .build_call(state.free_fn, &[name_buffer.into()], "open_free_name")
        .map_err(builder_error)?;

    let opened = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            state
                .builder
                .build_ptr_to_int(handle, i64_type, "fopen_as_int")
                .map_err(builder_error)?,
            i64_type.const_zero(),
            "fopen_ok",
        )
        .map_err(builder_error)?;
    let read_bb = state.context.append_basic_block(function, "open_read");
    let fail_bb = state.context.append_basic_block(function, "open_failed");
    state
        .builder
        .build_conditional_branch(opened, read_bb, fail_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(fail_bb);
    emit_trap(state, "pyib: cannot open file")?;

    state.builder.position_at_end(read_bb);
    // SEEK_END is 2, SEEK_SET is 0.
    state
        .builder
        .build_call(
            state.fseek_fn,
            &[
                handle.into(),
                i64_type.const_zero().into(),
                state.i32_type.const_int(2, false).into(),
            ],
            "fseek_end",
        )
        .map_err(builder_error)?;
    let size = state
        .builder
        .build_call(state.ftell_fn, &[handle.into()], "ftell")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "ftell returned void"))?
        .into_int_value();
    state
        .builder
        .build_call(
            state.fseek_fn,
            &[
                handle.into(),
                i64_type.const_zero().into(),
                state.i32_type.const_zero().into(),
            ],
            "fseek_set",
        )
        .map_err(builder_error)?;

    // String lengths are i32 throughout, so a file larger than 2GB would not
    // be representable anyway.
    let size_i32 = state
        .builder
        .build_int_truncate(size, state.i32_type, "file_size")
        .map_err(builder_error)?;
    let alloc_size = state
        .builder
        .build_int_add(size_i32, state.i32_type.const_int(1, false), "file_alloc")
        .map_err(builder_error)?;
    let buffer = emit_str_alloc(state, alloc_size, "file_buf")?;
    let got = state
        .builder
        .build_call(
            state.fread_fn,
            &[
                buffer.into(),
                i64_type.const_int(1, false).into(),
                size.into(),
                handle.into(),
            ],
            "fread",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "fread returned void"))?
        .into_int_value();
    state
        .builder
        .build_call(state.fclose_fn, &[handle.into()], "fclose")
        .map_err(builder_error)?;

    // The count read, not the size asked for: a short read must not leave
    // uninitialised bytes inside the string.
    let got_i32 = state
        .builder
        .build_int_truncate(got, state.i32_type, "file_read")
        .map_err(builder_error)?;
    // Text mode translates `\r\n` and a bare `\r` to `\n`, in the runtime and
    // in place -- the translated string is never longer, so the buffer already
    // fits it. Binary mode ("rb") keeps the bytes as they are.
    let length = if binary {
        got_i32
    } else {
        state
            .builder
            .build_call(
                state.rt.get("pyib_newline_translate"),
                &[buffer.into(), got_i32.into()],
                "newline_translate",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_newline_translate returned void".to_owned())?
            .into_int_value()
    };
    let id = emit_register_string(state, buffer, length)?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_FILE)))
}

/// The mode a single string-literal argument names, or the default read when
/// there is none -- and whether that mode is binary, which decides newline
/// translation on the read.
///
/// Shared by `Path.open` and the builtin `open`, which reach the same two
/// emitters. The value has to be a literal because the result *tag* is settled
/// from it -- see `open_result_from` in `src/ir/tags.rs` -- so a mode only
/// known at runtime has no tag to settle to. `caller` names the function in the
/// refusal.
pub(crate) fn open_mode_arg<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    arg: Option<&StackValueInfo<'ctx>>,
    caller: &str,
) -> Result<(crate::ir::builtins::OpenMode, bool), String> {
    let Some(arg) = arg else {
        return Ok((crate::ir::builtins::OpenMode::Read, false));
    };
    let text = arg
        .known_string_id
        .or_else(|| const_string_id(state, arg.runtime.payload()))
        .map(|id| state.string_values[id].clone())
        .ok_or_else(|| error_at(instruction, format!("{caller} needs a literal mode")))?;
    let mode = crate::ir::builtins::open_mode(&text).ok_or_else(|| {
        error_at(
            instruction,
            format!(
                "{caller} does not model mode '{text}'; \
                 pyib has 'r', 'w' and 'a' (with optional 'b'/'t')"
            ),
        )
    })?;
    Ok((mode, crate::ir::builtins::open_binary(&text)))
}

/// `Path.open("w")` / `Path.open("a")`: a live handle rather than a snapshot.
///
/// The mirror of `emit_path_open`, and deliberately not built the same way. A
/// read can finish inside the call -- slurp the bytes, hand back a string, let
/// the descriptor go -- so it is emitted inline over `fopen`/`fread`/`fclose`.
/// A write cannot: the bytes arrive across later statements, so the handle has
/// to outlive this call, and something has to own it. That owner is
/// `runtime/files.c`, so all of this is one runtime call.
///
/// A path is a string id, which is what `pyib_file_open_write` wants, so
/// nothing has to be copied for libc here either -- the table's buffers are
/// already NUL-terminated.
pub(crate) fn emit_path_open_write<'ctx>(
    state: &mut CompilerState<'ctx>,
    path: RuntimeValue<'ctx>,
    append: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let text = path_as_string(state, path);
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_file_open_write"),
            &[
                text.payload().into(),
                state.i32_type.const_int(append as u64, false).into(),
            ],
            "file_open_write",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_file_open_write returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_WFILE)))
}

/// `f.write(s)`, `f.writelines(xs)` and `f.close()` on a file open for writing.
///
/// `write` answers the character count, matching CPython -- not the byte count
/// that went to the stream, which is what the runtime actually wrote. The two
/// differ for non-ASCII text and it is the character count a program can check
/// against `len()`.
///
/// `writelines` is a loop over the sequence with no separator added, which is
/// the part of its contract people get wrong: it is not `write` with newlines,
/// it is `for line in lines: write(line)`.
pub(crate) fn emit_wfile_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "flush" | "fileno" | "isatty" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("file.{name}() takes no arguments"),
                ));
            }
            let runtime_name = match name {
                "flush" => "pyib_file_flush",
                "fileno" => "pyib_file_fileno",
                _ => "pyib_file_isatty",
            };
            let call = state
                .builder
                .build_call(
                    state.rt.get(runtime_name),
                    &[receiver.payload().into()],
                    if name == "flush" { "" } else { name },
                )
                .map_err(builder_error)?;
            if name == "flush" {
                Ok(none_value(state))
            } else {
                let value = call
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| error_at(instruction, format!("{runtime_name} returned void")))?
                    .into_float_value();
                let tag = if name == "isatty" { TAG_BOOL } else { TAG_INT };
                Ok(RuntimeValue::new(value, tag_const(state, tag)))
            }
        }
        "close" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "file.close() takes no arguments"));
            }
            state
                .builder
                .build_call(
                    state.rt.get("pyib_file_close"),
                    &[receiver.payload().into()],
                    "",
                )
                .map_err(builder_error)?;
            Ok(none_value(state))
        }
        "write" => {
            let [text] = args else {
                return Err(error_at(
                    instruction,
                    format!("file.write() takes one argument, got {}", args.len()),
                ));
            };
            let bad = state.builder.build_int_compare(
                inkwell::IntPredicate::NE,
                text.runtime.tag(), tag_const(state, TAG_STRING), "file_write_bad_type",
            ).map_err(builder_error)?;
            emit_condition_error_check(
                state, unit, instruction, bad, EXC_CODE_TYPE, "write() argument must be str",
            )?;
            let written = emit_wfile_write_one(state, receiver, text.runtime)?;
            let int_tag = tag_const(state, TAG_INT);
            Ok(RuntimeValue::new(written, int_tag))
        }
        "writelines" => {
            let [lines] = args else {
                return Err(error_at(
                    instruction,
                    format!("file.writelines() takes one argument, got {}", args.len()),
                ));
            };
            emit_wfile_writelines(state, receiver, lines.runtime)?;
            Ok(none_value(state))
        }
        _ => Err(error_at(
            instruction,
            format!("a file open for writing has no '{name}'"),
        )),
    }
}

/// One `pyib_file_write`, returning the character count it answered.
fn emit_wfile_write_one<'ctx>(
    state: &mut CompilerState<'ctx>,
    file: RuntimeValue<'ctx>,
    text: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_file_write"),
            &[file.payload().into(), text.payload().into()],
            "file_write",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_file_write returned void".to_owned())?
        .into_float_value())
}

/// `f.writelines(xs)`: every element written in order, nothing between them.
///
/// The walk is `pyib_file_writelines` rather than an emitted loop, for the same
/// reason `pyib_str_join` is C: it is a scan over a list's columns, which the
/// runtime already reaches, and doing it here would mean threading the unit's
/// column pointers through closures that hold the builder.
fn emit_wfile_writelines<'ctx>(
    state: &mut CompilerState<'ctx>,
    file: RuntimeValue<'ctx>,
    lines: RuntimeValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_call(
            state.rt.get("pyib_file_writelines"),
            &[file.payload().into(), lines.payload().into()],
            "",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// A NUL-terminated copy of a heap string, for handing to libc.
///
/// pyib's strings are `(pointer, length)` with no terminator, so every one of
/// them has to be copied before a syscall can see it. The buffer is returned
/// with room for the terminator already accounted for; the caller frees it.
fn emit_c_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    text: RuntimeValue<'ctx>,
) -> Result<(PointerValue<'ctx>, IntValue<'ctx>), String> {
    let id = emit_string_index(state, text, "cstr_id")?;
    let source = emit_string_ptr(state, id)?;
    let len = emit_string_len(state, id)?;
    let size = state
        .builder
        .build_int_add(len, state.i32_type.const_int(1, false), "cstr_size")
        .map_err(builder_error)?;
    let buffer = state
        .builder
        .build_call(state.malloc_fn, &[size.into()], "cstr_buf")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "malloc returned void".to_owned())?
        .into_pointer_value();
    state
        .builder
        .build_call(
            state.memcpy_fn,
            &[buffer.into(), source.into(), len.into()],
            "cstr_copy",
        )
        .map_err(builder_error)?;
    let terminator = unsafe {
        state
            .builder
            .build_gep(state.context.i8_type(), buffer, &[len], "cstr_end")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(terminator, state.context.i8_type().const_zero())
        .map_err(builder_error)?;
    Ok((buffer, len))
}

/// `access(path, F_OK) == 0` as an `i1`: whether the path exists.
///
/// `access` rather than `stat` on purpose -- it answers this one question with
/// an int, where `stat` would mean assuming the layout of `struct stat`. That
/// is also why `is_dir`/`is_file` are still missing: they cannot be answered
/// this way.
fn emit_path_exists_bit<'ctx>(
    state: &mut CompilerState<'ctx>,
    buffer: PointerValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let result = state
        .builder
        .build_call(
            state.access_fn,
            &[buffer.into(), state.i32_type.const_zero().into()],
            "access_f_ok",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "access returned void".to_owned())?
        .into_int_value();
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            result,
            state.i32_type.const_zero(),
            "path_exists",
        )
        .map_err(builder_error)
}

/// `Path.mkdir(parents=..., exist_ok=...)`.
///
/// `parents=True` walks the separators and creates each prefix in turn, exactly
/// as `mkdir -p` does; the intermediate results are not checked, because a real
/// failure will show up when the final component is created.
///
/// Errors are reported through `access` rather than `errno`: after a failed
/// `mkdir`, a path that exists means the directory was already there, which
/// `exist_ok=True` forgives. Anything else traps -- pyib has no `OSError` to
/// raise, and inventing success would be worse than stopping.
pub(crate) fn emit_path_mkdir<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    path: RuntimeValue<'ctx>,
    parents: IntValue<'ctx>,
    exist_ok: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for mkdir"))?;

    let text = path_as_string(state, path);
    let (buffer, len) = emit_c_string(state, text)?;
    // 0o777; the process umask narrows it, as it does for CPython.
    let mode = state.i32_type.const_int(0o777, false);
    let separator = state.context.i8_type().const_int(u64::from(b'/'), false);
    let byte_type = state.context.i8_type();

    // Both flags are tested at runtime rather than folded here. Arguments
    // travel through the operand stack, so by the time a call site sees one it
    // is a load rather than an LLVM constant -- and requiring a literal would
    // refuse `mkdir(parents=flag)` for no good reason.
    {
        let parents_bb = state.context.append_basic_block(function, "mkdir_parents");
        let after_bb = state
            .context
            .append_basic_block(function, "mkdir_after_parents");
        state
            .builder
            .build_conditional_branch(parents, parents_bb, after_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(parents_bb);

        // Every prefix ending at a separator, terminated in place so no second
        // buffer is needed. Starting at 1 keeps a leading "/" from being
        // created as the empty path.
        let index_ptr = entry_alloca(state, state.i32_type, "mkdir_i")?;
        state
            .builder
            .build_store(index_ptr, state.i32_type.const_int(1, false))
            .map_err(builder_error)?;
        emit_counted_loop(state, "mkdir_parents", index_ptr, len, |state| {
            let index = state
                .builder
                .build_load(state.i32_type, index_ptr, "mkdir_index")
                .map_err(builder_error)?
                .into_int_value();
            let slot = unsafe {
                state
                    .builder
                    .build_gep(byte_type, buffer, &[index], "mkdir_slot")
                    .map_err(builder_error)?
            };
            let byte = state
                .builder
                .build_load(byte_type, slot, "mkdir_byte")
                .map_err(builder_error)?
                .into_int_value();
            let is_separator = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    byte,
                    separator,
                    "mkdir_is_sep",
                )
                .map_err(builder_error)?;
            let make_bb = state.context.append_basic_block(function, "mkdir_prefix");
            let skip_bb = state.context.append_basic_block(function, "mkdir_skip");
            state
                .builder
                .build_conditional_branch(is_separator, make_bb, skip_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(make_bb);
            state
                .builder
                .build_store(slot, byte_type.const_zero())
                .map_err(builder_error)?;
            state
                .builder
                .build_call(state.mkdir_fn, &[buffer.into(), mode.into()], "mkdir_parent")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(slot, separator)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(skip_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(skip_bb);
            Ok(())
        })?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(after_bb);
    }

    let result = state
        .builder
        .build_call(state.mkdir_fn, &[buffer.into(), mode.into()], "mkdir_final")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "mkdir returned void"))?
        .into_int_value();
    let failed = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            result,
            state.i32_type.const_zero(),
            "mkdir_failed",
        )
        .map_err(builder_error)?;

    let check_bb = state.context.append_basic_block(function, "mkdir_check");
    let done_bb = state.context.append_basic_block(function, "mkdir_done");
    state
        .builder
        .build_conditional_branch(failed, check_bb, done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(check_bb);
    // A failure whose path now exists is the "already there" case, which
    // `exist_ok` forgives. Asking `access` rather than reading `errno` keeps
    // this to one more call with an int interface.
    let exists = emit_path_exists_bit(state, buffer)?;
    let forgiven = state
        .builder
        .build_and(exists, exist_ok, "mkdir_forgiven")
        .map_err(builder_error)?;
    let trap_bb = state.context.append_basic_block(function, "mkdir_trap");
    state
        .builder
        .build_conditional_branch(forgiven, done_bb, trap_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(trap_bb);
    // Without `exist_ok` CPython raises FileExistsError, and with it any other
    // failure is still real. Neither is expressible as a pyib exception, so the
    // program stops rather than pretending the directory is there.
    emit_trap(state, "pyib: mkdir failed")?;

    state.builder.position_at_end(done_bb);
    state
        .builder
        .build_call(state.free_fn, &[buffer.into()], "mkdir_free")
        .map_err(builder_error)?;
    Ok(none_value(state))
}

/// `Path.exists()`.
pub(crate) fn emit_path_exists<'ctx>(
    state: &mut CompilerState<'ctx>,
    path: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let text = path_as_string(state, path);
    let (buffer, _) = emit_c_string(state, text)?;
    let bit = emit_path_exists_bit(state, buffer)?;
    state
        .builder
        .build_call(state.free_fn, &[buffer.into()], "exists_free")
        .map_err(builder_error)?;
    let value = state
        .builder
        .build_unsigned_int_to_float(bit, state.f64_type, "exists_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(value, tag_const(state, TAG_BOOL)))
}
