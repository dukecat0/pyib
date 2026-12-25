use super::*;

pub(crate) fn known_tag_of(info: StackValueInfo<'_>) -> Option<u64> {
    info.known_tag
        .or_else(|| info.runtime.tag().get_zero_extended_constant())
}

/// Whether an operator on `receiver` has to ask the instance: the operand
/// could be an instance at all, and either it is settled as one or some class
/// defines the dunder. An unsettled operand in a program where no class
/// defines it keeps the operator exactly as it was.
pub(crate) fn needs_instance_dunder(state: &CompilerState<'_>, receiver: StackValueInfo<'_>, name: &str) -> bool {
    if !state.uses_objects() { return false; }
    match known_tag_of(receiver) {
        Some(TAG_OBJECT) => true,
        Some(_) => false,
        None => !state.member_implementations(name, false).is_empty(),
    }
}

/// The instance arm of an operator: `receiver.name(*args)` for an instance
/// whose class resolves `name`, CPython's TypeError (`missing`) for one whose
/// class does not -- a switch on the class id, so a class without the dunder
/// raises something `except TypeError` catches instead of reaching the method
/// call's own "no such method" trap. `None` when every path raised.
pub(crate) fn emit_instance_dunder_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: StackValueInfo<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    missing: &str,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    emit_instance_dunder_dispatch(state, unit, instruction, receiver, name, args, DunderMiss::Raise(missing))
}

/// The same, where a class without the dunder is not an error but has a
/// default of its own -- `==` falls back to identity -- which `miss` emits.
pub(crate) fn emit_instance_dunder_call_or<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: StackValueInfo<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    miss: inkwell::basic_block::BasicBlock<'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    emit_instance_dunder_dispatch(state, unit, instruction, receiver, name, args, DunderMiss::Branch(miss))
}

enum DunderMiss<'a, 'ctx> {
    Raise(&'a str),
    Branch(inkwell::basic_block::BasicBlock<'ctx>),
}

fn emit_instance_dunder_dispatch<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: StackValueInfo<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    missing: DunderMiss<'_, 'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let raise = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<(), String> {
        let missing = match missing {
            DunderMiss::Branch(block) => {
                state.builder.build_unconditional_branch(block).map_err(builder_error)?;
                return Ok(());
            }
            DunderMiss::Raise(message) => message,
        };
        if state.uses_exceptions {
            emit_raise_builtin(state, unit, instruction, EXC_CODE_TYPE, missing)?;
        } else {
            emit_trap(state, &format!("pyib: {missing}"))?;
        }
        if !block_has_terminator(state) { state.builder.build_unreachable().map_err(builder_error)?; }
        Ok(())
    };
    let mut implementers: Vec<u64> = state.classes.iter()
        .filter(|(class, _)| state.resolve_member(class, name, false).is_some())
        .map(|(_, info)| info.index)
        .collect();
    implementers.sort_unstable();
    implementers.dedup();
    if implementers.is_empty() {
        raise(state, unit)?;
        return Ok(None);
    }
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("no function for an instance dunder")?;
    let hit_bb = state.context.append_basic_block(function, "dunder_defined");
    let miss_bb = state.context.append_basic_block(function, "dunder_undefined");
    let class_id = emit_object_class(state, unit, receiver.runtime)?;
    let cases: Vec<_> = implementers.iter().map(|index| (state.i32_type.const_int(*index, false), hit_bb)).collect();
    state.builder.build_switch(class_id, miss_bb, &cases).map_err(builder_error)?;
    state.builder.position_at_end(miss_bb);
    raise(state, unit)?;
    state.builder.position_at_end(hit_bb);
    push_value_info(state, unit, receiver)?;
    emit_method_call(state, unit, instruction, name, args, None, None)?;
    if block_has_terminator(state) { return Ok(None); }
    Ok(Some(pop_value(state, unit)?))
}

/// `receiver.name(*args)` when the receiver is an instance at run time,
/// `otherwise` when it is not: the operator protocol for the one-receiver
/// dunders (`-x`, `~x`, `abs(x)`, `x[i, j]`, `x[a:b]`, `x < y`).
///
/// The instance arm is the ordinary method call, so the class's own
/// `__neg__` runs, inherited ones included. An instance whose program defines
/// no such dunder raises CPython's TypeError (`missing`) rather than applying
/// the number operation to its row id -- which is what `-v` used to do,
/// silently giving `v` back. A receiver settled as an instance takes only the
/// instance arm; one settled as anything else never reaches here
/// (`needs_instance_dunder`).
#[allow(clippy::too_many_arguments)]
pub(crate) fn emit_instance_dunder<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: StackValueInfo<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    missing: &str,
    otherwise: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_instance_dunder_with(state, unit, instruction, receiver, name, args, missing, false, otherwise)
}

/// The same, where an instance whose class does not define the dunder takes
/// `otherwise` too instead of raising: `b[1:3]` on a `list` subclass with no
/// `__getitem__` of its own is its base's slice.
#[allow(clippy::too_many_arguments)]
pub(crate) fn emit_instance_dunder_or_base<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: StackValueInfo<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    otherwise: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_instance_dunder_with(state, unit, instruction, receiver, name, args, "", true, otherwise)
}

#[allow(clippy::too_many_arguments)]
fn emit_instance_dunder_with<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: StackValueInfo<'ctx>,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    missing: &str,
    fall_through: bool,
    otherwise: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("no function for an instance dunder")?;
    let payload = entry_alloca(state, state.f64_type, "dunder_payload")?;
    let tag = entry_alloca(state, state.i32_type, "dunder_tag")?;
    let object_bb = state.context.append_basic_block(function, "dunder_instance");
    let done_bb = state.context.append_basic_block(function, "dunder_done");
    let settled = known_tag_of(receiver) == Some(TAG_OBJECT);
    let other_bb = if settled && fall_through {
        state.builder.build_unconditional_branch(object_bb).map_err(builder_error)?;
        Some(state.context.append_basic_block(function, "dunder_other"))
    } else if settled {
        state.builder.build_unconditional_branch(object_bb).map_err(builder_error)?;
        None
    } else {
        let other_bb = state.context.append_basic_block(function, "dunder_other");
        let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            receiver.runtime.tag(), tag_const(state, TAG_OBJECT), "dunder_is_instance").map_err(builder_error)?;
        state.builder.build_conditional_branch(is_object, object_bb, other_bb).map_err(builder_error)?;
        Some(other_bb)
    };
    let store = |state: &mut CompilerState<'ctx>, value: RuntimeValue<'ctx>| -> Result<(), String> {
        if block_has_terminator(state) { return Ok(()); }
        state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
        state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        Ok(())
    };
    state.builder.position_at_end(object_bb);
    let value = match (fall_through, other_bb) {
        (true, Some(other_bb)) => emit_instance_dunder_call_or(state, unit, instruction, receiver, name, args, other_bb)?,
        _ => emit_instance_dunder_call(state, unit, instruction, receiver, name, args, missing)?,
    };
    if let Some(value) = value {
        store(state, value)?;
    }
    if let Some(other_bb) = other_bb {
        state.builder.position_at_end(other_bb);
        let value = otherwise(state, unit)?;
        store(state, value)?;
    }
    state.builder.position_at_end(done_bb);
    let value = state.builder.build_load(state.f64_type, payload, "dunder_result").map_err(builder_error)?.into_float_value();
    let kind = state.builder.build_load(state.i32_type, tag, "dunder_result_tag").map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(value, kind))
}

/// `+` when neither operand's tag is known until runtime: concatenate if
/// either side is a string, concatenate lists if either side is a list,
/// otherwise add. Mirrors the compile-time split above.
pub(crate) fn emit_dynamic_add<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while adding values".to_owned())?;
    let result_ptr = entry_alloca(state, state.f64_type, "add_result")?;
    let result_tag_ptr = entry_alloca(state, state.i32_type, "add_result_tag")?;
    let concat_bb = state.context.append_basic_block(function, "add_concat");
    let seq_concat_bb = state.context.append_basic_block(function, "add_seq_concat");
    let seq_mixed_bb = state.context.append_basic_block(function, "add_seq_mixed");
    let numeric_bb = state.context.append_basic_block(function, "add_numeric");
    let after_bb = state.context.append_basic_block(function, "add_after");

    // Which side is a sequence -- list or tuple payload, decided at run time.
    let is_seq = |kind: &str, value: RuntimeValue<'ctx>| -> Result<IntValue<'ctx>, String> {
        let as_list = state.builder.build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag(),
            tag_const(state, TAG_LIST),
            &format!("add_{kind}_is_list"),
        ).map_err(builder_error)?;
        let as_tuple = state.builder.build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag(),
            tag_const(state, TAG_TUPLE),
            &format!("add_{kind}_is_tuple"),
        ).map_err(builder_error)?;
        state.builder.build_or(as_list, as_tuple, &format!("add_{kind}_is_seq"))
            .map_err(builder_error)
    };
    let lhs_is_seq = is_seq("lhs", lhs)?;
    let rhs_is_seq = is_seq("rhs", rhs)?;
    let lhs_is_string = state.builder.build_int_compare(
        inkwell::IntPredicate::EQ,
        lhs.tag(),
        tag_const(state, TAG_STRING),
        "add_lhs_is_string",
    ).map_err(builder_error)?;
    let rhs_is_string = state.builder.build_int_compare(
        inkwell::IntPredicate::EQ,
        rhs.tag(),
        tag_const(state, TAG_STRING),
        "add_rhs_is_string",
    ).map_err(builder_error)?;
    let both_string = state.builder
        .build_and(lhs_is_string, rhs_is_string, "add_both_string")
        .map_err(builder_error)?;
    let either_string = state.builder
        .build_or(lhs_is_string, rhs_is_string, "add_either_string")
        .map_err(builder_error)?;
    let both_seq = state.builder
        .build_and(lhs_is_seq, rhs_is_seq, "add_both_seq")
        .map_err(builder_error)?;
    let one_seq = state.builder
        .build_xor(lhs_is_seq, rhs_is_seq, "add_one_seq")
        .map_err(builder_error)?;

    // Two strings concatenate, and a string with anything else is CPython's
    // TypeError (the protocol, through `seq_mixed_bb`); then, among
    // non-strings: both sequences concatenate, a sequence mixed with a scalar
    // is the same TypeError (the numeric path would `fadd` an id), and
    // everything else goes to the checked arithmetic.
    let string_check_bb = state.context.append_basic_block(function, "add_string_check");
    let seq_check_bb = state.context.append_basic_block(function, "add_seq_check");
    state.builder
        .build_conditional_branch(both_string, concat_bb, string_check_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(string_check_bb);
    state.builder
        .build_conditional_branch(either_string, seq_mixed_bb, seq_check_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(seq_check_bb);
    let seq_mixed_check_bb = state.context.append_basic_block(function, "add_seq_mixed_check");
    state.builder
        .build_conditional_branch(both_seq, seq_concat_bb, seq_mixed_check_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(seq_mixed_check_bb);
    state.builder
        .build_conditional_branch(one_seq, seq_mixed_bb, numeric_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(concat_bb);
    let concatenated = emit_runtime_concat(state, lhs, rhs)?;
    state.builder.build_store(result_ptr, concatenated.payload()).map_err(builder_error)?;
    state.builder.build_store(result_tag_ptr, concatenated.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(seq_concat_bb);
    let joined = state.builder
        .build_call(
            state.rt.get("pyib_list_concat"),
            &[lhs.payload().into(), rhs.payload().into()],
            "add_seq_concat_call",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_concat returned void".to_owned())?
        .into_float_value();
    // The result follows the left operand's kind: tuple + tuple is a tuple.
    let lhs_is_tuple = state.builder.build_int_compare(
        inkwell::IntPredicate::EQ,
        lhs.tag(),
        tag_const(state, TAG_TUPLE),
        "add_lhs_tag_select",
    ).map_err(builder_error)?;
    let seq_result_tag = state.builder
        .build_select(lhs_is_tuple, tag_const(state, TAG_TUPLE), tag_const(state, TAG_LIST), "add_seq_result_tag")
        .map_err(builder_error)?;
    state.builder.build_store(result_ptr, joined).map_err(builder_error)?;
    state.builder.build_store(result_tag_ptr, seq_result_tag).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(numeric_bb);
    let sum = emit_checked_scalar_arithmetic(state, Some(unit), lhs, rhs, "+")?;
    state.builder.build_store(result_ptr, sum.payload()).map_err(builder_error)?;
    state.builder.build_store(result_tag_ptr, sum.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(seq_mixed_bb);
    let refused = emit_protocol_binary_fallback(state, unit, lhs, rhs, "+")?;
    state.builder.build_store(result_ptr, refused.payload()).map_err(builder_error)?;
    state.builder.build_store(result_tag_ptr, refused.tag()).map_err(builder_error)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue::new(
        state.builder
            .build_load(state.f64_type, result_ptr, "add_result_load")
            .map_err(builder_error)?
            .into_float_value(),
        state.builder
            .build_load(state.i32_type, result_tag_ptr, "add_result_tag_load")
            .map_err(builder_error)?
            .into_int_value(),
    ))
}

/// Refuse unsupported BigInt consumers before reading a heap handle as a number.
fn emit_to_double_if_bigint<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    if value.tag().get_zero_extended_constant().is_some_and(|tag| tag != TAG_BIGINT) {
        return Ok(value.payload());
    }
    state
        .builder
        .build_call(
            state.rt.get("pyib_bigint_to_double"),
            &[value.payload().into(), value.tag().into()],
            "bigint_as_f64",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_bigint_to_double returned void".to_owned())
        .map(|v| v.into_float_value())
}

pub(crate) fn emit_numeric_truediv<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let lhs_non_big = lhs.tag().get_zero_extended_constant().is_some_and(|t| t != TAG_BIGINT);
    let rhs_non_big = rhs.tag().get_zero_extended_constant().is_some_and(|t| t != TAG_BIGINT);
    let q = if lhs_non_big && rhs_non_big {
        state.builder.build_float_div(lhs.payload(), rhs.payload(), "fdiv")
            .map_err(builder_error)?
    } else {
        state.builder.build_call(
            state.rt.get("pyib_int_truediv"),
            &[lhs.payload().into(), lhs.tag().into(), rhs.payload().into(), rhs.tag().into()],
            "bigint_truediv",
        ).map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or("pyib_int_truediv returned void")?.into_float_value()
    };
    Ok(RuntimeValue::new(q, tag_const(state, TAG_FLOAT)))
}

fn emit_refuse_bigint_operands<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("BigInt guard outside a function")?;
    let left = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        lhs.tag(), tag_const(state, TAG_BIGINT), "lhs_bigint").map_err(builder_error)?;
    let right = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        rhs.tag(), tag_const(state, TAG_BIGINT), "rhs_bigint").map_err(builder_error)?;
    let bad = state.builder.build_or(left, right, "unsupported_bigint").map_err(builder_error)?;
    let refuse = state.context.append_basic_block(function, "bigint_refuse");
    let plain = state.context.append_basic_block(function, "bigint_plain");
    state.builder.build_conditional_branch(bad, refuse, plain).map_err(builder_error)?;
    state.builder.position_at_end(refuse);
    emit_trap(state, &format!("pyib: BigInt operator {symbol} is not supported"))?;
    state.builder.position_at_end(plain);
    Ok(())
}

/// Checked scalar +, - and *; all callers must preserve both returned fields.
/// Integer operands are never rounded through float arithmetic. Promotion uses
/// the original tagged operands, not a wrapped i64 or a rounded f64 result.
///
/// With a `unit`, operands that are not numbers at all go to the protocol
/// (`pyib_value_binary_fallback`): CPython's TypeError, or a Counter result.
/// Without one -- callers whose operands the lattice proved numeric -- that
/// branch cannot be reached and traps.
pub(crate) fn emit_checked_scalar_arithmetic<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: Option<&mut UnitState<'ctx>>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    use crate::ir::types::BinOp;
    let (op, code) = match symbol.trim().trim_end_matches('=') {
        "+" => (BinOp::Add, 0),
        "-" => (BinOp::Sub, 1),
        "*" => (BinOp::Mul, 2),
        _ => return Err(format!("not checked scalar arithmetic: {symbol}")),
    };
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("checked arithmetic outside a function")?;
    let small = state.context.append_basic_block(function, "arith_small");
    let classify = state.context.append_basic_block(function, "arith_classify");
    let native = state.context.append_basic_block(function, "arith_native");
    let float = state.context.append_basic_block(function, "arith_float");
    let boxed_small = state.context.append_basic_block(function, "arith_box_small");
    let after = state.context.append_basic_block(function, "arith_after");
    let is_tag = |value: RuntimeValue<'ctx>, tag: u64| {
        state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            value.tag(), tag_const(state, tag), "arith_tag").map_err(builder_error)
    };
    let left_int = state.builder.build_or(is_tag(lhs, TAG_INT)?, is_tag(lhs, TAG_BOOL)?,
        "arith_lhs_integral").map_err(builder_error)?;
    let right_int = state.builder.build_or(is_tag(rhs, TAG_INT)?, is_tag(rhs, TAG_BOOL)?,
        "arith_rhs_integral").map_err(builder_error)?;
    let both = state.builder.build_and(left_int, right_int, "arith_both_small").map_err(builder_error)?;
    let left_big = is_tag(lhs, TAG_BIGINT)?;
    let right_big = is_tag(rhs, TAG_BIGINT)?;
    let left_int_any = state.builder.build_or(left_int, left_big, "arith_lhs_int_any").map_err(builder_error)?;
    let right_int_any = state.builder.build_or(right_int, right_big, "arith_rhs_int_any").map_err(builder_error)?;
    let both_int_any = state.builder.build_and(left_int_any, right_int_any, "arith_both_int_any").map_err(builder_error)?;
    let left_numeric = state.builder.build_or(left_int_any, is_tag(lhs, TAG_FLOAT)?,
        "arith_lhs_numeric").map_err(builder_error)?;
    let right_numeric = state.builder.build_or(right_int_any, is_tag(rhs, TAG_FLOAT)?,
        "arith_rhs_numeric").map_err(builder_error)?;
    let numeric = state.builder.build_and(left_numeric, right_numeric, "arith_numeric").map_err(builder_error)?;
    state.builder.build_conditional_branch(both, small, classify).map_err(builder_error)?;

    state.builder.position_at_end(classify);
    // Exact integer pairs (with at least one BigInt) go to native integer
    // arithmetic; mixed BigInt/float goes to the float arm via conversion.
    state.builder.build_conditional_branch(both_int_any, native, float).map_err(builder_error)?;

    state.builder.position_at_end(small);
    // The fast path: both operands and the result within the small range
    // (|x| <= 2^53 - 1), computed on the f64 payloads directly. Every small
    // integer is an exact double, so when the true result is small too the
    // f64 operation is exact; when it is not, the rounded result is at least
    // 2^53 in magnitude (rounding is monotonic and 2^53 is representable), so
    // the same test sends it to the exact path below. That keeps the
    // loop-carried value a double with one fadd/fsub/fmul on its dependency
    // chain, instead of fptosi, a checked i64 operation and sitofp.
    let fabs = match state.module.get_function("llvm.fabs.f64") {
        Some(function) => function,
        None => state.module.add_function("llvm.fabs.f64",
            state.f64_type.fn_type(&[state.f64_type.into()], false), None),
    };
    let small_limit = state.f64_type.const_float(crate::numeric::SMALL_INTEGER_MAX as f64);
    let within = |value: FloatValue<'ctx>, label: &str| -> Result<IntValue<'ctx>, String> {
        let magnitude = state.builder.build_call(fabs, &[value.into()], "arith_magnitude")
            .map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or("llvm.fabs.f64 returned void")?.into_float_value();
        state.builder.build_float_compare(FloatPredicate::OLE, magnitude, small_limit, label)
            .map_err(builder_error)
    };
    let exact = match op {
        BinOp::Add => state.builder.build_float_add(lhs.payload(), rhs.payload(), "arith_small_fadd"),
        BinOp::Sub => state.builder.build_float_sub(lhs.payload(), rhs.payload(), "arith_small_fsub"),
        BinOp::Mul => state.builder.build_float_mul(lhs.payload(), rhs.payload(), "arith_small_fmul"),
        _ => unreachable!(),
    }.map_err(builder_error)?;
    // `0 * -5` is -0.0 as a double; an integer zero is +0.0.
    let exact = if op == BinOp::Mul {
        state.builder.build_float_add(exact, state.f64_type.const_zero(), "arith_small_unsigned_zero")
            .map_err(builder_error)?
    } else {
        exact
    };
    let lhs_small = within(lhs.payload(), "arith_lhs_within")?;
    let rhs_small = within(rhs.payload(), "arith_rhs_within")?;
    let result_small = within(exact, "arith_result_within")?;
    let operands_small = state.builder.build_and(lhs_small, rhs_small, "arith_operands_within")
        .map_err(builder_error)?;
    let fast = state.builder.build_and(operands_small, result_small, "arith_fast")
        .map_err(builder_error)?;
    let fast_block = state.context.append_basic_block(function, "arith_small_fast");
    let exact_block = state.context.append_basic_block(function, "arith_small_exact");
    state.builder.build_conditional_branch(fast, fast_block, exact_block).map_err(builder_error)?;
    state.builder.position_at_end(fast_block);
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;

    state.builder.position_at_end(exact_block);
    let i64_type = state.context.i64_type();
    // Preserve exact wide legacy inputs, but reject NaN/infinity and values
    // outside i64 before fptosi can produce poison. Results are normalized to
    // the contiguous small range or promoted through the original operands.
    let limit = state.f64_type.const_float(9223372036854775808.0);
    let minimum = state.f64_type.const_float(-9223372036854775808.0);
    let mut valid = state.context.bool_type().const_int(1, false);
    for value in [lhs, rhs] {
        let low = state.builder.build_float_compare(FloatPredicate::OGE, value.payload(), minimum, "small_operand_low")
            .map_err(builder_error)?;
        let high = state.builder.build_float_compare(FloatPredicate::OLT, value.payload(), limit, "small_operand_high")
            .map_err(builder_error)?;
        let bounded = state.builder.build_and(low, high, "small_operand_bounded").map_err(builder_error)?;
        valid = state.builder.build_and(valid, bounded, "small_operands_valid").map_err(builder_error)?;
    }
    let convert = state.context.append_basic_block(function, "arith_small_convert");
    let invalid = state.context.append_basic_block(function, "arith_invalid_small");
    state.builder.build_conditional_branch(valid, convert, invalid).map_err(builder_error)?;
    state.builder.position_at_end(invalid);
    emit_trap(state, "pyib: integer library operand exceeds the supported small-integer domain")?;
    state.builder.position_at_end(convert);
    let left = state.builder.build_float_to_signed_int(lhs.payload(), i64_type, "arith_lhs_i64")
        .map_err(builder_error)?;
    let right = state.builder.build_float_to_signed_int(rhs.payload(), i64_type, "arith_rhs_i64")
        .map_err(builder_error)?;
    let (out, overflow) = int_specialize::emit_i64_arithmetic(state, op, left, right)?;
    let high = i64_type.const_int(crate::numeric::SMALL_INTEGER_MAX as u64, false);
    let low = i64_type.const_int((-crate::numeric::SMALL_INTEGER_MAX) as u64, true);
    let above = state.builder.build_int_compare(inkwell::IntPredicate::SGT, out, high,
        "arith_above_small").map_err(builder_error)?;
    let below = state.builder.build_int_compare(inkwell::IntPredicate::SLT, out, low,
        "arith_below_small").map_err(builder_error)?;
    let outside = state.builder.build_or(above, below, "arith_outside_small").map_err(builder_error)?;
    let promote = state.builder.build_or(outside, overflow, "arith_promote").map_err(builder_error)?;
    state.builder.build_conditional_branch(promote, native, boxed_small).map_err(builder_error)?;

    state.builder.position_at_end(boxed_small);
    let small_payload = state.builder.build_signed_int_to_float(out, state.f64_type,
        "arith_small_payload").map_err(builder_error)?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;

    state.builder.position_at_end(native);
    let out_tag = entry_alloca(state, state.i32_type, "arith_native_tag")?;
    let native_payload = state.builder.build_call(state.rt.get("pyib_int_binary"), &[
        lhs.payload().into(), lhs.tag().into(), rhs.payload().into(), rhs.tag().into(),
        state.i32_type.const_int(code, false).into(), out_tag.into(),
    ], "arith_native_payload").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_int_binary returned void")?.into_float_value();
    let native_tag = state.builder.build_load(state.i32_type, out_tag, "arith_native_result_tag")
        .map_err(builder_error)?.into_int_value();
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;

    state.builder.position_at_end(float);
    let calculate = state.context.append_basic_block(function, "arith_float_calculate");
    let refuse = state.context.append_basic_block(function, "arith_bad_type");
    state.builder.build_conditional_branch(numeric, calculate, refuse).map_err(builder_error)?;
    state.builder.position_at_end(refuse);
    let fallback = match unit {
        Some(unit) => {
            let value = emit_protocol_binary_fallback(state, unit, lhs, rhs, symbol)?;
            let end = state.builder.get_insert_block().ok_or("missing fallback block")?;
            state.builder.build_unconditional_branch(after).map_err(builder_error)?;
            Some((value, end))
        }
        None => {
            emit_trap(state, &format!("pyib: unsupported scalar operands for {symbol}"))?;
            None
        }
    };
    state.builder.position_at_end(calculate);
    let lhs_f = emit_to_double_if_bigint(state, lhs)?;
    let rhs_f = emit_to_double_if_bigint(state, rhs)?;
    let float_payload = match op {
        BinOp::Add => state.builder.build_float_add(lhs_f, rhs_f, "arith_fadd"),
        BinOp::Sub => state.builder.build_float_sub(lhs_f, rhs_f, "arith_fsub"),
        BinOp::Mul => state.builder.build_float_mul(lhs_f, rhs_f, "arith_fmul"),
        _ => unreachable!(),
    }.map_err(builder_error)?;
    let calculate_end = state.builder.get_insert_block().ok_or("missing calculate block")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;

    state.builder.position_at_end(after);
    let payload = state.builder.build_phi(state.f64_type, "arith_payload").map_err(builder_error)?;
    payload.add_incoming(&[(&exact, fast_block), (&small_payload, boxed_small),
        (&native_payload, native), (&float_payload, calculate_end)]);
    let tag = state.builder.build_phi(state.i32_type, "arith_result_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&tag_const(state, TAG_INT), fast_block), (&tag_const(state, TAG_INT), boxed_small),
        (&native_tag, native), (&tag_const(state, TAG_FLOAT), calculate_end)]);
    if let Some((value, end)) = fallback {
        payload.add_incoming(&[(&value.payload(), end)]);
        tag.add_incoming(&[(&value.tag(), end)]);
    }
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value()))
}

