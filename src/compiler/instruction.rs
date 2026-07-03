fn emit_instruction<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    match instruction.opname.as_str() {
        "CACHE" | "EXTENDED_ARG" | "NOP" | "RESUME" | "PUSH_NULL" | "PRECALL" => Ok(()),
        "LOAD_CONST" => {
            if instruction.argval.as_array().is_some() {
                return emit_const_array_list(state, unit, instruction);
            }
            let value = const_runtime_value(state, instruction)?;
            push_value(state, unit, value)
        }
        "LOAD_SMALL_INT" => {
            let value = instruction
                .arg
                .ok_or_else(|| error_at(instruction, "LOAD_SMALL_INT is missing arg"))?;
            push_number(state, unit, state.f64_type.const_float(value as f64))
        }
        "LOAD_NAME" | "LOAD_FAST" | "LOAD_GLOBAL" => emit_load(state, unit, instruction),
        "STORE_NAME" | "STORE_FAST" => {
            let name = extract_name(instruction)
                .ok_or_else(|| error_at(instruction, "unable to resolve store target"))?;
            let value_info = pop_value_info(state, unit)?;
            emit_store_local(state, unit, instruction, &name, value_info)
        }
        "UNARY_NEGATIVE" => {
            let value = pop_value(state, unit)?;
            let out = state
                .builder
                .build_float_neg(value.value, "fneg")
                .map_err(builder_error)?;
            push_number(state, unit, out)
        }
        "BINARY_OP" => emit_binary_op(state, unit, instruction.argrepr.as_str()),
        "BINARY_ADD" => emit_binary_op(state, unit, "+"),
        "INPLACE_ADD" => emit_binary_op(state, unit, "+="),
        "BINARY_SUBTRACT" => emit_binary_op(state, unit, "-"),
        "BINARY_MULTIPLY" => emit_binary_op(state, unit, "*"),
        "INPLACE_MULTIPLY" => emit_binary_op(state, unit, "*="),
        "BINARY_FLOOR_DIVIDE" => emit_binary_op(state, unit, "//"),
        "BINARY_MODULO" => emit_binary_op(state, unit, "%"),
        "COMPARE_OP" => emit_compare_op(state, unit, instruction.argrepr.as_str()),
        "FORMAT_VALUE" => Ok(()),
        "BUILD_STRING" => emit_build_string(state, unit, instruction),
        "BUILD_LIST" => emit_build_list(state, unit, instruction),
        "BUILD_MAP" => emit_build_map(state, unit, instruction),
        "BUILD_CONST_KEY_MAP" => emit_build_const_key_map(state, unit, instruction),
        "LIST_EXTEND" => emit_list_extend(state, unit, instruction),
        "BINARY_SUBSCR" => emit_binary_subscr(state, unit, instruction),
        "STORE_SUBSCR" => emit_store_subscr(state, unit, instruction),
        "LOAD_ATTR" | "LOAD_METHOD" => emit_load_attr(state, unit, instruction),
        "GET_ITER" => emit_get_iter(state, unit, instruction),
        "FOR_ITER" => emit_for_iter(state, unit, instruction, next_bb),
        "END_FOR" => Ok(()),
        "CALL" | "CALL_FUNCTION" | "CALL_METHOD" => emit_call(state, unit, instruction),
        "POP_TOP" => {
            let _ = pop_value(state, unit)?;
            Ok(())
        }
        "POP_JUMP_IF_FALSE"
        | "POP_JUMP_FORWARD_IF_FALSE"
        | "POP_JUMP_BACKWARD_IF_FALSE"
        | "POP_JUMP_IF_TRUE"
        | "POP_JUMP_FORWARD_IF_TRUE"
        | "POP_JUMP_BACKWARD_IF_TRUE" => emit_conditional_jump(state, unit, instruction, next_bb),
        "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" => {
            let target = jump_target(instruction)?;
            let target_bb = *unit
                .offset_to_block
                .get(&target)
                .ok_or_else(|| error_at(instruction, format!("jump target {target} not found")))?;
            state
                .builder
                .build_unconditional_branch(target_bb)
                .map_err(builder_error)?;
            Ok(())
        }
        "MAKE_FUNCTION" => {
            let _ = pop_value(state, unit)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "RETURN_VALUE" => {
            let ret = pop_value(state, unit)?;
            emit_unit_return(state, unit, ret.value)?;
            Ok(())
        }
        "RETURN_CONST" => {
            let ret = const_runtime_value(state, instruction).unwrap_or_else(|_| RuntimeValue {
                value: state.f64_type.const_float(0.0),
                tag: tag_const(state, TAG_NUMBER),
            });
            emit_unit_return(state, unit, ret.value)?;
            Ok(())
        }
        _ => Err(error_at(
            instruction,
            "opcode is not supported by native lowering",
        )),
    }
}
