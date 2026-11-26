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
fn emit_protocol_tagged<'ctx>(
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

/// `a <op> b` with bytes on either side (`pyib_value_binary_fallback`).
pub(crate) fn emit_protocol_binary_fallback<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let op = state.i32_type.const_int(binary_fallback_operator(symbol), false);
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

/// The list-table membership scan, or the protocol for a range or an array
/// whose tag is only known at run time: the scan would read their ids as
/// list rows.
pub(crate) fn emit_sequence_or_protocol_contains<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    container: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let slow = emit_tag_in(state, container.tag(), &[TAG_RANGE, TAG_ARRAY])?;
    let fast = state.builder.build_not(slow, "contains_is_sequence").map_err(builder_error)?;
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
