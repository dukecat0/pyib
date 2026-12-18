use super::*;

// `collections.defaultdict`, `Counter` and `OrderedDict`: dict rows with a
// kind beside them (`runtime/collections.c`). The constructors are here; the
// miss hook is in `emit_dict_load_key_index`, and the methods the subclasses
// add dispatch from the dict method table in `env_builtins.rs`.
//
// Not provided: Counter arithmetic (`+`, `-`, `&`, `|`), `copy()` keeping the
// kind (it returns a plain dict), `deque`, `namedtuple` from this module (the
// typing form is supported), `ChainMap`, and `isinstance` against these
// classes.

/// `name(args..., &status, &message)`, raising on a negative status.
fn call_checked<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: &[BasicMetadataValueEnum<'ctx>],
) -> Result<Option<FloatValue<'ctx>>, String> {
    let status = entry_alloca(state, state.i32_type, "collections_status")?;
    let message = entry_alloca(state, state.f64_type, "collections_message")?;
    state.builder.build_store(status, state.i32_type.const_zero()).map_err(builder_error)?;
    let mut call_args = args.to_vec();
    call_args.push(status.into());
    call_args.push(message.into());
    let result = state
        .builder
        .build_call(state.rt.get(name), &call_args, "collections_call")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .map(|value| value.into_float_value());
    let code = state
        .builder
        .build_load(state.i32_type, status, "collections_status_value")
        .map_err(builder_error)?
        .into_int_value();
    emit_negative_status_raise(state, unit, instruction, code, message, "TypeError")?;
    Ok(result)
}

fn none_or<'ctx>(state: &CompilerState<'ctx>, args: &[StackValueInfo<'ctx>], at: usize) -> RuntimeValue<'ctx> {
    args.get(at).map(|arg| arg.runtime).unwrap_or_else(|| none_value(state))
}

/// An iterable argument with a generator drained first; a dict passes as
/// itself, because `Counter(mapping)` reads its counts, not its keys.
fn source<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    at: usize,
) -> Result<RuntimeValue<'ctx>, String> {
    match args.get(at) {
        Some(arg) if arg.known_tag == Some(TAG_GENERATOR) => {
            let list = emit_drain_generator(state, unit, arg.runtime)?;
            Ok(RuntimeValue::new(list.payload(), tag_const(state, TAG_LIST)))
        }
        _ => Ok(none_or(state, args, at)),
    }
}

fn dict_value<'ctx>(state: &CompilerState<'ctx>, payload: Option<FloatValue<'ctx>>) -> Result<RuntimeValue<'ctx>, String> {
    let payload = payload.ok_or("collections constructor returned void")?;
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_DICT)))
}

/// `defaultdict(default_factory=None, mapping_or_pairs=None)`.
pub(crate) fn emit_defaultdict<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let (positional, keywords) = args.split_at(args.len() - names.len());
    let factory = none_or(state, positional, 0);
    let src = source(state, unit, positional, 1)?;
    let out = call_checked(
        state,
        unit,
        instruction,
        "pyib_defaultdict_new",
        &[factory.payload().into(), factory.tag().into(), src.payload().into(), src.tag().into()],
    )?;
    store_keywords(state, out, names, keywords)?;
    dict_value(state, out)
}

/// `Counter(iterable_or_mapping=None)`.
pub(crate) fn emit_counter<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let (positional, keywords) = args.split_at(args.len() - names.len());
    let src = source(state, unit, positional, 0)?;
    let out = call_checked(state, unit, instruction, "pyib_counter_new", &[src.payload().into(), src.tag().into()])?;
    store_keywords(state, out, names, keywords)?;
    dict_value(state, out)
}

/// `OrderedDict(mapping_or_pairs=None)`.
pub(crate) fn emit_ordereddict<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let (positional, keywords) = args.split_at(args.len() - names.len());
    let src = source(state, unit, positional, 0)?;
    let out =
        call_checked(state, unit, instruction, "pyib_ordereddict_new", &[src.payload().into(), src.tag().into()])?;
    store_keywords(state, out, names, keywords)?;
    dict_value(state, out)
}

