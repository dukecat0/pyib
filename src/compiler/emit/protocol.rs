use super::*;

// Calls into `runtime/protocol.c`, the dynamic value protocol: one runtime
// entry per operation that handles every tag, raising CPython's TypeError for
// the kinds an operation does not apply to. The emitters keep their own fast
// paths for the kinds they know; everything else -- an untyped value, or a
// settled kind with no fast path -- goes through here, so no emitter needs a
// fallback guess of its own ("read it as a list").

/// `name(payload, tag, &status, &message)`, raising on a negative status.
/// The result's payload, whose tag the caller knows from the operation.
pub(crate) fn emit_protocol_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    value: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    // Iterating a value that may be an instance whose class defines
    // `__iter__`: what `__iter__()` returns is what is iterated.
    let mut value = value;
    if matches!(name, "pyib_value_iter_list" | "pyib_value_iter_copy")
        && value.tag().get_zero_extended_constant().is_none_or(|tag| tag == TAG_OBJECT)
    {
        if let Some(list) = emit_dunder_iter_list(state, unit, value)? {
            value = list;
        }
    }
    emit_protocol_call_raw(state, unit, name, value)
}

/// `emit_protocol_call` without the `__iter__` hook.
fn emit_protocol_call_raw<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    value: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let status_slot = entry_alloca(state, state.i32_type, "protocol_status")?;
    let message_slot = entry_alloca(state, state.f64_type, "protocol_message")?;
    let result = state
        .builder
        .build_call(
            state.rt.get(name),
            &[value.payload().into(), value.tag().into(), status_slot.into(), message_slot.into()],
            "protocol",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    let status = state
        .builder
        .build_load(state.i32_type, status_slot, "protocol_status_value")
        .map_err(builder_error)?
        .into_int_value();
    let instruction = placeholder_instruction("CALL", 0);
    emit_negative_status_raise(state, unit, &instruction, status, message_slot, "ValueError")?;
    Ok(result)
}

/// `name(args..., &out_tag, &status, &message)`: a protocol entry whose result
/// kind the runtime decides, raising on a negative status.
pub(crate) fn emit_protocol_tagged<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = entry_alloca(state, state.i32_type, "protocol_tag")?;
    let status_slot = entry_alloca(state, state.i32_type, "protocol_status")?;
    let message_slot = entry_alloca(state, state.f64_type, "protocol_message")?;
    let mut call_args = args.to_vec();
    call_args.extend::<[inkwell::values::BasicMetadataValueEnum<'ctx>; 3]>([tag_slot.into(), status_slot.into(), message_slot.into()]);
    let payload = state
        .builder
        .build_call(state.rt.get(name), &call_args, "protocol")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    let status = state
        .builder
        .build_load(state.i32_type, status_slot, "protocol_status_value")
        .map_err(builder_error)?
        .into_int_value();
    let instruction = placeholder_instruction("CALL", 0);
    emit_negative_status_raise(state, unit, &instruction, status, message_slot, "ValueError")?;
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "protocol_tag_value")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// The start of `for x in v` when `v`'s kind is only known at run time
/// (`pyib_value_iter_begin`): the value the counted loop walks -- the iterable
/// itself for a kind it walks natively, the protocol's list for any other --
/// and its (start, end, step). An instance with `__iter__` is iterated through
/// it first, as `pyib_value_iter_list`'s callers are.
#[allow(clippy::type_complexity)]
pub(crate) fn emit_protocol_iter_begin<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(RuntimeValue<'ctx>, (FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>)), String> {
    let mut value = value;
    if value.tag().get_zero_extended_constant().is_none_or(|tag| tag == TAG_OBJECT) {
        if let Some(list) = emit_dunder_iter_list(state, unit, value)? {
            value = list;
        }
    }
    let start = entry_alloca(state, state.f64_type, "iter_begin_start")?;
    let end = entry_alloca(state, state.f64_type, "iter_begin_end")?;
    let step = entry_alloca(state, state.f64_type, "iter_begin_step")?;
    let begin = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| {
        emit_protocol_tagged(
            state,
            unit,
            "pyib_value_iter_begin",
            &[value.payload().into(), value.tag().into(), start.into(), end.into(), step.into()],
        )
    };
    // A list, tuple or bytes -- what an untyped loop walks far more often than
    // anything else -- counts to its length inline, saving the call in a nested
    // loop over untyped rows. Every other tag still asks the protocol.
    let walked = if value.tag().get_zero_extended_constant().is_none() && state.uses_list {
        const LIST_TABLE: [u64; 4] = [TAG_LIST, TAG_TUPLE, TAG_BYTES, TAG_BYTEARRAY];
        let listed = emit_tag_in(state, value.tag(), &LIST_TABLE)?;
        emit_branch_value(
            state,
            unit,
            listed,
            |state, unit| {
                let length = super::lists::emit_list_length(state, unit, value)?;
                let length = state
                    .builder
                    .build_unsigned_int_to_float(length, state.f64_type, "iter_list_len")
                    .map_err(builder_error)?;
                state.builder.build_store(start, state.f64_type.const_zero()).map_err(builder_error)?;
                state.builder.build_store(end, length).map_err(builder_error)?;
                state.builder.build_store(step, state.f64_type.const_float(1.0)).map_err(builder_error)?;
                Ok(value)
            },
            begin,
        )?
    } else {
        begin(state, unit)?
    };
    let load = |state: &CompilerState<'ctx>, slot: PointerValue<'ctx>, name: &str| -> Result<FloatValue<'ctx>, String> {
        Ok(state.builder.build_load(state.f64_type, slot, name).map_err(builder_error)?.into_float_value())
    };
    let bounds = (load(state, start, "iter_start")?, load(state, end, "iter_end")?, load(state, step, "iter_step")?);
    Ok((walked, bounds))
}

