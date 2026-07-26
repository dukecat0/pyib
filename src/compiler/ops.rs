use super::*;

pub(crate) fn known_tag_of(info: StackValueInfo<'_>) -> Option<u64> {
    info.known_tag
        .or_else(|| info.runtime.tag.get_zero_extended_constant())
}

/// `+` when neither operand's tag is known until runtime: concatenate if either
/// side is a string, otherwise add. Mirrors the compile-time split above.
pub(crate) fn emit_dynamic_add<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while adding values".to_owned())?;
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "add_result")
        .map_err(builder_error)?;
    let result_tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "add_result_tag")
        .map_err(builder_error)?;
    let concat_bb = state.context.append_basic_block(function, "add_concat");
    let numeric_bb = state.context.append_basic_block(function, "add_numeric");
    let after_bb = state.context.append_basic_block(function, "add_after");

    let string_tag = tag_const(state, TAG_STRING);
    let lhs_is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag,
            string_tag,
            "add_lhs_is_string",
        )
        .map_err(builder_error)?;
    let rhs_is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            rhs.tag,
            string_tag,
            "add_rhs_is_string",
        )
        .map_err(builder_error)?;
    let either = state
        .builder
        .build_or(lhs_is_string, rhs_is_string, "add_either_string")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(either, concat_bb, numeric_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(concat_bb);
    let concatenated = emit_runtime_concat(state, lhs, rhs)?;
    state
        .builder
        .build_store(result_ptr, concatenated.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_tag_ptr, concatenated.tag)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(numeric_bb);
    let sum = state
        .builder
        .build_float_add(lhs.value, rhs.value, "add_numeric_sum")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, sum)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_tag_ptr, tag_const(state, TAG_NUMBER))
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue {
        value: state
            .builder
            .build_load(state.f64_type, result_ptr, "add_result_load")
            .map_err(builder_error)?
            .into_float_value(),
        tag: state
            .builder
            .build_load(state.i32_type, result_tag_ptr, "add_result_tag_load")
            .map_err(builder_error)?
            .into_int_value(),
    })
}

pub(crate) fn emit_binary_op<'ctx>(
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

    // Neither tag is known at compile time, so `+` could be either numeric
    // addition or concatenation -- decide at runtime. Without this, `a + b` on
    // two function parameters always took the numeric path and silently added
    // string *ids* together.
    if matches!(symbol, "+" | "+=")
        && known_tag_of(lhs).is_none()
        && known_tag_of(rhs).is_none()
    {
        let value = emit_dynamic_add(state, lhs.runtime, rhs.runtime)?;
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

pub(crate) fn emit_compare_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let rhs_info = pop_value_info(state, unit)?;
    let lhs_info = pop_value_info(state, unit)?;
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

    // Ordering two strings compares text, not table ids. Ids follow interning
    // order, which has nothing to do with sort order, so a payload compare
    // silently produces the wrong answer (`"zebra" < "apple"` would be true
    // whenever "zebra" happens to be interned first).
    let known = |info: StackValueInfo<'ctx>| {
        info.known_tag
            .or_else(|| info.runtime.tag.get_zero_extended_constant())
    };
    let cmp = match (known(lhs_info), known(rhs_info)) {
        (Some(TAG_STRING), Some(TAG_STRING)) => {
            return emit_string_ordering(state, unit, symbol, lhs, rhs);
        }
        // Neither side can be a string: the payload compare is exact.
        (Some(left), Some(right)) if left != TAG_STRING && right != TAG_STRING => state
            .builder
            .build_float_compare(pred, lhs.value, rhs.value, "cmp")
            .map_err(builder_error)?,
        // A tag is only known at runtime, so decide there.
        _ => emit_dynamic_ordering(state, symbol, pred, lhs, rhs)?,
    };
    let out = state
        .builder
        .build_unsigned_int_to_float(cmp, state.f64_type, "cmp_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, out)
}

/// `is` / `is not`. Identity here is "same tag and same payload", which is not
/// the same test as `==`: strings compare by *id* rather than content, so a
/// runtime-built `"ab" + "c"` is not `"abc"` -- matching CPython, which only
/// interns literals. `None is None`, `True is True`, and container identity all
/// come out right. It diverges from CPython for `1 is 1.0` (CPython: false,
/// distinct objects; here: true, since both are TAG_NUMBER 1.0), which only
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
        .build_int_compare(inkwell::IntPredicate::EQ, lhs.tag, rhs.tag, "is_tag_eq")
        .map_err(builder_error)?;
    let value_eq = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, lhs.value, rhs.value, "is_value_eq")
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

