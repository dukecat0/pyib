use super::*;

// `os` functions that are process state rather than path arithmetic.
//
// The dividing line with `path_builtins.rs` is the one CPython draws: the
// `os.path` functions are pure string transformations, while these ask the
// operating system something. Each is a single libc call whose whole interface
// is an int or a buffer -- the same bar `mkdir` and `access` had to clear, and
// the reason `stat` is still absent. The tuple-answering ones (`uname`,
// `times`, `getloadavg`) fill a C struct, so they live in runtime/os.c and
// these emitters reduce to the call.

fn emit_int_getter<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    func: FunctionValue<'ctx>,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let val = state
        .builder
        .build_call(func, &[], name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, format!("{name} returned void")))?
        .into_int_value();
    Ok(RuntimeValue::new(
        state
            .builder
            .build_signed_int_to_float(val, state.f64_type, &format!("{name}_f64"))
            .map_err(builder_error)?,
        tag_const(state, TAG_INT),
    ))
}

/// `os.getuid()`.
pub(crate) fn emit_getuid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let uid = state
        .builder
        .build_call(state.getuid_fn, &[], "getuid")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "getuid returned void"))?
        .into_int_value();
    Ok(RuntimeValue::new(
        state
            .builder
            .build_unsigned_int_to_float(uid, state.f64_type, "getuid_f64")
            .map_err(builder_error)?,
        tag_const(state, TAG_FLOAT),
    ))
}

pub(crate) fn emit_getpid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_int_getter(state, instruction, state.getpid_fn, "getpid")
}
pub(crate) fn emit_getppid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_int_getter(state, instruction, state.getppid_fn, "getppid")
}
pub(crate) fn emit_getgid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_int_getter(state, instruction, state.getgid_fn, "getgid")
}
pub(crate) fn emit_getegid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_int_getter(state, instruction, state.getegid_fn, "getegid")
}
pub(crate) fn emit_geteuid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_int_getter(state, instruction, state.geteuid_fn, "geteuid")
}

/// `os.getcwd()`.
pub(crate) fn emit_getcwd<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for getcwd"))?;
    let capacity = 4096;
    let buffer = emit_str_alloc(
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
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

pub(crate) fn emit_strerror<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let code = state
        .builder
        .build_float_to_signed_int(
            args[0].runtime.payload(),
            state.i32_type,
            "strerror_code",
        )
        .map_err(builder_error)?;
    let id = state
        .builder
        .build_call(state.rt.get("pyib_os_strerror"), &[code.into()], "strerror")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_os_strerror returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

pub(crate) fn emit_getlogin<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(state.rt.get("pyib_os_getlogin"), &[], "getlogin")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_os_getlogin returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

pub(crate) fn emit_ctermid<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = string_id(state, "/dev/tty")?;
    runtime_string_value(state, id)
}

fn emit_path_arg_ptr<'ctx>(
    state: &mut CompilerState<'ctx>,
    arg: RuntimeValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let idx = emit_string_index(state, arg, "path_idx")?;
    emit_string_ptr(state, idx)
}

fn emit_check_zero_trap<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    result: IntValue<'ctx>,
    msg: &str,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function"))?;
    let ok = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            result,
            state.i32_type.const_zero(),
            "syscall_ok",
        )
        .map_err(builder_error)?;
    let ok_bb = state.context.append_basic_block(function, "syscall_ok");
    let fail_bb = state.context.append_basic_block(function, "syscall_fail");
    state
        .builder
        .build_conditional_branch(ok, ok_bb, fail_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(fail_bb);
    emit_trap(state, msg)?;
    state.builder.position_at_end(ok_bb);
    Ok(())
}