/// The element at the counted loop's position `at` of a value
/// `pyib_value_iter_begin` handed back (`pyib_value_iter_item`): a str's
/// character, a dict's key, a sequence's element, a range's number.
pub(crate) fn emit_protocol_iter_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
    at: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_protocol_tagged(state, unit, "pyib_value_iter_item", &[value.payload().into(), value.tag().into(), at.into()])
}

/// `except cls:` for any `cls` (`pyib_value_exc_match`): whether the
/// exception instance `exc` is caught, as an `i1`, or CPython's TypeError for
/// a `cls` that is neither an exception class nor a tuple of them.
pub(crate) fn emit_protocol_exc_match<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    exc: FloatValue<'ctx>,
    cls: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let matched = emit_attribute_call(state, unit, "pyib_value_exc_match", &[exc.into(), cls.payload().into(), cls.tag().into()])?;
    state
        .builder
        .build_float_compare(FloatPredicate::ONE, matched, state.f64_type.const_zero(), "exc_matched")
        .map_err(builder_error)
}

/// `v[i]` through `pyib_value_getitem`: a range's element, or the TypeError
/// of a kind that is not subscriptable.
pub(crate) fn emit_protocol_getitem<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_protocol_tagged(
        state,
        unit,
        "pyib_value_getitem",
        &[container.payload().into(), container.tag().into(), index.payload().into(), index.tag().into()],
    )
}

/// `v[a:b:c]` through `pyib_value_getslice`.
pub(crate) fn emit_protocol_getslice<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    operands: SliceOperands<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_protocol_tagged(
        state,
        unit,
        "pyib_value_getslice",
        &[
            container.payload().into(),
            container.tag().into(),
            operands.start_val.into(),
            operands.start_none.into(),
            operands.end_val.into(),
            operands.end_none.into(),
            operands.step_val.into(),
            operands.step_none.into(),
        ],
    )
}

/// Whether `tag` is one of `tags`, as an `i1`.
pub(crate) fn emit_tag_in<'ctx>(
    state: &CompilerState<'ctx>,
    tag: IntValue<'ctx>,
    tags: &[u64],
) -> Result<IntValue<'ctx>, String> {
    let mut any = state.context.bool_type().const_zero();
    for &candidate in tags {
        let equal = state
            .builder
            .build_int_compare(inkwell::IntPredicate::EQ, tag, tag_const(state, candidate), "tag_in")
            .map_err(builder_error)?;
        any = state.builder.build_or(any, equal, "tag_in_any").map_err(builder_error)?;
    }
    Ok(any)
}

/// `then` when `fast`, else `otherwise`, the two values merged through slots:
/// the shape every "fast path, else the protocol" site shares.
pub(crate) fn emit_branch_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    fast: IntValue<'ctx>,
    then: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
    otherwise: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or("missing function for protocol branch")?;
    let fast_bb = state.context.append_basic_block(function, "protocol_fast");
    let slow_bb = state.context.append_basic_block(function, "protocol_slow");
    let done_bb = state.context.append_basic_block(function, "protocol_done");
    let payload = entry_alloca(state, state.f64_type, "protocol_payload")?;
    let tag = entry_alloca(state, state.i32_type, "protocol_tag_merge")?;
    state.builder.build_conditional_branch(fast, fast_bb, slow_bb).map_err(builder_error)?;
    state.builder.position_at_end(fast_bb);
    let value = then(state, unit)?;
    state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
    state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    state.builder.position_at_end(slow_bb);
    let value = otherwise(state, unit)?;
    state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
    state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    state.builder.position_at_end(done_bb);
    let payload = state.builder.build_load(state.f64_type, payload, "protocol_merged").map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag, "protocol_merged_tag").map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// `-v` (`negate`) or `~v` through `pyib_value_unary`, for an operand whose
/// kind is not a number the inline arithmetic can take.
pub(crate) fn emit_protocol_unary<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    operand: RuntimeValue<'ctx>,
    negate: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let op = state.i32_type.const_int(if negate { 0 } else { 1 }, false);
    emit_protocol_tagged(state, unit, "pyib_value_unary", &[operand.payload().into(), operand.tag().into(), op.into()])
}

/// The TypeErrors of `needle in container` (`pyib_value_contains_check`).
pub(crate) fn emit_protocol_contains_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<(), String> {
    emit_protocol_tagged(
        state,
        unit,
        "pyib_value_contains_check",
        &[container.payload().into(), container.tag().into(), needle.payload().into(), needle.tag().into()],
    )?;
    Ok(())
}

