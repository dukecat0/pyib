use super::*;

/// Mint a row in the range table holding `start`, `end` and `step`, returning
/// the id a `TAG_RANGE` value wears as its payload. `pyib_range_new` in
/// runtime/containers.c; a row is grow-only and owns nothing, so there is no
/// release to match it with.
pub(super) fn emit_range_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    start: FloatValue<'ctx>,
    end: FloatValue<'ctx>,
    step: FloatValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_range_new"),
            &[start.into(), end.into(), step.into()],
            "range_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_range_new returned void".to_owned())?
        .into_float_value())
}

/// A range's three bounds, read back out of the table its `MakeRange` minted.
///
/// Only for a range that crossed an edge: the same-block case keeps the values
/// in `ranges`. The payload is a row id with no generation, so `emit_id_index`
/// is the whole of decoding it; the columns are declared against
/// runtime/containers.c and grown lazily by `pyib_range_new`.
pub(super) fn emit_range_bounds<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>), String> {
    let id = emit_id_index(state, value.payload(), "range_id")?;
    let read = |column: PointerValue<'ctx>, name: &str| -> Result<FloatValue<'ctx>, String> {
        let slot = emit_id_table_slot(state, column, state.f64_type.into(), id, name)?;
        Ok(state
            .builder
            .build_load(state.f64_type, slot, name)
            .map_err(builder_error)?
            .into_float_value())
    };
    Ok((
        read(state.range_starts_ptr, "range_start_value")?,
        read(state.range_ends_ptr, "range_end_value")?,
        read(state.range_steps_ptr, "range_step_value")?,
    ))
}

/// Call a complex runtime function taking two packed rows and returning one.
pub(super) fn emit_complex_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(
            state.rt.get(name),
            &[lhs.payload().into(), rhs.payload().into()],
            "complex_op",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)))
}

/// Lift a real operand into a complex row, so `z * 2` reaches the complex
/// arithmetic as `(2+0j)` the way CPython's coercion does. Only called for an
/// operand the lattice has *proved* is an int, a float or a bool -- an unknown
/// tag goes through `as_complex_checked` instead.
pub(super) fn as_complex<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_complex_new"),
            &[
                value.payload().into(),
                state.f64_type.const_float(0.0).into(),
            ],
            "complex_lift",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)))
}

/// Both operands of a complex operation, each either a complex row already or
/// lifted from a proved number. An operand whose tag did not settle is checked
/// at runtime: a complex passes through, a number is lifted, and anything else
/// stops the program rather than reading a string id as a row.
pub(super) fn coerce_complex_pair<'ctx>(
    state: &mut CompilerState<'ctx>,
    (lhs, rhs): (RuntimeValue<'ctx>, RuntimeValue<'ctx>),
) -> Result<(RuntimeValue<'ctx>, RuntimeValue<'ctx>), String> {
    let left = coerce_complex(state, lhs)?;
    let right = coerce_complex(state, rhs)?;
    Ok((left, right))
}

/// One operand, settled or not -- see `coerce_complex_pair`.
pub(super) fn coerce_complex<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let numeric = |tag: u64| matches!(tag, TAG_INT | TAG_FLOAT | TAG_BOOL);
    match value.tag().get_zero_extended_constant() {
        Some(tag) if tag == TAG_COMPLEX => Ok(value),
        Some(tag) if numeric(tag) => as_complex(state, value),
        Some(_) => Err("a complex operation reached a value that is neither".to_owned()),
        None => {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "no current function for a complex coercion".to_owned())?;
            let is_complex = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_COMPLEX),
                    "coerce_is_complex",
                )
                .map_err(builder_error)?;
            let complex_bb = state.context.append_basic_block(function, "coerce_complex");
            let check_number_bb =
                state.context.append_basic_block(function, "coerce_check_number");
            state
                .builder
                .build_conditional_branch(is_complex, complex_bb, check_number_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(check_number_bb);
            let is_number = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_INT),
                    "coerce_is_int",
                )
                .map_err(builder_error)?;
            let is_float = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_FLOAT),
                    "coerce_is_float",
                )
                .map_err(builder_error)?;
            let is_bool = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_BOOL),
                    "coerce_is_bool",
                )
                .map_err(builder_error)?;
            let is_number = state
                .builder
                .build_or(
                    state
                        .builder
                        .build_or(is_number, is_float, "coerce_int_float")
                        .map_err(builder_error)?,
                    is_bool,
                    "coerce_is_number",
                )
                .map_err(builder_error)?;
            let number_bb = state.context.append_basic_block(function, "coerce_number");
            let trap_bb = state.context.append_basic_block(function, "coerce_trap");
            let after_bb = state.context.append_basic_block(function, "coerce_after");
            state
                .builder
                .build_conditional_branch(is_number, number_bb, trap_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(complex_bb);
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(number_bb);
            let lifted = as_complex(state, value)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(trap_bb);
            emit_trap(state, "pyib: complex arithmetic on a value that is not a number")?;

            state.builder.position_at_end(after_bb);
            let joined = state
                .builder
                .build_phi(state.f64_type, "coerce_join")
                .map_err(builder_error)?;
            let as_is = value.payload();
            let lifted_value = lifted.payload();
            joined.add_incoming(&[
                (&inkwell::values::BasicValueEnum::FloatValue(as_is), complex_bb),
                (&inkwell::values::BasicValueEnum::FloatValue(lifted_value), number_bb),
            ]);
            Ok(RuntimeValue::new(
                joined.as_basic_value().into_float_value(),
                tag_const(state, TAG_COMPLEX),
            ))
        }
    }
}