pub(crate) fn emit_chdir<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let ptr = emit_path_arg_ptr(state, args[0].runtime)?;
    let res = state
        .builder
        .build_call(state.chdir_fn, &[ptr.into()], "chdir")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "chdir returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: chdir failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_getpriority<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let which = state.builder.build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "getpriority_which").map_err(builder_error)?;
    let who = state.builder.build_float_to_signed_int(args[1].runtime.payload(), state.i32_type, "getpriority_who").map_err(builder_error)?;
    let res = state.builder.build_call(state.getpriority_fn, &[which.into(), who.into()], "getpriority").map_err(builder_error)?.try_as_basic_value().basic().ok_or_else(|| error_at(instruction, "getpriority returned void"))?.into_int_value();
    Ok(RuntimeValue::new(state.builder.build_signed_int_to_float(res, state.f64_type, "getpriority_f64").map_err(builder_error)?, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_setpriority<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let which = state.builder.build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "setpriority_which").map_err(builder_error)?;
    let who = state.builder.build_float_to_signed_int(args[1].runtime.payload(), state.i32_type, "setpriority_who").map_err(builder_error)?;
    let prio = state.builder.build_float_to_signed_int(args[2].runtime.payload(), state.i32_type, "setpriority_prio").map_err(builder_error)?;
    let res = state.builder.build_call(state.setpriority_fn, &[which.into(), who.into(), prio.into()], "setpriority").map_err(builder_error)?.try_as_basic_value().basic().ok_or_else(|| error_at(instruction, "setpriority returned void"))?.into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: setpriority failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_mkdir<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let ptr = emit_path_arg_ptr(state, args[0].runtime)?;
    let mode = if args.len() > 1 {
        state
            .builder
            .build_float_to_signed_int(
                args[1].runtime.payload(),
                state.i32_type,
                "mkdir_mode",
            )
            .map_err(builder_error)?
    } else {
        state.i32_type.const_int(0o777, false)
    };
    let res = state
        .builder
        .build_call(state.mkdir_fn, &[ptr.into(), mode.into()], "mkdir")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "mkdir returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: mkdir failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_rmdir<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let ptr = emit_path_arg_ptr(state, args[0].runtime)?;
    let res = state
        .builder
        .build_call(state.rmdir_fn, &[ptr.into()], "rmdir")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "rmdir returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: rmdir failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_unlink<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let ptr = emit_path_arg_ptr(state, args[0].runtime)?;
    let res = state
        .builder
        .build_call(state.unlink_fn, &[ptr.into()], "unlink")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "unlink returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: unlink failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_rename<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let src = emit_path_arg_ptr(state, args[0].runtime)?;
    let dst = emit_path_arg_ptr(state, args[1].runtime)?;
    let res = state
        .builder
        .build_call(state.rename_fn, &[src.into(), dst.into()], "rename")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "rename returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: rename failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_chmod<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let ptr = emit_path_arg_ptr(state, args[0].runtime)?;
    let mode = state
        .builder
        .build_float_to_signed_int(
            args[1].runtime.payload(),
            state.i32_type,
            "chmod_mode",
        )
        .map_err(builder_error)?;
    let res = state
        .builder
        .build_call(state.chmod_fn, &[ptr.into(), mode.into()], "chmod")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "chmod returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: chmod failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_symlink<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let target = emit_path_arg_ptr(state, args[0].runtime)?;
    let link = emit_path_arg_ptr(state, args[1].runtime)?;
    let res = state
        .builder
        .build_call(state.symlink_fn, &[target.into(), link.into()], "symlink")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "symlink returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: symlink failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_link<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let src = emit_path_arg_ptr(state, args[0].runtime)?;
    let dst = emit_path_arg_ptr(state, args[1].runtime)?;
    let res = state
        .builder
        .build_call(state.link_fn, &[src.into(), dst.into()], "link")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "link returned void"))?
        .into_int_value();
    emit_check_zero_trap(state, instruction, res, "pyib: link failed")?;
    Ok(none_value(state))
}

pub(crate) fn emit_readlink<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for readlink"))?;
    let ptr = emit_path_arg_ptr(state, args[0].runtime)?;
    let cap = 4096;
    let buf = emit_str_alloc(state, state.i32_type.const_int(cap, false), "readlink_buf")?;
    let res = state
        .builder
        .build_call(
            state.readlink_fn,
            &[
                ptr.into(),
                buf.into(),
                state.context.i64_type().const_int(cap, false).into(),
            ],
            "readlink",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "readlink returned void"))?
        .into_int_value();
    let failed = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            res,
            state.context.i64_type().const_zero(),
            "readlink_failed",
        )
        .map_err(builder_error)?;
    let ok_bb = state.context.append_basic_block(function, "readlink_ok");
    let fail_bb = state.context.append_basic_block(function, "readlink_fail");
    state
        .builder
        .build_conditional_branch(failed, fail_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(fail_bb);
    emit_trap(state, "pyib: readlink failed")?;
    state.builder.position_at_end(ok_bb);
    let len = state
        .builder
        .build_int_truncate(res, state.i32_type, "readlink_len")
        .map_err(builder_error)?;
    let zero = state.context.i8_type().const_zero();
    let end_ptr = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.context.i8_type(), buf, &[len], "readlink_end")
            .map_err(builder_error)?
    };
    state.builder.build_store(end_ptr, zero).map_err(builder_error)?;
    let id = emit_register_string(state, buf, len)?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

pub(crate) fn emit_access<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let ptr = emit_path_arg_ptr(state, args[0].runtime)?;
    let mode = state
        .builder
        .build_float_to_signed_int(
            args[1].runtime.payload(),
            state.i32_type,
            "access_mode",
        )
        .map_err(builder_error)?;
    let res = state
        .builder
        .build_call(state.access_fn, &[ptr.into(), mode.into()], "access")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "access returned void".to_owned())?
        .into_int_value();
    let ok = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            res,
            state.i32_type.const_zero(),
            "access_ok",
        )
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(
        state
            .builder
            .build_unsigned_int_to_float(ok, state.f64_type, "access_bool")
            .map_err(builder_error)?,
        tag_const(state, TAG_BOOL),
    ))
}

pub(crate) fn emit_cpu_count<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = state
        .builder
        .build_call(state.rt.get("pyib_os_cpu_count"), &[], "cpu_count")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_os_cpu_count returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(val, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_listdir<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let path = if args.is_empty() {
        let id = string_id(state, ".")?;
        runtime_string_value(state, id)?
    } else {
        args[0].runtime
    };
    let list_id = state
        .builder
        .build_call(state.rt.get("pyib_os_listdir"), &[path.payload().into()], "listdir")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_os_listdir returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(list_id, tag_const(state, TAG_LIST)))
}