/// The operator's index in `pyib_value_binary_fallback`'s table, in-place or not.
pub(crate) fn binary_fallback_operator(symbol: &str) -> u64 {
    const SYMBOLS: [&str; 13] = ["+", "-", "*", "/", "//", "%", "**", "<<", ">>", "&", "|", "^", "@"];
    let symbol = symbol.strip_suffix('=').unwrap_or(symbol);
    SYMBOLS.iter().position(|candidate| *candidate == symbol).unwrap_or(SYMBOLS.len()) as u64
}

/// `pyib_value_binary_fallback`'s code for `+=` (`PYIB_OP_INPLACE_ADD`).
const INPLACE_ADD_OPERATOR: u64 = 64;

/// `a <op> b` with bytes on either side (`pyib_value_binary_fallback`).
pub(crate) fn emit_protocol_binary_fallback<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    // `+=` keeps its own code: a list subclass extends in place and stays
    // itself (`list.__iadd__`), where `+` makes a plain list.
    let code = if symbol == "+=" && state.classes.values().any(|info| info.list_base) {
        INPLACE_ADD_OPERATOR
    } else if symbol == "*=" && state.classes.values().any(|info| info.list_base) {
        INPLACE_ADD_OPERATOR + 1
    } else {
        binary_fallback_operator(symbol)
    };
    let op = state.i32_type.const_int(code, false);
    emit_protocol_tagged(
        state,
        unit,
        "pyib_value_binary_fallback",
        &[lhs.payload().into(), lhs.tag().into(), rhs.payload().into(), rhs.tag().into(), op.into()],
    )
}

/// `needle in container` for a range or an array (`pyib_value_contains`), as
/// an `i1`.
pub(crate) fn emit_protocol_contains<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let found = emit_protocol_tagged(
        state,
        unit,
        "pyib_value_contains",
        &[container.payload().into(), container.tag().into(), needle.payload().into(), needle.tag().into()],
    )?;
    state
        .builder
        .build_float_compare(FloatPredicate::ONE, found.payload(), state.f64_type.const_zero(), "protocol_contains")
        .map_err(builder_error)
}

/// The list-table membership scan for a list, tuple or bytes, and the
/// protocol for every other kind whose tag is only known at run time -- a
/// range, an array, an instance, and whatever nobody listed: the scan would
/// read their ids as list rows.
pub(crate) fn emit_sequence_or_protocol_contains<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let fast = emit_tag_in(state, container.tag(), &[TAG_LIST, TAG_TUPLE, TAG_BYTES, TAG_BYTEARRAY])?;
    let as_value = |state: &CompilerState<'ctx>, bit: IntValue<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let payload = state
            .builder
            .build_unsigned_int_to_float(bit, state.f64_type, "contains_bit")
            .map_err(builder_error)?;
        Ok(RuntimeValue::new(payload, tag_const(state, TAG_BOOL)))
    };
    let merged = emit_branch_value(
        state,
        unit,
        fast,
        |state, unit| {
            let bit = emit_sequence_contains(state, unit, container, needle)?;
            as_value(state, bit)
        },
        |state, unit| {
            let bit = emit_protocol_contains(state, unit, container, needle)?;
            as_value(state, bit)
        },
    )?;
    state
        .builder
        .build_float_compare(FloatPredicate::ONE, merged.payload(), state.f64_type.const_zero(), "contains_merged")
        .map_err(builder_error)
}

/// `name(args..., &status, &message)` for the attribute-by-name entries,
/// raising on a negative status (AttributeError is -5).
pub(crate) fn emit_attribute_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
) -> Result<FloatValue<'ctx>, String> {
    let status_slot = entry_alloca(state, state.i32_type, "attribute_status")?;
    let message_slot = entry_alloca(state, state.f64_type, "attribute_message")?;
    let mut call_args = args.to_vec();
    call_args.extend::<[inkwell::values::BasicMetadataValueEnum<'ctx>; 2]>([status_slot.into(), message_slot.into()]);
    let result = state
        .builder
        .build_call(state.rt.get(name), &call_args, "attribute")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    let status = state
        .builder
        .build_load(state.i32_type, status_slot, "attribute_status_value")
        .map_err(builder_error)?
        .into_int_value();
    let instruction = placeholder_instruction("CALL", 0);
    emit_negative_status_raise(state, unit, &instruction, status, message_slot, "AttributeError")?;
    Ok(result)
}