/// Validate actual tags before examining numeric payloads. `Top`/unknown at
/// compile time is not evidence that an argument is numeric. The return bit
/// selects the native integer arm, including bool and heap-backed integers.
fn emit_divmod_operand_checks<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    symbol: &str,
) -> Result<IntValue<'ctx>, String> {
    let is_tag = |value: RuntimeValue<'ctx>, tag: u64| {
        state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            value.tag(), tag_const(state, tag), "divmod_tag").map_err(builder_error)
    };
    let integral = |value: RuntimeValue<'ctx>| -> Result<IntValue<'ctx>, String> {
        let inline = state.builder.build_or(is_tag(value, TAG_INT)?, is_tag(value, TAG_BOOL)?,
            "divmod_inline_integer").map_err(builder_error)?;
        state.builder.build_or(inline, is_tag(value, TAG_BIGINT)?,
            "divmod_integer").map_err(builder_error)
    };
    let left_int = integral(lhs)?;
    let right_int = integral(rhs)?;
    let left_float = is_tag(lhs, TAG_FLOAT)?;
    let right_float = is_tag(rhs, TAG_FLOAT)?;
    let left_number = state.builder.build_or(left_int, left_float, "divmod_left_number")
        .map_err(builder_error)?;
    let right_number = state.builder.build_or(right_int, right_float, "divmod_right_number")
        .map_err(builder_error)?;
    let numeric = state.builder.build_and(left_number, right_number, "divmod_numeric")
        .map_err(builder_error)?;
    let bad_type = state.builder.build_not(numeric, "divmod_bad_type").map_err(builder_error)?;
    let both_integer = state.builder.build_and(left_int, right_int, "divmod_both_integer")
        .map_err(builder_error)?;
    emit_condition_error_check(state, unit, instruction, bad_type, EXC_CODE_TYPE,
        &format!("unsupported numeric operands for {symbol}"))?;
    Ok(both_integer)
}

/// Canonical BigInts are nonzero (zero normalizes to an inline integer).
/// In particular, handle 0 denotes a nonzero integer, not a zero divisor.
/// Only the inline arm is allowed to compare a payload against numeric zero.
fn emit_divmod_divisor_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    rhs: RuntimeValue<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("divisor check outside a function")?;
    let inline = state.context.append_basic_block(function, "divmod_inline_divisor");
    let nonzero = state.context.append_basic_block(function, "divmod_nonzero_divisor");
    let bigint = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        rhs.tag(), tag_const(state, TAG_BIGINT), "divmod_divisor_bigint").map_err(builder_error)?;
    state.builder.build_conditional_branch(bigint, nonzero, inline).map_err(builder_error)?;
    state.builder.position_at_end(inline);
    let zero = state.builder.build_float_compare(FloatPredicate::OEQ,
        rhs.payload(), state.f64_type.const_zero(), "divmod_zero_divisor").map_err(builder_error)?;
    emit_condition_error_check(state, unit, instruction, zero, EXC_CODE_ZERO_DIVISION,
        zero_division_message(symbol))?;
    state.builder.build_unconditional_branch(nonzero).map_err(builder_error)?;
    state.builder.position_at_end(nonzero);
    Ok(())
}

/// Exact integer // and %, with a separate legacy floating-point arm.
///
/// Two inline integers whose magnitudes are at most 2^53-1 divide in i64
/// directly: the floor quotient's magnitude is at most the dividend's and the
/// remainder's is below the divisor's, so both stay canonical small integers
/// and need no promotion check. That bound also keeps `i64::MIN / -1` out, so
/// `sdiv`/`srem` cannot overflow, and the divisor check above has already
/// excluded zero. Everything else -- a BigInt, a wider legacy payload -- takes
/// the native helper, which consumes the original operands and normalizes the
/// result to an inline small integer or a BigInt. Both fields must survive the
/// merge.
pub(crate) fn emit_checked_scalar_division<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let code = match symbol.trim().trim_end_matches('=') {
        "//" => 3,
        "%" => 4,
        _ => return Err(format!("not integer floor division or modulo: {symbol}")),
    };
    let both_integer = emit_divmod_operand_checks(state, unit, instruction, lhs, rhs, symbol)?;
    emit_divmod_divisor_check(state, unit, instruction, rhs, symbol)?;
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("scalar division outside a function")?;
    let integer = state.context.append_basic_block(function, "division_integer");
    let small = state.context.append_basic_block(function, "division_small");
    let native = state.context.append_basic_block(function, "division_native");
    let float = state.context.append_basic_block(function, "division_float");
    let after = state.context.append_basic_block(function, "division_after");
    state.builder.build_conditional_branch(both_integer, integer, float).map_err(builder_error)?;

    state.builder.position_at_end(integer);
    // Inline tags only: a BigInt payload is a handle, not a number. Both
    // compares are ordered, so they are false for any NaN payload too.
    let small_max = crate::numeric::SMALL_INTEGER_MAX as f64;
    let mut fits = state.context.bool_type().const_int(1, false);
    for (value, name) in [(lhs, "lhs"), (rhs, "rhs")] {
        let bigint = state.builder.build_int_compare(inkwell::IntPredicate::EQ, value.tag(),
            tag_const(state, TAG_BIGINT), &format!("division_{name}_bigint")).map_err(builder_error)?;
        let inline = state.builder.build_not(bigint, &format!("division_{name}_inline"))
            .map_err(builder_error)?;
        let low = state.builder.build_float_compare(FloatPredicate::OGE, value.payload(),
            state.f64_type.const_float(-small_max), &format!("division_{name}_low")).map_err(builder_error)?;
        let high = state.builder.build_float_compare(FloatPredicate::OLE, value.payload(),
            state.f64_type.const_float(small_max), &format!("division_{name}_high")).map_err(builder_error)?;
        let bounded = state.builder.build_and(low, high, &format!("division_{name}_small"))
            .map_err(builder_error)?;
        let operand_fits = state.builder.build_and(inline, bounded, &format!("division_{name}_fits"))
            .map_err(builder_error)?;
        fits = state.builder.build_and(fits, operand_fits, "division_small_operands")
            .map_err(builder_error)?;
    }
    state.builder.build_conditional_branch(fits, small, native).map_err(builder_error)?;

    state.builder.position_at_end(small);
    let i64_type = state.context.i64_type();
    let left = state.builder.build_float_to_signed_int(lhs.payload(), i64_type, "division_lhs_i64")
        .map_err(builder_error)?;
    let right = state.builder.build_float_to_signed_int(rhs.payload(), i64_type, "division_rhs_i64")
        .map_err(builder_error)?;
    let truncated = state.builder.build_int_signed_div(left, right, "division_trunc_quotient")
        .map_err(builder_error)?;
    let remainder = state.builder.build_int_signed_rem(left, right, "division_trunc_remainder")
        .map_err(builder_error)?;
    // Python floors: a nonzero remainder whose sign differs from the divisor's
    // moves the quotient down one and the remainder up by the divisor.
    let zero = i64_type.const_zero();
    let nonzero = state.builder.build_int_compare(inkwell::IntPredicate::NE, remainder, zero,
        "division_remainder_nonzero").map_err(builder_error)?;
    let signs = state.builder.build_xor(remainder, right, "division_sign_mix").map_err(builder_error)?;
    let differ = state.builder.build_int_compare(inkwell::IntPredicate::SLT, signs, zero,
        "division_signs_differ").map_err(builder_error)?;
    let adjust = state.builder.build_and(nonzero, differ, "division_floor_adjust").map_err(builder_error)?;
    let small_result = if code == 3 {
        let lowered = state.builder.build_int_sub(truncated, i64_type.const_int(1, false),
            "division_floor_quotient").map_err(builder_error)?;
        state.builder.build_select(adjust, lowered, truncated, "division_quotient")
    } else {
        let raised = state.builder.build_int_add(remainder, right, "division_floor_remainder")
            .map_err(builder_error)?;
        state.builder.build_select(adjust, raised, remainder, "division_remainder")
    }.map_err(builder_error)?.into_int_value();
    let small_payload = state.builder.build_signed_int_to_float(small_result, state.f64_type,
        "division_small_payload").map_err(builder_error)?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;

    state.builder.position_at_end(native);
    let out_tag = entry_alloca(state, state.i32_type, "division_native_tag")?;
    let integer_payload = state.builder.build_call(state.rt.get("pyib_int_binary"), &[
        lhs.payload().into(), lhs.tag().into(), rhs.payload().into(), rhs.tag().into(),
        state.i32_type.const_int(code, false).into(), out_tag.into(),
    ], "division_native_payload").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_int_binary returned void")?.into_float_value();
    let integer_tag = state.builder.build_load(state.i32_type, out_tag, "division_native_result_tag")
        .map_err(builder_error)?.into_int_value();
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;

    state.builder.position_at_end(float);
    let lhs_f = emit_to_double_if_bigint(state, lhs)?;
    let rhs_f = emit_to_double_if_bigint(state, rhs)?;
    let float_payload = emit_float_divmod(state, lhs_f, rhs_f, code == 3)?;
    let float = state.builder.get_insert_block().ok_or("no block after float division")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;

    state.builder.position_at_end(after);
    let payload = state.builder.build_phi(state.f64_type, "division_payload").map_err(builder_error)?;
    payload.add_incoming(&[(&small_payload, small), (&integer_payload, native),
        (&float_payload, float)]);
    let tag = state.builder.build_phi(state.i32_type, "division_result_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&tag_const(state, TAG_INT), small), (&integer_tag, native),
        (&tag_const(state, TAG_FLOAT), float)]);
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value()))
}