/// `OrderedDict(a=1)`, `Counter(x=2)`: each keyword is an entry stored after
/// the positional source, as `dict.update(**kw)` does.
fn store_keywords<'ctx>(
    state: &mut CompilerState<'ctx>,
    dict: Option<FloatValue<'ctx>>,
    names: &[String],
    values: &[StackValueInfo<'ctx>],
) -> Result<(), String> {
    let Some(dict) = dict else { return Ok(()) };
    for (name, value) in names.iter().zip(values) {
        let key = runtime_string_value(state, string_id(state, name)?)?;
        state.builder.build_call(state.rt.get("pyib_dict_store"), &[
            dict.into(), key.payload().into(), key.tag().into(),
            value.runtime.payload().into(), value.runtime.tag().into(),
        ], "").map_err(builder_error)?;
    }
    Ok(())
}

/// What a missing key reads in a program that imports `collections`, emitted
/// where a plain dict would raise KeyError: a Counter's 0, a defaultdict's
/// new default (built by the runtime for a builtin type, by calling the
/// factory otherwise, and stored either way), or `raise_missing` for a dict
/// with no default.
pub(crate) fn emit_dict_missing<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    raise_missing: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<(), String>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or("missing function for a dict miss")?;
    let tag_slot = entry_alloca(state, state.i32_type, "dict_missing_tag")?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_dict_missing"),
            &[dict.payload().into(), key.payload().into(), key.tag().into(), tag_slot.into()],
            "dict_missing",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_dict_missing returned void")?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "dict_missing_tag_value")
        .map_err(builder_error)?
        .into_int_value();
    let done_bb = state.context.append_basic_block(function, "dict_missing_done");
    let call_bb = state.context.append_basic_block(function, "dict_missing_call");
    let raise_bb = state.context.append_basic_block(function, "dict_missing_raise");
    let value_slot = entry_alloca(state, state.f64_type, "dict_missing_value")?;
    let value_tag_slot = entry_alloca(state, state.i32_type, "dict_missing_value_tag")?;
    state.builder.build_store(value_slot, payload).map_err(builder_error)?;
    state.builder.build_store(value_tag_slot, tag).map_err(builder_error)?;
    let minus = |n: i64| state.i32_type.const_int(n as u64, true);
    let cases = [(minus(-1), call_bb), (minus(-2), raise_bb)];
    state.builder.build_switch(tag, done_bb, &cases).map_err(builder_error)?;

    state.builder.position_at_end(raise_bb);
    raise_missing(state, unit)?;
    if !block_has_terminator(state) {
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    // The factory is a program function or class: call it with no arguments
    // through the same dispatch `map(fn, xs)` uses, then store what it made.
    state.builder.position_at_end(call_bb);
    let factory_tag_slot = entry_alloca(state, state.i32_type, "dict_factory_tag")?;
    let factory = state
        .builder
        .build_call(
            state.rt.get("pyib_defaultdict_factory"),
            &[dict.payload().into(), factory_tag_slot.into()],
            "dict_factory",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_defaultdict_factory returned void")?
        .into_float_value();
    let factory_tag = state
        .builder
        .build_load(state.i32_type, factory_tag_slot, "dict_factory_tag_value")
        .map_err(builder_error)?
        .into_int_value();
    let callee = StackValueInfo {
        runtime: RuntimeValue::new(factory, factory_tag),
        known_tag: None,
        known_string_id: None,
        known_argparser_id: None,
        known_global_name: None,
    };
    let made = emit_value_call_dispatch(state, unit, instruction, callee, &[])?;
    emit_propagation_check(state, unit, instruction)?;
    emit_dict_store_key(state, unit, dict, key, made)?;
    state.builder.build_store(value_slot, made.payload()).map_err(builder_error)?;
    state.builder.build_store(value_tag_slot, made.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;

    state.builder.position_at_end(done_bb);
    let payload = state
        .builder
        .build_load(state.f64_type, value_slot, "dict_missing_result")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, value_tag_slot, "dict_missing_result_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// The methods Counter and OrderedDict add to a dict, or `None` for a name
/// that is not one of them. Called on a dict receiver in a program that
/// imports `collections`.
pub(crate) fn emit_collections_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let arity = |range: std::ops::RangeInclusive<usize>| -> Result<(), String> {
        if range.contains(&args.len()) {
            Ok(())
        } else {
            Err(error_at(instruction, format!("{name}() got {} arguments", args.len())))
        }
    };
    let call = |state: &mut CompilerState<'ctx>, rt: &str, call_args: &[BasicMetadataValueEnum<'ctx>]| {
        state
            .builder
            .build_call(state.rt.get(rt), call_args, "collections_method")
            .map_err(builder_error)
            .map(|site| site.try_as_basic_value().basic().map(|value| value.into_float_value()))
    };
    let value = match name {
        "most_common" => {
            arity(0..=1)?;
            let n = none_or(state, args, 0);
            let list = call(state, "pyib_counter_most_common", &[receiver.payload().into(), n.payload().into(), n.tag().into()])?
                .ok_or("most_common returned void")?;
            RuntimeValue::new(list, tag_const(state, TAG_LIST))
        }
        "elements" => {
            arity(0..=0)?;
            let list = call(state, "pyib_counter_elements", &[receiver.payload().into()])?
                .ok_or("elements returned void")?;
            RuntimeValue::new(list, tag_const(state, TAG_LIST))
        }
        "total" => {
            arity(0..=0)?;
            let tag_slot = entry_alloca(state, state.i32_type, "counter_total_tag")?;
            let sum = call(state, "pyib_counter_total", &[receiver.payload().into(), tag_slot.into()])?
                .ok_or("total returned void")?;
            let tag = state
                .builder
                .build_load(state.i32_type, tag_slot, "counter_total_tag_value")
                .map_err(builder_error)?
                .into_int_value();
            RuntimeValue::new(sum, tag)
        }
        "subtract" => {
            arity(0..=1)?;
            let src = source(state, unit, args, 0)?;
            let sign = state.i32_type.const_int((-1i64) as u64, true);
            call_checked(
                state,
                unit,
                instruction,
                "pyib_counter_update",
                &[receiver.payload().into(), src.payload().into(), src.tag().into(), sign.into()],
            )?;
            none_value(state)
        }
        "move_to_end" => {
            arity(1..=2)?;
            let key = args[0].runtime;
            let last = match args.get(1) {
                Some(arg) => emit_truthy(state, unit, *arg)?,
                None => state.context.bool_type().const_int(1, false),
            };
            let last = state
                .builder
                .build_unsigned_int_to_float(last, state.f64_type, "move_to_end_last")
                .map_err(builder_error)?;
            call_checked(
                state,
                unit,
                instruction,
                "pyib_ordereddict_move_to_end",
                &[receiver.payload().into(), key.payload().into(), key.tag().into(), last.into()],
            )?;
            none_value(state)
        }
        "popitem" => {
            arity(0..=1)?;
            let last = match args.first() {
                Some(arg) => emit_truthy(state, unit, *arg)?,
                None => state.context.bool_type().const_int(1, false),
            };
            let last = state
                .builder
                .build_unsigned_int_to_float(last, state.f64_type, "popitem_last")
                .map_err(builder_error)?;
            let pair = call_checked(state, unit, instruction, "pyib_dict_popitem", &[receiver.payload().into(), last.into()])?
                .ok_or("popitem returned void")?;
            RuntimeValue::new(pair, tag_const(state, TAG_TUPLE))
        }
        _ => return Ok(None),
    };
    Ok(Some(value))
}

/// `d.update(src)` when `d` may be a Counter: a Counter adds counts, any
/// other dict takes `src`'s entries or pairs.
pub(crate) fn emit_counter_aware_update<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>,
    arg: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let src = source(state, unit, std::slice::from_ref(&arg), 0)?;
    let sign = state.i32_type.const_int(1, false);
    call_checked(
        state,
        unit,
        instruction,
        "pyib_collections_update",
        &[receiver.payload().into(), src.payload().into(), src.tag().into(), sign.into()],
    )?;
    Ok(())
}