/// `iter(v)` / `for x in v` when some class defines `__iter__` and `v` may be
/// an instance: an instance's `__iter__()` result, materialised as a list (a
/// generator it returns is drained), and any other value unchanged for the
/// caller's own iteration. `None` when no class defines `__iter__`.
pub(crate) fn emit_dunder_iter_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let iter_classes: Vec<u64> = state.member_implementations("__iter__", false).into_iter().map(|(c, _)| c).collect();
    // The old sequence protocol: a class with `__getitem__` and `__len__` but
    // no `__iter__` iterates as `obj[0], obj[1], ...` up to its length.
    let getitem_classes: Vec<u64> = if state.member_implementations("__len__", false).is_empty() {
        Vec::new()
    } else {
        state.member_implementations("__getitem__", false).into_iter().map(|(c, _)| c)
            .filter(|class| !iter_classes.contains(class)).collect()
    };
    if iter_classes.is_empty() && getitem_classes.is_empty() {
        return Ok(None);
    }
    let is_object = emit_tag_in(state, value.tag(), &[TAG_OBJECT])?;
    let other = state.builder.build_not(is_object, "iter_not_object").map_err(builder_error)?;
    if !getitem_classes.is_empty() {
        return emit_branch_value(state, unit, other, |_, _| Ok(value), |state, unit| {
            let class_id = emit_object_class(state, unit, value)?;
            let mut sequence = state.context.bool_type().const_zero();
            for class in &getitem_classes {
                let same = state.builder.build_int_compare(inkwell::IntPredicate::EQ, class_id,
                    state.i32_type.const_int(*class, false), "sequence_class").map_err(builder_error)?;
                sequence = state.builder.build_or(sequence, same, "sequence_protocol").map_err(builder_error)?;
            }
            let has_iter = !iter_classes.is_empty();
            emit_branch_value(state, unit, sequence, |state, unit| emit_sequence_protocol_list(state, unit, value),
                |state, unit| match has_iter {
                    true => emit_dunder_iter_call(state, unit, value),
                    // Neither: the protocol answers (a builtin base, or
                    // CPython's "not iterable").
                    false => Ok(value),
                })
        }).map(Some);
    }
    emit_branch_value(
        state,
        unit,
        other,
        |_, _| Ok(value),
        |state, unit| emit_dunder_iter_call(state, unit, value),
    )
    .map(Some)
}

/// `await obj` when some class defines `__await__`: a class instance calls its
/// `__await__()` method (returning an iterator/generator), while a coroutine
/// (`TAG_GENERATOR`) passes through untouched. Any other value raises
/// `TypeError`.
pub(crate) fn emit_await_protocol<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let instruction = placeholder_instruction("GET_AWAITABLE", 0);
    if known_tag_of(receiver) == Some(TAG_GENERATOR) {
        return Ok(receiver.runtime);
    }
    let passthrough = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let is_gen = emit_tag_in(state, receiver.runtime.tag(), &[TAG_GENERATOR])?;
        let not_gen = state.builder.build_not(is_gen, "await_not_gen").map_err(builder_error)?;
        let status = state.builder.build_int_z_extend(not_gen, state.i32_type, "await_status").map_err(builder_error)?;
        emit_runtime_status_check(
            state,
            unit,
            &instruction,
            status,
            1,
            EXC_CODE_TYPE,
            "object can't be used in 'await' expression",
        )?;
        Ok(receiver.runtime)
    };
    emit_instance_dunder(
        state,
        unit,
        &instruction,
        receiver,
        "__await__",
        &[],
        "object can't be used in 'await' expression",
        passthrough,
    )
}

/// Read an attribute claimed by `Exception` (`args`, `value`, `__cause__`) on
/// an unsettled receiver: dispatch `TAG_EXCEPTION` to `emit_exception_attribute`
/// and anything else to instance attribute lookup.
pub(crate) fn emit_exception_or_object_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let is_exc = emit_tag_in(state, receiver.tag(), &[TAG_EXCEPTION])?;
    emit_branch_value(
        state,
        unit,
        is_exc,
        |state, unit| emit_exception_attribute(state, unit, instruction, name, receiver),
        |state, unit| {
            if state.uses_objects() {
                emit_object_load_attr(state, unit, name, receiver)
            } else {
                emit_trap(state, &format!("pyib: '{name}' read on a value that is not an exception"))?;
                Ok(none_value(state))
            }
        },
    )
}

