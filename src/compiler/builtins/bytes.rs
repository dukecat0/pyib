use super::*;

// `bytes` methods. A `bytes` value is a list row of small ints
// (`TAG_BYTES`), so indexing, slicing, iteration and `len` are the list
// machinery; what lives here is what only bytes have. `decode` is
// `runtime/builtins.c`'s `pyib_bytes_decode_utf8`, which follows CPython's
// UTF-8 decoder including its error positions and replacement rule.

/// A literal str argument's text, lowercased, or `None` when it is not one.
fn literal_text<'ctx>(state: &CompilerState<'ctx>, value: &StackValueInfo<'ctx>) -> Option<String> {
    value
        .known_string_id
        .or_else(|| const_string_id(state, value.runtime.payload()))
        .map(|id| state.string_values[id].to_ascii_lowercase())
}

pub(crate) fn emit_bytes_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "decode" => {}
        "tobytes" | "tolist" => {
            if !args.is_empty() || !names.is_empty() {
                return Err(error_at(instruction, format!("memoryview.{name}() takes no arguments")));
            }
            let status_slot = entry_alloca(state, state.i32_type, "mv_status")?;
            let message_slot = entry_alloca(state, state.f64_type, "mv_msg")?;
            let out = state.builder.build_call(
                state.rt.get("pyib_mv_copy_list"),
                &[receiver.payload().into(), status_slot.into(), message_slot.into()],
                "mv_copy",
            ).map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or_else(|| "pyib_mv_copy_list returned void".to_owned())?.into_float_value();
            let status = state.builder.build_load(state.i32_type, status_slot, "mv_st")
                .map_err(builder_error)?.into_int_value();
            emit_negative_status_raise(state, unit, instruction, status, message_slot, "ValueError")?;
            let out_tag = if name == "tobytes" { TAG_BYTES } else { TAG_LIST };
            return Ok(RuntimeValue::new(out, tag_const(state, out_tag)));
        }
        "release" => {
            if !args.is_empty() || !names.is_empty() {
                return Err(error_at(instruction, "memoryview.release() takes no arguments"));
            }
            state.builder.build_call(
                state.rt.get("pyib_mv_release_view"),
                &[receiver.payload().into()],
                "",
            ).map_err(builder_error)?;
            return Ok(none_value(state));
        }
        "append" => {
            if args.len() != 1 || !names.is_empty() {
                return Err(error_at(instruction, "bytearray.append() takes exactly one argument"));
            }
            state.builder.build_call(
                state.rt.get("pyib_list_append"),
                &[receiver.payload().into(), args[0].runtime.payload().into(), tag_const(state, TAG_INT).into()],
                "",
            ).map_err(builder_error)?;
            return Ok(none_value(state));
        }
        "extend" => {
            if args.len() != 1 || !names.is_empty() {
                return Err(error_at(instruction, "bytearray.extend() takes exactly one argument"));
            }
            let src = args[0].runtime;
            let status_slot = entry_alloca(state, state.i32_type, "ba_ext_status")?;
            let message_slot = entry_alloca(state, state.f64_type, "ba_ext_msg")?;
            let items = state.builder.build_call(
                state.rt.get("pyib_bytes_from"),
                &[src.payload().into(), src.tag().into(), status_slot.into(), message_slot.into()],
                "ba_ext_items",
            ).map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or_else(|| "pyib_bytes_from returned void".to_owned())?.into_float_value();
            let status = state.builder.build_load(state.i32_type, status_slot, "ba_ext_st")
                .map_err(builder_error)?.into_int_value();
            emit_negative_status_raise(state, unit, instruction, status, message_slot, "ValueError")?;
            state.builder.build_call(
                state.rt.get("pyib_list_extend"),
                &[receiver.payload().into(), items.into()],
                "",
            ).map_err(builder_error)?;
            return Ok(none_value(state));
        }
        "pop" => {
            if args.len() > 1 || !names.is_empty() {
                return Err(error_at(instruction, "bytearray.pop() takes at most 1 argument"));
            }
            push_value_info(state, unit, StackValueInfo {
                runtime: receiver, known_tag: Some(TAG_LIST),
                known_string_id: None, known_argparser_id: None, known_global_name: None,
            })?;
            emit_list_method(state, unit, instruction, "pop", args.to_vec())?;
            return pop_value(state, unit);
        }
        "clear" => {
            if !args.is_empty() || !names.is_empty() {
                return Err(error_at(instruction, "bytearray.clear() takes no arguments"));
            }
            push_value(state, unit, receiver)?;
            emit_list_method(state, unit, instruction, "clear", Vec::new())?;
            return pop_value(state, unit);
        }
        "copy" => {
            if !args.is_empty() || !names.is_empty() {
                return Err(error_at(instruction, "bytearray.copy() takes no arguments"));
            }
            let copied = state.builder.build_call(
                state.rt.get("pyib_list_copy"),
                &[receiver.payload().into(), state.context.bool_type().const_zero().into()],
                "ba_copy",
            ).map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or_else(|| "pyib_list_copy returned void".to_owned())?.into_float_value();
            return Ok(RuntimeValue::new(copied, tag_const(state, TAG_BYTEARRAY)));
        }
        "reverse" => {
            if !args.is_empty() || !names.is_empty() {
                return Err(error_at(instruction, "bytearray.reverse() takes no arguments"));
            }
            push_value(state, unit, receiver)?;
            emit_list_method(state, unit, instruction, "reverse", Vec::new())?;
            return pop_value(state, unit);
        }
        _ => return Err(error_at(instruction, format!("bytes.{name}() is not supported"))),
    }
    // `decode(encoding="utf-8", errors="strict")`, each positional or named.
    let positional = args.len() - names.len();
    if positional > 2 {
        return Err(error_at(instruction, "bytes.decode() takes at most 2 arguments"));
    }
    let mut slots: [Option<StackValueInfo<'ctx>>; 2] = [None, None];
    for (i, arg) in args.iter().take(positional).enumerate() {
        slots[i] = Some(*arg);
    }
    for (key, arg) in names.iter().zip(args.iter().skip(positional)) {
        let index = match key.as_str() {
            "encoding" => 0,
            "errors" => 1,
            other => {
                return Err(error_at(
                    instruction,
                    format!("bytes.decode() has no keyword '{other}'"),
                ))
            }
        };
        if slots[index].replace(*arg).is_some() {
            return Err(error_at(instruction, format!("bytes.decode() has multiple values for '{key}'")));
        }
    }
    if let Some(encoding) = &slots[0] {
        let text = literal_text(state, encoding).map(|t| t.replace('_', "-"));
        if !matches!(text.as_deref(), Some("utf-8" | "utf8")) {
            return Err(error_at(
                instruction,
                "bytes.decode: only a literal \"utf-8\" encoding is supported",
            ));
        }
    }
    let mode = match &slots[1] {
        None => 0,
        Some(errors) => match literal_text(state, errors).as_deref() {
            Some("strict") => 0,
            Some("replace") => 1,
            Some("ignore") => 2,
            _ => {
                return Err(error_at(
                    instruction,
                    "bytes.decode: errors must be a literal \"strict\", \"replace\" or \"ignore\"",
                ))
            }
        },
    };
    let status_slot = entry_alloca(state, state.i32_type, "decode_status")?;
    let message_slot = entry_alloca(state, state.f64_type, "decode_message")?;
    let text = state
        .builder
        .build_call(
            state.rt.get("pyib_bytes_decode_utf8"),
            &[
                receiver.payload().into(),
                state.i32_type.const_int(mode, false).into(),
                status_slot.into(),
                message_slot.into(),
            ],
            "decode",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_bytes_decode_utf8 returned void".to_owned())?
        .into_float_value();
    let status = state
        .builder
        .build_load(state.i32_type, status_slot, "decode_status_value")
        .map_err(builder_error)?
        .into_int_value();
    // CPython raises UnicodeDecodeError, a ValueError subclass.
    emit_negative_status_raise(state, unit, instruction, status, message_slot, "UnicodeDecodeError")?;
    Ok(RuntimeValue::new(text, tag_const(state, TAG_STRING)))
}