/// `a // b` (`floor`) or `a % b` of two floats, by CPython's `float_divmod`:
/// the remainder is `fmod` moved onto the divisor's side, the quotient is
/// `(a - mod) / b` rounded to the nearest integer below, and zeros carry the
/// signs CPython gives them. Flooring `a / b` instead is wrong whenever the
/// quotient rounds up to an integer (`1.0 // 0.1` is 9.0, not 10.0). The
/// divisor is nonzero here.
fn emit_float_divmod<'ctx>(
    state: &mut CompilerState<'ctx>,
    a: FloatValue<'ctx>,
    b: FloatValue<'ctx>,
    floor: bool,
) -> Result<FloatValue<'ctx>, String> {
    let copysign = match state.module.get_function("llvm.copysign.f64") {
        Some(function) => function,
        None => state.module.add_function("llvm.copysign.f64",
            state.f64_type.fn_type(&[state.f64_type.into(), state.f64_type.into()], false), None),
    };
    let call2 = |state: &CompilerState<'ctx>, x: FloatValue<'ctx>, y: FloatValue<'ctx>, label: &str| {
        state.builder.build_call(copysign, &[x.into(), y.into()], label).map_err(builder_error)?
            .try_as_basic_value().basic().ok_or("llvm.copysign.f64 returned void".to_owned())
            .map(|value| value.into_float_value())
    };
    let zero = state.f64_type.const_zero();
    let one = state.f64_type.const_float(1.0);
    let modulo = state.builder.build_float_rem(a, b, "float_fmod").map_err(builder_error)?;
    let divided = state.builder.build_float_sub(a, modulo, "float_minus_mod").map_err(builder_error)?;
    let divided = state.builder.build_float_div(divided, b, "float_div_raw").map_err(builder_error)?;
    let mod_nonzero = state.builder.build_float_compare(FloatPredicate::UNE, modulo, zero, "float_mod_nonzero")
        .map_err(builder_error)?;
    let b_negative = state.builder.build_float_compare(FloatPredicate::OLT, b, zero, "float_b_negative")
        .map_err(builder_error)?;
    let mod_negative = state.builder.build_float_compare(FloatPredicate::OLT, modulo, zero, "float_mod_negative")
        .map_err(builder_error)?;
    let differ = state.builder.build_xor(b_negative, mod_negative, "float_signs_differ").map_err(builder_error)?;
    let adjust = state.builder.build_and(mod_nonzero, differ, "float_adjust").map_err(builder_error)?;
    if !floor {
        let moved = state.builder.build_float_add(modulo, b, "float_mod_moved").map_err(builder_error)?;
        let signed_zero = call2(state, zero, b, "float_mod_zero")?;
        let nonzero_result = state.builder.build_select(adjust, moved, modulo, "float_mod_adjusted")
            .map_err(builder_error)?.into_float_value();
        return Ok(state.builder.build_select(mod_nonzero, nonzero_result, signed_zero, "float_mod")
            .map_err(builder_error)?.into_float_value());
    }
    let lowered = state.builder.build_float_sub(divided, one, "float_div_lowered").map_err(builder_error)?;
    let div = state.builder.build_select(adjust, lowered, divided, "float_div").map_err(builder_error)?
        .into_float_value();
    let floored = state.builder.build_call(state.floor_fn, &[div.into()], "float_floor")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("llvm.floor.f64 returned void")?.into_float_value();
    let gap = state.builder.build_float_sub(div, floored, "float_floor_gap").map_err(builder_error)?;
    let round_up = state.builder.build_float_compare(FloatPredicate::OGT, gap,
        state.f64_type.const_float(0.5), "float_floor_round_up").map_err(builder_error)?;
    let raised = state.builder.build_float_add(floored, one, "float_floor_raised").map_err(builder_error)?;
    let floordiv = state.builder.build_select(round_up, raised, floored, "float_floordiv")
        .map_err(builder_error)?.into_float_value();
    let div_nonzero = state.builder.build_float_compare(FloatPredicate::UNE, div, zero, "float_div_nonzero")
        .map_err(builder_error)?;
    let quotient = state.builder.build_float_div(a, b, "float_true_quotient").map_err(builder_error)?;
    let signed_zero = call2(state, zero, quotient, "float_div_zero")?;
    Ok(state.builder.build_select(div_nonzero, floordiv, signed_zero, "float_floordiv_result")
        .map_err(builder_error)?.into_float_value())
}

/// Shared builtin emitter for already-evaluated operands. The runtime returns
/// a fresh tuple and preserves independent quotient/remainder integer tags.
/// Callers own tuple allocation tracking, exactly as for other builtin tuples.
pub(crate) fn emit_divmod_builtin<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_divmod_operand_checks(state, unit, instruction, lhs, rhs, "divmod")?;
    emit_divmod_divisor_check(state, unit, instruction, rhs, "divmod")?;
    let payload = state.builder.build_call(state.rt.get("pyib_divmod_value"), &[
        lhs.payload().into(), lhs.tag().into(), rhs.payload().into(), rhs.tag().into(),
    ], "divmod_value").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_divmod_value returned void")?.into_float_value();
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_TUPLE)))
}

/// Whether a tag is one of the three numeric ones.
///
/// `Bool` counts because Python says it does: `True + 1` is `2`, an int.
pub(crate) fn is_numeric_tag(tag: u64) -> bool {
    matches!(tag, TAG_FLOAT | TAG_INT | TAG_BOOL)
}

/// Whether a tag is one Python calls an integer.
fn is_integral_tag(tag: u64) -> bool {
    matches!(tag, TAG_INT | TAG_BOOL)
}

/// The tag `lhs <op> rhs` produces, when both operands' tags are known.
///
/// Python's rule, and the reason the tags exist: two ints give an int, a float
/// anywhere gives a float, and `/` gives a float whatever it divides -- `4 / 2`
/// is `2.0`. The *payload* is a double in every case, so this decides a tag
/// and nothing else; there is no conversion behind it.
fn numeric_result_tag(symbol: &str, lhs: u64, rhs: u64) -> u64 {
    if matches!(symbol, "/" | "/=") {
        return TAG_FLOAT;
    }
    if is_integral_tag(lhs) && is_integral_tag(rhs) {
        TAG_INT
    } else {
        TAG_FLOAT
    }
}

/// The same decision at runtime, for operands whose tags never settled.
///
/// Four instructions and no branch: the payload is a double either way, so only
/// the tag is in question. This is the whole cost of carrying `int` and `float`
/// separately through code the specializer cannot type.
fn emit_numeric_result_tag<'ctx>(
    state: &CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    if matches!(symbol, "/" | "/=") {
        return Ok(tag_const(state, TAG_FLOAT));
    }
    let integral = |value: RuntimeValue<'ctx>, name: &str| -> Result<IntValue<'ctx>, String> {
        let is_int = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                value.tag(),
                tag_const(state, TAG_INT),
                &format!("{name}_is_int"),
            )
            .map_err(builder_error)?;
        let is_bool = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                value.tag(),
                tag_const(state, TAG_BOOL),
                &format!("{name}_is_bool"),
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_or(is_int, is_bool, &format!("{name}_integral"))
            .map_err(builder_error)
    };
    let both = state
        .builder
        .build_and(integral(lhs, "lhs")?, integral(rhs, "rhs")?, "both_integral")
        .map_err(builder_error)?;
    Ok(state
        .builder
        .build_select(both, tag_const(state, TAG_INT), tag_const(state, TAG_FLOAT), "result_tag")
        .map_err(builder_error)?
        .into_int_value())
}

/// The dunder pair an operator dispatches to on an instance: the forward name
/// and the reflected one.
///
/// The arithmetic, matrix and bitwise operators. Comparison dunders are a different mechanism
/// -- `__eq__` is reached from `pyib_deep_equal` as well as from a call site,
/// so it is registered with the runtime rather than emitted here -- and the
/// in-place forms (`__iadd__`) are deliberately absent: without one Python
/// falls back to `__add__` and rebinds, which is what the augmented symbols
/// below already do.
fn operator_dunders(symbol: &str) -> Option<(&'static str, &'static str)> {
    Some(match symbol.trim_end_matches('=') {
        "+" => ("__add__", "__radd__"),
        "-" => ("__sub__", "__rsub__"),
        "*" => ("__mul__", "__rmul__"),
        "/" => ("__truediv__", "__rtruediv__"),
        "//" => ("__floordiv__", "__rfloordiv__"),
        "%" => ("__mod__", "__rmod__"),
        "**" => ("__pow__", "__rpow__"),
        "@" => ("__matmul__", "__rmatmul__"),
        "&" => ("__and__", "__rand__"),
        "|" => ("__or__", "__ror__"),
        "^" => ("__xor__", "__rxor__"),
        "<<" => ("__lshift__", "__rlshift__"),
        ">>" => ("__rshift__", "__rrshift__"),
        _ => return None,
    })
}

/// `a + b` where one side may be a class instance.
///
/// Python asks the left operand's type first and the right one's reflected
/// method second, and pyib can ask neither at compile time: an instance
/// attribute has no type in the lattice, so `self.points[i] * basis` arrives
/// with both sides unsettled. So the question is asked of the tag, at runtime,
/// and the ordinary numeric path is one arm of the same branch -- the shape
/// `emit_object_or_builtin_method` uses for a method name a builtin and a class
/// both claim.
///
/// An arm exists only when some class in the program defines that dunder, so a
/// program with no operator overloading anywhere emits exactly what it always
/// did. Codon's `chaos` is the program this is for: a `GVector` with `__add__`,
/// `__sub__`, `__mul__` and `__rmul__ = __mul__`, all reached through values
/// the lattice cannot name.
pub(crate) fn emit_capi_scalar_operand<'ctx>(
    state: &mut CompilerState<'ctx>, mut value: StackValueInfo<'ctx>,
) -> Result<StackValueInfo<'ctx>, String> {
    if !state.import_names.values().any(|module| module == "pyib_capi")
        || known_tag_of(value).is_some_and(|tag| tag != TAG_ARRAY)
    { return Ok(value); }
    let tag = entry_alloca(state, state.i32_type, "capi_scalar_tag")?;
    let payload = state.builder.build_call(state.rt.get("pyib_capi_scalar_operand"),
        &[value.runtime.payload().into(), value.runtime.tag().into(), tag.into()], "capi_scalar")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("capi scalar conversion returned void")?.into_float_value();
    let kind = state.builder.build_load(state.i32_type, tag, "capi_scalar_kind")
        .map_err(builder_error)?.into_int_value();
    value.runtime = RuntimeValue::new(payload, kind); value.known_tag = None; Ok(value)
}

pub(crate) fn emit_binary_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
) -> Result<(), String> {
    let rhs = pop_value_info(state, unit)?;
    let lhs = pop_value_info(state, unit)?;
    let lhs = emit_capi_scalar_operand(state, lhs)?;
    let rhs = emit_capi_scalar_operand(state, rhs)?;

    // Bytes arithmetic is the protocol's (`pyib_value_binary_fallback`): a
    // settled bytes operand goes there outright, an unsettled one branches
    // there at runtime, and neither ever reaches arithmetic on list row ids.
    let constant = |value: StackValueInfo<'ctx>| {
        value.known_tag.or_else(|| value.runtime.tag().get_zero_extended_constant())
    };
    let (lhs_kind, rhs_kind) = (constant(lhs), constant(rhs));
    if matches!(lhs_kind, Some(TAG_BYTES | TAG_BYTEARRAY))
        || matches!(rhs_kind, Some(TAG_BYTES | TAG_BYTEARRAY))
    {
        let result = emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)?;
        return push_value(state, unit, result);
    }
    if lhs_kind.is_none() || rhs_kind.is_none() {
        let lhs_bytes = emit_tag_in(state, lhs.runtime.tag(), &[TAG_BYTES, TAG_BYTEARRAY])?;
        let rhs_bytes = emit_tag_in(state, rhs.runtime.tag(), &[TAG_BYTES, TAG_BYTEARRAY])?;
        let any_bytes = state.builder.build_or(lhs_bytes, rhs_bytes, "binary_bytes").map_err(builder_error)?;
        let fast = state.builder.build_not(any_bytes, "binary_not_bytes").map_err(builder_error)?;
        let result = emit_branch_value(
            state,
            unit,
            fast,
            |state, unit| {
                push_value_info(state, unit, lhs)?;
                push_value_info(state, unit, rhs)?;
                emit_binary_op_from_stack(state, unit, instruction, symbol)?;
                pop_value(state, unit)
            },
            |state, unit| emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol),
        )?;
        return push_value(state, unit, result);
    }
    emit_binary_op_operands(state, unit, instruction, symbol, lhs, rhs)
}

/// `emit_binary_op` once bytes are ruled out: pops its own operands.
fn emit_binary_op_from_stack<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
) -> Result<(), String> {
    let rhs = pop_value_info(state, unit)?;
    let lhs = pop_value_info(state, unit)?;
    emit_binary_op_operands(state, unit, instruction, symbol, lhs, rhs)
}