/// One part of a complex row, through the runtime's own accessor.
pub(super) fn emit_complex_part<'ctx>(
    state: &mut CompilerState<'ctx>,
    payload: FloatValue<'ctx>,
    helper: &str,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get(helper), &[payload.into()], "complex_part")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{helper} returned void"))?
        .into_float_value())
}

/// The two parts of a complex operand, however it is being carried: from the
/// unboxed map when the emitter already has them, out of the row when it does
/// not, and `(x, 0)` for a number -- the lift `coerce_complex` pays a row for.
pub(super) fn complex_parts_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    complex_parts: &HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)>,
    tags: &ir::tags::TagInfo,
    id: ir::ValueId,
    name: &str,
) -> Result<(FloatValue<'ctx>, FloatValue<'ctx>), String> {
    if let Some(parts) = complex_parts.get(&id) {
        return Ok(*parts);
    }
    let value = lookup(values, id, name)?;
    refuse_bigint(state, value, "complex coercion")?;
    if tags.tag(id) == ir::tags::Tag::Complex {
        let re = emit_complex_part(state, value.payload(), "pyib_complex_real")?;
        let im = emit_complex_part(state, value.payload(), "pyib_complex_imag")?;
        return Ok((re, im));
    }
    Ok((value.payload(), state.f64_type.const_float(0.0)))
}

/// Hand on a complex the emitter computed as parts: kept as parts when the
/// pre-scan proved nothing wants its row, minted into one when something does.
pub(super) fn deliver_complex<'ctx>(
    state: &mut CompilerState<'ctx>,
    dst: ir::ValueId,
    parts: (FloatValue<'ctx>, FloatValue<'ctx>),
    unboxed_complex: &HashSet<ir::ValueId>,
    complex_parts: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)>,
    values: &mut HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    region: &FrameRegion<'ctx>,
) -> Result<(), String> {
    if unboxed_complex.contains(&dst) {
        complex_parts.insert(dst, parts);
        return Ok(());
    }
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_complex_new"),
            &[parts.0.into(), parts.1.into()],
            "complex_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
        .into_float_value();
    let result = RuntimeValue::new(id, tag_const(state, TAG_COMPLEX));
    region.track(state, dst, result)?;
    values.insert(dst, result);
    Ok(())
}