/// `POP_JUMP_IF_NONE` / `POP_JUMP_IF_NOT_NONE`. Branches on the *tag*, not the
/// payload -- `None` and the number 0 share a payload of 0.0 and are only told
/// apart by TAG_NONE.
pub(crate) fn emit_none_jump<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let value = pop_value(state, unit)?;
    let is_none = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_NONE),
            "jump_is_none",
        )
        .map_err(builder_error)?;
    let target = jump_target(instruction)?;
    let target_bb = *unit
        .offset_to_block
        .get(&target)
        .ok_or_else(|| error_at(instruction, format!("jump target {target} not found")))?;
    let fallthrough =
        next_bb.ok_or_else(|| error_at(instruction, "conditional jump has no fallthrough"))?;
    let (then_bb, else_bb) = if instruction.opname == "POP_JUMP_IF_NONE" {
        (target_bb, fallthrough)
    } else {
        (fallthrough, target_bb)
    };
    state
        .builder
        .build_conditional_branch(is_none, then_bb, else_bb)
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn string_order_predicate(symbol: &str) -> inkwell::IntPredicate {
    match symbol {
        "<" => inkwell::IntPredicate::SLT,
        "<=" => inkwell::IntPredicate::SLE,
        ">" => inkwell::IntPredicate::SGT,
        _ => inkwell::IntPredicate::SGE,
    }
}

/// `i1` for `lhs <op> rhs` where both are known to be strings.
pub(crate) fn emit_string_order_bit<'ctx>(
    state: &CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let ordering = state
        .builder
        .build_call(
            state.string_cmp_fn,
            &[lhs.value.into(), rhs.value.into()],
            "string_cmp",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_string_cmp returned void".to_owned())?
        .into_int_value();
    state
        .builder
        .build_int_compare(
            string_order_predicate(symbol),
            ordering,
            state.i32_type.const_zero(),
            "string_order",
        )
        .map_err(builder_error)
}

pub(crate) fn emit_string_ordering<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let bit = emit_string_order_bit(state, symbol, lhs, rhs)?;
    let out = state
        .builder
        .build_unsigned_int_to_float(bit, state.f64_type, "string_order_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, out)
}

