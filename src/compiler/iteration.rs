use super::*;


/// Replace `end` with a length read out of one table, on a branch guarded by
/// the iterable carrying one of `tags`.
///
/// A *branch*, never a select, and that is the whole point of this function.
/// Every one of these lengths is read by indexing a table with the iterable's
/// payload, and the payload is only an index into that table when the tag says
/// so. A select computes both sides, so the read happens whatever the tag is,
/// and there are two ways that faults:
///
///   * the payload is not an id for the table the arm indexes. A range's
///     payload names a row in the *range* table, so indexing the list table
///     with it reads the range's row as a list id, and vice versa.
///   * the table was never allocated. `uses_dict` means the program *could*
///     build a dict, not that it did -- an instance stores its attributes in
///     one, so defining a class sets the flag, and a class that is never
///     instantiated leaves the table a null pointer. Iterating a plain list in
///     such a program then loaded the dict length from null and segfaulted.
///
/// Both read a value the program immediately discards, which is what made the
/// select look free. The string arm was already a branch for the first reason;
/// the second is why the list and dict arms are now branches too.
///
/// `length` supplies the value to store in place of `end`. It is a float
/// already: the sequence arms convert their integer lengths to one, and the
/// range arm reads a float straight out of its table.
fn emit_tagged_iter_end<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    iterable: RuntimeValue<'ctx>,
    end: FloatValue<'ctx>,
    tags: &[u64],
    label: &str,
    length: impl FnOnce(
        &mut CompilerState<'ctx>,
        &UnitState<'ctx>,
    ) -> Result<FloatValue<'ctx>, String>,
) -> Result<FloatValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while sizing an iterator".to_owned())?;
    let end_ptr = entry_alloca(state, state.f64_type, &format!("iter_end_value_{label}"))?;
    state
        .builder
        .build_store(end_ptr, end)
        .map_err(builder_error)?;

    // A tuple is read out of the list tables, so one arm can answer to several
    // tags; the guard is then "any of them".
    let mut matches = None;
    for tag in tags {
        let is_tag = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                iterable.tag(),
                tag_const(state, *tag),
                &format!("iterable_is_{tag}"),
            )
            .map_err(builder_error)?;
        matches = Some(match matches {
            None => is_tag,
            Some(previous) => state
                .builder
                .build_or(previous, is_tag, &format!("iterable_is_{label}"))
                .map_err(builder_error)?,
        });
    }
    let matches = matches.ok_or_else(|| "an iterator arm guards on no tag".to_owned())?;

    let read_bb = state
        .context
        .append_basic_block(function, &format!("iter_end_{label}"));
    let after_bb = state
        .context
        .append_basic_block(function, &format!("iter_end_after_{label}"));
    state
        .builder
        .build_conditional_branch(matches, read_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(read_bb);
    let length = length(state, unit)?;
    state
        .builder
        .build_store(end_ptr, length)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(state
        .builder
        .build_load(state.f64_type, end_ptr, &format!("iter_end_value_{label}_load"))
        .map_err(builder_error)?
        .into_float_value())
}


/// The end bound for an iterable whose tag is only known at runtime.
///
/// A sequence ends at its length, a dict at its key count, a string at its
/// character count, a range at the end bound in its table row, and anything
/// else falls back to treating the raw payload as a stop bound -- the
/// representation a range used to carry directly, which this dispatch is the
/// only thing that still recognises. The range arm reads the table instead,
/// because a range's payload is a row id now.
///
/// Extracted so the IR codegen can reach the same dispatch rather than growing
/// a second copy of it. Each arm is a branch, not a select; see
/// `emit_tagged_iter_end`.
pub(crate) fn emit_runtime_iter_end<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iterable: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let mut end = iterable.payload();
    if state.uses_list {
        end = emit_tagged_iter_end(
            state,
            unit,
            iterable,
            end,
            &[TAG_LIST, TAG_TUPLE, TAG_BYTES],
            "seq",
            |state, unit| {
                let length = emit_list_length(state, unit, iterable)?;
                Ok(state
                    .builder
                    .build_unsigned_int_to_float(length, state.f64_type, "seq_iter_len_f64")
                    .map_err(builder_error)?)
            },
        )?;
    }
    if state.uses_dict {
        end = emit_tagged_iter_end(
            state,
            unit,
            iterable,
            end,
            &[TAG_DICT],
            "dict",
            |state, unit| {
                let length = emit_dict_length(state, unit, iterable)?;
                Ok(state
                    .builder
                    .build_unsigned_int_to_float(length, state.f64_type, "dict_iter_len_f64")
                    .map_err(builder_error)?)
            },
        )?;
    }
    // Unconditional, like the string arm: no table can be read unless the tag
    // matches, so a program with no ranges at all simply never takes this one.
    // A range reaching a loop this way was iterated by its raw payload as a
    // stop bound before the table existed; the payload is a row id now, so the
    // bound comes from `pyib_range_ends`, and iterating it counts the real
    // numbers instead of starting at zero.
    end = emit_tagged_iter_end(
        state,
        unit,
        iterable,
        end,
        &[TAG_RANGE],
        "range",
        |state, _| {
            let id = emit_id_index(state, iterable.payload(), "range_iter_id")?;
            let slot = emit_id_table_slot(
                state,
                state.range_ends_ptr,
                state.f64_type.into(),
                id,
                "range_end",
            )?;
            Ok(state
                .builder
                .build_load(state.f64_type, slot, "range_iter_end")
                .map_err(builder_error)?
                .into_float_value())
        },
    )?;
    // An array loops over its first axis, the same extent `len(a)` answers:
    // elements of a 1-D array, rows of a deeper one. Without this arm its
    // payload -- a descriptor id -- fell through as a stop bound, so the loop
    // ran id-many times reading the *list* table; `for v in np.array([1.0,
    // 2.0])` printed one denormal. A 0-d array stops in the runtime naming the
    // axis, where numpy raises TypeError; it never looks empty.
    if state.uses_arrays() {
        end = emit_tagged_iter_end(
            state,
            unit,
            iterable,
            end,
            &[TAG_ARRAY],
            "array",
            |state, _| {
                Ok(super::numpy_builtins::emit_shape_at(state, iterable.payload(), 0)?.payload())
            },
        )?;
    }
    emit_tagged_iter_end(
        state,
        unit,
        iterable,
        end,
        &[TAG_STRING],
        "str",
        // Characters, matching the compile-time-tag arm and what
        // `pyib_str_char_at` indexes by. This arm is the one `yield from` and a
        // loop over an untagged value take, so a byte count here yielded one
        // item per *byte*.
        |state, _| {
            let chars = emit_string_char_count(state, iterable.payload())?;
            Ok(state
                .builder
                .build_unsigned_int_to_float(chars, state.f64_type, "str_iter_len_f64")
                .map_err(builder_error)?)
        },
    )
}