/// If `value` is a `TAG_EXCEPTION` whose class has a backing object stored in
/// `pyib_exc_objects`, return that backing `TAG_OBJECT`; otherwise return
/// `value` unchanged. Zero-cost when no exception class defines members.
pub(crate) fn emit_exc_backing_or_self<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    if !state.exc_classes.has_member_classes() {
        return Ok(value);
    }
    if value
        .tag()
        .get_zero_extended_constant()
        .is_some_and(|tag| tag != TAG_EXCEPTION)
    {
        return Ok(value);
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while unwrapping exception backing object".to_owned())?;
    let is_exc = emit_tag_in(state, value.tag(), &[TAG_EXCEPTION])?;
    let exc_bb = state.context.append_basic_block(function, "exc_unwrap_yes");
    let other_bb = state.context.append_basic_block(function, "exc_unwrap_no");
    let join_bb = state.context.append_basic_block(function, "exc_unwrap_join");
    state
        .builder
        .build_conditional_branch(is_exc, exc_bb, other_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(exc_bb);
    let id = emit_id_index(state, value.payload(), "exc_backing_id")?;
    let backing = emit_exc_value_field(state, state.exc_objects_ptr, id, "exc_backing_obj")?;
    let has_backing = state
        .builder
        .build_float_compare(
            inkwell::FloatPredicate::OGE,
            backing,
            state.f64_type.const_float(0.0),
            "exc_has_backing",
        )
        .map_err(builder_error)?;
    let exc_payload = state
        .builder
        .build_select(
            has_backing,
            backing,
            value.payload(),
            "exc_backing_payload",
        )
        .map_err(builder_error)?
        .into_float_value();
    let exc_tag = state
        .builder
        .build_select(
            has_backing,
            tag_const(state, TAG_OBJECT),
            value.tag(),
            "exc_backing_tag",
        )
        .map_err(builder_error)?
        .into_int_value();
    let exc_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing block after unwrapping exception".to_owned())?;
    state
        .builder
        .build_unconditional_branch(join_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(other_bb);
    state
        .builder
        .build_unconditional_branch(join_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(join_bb);
    let payload_phi = state
        .builder
        .build_phi(state.f64_type, "exc_unwrap_payload")
        .map_err(builder_error)?;
    payload_phi.add_incoming(&[(&exc_payload, exc_end), (&value.payload(), other_bb)]);
    let tag_phi = state
        .builder
        .build_phi(state.i32_type, "exc_unwrap_tag")
        .map_err(builder_error)?;
    tag_phi.add_incoming(&[(&exc_tag, exc_end), (&value.tag(), other_bb)]);
    Ok(RuntimeValue::new(
        payload_phi.as_basic_value().into_float_value(),
        tag_phi.as_basic_value().into_int_value(),
    ))
}

/// Normalize an attribute-store receiver: when a member-bearing exception class
/// is present, unwrap a `TAG_EXCEPTION` to its backing `TAG_OBJECT` (clearing
/// `known_tag` so `emit_store_plain_attr` uses its runtime `TAG_OBJECT` check).
pub(crate) fn emit_store_receiver<'ctx>(
    state: &mut CompilerState<'ctx>,
    object: StackValueInfo<'ctx>,
) -> Result<StackValueInfo<'ctx>, String> {
    if !state.exc_classes.has_member_classes() {
        return Ok(object);
    }
    let known = object
        .known_tag
        .or_else(|| object.runtime.tag().get_zero_extended_constant());
    if known.is_some_and(|tag| tag != TAG_EXCEPTION) {
        return Ok(object);
    }
    let unwrapped = emit_exc_backing_or_self(state, object.runtime)?;
    Ok(StackValueInfo {
        runtime: unwrapped,
        known_tag: None,
        ..object
    })
}

/// Return `receiver.__class__`, routing `TAG_EXCEPTION` to `TAG_EXC_CLASS`
/// with its exception code and everything else to `pyib_instance_class`.
pub(crate) fn emit_class_or_exception_class<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let instance_class = |state: &mut CompilerState<'ctx>,
                          _unit: &mut UnitState<'ctx>|
     -> Result<RuntimeValue<'ctx>, String> {
        let payload = state
            .builder
            .build_call(
                state.rt.get("pyib_instance_class"),
                &[receiver.payload().into(), receiver.tag().into()],
                "instance_class",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_instance_class returned void".to_owned())?
            .into_float_value();
        Ok(RuntimeValue::new(payload, tag_const(state, TAG_CLASS)))
    };
    if !state.uses_exceptions
        || receiver
            .tag()
            .get_zero_extended_constant()
            .is_some_and(|tag| tag != TAG_EXCEPTION)
    {
        return instance_class(state, unit);
    }
    let is_exc = emit_tag_in(state, receiver.tag(), &[TAG_EXCEPTION])?;
    emit_branch_value(
        state,
        unit,
        is_exc,
        |state, _unit| {
            let code = emit_exception_code(state, receiver.payload())?;
            let payload = state
                .builder
                .build_unsigned_int_to_float(code, state.f64_type, "exc_class_of_value")
                .map_err(builder_error)?;
            Ok(RuntimeValue::new(payload, tag_const(state, TAG_EXC_CLASS)))
        },
        instance_class,
    )
}

/// `[obj[0], obj[1], ..., obj[len(obj) - 1]]` through the class's
/// `__len__` and `__getitem__`.
fn emit_sequence_protocol_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let instruction = placeholder_instruction("CALL", 0);
    push_value(state, unit, value)?;
    emit_method_call(state, unit, &instruction, "__len__", &[], None, None)?;
    let length = pop_value(state, unit)?;
    emit_propagation_check(state, unit, &instruction)?;
    let count = float_to_i32(state, length.payload(), "sequence_length")?;
    let list = state.builder.build_call(state.rt.get("pyib_list_new"), &[], "sequence_items")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_list_new returned void")?.into_float_value();
    let list = RuntimeValue::new(list, tag_const(state, TAG_LIST));
    let index_ptr = entry_alloca(state, state.i32_type, "sequence_index")?;
    state.builder.build_store(index_ptr, state.i32_type.const_zero()).map_err(builder_error)?;
    let unit_ref = &mut *unit;
    emit_counted_loop(state, "sequence_protocol", index_ptr, count, |state| {
        let index = state.builder.build_load(state.i32_type, index_ptr, "sequence_at")
            .map_err(builder_error)?.into_int_value();
        let position = state.builder.build_signed_int_to_float(index, state.f64_type, "sequence_position")
            .map_err(builder_error)?;
        push_value(state, unit_ref, value)?;
        let argument = StackValueInfo {
            runtime: RuntimeValue::new(position, tag_const(state, TAG_INT)),
            known_tag: Some(TAG_INT), known_string_id: None, known_argparser_id: None, known_global_name: None,
        };
        emit_method_call(state, unit_ref, &instruction, "__getitem__", &[argument], None, None)?;
        let item = pop_value(state, unit_ref)?;
        emit_propagation_check(state, unit_ref, &instruction)?;
        emit_list_append_value(state, unit_ref, list, item)
    })?;
    Ok(list)
}