/// Ordering when at least one tag is only known at runtime: take the string
/// path when both turn out to be strings, otherwise compare payloads.
pub(crate) fn emit_dynamic_ordering<'ctx>(
    state: &CompilerState<'ctx>,
    symbol: &str,
    pred: FloatPredicate,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while ordering values".to_owned())?;
    let result_ptr = state
        .builder
        .build_alloca(state.context.bool_type(), "order_result")
        .map_err(builder_error)?;
    let string_bb = state.context.append_basic_block(function, "order_string");
    let payload_bb = state.context.append_basic_block(function, "order_payload");
    let after_bb = state.context.append_basic_block(function, "order_after");

    let string_tag = tag_const(state, TAG_STRING);
    let lhs_is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag,
            string_tag,
            "order_lhs_is_string",
        )
        .map_err(builder_error)?;
    let rhs_is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            rhs.tag,
            string_tag,
            "order_rhs_is_string",
        )
        .map_err(builder_error)?;
    let both = state
        .builder
        .build_and(lhs_is_string, rhs_is_string, "order_both_strings")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(both, string_bb, payload_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    let string_bit = emit_string_order_bit(state, symbol, lhs, rhs)?;
    state
        .builder
        .build_store(result_ptr, string_bit)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(payload_bb);
    let payload_bit = state
        .builder
        .build_float_compare(pred, lhs.value, rhs.value, "order_payload_cmp")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, payload_bit)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(state
        .builder
        .build_load(state.context.bool_type(), result_ptr, "order_result_load")
        .map_err(builder_error)?
        .into_int_value())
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

    let membership = match container
        .known_tag
        .or_else(|| container.runtime.tag.get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err(error_at(instruction, "'in' on non-dict value"));
            }
            emit_dict_contains(state, unit, container.runtime, needle)?
        }
        Some(TAG_LIST) | Some(TAG_TUPLE) => {
            if !state.uses_list {
                return Err(error_at(instruction, "'in' on non-sequence value"));
            }
            emit_sequence_contains(state, unit, container.runtime, needle)?
        }
        Some(other) => {
            return Err(error_at(
                instruction,
                format!("'in' is only supported for lists, tuples, and dicts (tag {other})"),
            ));
        }
        None => emit_contains_dynamic(state, unit, instruction, container.runtime, needle)?,
    };

    let result_bit = if negate {
        state
            .builder
            .build_not(membership, "not_in")
            .map_err(builder_error)?
    } else {
        membership
    };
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
    let id = float_to_i32(state, dict.value, "dict_contains_id")?;
    let len = emit_dict_length(state, unit, dict)?;
    let found = emit_dict_find_index(state, unit, id, len, key)?;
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
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    container: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let result_ptr = state
        .builder
        .build_alloca(state.i32_type, "contains_result")
        .map_err(builder_error)?;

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

    if state.uses_dict && state.uses_list {
        let current_block = state
            .builder
            .get_insert_block()
            .ok_or_else(|| error_at(instruction, "missing current block for CONTAINS_OP"))?;
        let function = current_block
            .get_parent()
            .ok_or_else(|| error_at(instruction, "missing current function for CONTAINS_OP"))?;
        let dict_bb = state.context.append_basic_block(function, "contains_dict");
        let seq_bb = state.context.append_basic_block(function, "contains_seq");
        let after_bb = state.context.append_basic_block(function, "contains_after");
        let is_dict = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                container.tag,
                tag_const(state, TAG_DICT),
                "contains_is_dict",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(is_dict, dict_bb, seq_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(dict_bb);
        let dict_bit = emit_dict_contains(state, unit, container, needle)?;
        store_bit(state, dict_bit)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(seq_bb);
        let seq_bit = emit_sequence_contains(state, unit, container, needle)?;
        store_bit(state, seq_bit)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(after_bb);
    } else if state.uses_dict {
        let dict_bit = emit_dict_contains(state, unit, container, needle)?;
        store_bit(state, dict_bit)?;
    } else if state.uses_list {
        let seq_bit = emit_sequence_contains(state, unit, container, needle)?;
        store_bit(state, seq_bit)?;
    } else {
        return Err(error_at(
            instruction,
            "'in' requires a list, tuple, or dict operand",
        ));
    }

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

/// Numbers and bools compare across tags (`True == 1` is true in Python), so
/// they are folded into one class before tags are compared.
pub(crate) fn emit_is_numeric_tag<'ctx>(
    state: &CompilerState<'ctx>,
    tag: IntValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let is_number = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            tag,
            tag_const(state, TAG_NUMBER),
            &format!("{name}_is_number"),
        )
        .map_err(builder_error)?;
    let is_bool = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            tag,
            tag_const(state, TAG_BOOL),
            &format!("{name}_is_bool"),
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_or(is_number, is_bool, &format!("{name}_is_numeric"))
        .map_err(builder_error)
}

/// Value equality with Python's tag rules. Shared by `==`/`!=`, `in`,
/// `.count()`, `.index()`, and dict key lookup so they all agree.
///
/// * numbers and bools compare by value, across tags
/// * strings compare by *content* (ids are not canonical -- see `pyib_string_eq`)
/// * everything else requires matching tags, then compares the payload, which
///   for containers is an id and therefore means identity, not deep equality
/// * mismatched tags are unequal, so `None == 0` is false even though `None`
///   carries a payload of 0.0
pub(crate) fn emit_runtime_equal<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let lhs_tag = lhs.tag.get_zero_extended_constant();
    let rhs_tag = rhs.tag.get_zero_extended_constant();
    let value_eq = || {
        state
            .builder
            .build_float_compare(FloatPredicate::OEQ, lhs.value, rhs.value, "value_eq")
            .map_err(builder_error)
    };

    // Both tags known at compile time: pick the one rule that applies.
    if let (Some(left), Some(right)) = (lhs_tag, rhs_tag) {
        let numeric = |tag| tag == TAG_NUMBER || tag == TAG_BOOL;
        if numeric(left) && numeric(right) {
            return value_eq();
        }
        if left != right {
            return Ok(state.context.bool_type().const_zero());
        }
        if left == TAG_STRING || left == TAG_PATH {
            return emit_string_eq_call(state, lhs.value, rhs.value);
        }
        return value_eq();
    }

    // At least one tag is only known at runtime: dispatch.
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while comparing values".to_owned())?;
    let result_ptr = state
        .builder
        .build_alloca(state.context.bool_type(), "eq_result")
        .map_err(builder_error)?;
    let numeric_bb = state.context.append_basic_block(function, "eq_numeric");
    let tagged_bb = state.context.append_basic_block(function, "eq_same_tag");
    let string_bb = state.context.append_basic_block(function, "eq_string");
    let payload_bb = state.context.append_basic_block(function, "eq_payload");
    let false_bb = state.context.append_basic_block(function, "eq_false");
    let after_bb = state.context.append_basic_block(function, "eq_after");

    let lhs_numeric = emit_is_numeric_tag(state, lhs.tag, "eq_lhs")?;
    let rhs_numeric = emit_is_numeric_tag(state, rhs.tag, "eq_rhs")?;
    let both_numeric = state
        .builder
        .build_and(lhs_numeric, rhs_numeric, "eq_both_numeric")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(both_numeric, numeric_bb, tagged_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(numeric_bb);
    let numeric_eq = value_eq()?;
    state
        .builder
        .build_store(result_ptr, numeric_eq)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(tagged_bb);
    let tag_eq = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, lhs.tag, rhs.tag, "eq_tag_eq")
        .map_err(builder_error)?;
    let tag_match_bb = state.context.append_basic_block(function, "eq_tag_match");
    state
        .builder
        .build_conditional_branch(tag_eq, tag_match_bb, false_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(tag_match_bb);
    // Both tags are equal here, so testing one is enough. Paths compare by
    // text like strings; their payload is a string id.
    let eq_is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag,
            tag_const(state, TAG_STRING),
            "eq_is_string",
        )
        .map_err(builder_error)?;
    let eq_is_path = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag,
            tag_const(state, TAG_PATH),
            "eq_is_path",
        )
        .map_err(builder_error)?;
    let is_string = state
        .builder
        .build_or(eq_is_string, eq_is_path, "eq_texty")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, string_bb, payload_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    let content_eq = emit_string_eq_call(state, lhs.value, rhs.value)?;
    state
        .builder
        .build_store(result_ptr, content_eq)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(payload_bb);
    let payload_eq = value_eq()?;
    state
        .builder
        .build_store(result_ptr, payload_eq)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(false_bb);
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(state
        .builder
        .build_load(state.context.bool_type(), result_ptr, "eq_result_load")
        .map_err(builder_error)?
        .into_int_value())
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

