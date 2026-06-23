fn validate_supported_unit(unit: &CodeUnit) -> Result<(), String> {
    for instruction in &unit.instructions {
        if !is_supported_opcode(&instruction.opname) {
            return Err(error_at(
                instruction,
                "opcode is not supported by native lowering",
            ));
        }
        if instruction.opname == "LOAD_CONST" {
            validate_const(instruction)?;
        }
    }
    Ok(())
}

fn validate_const(instruction: &PyInstruction) -> Result<(), String> {
    match &instruction.argval {
        JsonValue::String(_) => Ok(()),
        JsonValue::Array(values) => values
            .iter()
            .try_for_each(|value| validate_json_const(instruction, value)),
        _ => const_number(instruction).map(|_| ()),
    }
}

fn validate_json_const(instruction: &PyInstruction, value: &JsonValue) -> Result<(), String> {
    match value {
        JsonValue::String(_) | JsonValue::Number(_) | JsonValue::Bool(_) | JsonValue::Null => {
            Ok(())
        }
        _ => Err(error_at(instruction, "constant type is not supported")),
    }
}

fn const_number(instruction: &PyInstruction) -> Result<f64, String> {
    match &instruction.argval {
        JsonValue::Number(number) => number
            .as_f64()
            .ok_or_else(|| error_at(instruction, "numeric constant is not supported")),
        JsonValue::Bool(value) => Ok(if *value { 1.0 } else { 0.0 }),
        JsonValue::Null => Ok(0.0),
        JsonValue::String(value) if value.starts_with("<code object ") => Ok(0.0),
        JsonValue::String(_) => Err(error_at(instruction, "internal error: expected string ID")),
        _ => Err(error_at(instruction, "constant type is not supported")),
    }
}

fn const_runtime_value<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
) -> Result<RuntimeValue<'ctx>, String> {
    if let JsonValue::String(value) = &instruction.argval {
        if !value.starts_with("<code object ") {
            let id = *state.string_ids.get(value).ok_or_else(|| {
                error_at(instruction, "string constant missing from string table")
            })?;
            return Ok(RuntimeValue {
                value: state.f64_type.const_float(id as f64),
                tag: tag_const(state, TAG_STRING),
            });
        }
    }

    Ok(RuntimeValue {
        value: state.f64_type.const_float(const_number(instruction)?),
        tag: tag_const(state, const_tag(instruction)),
    })
}

fn const_array_values<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
) -> Result<Vec<RuntimeValue<'ctx>>, String> {
    let values = instruction
        .argval
        .as_array()
        .ok_or_else(|| error_at(instruction, "LIST_EXTEND source constant is not an array"))?;
    values
        .iter()
        .map(|value| const_json_runtime_value(state, instruction, value))
        .collect()
}

fn const_json_runtime_value<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    value: &JsonValue,
) -> Result<RuntimeValue<'ctx>, String> {
    match value {
        JsonValue::Number(number) => Ok(RuntimeValue {
            value: state.f64_type.const_float(
                number
                    .as_f64()
                    .ok_or_else(|| error_at(instruction, "numeric list constant is not supported"))?,
            ),
            tag: tag_const(state, TAG_NUMBER),
        }),
        JsonValue::Bool(value) => Ok(RuntimeValue {
            value: state
                .f64_type
                .const_float(if *value { 1.0 } else { 0.0 }),
            tag: tag_const(state, TAG_BOOL),
        }),
        JsonValue::Null => Ok(RuntimeValue {
            value: state.f64_type.const_float(0.0),
            tag: tag_const(state, TAG_NUMBER),
        }),
        JsonValue::String(text) => {
            let id = *state
                .string_ids
                .get(text)
                .ok_or_else(|| error_at(instruction, "string list constant missing from string table"))?;
            Ok(RuntimeValue {
                value: state.f64_type.const_float(id as f64),
                tag: tag_const(state, TAG_STRING),
            })
        }
        JsonValue::Array(_) | JsonValue::Object(_) => Err(error_at(
            instruction,
            "nested constant list extension is not supported",
        )),
    }
}

fn const_tag(instruction: &PyInstruction) -> u64 {
    match instruction.argval {
        JsonValue::Bool(_) => TAG_BOOL,
        JsonValue::String(ref value) if !value.starts_with("<code object ") => TAG_STRING,
        _ => TAG_NUMBER,
    }
}

fn tag_const<'ctx>(state: &CompilerState<'ctx>, tag: u64) -> IntValue<'ctx> {
    state.i32_type.const_int(tag, false)
}

fn infer_function_return_tags(units: &[CodeUnit]) -> HashMap<String, u64> {
    let mut tags = HashMap::new();
    for unit in units.iter().filter(|unit| unit.name != "<module>") {
        let tag = infer_unit_return_tag(unit);
        tags.insert(unit.name.clone(), tag);
    }
    tags
}

