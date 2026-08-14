use super::*;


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