pub(crate) fn emit_counted_loop_reverse<'ctx, F>(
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
        .ok_or_else(|| format!("missing current block before {name} reverse loop"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| format!("missing current function before {name} reverse loop"))?;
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
        .build_int_compare(inkwell::IntPredicate::SGE, index, end, &format!("{name}_keep_going"))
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
            .build_int_sub(current, state.i32_type.const_int(1, false), &format!("{name}_next"))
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

pub(crate) fn known_or_const_tag(value: StackValueInfo<'_>, expected: u64) -> bool {
    value
        .known_tag
        .or_else(|| value.runtime.tag.get_zero_extended_constant())
        == Some(expected)
}

/// `i1` for the payload being a nonzero number -- truthiness for TAG_NUMBER and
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
        .or_else(|| value.runtime.tag.get_zero_extended_constant());

    if let Some(tag) = known {
        return match tag {
            TAG_NONE => Ok(bool_type.const_zero()),
            TAG_NUMBER | TAG_BOOL => emit_payload_nonzero(state, value.runtime.value),
            TAG_STRING | TAG_PATH => {
                // A constant string's emptiness is known here, so `if "":` folds
                // away rather than reaching the heap table.
                if let Some(id) = value
                    .known_string_id
                    .or_else(|| const_string_id(state, value.runtime.value))
                {
                    let empty = state.string_values[id].is_empty();
                    return Ok(bool_type.const_int(u64::from(!empty), false));
                }
                let id = float_to_i32(state, value.runtime.value, "truthy_string_id")?;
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
            TAG_LIST | TAG_TUPLE if state.uses_list => {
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
    let result_ptr = state
        .builder
        .build_alloca(bool_type, "truthy_result")
        .map_err(builder_error)?;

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

    let tag = value.runtime.tag;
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
    let (number_bb, rest_bb) = next_check(state, &[TAG_NUMBER, TAG_BOOL], "number")?;
    state.builder.position_at_end(number_bb);
    let payload = emit_payload_nonzero(state, value.runtime.value)?;
    store_and_join!(state, payload);

    state.builder.position_at_end(rest_bb);
    let (string_bb, mut rest_bb) = next_check(state, &[TAG_STRING, TAG_PATH], "string")?;
    state.builder.position_at_end(string_bb);
    let id = float_to_i32(state, value.runtime.value, "truthy_dyn_string_id")?;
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

    if state.uses_list {
        state.builder.position_at_end(rest_bb);
        let (list_bb, miss_bb) = next_check(state, &[TAG_LIST, TAG_TUPLE], "list")?;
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

pub(crate) fn emit_conditional_jump<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let cond = pop_value_info(state, unit)?;
    let cmp = emit_truthy(state, unit, cond)?;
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

pub(crate) fn push_number<'ctx>(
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