fn infer_unit_return_tag(unit: &CodeUnit) -> u64 {
    for (index, instruction) in unit.instructions.iter().enumerate() {
        match instruction.opname.as_str() {
            "RETURN_CONST" => return const_tag(instruction),
            "RETURN_VALUE" => {
                if index > 0 && matches!(unit.instructions[index - 1].opname.as_str(), "COMPARE_OP")
                {
                    return TAG_BOOL;
                }
            }
            _ => {}
        }
    }
    TAG_NUMBER
}

fn collect_variable_names(unit: &CodeUnit) -> BTreeSet<String> {
    let mut vars = BTreeSet::new();
    for instruction in &unit.instructions {
        if matches!(
            instruction.opname.as_str(),
            "LOAD_NAME" | "STORE_NAME" | "LOAD_FAST" | "STORE_FAST" | "LOAD_GLOBAL"
        ) {
            if let Some(name) = extract_name(instruction) {
                if !matches!(
                    name.as_str(),
                    "print"
                        | "range"
                        | "len"
                        | "sum"
                        | "min"
                        | "max"
                        | "abs"
                        | "int"
                        | "float"
                        | "str"
                        | "list"
                        | "reversed"
                        | "exit"
                        | "quit"
                ) && !name.is_empty()
                {
                    vars.insert(name);
                }
            }
        }
    }
    vars
}

fn collect_fast_index_names(unit: &CodeUnit) -> BTreeMap<usize, String> {
    unit.varnames
        .iter()
        .enumerate()
        .map(|(index, name)| (index, name.clone()))
        .collect()
}

fn collect_string_constants(units: &[CodeUnit]) -> (HashMap<String, usize>, Vec<String>) {
    let mut ids = HashMap::new();
    let mut values = Vec::new();
    for unit in units {
        collect_unit_string_constants(unit, &mut ids, &mut values);
    }
    (ids, values)
}

