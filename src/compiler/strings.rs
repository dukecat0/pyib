use super::*;

pub(crate) fn emit_build_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "BUILD_STRING missing part count"))?;

    let mut parts = Vec::with_capacity(count);
    for _ in 0..count {
        parts.push(pop_value_info(state, unit)?);
    }
    parts.reverse();

    let joined = emit_string_parts(state, parts)?;
    push_value(state, unit, joined)
}

/// Concatenate the parts of an f-string, left to right.
///
/// Split out from `emit_build_string` because the IR path arrives with the parts
/// in hand rather than on the operand stack, and the constant fold below is
/// exactly the sort of rule that would drift if the two paths each had their
/// own: which combinations may fold is decided by what was interned before the
/// string table froze, and getting that wrong is a compile error on one path and
/// a silently different string on the other.
pub(crate) fn emit_string_parts<'ctx>(
    state: &mut CompilerState<'ctx>,
    parts: Vec<StackValueInfo<'ctx>>,
) -> Result<RuntimeValue<'ctx>, String> {
    if parts.is_empty() {
        let id = string_id(state, "")?;
        return runtime_string_value(state, id);
    }

    let const_ids = parts
        .iter()
        .map(|part| {
            part.known_string_id
                .or_else(|| const_string_id(state, part.runtime.payload()))
        })
        .collect::<Option<Vec<_>>>();

    if let Some(ids) = const_ids {
        // Every part is a compile-time constant, so the result can be folded to
        // a single constant -- but only if that exact combination was interned
        // up front (see `interned_fold_id`). Otherwise fall through to the heap
        // path, which needs no new compile-time constant.
        let combined = ids
            .iter()
            .map(|id| state.string_values[*id].as_str())
            .collect::<String>();
        if let Some(id) = interned_fold_id(state, &combined) {
            return runtime_string_value(state, id);
        }
    }

    // At least one part is only known at runtime: build the string on the heap.
    let mut iter = parts.into_iter();
    let mut acc = emit_to_string(state, iter.next().expect("non-empty"))?;
    for part in iter {
        let rendered = emit_to_string(state, part)?;
        acc = emit_runtime_concat(state, acc, rendered)?;
    }
    Ok(acc)
}

/// FORMAT_VALUE converts the top of stack to its string form (the `{...}`
/// substitution in an f-string). Format specs (`{x:.2f}`) and explicit
/// conversions (`{x!r}`) are not applied; the value is rendered with `str()`.
pub(crate) fn emit_format_value<'ctx>(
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
