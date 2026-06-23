fn emit_build_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "BUILD_STRING missing part count"))?;
    if count == 0 {
        let id = string_id(state, "")?;
        return push_string_id(state, unit, id);
    }

    let mut parts = Vec::with_capacity(count);
    for _ in 0..count {
        parts.push(pop_value_info(state, unit)?);
    }
    parts.reverse();

    let mut result = parts[0];
    for part in parts.into_iter().skip(1) {
        let runtime = emit_string_concat(state, result, part)?;
        result = StackValueInfo {
            known_string_id: const_string_id(state, runtime.value),
            runtime,
            known_tag: runtime.tag.get_zero_extended_constant(),
        };
    }
    push_value(state, unit, result.runtime)
}