fn collect_unit_string_constants(
    unit: &CodeUnit,
    ids: &mut HashMap<String, usize>,
    values: &mut Vec<String>,
) {
    let mut stack: Vec<Option<String>> = Vec::new();
    let mut locals: HashMap<String, Option<String>> = HashMap::new();
    for instruction in &unit.instructions {
        match instruction.opname.as_str() {
            "LOAD_CONST" => {
                if let JsonValue::String(value) = &instruction.argval {
                    if value.starts_with("<code object ") {
                        stack.push(None);
                    } else {
                        intern_string(ids, values, value);
                        stack.push(Some(value.clone()));
                    }
                } else {
                    stack.push(None);
                }
            }
            "LOAD_NAME" | "LOAD_FAST" | "LOAD_GLOBAL" => {
                let value = extract_name(instruction)
                    .and_then(|name| locals.get(&name).cloned())
                    .flatten();
                stack.push(value);
            }
            "FORMAT_VALUE" => {}
            "BUILD_STRING" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let mut parts = Vec::new();
                for _ in 0..count {
                    parts.push(stack.pop().flatten());
                }
                parts.reverse();
                if parts.iter().all(Option::is_some) {
                    let rendered = parts.into_iter().flatten().collect::<String>();
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_OP" if instruction.argrepr == "+" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = format!("{lhs}{rhs}");
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_OP" if instruction.argrepr == "%" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = lhs.replace("%s", &rhs);
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "LOAD_ATTR" => {}
            "CALL" | "CALL_FUNCTION" => {
                let argc = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let mut args = Vec::new();
                for _ in 0..argc {
                    args.push(stack.pop().flatten());
                }
                args.reverse();
                let template = stack.pop().flatten();
                if let (Some(template), Some(Some(arg))) = (template, args.first()) {
                    let rendered = template.replacen("{}", arg, 1);
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "STORE_NAME" | "STORE_FAST" => {
                let value = stack.pop().flatten();
                if let Some(name) = extract_name(instruction) {
                    locals.insert(name, value);
                }
            }
            "POP_TOP" => {
                let _ = stack.pop();
            }
            _ => {}
        }
    }
}

fn intern_string(ids: &mut HashMap<String, usize>, values: &mut Vec<String>, value: &str) -> usize {
    if let Some(id) = ids.get(value) {
        return *id;
    }
    let id = values.len();
    ids.insert(value.to_owned(), id);
    values.push(value.to_owned());
    id
}

fn build_cfg_leaders(instructions: &[PyInstruction]) -> BTreeSet<usize> {
    let mut leaders = BTreeSet::new();
    if let Some(first) = instructions.first() {
        leaders.insert(first.offset);
    }

    for (index, instruction) in instructions.iter().enumerate() {
        if (is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || instruction.opname == "FOR_ITER")
            && jump_target(instruction).is_ok()
        {
            if let Ok(target) = jump_target(instruction) {
                leaders.insert(target);
            }
        }

        if is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || instruction.opname == "FOR_ITER"
            || instruction.opname == "RETURN_VALUE"
            || instruction.opname == "RETURN_CONST"
        {
            if let Some(next) = instructions.get(index + 1) {
                leaders.insert(next.offset);
            }
        }
    }
    leaders
}

fn collect_get_iter_successors(instructions: &[PyInstruction]) -> HashMap<usize, usize> {
    let mut out = HashMap::new();
    for (index, instruction) in instructions.iter().enumerate() {
        if instruction.opname == "GET_ITER" {
            if let Some(next) = instructions[index + 1..]
                .iter()
                .find(|candidate| candidate.opname == "FOR_ITER")
            {
                out.insert(instruction.offset, next.offset);
            }
        }
    }
    out
}

fn split_blocks(
    instructions: &[PyInstruction],
    leaders: &BTreeSet<usize>,
) -> Vec<Vec<PyInstruction>> {
    let mut blocks = Vec::new();
    let mut current = Vec::new();
    for (index, instruction) in instructions.iter().enumerate() {
        if index > 0 && leaders.contains(&instruction.offset) && !current.is_empty() {
            blocks.push(current);
            current = Vec::new();
        }
        current.push(instruction.clone());
    }
    if !current.is_empty() {
        blocks.push(current);
    }
    blocks
}

fn extract_name(instruction: &PyInstruction) -> Option<String> {
    if let Some(name) = instruction.argval.as_str() {
        if let Some(name) = parse_code_object_name(name) {
            return Some(name);
        }
        return Some(normalize_symbol_name(name));
    }

    let argrepr = instruction.argrepr.trim();
    if !argrepr.is_empty() {
        return Some(normalize_symbol_name(argrepr));
    }
    None
}

fn parse_code_object_name(code_repr: &str) -> Option<String> {
    let trimmed = code_repr.trim();
    let prefix = "<code object ";
    let rest = trimmed.strip_prefix(prefix)?;
    let end = rest.find(" at ")?;
    let name = &rest[..end];
    (!name.is_empty()).then(|| name.to_owned())
}

fn normalize_symbol_name(name: &str) -> String {
    let mut out = name.trim().to_owned();
    if let Some(name) = out.strip_prefix("NULL + ") {
        out = name.trim().to_owned();
    }
    if let Some(name) = out.strip_prefix("NULL|self + ") {
        out = name.trim().to_owned();
    }
    out
}

fn sanitize_ident(name: &str) -> String {
    let mut out = String::with_capacity(name.len());
    for ch in name.chars() {
        if ch.is_ascii_alphanumeric() || ch == '_' {
            out.push(ch);
        } else {
            out.push('_');
        }
    }
    if out.is_empty() {
        "unnamed".to_owned()
    } else if out.as_bytes()[0].is_ascii_digit() {
        format!("v_{out}")
    } else {
        out
    }
}

fn jump_target(instruction: &PyInstruction) -> Result<usize, String> {
    if let Some(target) = instruction.argval.as_u64() {
        return usize::try_from(target)
            .map_err(|_| error_at(instruction, "jump target is out of range"));
    }
    instruction
        .argrepr
        .split_whitespace()
        .last()
        .and_then(|value| value.parse::<usize>().ok())
        .ok_or_else(|| error_at(instruction, "unable to resolve jump target"))
}

fn is_conditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
    )
}

fn is_unconditional_jump(opname: &str) -> bool {
    matches!(opname, "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE")
}

fn is_supported_opcode(opname: &str) -> bool {
    matches!(
        opname,
        "CACHE"
            | "EXTENDED_ARG"
            | "NOP"
            | "RESUME"
            | "PUSH_NULL"
            | "LOAD_SMALL_INT"
            | "LOAD_CONST"
            | "LOAD_FAST"
            | "LOAD_NAME"
            | "LOAD_GLOBAL"
            | "STORE_FAST"
            | "STORE_NAME"
            | "UNARY_NEGATIVE"
            | "BINARY_OP"
            | "BINARY_ADD"
            | "BINARY_SUBTRACT"
            | "BINARY_MULTIPLY"
            | "BINARY_FLOOR_DIVIDE"
            | "BINARY_MODULO"
            | "COMPARE_OP"
            | "FORMAT_VALUE"
            | "BUILD_STRING"
            | "BUILD_LIST"
            | "BUILD_MAP"
            | "BUILD_CONST_KEY_MAP"
            | "LIST_EXTEND"
            | "BINARY_SUBSCR"
            | "STORE_SUBSCR"
            | "LOAD_ATTR"
            | "GET_ITER"
            | "FOR_ITER"
            | "END_FOR"
            | "PRECALL"
            | "MAKE_FUNCTION"
            | "CALL"
            | "CALL_FUNCTION"
            | "POP_TOP"
            | "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
            | "JUMP_FORWARD"
            | "JUMP_BACKWARD"
            | "JUMP_ABSOLUTE"
            | "RETURN_VALUE"
            | "RETURN_CONST"
    )
}

fn block_has_terminator(state: &CompilerState<'_>) -> bool {
    state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_terminator())
        .is_some()
}

fn error_at(instruction: &PyInstruction, message: impl AsRef<str>) -> String {
    format!(
        "offset {} ({}): {}",
        instruction.offset,
        instruction.opname,
        message.as_ref()
    )
}

fn builder_error(err: BuilderError) -> String {
    format!("LLVM builder error: {err}")
}
