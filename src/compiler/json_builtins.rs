use super::*;

// The `json` module's decoding half: `json.loads(s)` and `json.load(fp)`.
//
// The scan is `runtime/json.c`; this file is the boundary. The result's tag is
// only known at run time -- a document may be an object, an array or a bare
// number -- so both functions are registered untagged and hand back the tag the
// runtime reports. After that the value is an ordinary dict, list, str, int,
// float, bool or None.
//
// A non-str argument raises TypeError, and a malformed document raises
// ValueError carrying CPython's JSONDecodeError text ("Expecting value: line 1 column 1 (char 0)"). CPython raises
// `json.JSONDecodeError`, a ValueError subclass; `except ValueError` catches
// both, while `except json.JSONDecodeError` does not resolve here. In a program
// with no exception handling at all the runtime prints that last traceback
// line and exits with status 1, which is what CPython's uncaught error does
// apart from the traceback above it.
//
// Not provided: `bytes` input (a TypeError here), the decoder hooks (`object_hook`,
// `parse_float`, `parse_int`, `parse_constant`, `object_pairs_hook`), `cls=`
// and `strict=False`. None is accepted as a keyword, so each is a compile-time
// "unexpected keyword" rather than being silently ignored.

/// Decode `source`, raising TypeError when it is not a str and ValueError when
/// it is not a well-formed document. The runtime checks the tag, so a value
/// whose kind is only known at run time -- a field of another decoded
/// document, say -- is handled the same way as a str literal.
fn emit_decode<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    source: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = entry_alloca(state, state.i32_type, "json_tag_slot")?;
    let message_slot = entry_alloca(state, state.f64_type, "json_message_slot")?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_json_loads"),
            &[source.payload().into(), source.tag().into(), tag_slot.into(), message_slot.into()],
            "json_value",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_json_loads returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "json_tag")
        .map_err(builder_error)?
        .into_int_value();

    emit_negative_status_raise(state, unit, instruction, tag, message_slot, "json.decoder.JSONDecodeError")?;
    Ok(RuntimeValue::new(payload, tag))
}

/// Raise when a runtime call reported failure through a negative `status`:
/// -1 is ValueError, -2 TypeError, -3 IndexError and -4 KeyError, with the message the call left in
/// `message_slot`. Shared by `json.loads` and `dict(pairs)`, whose runtime
/// halves build CPython's exact text. A program with no exception handling
/// prints `<uncaught_value_error>: message` (TypeError for -2) and exits 1.
pub(crate) fn emit_negative_status_raise<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    tag: IntValue<'ctx>,
    message_slot: PointerValue<'ctx>,
    uncaught_value_error: &str,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for a runtime status"))?;
    let failed = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLT, tag, state.i32_type.const_zero(), "status_failed")
        .map_err(builder_error)?;
    let bad_bb = state.context.append_basic_block(function, "status_bad");
    let ok_bb = state.context.append_basic_block(function, "status_ok");
    state
        .builder
        .build_conditional_branch(failed, bad_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bad_bb);
    let message = state
        .builder
        .build_load(state.f64_type, message_slot, "status_message")
        .map_err(builder_error)?
        .into_float_value();
    if state.uses_exceptions {
        let type_error = state
            .exc_classes
            .builtin_code("TypeError")
            .ok_or("missing TypeError")?;
        // -1 ValueError, -2 TypeError, -3 IndexError, -4 KeyError.
        let index_error = state.exc_classes.builtin_code("IndexError").ok_or("missing IndexError")?;
        let key_error = state.exc_classes.builtin_code("KeyError").ok_or("missing KeyError")?;
        let mut code = state.i32_type.const_int(EXC_CODE_VALUE, false);
        for (status, class) in [(-2i64, type_error), (-3, index_error), (-4, key_error)] {
            let matches = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    tag,
                    state.i32_type.const_int(status as u64, true),
                    "status_kind",
                )
                .map_err(builder_error)?;
            code = state
                .builder
                .build_select(matches, state.i32_type.const_int(class, false), code, "status_error_code")
                .map_err(builder_error)?
                .into_int_value();
        }
        let instance = emit_construct_exception(
            state,
            unit,
            code,
            &[StackValueInfo {
                runtime: RuntimeValue::new(message, tag_const(state, TAG_STRING)),
                known_tag: Some(TAG_STRING),
                known_string_id: None,
                known_argparser_id: None,
                known_global_name: None,
            }],
        )?;
        let instance_id = emit_id_index(state, instance.payload(), "status_error_instance")?;
        store_raised(state, code, instance_id)?;
        emit_raise_transfer(state, unit, instruction)?;
    } else {
        let (name, length) = intern_cstr_global(state, uncaught_value_error);
        let length = state.i32_type.const_int(length as u64, false);
        state
            .builder
            .build_call(
                state.rt.get("pyib_fail_status"),
                &[tag.into(), name.into(), length.into(), message.into()],
                "",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }
    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// `json.loads(s)`.
pub(crate) fn emit_json_loads<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_decode(state, unit, instruction, args[0].runtime)
}

/// `json.load(fp)`: a file opened for reading, whose payload is already the
/// text it holds (see `TAG_FILE`), so it decodes as that str.
pub(crate) fn emit_json_load<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let source = args[0];
    if source.known_tag != Some(TAG_FILE) {
        return Err(error_at(
            instruction,
            "json.load() needs a file opened for reading, such as `open(path)`",
        ));
    }
    let text = RuntimeValue::new(source.runtime.payload(), tag_const(state, TAG_STRING));
    emit_decode(state, unit, instruction, text)
}
