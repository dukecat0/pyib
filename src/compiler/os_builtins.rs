use super::*;

// `os` functions that are process state rather than path arithmetic.
//
// The dividing line with `path_builtins.rs` is the one CPython draws: the
// `os.path` functions are pure string transformations, while these ask the
// operating system something. Each is a single libc call whose whole interface
// is an int or a buffer -- the same bar `mkdir` and `access` had to clear, and
// the reason `stat` is still absent.

/// `os.getuid()`.
pub(crate) fn emit_getuid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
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

/// `os.getcwd()`.
///
/// The buffer is `PATH_MAX` and is handed straight to the string table, so the
/// result is an ordinary heap string from that point on. A working directory
/// longer than the buffer, or one that has been unlinked, makes `getcwd`
/// return NULL; there is no `OSError` to raise for either, so it traps rather
/// than reporting a directory the process is not in.
pub(crate) fn emit_getcwd<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for getcwd"))?;
    let capacity = 4096;
    let buffer = emit_malloc(
        state,
        state.i32_type.const_int(capacity, false),
        "cwd_buffer",
    )?;
    let result = state
        .builder
        .build_call(
            state.getcwd_fn,
            &[
                buffer.into(),
                state.context.i64_type().const_int(capacity, false).into(),
            ],
            "getcwd",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "getcwd returned void"))?
        .into_pointer_value();

    let i64_type = state.context.i64_type();
    let succeeded = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            state
                .builder
                .build_ptr_to_int(result, i64_type, "getcwd_as_int")
                .map_err(builder_error)?,
            i64_type.const_zero(),
            "getcwd_ok",
        )
        .map_err(builder_error)?;
    let ok_bb = state.context.append_basic_block(function, "getcwd_ok");
    let fail_bb = state.context.append_basic_block(function, "getcwd_failed");
    state
        .builder
        .build_conditional_branch(succeeded, ok_bb, fail_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(fail_bb);
    emit_trap(state, "pyib: cannot determine the working directory")?;

    state.builder.position_at_end(ok_bb);
    let length = state
        .builder
        .build_call(state.strlen_fn, &[buffer.into()], "cwd_len")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "strlen returned void"))?
        .into_int_value();
    let id = emit_register_string(state, buffer, length)?;
    Ok(RuntimeValue {
        value: id,
        tag: tag_const(state, TAG_STRING),
    })
}