/// `iter(obj)` through the class's `__iter__`, as the list it yields.
fn emit_dunder_iter_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    {
        {
            let instruction = placeholder_instruction("CALL", 0);
            push_value(state, unit, value)?;
            emit_method_call(state, unit, &instruction, "__iter__", &[], None, None)?;
            let iterator = pop_value(state, unit)?;
            emit_propagation_check(state, unit, &instruction)?;
            // A generator is drained; anything else goes through the raw
            // protocol (no second `__iter__` round).
            let list = if state.generators.is_empty() {
                emit_protocol_call_raw(state, unit, "pyib_value_iter_list", iterator)?
            } else {
                let is_generator = emit_tag_in(state, iterator.tag(), &[TAG_GENERATOR])?;
                emit_branch_value(
                    state,
                    unit,
                    is_generator,
                    |state, unit| emit_drain_generator(state, unit, iterator),
                    |state, unit| {
                        let list = emit_protocol_call_raw(state, unit, "pyib_value_iter_list", iterator)?;
                        Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
                    },
                )?
                .payload()
            };
            Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
        }
    }
}

/// `container[index]` for a kind with no emitted subscript: an instance whose
/// class defines `__getitem__` calls it, and everything else is the
/// protocol's (`pyib_value_getitem`).
pub(crate) fn emit_subscript_fallback<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    if state.member_implementations("__getitem__", false).is_empty() {
        return emit_protocol_getitem(state, unit, container, index);
    }
    let is_object = emit_tag_in(state, container.tag(), &[TAG_OBJECT])?;
    emit_branch_value(
        state,
        unit,
        is_object,
        |state, unit| {
            let instruction = placeholder_instruction("CALL", 0);
            push_value(state, unit, container)?;
            let argument = StackValueInfo {
                runtime: index,
                known_tag: None,
                known_string_id: None,
                known_argparser_id: None,
                known_global_name: None,
            };
            emit_method_call(state, unit, &instruction, "__getitem__", &[argument], None, None)?;
            let item = pop_value(state, unit)?;
            emit_propagation_check(state, unit, &instruction)?;
            Ok(item)
        },
        |state, unit| emit_protocol_getitem(state, unit, container, index),
    )
}

/// `container[key] = value` for a kind with no emitted store
/// (`pyib_value_setitem`): a dict subclass's base dict, or TypeError.
pub(crate) fn emit_protocol_setitem<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    emit_attribute_call(state, unit, "pyib_value_setitem", &[
        container.payload().into(), container.tag().into(), key.payload().into(), key.tag().into(),
        value.payload().into(), value.tag().into(),
    ])?;
    Ok(())
}

/// `obj.name(args)` answered by a dict or list subclass instance's base: the
/// base's method, as CPython finds it on `dict` or `list` when the class does
/// not define `name`. `list` and `dict` say which bases can have it; when both
/// can (`pop`, `copy`, `clear`), the base's tag picks at run time. A receiver
/// with no such base raises AttributeError naming `name`.
pub(crate) fn emit_builtin_base_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
    (list, dict): (bool, bool),
) -> Result<RuntimeValue<'ctx>, String> {
    let call = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>, as_list: bool,
                args: Vec<StackValueInfo<'ctx>>| -> Result<RuntimeValue<'ctx>, String> {
        let text = state.builder.build_global_string_ptr(name, "base_method_name").map_err(builder_error)?;
        let name_value = state.builder.build_call(state.rt.get("pyib_str_new"), &[
            text.as_pointer_value().into(), state.i32_type.const_int(name.len() as u64, false).into(),
        ], "base_method_name_value").map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or("pyib_str_new returned void")?.into_float_value();
        let (helper, tag) = if as_list { ("pyib_list_base_for", TAG_LIST) } else { ("pyib_dict_base_for", TAG_DICT) };
        let base = emit_attribute_call(state, unit, helper, &[
            receiver.payload().into(), receiver.tag().into(), name_value.into(),
        ])?;
        push_value_info(state, unit, StackValueInfo {
            runtime: RuntimeValue::new(base, tag_const(state, tag)),
            known_tag: Some(tag),
            known_string_id: None,
            known_argparser_id: None,
            known_global_name: None,
        })?;
        if as_list {
            emit_list_method(state, unit, instruction, name, args)?;
        } else {
            emit_dict_method(state, unit, instruction, name, args)?;
        }
        pop_value(state, unit)
    };
    // `pop()` with no index is only a list's, `pop(k, default)` only a dict's.
    let (list, dict) = match (name, args.len()) {
        ("pop", 0) if list => (true, false),
        ("pop", 2) if dict => (false, true),
        _ => (list, dict),
    };
    match (list, dict) {
        (true, true) => {
            let kind = state.builder.build_call(state.rt.get("pyib_builtin_base_tag"), &[
                receiver.payload().into(), receiver.tag().into(),
            ], "builtin_base_tag").map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or("pyib_builtin_base_tag returned void")?.into_int_value();
            let is_list = state.builder.build_int_compare(inkwell::IntPredicate::EQ, kind,
                tag_const(state, TAG_LIST), "base_is_list").map_err(builder_error)?;
            let list_args = args.clone();
            emit_branch_value(state, unit, is_list,
                |state, unit| call(state, unit, true, list_args),
                |state, unit| call(state, unit, false, args))
        }
        (true, false) => call(state, unit, true, args),
        _ => call(state, unit, false, args),
    }
}