fn emit_binary_op_operands<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
    lhs: StackValueInfo<'ctx>,
    rhs: StackValueInfo<'ctx>,
) -> Result<(), String> {
    if symbol.ends_with('=') {
        // Mutable list addition has its own branch even with unsettled tags.
        // Other mutable in-place operations are refused until modelled.
        let function = state.builder.get_insert_block().and_then(|b| b.get_parent()).ok_or("in-place operator outside function")?;
        let is_list = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            lhs.runtime.tag(), tag_const(state, TAG_LIST), "inplace_list").map_err(builder_error)?;
        let list_bb = state.context.append_basic_block(function, "inplace_list");
        let other_bb = state.context.append_basic_block(function, "inplace_other");
        let done_bb = state.context.append_basic_block(function, "inplace_done");
        let payload = entry_alloca(state, state.f64_type, "inplace_payload")?;
        let tag = entry_alloca(state, state.i32_type, "inplace_tag")?;
        state.builder.build_conditional_branch(is_list, list_bb, other_bb).map_err(builder_error)?;
        state.builder.position_at_end(list_bb);
        if symbol == "+=" {
            let out = state.builder.build_call(state.rt.get("pyib_list_iadd"),
                &[lhs.runtime.payload().into(), rhs.runtime.payload().into(), rhs.runtime.tag().into()], "list_iadd")
                .map_err(builder_error)?.try_as_basic_value().basic().ok_or("list_iadd returned void")?.into_float_value();
            state.builder.build_store(payload, out).map_err(builder_error)?;
            state.builder.build_store(tag, tag_const(state, TAG_LIST)).map_err(builder_error)?;
            state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        } else if symbol == "*=" {
            // The count must be an int; anything else is CPython's TypeError.
            let int_count = emit_tag_in(state, rhs.runtime.tag(), &[TAG_INT, TAG_BOOL])?;
            let bad_count = state.builder.build_not(int_count, "list_imul_bad_count").map_err(builder_error)?;
            emit_condition_error_check(state, unit, instruction, bad_count, EXC_CODE_TYPE,
                "can't multiply sequence by non-int")?;
            let out = state.builder.build_call(state.rt.get("pyib_list_imul"),
                &[lhs.runtime.payload().into(), rhs.runtime.payload().into()], "list_imul")
                .map_err(builder_error)?.try_as_basic_value().basic().ok_or("list_imul returned void")?.into_float_value();
            state.builder.build_store(payload, out).map_err(builder_error)?;
            state.builder.build_store(tag, tag_const(state, TAG_LIST)).map_err(builder_error)?;
            state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        } else {
            emit_trap(state, &format!("pyib: list {symbol} is not supported"))?;
        }
        state.builder.position_at_end(other_bb);
        let is_set = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            lhs.runtime.tag(), tag_const(state, TAG_SET), "inplace_set").map_err(builder_error)?;
        let set_bb = state.context.append_basic_block(function, "inplace_set_refusal");
        let scalar_bb = state.context.append_basic_block(function, "inplace_scalar");
        state.builder.build_conditional_branch(is_set, set_bb, scalar_bb).map_err(builder_error)?;
        state.builder.position_at_end(set_bb);
        if let Some(op) = match symbol { "|=" => Some(0), "&=" => Some(1), "-=" => Some(2), "^=" => Some(3), _ => None } {
            let out = state.builder.build_call(state.rt.get("pyib_set_inplace"),
                &[lhs.runtime.payload().into(), rhs.runtime.payload().into(), rhs.runtime.tag().into(), state.i32_type.const_int(op, false).into()], "set_inplace")
                .map_err(builder_error)?.try_as_basic_value().basic().ok_or("set_inplace returned void")?.into_float_value();
            emit_propagation_check(state, unit, instruction)?;
            state.builder.build_store(payload, out).map_err(builder_error)?;
            state.builder.build_store(tag, tag_const(state, TAG_SET)).map_err(builder_error)?;
            state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        } else { emit_trap(state, &format!("pyib: set {symbol} is not supported"))?; }
        state.builder.position_at_end(scalar_bb);
        let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            lhs.runtime.tag(), tag_const(state, TAG_ARRAY), "inplace_array").map_err(builder_error)?;
        let array_bb = state.context.append_basic_block(function, "inplace_array_refusal");
        let fallback_scalar = state.context.append_basic_block(function, "inplace_nonarray");
        state.builder.build_conditional_branch(is_array, array_bb, fallback_scalar).map_err(builder_error)?;
        state.builder.position_at_end(array_bb);
        match emit_array_inplace(state, symbol, lhs.runtime, rhs.runtime)? {
            Some(result) => {
                state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
            }
            None => emit_trap(state, &format!("pyib: array {symbol} is not supported"))?,
        }
        state.builder.position_at_end(fallback_scalar);
        // Prefer __iadd__ etc; ordinary forward/reflected dispatch is fallback.
        let inplace_name = match symbol {
            "+=" => "__iadd__", "-=" => "__isub__", "*=" => "__imul__", "/=" => "__itruediv__",
            "//=" => "__ifloordiv__", "%=" => "__imod__", "**=" => "__ipow__",
            "|=" => "__ior__", "&=" => "__iand__", "^=" => "__ixor__", "<<=" => "__ilshift__", ">>=" => "__irshift__",
            _ => return Err(format!("unsupported in-place operation {symbol}")),
        };
        let implementations = state.member_implementations(inplace_name, false);
        if !implementations.is_empty() && known_tag_of(lhs).is_none_or(|t| t == TAG_OBJECT) {
            let object_bb = state.context.append_basic_block(function, "inplace_object");
            let fallback_bb = state.context.append_basic_block(function, "inplace_fallback");
            let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                lhs.runtime.tag(), tag_const(state, TAG_OBJECT), "inplace_is_object").map_err(builder_error)?;
            state.builder.build_conditional_branch(is_object, object_bb, fallback_bb).map_err(builder_error)?;
            state.builder.position_at_end(object_bb);
            let class_id = emit_object_class(state, unit, lhs.runtime)?;
            for (class, callee) in implementations {
                let hit = state.context.append_basic_block(function, "inplace_method");
                let next = state.context.append_basic_block(function, "inplace_next");
                let yes = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                    class_id, state.i32_type.const_int(class, false), "inplace_class").map_err(builder_error)?;
                state.builder.build_conditional_branch(yes, hit, next).map_err(builder_error)?;
                state.builder.position_at_end(hit);
                let result = emit_direct_call(state, unit, instruction, &callee, &[lhs, rhs], None)?;
                emit_propagation_check(state, unit, instruction)?;
                let is_ni = emit_is_not_implemented(state, result)?;
                let store_bb = state.context.append_basic_block(function, "inplace_store");
                state.builder.build_conditional_branch(is_ni, fallback_bb, store_bb).map_err(builder_error)?;
                state.builder.position_at_end(store_bb);
                state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
                state.builder.position_at_end(next);
            }
            state.builder.build_unconditional_branch(fallback_bb).map_err(builder_error)?;
            state.builder.position_at_end(fallback_bb);
        }
        // `x += y` on a list subclass instance extends its base in place and
        // stays the instance (`list.__iadd__`).
        if matches!(symbol, "+=" | "*=") && state.classes.values().any(|info| info.list_base)
            && known_tag_of(lhs).is_none_or(|t| t == TAG_OBJECT)
        {
            let base_tag = state.builder.build_call(state.rt.get("pyib_builtin_base_tag"), &[
                lhs.runtime.payload().into(), lhs.runtime.tag().into(),
            ], "iadd_base_tag").map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or("pyib_builtin_base_tag returned void")?.into_int_value();
            let is_list = state.builder.build_int_compare(inkwell::IntPredicate::EQ, base_tag,
                tag_const(state, TAG_LIST), "iadd_list_base").map_err(builder_error)?;
            let base_bb = state.context.append_basic_block(function, "inplace_list_base");
            let rest_bb = state.context.append_basic_block(function, "inplace_not_list_base");
            state.builder.build_conditional_branch(is_list, base_bb, rest_bb).map_err(builder_error)?;
            state.builder.position_at_end(base_bb);
            let value = emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)?;
            state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
            state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
            state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
            state.builder.position_at_end(rest_bb);
        }
        push_value_info(state, unit, lhs)?;
        push_value_info(state, unit, rhs)?;
        emit_binary_op(state, unit, instruction, symbol.trim_end_matches('='))?;
        let value = pop_value(state, unit)?;
        state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
        state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        state.builder.position_at_end(done_bb);
        let value = state.builder.build_load(state.f64_type, payload, "inplace_result").map_err(builder_error)?.into_float_value();
        let kind = state.builder.build_load(state.i32_type, tag, "inplace_result_tag").map_err(builder_error)?.into_int_value();
        return push_value(state, unit, RuntimeValue::new(value, kind));
    }

    // Which arms this operator could need, and whether the operands could reach
    // them. A side the lattice settled as something other than an instance can
    // never take the object arm, and settling both is what keeps this out of
    // every arithmetic expression in every program that has no classes in it.
    let could_be_object =
        |info: StackValueInfo<'ctx>| known_tag_of(info).is_none_or(|tag| tag == TAG_OBJECT);
    let dunders = operator_dunders(symbol).filter(|_| state.uses_objects());
    let side = |could: bool, name: Option<&'static str>| match (could, name) {
        (false, _) => OperandSide::Settled,
        (true, Some(name)) if !state.member_implementations(name, false).is_empty() => {
            OperandSide::Dunder(name)
        }
        (true, _) => OperandSide::Refuse,
    };
    let forward = side(dunders.is_some() && could_be_object(lhs), dunders.map(|(n, _)| n));
    let reflected = side(dunders.is_some() && could_be_object(rhs), dunders.map(|(_, n)| n));
    if !matches!((forward, reflected), (OperandSide::Settled, OperandSide::Settled)) {
        return emit_operator_dunder(state, unit, instruction, symbol, lhs, rhs, forward, reflected);
    }

    emit_binary_op_or_set(state, unit, instruction, symbol, lhs, rhs)
}

/// The set arm and then the ordinary operator.
///
/// Reached from two places -- straight from `emit_binary_op` when no operand
/// could be an instance, and from the dunder branch's fall-through when one
/// could be and turned out not to be. Both need it: `pair.union() - set()` has
/// an unsettled left operand, so *any* class in the program sends it down the
/// dunder branch, and what that branch falls through to has to be the whole of
/// what `-` means rather than the arithmetic half.
fn emit_binary_op_or_set<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
    lhs: StackValueInfo<'ctx>,
    rhs: StackValueInfo<'ctx>,
) -> Result<(), String> {
    // Set algebra between operands the lattice could not both settle.
    //
    // `a - b` is a difference when both are sets and a subtraction otherwise,
    // and the IR arm that decides it needs *both* tags at compile time -- so a
    // set behind an attribute fell through to arithmetic and `s & other`
    // returned a number computed from two row ids. `tests/fuzz_programs.py`
    // wrote the program that found it, which is the argument for that harness
    // in one line.
    let could_be_set = |info: StackValueInfo<'ctx>| {
        known_tag_of(info).is_none_or(|tag| tag == TAG_SET)
    };
    let unsettled = known_tag_of(lhs).is_none() || known_tag_of(rhs).is_none();
    if state.uses_set
        && is_set_operator(symbol)
        && unsettled
        && could_be_set(lhs)
        && could_be_set(rhs)
    {
        return emit_set_or_arithmetic(state, unit, instruction, symbol, lhs, rhs);
    }

    emit_binary_op_settled(state, unit, instruction, symbol, lhs, rhs)
}

/// The four operators that mean set algebra between two sets.
///
/// `-` is the one that matters: it is the only one of the four with an
/// arithmetic meaning pyib also emits, so it is the only one where falling
/// through was a wrong answer rather than a trap. The other three are here
/// because the same test decides all four.
fn is_set_operator(symbol: &str) -> bool {
    matches!(symbol.trim().trim_end_matches('='), "|" | "&" | "-" | "^")
}