pub(crate) fn emit_get_exec_path<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let list_id = state
        .builder
        .build_call(state.rt.get("pyib_os_get_exec_path"), &[], "get_exec_path")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_os_get_exec_path returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(list_id, tag_const(state, TAG_LIST)))
}

pub(crate) fn emit_fspath<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    // `os.fspath(x)` returns x itself for a str or bytes, and for a Path the
    // path it wraps -- a Path is a TAG_STRING payload wearing TAG_PATH, so
    // this is a retag, not a copy.
    Ok(RuntimeValue::new(
        args[0].runtime.payload(),
        tag_const(state, TAG_STRING),
    ))
}
pub(crate) fn emit_fsencode<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue::new(args[0].runtime.payload(), tag_const(state, TAG_STRING)))
}
pub(crate) fn emit_fsdecode<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue::new(args[0].runtime.payload(), tag_const(state, TAG_STRING)))
}
fn emit_errno_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    err_slot: PointerValue<'ctx>,
    op_name: &str,
) -> Result<(), String> {
    let err = state
        .builder
        .build_load(state.i32_type, err_slot, "os_errno")
        .map_err(builder_error)?
        .into_int_value();
    let failed = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            err,
            state.i32_type.const_zero(),
            "os_failed",
        )
        .map_err(builder_error)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or_else(|| "missing function for os errno check".to_owned())?;
    let bad = state.context.append_basic_block(function, "os_err");
    let ok = state.context.append_basic_block(function, "os_ok");
    state
        .builder
        .build_conditional_branch(failed, bad, ok)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad);
    let msg = format!("{op_name} failed");
    if state.uses_exceptions {
        let code = state.exc_classes.builtin_code("OSError").unwrap_or(17);
        emit_raise_builtin(state, unit, instruction, code, &msg)?;
    } else {
        emit_trap(state, &format!("pyib: {msg}"))?;
    }
    state.builder.position_at_end(ok);
    Ok(())
}

fn emit_i32_arg<'ctx>(
    state: &mut CompilerState<'ctx>,
    val: RuntimeValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    float_to_i32(state, val.payload(), name)
}

fn emit_i32_to_int<'ctx>(
    state: &mut CompilerState<'ctx>,
    val: IntValue<'ctx>,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue::new(
        state
            .builder
            .build_signed_int_to_float(val, state.f64_type, name)
            .map_err(builder_error)?,
        tag_const(state, TAG_INT),
    ))
}

fn emit_i32_to_bool<'ctx>(
    state: &mut CompilerState<'ctx>,
    val: IntValue<'ctx>,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let nonzero = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            val,
            state.i32_type.const_zero(),
            name,
        )
        .map_err(builder_error)?;
    let as_f64 = state
        .builder
        .build_unsigned_int_to_float(nonzero, state.f64_type, &format!("{name}_f64"))
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(as_f64, tag_const(state, TAG_BOOL)))
}

pub(crate) fn emit_putenv<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let err_slot = entry_alloca(state, state.i32_type, "putenv_err")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_posix_putenv"),
            &[
                args[0].runtime.payload().into(),
                args[1].runtime.payload().into(),
                err_slot.into(),
            ],
            "putenv",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "os.putenv()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_unsetenv<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let err_slot = entry_alloca(state, state.i32_type, "unsetenv_err")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_posix_unsetenv"),
            &[args[0].runtime.payload().into(), err_slot.into()],
            "unsetenv",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "os.unsetenv()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_errno_errorcode<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let dict = state
        .builder
        .build_call(state.rt.get("pyib_errno_errorcode"), &[], "errno_errorcode")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_errno_errorcode returned void")?
        .into_float_value();
    Ok(RuntimeValue::new(dict, tag_const(state, TAG_DICT)))
}

pub(crate) fn emit_errno_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &'static str,
) -> Result<RuntimeValue<'ctx>, String> {
    let raw = state
        .builder
        .build_global_string_ptr(name, "errno_name")
        .map_err(builder_error)?
        .as_pointer_value();
    let found = entry_alloca(state, state.i32_type, "errno_found")?;
    let val = state
        .builder
        .build_call(
            state.rt.get("pyib_errno_value"),
            &[raw.into(), found.into()],
            "errno_val",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_errno_value returned void")?
        .into_int_value();
    emit_i32_to_int(state, val, "errno_val_f64")
}

pub(crate) fn emit_posix_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &'static str,
) -> Result<RuntimeValue<'ctx>, String> {
    let raw = state
        .builder
        .build_global_string_ptr(name, "posix_const_name")
        .map_err(builder_error)?
        .as_pointer_value();
    let found = entry_alloca(state, state.i32_type, "posix_const_found")?;
    let val = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_const"),
            &[raw.into(), found.into()],
            "posix_const_val",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_posix_const returned void")?
        .into_int_value();
    Ok(RuntimeValue::new(
        state
            .builder
            .build_signed_int_to_float(val, state.f64_type, "posix_const_f64")
            .map_err(builder_error)?,
        tag_const(state, TAG_INT),
    ))
}