/// Whether `value` is the `NotImplemented` singleton.
pub(crate) fn emit_is_not_implemented<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag(),
            tag_const(state, TAG_NOTIMPLEMENTED),
            "is_not_implemented",
        )
        .map_err(builder_error)
}

/// Whether `value` is a user class instance (`TAG_OBJECT`).
pub(crate) fn emit_is_object<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag(),
            tag_const(state, TAG_OBJECT),
            "is_object",
        )
        .map_err(builder_error)
}

/// If `value` is a `TAG_OBJECT`, compute its runtime class id and dispatch
/// through `build_switch` to the returned `(class_id, block)` pairs, branching
/// to `miss_bb` otherwise or when no case matches. Leaves insertion inside a
/// terminated block.
pub(crate) fn emit_if_object_class_switch<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
    miss_bb: inkwell::basic_block::BasicBlock<'ctx>,
    cases: &[(u64, inkwell::basic_block::BasicBlock<'ctx>)],
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for object class switch")?;
    let is_obj = emit_is_object(state, value)?;
    let check_bb = state.context.append_basic_block(function, "obj_cls_check");
    state
        .builder
        .build_conditional_branch(is_obj, check_bb, miss_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(check_bb);
    let cls_id = emit_object_class(state, unit, value)?;
    let switch_cases: Vec<_> = cases
        .iter()
        .map(|(idx, bb)| (state.i32_type.const_int(*idx, false), *bb))
        .collect();
    state
        .builder
        .build_switch(cls_id, miss_bb, &switch_cases)
        .map_err(builder_error)?;
    Ok(())
}

/// Whether either operand is a user class instance (`TAG_OBJECT`).
pub(crate) fn emit_any_object<'ctx>(
    state: &CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let l_obj = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag(),
            tag_const(state, TAG_OBJECT),
            "lhs_is_object",
        )
        .map_err(builder_error)?;
    let r_obj = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            rhs.tag(),
            tag_const(state, TAG_OBJECT),
            "rhs_is_object",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_or(l_obj, r_obj, "any_is_object")
        .map_err(builder_error)
}

/// Preserve the concrete sequence tag (`TAG_TUPLE`, `TAG_BYTES`, `TAG_BYTEARRAY`,
/// or `TAG_LIST`) when slicing a list-backed sequence.
pub(crate) fn emit_slice_sequence_tag<'ctx>(
    state: &CompilerState<'ctx>,
    source_tag: IntValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let is_tuple = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            source_tag,
            tag_const(state, TAG_TUPLE),
            "slice_source_is_tuple",
        )
        .map_err(builder_error)?;
    let target = state
        .builder
        .build_select(
            is_tuple,
            tag_const(state, TAG_TUPLE),
            tag_const(state, TAG_LIST),
            "slice_result_tag",
        )
        .map_err(builder_error)?
        .into_int_value();
    let is_bytes = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            source_tag,
            tag_const(state, TAG_BYTES),
            "slice_source_is_bytes",
        )
        .map_err(builder_error)?;
    let target = state
        .builder
        .build_select(is_bytes, tag_const(state, TAG_BYTES), target, "slice_bytes_tag")
        .map_err(builder_error)?
        .into_int_value();
    let is_bytearray = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            source_tag,
            tag_const(state, TAG_BYTEARRAY),
            "slice_source_is_bytearray",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_select(is_bytearray, tag_const(state, TAG_BYTEARRAY), target, "slice_bytearray_tag")
        .map_err(builder_error)
        .map(inkwell::values::BasicValueEnum::into_int_value)
}

/// Return `1` (i32) when `tag` is not in `allowed`, `0` otherwise.
pub(crate) fn emit_tag_not_in_status<'ctx>(
    state: &CompilerState<'ctx>,
    tag: IntValue<'ctx>,
    allowed: &[u64],
) -> Result<IntValue<'ctx>, String> {
    let ok = emit_tag_in(state, tag, allowed)?;
    let other = state
        .builder
        .build_not(ok, "receiver_other_tags")
        .map_err(builder_error)?;
    state
        .builder
        .build_int_z_extend(other, state.i32_type, "receiver_tags_status")
        .map_err(builder_error)
}