/// `+`, `-` and `*` over parts, in `pyib_complex_mul`'s own operand order so
/// the answer is bit-identical to the row version. `None` for an operator the
/// registers cannot do: division's Smith algorithm is a branch rather than an
/// expression, and the pre-scan keeps it -- and everything reading its result
/// -- boxed.
pub(super) fn emit_complex_parts_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    op: ir::types::BinOp,
    lhs: (FloatValue<'ctx>, FloatValue<'ctx>),
    rhs: (FloatValue<'ctx>, FloatValue<'ctx>),
) -> Result<Option<(FloatValue<'ctx>, FloatValue<'ctx>)>, String> {
    let (ar, ai) = lhs;
    let (br, bi) = rhs;
    let builder = &state.builder;
    let parts = match op {
        ir::types::BinOp::Add => (
            builder.build_float_add(ar, br, "complex_re").map_err(builder_error)?,
            builder.build_float_add(ai, bi, "complex_im").map_err(builder_error)?,
        ),
        ir::types::BinOp::Sub => (
            builder.build_float_sub(ar, br, "complex_re").map_err(builder_error)?,
            builder.build_float_sub(ai, bi, "complex_im").map_err(builder_error)?,
        ),
        ir::types::BinOp::Mul => {
            let rr = builder.build_float_mul(ar, br, "complex_rr").map_err(builder_error)?;
            let ii = builder.build_float_mul(ai, bi, "complex_ii").map_err(builder_error)?;
            let ri = builder.build_float_mul(ar, bi, "complex_ri").map_err(builder_error)?;
            let ir_ = builder.build_float_mul(ai, br, "complex_ir").map_err(builder_error)?;
            (
                builder.build_float_sub(rr, ii, "complex_re").map_err(builder_error)?,
                builder.build_float_add(ri, ir_, "complex_im").map_err(builder_error)?,
            )
        }
        _ => return Ok(None),
    };
    Ok(Some(parts))
}

/// `z ** n` over parts. The exponent is checked for integrality exactly as the
/// row path checks it -- `z ** 0.5` traps rather than silently truncating --
/// and the power itself is the runtime's square-and-multiply, which is
/// `c_powi`'s loop, entered through the door that neither reads a row nor
/// mints one.
pub(super) fn emit_complex_parts_pow<'ctx>(
    state: &mut CompilerState<'ctx>,
    base: (FloatValue<'ctx>, FloatValue<'ctx>),
    exponent: FloatValue<'ctx>,
) -> Result<(FloatValue<'ctx>, FloatValue<'ctx>), String> {
    let truncated = state
        .builder
        .build_float_to_signed_int(exponent, state.i32_type, "complex_pow_n")
        .map_err(builder_error)?;
    let back = state
        .builder
        .build_signed_int_to_float(truncated, state.f64_type, "complex_pow_n_back")
        .map_err(builder_error)?;
    let integral = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, exponent, back, "complex_pow_integral")
        .map_err(builder_error)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function for a complex power".to_owned())?;
    let bad_bb = state.context.append_basic_block(function, "complex_pow_bad");
    let ok_bb = state.context.append_basic_block(function, "complex_pow_ok");
    state
        .builder
        .build_conditional_branch(integral, ok_bb, bad_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad_bb);
    emit_trap(state, "pyib: complex ** fractional is not supported")?;
    state.builder.position_at_end(ok_bb);
    let out_im = entry_alloca(state, state.f64_type, "complex_pow_im")?;
    let re = state
        .builder
        .build_call(
            state.rt.get("pyib_complex_pow_parts"),
            &[base.0.into(), base.1.into(), truncated.into(), out_im.into()],
            "complex_pow_parts",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_complex_pow_parts returned void".to_owned())?
        .into_float_value();
    let im = state
        .builder
        .build_load(state.f64_type, out_im, "complex_pow_im_value")
        .map_err(builder_error)?
        .into_float_value();
    Ok((re, im))
}

/// Complex arithmetic, one operator at a time. The number side of a mixed
/// operation is lifted; an operator with no complex meaning refuses, naming
/// itself.
pub(super) fn emit_complex_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // The exponent is read *before* any coercion: `**` never lifts its right
    // operand, because the power needs the integer itself, not a row that
    // would carry it.
    if symbol == "**" {
        refuse_bigint(state, rhs, "complex exponentiation")?;
        if rhs.tag().get_zero_extended_constant() == Some(TAG_COMPLEX) {
            return Err("complex ** complex is not supported".to_owned());
        }
        let base = coerce_complex(state, lhs)?;
        let exponent = rhs.payload();
        let truncated = state
            .builder
            .build_float_to_signed_int(exponent, state.i32_type, "complex_pow_n")
            .map_err(builder_error)?;
        let back = state
            .builder
            .build_signed_int_to_float(truncated, state.f64_type, "complex_pow_n_back")
            .map_err(builder_error)?;
        let integral = state
            .builder
            .build_float_compare(FloatPredicate::OEQ, exponent, back, "complex_pow_integral")
            .map_err(builder_error)?;
        let function = state
            .builder
            .get_insert_block()
            .and_then(|block| block.get_parent())
            .ok_or_else(|| "no current function for a complex power".to_owned())?;
        let bad_bb = state.context.append_basic_block(function, "complex_pow_bad");
        let ok_bb = state.context.append_basic_block(function, "complex_pow_ok");
        state
            .builder
            .build_conditional_branch(integral, ok_bb, bad_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(bad_bb);
        emit_trap(state, "pyib: complex ** fractional is not supported")?;
        state.builder.position_at_end(ok_bb);
        let id = state
            .builder
            .build_call(
                state.rt.get("pyib_complex_pow_int"),
                &[base.payload().into(), truncated.into()],
                "complex_pow",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_complex_pow_int returned void".to_owned())?
            .into_float_value();
        return Ok(RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)));
    }
    let (lhs, rhs) = coerce_complex_pair(state, (lhs, rhs))?;
    let call = |state: &mut CompilerState<'ctx>, name: &str| {
        emit_complex_call(state, name, lhs, rhs)
    };
    match symbol {
        "+" => call(state, "pyib_complex_add"),
        "-" => call(state, "pyib_complex_sub"),
        "*" => call(state, "pyib_complex_mul"),
        "/" => call(state, "pyib_complex_div"),
        other => Err(format!("complex {other} complex is not supported")),
    }
}