pub(crate) fn emit_posix_open<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let flags = emit_i32_arg(state, args[1].runtime, "open_flags")?;
    let mode = if args.len() >= 3 {
        emit_i32_arg(state, args[2].runtime, "open_mode")?
    } else {
        state.i32_type.const_int(0o777, false)
    };
    let err_slot = entry_alloca(state, state.i32_type, "open_err")?;
    let fd = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_open"),
            &[
                args[0].runtime.payload().into(),
                flags.into(),
                mode.into(),
                err_slot.into(),
            ],
            "posix_open",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_open returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.open()")?;
    emit_i32_to_int(state, fd, "posix_open_f64")
}

pub(crate) fn emit_posix_read<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "read_fd")?;
    let n = emit_i32_arg(state, args[1].runtime, "read_n")?;
    let err_slot = entry_alloca(state, state.i32_type, "read_err")?;
    let bytes = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_read"),
            &[fd.into(), n.into(), err_slot.into()],
            "posix_read",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_read returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.read()")?;
    Ok(RuntimeValue::new(bytes, tag_const(state, TAG_BYTES)))
}

pub(crate) fn emit_posix_write<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "write_fd")?;
    let err_slot = entry_alloca(state, state.i32_type, "write_err")?;
    let wrote = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_write"),
            &[
                fd.into(),
                args[1].runtime.payload().into(),
                args[1].runtime.tag().into(),
                err_slot.into(),
            ],
            "posix_write",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_write returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.write()")?;
    emit_i32_to_int(state, wrote, "posix_write_f64")
}

pub(crate) fn emit_posix_close<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "close_fd")?;
    let err_slot = entry_alloca(state, state.i32_type, "close_err")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_posix_close"),
            &[fd.into(), err_slot.into()],
            "posix_close",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "os.close()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_posix_lseek<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "lseek_fd")?;
    let whence = emit_i32_arg(state, args[2].runtime, "lseek_whence")?;
    let err_slot = entry_alloca(state, state.i32_type, "lseek_err")?;
    let pos = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_lseek"),
            &[
                fd.into(),
                args[1].runtime.payload().into(),
                whence.into(),
                err_slot.into(),
            ],
            "posix_lseek",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_lseek returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.lseek()")?;
    Ok(RuntimeValue::new(pos, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_posix_dup<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "dup_fd")?;
    let err_slot = entry_alloca(state, state.i32_type, "dup_err")?;
    let out = state
        .builder
        .build_call(state.rt.get("pyib_posix_dup"), &[fd.into(), err_slot.into()], "posix_dup")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_dup returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.dup()")?;
    emit_i32_to_int(state, out, "posix_dup_f64")
}

pub(crate) fn emit_posix_dup2<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "dup2_fd")?;
    let fd2 = emit_i32_arg(state, args[1].runtime, "dup2_fd2")?;
    let err_slot = entry_alloca(state, state.i32_type, "dup2_err")?;
    let out = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_dup2"),
            &[fd.into(), fd2.into(), err_slot.into()],
            "posix_dup2",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_dup2 returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.dup2()")?;
    emit_i32_to_int(state, out, "posix_dup2_f64")
}

pub(crate) fn emit_posix_pipe<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let err_slot = entry_alloca(state, state.i32_type, "pipe_err")?;
    let tup = state
        .builder
        .build_call(state.rt.get("pyib_posix_pipe"), &[err_slot.into()], "posix_pipe")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_pipe returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.pipe()")?;
    Ok(RuntimeValue::new(tup, tag_const(state, TAG_TUPLE)))
}

pub(crate) fn emit_posix_isatty<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "isatty_fd")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_posix_isatty"), &[fd.into()], "posix_isatty")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_isatty returned void"))?
        .into_int_value();
    emit_i32_to_bool(state, res, "posix_isatty_bool")
}

pub(crate) fn emit_posix_ftruncate<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "ftruncate_fd")?;
    let err_slot = entry_alloca(state, state.i32_type, "ftruncate_err")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_posix_ftruncate"),
            &[fd.into(), args[1].runtime.payload().into(), err_slot.into()],
            "posix_ftruncate",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "os.ftruncate()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_posix_fsync<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "fsync_fd")?;
    let err_slot = entry_alloca(state, state.i32_type, "fsync_err")?;
    state
        .builder
        .build_call(state.rt.get("pyib_posix_fsync"), &[fd.into(), err_slot.into()], "posix_fsync")
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "os.fsync()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_posix_umask<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let mask = emit_i32_arg(state, args[0].runtime, "umask_mask")?;
    let prev = state
        .builder
        .build_call(state.rt.get("pyib_posix_umask"), &[mask.into()], "posix_umask")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_umask returned void"))?
        .into_int_value();
    emit_i32_to_int(state, prev, "posix_umask_f64")
}

pub(crate) fn emit_posix_fork<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let err_slot = entry_alloca(state, state.i32_type, "fork_err")?;
    let pid = state
        .builder
        .build_call(state.rt.get("pyib_posix_fork"), &[err_slot.into()], "posix_fork")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_fork returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.fork()")?;
    emit_i32_to_int(state, pid, "posix_fork_f64")
}

