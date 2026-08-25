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
    //
    // The fold's *intermediates* are freed here, and nowhere else could free
    // them: `f"a{i}b"` is three parts and two concatenations, and only the
    // second result is the instruction's `dst`, so only that one has a ValueId
    // for the escape analysis to reach and a region to track. The first
    // concatenation's row and buffer had no name at all and leaked -- 36 B/iter
    // for an f-string in a loop inside a function, which is the shape most real
    // code allocates in.
    //
    // Only the values *this fold* built are released. The initial `acc` and
    // every `rendered` part are somebody else's -- a constant, or a value with
    // its own ValueId that the region may already track -- and releasing one of
    // those twice would hand back a row a later `pyib_region_exit` still names.
    let mut iter = parts.into_iter();
    let mut acc = emit_to_string(state, iter.next().expect("non-empty"))?;
    let mut acc_is_intermediate = false;
    for part in iter {
        let rendered = emit_to_string(state, part)?;
        let joined = emit_runtime_concat(state, acc, rendered)?;
        if acc_is_intermediate {
            state
                .builder
                .build_call(
                    state.rt.get("pyib_release_value"),
                    &[
                        acc.payload().into(),
                        state.i32_type.const_int(TAG_STRING, false).into(),
                    ],
                    "",
                )
                .map_err(builder_error)?;
        }
        acc = joined;
        acc_is_intermediate = true;
    }
    Ok(acc)
}