/// Unimplemented integer consumers must never reinterpret a heap id as a
/// numeric payload. Keep this runtime guard for values whose tag is unsettled.
/// `-v` (`negate`) or `~v` on a scalar. An int, bool or float (and a BigInt,
/// for `-`) stays inline; any other kind -- a complex, None, a container --
/// goes to `pyib_value_unary` (runtime/protocol.c), which negates what can be
/// negated and raises CPython's TypeError for the rest. The inline arms alone
/// negated any payload as a number, so `-x` on an untyped list printed the
/// list and on a tuple read list row -1.
pub(super) fn emit_unary_number<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    operand: RuntimeValue<'ctx>,
    negate: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let numbers: &[u64] = if negate { &[TAG_INT, TAG_BOOL, TAG_FLOAT, TAG_BIGINT] } else { &[TAG_INT, TAG_BOOL, TAG_BIGINT] };
    let inline = |state: &mut CompilerState<'ctx>, _: &mut UnitState<'ctx>| {
        if negate {
            return emit_scalar_neg(state, operand);
        }
        // `~n` on an integer is `-n - 1`. BigInts and `2**53 - 1` (whose
        // inversion is `-2**53`) go through `pyib_bigint_invert`.
        let is_inline_const = operand
            .tag()
            .get_zero_extended_constant()
            .is_some_and(|tag| tag == TAG_INT || tag == TAG_BOOL);
        if !is_inline_const {
            let out_tag = entry_alloca(state, state.i32_type, "inv_big_tag")?;
            let big_val = state.builder.build_call(
                state.rt.get("pyib_bigint_invert"),
                &[operand.payload().into(), operand.tag().into(), out_tag.into()],
                "inv_big_val",
            ).map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or("pyib_bigint_invert returned void")?.into_float_value();
            let big_tag = state.builder.build_load(state.i32_type, out_tag, "inv_big_tag_load")
                .map_err(builder_error)?.into_int_value();
            return Ok(RuntimeValue::new(big_val, big_tag));
        }
        let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
            .ok_or_else(|| "missing function for bitwise invert".to_owned())?;
        let at_max = state.builder.build_float_compare(
            FloatPredicate::OGE,
            operand.payload(),
            state.f64_type.const_float(crate::numeric::SMALL_INTEGER_MAX as f64),
            "inv_at_max",
        ).map_err(builder_error)?;
        let slow_bb = state.context.append_basic_block(function, "inv_bigint");
        let fast_bb = state.context.append_basic_block(function, "inv_fast");
        let after_bb = state.context.append_basic_block(function, "inv_after");
        state.builder.build_conditional_branch(at_max, slow_bb, fast_bb).map_err(builder_error)?;
        state.builder.position_at_end(slow_bb);
        let out_tag = entry_alloca(state, state.i32_type, "inv_big_tag")?;
        let big_val = state.builder.build_call(
            state.rt.get("pyib_bigint_invert"),
            &[operand.payload().into(), operand.tag().into(), out_tag.into()],
            "inv_big_val",
        ).map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or("pyib_bigint_invert returned void")?.into_float_value();
        let big_tag = state.builder.build_load(state.i32_type, out_tag, "inv_big_tag_load")
            .map_err(builder_error)?.into_int_value();
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
        state.builder.position_at_end(fast_bb);
        let negated = state.builder.build_float_neg(operand.payload(), "ir_invert_neg").map_err(builder_error)?;
        let fast_val = state
            .builder
            .build_float_sub(negated, state.f64_type.const_float(1.0), "ir_invert")
            .map_err(builder_error)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
        state.builder.position_at_end(after_bb);
        let payload = state.builder.build_phi(state.f64_type, "inv_payload").map_err(builder_error)?;
        payload.add_incoming(&[(&big_val, slow_bb), (&fast_val, fast_bb)]);
        let tag = state.builder.build_phi(state.i32_type, "inv_tag").map_err(builder_error)?;
        tag.add_incoming(&[(&big_tag, slow_bb), (&tag_const(state, TAG_INT), fast_bb)]);
        Ok(RuntimeValue::new(
            payload.as_basic_value().into_float_value(),
            tag.as_basic_value().into_int_value(),
        ))
    };
    match operand.tag().get_zero_extended_constant() {
        Some(tag) if numbers.contains(&tag) => inline(state, scratch),
        Some(_) => crate::compiler::emit::protocol::emit_protocol_unary(state, scratch, operand, negate),
        None => {
            let fast = emit_tag_in(state, operand.tag(), numbers)?;
            emit_branch_value(state, scratch, fast, inline, |state, scratch| {
                crate::compiler::emit::protocol::emit_protocol_unary(state, scratch, operand, negate)
            })
        }
    }
}