pub(crate) fn emit_posix_waitpid<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let pid = emit_i32_arg(state, args[0].runtime, "waitpid_pid")?;
    let options = if args.len() >= 2 {
        emit_i32_arg(state, args[1].runtime, "waitpid_opts")?
    } else {
        state.i32_type.const_zero()
    };
    let err_slot = entry_alloca(state, state.i32_type, "waitpid_err")?;
    let tup = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_waitpid"),
            &[pid.into(), options.into(), err_slot.into()],
            "posix_waitpid",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_waitpid returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.waitpid()")?;
    Ok(RuntimeValue::new(tup, tag_const(state, TAG_TUPLE)))
}

pub(crate) fn emit_posix_exit<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let status = emit_i32_arg(state, args[0].runtime, "exit_status")?;
    state
        .builder
        .build_call(state.rt.get("pyib_posix_exit"), &[status.into()], "")
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_posix_kill<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let pid = emit_i32_arg(state, args[0].runtime, "kill_pid")?;
    let sig = emit_i32_arg(state, args[1].runtime, "kill_sig")?;
    let err_slot = entry_alloca(state, state.i32_type, "kill_err")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_posix_kill"),
            &[pid.into(), sig.into(), err_slot.into()],
            "posix_kill",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "os.kill()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_posix_getpgrp<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let res = state
        .builder
        .build_call(state.rt.get("pyib_posix_getpgrp"), &[], "posix_getpgrp")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_getpgrp returned void"))?
        .into_int_value();
    emit_i32_to_int(state, res, "posix_getpgrp_f64")
}

pub(crate) fn emit_posix_setsid<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let err_slot = entry_alloca(state, state.i32_type, "setsid_err")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_posix_setsid"), &[err_slot.into()], "posix_setsid")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_setsid returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.setsid()")?;
    emit_i32_to_int(state, res, "posix_setsid_f64")
}

pub(crate) fn emit_posix_wifexited<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let status = emit_i32_arg(state, args[0].runtime, "wifexited_st")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_posix_wifexited"), &[status.into()], "posix_wifexited")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_wifexited returned void"))?
        .into_int_value();
    emit_i32_to_bool(state, res, "posix_wifexited_bool")
}

pub(crate) fn emit_posix_wexitstatus<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let status = emit_i32_arg(state, args[0].runtime, "wexitstatus_st")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_posix_wexitstatus"), &[status.into()], "posix_wexitstatus")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_wexitstatus returned void"))?
        .into_int_value();
    emit_i32_to_int(state, res, "posix_wexitstatus_f64")
}

pub(crate) fn emit_posix_wifsignaled<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let status = emit_i32_arg(state, args[0].runtime, "wifsignaled_st")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_posix_wifsignaled"), &[status.into()], "posix_wifsignaled")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_wifsignaled returned void"))?
        .into_int_value();
    emit_i32_to_bool(state, res, "posix_wifsignaled_bool")
}

pub(crate) fn emit_posix_wtermsig<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let status = emit_i32_arg(state, args[0].runtime, "wtermsig_st")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_posix_wtermsig"), &[status.into()], "posix_wtermsig")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_wtermsig returned void"))?
        .into_int_value();
    emit_i32_to_int(state, res, "posix_wtermsig_f64")
}

fn emit_posix_stat_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    path: FloatValue<'ctx>,
    follow: i32,
    fd: IntValue<'ctx>,
    is_fd: i32,
    op_name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let err_slot = entry_alloca(state, state.i32_type, "stat_err")?;
    let tup = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_stat_tuple"),
            &[
                path.into(),
                state.i32_type.const_int(follow as u64, false).into(),
                fd.into(),
                state.i32_type.const_int(is_fd as u64, false).into(),
                err_slot.into(),
            ],
            "posix_stat",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_stat_tuple returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, op_name)?;
    Ok(RuntimeValue::new(tup, tag_const(state, TAG_TUPLE)))
}

pub(crate) fn emit_posix_stat<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_posix_stat_call(
        state,
        unit,
        instruction,
        args[0].runtime.payload(),
        1,
        state.i32_type.const_zero(),
        0,
        "os.stat()",
    )
}

pub(crate) fn emit_posix_lstat<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_posix_stat_call(
        state,
        unit,
        instruction,
        args[0].runtime.payload(),
        0,
        state.i32_type.const_zero(),
        0,
        "os.lstat()",
    )
}

pub(crate) fn emit_posix_fstat<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "fstat_fd")?;
    emit_posix_stat_call(
        state,
        unit,
        instruction,
        state.f64_type.const_zero(),
        1,
        fd,
        1,
        "os.fstat()",
    )
}

/// `os.uname()`, `os.times()` and `os.getloadavg()`.
fn emit_os_tuple<'ctx>(
    state: &mut CompilerState<'ctx>,
    _instruction: &PyInstruction,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(state.rt.get(name), &[], name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_TUPLE)))
}
/// `os.uname()`
pub(crate) fn emit_os_uname<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_os_tuple(state, instruction, "pyib_os_uname")
}
/// `os.times()`
pub(crate) fn emit_os_times<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_os_tuple(state, instruction, "pyib_os_times")
}
/// `os.getloadavg()`
pub(crate) fn emit_os_getloadavg<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_os_tuple(state, instruction, "pyib_os_getloadavg")
}

