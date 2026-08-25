use super::*;

// The `readline` module's emitters.
//
// Nearly every member is one runtime call -- the C in `runtime/readline.c`
// wraps GNU readline or libedit, and there is nothing here worth doing in
// builder calls. The only shape that repeats is the optional argument:
// `filename=None` and `function=None` members pass a presence flag beside the
// value so the runtime can tell "no file" from "a file called ''", and the
// getters that answer `str or None` / `function or None` hand back a tag
// through an out-slot rather than pretending every result has one kind.
//
// Availability is decided by the registry (`pyib_readline`, set by build.rs's
// header probe), not by these functions: on a machine without readline this
// file still compiles, but nothing reaches it.
//
// The string arguments are passed through as ids without a compile-time tag
// refusal -- a value the lattice has not settled still carries its id in its
// payload, and refusing it would break programs that are correct. The same
// trust every other string-taking emitter extends to its arguments.

/// A pyib string handed to the runtime as its `double` id -- the shape every
/// pyib string crosses the runtime boundary in (`pyib_str_buffer` reads it).
fn rl_string_arg(value: RuntimeValue<'_>) -> FloatValue<'_> {
    value.payload()
}

pub(crate) fn emit_rl_parse_and_bind<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let text = rl_string_arg(args[0].runtime);
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_parse_and_bind"),
            &[text.into()],
            "rl_parse_and_bind",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_insert_text<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let text = rl_string_arg(args[0].runtime);
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_insert_text"),
            &[text.into()],
            "rl_insert_text",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

/// Members with no arguments whose whole body is one call returning None.
fn emit_rl_void<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    state
        .builder
        .build_call(state.rt.get(name), &[], name)
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_clear_history<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_void(state, "pyib_rl_clear_history")
}

pub(crate) fn emit_rl_redisplay<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_void(state, "pyib_rl_redisplay")
}

/// `read_init_file`, `read_history_file`, `write_history_file`: an optional
/// filename becomes `(id, has_file)`.
fn emit_rl_optional_filename<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let (filename, has_file) = match args.first() {
        Some(arg) => (
            rl_string_arg(arg.runtime),
            state.i32_type.const_int(1, false),
        ),
        None => (
            state.f64_type.const_float(0.0),
            state.i32_type.const_int(0, false),
        ),
    };
    state
        .builder
        .build_call(
            state.rt.get(name),
            &[filename.into(), has_file.into()],
            name,
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_read_init_file<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_optional_filename(state, "pyib_rl_read_init_file", args)
}

pub(crate) fn emit_rl_read_history_file<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_optional_filename(state, "pyib_rl_read_history_file", args)
}

pub(crate) fn emit_rl_write_history_file<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_optional_filename(state, "pyib_rl_write_history_file", args)
}

pub(crate) fn emit_rl_append_history_file<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let (filename, has_file) = match args.get(1) {
        Some(arg) => (
            rl_string_arg(arg.runtime),
            state.i32_type.const_int(1, false),
        ),
        None => (
            state.f64_type.const_float(0.0),
            state.i32_type.const_int(0, false),
        ),
    };
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_append_history_file"),
            &[
                args[0].runtime.payload().into(),
                filename.into(),
                has_file.into(),
            ],
            "rl_append_history",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_add_history<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let line = rl_string_arg(args[0].runtime);
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_add_history"),
            &[line.into()],
            "rl_add_history",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

fn emit_rl_int_result<'ctx>(
    state: &mut CompilerState<'ctx>,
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
    Ok(RuntimeValue::new(value, tag_const(state, TAG_INT)))
}

pub(crate) fn emit_rl_get_current_history_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_int_result(state, "pyib_rl_get_current_history_length")
}

pub(crate) fn emit_rl_get_history_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_int_result(state, "pyib_rl_get_history_length")
}

pub(crate) fn emit_rl_set_history_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_set_history_length"),
            &[args[0].runtime.payload().into()],
            "rl_set_history_length",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_set_auto_history<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    // The payload of a bool or an int is already 0.0/1.0-shaped truthiness, so
    // the conversion to i32 is all the argument needs.
    let enabled = state
        .builder
        .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "rl_auto_hist")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_set_auto_history"),
            &[enabled.into()],
            "rl_set_auto_history",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

/// One-based; the runtime answers None outside the history.
pub(crate) fn emit_rl_get_history_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = state
        .builder
        .build_alloca(state.i32_type, "rl_item_tag")
        .map_err(builder_error)?;
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_rl_get_history_item"),
            &[args[0].runtime.payload().into(), tag_slot.into()],
            "rl_get_history_item",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_rl_get_history_item returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "rl_item_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(value, tag))
}

pub(crate) fn emit_rl_remove_history_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_remove_history_item"),
            &[args[0].runtime.payload().into()],
            "rl_remove_history_item",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_replace_history_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let line = rl_string_arg(args[1].runtime);
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_replace_history_item"),
            &[args[0].runtime.payload().into(), line.into()],
            "rl_replace_history_item",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

/// `set_completer`, `set_startup_hook`, `set_pre_input_hook`: pass the callable
/// through as `(payload, tag)`; None clears, anything but a function or closure
/// traps naming the setter.
fn emit_rl_set_callable<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let (payload, tag) = match args.first() {
        Some(arg) => (arg.runtime.payload(), arg.runtime.tag()),
        None => (state.f64_type.const_float(0.0), tag_const(state, TAG_NONE)),
    };
    state
        .builder
        .build_call(state.rt.get(name), &[payload.into(), tag.into()], name)
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_set_completer<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_set_callable(state, "pyib_rl_set_completer", args)
}

pub(crate) fn emit_rl_set_startup_hook<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_set_callable(state, "pyib_rl_set_startup_hook", args)
}

pub(crate) fn emit_rl_set_pre_input_hook<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_set_callable(state, "pyib_rl_set_pre_input_hook", args)
}

/// `get_completer()` answers `function or None`, so both halves come back
/// selected through the out-slot.
pub(crate) fn emit_rl_get_completer<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = state
        .builder
        .build_alloca(state.i32_type, "rl_completer_tag")
        .map_err(builder_error)?;
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_rl_get_completer"),
            &[tag_slot.into()],
            "rl_get_completer",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_rl_get_completer returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "rl_completer_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(value, tag))
}

pub(crate) fn emit_rl_get_line_buffer<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_rl_get_line_buffer"),
            &[],
            "rl_line_buffer",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_rl_get_line_buffer returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_STRING)))
}

pub(crate) fn emit_rl_get_completer_delims<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_rl_get_completer_delims"),
            &[],
            "rl_delims",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_rl_get_completer_delims returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_STRING)))
}

pub(crate) fn emit_rl_set_completer_delims<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let text = rl_string_arg(args[0].runtime);
    state
        .builder
        .build_call(
            state.rt.get("pyib_rl_set_completer_delims"),
            &[text.into()],
            "rl_set_completer_delims",
        )
        .map_err(builder_error)?;
    Ok(none_value(state))
}

pub(crate) fn emit_rl_get_begidx<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_int_result(state, "pyib_rl_get_begidx")
}

pub(crate) fn emit_rl_get_endidx<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_int_result(state, "pyib_rl_get_endidx")
}

pub(crate) fn emit_rl_get_completion_type<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rl_int_result(state, "pyib_rl_get_completion_type")
}