pub(super) fn emit_scalar_neg<'ctx>(state: &mut CompilerState<'ctx>, operand: RuntimeValue<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or_else(|| "missing function for integer negation".to_owned())?;
    let big = state.context.append_basic_block(function, "neg_bigint");
    let small = state.context.append_basic_block(function, "neg_payload");
    let done = state.context.append_basic_block(function, "neg_ready");
    let is_big = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_BIGINT), "neg_is_bigint").map_err(builder_error)?;
    let is_int = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_INT), "neg_is_inline_int").map_err(builder_error)?;
    let is_bool = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_BOOL), "neg_is_integer_bool").map_err(builder_error)?;
    let inline = state.builder.build_or(is_int, is_bool, "neg_is_inline_integer").map_err(builder_error)?;
    let integer = state.builder.build_or(is_big, inline, "neg_is_integer").map_err(builder_error)?;
    state.builder.build_conditional_branch(integer, big, small).map_err(builder_error)?;
    state.builder.position_at_end(big);
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let large_result = emit_checked_scalar_arithmetic(state, None, zero, operand, "-")?;
    let big_end = state.builder.get_insert_block().ok_or("missing integer negation block")?;
    state.builder.build_unconditional_branch(done).map_err(builder_error)?;
    state.builder.position_at_end(small);
    let payload = state.builder.build_float_neg(operand.payload(), "neg_payload_value").map_err(builder_error)?;
    let is_bool = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_BOOL), "neg_is_bool").map_err(builder_error)?;
    let tag = state.builder.build_select(is_bool, tag_const(state, TAG_INT), operand.tag(), "neg_tag")
        .map_err(builder_error)?.into_int_value();
    state.builder.build_unconditional_branch(done).map_err(builder_error)?;
    state.builder.position_at_end(done);
    let result = state.builder.build_phi(state.f64_type, "neg_result").map_err(builder_error)?;
    result.add_incoming(&[(&large_result.payload(), big_end), (&payload, small)]);
    let kind = state.builder.build_phi(state.i32_type, "neg_result_tag").map_err(builder_error)?;
    kind.add_incoming(&[(&large_result.tag(), big_end), (&tag, small)]);
    Ok(RuntimeValue::new(result.as_basic_value().into_float_value(), kind.as_basic_value().into_int_value()))
}

pub(crate) fn refuse_bigint<'ctx>(
    state: &mut CompilerState<'ctx>, value: RuntimeValue<'ctx>, operation: &str,
) -> Result<(), String> {
    if value.tag().get_zero_extended_constant().is_some_and(|tag| tag != TAG_BIGINT) {
        return Ok(());
    }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or_else(|| "missing function for integer representation guard".to_owned())?;
    let bad = state.context.append_basic_block(function, "bigint_unsupported");
    let ok = state.context.append_basic_block(function, "bigint_operand_ok");
    let is_big = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        value.tag(), tag_const(state, TAG_BIGINT), "operand_is_bigint").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_big, bad, ok).map_err(builder_error)?;
    state.builder.position_at_end(bad);
    emit_trap(state, &format!("pyib: BigInt {operation} is not supported yet"))?;
    state.builder.position_at_end(ok);
    Ok(())
}