fn emit_named_c_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    rt_fn: &'static str,
    name: &'static str,
) -> Result<RuntimeValue<'ctx>, String> {
    let raw = state
        .builder
        .build_global_string_ptr(name, "c_const_name")
        .map_err(builder_error)?
        .as_pointer_value();
    let found = entry_alloca(state, state.i32_type, "c_const_found")?;
    let val = state
        .builder
        .build_call(
            state.rt.get(rt_fn),
            &[raw.into(), found.into()],
            "c_const_val",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{rt_fn} returned void"))?
        .into_int_value();
    emit_i32_to_int(state, val, "c_const_f64")
}

pub(crate) fn emit_fcntl_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &'static str,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_named_c_const(state, "pyib_fcntl_const", name)
}

pub(crate) fn emit_signal_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &'static str,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_named_c_const(state, "pyib_signal_const", name)
}

fn emit_posix_exec_common<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    path: RuntimeValue<'ctx>,
    argv: RuntimeValue<'ctx>,
    use_path: i32,
    env: Option<RuntimeValue<'ctx>>,
    op_name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let (env_val, has_env) = match env {
        Some(e) => (e.payload(), 1),
        None => (state.f64_type.const_zero(), 0),
    };
    let err_slot = entry_alloca(state, state.i32_type, "exec_err")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_execv"),
            &[
                path.payload().into(),
                argv.payload().into(),
                argv.tag().into(),
                state.i32_type.const_int(use_path as u64, false).into(),
                env_val.into(),
                state.i32_type.const_int(has_env as u64, false).into(),
                err_slot.into(),
            ],
            "posix_exec",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, op_name)?;
    Ok(none_value(state))
}

pub(crate) fn emit_posix_execv<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_posix_exec_common(state, unit, instruction, args[0].runtime, args[1].runtime, 0, None, "os.execv()")
}

pub(crate) fn emit_posix_execvp<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_posix_exec_common(state, unit, instruction, args[0].runtime, args[1].runtime, 1, None, "os.execvp()")
}

pub(crate) fn emit_posix_execve<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_posix_exec_common(
        state,
        unit,
        instruction,
        args[0].runtime,
        args[1].runtime,
        0,
        Some(args[2].runtime),
        "os.execve()",
    )
}

pub(crate) fn emit_posix_scandir_entries<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let err_slot = entry_alloca(state, state.i32_type, "scandir_err")?;
    let list = state
        .builder
        .build_call(
            state.rt.get("pyib_posix_scandir_entries"),
            &[args[0].runtime.payload().into(), err_slot.into()],
            "posix_scandir",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_posix_scandir_entries returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "os.scandir()")?;
    Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
}

fn emit_fcntl_or_ioctl<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    is_ioctl: i32,
    op_name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "fcntl_fd")?;
    let req = args[1].runtime.payload();
    let (buf_payload, buf_tag) = if args.len() >= 3 {
        (args[2].runtime.payload(), args[2].runtime.tag())
    } else {
        (state.f64_type.const_zero(), tag_const(state, TAG_INT))
    };
    let mutate = if args.len() >= 4 {
        let b = state
            .builder
            .build_float_to_signed_int(args[3].runtime.payload(), state.i32_type, "ioctl_mut")
            .map_err(builder_error)?;
        state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                b,
                state.i32_type.const_zero(),
                "ioctl_mut_bool",
            )
            .map_err(builder_error)?
    } else {
        state.context.bool_type().const_all_ones()
    };
    let mutate_i32 = state
        .builder
        .build_int_z_extend(mutate, state.i32_type, "ioctl_mut_i32")
        .map_err(builder_error)?;
    let err_slot = entry_alloca(state, state.i32_type, "fcntl_err")?;
    let tag_slot = entry_alloca(state, state.i32_type, "fcntl_out_tag")?;
    let res = state
        .builder
        .build_call(
            state.rt.get("pyib_fcntl_buf"),
            &[
                fd.into(),
                req.into(),
                buf_payload.into(),
                buf_tag.into(),
                state.i32_type.const_int(is_ioctl as u64, false).into(),
                mutate_i32.into(),
                err_slot.into(),
                tag_slot.into(),
            ],
            "fcntl_call",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_fcntl_buf returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, op_name)?;
    let out_tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "fcntl_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(res, out_tag))
}

pub(crate) fn emit_fcntl_fcntl<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_fcntl_or_ioctl(state, unit, instruction, args, 0, "fcntl.fcntl()")
}

pub(crate) fn emit_fcntl_ioctl<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_fcntl_or_ioctl(state, unit, instruction, args, 1, "fcntl.ioctl()")
}