/// `a - b` where either side may be a set: the difference when both turn out to
/// be, the arithmetic otherwise.
///
/// Both, because a set operation needs two sets -- unlike the object arms
/// above, where one instance is enough to decide. A program with no set in it
/// never reaches here at all: `uses_set` is read at the call site.
fn emit_set_or_arithmetic<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
    lhs: StackValueInfo<'ctx>,
    rhs: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no function for a set operator"))?;
    let set_tag = tag_const(state, TAG_SET);
    let lhs_is_set = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.runtime.tag(),
            set_tag,
            "setop_lhs_is_set",
        )
        .map_err(builder_error)?;
    let rhs_is_set = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            rhs.runtime.tag(),
            set_tag,
            "setop_rhs_is_set",
        )
        .map_err(builder_error)?;
    let both = state
        .builder
        .build_and(lhs_is_set, rhs_is_set, "setop_both_sets")
        .map_err(builder_error)?;
    let value_ptr = entry_alloca(state, state.f64_type, "setop_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "setop_tag")?;
    let set_bb = state.context.append_basic_block(function, "setop_sets");
    let plain_bb = state.context.append_basic_block(function, "setop_plain");
    let after_bb = state.context.append_basic_block(function, "setop_after");
    state
        .builder
        .build_conditional_branch(both, set_bb, plain_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(set_bb);
    let result = emit_set_binary(state, symbol, lhs.runtime, rhs.runtime)?
        .ok_or_else(|| error_at(instruction, format!("'{symbol}' is not a set operator")))?;
    state
        .builder
        .build_store(value_ptr, result.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, result.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(plain_bb);
    emit_binary_op_settled(state, unit, instruction, symbol, lhs, rhs)?;
    let plain = pop_value(state, unit)?;
    state
        .builder
        .build_store(value_ptr, plain.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, plain.tag())
        .map_err(builder_error)?;
    if !block_has_terminator(state) {
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "setop_result")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "setop_result_tag")
        .map_err(builder_error)?
        .into_int_value();
    push_value(state, unit, RuntimeValue::new(value, tag))
}

/// What one operand of an arithmetic operator needs, once the program has
/// classes in it at all.
///
/// `Refuse` is the arm that makes the other two worth having. Arithmetic on an
/// unsettled value applies the machine operation to the *payload*, so an
/// instance with no matching dunder used to come back as a number computed from
/// its row id -- `2 * v` printed `0.0` for a `V` whose class defines `__mul__`
/// but not `__rmul__`. Nothing said so. A trap naming the operator and the
/// method it looked for is the whole of the fix, and it costs one tag compare
/// on a branch the settled path never takes.
#[derive(Clone, Copy, PartialEq, Eq)]
enum OperandSide {
    /// The lattice ruled an instance out; no arm, and no compare.
    Settled,
    /// Some class defines this dunder: call it on whichever operand is the
    /// instance.
    Dunder(&'static str),
    /// Could be an instance, and no class defines the method it would need.
    Refuse,
}

/// The branch itself: the forward dunder, then the reflected one, then the
/// operator as it would have been emitted with no classes in the program.
#[allow(clippy::too_many_arguments)]
fn emit_operator_dunder<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
    lhs: StackValueInfo<'ctx>,
    rhs: StackValueInfo<'ctx>,
    forward: OperandSide,
    reflected: OperandSide,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no function for an operator dunder"))?;
    let value_ptr = entry_alloca(state, state.f64_type, "op_dunder_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "op_dunder_tag")?;
    let after_bb = state.context.append_basic_block(function, "op_dunder_after");
    let plain_bb = state.context.append_basic_block(function, "op_plain");
    let refuse_bb = state.context.append_basic_block(function, "op_dunder_refuse");
    let lhs_ni_slot = if matches!(forward, OperandSide::Dunder(_)) {
        let slot = entry_alloca(state, state.context.bool_type(), "op_lhs_ni")?;
        state
            .builder
            .build_store(slot, state.context.bool_type().const_zero())
            .map_err(builder_error)?;
        Some(slot)
    } else {
        None
    };

    let object_tag = tag_const(state, TAG_OBJECT);
    // `receiver.name(other)`, with the result stored and control merged. If the
    // dunder returns `NotImplemented`, branch to `on_not_implemented` instead.
    let arm = |state: &mut CompilerState<'ctx>,
                   unit: &mut UnitState<'ctx>,
                   name: &str,
                   receiver: StackValueInfo<'ctx>,
                   other: StackValueInfo<'ctx>,
                   on_not_implemented: inkwell::basic_block::BasicBlock<'ctx>,
                   ni_flag: Option<inkwell::values::PointerValue<'ctx>>|
     -> Result<(), String> {
        push_value_info(state, unit, receiver)?;
        emit_method_call(state, unit, instruction, name, &[other], None, None)?;
        let result = pop_value(state, unit)?;
        let is_ni = emit_is_not_implemented(state, result)?;
        let ni_bb = state.context.append_basic_block(function, "op_dunder_ni");
        let store_bb = state.context.append_basic_block(function, "op_dunder_store");
        state
            .builder
            .build_conditional_branch(is_ni, ni_bb, store_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(ni_bb);
        if let Some(slot) = ni_flag {
            state
                .builder
                .build_store(slot, state.context.bool_type().const_int(1, false))
                .map_err(builder_error)?;
        }
        state
            .builder
            .build_unconditional_branch(on_not_implemented)
            .map_err(builder_error)?;
        state.builder.position_at_end(store_bb);
        state
            .builder
            .build_store(value_ptr, result.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, result.tag())
            .map_err(builder_error)?;
        if !block_has_terminator(state) {
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
        Ok(())
    };

    // Left operand first, which is the order Python asks in.
    if forward != OperandSide::Settled {
        let hit_bb = state.context.append_basic_block(function, "op_forward");
        let next_bb = state.context.append_basic_block(function, "op_reflected");
        let is_object = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                lhs.runtime.tag(),
                object_tag,
                "op_lhs_is_object",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(is_object, hit_bb, next_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(hit_bb);
        match forward {
            OperandSide::Dunder(name) => arm(state, unit, name, lhs, rhs, next_bb, lhs_ni_slot)?,
            _ if list_base_operand(state, symbol) => {
                // A list subclass instance concatenates or repeats as its base
                // list; anything else still raises in the protocol.
                let value = emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)?;
                state.builder.build_store(value_ptr, value.payload()).map_err(builder_error)?;
                state.builder.build_store(tag_ptr, value.tag()).map_err(builder_error)?;
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            }
            _ => emit_operand_refusal(state, unit, symbol, lhs.runtime, rhs.runtime)?,
        }
        state.builder.position_at_end(next_bb);
    }

    if reflected != OperandSide::Settled {
        let hit_bb = state.context.append_basic_block(function, "op_reflected_hit");
        let is_object = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                rhs.runtime.tag(),
                object_tag,
                "op_rhs_is_object",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(is_object, hit_bb, plain_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(hit_bb);
        match reflected {
            OperandSide::Dunder(name) => arm(state, unit, name, rhs, lhs, refuse_bb, None)?,
            _ if list_base_operand(state, symbol) => {
                // A list subclass instance concatenates or repeats as its base
                // list; anything else still raises in the protocol.
                let value = emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)?;
                state.builder.build_store(value_ptr, value.payload()).map_err(builder_error)?;
                state.builder.build_store(tag_ptr, value.tag()).map_err(builder_error)?;
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            }
            _ => emit_operand_refusal(state, unit, symbol, lhs.runtime, rhs.runtime)?,
        }
    } else {
        state
            .builder
            .build_unconditional_branch(plain_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(refuse_bb);
    if list_base_operand(state, symbol) {
        let value = emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)?;
        state.builder.build_store(value_ptr, value.payload()).map_err(builder_error)?;
        state.builder.build_store(tag_ptr, value.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    } else {
        emit_operand_refusal(state, unit, symbol, lhs.runtime, rhs.runtime)?;
    }

    // Neither side was an instance, so this is the operator the rest of the
    // compiler emits -- reached through the one function that emits it, so the
    // two can never disagree about what `%` or `//` means. Set algebra
    // included: `-` between two sets is a difference whether or not the program
    // also has a class with a `__sub__`.
    state.builder.position_at_end(plain_bb);
    if let Some(slot) = lhs_ni_slot {
        let saw_ni = state
            .builder
            .build_load(state.context.bool_type(), slot, "op_lhs_ni_load")
            .map_err(builder_error)?
            .into_int_value();
        let real_plain = state.context.append_basic_block(function, "op_real_plain");
        state
            .builder
            .build_conditional_branch(saw_ni, refuse_bb, real_plain)
            .map_err(builder_error)?;
        state.builder.position_at_end(real_plain);
    }
    // An operand settled as an instance never gets here -- one of the arms
    // above took it -- and the plain operator would refuse it at compile time
    // (`'**' needs numbers`) for a branch that cannot run.
    if known_tag_of(lhs) == Some(TAG_OBJECT) || known_tag_of(rhs) == Some(TAG_OBJECT) {
        state.builder.build_unreachable().map_err(builder_error)?;
        state.builder.position_at_end(after_bb);
        let value = state.builder.build_load(state.f64_type, value_ptr, "op_dunder_result").map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, tag_ptr, "op_dunder_result_tag").map_err(builder_error)?.into_int_value();
        return push_value(state, unit, RuntimeValue::new(value, tag));
    }
    emit_binary_op_or_set(state, unit, instruction, symbol, lhs, rhs)?;
    let plain = pop_value(state, unit)?;
    state
        .builder
        .build_store(value_ptr, plain.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, plain.tag())
        .map_err(builder_error)?;
    if !block_has_terminator(state) {
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "op_dunder_result")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "op_dunder_result_tag")
        .map_err(builder_error)?
        .into_int_value();
    push_value(state, unit, RuntimeValue::new(value, tag))
}

/// An instance reached an operator no class in this program overloads:
/// CPython's `TypeError: unsupported operand type(s) for +: 'A' and 'B'`,
/// Whether `a <symbol> b` on an instance with no dunder may be a list
/// subclass's `+` or `*`, which `pyib_value_binary_fallback` answers.
fn list_base_operand(state: &CompilerState<'_>, symbol: &str) -> bool {
    matches!(symbol, "+" | "*") && state.classes.values().any(|info| info.list_base)
}

/// raised through the protocol, which names both classes.
fn emit_operand_refusal<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<(), String> {
    emit_protocol_binary_fallback(state, unit, lhs, rhs, symbol)?;
    if !block_has_terminator(state) {
        state.builder.build_unreachable().map_err(builder_error)?;
    }
    Ok(())
}

/// Arbitrary-precision integer bitwise (`&`, `|`, `^`) and shifts (`<<`, `>>`).
/// Validates integer tags (INT/BOOL/BIGINT) and non-negative shift counts; uses
/// inline i64 on the fast path when both operands are small inline integers and
/// the operation cannot exceed 53 bits, and promotes seamlessly to `pyib_int_binary`.
fn emit_checked_integer_bitwise<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let op_code: u64 = match symbol.trim().trim_end_matches('=') {
        "<<" => 5,
        ">>" => 6,
        "&" => 7,
        "|" => 8,
        "^" => 9,
        _ => return Err(format!("not integer bitwise/shift operator: {symbol}")),
    };
    let is_shift = op_code == 5 || op_code == 6;
    let lhs_small = lhs.tag().get_zero_extended_constant().is_some_and(|t| t == TAG_INT || t == TAG_BOOL);
    let rhs_small = rhs.tag().get_zero_extended_constant().is_some_and(|t| t == TAG_INT || t == TAG_BOOL);
    if !is_shift && lhs_small && rhs_small {
        let i64t = state.context.i64_type();
        let lhs_i = state.builder.build_float_to_signed_int(lhs.payload(), i64t, "bit_lhs").map_err(builder_error)?;
        let rhs_i = state.builder.build_float_to_signed_int(rhs.payload(), i64t, "bit_rhs").map_err(builder_error)?;
        let res_i = match op_code {
            7 => state.builder.build_and(lhs_i, rhs_i, "bit_and"),
            8 => state.builder.build_or(lhs_i, rhs_i, "bit_or"),
            9 => state.builder.build_xor(lhs_i, rhs_i, "bit_xor"),
            _ => unreachable!(),
        }.map_err(builder_error)?;
        let out = state.builder.build_signed_int_to_float(res_i, state.f64_type, "bit_to_float").map_err(builder_error)?;
        return Ok(RuntimeValue::new(out, tag_const(state, TAG_INT)));
    }
    let out_tag = entry_alloca(state, state.i32_type, "bit_out_tag")?;
    let out_status = entry_alloca(state, state.i32_type, "bit_out_status")?;
    let val = state.builder.build_call(
        state.rt.get("pyib_int_bitwise_checked"),
        &[
            lhs.payload().into(),
            lhs.tag().into(),
            rhs.payload().into(),
            rhs.tag().into(),
            state.i32_type.const_int(op_code, false).into(),
            out_tag.into(),
            out_status.into(),
        ],
        "bit_checked",
    ).map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_int_bitwise_checked returned void")?.into_float_value();
    let status = state.builder.build_load(state.i32_type, out_status, "bit_status_load")
        .map_err(builder_error)?.into_int_value();
    let tag = state.builder.build_load(state.i32_type, out_tag, "bit_tag_load")
        .map_err(builder_error)?.into_int_value();
    emit_runtime_status_check(
        state,
        unit,
        instruction,
        status,
        1,
        EXC_CODE_TYPE,
        if is_shift {
            "shift operands must be integers"
        } else {
            "bitwise operands must be integers"
        },
    )?;
    if is_shift {
        emit_runtime_status_check(
            state,
            unit,
            instruction,
            status,
            2,
            EXC_CODE_VALUE,
            "negative shift count",
        )?;
    }
    Ok(RuntimeValue::new(val, tag))
}

fn emit_tuple_repeat<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, instruction: &PyInstruction,
    tuple: RuntimeValue<'ctx>, count: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_refuse_bigint_operands(state, tuple, count, "repetition")?;
    let status = entry_alloca(state, state.i32_type, "tuple_repeat_status")?;
    let value = state.builder.build_call(state.rt.get("pyib_tuple_repeat"),
        &[tuple.payload().into(), count.payload().into(), count.tag().into(), status.into()], "tuple_repeat")
        .map_err(builder_error)?.try_as_basic_value().basic().ok_or("tuple_repeat returned void")?.into_float_value();
    let status = state.builder.build_load(state.i32_type, status, "tuple_repeat_error")
        .map_err(builder_error)?.into_int_value();
    emit_runtime_status_check(state, unit, instruction, status, 1, EXC_CODE_TYPE,
        "tuple repetition requires an integer count")?;
    let overflow = state.exc_classes.builtin_code("OverflowError").ok_or("missing OverflowError")?;
    emit_runtime_status_check(state, unit, instruction, status, 2, overflow,
        "tuple repetition exceeds native sequence size")?;
    let unsupported = state.exc_classes.builtin_code("NotImplementedError").ok_or("missing NotImplementedError")?;
    emit_runtime_status_check(state, unit, instruction, status, 3, unsupported,
        "tuple repetition with this index protocol is not supported")?;
    Ok(RuntimeValue::new(value, tag_const(state, TAG_TUPLE)))
}

/// CPython's TypeError for `@` on two numbers, then a fresh block for the
/// emitter to finish its (unreachable) result in.
fn emit_matmul_refusal<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<inkwell::values::FloatValue<'ctx>, String> {
    if state.uses_exceptions {
        emit_raise_builtin(state, unit, instruction, EXC_CODE_TYPE, "unsupported operand type(s) for @")?;
    } else {
        emit_trap(state, "pyib: unsupported operand type(s) for @")?;
    }
    if !block_has_terminator(state) {
        state.builder.build_unreachable().map_err(builder_error)?;
    }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("'@' outside a function")?;
    let after = state.context.append_basic_block(function, "matmul_refused");
    state.builder.position_at_end(after);
    Ok(state.f64_type.const_zero())
}

fn emit_binary_op_settled<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
    lhs: StackValueInfo<'ctx>,
    rhs: StackValueInfo<'ctx>,
) -> Result<(), String> {

    // Object forward/reflected/in-place dunders have already dispatched before
    // reaching here. String formatting is not integer remainder, and its right
    // operand (including a numeric zero or a heap integer) is not a divisor.
    if matches!(symbol, "%" | "%=")
        && (lhs.known_string_id.is_some() || is_const_string_tag(state, lhs.runtime.tag()))
    {
        let value = emit_percent_string_format(state, unit, instruction, lhs, rhs)?;
        return push_value(state, unit, value);
    }
    // This route precedes every raw zero check, numeric f64 shortcut and BigInt
    // refusal. Settled, unsettled and dunder-fallback numeric operands all take
    // the same actual-tag dispatch and preserve the returned payload/tag pair.
    if matches!(symbol, "//" | "//=" | "%" | "%=") {
        let value = emit_checked_scalar_division(state, unit, instruction,
            lhs.runtime, rhs.runtime, symbol)?;
        return push_value(state, unit, value);
    }
    if !is_magnitude_growing_op(symbol)
        && !matches!(
            symbol,
            "/" | "/=" | "**" | "**=" | "&" | "&=" | "|" | "|=" | "^" | "^=" | "<<" | "<<=" | ">>" | ">>="
        )
    {
        emit_refuse_bigint_operands(state, lhs.runtime, rhs.runtime, symbol)?;
    }
    if is_division_symbol(symbol) {
        emit_divmod_divisor_check(state, unit, instruction, rhs.runtime, symbol)?;
    }

    // Tuple repetition preserves exact tuple identity for a count of one.
    // Lists retain their existing fresh-copy repetition path.
    if matches!(symbol, "*" | "*=") {
        if known_tag_of(lhs) == Some(TAG_TUPLE) || known_tag_of(rhs) == Some(TAG_TUPLE) {
            let (tuple, count) = if known_tag_of(lhs) == Some(TAG_TUPLE) {
                (lhs.runtime, rhs.runtime)
            } else { (rhs.runtime, lhs.runtime) };
            let value = emit_tuple_repeat(state, unit, instruction, tuple, count)?;
            return push_value(state, unit, value);
        }
        if known_tag_of(lhs) == Some(TAG_LIST) || known_tag_of(rhs) == Some(TAG_LIST) {
            let (list, count) = match known_tag_of(lhs) == Some(TAG_LIST) {
                true => (lhs.runtime, rhs.runtime),
                false => (rhs.runtime, lhs.runtime),
            };
            emit_refuse_bigint_operands(state, list, count, "repetition")?;
            // Signed on purpose: a negative count is an empty list in Python,
            // and this one helper's unsigned form would make the value poison.
            let count_i32 = state
                .builder
                .build_float_to_signed_int(count.payload(), state.i32_type, "seq_repeat_count")
                .map_err(builder_error)?;
            let out = state
                .builder
                .build_call(
                    state.rt.get("pyib_list_repeat"),
                    &[list.payload().into(), count_i32.into()],
                    "list_repeat",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_list_repeat returned void".to_owned())?
                .into_float_value();
            return push_value(state, unit, RuntimeValue::new(out, tag_const(state, TAG_LIST)));
        }
    }

    // `a ** b` is the one operator whose result type is a property of the
    // exponent's *value*, not the operands' tags: `2 ** 3` is an int, `2 ** -1`
    // is a float. So it goes through `pyib_pow_value`, which decides the tag
    // from the exponent at runtime and keeps the 2^53 trap for int ** int. A
    // settled non-number is a TypeError in Python, refused here rather than
    // silently raising the string's id to a power.
    if matches!(symbol, "**" | "**=") {
        for (info, name) in [(lhs, "left"), (rhs, "right")] {
            if let Some(tag) = known_tag_of(info) {
                if !is_numeric_tag(tag) && tag != TAG_BIGINT {
                    return Err(format!(
                        "'**' needs numbers; the {name} operand is a tag-{tag} value"
                    ));
                }
            }
        }
        let tag_slot = entry_alloca(state, state.i32_type, "pow_result_tag")?;
        let out = state
            .builder
            .build_call(
                state.rt.get("pyib_pow_value"),
                &[
                    lhs.runtime.payload().into(),
                    lhs.runtime.tag().into(),
                    rhs.runtime.payload().into(),
                    rhs.runtime.tag().into(),
                    tag_slot.into(),
                ],
                "pow_value",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_pow_value returned void".to_owned())?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, tag_slot, "pow_result_tag_load")
            .map_err(builder_error)?
            .into_int_value();
        return push_value(state, unit, RuntimeValue::new(out, tag));
    }

    let numeric = |info: StackValueInfo<'ctx>| known_tag_of(info).filter(|tag| is_numeric_tag(*tag));
    let both_numbers = numeric(lhs).is_some() && numeric(rhs).is_some();
    if both_numbers {
        if is_magnitude_growing_op(symbol) {
            let out = emit_checked_scalar_arithmetic(state, Some(&mut *unit), lhs.runtime, rhs.runtime, symbol)?;
            return push_value(state, unit, out);
        }
        if matches!(symbol, "^" | "^=" | "|" | "|=" | "&" | "&=" | "<<" | "<<=" | ">>" | ">>=") {
            let out = emit_checked_integer_bitwise(state, unit, instruction, symbol, lhs.runtime, rhs.runtime)?;
            return push_value(state, unit, out);
        }
        let tag = numeric_result_tag(
            symbol,
            numeric(lhs).unwrap_or(TAG_FLOAT),
            numeric(rhs).unwrap_or(TAG_FLOAT),
        );
        let out = match symbol {
            "/" | "/=" => state
                .builder
                .build_float_div(lhs.runtime.payload(), rhs.runtime.payload(), "fdiv")
                .map_err(builder_error)?,
            "//" | "//=" => emit_float_divmod(state, lhs.runtime.payload(), rhs.runtime.payload(), true)?,
            "%" | "%=" => emit_float_divmod(state, lhs.runtime.payload(), rhs.runtime.payload(), false)?,
            // `@` reaches the number path only for an operand that turned out
            // to be neither an array nor an instance answering it.
            "@" | "@=" => emit_matmul_refusal(state, unit, instruction)?,
            _ => return Err(format!("binary operator '{symbol}' is not supported")),
        };
        return push_numeric(state, unit, out, tag);
    }

    if matches!(symbol, "/" | "/=") && known_or_const_tag(lhs, TAG_PATH) {
        let value = emit_path_truediv(state, unit, lhs.runtime, rhs.runtime)?;
        return push_value(state, unit, value);
    }

    // The left tag is not known here, so `/` could be a path join or a numeric
    // division; decide at runtime rather than assuming numbers.
    if matches!(symbol, "/" | "/=") && known_tag_of(lhs).is_none() {
        let value = emit_dynamic_truediv(state, unit, lhs.runtime, rhs.runtime)?;
        return push_value(state, unit, value);
    }

    // A str with something settled as another kind: CPython's TypeError,
    // never a concatenation of the other side's payload as a string id.
    if matches!(symbol, "+" | "+=")
        && (known_or_const_tag(lhs, TAG_STRING) || known_or_const_tag(rhs, TAG_STRING))
        && [lhs, rhs].iter().any(|side| {
            known_tag_of(*side).is_some_and(|tag| {
                matches!(tag, TAG_INT | TAG_FLOAT | TAG_BOOL | TAG_NONE | TAG_NOTIMPLEMENTED | TAG_LIST | TAG_TUPLE
                    | TAG_DICT | TAG_SET | TAG_BYTES | TAG_BYTEARRAY | TAG_RANGE | TAG_ARRAY | TAG_COMPLEX | TAG_BIGINT)
            })
        })
    {
        let value = emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)?;
        return push_value(state, unit, value);
    }
    // A str with something unsettled: the runtime decides.
    if matches!(symbol, "+" | "+=")
        && (known_or_const_tag(lhs, TAG_STRING) || known_or_const_tag(rhs, TAG_STRING))
        && (known_tag_of(lhs).is_none() || known_tag_of(rhs).is_none())
    {
        let value = emit_dynamic_add(state, unit, lhs.runtime, rhs.runtime)?;
        return push_value(state, unit, value);
    }
    if matches!(symbol, "+" | "+=")
        && (known_or_const_tag(lhs, TAG_STRING) || known_or_const_tag(rhs, TAG_STRING))
    {
        // Fold when both operands are compile-time constants *and* the folded
        // result is already interned; otherwise build the concatenation on the
        // heap (see `interned_fold_id`).
        let folded = const_concat_text(state, lhs, rhs)
            .and_then(|combined| interned_fold_id(state, &combined));
        let value = match folded {
            Some(id) => runtime_string_value(state, id)?,
            None => emit_runtime_concat(state, lhs.runtime, rhs.runtime)?,
        };
        return push_value(state, unit, value);
    }

    // Either tag unknown at compile time, so `+` could be numeric addition,
    // string concatenation or sequence concatenation -- decide at runtime.
    // Without this, `a + b` on two function parameters always took the numeric
    // path and silently added string *ids* together; with only the rhs
    // unknown, `smaller + [n]` over a generator's yielded lists `fadd`ed the
    // list ids just as silently.
    if matches!(symbol, "+" | "+=")
        && (known_tag_of(lhs).is_none() || known_tag_of(rhs).is_none())
    {
        let value = emit_dynamic_add(state, unit, lhs.runtime, rhs.runtime)?;
        return push_value(state, unit, value);
    }

    // Sequence concatenation: `xs + ys` on two settled lists (or two settled
    // tuples) is a fresh sequence with both runs of members -- which used to
    // fall through to the numeric path below and silently `fadd` the two ids,
    // a wrong answer no test caught because nothing concatenated lists.
    // Mixed list-with-tuple is CPython's `TypeError`, refused here rather
    // than guessed at.
    if matches!(symbol, "+" | "+=")
        && matches!(
            (known_tag_of(lhs), known_tag_of(rhs)),
            (Some(TAG_LIST), Some(TAG_LIST))
                | (Some(TAG_TUPLE), Some(TAG_TUPLE))
        )
    {
        let result_tag = match known_tag_of(lhs) {
            Some(TAG_TUPLE) => tag_const(state, TAG_TUPLE),
            _ => tag_const(state, TAG_LIST),
        };
        let out = state
            .builder
            .build_call(
                state.rt.get("pyib_list_concat"),
                &[lhs.runtime.payload().into(), rhs.runtime.payload().into()],
                "seq_concat",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_list_concat returned void".to_owned())?
            .into_float_value();
        return push_value(state, unit, RuntimeValue::new(out, result_tag));
    }
    // String repetition: `s * n` or `n * s`. The string side is the subject,
    // the integer side is the count.
    if matches!(symbol, "*" | "*=") {
        if known_or_const_tag(lhs, TAG_STRING) {
            emit_refuse_bigint_operands(state, lhs.runtime, rhs.runtime, "repetition")?;
            let value = emit_runtime_repeat(state, lhs.runtime, rhs.runtime.payload())?;
            return push_value(state, unit, value);
        }
        if known_or_const_tag(rhs, TAG_STRING) {
            emit_refuse_bigint_operands(state, lhs.runtime, rhs.runtime, "repetition")?;
            let value = emit_runtime_repeat(state, rhs.runtime, lhs.runtime.payload())?;
            return push_value(state, unit, value);
        }
    }

    // When `*` reaches here, at least one operand's tag was not known at
    // compile time. A *list* on either side is repetition, decided at runtime:
    // whichever side carries `TAG_LIST` is the sequence and the other is the
    // count. Tuples use their own checked repetition arm; strings use string repetition.
    //
    // *One* unsettled side is enough, and requiring both was a wrong answer:
    // `s * 2` where `s` is an instance attribute has a perfectly settled
    // right-hand side, so the guard declined and `fmul` multiplied the
    // string's row id by two. It printed `6.0` for `'ab' * 2`. Every arm the
    // dispatch below tests is on a tag, so a side whose tag *is* constant
    // folds its comparisons away and costs nothing; the sequence cases that
    // could be decided here have already returned above.
    if matches!(symbol, "*" | "*=") && (known_tag_of(lhs).is_none() || known_tag_of(rhs).is_none())
    {
        let list_tag = tag_const(state, TAG_LIST);
        let tuple_tag = tag_const(state, TAG_TUPLE);
        let string_tag = tag_const(state, TAG_STRING);
        let function = state
            .builder
            .get_insert_block()
            .and_then(|block| block.get_parent())
            .ok_or_else(|| "missing function in mul guard".to_owned())?;
        let str_bb = state.context.append_basic_block(function, "mul_str");
        let numeric_bb = state.context.append_basic_block(function, "mul_numeric");
        let after_bb = state.context.append_basic_block(function, "mul_after");
        let tuple_repeat_bb = state.context.append_basic_block(function, "mul_tuple_repeat");
        let repeat_bb = state.context.append_basic_block(function, "mul_list_repeat");
        let result_ptr = entry_alloca(state, state.f64_type, "mul_result")?;
        let result_tag_ptr = entry_alloca(state, state.i32_type, "mul_result_tag")?;

        // Check if either operand is a list (repeat), a tuple (repeat), or a
        // string (repeat); otherwise it is the numeric path.
        let lhs_is_list = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                lhs.runtime.tag(),
                list_tag,
                "mul_lhs_list",
            )
            .map_err(builder_error)?;
        let rhs_is_list = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                rhs.runtime.tag(),
                list_tag,
                "mul_rhs_list",
            )
            .map_err(builder_error)?;
        let lhs_is_tuple = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                lhs.runtime.tag(),
                tuple_tag,
                "mul_lhs_tuple",
            )
            .map_err(builder_error)?;
        let rhs_is_tuple = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                rhs.runtime.tag(),
                tuple_tag,
                "mul_rhs_tuple",
            )
            .map_err(builder_error)?;
        let either_tuple = state
            .builder
            .build_or(lhs_is_tuple, rhs_is_tuple, "mul_either_tuple")
            .map_err(builder_error)?;
        let either_list = state
            .builder
            .build_or(lhs_is_list, rhs_is_list, "mul_either_list")
            .map_err(builder_error)?;

        // Check if either operand is a string.
        let lhs_is_str = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                lhs.runtime.tag(),
                string_tag,
                "mul_lhs_str",
            )
            .map_err(builder_error)?;
        let rhs_is_str = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                rhs.runtime.tag(),
                string_tag,
                "mul_rhs_str",
            )
            .map_err(builder_error)?;
        let either_str = state
            .builder
            .build_or(lhs_is_str, rhs_is_str, "mul_either_str")
            .map_err(builder_error)?;

        // First tuple (repeat), then list (repeat), then string, then numeric.
        let list_check_bb = state.context.append_basic_block(function, "mul_list_check");
        state
            .builder
            .build_conditional_branch(either_tuple, tuple_repeat_bb, list_check_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(list_check_bb);
        state.builder.build_conditional_branch(either_list, repeat_bb, numeric_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(tuple_repeat_bb);
        let tuple = state.builder.build_select(lhs_is_tuple, lhs.runtime.payload(), rhs.runtime.payload(), "mul_tuple_subject")
            .map_err(builder_error)?.into_float_value();
        let count = state.builder.build_select(lhs_is_tuple, rhs.runtime.payload(), lhs.runtime.payload(), "mul_tuple_count")
            .map_err(builder_error)?.into_float_value();
        let count_tag = state.builder.build_select(lhs_is_tuple, rhs.runtime.tag(), lhs.runtime.tag(), "mul_tuple_count_tag")
            .map_err(builder_error)?.into_int_value();
        let value = emit_tuple_repeat(state, unit, instruction,
            RuntimeValue::new(tuple, tuple_tag), RuntimeValue::new(count, count_tag))?;
        state.builder.build_store(result_ptr, value.payload()).map_err(builder_error)?;
        state.builder.build_store(result_tag_ptr, value.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

        state.builder.position_at_end(repeat_bb);
        emit_refuse_bigint_operands(state, lhs.runtime, rhs.runtime, "repetition")?;
        // Whichever side carries TAG_LIST is the sequence; the other is the
        // count.
        let repeated_list_payload = state
            .builder
            .build_select(
                lhs_is_list,
                lhs.runtime.payload(),
                rhs.runtime.payload(),
                "mul_repeat_subject",
            )
            .map_err(builder_error)?
            .into_float_value();
        let repeat_count = state
            .builder
            .build_select(
                lhs_is_list,
                rhs.runtime.payload(),
                lhs.runtime.payload(),
                "mul_repeat_count",
            )
            .map_err(builder_error)?
            .into_float_value();
        // Signed: the count may be negative at runtime, which means empty.
        let count_i32 = state
            .builder
            .build_float_to_signed_int(repeat_count, state.i32_type, "mul_repeat_count_i32")
            .map_err(builder_error)?;
        let repeated_list = state
            .builder
            .build_call(
                state.rt.get("pyib_list_repeat"),
                &[repeated_list_payload.into(), count_i32.into()],
                "mul_list_repeat_call",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_list_repeat returned void".to_owned())?
            .into_float_value();
        state
            .builder
            .build_store(result_ptr, repeated_list)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, list_tag)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;

        let numeric_calc_bb = state.context.append_basic_block(function, "mul_numeric_calc");
        state.builder.position_at_end(numeric_bb);
        state
            .builder
            .build_conditional_branch(either_str, str_bb, numeric_calc_bb)
            .map_err(builder_error)?;

        // The arm that actually multiplies. It has to store into the same two
        // slots the string arm does, and it has to exist at all: branching
        // straight to `after_bb` left both slots holding whatever the alloca
        // was born with, and the load below then produced a value with a
        // garbage tag. A tag that happened to be 4 made the payload a string
        // id, which is how `x * x` in a comprehension came back `['.', '.']`
        // and how a float benchmark exited with "string id 977010726 is out of
        // range". The numeric path below this block is unreachable from here --
        // the block returns -- so it cannot be left to fall through to it.
        state.builder.position_at_end(numeric_calc_bb);
        let product = emit_checked_scalar_arithmetic(state, Some(&mut *unit), lhs.runtime, rhs.runtime, symbol)?;
        state
            .builder
            .build_store(result_ptr, product.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, product.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(str_bb);
        emit_refuse_bigint_operands(state, lhs.runtime, rhs.runtime, "repetition")?;
        // Determine which side is the string and which is the count.
        let subject = state
            .builder
            .build_select(lhs_is_str, lhs.runtime.payload(), rhs.runtime.payload(), "mul_subject")
            .map_err(builder_error)?
            .into_float_value();
        let count = state
            .builder
            .build_select(lhs_is_str, rhs.runtime.payload(), lhs.runtime.payload(), "mul_count")
            .map_err(builder_error)?
            .into_float_value();
        let repeated = emit_runtime_repeat(state, RuntimeValue::new(subject, string_tag), count)?;
        state
            .builder
            .build_store(result_ptr, repeated.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_tag_ptr, repeated.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(after_bb);
        let result = state
            .builder
            .build_load(state.f64_type, result_ptr, "mul_result")
            .map_err(builder_error)?
            .into_float_value();
        let result_tag = state
            .builder
            .build_load(state.i32_type, result_tag_ptr, "mul_result_tag")
            .map_err(builder_error)?
            .into_int_value();
        return push_value(state, unit, RuntimeValue::new(result, result_tag));
    }

    if is_magnitude_growing_op(symbol) {
        let out = emit_checked_scalar_arithmetic(state, Some(&mut *unit), lhs.runtime, rhs.runtime, symbol)?;
        return push_value(state, unit, out);
    }
    let numbers = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        if matches!(symbol, "/" | "/=") {
            return emit_numeric_truediv(state, unit, lhs.runtime, rhs.runtime);
        }
        if matches!(symbol, "^" | "^=" | "|" | "|=" | "&" | "&=" | "<<" | "<<=" | ">>" | ">>=") {
            return emit_checked_integer_bitwise(state, unit, instruction, symbol, lhs.runtime, rhs.runtime);
        }
        let out = match symbol {
            "//" | "//=" => emit_float_divmod(state, lhs.runtime.payload(), rhs.runtime.payload(), true)?,
            "%" | "%=" => emit_float_divmod(state, lhs.runtime.payload(), rhs.runtime.payload(), false)?,
            // `@` reaches the number path only for an operand that turned out
            // to be neither an array nor an instance answering it.
            "@" | "@=" => emit_matmul_refusal(state, unit, instruction)?,
            _ => return Err(format!("binary operator '{symbol}' is not supported")),
        };
        let tag = emit_numeric_result_tag(state, symbol, lhs.runtime, rhs.runtime)?;
        Ok(RuntimeValue::new(out, tag))
    };
    // The arms above take numbers only. A settled operand of another kind --
    // `[1] / 2`, `None % 3` -- is CPython's TypeError from the protocol, and
    // an unsettled one is checked at run time. These arms used to divide or
    // mask any two payloads.
    const NUMBERS: [u64; 4] = [TAG_INT, TAG_FLOAT, TAG_BOOL, TAG_BIGINT];
    let settled = |info: StackValueInfo<'ctx>| info.known_tag.or_else(|| info.runtime.tag().get_zero_extended_constant());
    let (lhs_tag, rhs_tag) = (settled(lhs), settled(rhs));
    let out = if lhs_tag.is_some_and(|tag| NUMBERS.contains(&tag)) && rhs_tag.is_some_and(|tag| NUMBERS.contains(&tag)) {
        numbers(state, unit)?
    } else if [lhs_tag, rhs_tag].iter().any(|tag| tag.is_some_and(|tag| !NUMBERS.contains(&tag))) {
        emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)?
    } else {
        let lhs_number = emit_tag_in(state, lhs.runtime.tag(), &NUMBERS)?;
        let rhs_number = emit_tag_in(state, rhs.runtime.tag(), &NUMBERS)?;
        let both = state.builder.build_and(lhs_number, rhs_number, "binary_numbers").map_err(builder_error)?;
        emit_branch_value(state, unit, both, numbers, |state, unit| {
            emit_protocol_binary_fallback(state, unit, lhs.runtime, rhs.runtime, symbol)
        })?
    };
    push_value(state, unit, out)
}

/// Compare operands with the numeric fact supplied by the caller.
///
/// The stack this pops from goes through *memory* -- `push_value` stores the
/// payload and the tag into a slot and `pop_value_info` loads them back -- so a
/// tag that was a compile-time constant when it was pushed is a `load` by the
/// time the gate below reads it. LLVM forwards the store and folds it, but that
/// happens long after the emitter has already decided, and the decision is a
/// runtime call that no later pass will remove.
///
/// The *lattice* tag does survive the round trip, and the `Cmp` arm in
/// `ir_codegen` is holding it. `numeric` is that fact carried in: it says the
/// payloads are numbers, which is all `fcmp` needs. `Tag::Number` is the case
/// that motivated it -- `abs()` returns Int-or-Float, which names no single
/// runtime tag and is still perfectly comparable.
pub(crate) fn emit_compare_op_with<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
    numeric_operands: bool,
) -> Result<(), String> {
    let rhs_info = pop_value_info(state, unit)?;
    let lhs_info = pop_value_info(state, unit)?;
    let lhs_info = emit_capi_scalar_operand(state, lhs_info)?;
    let rhs_info = emit_capi_scalar_operand(state, rhs_info)?;
    let rhs = rhs_info.runtime;
    let lhs = lhs_info.runtime;

    // `==`/`!=` go through the shared tag-aware path so strings compare by
    // content and mismatched tags (`None == 0`) are unequal.
    if matches!(symbol, "==" | "!=") {
        let equal = emit_runtime_equal(state, lhs, rhs)?;
        let bit = if symbol == "!=" {
            state
                .builder
                .build_not(equal, "cmp_ne")
                .map_err(builder_error)?
        } else {
            equal
        };
        let out = state
            .builder
            .build_unsigned_int_to_float(bit, state.f64_type, "cmp_f64")
            .map_err(builder_error)?;
        return push_bool(state, unit, out);
    }

    let pred = match symbol {
        "<" => FloatPredicate::OLT,
        "<=" => FloatPredicate::OLE,
        ">" => FloatPredicate::OGT,
        ">=" => FloatPredicate::OGE,
        _ => return Err(format!("compare operator '{symbol}' is not supported")),
    };

    // Ordering goes through `pyib_value_cmp` unless both tags are known and
    // numeric: strings order by text (ids follow interning order, which has
    // nothing to do with sort order), lists and tuples lexicographically
    // (`[1, 2] < [1, 3]` was a payload compare of table ids before, silently
    // wrong), and only two numbers can stay inlined -- the payload compare a
    // hot loop deserves.
    let known = |info: StackValueInfo<'ctx>| {
        info.known_tag
            .or_else(|| info.runtime.tag().get_zero_extended_constant())
    };
    let numeric =
        |tag: u64| matches!(tag, TAG_FLOAT | TAG_INT | TAG_BOOL);
    let both_numeric = numeric_operands
        || matches!(
            (known(lhs_info), known(rhs_info)),
            (Some(left), Some(right)) if numeric(left) && numeric(right)
        );
    let cmp = match both_numeric {
        true => state
            .builder
            .build_float_compare(pred, lhs.payload(), rhs.payload(), "cmp")
            .map_err(builder_error)?,
        _ => {
            let order = state
                .builder
                .build_call(
                    state.rt.get("pyib_value_cmp"),
                    &[
                        lhs.payload().into(),
                        lhs.tag().into(),
                        rhs.payload().into(),
                        rhs.tag().into(),
                    ],
                    "value_cmp",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_value_cmp returned void".to_owned())?
                .into_int_value();
            let ordered = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::NE,
                    order,
                    state.i32_type.const_int(2, false),
                    "order_not_nan",
                )
                .map_err(builder_error)?;
            let cmp_bit = state
                .builder
                .build_int_compare(
                    string_order_predicate(symbol),
                    order,
                    state.i32_type.const_zero(),
                    "order_bit",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_and(ordered, cmp_bit, "order_ok")
                .map_err(builder_error)?
        }
    };
    let out = state
        .builder
        .build_unsigned_int_to_float(cmp, state.f64_type, "cmp_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, out)
}

/// Whether a lattice tag says the value's payload is a number.
///
/// `Number` is in deliberately: it is the join of `Int` and `Float`, so it says
/// exactly "a number, not known which" -- and which one it is never mattered to
/// a payload compare. `Bool` is a 0/1 payload and orders the same way.
pub(crate) fn lattice_is_numeric(tag: crate::ir::tags::Tag) -> bool {
    use crate::ir::tags::Tag;
    matches!(tag, Tag::Int | Tag::Float | Tag::Number | Tag::Bool)
}

/// `is` / `is not`. Identity here is "same tag and same payload", which is not
/// the same test as `==`: strings compare by *id* rather than content, so a
/// runtime-built `"ab" + "c"` is not `"abc"` -- matching CPython, which only
/// interns literals. `None is None`, `True is True`, and container identity all
/// come out right. It diverges from CPython for `1 is 1.0` (CPython: false,
/// distinct objects; here: true, since both are TAG_FLOAT 1.0), which only
/// affects programs using `is` on numbers -- something CPython itself warns
/// about.
pub(crate) fn emit_is_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    // IS_OP arg is 0 for `is` and 1 for `is not`.
    let negate = instruction.arg == Some(1);
    let rhs = pop_value(state, unit)?;
    let lhs = pop_value(state, unit)?;
    let tag_eq = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, lhs.tag(), rhs.tag(), "is_tag_eq")
        .map_err(builder_error)?;
    let value_eq = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, lhs.payload(), rhs.payload(), "is_value_eq")
        .map_err(builder_error)?;
    let identical = state
        .builder
        .build_and(tag_eq, value_eq, "is_identical")
        .map_err(builder_error)?;
    let bit = if negate {
        state
            .builder
            .build_not(identical, "is_not")
            .map_err(builder_error)?
    } else {
        identical
    };
    let out = state
        .builder
        .build_unsigned_int_to_float(bit, state.f64_type, "is_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, out)
}


