fn emit_binary_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let rhs = pop_value_info(state, unit)?;
    let lhs = pop_value_info(state, unit)?;

    if state.uses_exceptions && is_division_symbol(symbol) {
        emit_zero_division_check(state, rhs.runtime.value)?;
    }

    let both_numbers = lhs.known_tag == Some(TAG_NUMBER) && rhs.known_tag == Some(TAG_NUMBER);
    if both_numbers {
        let out = match symbol {
            "+" | "+=" => state
                .builder
                .build_float_add(lhs.runtime.value, rhs.runtime.value, "fadd")
                .map_err(builder_error)?,
            "-" | "-=" => state
                .builder
                .build_float_sub(lhs.runtime.value, rhs.runtime.value, "fsub")
                .map_err(builder_error)?,
            "*" | "*=" => state
                .builder
                .build_float_mul(lhs.runtime.value, rhs.runtime.value, "fmul")
                .map_err(builder_error)?,
            "/" | "/=" => state
                .builder
                .build_float_div(lhs.runtime.value, rhs.runtime.value, "fdiv")
                .map_err(builder_error)?,
            "//" | "//=" => {
                let div = state
                    .builder
                    .build_float_div(lhs.runtime.value, rhs.runtime.value, "floor_div")
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_call(state.floor_fn, &[div.into()], "floor")
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "llvm.floor.f64 returned void".to_owned())?
                    .into_float_value()
            }
            "%" | "%=" => {
                let div = state
                    .builder
                    .build_float_div(lhs.runtime.value, rhs.runtime.value, "mod_div")
                    .map_err(builder_error)?;
                let floor = state
                    .builder
                    .build_call(state.floor_fn, &[div.into()], "mod_floor")
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "llvm.floor.f64 returned void".to_owned())?
                    .into_float_value();
                let mul = state
                    .builder
                    .build_float_mul(floor, rhs.runtime.value, "mod_mul")
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_float_sub(lhs.runtime.value, mul, "mod")
                    .map_err(builder_error)?
            }
            _ => return Err(format!("binary operator '{symbol}' is not supported")),
        };
        return push_number(state, unit, out);
    }

    if matches!(symbol, "+" | "+=")
        && (known_or_const_tag(lhs, TAG_STRING) || known_or_const_tag(rhs, TAG_STRING))
    {
        let lhs_const = lhs
            .known_string_id
            .or_else(|| const_string_id(state, lhs.runtime.value));
        let rhs_const = rhs
            .known_string_id
            .or_else(|| const_string_id(state, rhs.runtime.value));
        // Fold when both operands are compile-time constants; otherwise build
        // the concatenation on the heap.
        let value = if lhs_const.is_some() && rhs_const.is_some() {
            emit_string_concat(state, lhs, rhs)?
        } else {
            emit_runtime_concat(state, lhs.runtime, rhs.runtime)?
        };
        return push_value(state, unit, value);
    }
    if matches!(symbol, "%" | "%=")
        && (lhs.known_string_id.is_some() || is_const_string_tag(state, lhs.runtime.tag))
    {
        let value = emit_percent_string_format(state, lhs, rhs)?;
        return push_value(state, unit, value);
    }

    let out = match symbol {
        "+" | "+=" => state
            .builder
            .build_float_add(lhs.runtime.value, rhs.runtime.value, "fadd")
            .map_err(builder_error)?,
        "-" | "-=" => state
            .builder
            .build_float_sub(lhs.runtime.value, rhs.runtime.value, "fsub")
            .map_err(builder_error)?,
        "*" | "*=" => state
            .builder
            .build_float_mul(lhs.runtime.value, rhs.runtime.value, "fmul")
            .map_err(builder_error)?,
        "/" | "/=" => state
            .builder
            .build_float_div(lhs.runtime.value, rhs.runtime.value, "fdiv")
            .map_err(builder_error)?,
        "//" | "//=" => {
            let div = state
                .builder
                .build_float_div(lhs.runtime.value, rhs.runtime.value, "floor_div")
                .map_err(builder_error)?;
            state
                .builder
                .build_call(state.floor_fn, &[div.into()], "floor")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "llvm.floor.f64 returned void".to_owned())?
                .into_float_value()
        }
        "%" | "%=" => {
            let div = state
                .builder
                .build_float_div(lhs.runtime.value, rhs.runtime.value, "mod_div")
                .map_err(builder_error)?;
            let floor = state
                .builder
                .build_call(state.floor_fn, &[div.into()], "mod_floor")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "llvm.floor.f64 returned void".to_owned())?
                .into_float_value();
            let mul = state
                .builder
                .build_float_mul(floor, rhs.runtime.value, "mod_mul")
                .map_err(builder_error)?;
            state
                .builder
                .build_float_sub(lhs.runtime.value, mul, "mod")
                .map_err(builder_error)?
        }
        _ => return Err(format!("binary operator '{symbol}' is not supported")),
    };
    push_number(state, unit, out)
}

fn emit_compare_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let rhs = pop_value(state, unit)?;
    let lhs = pop_value(state, unit)?;
    let pred = match symbol {
        "<" => FloatPredicate::OLT,
        "<=" => FloatPredicate::OLE,
        ">" => FloatPredicate::OGT,
        ">=" => FloatPredicate::OGE,
        "==" => FloatPredicate::OEQ,
        "!=" => FloatPredicate::ONE,
        _ => return Err(format!("compare operator '{symbol}' is not supported")),
    };
    let cmp = state
        .builder
        .build_float_compare(pred, lhs.value, rhs.value, "cmp")
        .map_err(builder_error)?;
    let out = state
        .builder
        .build_unsigned_int_to_float(cmp, state.f64_type, "cmp_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, out)
}

fn emit_runtime_equal<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let tag_eq = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, lhs.tag, rhs.tag, "value_tag_eq")
        .map_err(builder_error)?;
    let value_eq = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, lhs.value, rhs.value, "value_eq")
        .map_err(builder_error)?;
    state
        .builder
        .build_and(tag_eq, value_eq, "runtime_eq")
        .map_err(builder_error)
}

fn emit_counted_loop<'ctx, F>(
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

fn float_to_i32<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_float_to_unsigned_int(value, state.i32_type, name)
        .map_err(builder_error)
}

fn known_or_const_tag(value: StackValueInfo<'_>, expected: u64) -> bool {
    value
        .known_tag
        .or_else(|| value.runtime.tag.get_zero_extended_constant())
        == Some(expected)
}

fn emit_conditional_jump<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let cond = pop_value(state, unit)?;
    let cmp = state
        .builder
        .build_float_compare(
            FloatPredicate::ONE,
            cond.value,
            state.f64_type.const_float(0.0),
            "if_cmp",
        )
        .map_err(builder_error)?;
    let target = jump_target(instruction)?;
    let target_bb = *unit
        .offset_to_block
        .get(&target)
        .ok_or_else(|| error_at(instruction, format!("jump target {target} not found")))?;
    let fallthrough =
        next_bb.ok_or_else(|| error_at(instruction, "conditional jump has no fallthrough"))?;
    let jumps_on_true = instruction.opname.contains("IF_TRUE");
    let (then_bb, else_bb) = if jumps_on_true {
        (target_bb, fallthrough)
    } else {
        (fallthrough, target_bb)
    };
    state
        .builder
        .build_conditional_branch(cmp, then_bb, else_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn push_number<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<(), String> {
    push_value(
        state,
        unit,
        RuntimeValue {
            value,
            tag: tag_const(state, TAG_NUMBER),
        },
    )
}