pub(crate) fn emit_fcntl_flock<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "flock_fd")?;
    let op = emit_i32_arg(state, args[1].runtime, "flock_op")?;
    let err_slot = entry_alloca(state, state.i32_type, "flock_err")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_fcntl_flock"),
            &[fd.into(), op.into(), err_slot.into()],
            "fcntl_flock",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "fcntl.flock()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_fcntl_lockf<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fd = emit_i32_arg(state, args[0].runtime, "lockf_fd")?;
    let cmd = emit_i32_arg(state, args[1].runtime, "lockf_cmd")?;
    let length = if args.len() >= 3 {
        args[2].runtime.payload()
    } else {
        state.f64_type.const_zero()
    };
    let start = if args.len() >= 4 {
        args[3].runtime.payload()
    } else {
        state.f64_type.const_zero()
    };
    let whence = if args.len() >= 5 {
        emit_i32_arg(state, args[4].runtime, "lockf_whence")?
    } else {
        state.i32_type.const_zero()
    };
    let err_slot = entry_alloca(state, state.i32_type, "lockf_err")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_fcntl_lockf"),
            &[fd.into(), cmd.into(), length.into(), start.into(), whence.into(), err_slot.into()],
            "fcntl_lockf",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "fcntl.lockf()")?;
    Ok(none_value(state))
}

fn emit_signal_kind_value<'ctx>(
    state: &CompilerState<'ctx>,
    kind: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let is_other = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            kind,
            state.i32_type.const_int(2, false),
            "sig_kind_other",
        )
        .map_err(builder_error)?;
    let int_val = state
        .builder
        .build_signed_int_to_float(kind, state.f64_type, "sig_kind_f64")
        .map_err(builder_error)?;
    let payload = state
        .builder
        .build_select(is_other, state.f64_type.const_zero(), int_val, "sig_kind_payload")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_select(
            is_other,
            tag_const(state, TAG_NONE),
            tag_const(state, TAG_INT),
            "sig_kind_tag",
        )
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

pub(crate) fn emit_signal_getsignal<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let sig = emit_i32_arg(state, args[0].runtime, "getsig_num")?;
    let err_slot = entry_alloca(state, state.i32_type, "getsig_err")?;
    let kind_slot = entry_alloca(state, state.i32_type, "getsig_kind")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_signal_getsignal"),
            &[sig.into(), err_slot.into(), kind_slot.into()],
            "sig_get",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "signal.getsignal()")?;
    let kind = state
        .builder
        .build_load(state.i32_type, kind_slot, "sig_kind")
        .map_err(builder_error)?
        .into_int_value();
    emit_signal_kind_value(state, kind)
}

pub(crate) fn emit_signal_signal<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let sig = emit_i32_arg(state, args[0].runtime, "sig_num")?;
    let handler = emit_i32_arg(state, args[1].runtime, "sig_handler")?;
    let err_slot = entry_alloca(state, state.i32_type, "sig_err")?;
    let prev_slot = entry_alloca(state, state.i32_type, "sig_prev")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_signal_set_simple"),
            &[sig.into(), handler.into(), err_slot.into(), prev_slot.into()],
            "sig_set",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "signal.signal()")?;
    let prev = state
        .builder
        .build_load(state.i32_type, prev_slot, "sig_prev_kind")
        .map_err(builder_error)?
        .into_int_value();
    emit_signal_kind_value(state, prev)
}

pub(crate) fn emit_signal_raise<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let sig = emit_i32_arg(state, args[0].runtime, "raise_sig")?;
    let err_slot = entry_alloca(state, state.i32_type, "raise_sig_err")?;
    let _ = state
        .builder
        .build_call(state.rt.get("pyib_signal_raise"), &[sig.into(), err_slot.into()], "sig_raise")
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "signal.raise_signal()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_signal_alarm<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let sec = emit_i32_arg(state, args[0].runtime, "alarm_sec")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_signal_alarm"), &[sec.into()], "sig_alarm")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_signal_alarm returned void"))?
        .into_int_value();
    emit_i32_to_int(state, res, "sig_alarm_f64")
}

pub(crate) fn emit_signal_pause<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let _ = state
        .builder
        .build_call(state.rt.get("pyib_signal_pause"), &[], "sig_pause")
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_signal_strsignal<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let sig = emit_i32_arg(state, args[0].runtime, "strsig_num")?;
    let found_slot = entry_alloca(state, state.i32_type, "strsig_found")?;
    let text = state
        .builder
        .build_call(
            state.rt.get("pyib_signal_strsignal"),
            &[sig.into(), found_slot.into()],
            "sig_str",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_signal_strsignal returned void"))?
        .into_float_value();
    let found = state
        .builder
        .build_load(state.i32_type, found_slot, "strsig_ok")
        .map_err(builder_error)?
        .into_int_value();
    let ok = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            found,
            state.i32_type.const_zero(),
            "strsig_has",
        )
        .map_err(builder_error)?;
    let payload = state
        .builder
        .build_select(ok, text, state.f64_type.const_zero(), "strsig_payload")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_select(
            ok,
            tag_const(state, TAG_STRING),
            tag_const(state, TAG_NONE),
            "strsig_tag",
        )
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

pub(crate) fn emit_signal_valid_signals<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let set_id = state
        .builder
        .build_call(state.rt.get("pyib_signal_valid_signals"), &[], "sig_valid")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_signal_valid_signals returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(set_id, tag_const(state, TAG_SET)))
}