/// The integer predicate a symbol maps to when the comparison is over an
/// ordering (`pyib_value_cmp`'s result) rather than over payloads directly.
pub(crate) fn string_order_predicate(symbol: &str) -> inkwell::IntPredicate {
    match symbol {
        "<" => inkwell::IntPredicate::SLT,
        "<=" => inkwell::IntPredicate::SLE,
        ">" => inkwell::IntPredicate::SGT,
        _ => inkwell::IntPredicate::SGE,
    }
}

pub(crate) fn emit_contains_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    // CONTAINS_OP arg is 0 for `in` and 1 for `not in`.
    let negate = instruction.arg == Some(1);
    // Stack layout is [needle, container] with the container on top.
    let container = pop_value_info(state, unit)?;
    let needle = pop_value(state, unit)?;

    // A class here defines `__contains__`: an instance asks it (a class that
    // does not falls to the protocol in the dispatch's miss arm).
    let known = container.known_tag.or_else(|| container.runtime.tag().get_zero_extended_constant());
    let membership = if !state.member_implementations("__contains__", false).is_empty()
        && known.is_none_or(|tag| tag == TAG_OBJECT)
    {
        let ask = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
            push_value(state, unit, container.runtime)?;
            let argument = StackValueInfo {
                runtime: needle, known_tag: needle.tag().get_zero_extended_constant(), known_string_id: None,
                known_argparser_id: None, known_global_name: None,
            };
            emit_method_call(state, unit, instruction, "__contains__", &[argument], None, None)?;
            let answer = pop_value_info(state, unit)?;
            emit_propagation_check(state, unit, instruction)?;
            let bit = emit_truthy(state, unit, answer)?;
            let value = state.builder.build_unsigned_int_to_float(bit, state.f64_type, "contains_dunder_bit")
                .map_err(builder_error)?;
            Ok(RuntimeValue::new(value, tag_const(state, TAG_BOOL)))
        };
        let answer = if known == Some(TAG_OBJECT) {
            ask(state, unit)?
        } else {
            let is_object = emit_tag_in(state, container.runtime.tag(), &[TAG_OBJECT])?;
            emit_branch_value(state, unit, is_object, ask, |state, unit| {
                let bit = emit_contains_membership(state, unit, instruction, container, needle)?;
                let value = state.builder.build_unsigned_int_to_float(bit, state.f64_type, "contains_bit")
                    .map_err(builder_error)?;
                Ok(RuntimeValue::new(value, tag_const(state, TAG_BOOL)))
            })?
        };
        state.builder.build_float_compare(FloatPredicate::ONE, answer.payload(), state.f64_type.const_zero(), "contains_answer")
            .map_err(builder_error)?
    } else {
        emit_contains_membership(state, unit, instruction, container, needle)?
    };
    let result_bit = if negate {
        state
            .builder
            .build_not(membership, "not_in")
            .map_err(builder_error)?
    } else {
        membership
    };
    emit_contains_result(state, unit, result_bit)
}