/// Store `(key, val)` into `dict` only when `val.tag() != TAG_UNSET`.
pub(crate) fn emit_dict_store_if_set<'ctx>(
    state: &CompilerState<'ctx>,
    dict: FloatValue<'ctx>,
    key_id: FloatValue<'ctx>,
    val: FloatValue<'ctx>,
    tag: IntValue<'ctx>,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for dict_store_if_set")?;
    let store_bb = state.context.append_basic_block(function, "glob_store");
    let skip_bb = state.context.append_basic_block(function, "glob_skip");
    let is_set = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            tag,
            tag_const(state, TAG_UNSET),
            "glob_is_set",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_set, store_bb, skip_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(store_bb);
    state
        .builder
        .build_call(
            state.rt.get("pyib_dict_store"),
            &[
                dict.into(),
                key_id.into(),
                tag_const(state, TAG_STRING).into(),
                val.into(),
                tag.into(),
            ],
            "",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(skip_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(skip_bb);
    Ok(())
}

/// If `value` is a `TAG_CLASS`, switch on its integer class id to the given
/// `(class_id, block)` pairs, branching to `miss_bb` otherwise or on miss.
pub(crate) fn emit_if_class_switch<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    miss_bb: inkwell::basic_block::BasicBlock<'ctx>,
    cases: &[(u64, inkwell::basic_block::BasicBlock<'ctx>)],
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for class switch")?;
    let is_cls = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag(),
            tag_const(state, TAG_CLASS),
            "is_cls_meta",
        )
        .map_err(builder_error)?;
    let check_bb = state.context.append_basic_block(function, "cls_meta_check");
    state
        .builder
        .build_conditional_branch(is_cls, check_bb, miss_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(check_bb);
    let cls_id = float_to_i32(state, value.payload(), "cls_meta_id")?;
    let switch_cases: Vec<_> = cases
        .iter()
        .map(|(idx, bb)| (state.i32_type.const_int(*idx, false), *bb))
        .collect();
    state
        .builder
        .build_switch(cls_id, miss_bb, &switch_cases)
        .map_err(builder_error)?;
    Ok(())
}

/// Choose `override_val` if `override_val.tag() != TAG_UNSET`, otherwise `fallback`.
pub(crate) fn emit_select_if_set<'ctx>(
    state: &CompilerState<'ctx>,
    fallback: RuntimeValue<'ctx>,
    override_val: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let hit = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            override_val.tag(),
            tag_const(state, TAG_UNSET),
            "meta_cd_hit",
        )
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(
        state
            .builder
            .build_select(hit, override_val.payload(), fallback.payload(), "meta_cd_sel_val")
            .map_err(builder_error)?
            .into_float_value(),
        state
            .builder
            .build_select(hit, override_val.tag(), fallback.tag(), "meta_cd_sel_tag")
            .map_err(builder_error)?
            .into_int_value(),
    ))
}

/// Runtime class id of a receiver that is either a `TAG_CLASS` (inside a
/// `@classmethod` / `__init_subclass__`) or a `TAG_OBJECT` instance.
pub(crate) fn emit_object_or_class_id<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    receiver: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or("missing function for class id lookup")?;
    let is_cls = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            receiver.tag(),
            tag_const(state, TAG_CLASS),
            "recv_is_class",
        )
        .map_err(builder_error)?;
    let cls_bb = state.context.append_basic_block(function, "super_recv_class");
    let obj_bb = state.context.append_basic_block(function, "super_recv_object");
    let done_bb = state.context.append_basic_block(function, "super_recv_id");
    state
        .builder
        .build_conditional_branch(is_cls, cls_bb, obj_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(cls_bb);
    let cls_id = state
        .builder
        .build_float_to_signed_int(receiver.payload(), state.i32_type, "recv_class_id")
        .map_err(builder_error)?;
    let cls_end = state.builder.get_insert_block().unwrap();
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    state.builder.position_at_end(obj_bb);
    let obj_id = emit_object_class(state, unit, receiver)?;
    let obj_end = state.builder.get_insert_block().unwrap();
    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
    state.builder.position_at_end(done_bb);
    let phi = state.builder.build_phi(state.i32_type, "super_class_id").map_err(builder_error)?;
    phi.add_incoming(&[(&cls_id, cls_end), (&obj_id, obj_end)]);
    Ok(phi.as_basic_value().into_int_value())
}

/// Coerce `value` to an integer via the `__index__` protocol when applicable.
pub(crate) fn emit_value_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    value: RuntimeValue<'ctx>,
    allow_none: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let out_tag = entry_alloca(state, state.i32_type, "index_out_tag")?;
    let status_slot = entry_alloca(state, state.i32_type, "index_status")?;
    let message_slot = entry_alloca(state, state.f64_type, "index_message")?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_value_index"),
            &[
                value.payload().into(),
                value.tag().into(),
                state.i32_type.const_int(u64::from(allow_none), false).into(),
                out_tag.into(),
                status_slot.into(),
                message_slot.into(),
            ],
            "value_index",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_value_index returned void".to_owned())?
        .into_float_value();
    emit_propagation_check(state, unit, instruction)?;
    let status = state
        .builder
        .build_load(state.i32_type, status_slot, "index_status_val")
        .map_err(builder_error)?
        .into_int_value();
    emit_negative_status_raise(state, unit, instruction, status, message_slot, "TypeError")?;
    let tag = state
        .builder
        .build_load(state.i32_type, out_tag, "index_tag_val")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// Whether `value` is `None`.
pub(crate) fn emit_is_none<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag(),
            tag_const(state, TAG_NONE),
            "is_none",
        )
        .map_err(builder_error)
}