pub(crate) fn emit_mmap_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &'static str,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_named_c_const(state, "pyib_mmap_const", name)
}

pub(crate) fn emit_mmap_open<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let fileno = emit_i32_arg(state, args[0].runtime, "mmap_fd")?;
    let length = args[1].runtime.payload();
    let flags = emit_i32_arg(state, args[2].runtime, "mmap_flags")?;
    let prot = emit_i32_arg(state, args[3].runtime, "mmap_prot")?;
    let access = emit_i32_arg(state, args[4].runtime, "mmap_access")?;
    let offset = args[5].runtime.payload();
    let err_slot = entry_alloca(state, state.i32_type, "mmap_open_err")?;
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_open"),
            &[
                fileno.into(),
                length.into(),
                flags.into(),
                prot.into(),
                access.into(),
                offset.into(),
                err_slot.into(),
            ],
            "mmap_open",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_open returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "mmap.mmap()")?;
    emit_i32_to_int(state, id, "mmap_id_f64")
}

pub(crate) fn emit_mmap_close<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_close_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_close_err")?;
    let _ = state
        .builder
        .build_call(state.rt.get("pyib_mmap_close"), &[id.into(), err_slot.into()], "mmap_close")
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "mmap.close()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_mmap_is_closed<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_closed_id")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_mmap_is_closed"), &[id.into()], "mmap_is_closed")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_is_closed returned void"))?
        .into_int_value();
    emit_i32_to_bool(state, res, "mmap_is_closed_bool")
}

pub(crate) fn emit_mmap_len<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_len_id")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_mmap_len"), &[id.into()], "mmap_len")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_len returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(res, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_mmap_size<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_size_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_size_err")?;
    let res = state
        .builder
        .build_call(state.rt.get("pyib_mmap_size"), &[id.into(), err_slot.into()], "mmap_size")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_size returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "mmap.size()")?;
    Ok(RuntimeValue::new(res, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_mmap_read<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_read_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_read_err")?;
    let res = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_read"),
            &[id.into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), err_slot.into()],
            "mmap_read",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_read returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "mmap.read()")?;
    Ok(RuntimeValue::new(res, tag_const(state, TAG_BYTES)))
}

pub(crate) fn emit_mmap_write<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_write_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_write_err")?;
    let res = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_write"),
            &[
                id.into(),
                args[1].runtime.payload().into(),
                args[2].runtime.payload().into(),
                args[2].runtime.tag().into(),
                err_slot.into(),
            ],
            "mmap_write",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_write returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "mmap.write()")?;
    emit_i32_to_int(state, res, "mmap_write_f64")
}

pub(crate) fn emit_mmap_get_byte<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_getb_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_getb_err")?;
    let res = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_get_byte"),
            &[id.into(), args[1].runtime.payload().into(), err_slot.into()],
            "mmap_get_byte",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_get_byte returned void"))?
        .into_int_value();
    emit_errno_check(state, unit, instruction, err_slot, "mmap.__getitem__()")?;
    emit_i32_to_int(state, res, "mmap_getb_f64")
}

pub(crate) fn emit_mmap_set_byte<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_setb_id")?;
    let val = emit_i32_arg(state, args[2].runtime, "mmap_setb_val")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_setb_err")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_set_byte"),
            &[id.into(), args[1].runtime.payload().into(), val.into(), err_slot.into()],
            "mmap_set_byte",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "mmap.__setitem__()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_mmap_move<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_move_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_move_err")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_move"),
            &[
                id.into(),
                args[1].runtime.payload().into(),
                args[2].runtime.payload().into(),
                args[3].runtime.payload().into(),
                err_slot.into(),
            ],
            "mmap_move",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "mmap.move()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_mmap_find<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_find_id")?;
    let rev = emit_i32_arg(state, args[4].runtime, "mmap_find_rev")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_find_err")?;
    let res = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_find"),
            &[
                id.into(),
                args[1].runtime.payload().into(),
                args[1].runtime.tag().into(),
                args[2].runtime.payload().into(),
                args[3].runtime.payload().into(),
                rev.into(),
                err_slot.into(),
            ],
            "mmap_find",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_mmap_find returned void"))?
        .into_float_value();
    emit_errno_check(state, unit, instruction, err_slot, "mmap.find()")?;
    Ok(RuntimeValue::new(res, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_mmap_flush<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_flush_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_flush_err")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_flush"),
            &[id.into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), err_slot.into()],
            "mmap_flush",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "mmap.flush()")?;
    Ok(none_value(state))
}

pub(crate) fn emit_mmap_resize<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = emit_i32_arg(state, args[0].runtime, "mmap_resize_id")?;
    let err_slot = entry_alloca(state, state.i32_type, "mmap_resize_err")?;
    let _ = state
        .builder
        .build_call(
            state.rt.get("pyib_mmap_resize"),
            &[id.into(), args[1].runtime.payload().into(), err_slot.into()],
            "mmap_resize",
        )
        .map_err(builder_error)?;
    emit_errno_check(state, unit, instruction, err_slot, "mmap.resize()")?;
    Ok(none_value(state))
}