/// `needle in container` without a class's `__contains__`, as an `i1`.
fn emit_contains_membership<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    container: StackValueInfo<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let membership = match container
        .known_tag
        .or_else(|| container.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err(error_at(instruction, "'in' on non-dict value"));
            }
            emit_dict_contains(state, unit, container.runtime, needle)?
        }
        Some(TAG_LIST) | Some(TAG_TUPLE) | Some(TAG_BYTES) | Some(TAG_BYTEARRAY) => {
            if matches!(container.known_tag, Some(TAG_BYTES | TAG_BYTEARRAY))
                || matches!(
                    container.runtime.tag().get_zero_extended_constant(),
                    Some(TAG_BYTES | TAG_BYTEARRAY)
                )
            {
                emit_protocol_contains_check(state, unit, container.runtime, needle)?;
            }
            if !state.uses_list {
                return Err(error_at(instruction, "'in' on non-sequence value"));
            }
            emit_sequence_contains(state, unit, container.runtime, needle)?
        }
        // The one membership test that is a probe rather than a scan, which is
        // the reason to reach for a set in the first place.
        Some(TAG_SET) => emit_set_contains(state, container.runtime, needle)?,
        // `sub in s` is a substring test, not an element test -- the one case
        // where `in` does not mean "is one of the items".
        Some(TAG_STRING) => {
            if needle.tag().get_zero_extended_constant() != Some(TAG_STRING) {
                emit_protocol_contains_check(state, unit, container.runtime, needle)?;
            }
            emit_string_contains(state, container.runtime, needle)?
        }
        Some(TAG_RANGE) | Some(TAG_ARRAY) | Some(TAG_MEMORYVIEW) => {
            emit_protocol_contains(state, unit, container.runtime, needle)?
        }
        // Not a container at all: the protocol raises CPython's TypeError.
        // An instance: a dict subclass answers from its base dict; any other
        // instance is the check's TypeError.
        Some(TAG_OBJECT) => {
            emit_protocol_contains_check(state, unit, container.runtime, needle)?;
            emit_protocol_contains(state, unit, container.runtime, needle)?
        }
        Some(TAG_NONE | TAG_INT | TAG_FLOAT | TAG_BOOL | TAG_BIGINT | TAG_COMPLEX) => {
            emit_protocol_contains_check(state, unit, container.runtime, needle)?;
            state.context.bool_type().const_zero()
        }
        Some(other) => {
            return Err(error_at(
                instruction,
                format!(
                    "'in' is only supported for strings, lists, tuples, dicts, and sets (tag {other})"
                ),
            ));
        }
        None => {
            emit_protocol_contains_check(state, unit, container.runtime, needle)?;
            emit_contains_dynamic(state, unit, instruction, container.runtime, needle)?
        }
    };
    Ok(membership)
}

/// Push the answer of a membership test.
fn emit_contains_result<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    result_bit: IntValue<'ctx>,
) -> Result<(), String> {
    let result = state
        .builder
        .build_unsigned_int_to_float(result_bit, state.f64_type, "contains_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, result)
}

/// Membership test for lists and tuples. Returns an `i1` that is set when the
/// needle equals at least one element of the sequence.
pub(crate) fn emit_sequence_contains<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    sequence: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let count = emit_list_count_value(state, unit, sequence, needle)?;
    state
        .builder
        .build_float_compare(
            FloatPredicate::ONE,
            count,
            state.f64_type.const_float(0.0),
            "seq_contains",
        )
        .map_err(builder_error)
}

/// Membership test for dicts (key lookup). Returns an `i1` that is set when the
/// needle matches a key in the dict.
pub(crate) fn emit_dict_contains<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    dict: RuntimeValue<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let found = emit_dict_find_index(state, unit, dict.payload(), key)?;
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            found,
            state.i32_type.const_int(u32::MAX as u64, false),
            "dict_contains_found",
        )
        .map_err(builder_error)
}

/// Membership test when the container tag is not known at compile time. Emits a
/// runtime dispatch on the tag, mirroring the fallback in `emit_binary_subscr`.
pub(crate) fn emit_contains_dynamic<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    container: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let result_ptr = entry_alloca(state, state.i32_type, "contains_result")?;

    let store_bit = |state: &CompilerState<'ctx>, bit: IntValue<'ctx>| -> Result<(), String> {
        let widened = state
            .builder
            .build_int_z_extend(bit, state.i32_type, "contains_bit")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(result_ptr, widened)
            .map_err(builder_error)?;
        Ok(())
    };

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "missing current block for CONTAINS_OP"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| error_at(instruction, "missing current function for CONTAINS_OP"))?;

    // A string container means a substring test, and here its tag is only known
    // at runtime. Split it off first so the list/dict logic below is unchanged.
    let str_bb = state.context.append_basic_block(function, "contains_str");
    let rest_bb = state.context.append_basic_block(function, "contains_rest");
    let joined_bb = state.context.append_basic_block(function, "contains_joined");
    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            container.tag(),
            tag_const(state, TAG_STRING),
            "contains_is_string",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, str_bb, rest_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(str_bb);
    let str_bit = emit_string_contains(state, container, needle)?;
    store_bit(state, str_bit)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(rest_bb);

    // A set, before the dict/sequence tail below reads its row id out of the
    // list table -- the same hole `emit_len_value`'s dynamic chain had, and the
    // same shape of wrong answer: `x in s` on a set the lattice could not
    // settle scanned a *list* at that id, which trapped in the program that
    // found it (`tests/cases/set_in_attribute.py`, `1 in b.show()`).
    let set_bb = state.context.append_basic_block(function, "contains_set");
    let non_set_bb = state.context.append_basic_block(function, "contains_not_set");
    let is_set = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            container.tag(),
            tag_const(state, TAG_SET),
            "contains_is_set",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_set, set_bb, non_set_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(set_bb);
    let set_bit = emit_set_contains(state, container, needle)?;
    store_bit(state, set_bit)?;
    state
        .builder
        .build_unconditional_branch(joined_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(non_set_bb);

    // A dict probes its keys, a list, tuple or bytes scans its row, and every
    // other kind is the protocol's: each table is read only on its own tag.
    let rest = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let bit = if state.uses_list {
            emit_sequence_or_protocol_contains(state, unit, container, needle)?
        } else {
            emit_protocol_contains(state, unit, container, needle)?
        };
        let payload = state.builder.build_unsigned_int_to_float(bit, state.f64_type, "contains_rest_bit")
            .map_err(builder_error)?;
        Ok(RuntimeValue::new(payload, tag_const(state, TAG_BOOL)))
    };
    let found = if state.uses_dict {
        let is_dict = emit_tag_in(state, container.tag(), &[TAG_DICT])?;
        emit_branch_value(state, unit, is_dict,
            |state, unit| {
                let bit = emit_dict_contains(state, unit, container, needle)?;
                let payload = state.builder.build_unsigned_int_to_float(bit, state.f64_type, "contains_dict_bit")
                    .map_err(builder_error)?;
                Ok(RuntimeValue::new(payload, tag_const(state, TAG_BOOL)))
            },
            rest)?
    } else {
        rest(state, unit)?
    };
    let found_bit = state.builder
        .build_float_compare(FloatPredicate::ONE, found.payload(), state.f64_type.const_zero(), "contains_found")
        .map_err(builder_error)?;
    store_bit(state, found_bit)?;

    if !block_has_terminator(state) {
        state
            .builder
            .build_unconditional_branch(joined_bb)
            .map_err(builder_error)?;
    }
    state.builder.position_at_end(joined_bb);

    let flag = state
        .builder
        .build_load(state.i32_type, result_ptr, "contains_flag")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            flag,
            state.i32_type.const_zero(),
            "contains_bit_set",
        )
        .map_err(builder_error)
}

// `emit_is_numeric_tag` lived here: numbers and bools compare across tags
// (`True == 1` in Python), so they were folded into one class before tags were
// compared. Its only caller was the emitted `pyib_deep_equal`; the rule is now
// `is_numeric_tag` in runtime/equal.c.

/// Value equality with Python's tag rules. Shared by `==`/`!=`, `in`,
/// `.count()`, `.index()`, and dict key lookup so they all agree.
///
/// * numbers and bools compare by value, across tags
/// * strings compare by *content* (ids are not canonical -- see `pyib_string_eq`)
/// * lists, tuples and dicts compare *structurally*, element by element
/// * everything else requires matching tags, then compares the payload, which
///   is identity -- Python's default `__eq__`
/// * mismatched tags are unequal, so `None == 0` is false even though `None`
///   carries a payload of 0.0
///
/// The cases settled at compile time are emitted inline; a container, or a tag
/// only known at runtime, becomes a call to `pyib_deep_equal`, which applies the
/// same rules and recurses into elements (see `emit_deep_equal_function`).
/// Guarding that call with an inline number-vs-number test -- the case the
/// scans in `in`/`.index()`/dict probes actually hit -- measured no faster than
/// the plain call, so the unknown-tag case is left as the single call.
pub(crate) fn emit_runtime_equal<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let lhs_tag = lhs.tag().get_zero_extended_constant();
    let rhs_tag = rhs.tag().get_zero_extended_constant();
    let value_eq = || {
        state
            .builder
            .build_float_compare(FloatPredicate::OEQ, lhs.payload(), rhs.payload(), "value_eq")
            .map_err(builder_error)
    };

    // Both tags known at compile time: pick the one rule that applies.
    if let (Some(left), Some(right)) = (lhs_tag, rhs_tag) {
        // All three numeric tags compare as one class -- `1 == 1.0` and
        // `1 == True` -- and the payload is the number for each, so one float
        // compare settles it.
        // BigInt payloads are handles, including when both tags match. Let
        // exact numeric equality handle BigInt/float before tag mismatch.
        if left == TAG_BIGINT || right == TAG_BIGINT
            || left == TAG_NUMPY_DTYPE || right == TAG_NUMPY_DTYPE {
            return emit_deep_equal_call(state, lhs, rhs);
        }
        let numeric = is_numeric_tag;
        if numeric(left) && numeric(right) {
            return value_eq();
        }
        if left != right {
            return Ok(state.context.bool_type().const_zero());
        }
        if left == TAG_STRING || left == TAG_PATH {
            return emit_string_eq_call(state, lhs.payload(), rhs.payload());
        }
        if !is_container_tag(left) {
            return value_eq();
        }
        // A container, with both tags matching: the helper walks it.
        return emit_deep_equal_call(state, lhs, rhs);
    }

    // A tag only known at runtime: the helper applies the same rules, and is
    // the only thing that can walk elements whose own tags are runtime values.
    emit_deep_equal_call(state, lhs, rhs)
}

pub(crate) fn emit_string_eq_call<'ctx>(
    state: &CompilerState<'ctx>,
    lhs: FloatValue<'ctx>,
    rhs: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.string_eq_fn, &[lhs.into(), rhs.into()], "string_eq")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_string_eq returned void".to_owned())?
        .into_int_value())
}

pub(crate) fn emit_counted_loop<'ctx, F>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    index_ptr: PointerValue<'ctx>,
    end: IntValue<'ctx>,
    mut body: F,
) -> Result<(), String>
where
    F: FnMut(&mut CompilerState<'ctx>) -> Result<(), String>,
{
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| format!("missing current block before {name} loop"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| format!("missing current function before {name} loop"))?;
    let cond_bb = state.context.append_basic_block(function, &format!("{name}_cond"));
    let body_bb = state.context.append_basic_block(function, &format!("{name}_body"));
    let after_bb = state.context.append_basic_block(function, &format!("{name}_after"));
    state
        .builder
        .build_unconditional_branch(cond_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(cond_bb);
    let index = state
        .builder
        .build_load(state.i32_type, index_ptr, &format!("{name}_index"))
        .map_err(builder_error)?
        .into_int_value();
    let keep_going = state
        .builder
        .build_int_compare(inkwell::IntPredicate::ULT, index, end, &format!("{name}_keep_going"))
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(keep_going, body_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(body_bb);
    body(state)?;
    if !block_has_terminator(state) {
        let current = state
            .builder
            .build_load(state.i32_type, index_ptr, &format!("{name}_current"))
            .map_err(builder_error)?
            .into_int_value();
        let next = state
            .builder
            .build_int_add(current, state.i32_type.const_int(1, false), &format!("{name}_next"))
            .map_err(builder_error)?;
        state
            .builder
            .build_store(index_ptr, next)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(cond_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(after_bb);
    Ok(())
}


/// A *number* payload as an `i32`: a subscript, a length, a character offset.
///
/// Only numbers go through this. An id payload must use `emit_id_index`, which
/// masks the generation off; the two are not interchangeable, because an
/// `fptoui` straight to `i32` is poison on a 53-bit id.
pub(crate) fn float_to_i32<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_float_to_unsigned_int(value, state.i32_type, name)
        .map_err(builder_error)
}

/// The bits of an id that name its table *row*, with the generation dropped.
///
/// An id payload is a double holding a 32-bit index under 21 bits of generation
/// (the layout is in `runtime/pyib_id.h`), so the id a value carries is not an
/// index and using it as one reads far off the end of the table. Converting via
/// `i64` first and masking to 32 bits is what makes the extraction safe for a
/// 53-bit id: an `fptoui` straight to `i32` is poison once the generation bits
/// are set, which is exactly the mistake this exists to avoid.
///
/// Only id payloads go through this. A *number* -- a subscript, a length, a
/// character offset -- has no generation to drop and keeps using
/// `float_to_i32`; the two are not interchangeable.
pub(crate) fn emit_id_index<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let wide = state
        .builder
        .build_float_to_unsigned_int(id, state.context.i64_type(), &format!("{name}_i64"))
        .map_err(builder_error)?;
    let masked = state
        .builder
        .build_and(
            wide,
            state.context.i64_type().const_int(ID_INDEX_MASK, false),
            &format!("{name}_index"),
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_int_truncate(masked, state.i32_type, name)
        .map_err(builder_error)
}

/// The generation an id was issued against -- the bits above the index, which
/// `emit_id_index` masks off. The other half of `emit_pack_id`.
///
/// A table that reuses rows compares this against the row's own generation: a
/// stale id keeps its index but not its generation, so the mismatch is what
/// tells a reused row from the one the id was made for.
pub(crate) fn emit_id_generation<'ctx>(
    state: &CompilerState<'ctx>,
    id: FloatValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let i64_type = state.context.i64_type();
    let wide = state
        .builder
        .build_float_to_unsigned_int(id, i64_type, &format!("{name}_i64"))
        .map_err(builder_error)?;
    let shifted = state
        .builder
        .build_right_shift(wide, i64_type.const_int(32, false), false, &format!("{name}_shifted"))
        .map_err(builder_error)?;
    let masked = state
        .builder
        .build_and(shifted, i64_type.const_int(ID_GEN_MASK, false), &format!("{name}_masked"))
        .map_err(builder_error)?;
    state
        .builder
        .build_int_truncate(masked, state.i32_type, name)
        .map_err(builder_error)
}

/// An id payload built from an index and a generation: the generation above bit
/// 32, the index below it, as one exact double. The mirror of `emit_id_index`.
///
/// The generation arrives already within `PYIB_ID_GEN_BITS`; the runtime's
/// `pyib_id_pack` masks it again. The generator table is the one emitted table
/// that mints a nonzero generation, because it is the one the emitter reuses
/// rows in; everything else the emitter hands out is generation 0.
pub(crate) fn emit_pack_id<'ctx>(
    state: &CompilerState<'ctx>,
    index: IntValue<'ctx>,
    generation: IntValue<'ctx>,
    name: &str,
) -> Result<FloatValue<'ctx>, String> {
    let i64_type = state.context.i64_type();
    let wide_index = state
        .builder
        .build_int_z_extend(index, i64_type, &format!("{name}_index"))
        .map_err(builder_error)?;
    let wide_gen = state
        .builder
        .build_int_z_extend(generation, i64_type, &format!("{name}_gen"))
        .map_err(builder_error)?;
    let shifted = state
        .builder
        .build_left_shift(wide_gen, i64_type.const_int(32, false), &format!("{name}_gen_shifted"))
        .map_err(builder_error)?;
    let bits = state
        .builder
        .build_or(wide_index, shifted, &format!("{name}_bits"))
        .map_err(builder_error)?;
    state
        .builder
        .build_unsigned_int_to_float(bits, state.f64_type, name)
        .map_err(builder_error)
}

pub(crate) fn known_or_const_tag(value: StackValueInfo<'_>, expected: u64) -> bool {
    value
        .known_tag
        .or_else(|| value.runtime.tag().get_zero_extended_constant())
        == Some(expected)
}

/// `i1` for the payload being a nonzero number -- truthiness for TAG_FLOAT and
/// TAG_BOOL, and the test every type used to get.
fn emit_payload_nonzero<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_float_compare(
            FloatPredicate::ONE,
            value,
            state.f64_type.const_float(0.0),
            "truthy_payload",
        )
        .map_err(builder_error)
}