/// The number-first arm of an untyped binary operator (see its caller): two
/// int/bool operands, or two numbers with a float among them, computed
/// directly; every other combination -- and a zero divisor, whose
/// ZeroDivisionError the general path raises -- branches to the block the
/// builder is left in, where the general path is emitted. Returns the
/// numbers' result, the block it is available in, and the merge block both
/// arms branch to.
pub(super) fn emit_untyped_number_arm<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>,
            inkwell::basic_block::BasicBlock<'ctx>), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("binary operator outside a function")?;
    let rest_bb = state.context.append_basic_block(function, "untyped_bin_rest");
    let number_bb = state.context.append_basic_block(function, "untyped_bin_number");
    let merge_bb = state.context.append_basic_block(function, "untyped_bin_joined");
    let is = |value: RuntimeValue<'ctx>, tag: u64, label: &str| {
        state.builder.build_int_compare(inkwell::IntPredicate::EQ, value.tag(),
            tag_const(state, tag), label).map_err(builder_error)
    };
    let or = |a, b, label: &str| state.builder.build_or(a, b, label).map_err(builder_error);
    let and = |a, b, label: &str| state.builder.build_and(a, b, label).map_err(builder_error);
    let left_int = or(is(lhs, TAG_INT, "fast_lhs_int")?, is(lhs, TAG_BOOL, "fast_lhs_bool")?, "fast_lhs_integral")?;
    let right_int = or(is(rhs, TAG_INT, "fast_rhs_int")?, is(rhs, TAG_BOOL, "fast_rhs_bool")?, "fast_rhs_integral")?;
    let left_number = or(left_int, is(lhs, TAG_FLOAT, "fast_lhs_float")?, "fast_lhs_number")?;
    let right_number = or(right_int, is(rhs, TAG_FLOAT, "fast_rhs_float")?, "fast_rhs_number")?;
    let ints = and(left_int, right_int, "fast_ints")?;
    let numbers = and(left_number, right_number, "fast_numbers")?;
    let nonzero = state.builder.build_float_compare(inkwell::FloatPredicate::ONE, rhs.payload(),
        state.f64_type.const_zero(), "fast_divisor_nonzero").map_err(builder_error)?;
    let mut incoming: Vec<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>)> = Vec::new();
    match symbol {
        "+" | "-" | "*" => {
            let integral_bb = state.context.append_basic_block(function, "untyped_bin_ints");
            let float_test_bb = state.context.append_basic_block(function, "untyped_bin_float_test");
            let float_bb = state.context.append_basic_block(function, "untyped_bin_floats");
            state.builder.build_conditional_branch(ints, integral_bb, float_test_bb).map_err(builder_error)?;
            state.builder.position_at_end(float_test_bb);
            // An int's payload is the double float(int) is, so a mixed pair
            // is the float operation on the payloads, as CPython computes it.
            state.builder.build_conditional_branch(numbers, float_bb, rest_bb).map_err(builder_error)?;
            state.builder.position_at_end(integral_bb);
            let integral = crate::compiler::emit::ops::emit_checked_scalar_arithmetic(state, None, lhs, rhs, symbol)?;
            let integral_end = state.builder.get_insert_block().ok_or("no block after int arm")?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((integral, integral_end));
            state.builder.position_at_end(float_bb);
            let float = match symbol {
                "+" => state.builder.build_float_add(lhs.payload(), rhs.payload(), "fast_fadd"),
                "-" => state.builder.build_float_sub(lhs.payload(), rhs.payload(), "fast_fsub"),
                _ => state.builder.build_float_mul(lhs.payload(), rhs.payload(), "fast_fmul"),
            }.map_err(builder_error)?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((RuntimeValue::new(float, tag_const(state, TAG_FLOAT)), float_bb));
        }
        // Small integers are exact doubles, so the correctly rounded f64
        // quotient is CPython's int / int as well as its float division.
        "/" => {
            let divide_bb = state.context.append_basic_block(function, "untyped_bin_fdiv");
            let take = and(numbers, nonzero, "fast_divide")?;
            state.builder.build_conditional_branch(take, divide_bb, rest_bb).map_err(builder_error)?;
            state.builder.position_at_end(divide_bb);
            let quotient = state.builder.build_float_div(lhs.payload(), rhs.payload(), "fast_fdiv")
                .map_err(builder_error)?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((RuntimeValue::new(quotient, tag_const(state, TAG_FLOAT)), divide_bb));
        }
        // Floor division and modulo of two small integers in i64: neither
        // can overflow there, and both results stay small.
        _ => {
            let fabs = match state.module.get_function("llvm.fabs.f64") {
                Some(function) => function,
                None => state.module.add_function("llvm.fabs.f64",
                    state.f64_type.fn_type(&[state.f64_type.into()], false), None),
            };
            let limit = state.f64_type.const_float(crate::numeric::SMALL_INTEGER_MAX as f64);
            let mut small = ints;
            for value in [lhs, rhs] {
                let magnitude = state.builder.build_call(fabs, &[value.payload().into()], "fast_magnitude")
                    .map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("llvm.fabs.f64 returned void")?.into_float_value();
                let within = state.builder.build_float_compare(inkwell::FloatPredicate::OLE, magnitude,
                    limit, "fast_within").map_err(builder_error)?;
                small = and(small, within, "fast_small")?;
            }
            let take = and(small, nonzero, "fast_floor")?;
            let floor_bb = state.context.append_basic_block(function, "untyped_bin_floor");
            state.builder.build_conditional_branch(take, floor_bb, rest_bb).map_err(builder_error)?;
            state.builder.position_at_end(floor_bb);
            let i64_type = state.context.i64_type();
            let a = state.builder.build_float_to_signed_int(lhs.payload(), i64_type, "fast_a").map_err(builder_error)?;
            let b = state.builder.build_float_to_signed_int(rhs.payload(), i64_type, "fast_b").map_err(builder_error)?;
            let quotient = state.builder.build_int_signed_div(a, b, "fast_quotient").map_err(builder_error)?;
            let remainder = state.builder.build_int_signed_rem(a, b, "fast_remainder").map_err(builder_error)?;
            let zero = i64_type.const_zero();
            let inexact = state.builder.build_int_compare(inkwell::IntPredicate::NE, remainder, zero, "fast_inexact")
                .map_err(builder_error)?;
            let remainder_negative = state.builder.build_int_compare(inkwell::IntPredicate::SLT, remainder, zero, "fast_r_negative")
                .map_err(builder_error)?;
            let divisor_negative = state.builder.build_int_compare(inkwell::IntPredicate::SLT, b, zero, "fast_b_negative")
                .map_err(builder_error)?;
            let signs_differ = state.builder.build_xor(remainder_negative, divisor_negative, "fast_signs_differ")
                .map_err(builder_error)?;
            let adjust = and(inexact, signs_differ, "fast_adjust")?;
            let result = if symbol == "//" {
                let lowered = state.builder.build_int_sub(quotient, i64_type.const_int(1, false), "fast_floor_q")
                    .map_err(builder_error)?;
                state.builder.build_select(adjust, lowered, quotient, "fast_floor_div").map_err(builder_error)?
            } else {
                let raised = state.builder.build_int_add(remainder, b, "fast_mod_r").map_err(builder_error)?;
                state.builder.build_select(adjust, raised, remainder, "fast_mod").map_err(builder_error)?
            }.into_int_value();
            let payload = state.builder.build_signed_int_to_float(result, state.f64_type, "fast_floor_payload")
                .map_err(builder_error)?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((RuntimeValue::new(payload, tag_const(state, TAG_INT)), floor_bb));
        }
    }
    state.builder.position_at_end(number_bb);
    let payload = state.builder.build_phi(state.f64_type, "fast_number_value").map_err(builder_error)?;
    let tag = state.builder.build_phi(state.i32_type, "fast_number_tag").map_err(builder_error)?;
    for (value, block) in &incoming {
        payload.add_incoming(&[(&value.payload(), *block)]);
        tag.add_incoming(&[(&value.tag(), *block)]);
    }
    let number = RuntimeValue::new(payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value());
    state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
    state.builder.position_at_end(rest_bb);
    Ok((number, number_bb, merge_bb))
}
