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

fn emit_cstr_to_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    ptr: PointerValue<'ctx>,
    trap_msg: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function"))?;
    let i64_type = state.context.i64_type();
    let is_null = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            state
                .builder
                .build_ptr_to_int(ptr, i64_type, "cstr_as_int")
                .map_err(builder_error)?,
            i64_type.const_zero(),
            "cstr_is_null",
        )
        .map_err(builder_error)?;
    let ok_bb = state.context.append_basic_block(function, "cstr_ok");
    let fail_bb = state.context.append_basic_block(function, "cstr_fail");
    state
        .builder
        .build_conditional_branch(is_null, fail_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(fail_bb);
    emit_trap(state, trap_msg)?;
    state.builder.position_at_end(ok_bb);
    let len = state
        .builder
        .build_call(state.strlen_fn, &[ptr.into()], "cstr_len")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "strlen returned void"))?
        .into_int_value();
    let id = emit_register_string(state, ptr, len)?;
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
pub(crate) fn emit_putenv<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}
pub(crate) fn emit_unsetenv<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

/// `os.uname()`, `os.times()` and `os.getloadavg()`.
fn emit_os_tuple<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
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