/// `len(r)` of a range: how many numbers its row's bounds yield. The payload
/// is a `double` here and an `i32` out, which is what both truthiness arms
/// and nothing else needs -- `emit_len_value` has its own copy that keeps the
/// length a float.
fn emit_range_length<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let len = state
        .builder
        .build_call(
            state.rt.get("pyib_range_length"),
            &[value.payload().into()],
            "range_length",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_range_length returned void".to_owned())?
        .into_float_value();
    state
        .builder
        .build_float_to_signed_int(len, state.i32_type, "range_length_int")
        .map_err(builder_error)
}

/// Python truthiness as an `i1`, dispatching on the tag.
///
/// `if`/`while`/`not` used to test the payload against 0.0, which is only right
/// for numbers: every other type carries an *id* there, so a string or a dict
/// was truthy exactly when its id happened to be nonzero. `""` is the case that
/// matters in practice -- `if not path.strip():` is how a library asks whether
/// an environment variable was set -- and it read as true, so the fallback never
/// ran. `[]` looked correct only because the first list allocated gets id 0.
///
/// Emptiness is what Python actually tests, so this follows the same dispatch
/// `emit_len_value` already uses: `None` is false, a number is false at 0.0, a
/// string/path/list/tuple/dict is false when its length is 0, and everything
/// else -- instances, exceptions, slices -- is true. Defaulting to *true* rather
/// than to the payload test is what keeps an instance with object id 0 truthy.
///
/// A compile-time tag collapses the whole thing to one comparison, so unboxed
/// numeric loops emit exactly what they did before.
pub(crate) fn emit_truthy<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let bool_type = state.context.bool_type();
    let known = value
        .known_tag
        .or_else(|| value.runtime.tag().get_zero_extended_constant());

    if let Some(tag) = known {
        return match tag {
            TAG_NONE => Ok(bool_type.const_zero()),
            TAG_NOTIMPLEMENTED => Ok(bool_type.const_int(1, false)),
            TAG_BIGINT => emit_bigint_truthy(state, value.runtime),
            TAG_FLOAT | TAG_INT | TAG_BOOL => emit_payload_nonzero(state, value.runtime.payload()),
            TAG_STRING | TAG_PATH => {
                // A constant string's emptiness is known here, so `if "":` folds
                // away rather than reaching the heap table.
                if let Some(id) = value
                    .known_string_id
                    .or_else(|| const_string_id(state, value.runtime.payload()))
                {
                    let empty = state.string_values[id].is_empty();
                    return Ok(bool_type.const_int(u64::from(!empty), false));
                }
                // string table id
                let id = emit_id_index(state, value.runtime.payload(), "truthy_string_id")?;
                let len = emit_string_len(state, id)?;
                state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        len,
                        state.i32_type.const_zero(),
                        "truthy_string",
                    )
                    .map_err(builder_error)
            }
            TAG_TUPLE if state.module.get_function("pyib_tuple_truth_dispatch").is_some() => {
                emit_tuple_truth(state, value.runtime)
            }
            TAG_LIST | TAG_TUPLE | TAG_BYTES | TAG_BYTEARRAY if state.uses_list => {
                let len = emit_list_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        len,
                        state.i32_type.const_zero(),
                        "truthy_list",
                    )
                    .map_err(builder_error)
            }
            // An array has no truth value unless it holds exactly one element,
            // which is a runtime fact -- so this is the one arm that can *fail*
            // rather than answer.
            TAG_ARRAY => emit_array_truthy(state, unit, value.runtime),
            TAG_DICT if state.uses_dict => {
                let len = emit_dict_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        len,
                        state.i32_type.const_zero(),
                        "truthy_dict",
                    )
                    .map_err(builder_error)
            }
            // A range is false exactly when it would yield nothing --
            // `range(0)` is falsy in CPython, and this arm is what lets
            // `if r:` on a directly-bound one answer that rather than the
            // always-true default below.
            TAG_RANGE => {
                let len = emit_range_length(state, value.runtime)?;
                state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        len,
                        state.i32_type.const_zero(),
                        "truthy_range",
                    )
                    .map_err(builder_error)
            }
            // A complex is false exactly when both parts are zero -- `0j` is
            // falsy, everything else truthy. The payload is a row id, so the
            // parts are read out of the table.
            TAG_COMPLEX => {
                let re = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_complex_real"),
                        &[value.runtime.payload().into()],
                        "truthy_complex_re",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_complex_real returned void".to_owned())?
                    .into_float_value();
                let im = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_complex_imag"),
                        &[value.runtime.payload().into()],
                        "truthy_complex_im",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_complex_imag returned void".to_owned())?
                    .into_float_value();
                let zero = state.f64_type.const_float(0.0);
                let re_zero = state
                    .builder
                    .build_float_compare(FloatPredicate::OEQ, re, zero, "truthy_re_zero")
                    .map_err(builder_error)?;
                let im_zero = state
                    .builder
                    .build_float_compare(FloatPredicate::OEQ, im, zero, "truthy_im_zero")
                    .map_err(builder_error)?;
                let both_zero = state
                    .builder
                    .build_and(re_zero, im_zero, "truthy_complex_zero")
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_not(both_zero, "truthy_complex")
                    .map_err(builder_error)
            }
            TAG_OBJECT if has_object_truth(state) => emit_object_truth(state, value.runtime),
            _ => Ok(bool_type.const_int(1, false)),
        };
    }

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block for truthiness".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function for truthiness".to_owned())?;
    let after_bb = state.context.append_basic_block(function, "truthy_after");
    let result_ptr = entry_alloca(state, bool_type, "truthy_result")?;

    // Each arm stores its answer and jumps to `after_bb`; `store_and_join` is
    // the tail every one of them shares.
    macro_rules! store_and_join {
        ($state:expr, $bit:expr) => {{
            $state
                .builder
                .build_store(result_ptr, $bit)
                .map_err(builder_error)?;
            $state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }};
    }

    let tag = value.runtime.tag();
    let next_check = |state: &mut CompilerState<'ctx>,
                          tags: &[u64],
                          name: &str|
     -> Result<(BasicBlock<'ctx>, BasicBlock<'ctx>), String> {
        let hit_bb = state
            .context
            .append_basic_block(function, &format!("truthy_{name}"));
        let miss_bb = state
            .context
            .append_basic_block(function, &format!("truthy_not_{name}"));
        let mut matches = state.context.bool_type().const_zero();
        for (index, candidate) in tags.iter().enumerate() {
            let eq = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    tag,
                    tag_const(state, *candidate),
                    &format!("truthy_is_{name}_{index}"),
                )
                .map_err(builder_error)?;
            matches = state
                .builder
                .build_or(matches, eq, &format!("truthy_any_{name}_{index}"))
                .map_err(builder_error)?;
        }
        state
            .builder
            .build_conditional_branch(matches, hit_bb, miss_bb)
            .map_err(builder_error)?;
        Ok((hit_bb, miss_bb))
    };

    let (none_bb, rest_bb) = next_check(state, &[TAG_NONE], "none")?;
    state.builder.position_at_end(none_bb);
    store_and_join!(state, bool_type.const_zero());

    state.builder.position_at_end(rest_bb);
    let (number_bb, rest_bb) =
        next_check(state, &[TAG_FLOAT, TAG_INT, TAG_BOOL], "number")?;
    state.builder.position_at_end(number_bb);
    let payload = emit_payload_nonzero(state, value.runtime.payload())?;
    store_and_join!(state, payload);

    state.builder.position_at_end(rest_bb);
    let (bigint_bb, rest_bb) = next_check(state, &[TAG_BIGINT], "bigint")?;
    state.builder.position_at_end(bigint_bb);
    let truth = emit_bigint_truthy(state, value.runtime)?;
    store_and_join!(state, truth);

    // A range whose tag is only known at runtime -- read out of a container,
    // usually. No `uses_*` gate, matching the known-tag `len` arm: a range
    // tag at runtime means some `MakeRange` minted a row for it, so the
    // table it reads exists.
    state.builder.position_at_end(rest_bb);
    let (range_bb, rest_bb) = next_check(state, &[TAG_RANGE], "range")?;
    state.builder.position_at_end(range_bb);
    let range_len = emit_range_length(state, value.runtime)?;
    store_and_join!(
        state,
        state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                range_len,
                state.i32_type.const_zero(),
                "truthy_dyn_range",
            )
            .map_err(builder_error)?
    );

    state.builder.position_at_end(rest_bb);
    let (string_bb, mut rest_bb) = next_check(state, &[TAG_STRING, TAG_PATH], "string")?;    state.builder.position_at_end(string_bb);
    // string table id
    let id = emit_id_index(state, value.runtime.payload(), "truthy_dyn_string_id")?;
    let len = emit_string_len(state, id)?;
    let non_empty = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            len,
            state.i32_type.const_zero(),
            "truthy_dyn_string",
        )
        .map_err(builder_error)?;
    store_and_join!(state, non_empty);

    // A tag that cannot occur needs no arm: with no lists in the program
    // nothing is ever TAG_LIST, so emitting the check would only read tables
    // that were never allocated.
    if state.uses_dict {
        state.builder.position_at_end(rest_bb);
        let (dict_bb, miss_bb) = next_check(state, &[TAG_DICT], "dict")?;
        state.builder.position_at_end(dict_bb);
        let len = emit_dict_length(state, unit, value.runtime)?;
        let non_empty = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                len,
                state.i32_type.const_zero(),
                "truthy_dyn_dict",
            )
            .map_err(builder_error)?;
        store_and_join!(state, non_empty);
        rest_bb = miss_bb;
    }

    // An array, whose tag is only known at runtime -- which is the ordinary
    // case for one, because a module-level `a = np.array(...)` is a *global*
    // and a global's tag is not settled. The known-tag arm above covers a fresh
    // comparison result and nothing else, so without this `if a:` on a named
    // array fell through to the tail below and answered `true`, which is the
    // wrong answer numpy raises over.
    if state.uses_arrays() {
        state.builder.position_at_end(rest_bb);
        let (array_bb, miss_bb) = next_check(state, &[TAG_ARRAY], "array")?;
        state.builder.position_at_end(array_bb);
        let truthy = emit_array_truthy(state, unit, value.runtime)?;
        store_and_join!(state, truthy);
        rest_bb = miss_bb;
    }

    if state.module.get_function("pyib_tuple_truth_dispatch").is_some() {
        state.builder.position_at_end(rest_bb);
        let (tuple_bb, miss_bb) = next_check(state, &[TAG_TUPLE], "tuple_protocol")?;
        state.builder.position_at_end(tuple_bb);
        let truth = emit_tuple_truth(state, value.runtime)?;
        store_and_join!(state, truth);
        rest_bb = miss_bb;
    }

    if state.uses_list {
        state.builder.position_at_end(rest_bb);
        let (list_bb, miss_bb) = next_check(state, &[TAG_LIST, TAG_TUPLE, TAG_BYTES, TAG_BYTEARRAY], "list")?;
        state.builder.position_at_end(list_bb);
        let len = emit_list_length(state, unit, value.runtime)?;
        let non_empty = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                len,
                state.i32_type.const_zero(),
                "truthy_dyn_list",
            )
            .map_err(builder_error)?;
        store_and_join!(state, non_empty);
        rest_bb = miss_bb;
    }

    // A dict/list subclass or class with `__bool__`/`__len__` computes its own truth.
    if has_object_truth(state) {
        state.builder.position_at_end(rest_bb);
        let (object_bb, miss_bb) = next_check(state, &[TAG_OBJECT], "object_base")?;
        state.builder.position_at_end(object_bb);
        let truth = emit_object_truth(state, value.runtime)?;
        store_and_join!(state, truth);
        rest_bb = miss_bb;
    }

    // Instances, exceptions, slices: no emptiness to test, always true.
    state.builder.position_at_end(rest_bb);
    store_and_join!(state, bool_type.const_int(1, false));

    state.builder.position_at_end(after_bb);
    Ok(state
        .builder
        .build_load(bool_type, result_ptr, "truthy_result_load")
        .map_err(builder_error)?
        .into_int_value())
}


/// Whether some class here subclasses `dict`/`list` or defines `__bool__`/`__len__`.
fn has_object_truth(state: &CompilerState<'_>) -> bool {
    state.classes.values().any(|info| info.dict_base || info.list_base)
        || state.classes.keys().any(|name| {
            state.classes[name].native_tuple_fields.is_none()
                && (state.resolve_member(name, "__bool__", false).is_some()
                    || state.resolve_member(name, "__len__", false).is_some())
        })
}

/// An instance's truth: `__bool__`, then `__len__ != 0`, then base truth for
/// dict/list subclasses, else `True`.
fn emit_object_truth<'ctx>(state: &mut CompilerState<'ctx>, value: RuntimeValue<'ctx>) -> Result<IntValue<'ctx>, String> {
    if let Some(dispatch) = emit_object_truth_function(state)? {
        let truth = state
            .builder
            .build_call(dispatch, &[value.payload().into()], "object_truth")
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or("object truth dispatch returned void")?
            .into_float_value();
        return state
            .builder
            .build_float_compare(FloatPredicate::ONE, truth, state.f64_type.const_zero(), "object_truthy")
            .map_err(builder_error);
    }
    let truth = state.builder.build_call(state.rt.get("pyib_object_base_truth"), &[value.payload().into()], "object_base_truth")
        .map_err(builder_error)?.try_as_basic_value().basic().ok_or("pyib_object_base_truth returned void")?.into_float_value();
    state.builder.build_float_compare(FloatPredicate::ONE, truth, state.f64_type.const_zero(), "object_base_truthy")
        .map_err(builder_error)
}

fn emit_bigint_truthy<'ctx>(state: &CompilerState<'ctx>, value: RuntimeValue<'ctx>) -> Result<IntValue<'ctx>, String> {
    state.builder.build_call(state.rt.get("pyib_bigint_truthy"), &[value.payload().into()], "bigint_truthy")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or_else(|| "pyib_bigint_truthy returned void".to_owned()).map(|v| v.into_int_value())
}

fn emit_tuple_truth<'ctx>(state: &CompilerState<'ctx>, value: RuntimeValue<'ctx>) -> Result<IntValue<'ctx>, String> {
    let truth = state.builder.build_call(state.rt.get("pyib_tuple_truth_of"), &[value.payload().into()], "tuple_truth")
        .map_err(builder_error)?.try_as_basic_value().basic().ok_or("tuple truth returned void")?.into_float_value();
    state.builder.build_float_compare(FloatPredicate::ONE, truth, state.f64_type.const_zero(), "tuple_truth_bit")
        .map_err(builder_error)
}

pub(crate) fn push_number<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<(), String> {
    push_numeric(state, unit, value, TAG_FLOAT)
}

/// Push a number under a chosen tag -- `TAG_INT` or `TAG_FLOAT`.
///
/// The payload is a double for both, so this is purely about which of the two
/// Python types the value is. `push_number` is the float case, kept as its own
/// name because most callers know they are producing one.
pub(crate) fn push_int<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<(), String> {
    push_numeric(state, unit, value, TAG_INT)
}

pub(crate) fn push_numeric<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
    tag: u64,
) -> Result<(), String> {
    push_value(state, unit, RuntimeValue::new(value, tag_const(state, tag)))
}

/// The TypeError an ordering raises when an instance's class defines no
/// method for it. CPython names both types; the message is a fixed string here
/// because it has to be interned at compile time.
pub(crate) fn ordering_refusal(symbol: &str) -> &'static str {
    match symbol {
        "<" => "'<' not supported between these operands",
        "<=" => "'<=' not supported between these operands",
        ">" => "'>' not supported between these operands",
        _ => "'>=' not supported between these operands",
    }
}