/// One turn of a counted iterator: where it is now, whether that is still in
/// range, and where it goes next.
pub(crate) struct IterStep<'ctx> {
    pub(crate) has_next: IntValue<'ctx>,
    pub(crate) current: FloatValue<'ctx>,
    pub(crate) next: FloatValue<'ctx>,
}

/// A dict loop retains its original length in `end_ptr`. Check before every
/// step, including the exhaustion check: changing the final yielded key's
/// dictionary must raise on the following step too. Value replacements are
/// allowed because they leave the length unchanged.
pub(crate) fn emit_dict_iteration_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    iterable: RuntimeValue<'ctx>,
    end_ptr: PointerValue<'ctx>,
) -> Result<(), String> {
    if !state.uses_dict {
        return Ok(());
    }
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while checking a dict iterator".to_owned())?;
    let check = state.context.append_basic_block(function, "dict_iter_check");
    let after = state.context.append_basic_block(function, "dict_iter_checked");
    let is_dict = state.builder.build_int_compare(
        inkwell::IntPredicate::EQ, iterable.tag(), tag_const(state, TAG_DICT), "iter_is_dict",
    ).map_err(builder_error)?;
    state.builder.build_conditional_branch(is_dict, check, after).map_err(builder_error)?;
    state.builder.position_at_end(check);
    let length = emit_dict_length(state, unit, iterable)?;
    let current_length = state.builder.build_unsigned_int_to_float(
        length, state.f64_type, "dict_iter_current_length",
    ).map_err(builder_error)?;
    let original_length = state.builder.build_load(
        state.f64_type, end_ptr, "dict_iter_original_length",
    ).map_err(builder_error)?.into_float_value();
    let changed = state.builder.build_float_compare(
        FloatPredicate::ONE, current_length, original_length, "dict_iter_size_changed",
    ).map_err(builder_error)?;
    emit_condition_error_check(state, unit, &placeholder_instruction("FOR_ITER", 0),
        changed, EXC_CODE_RUNTIME, "dictionary changed size during iteration")?;
    state.builder.build_unconditional_branch(after).map_err(builder_error)?;
    state.builder.position_at_end(after);
    Ok(())
}

pub(crate) fn emit_iter_step<'ctx>(
    state: &CompilerState<'ctx>,
    slots: IteratorSlots<'ctx>,
) -> Result<IterStep<'ctx>, String> {
    let current = state
        .builder
        .build_load(state.f64_type, slots.current_ptr, "iter_current")
        .map_err(builder_error)?
        .into_float_value();
    let end = state
        .builder
        .build_load(state.f64_type, slots.end_ptr, "iter_end")
        .map_err(builder_error)?
        .into_float_value();
    let step = state
        .builder
        .build_load(state.f64_type, slots.step_ptr, "iter_step")
        .map_err(builder_error)?
        .into_float_value();

    let zero = state.f64_type.const_float(0.0);
    let step_is_positive = state
        .builder
        .build_float_compare(FloatPredicate::OGT, step, zero, "iter_step_positive")
        .map_err(builder_error)?;
    let in_range_pos = state
        .builder
        .build_float_compare(FloatPredicate::OLT, current, end, "iter_has_next_pos")
        .map_err(builder_error)?;
    let in_range_neg = state
        .builder
        .build_float_compare(FloatPredicate::OGT, current, end, "iter_has_next_neg")
        .map_err(builder_error)?;
    let has_next = state
        .builder
        .build_select(step_is_positive, in_range_pos, in_range_neg, "iter_has_next")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_float_add(current, step, "iter_next")
        .map_err(builder_error)?;
    Ok(IterStep {
        has_next,
        current,
        next,
    })
}



