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

    let all_const = parts.iter().all(|part| {
        part.known_string_id
            .or_else(|| const_string_id(state, part.runtime.value))
            .is_some()
    });

    if all_const {
        // Every part is a compile-time constant: fold to a single interned
        // string constant, matching the pre-runtime-string behavior.
        let mut result = parts[0];
        for part in parts.into_iter().skip(1) {
            let runtime = emit_string_concat(state, result, part)?;
            result = StackValueInfo {
                known_string_id: const_string_id(state, runtime.value),
                runtime,
                known_tag: runtime.tag.get_zero_extended_constant(),
            };
        }
        return push_value(state, unit, result.runtime);
    }

    // At least one part is only known at runtime: build the string on the heap.
    let mut iter = parts.into_iter();
    let mut acc = emit_to_string(state, iter.next().expect("count >= 1"))?;
    for part in iter {
        let rendered = emit_to_string(state, part)?;
        acc = emit_runtime_concat(state, acc, rendered)?;
    }
    push_value(state, unit, acc)
}

/// FORMAT_VALUE converts the top of stack to its string form (the `{...}`
/// substitution in an f-string). Format specs (`{x:.2f}`) and explicit
/// conversions (`{x!r}`) are not applied; the value is rendered with `str()`.
fn emit_format_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let flags = instruction.arg.unwrap_or(0);
    if flags & 0x04 != 0 {
        // A format spec string sits above the value; drop it (unsupported).
        let _ = pop_value_info(state, unit)?;
    }
    let value = pop_value_info(state, unit)?;
    let rendered = emit_to_string(state, value)?;
    push_value(state, unit, rendered)
}
