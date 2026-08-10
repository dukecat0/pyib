use super::*;

pub(crate) fn emit_get_iter<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let iterable = pop_value_info(state, unit)?;
    let for_iter_offset = *unit.iter_successors.get(&instruction.offset).ok_or_else(|| {
        error_at(
            instruction,
            "iterator setup is not followed by a FOR_ITER or SEND",
        )
    })?;
    let is_known_range = unit.range_for_iters.contains(&for_iter_offset)
        || known_or_const_tag(iterable, TAG_RANGE);

    // Iterating a generator is not a counted loop: there is no length to reach,
    // only "call it again and see". The marker carries the generator through to
    // `FOR_ITER`, which drives it.
    // Driving a generator is not a counted loop, so which kind of loop to emit
    // has to be decided here, from the compile-time tag. A generator that
    // arrives without one -- read from a module global, say, where the tag is
    // dropped at the block boundary -- would silently be read as a list id, so
    // it is refused instead. `for v in gen(...)` and a generator held in a
    // local both keep their tag and are unaffected.
    if !state.generators.is_empty()
        && iterable.known_tag.is_none()
        && iterable.runtime.tag().get_zero_extended_constant().is_none()
    {
        // The counted loop below would read the generator id as a list id and
        // quietly iterate nothing, so check at runtime and stop instead. Only
        // this one tag is rejected; every other unknown iterable still reaches
        // the ordinary dispatch.
        let function = state
            .builder
            .get_insert_block()
            .and_then(|block| block.get_parent())
            .ok_or_else(|| error_at(instruction, "missing function for GET_ITER"))?;
        let is_generator = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                iterable.runtime.tag(),
                tag_const(state, TAG_GENERATOR),
                "iter_is_generator",
            )
            .map_err(builder_error)?;
        let trap_bb = state.context.append_basic_block(function, "iter_gen_untyped");
        let ok_bb = state.context.append_basic_block(function, "iter_not_generator");
        state
            .builder
            .build_conditional_branch(is_generator, trap_bb, ok_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(trap_bb);
        emit_trap(
            state,
            "pyib: this generator reached a loop without a compile-time tag; \
             iterate the call directly or hold it in a local",
        )?;
        state.builder.position_at_end(ok_bb);
    }
    if known_or_const_tag(iterable, TAG_GENERATOR) {
        unit.iterators.insert(
            for_iter_offset,
            IteratorSlots {
                current_ptr: state
                    .builder
                    .build_alloca(state.f64_type, "gen_iter_unused")
                    .map_err(builder_error)?,
                end_ptr: state
                    .builder
                    .build_alloca(state.f64_type, "gen_iter_unused_end")
                    .map_err(builder_error)?,
                step_ptr: state
                    .builder
                    .build_alloca(state.f64_type, "gen_iter_unused_step")
                    .map_err(builder_error)?,
            },
        );
        return push_value_info(state, unit, iterable);
    }

    // A loop inside a generator keeps its place in the generator's frame: on
    // resume the allocas would be fresh, so the loop would start over.
    let frame_slot = |state: &CompilerState<'ctx>, which: usize, name: &str| {
        let frame = unit.gen_frame.as_ref().unwrap();
        let nth = frame.iter_index[&for_iter_offset];
        emit_frame_slot(
            state,
            frame.values,
            state.f64_type.into(),
            frame.iter_base + nth * GEN_ITER_SLOTS + which,
            name,
        )
    };
    let in_generator = unit
        .gen_frame
        .as_ref()
        .is_some_and(|frame| frame.iter_index.contains_key(&for_iter_offset));
    let (current_ptr, end_ptr, step_ptr) = if in_generator {
        (
            frame_slot(state, 0, "gen_iter_current")?,
            frame_slot(state, 1, "gen_iter_end")?,
            frame_slot(state, 2, "gen_iter_step")?,
        )
    } else {
        (
            state
                .builder
                .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_current"))
                .map_err(builder_error)?,
            state
                .builder
                .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_end"))
                .map_err(builder_error)?,
            state
                .builder
                .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_step"))
                .map_err(builder_error)?,
        )
    };

    let (start_value, end_value, step_value) = if is_known_range {
        if let Some((start, stop, step)) = unit.range_args.take() {
            (start, stop, step)
        } else {
            (
                state.f64_type.const_float(0.0),
                iterable.runtime.payload(),
                state.f64_type.const_float(1.0),
            )
        }
    } else if known_or_const_tag(iterable, TAG_STRING) {
        // A string is counted like a sequence and ends at its length. Reading
        // that from the compile-time tag also keeps a string id away from the
        // list and dict length tables below, which are indexed by the payload.
        let length = emit_string_char_count(state, iterable.runtime.payload())?;
        let length_f64 = state
            .builder
            .build_unsigned_int_to_float(length, state.f64_type, "string_iter_len_f64")
            .map_err(builder_error)?;
        (
            state.f64_type.const_float(0.0),
            length_f64,
            state.f64_type.const_float(1.0),
        )
    } else {
        (
            state.f64_type.const_float(0.0),
            emit_runtime_iter_end(state, unit, iterable.runtime)?,
            state.f64_type.const_float(1.0),
        )
    };

    state
        .builder
        .build_store(current_ptr, start_value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(end_ptr, end_value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(step_ptr, step_value)
        .map_err(builder_error)?;

    unit.iterators.insert(
        for_iter_offset,
        IteratorSlots {
            current_ptr,
            end_ptr,
            step_ptr,
        },
    );

    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: iterable.runtime,
            known_string_id: iterable.known_string_id,
            known_tag: if is_known_range {
                Some(TAG_RANGE)
            } else {
                iterable.known_tag
            },
            known_argparser_id: None,
        },
    )
}

/// Replace `end` with a length read out of one table, on a branch guarded by
/// the iterable carrying one of `tags`.
///
/// A *branch*, never a select, and that is the whole point of this function.
/// Every one of these lengths is read by indexing a table with the iterable's
/// payload, and the payload is only an index into that table when the tag says
/// so. A select computes both sides, so the read happens whatever the tag is,
/// and there are two ways that faults:
///
///   * the payload is not an id at all. A range carries its stop bound there,
///     so `for i in range(1000000)` indexes the table a million entries in.
///   * the table was never allocated. `uses_dict` means the program *could*
///     build a dict, not that it did -- an instance stores its attributes in
///     one, so defining a class sets the flag, and a class that is never
///     instantiated leaves the table a null pointer. Iterating a plain list in
///     such a program then loaded the dict length from null and segfaulted.
///
/// Both read a value the program immediately discards, which is what made the
/// select look free. The string arm was already a branch for the first reason;
/// the second is why the list and dict arms are now branches too.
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
    ) -> Result<IntValue<'ctx>, String>,
) -> Result<FloatValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while sizing an iterator".to_owned())?;
    let end_ptr = state
        .builder
        .build_alloca(state.f64_type, &format!("iter_end_value_{label}"))
        .map_err(builder_error)?;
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
    let length_f64 = state
        .builder
        .build_unsigned_int_to_float(length, state.f64_type, &format!("{label}_iter_len_f64"))
        .map_err(builder_error)?;
    state
        .builder
        .build_store(end_ptr, length_f64)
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

/// The position slots of the iterator stepped at `instruction` (a `FOR_ITER` or
/// a `SEND`).
///
/// In a generator these point into the heap frame, and the pointers were
/// computed back in the setup block. A resume can enter the stepping block
/// directly from the entry switch, which does not pass through that block, so
/// those pointers would not dominate their uses here -- recompute them.
fn iterator_slots<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<IteratorSlots<'ctx>, String> {
    let slots = *unit
        .iterators
        .get(&instruction.offset)
        .ok_or_else(|| error_at(instruction, "missing iterator state"))?;
    let Some(frame) = unit.gen_frame.as_ref() else {
        return Ok(slots);
    };
    let Some(nth) = frame.iter_index.get(&instruction.offset).copied() else {
        return Ok(slots);
    };
    let base = frame.iter_base + nth * GEN_ITER_SLOTS;
    Ok(IteratorSlots {
        current_ptr: emit_frame_slot(
            state,
            frame.values,
            state.f64_type.into(),
            base,
            "gen_iter_current",
        )?,
        end_ptr: emit_frame_slot(
            state,
            frame.values,
            state.f64_type.into(),
            base + 1,
            "gen_iter_end",
        )?,
        step_ptr: emit_frame_slot(
            state,
            frame.values,
            state.f64_type.into(),
            base + 2,
            "gen_iter_step",
        )?,
    })
}

/// The end bound for an iterable whose tag is only known at runtime.
///
/// A sequence ends at its length, a dict at its key count, a string at its
/// character count, and anything else falls back to treating the raw payload as
/// a stop bound -- which is what a range not recognised by the specializer
/// stores directly.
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
            &[TAG_LIST, TAG_TUPLE],
            "seq",
            |state, unit| emit_list_length(state, unit, iterable),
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
            |state, unit| emit_dict_length(state, unit, iterable),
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
        |state, _| emit_string_char_count(state, iterable.payload()),
    )
}

/// One turn of a counted iterator: where it is now, whether that is still in
/// range, and where it goes next.
pub(crate) struct IterStep<'ctx> {
    pub(crate) has_next: IntValue<'ctx>,
    pub(crate) current: FloatValue<'ctx>,
    pub(crate) next: FloatValue<'ctx>,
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

pub(crate) fn emit_for_iter<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let iter_marker_info = pop_value_info(state, unit)?;
    let iter_marker = iter_marker_info.runtime;
    let slots = iterator_slots(state, unit, instruction)?;
    let body_bb = next_bb.ok_or_else(|| error_at(instruction, "FOR_ITER has no body block"))?;
    let end_offset = jump_target(instruction)?;
    let end_bb = *unit.offset_to_block.get(&end_offset).ok_or_else(|| {
        error_at(
            instruction,
            format!("FOR_ITER target offset {end_offset} not found"),
        )
    })?;

    // Driving a generator: step it, and let the `done` flag decide whether the
    // value it returned is an item or the end.
    if known_or_const_tag(iter_marker_info, TAG_GENERATOR) {
        let item = emit_generator_step(state, iter_marker)?;
        let finished = emit_generator_done(state)?;
        let yield_bb = state
            .context
            .append_basic_block(
                state
                    .builder
                    .get_insert_block()
                    .and_then(|block| block.get_parent())
                    .ok_or_else(|| error_at(instruction, "missing function for FOR_ITER"))?,
                &format!("for{}_gen_yield", instruction.offset),
            );
        state
            .builder
            .build_conditional_branch(finished, end_bb, yield_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(yield_bb);
        push_value(state, unit, iter_marker)?;
        push_value(state, unit, item)?;
        state
            .builder
            .build_unconditional_branch(body_bb)
            .map_err(builder_error)?;
        return Ok(());
    }

    let step = emit_iter_step(state, slots)?;
    let current = step.current;

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "missing current block for FOR_ITER"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| error_at(instruction, "missing current function for FOR_ITER"))?;
    let yield_bb = state
        .context
        .append_basic_block(function, &format!("for{}_yield", instruction.offset));
    state
        .builder
        .build_conditional_branch(step.has_next, yield_bb, end_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(yield_bb);
    state
        .builder
        .build_store(slots.current_ptr, step.next)
        .map_err(builder_error)?;
    push_value(state, unit, iter_marker)?;
    if unit.range_for_iters.contains(&instruction.offset)
        || iter_marker_info.known_tag == Some(TAG_RANGE)
    {
        push_value_info(
            state,
            unit,
            StackValueInfo {
                // `range` yields ints, which is what makes `for i in range(n)`
                // print `0` rather than `0.0` -- and what lets the accumulator
                // it feeds stay integral.
                runtime: RuntimeValue::new(current, tag_const(state, TAG_INT)),
                known_string_id: None,
                known_tag: Some(TAG_INT),
                known_argparser_id: None,
            },
        )?;
    } else {
        emit_push_iter_item(state, unit, iter_marker_info, current)?;
    }
    state
        .builder
        .build_unconditional_branch(body_bb)
        .map_err(builder_error)?;
    Ok(())
}

/// `yield from`: one step of the sub-iterator.
///
/// `SEND` is `FOR_ITER` with a different stack discipline. It arrives at
/// `[sub-iterator, value-to-send]` and leaves the sub-iterator in place, so
/// both of its edges are two deep: the item edge falls through to the
/// `YIELD_VALUE` that re-yields the item, and the exhausted edge jumps to
/// `END_SEND` carrying the sub-iterator's *result* instead.
///
/// That symmetry is what the lowering is built around. The emitter's shadow
/// stacks are linear -- one entry per push, whichever branch actually runs --
/// so the push has to happen once, in a block both edges pass through, with the
/// two candidate values merged through a slot first. Pushing separately in each
/// branch would leave the shadow stack one deeper than the runtime one on every
/// path after the split, and every later depth in the unit would be off by one.
///
/// The value being sent is discarded. `send()` is not modelled and iteration
/// sends `None`, which is also what a nested `yield from` passes along.
pub(crate) fn emit_send<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let _sent = pop_value_info(state, unit)?;
    let sub_info = pop_value_info(state, unit)?;
    let sub = sub_info.runtime;
    // Popping down to the sub-iterator and pushing it straight back is what
    // keeps the shadow stacks in step, the same trick `SWAP` and `LIST_APPEND`
    // use to reach past the top of the stack.
    push_value_info(state, unit, sub_info)?;

    let yield_bb = next_bb.ok_or_else(|| error_at(instruction, "SEND has no yield block"))?;
    let end_offset = jump_target(instruction)?;
    let end_bb = *unit.offset_to_block.get(&end_offset).ok_or_else(|| {
        error_at(
            instruction,
            format!("SEND target offset {end_offset} not found"),
        )
    })?;

    // Driving a sub-generator: step it, and let the `done` flag decide whether
    // what came back is an item to re-yield or the result of a `return`.
    if known_or_const_tag(sub_info, TAG_GENERATOR) {
        let item = emit_generator_step(state, sub)?;
        let finished = emit_generator_done(state)?;
        push_value(state, unit, item)?;
        state
            .builder
            .build_conditional_branch(finished, end_bb, yield_bb)
            .map_err(builder_error)?;
        return Ok(());
    }

    // Any other iterable is counted, exactly as a `for` loop counts it -- the
    // position lives in the generator's frame, since `yield from` spans a
    // suspension by construction.
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for SEND"))?;
    let slots = iterator_slots(state, unit, instruction)?;
    let step = emit_iter_step(state, slots)?;
    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "send_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "send_tag")
        .map_err(builder_error)?;

    let item_bb = state
        .context
        .append_basic_block(function, &format!("send{}_item", instruction.offset));
    let done_bb = state
        .context
        .append_basic_block(function, &format!("send{}_done", instruction.offset));
    let push_bb = state
        .context
        .append_basic_block(function, &format!("send{}_push", instruction.offset));
    state
        .builder
        .build_conditional_branch(step.has_next, item_bb, done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(item_bb);
    state
        .builder
        .build_store(slots.current_ptr, step.next)
        .map_err(builder_error)?;
    let item = emit_iter_item(state, unit, sub_info, step.current)?;
    state
        .builder
        .build_store(value_ptr, item.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, item.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(push_bb)
        .map_err(builder_error)?;

    // A plain iterable has no return value, so `yield from` over one evaluates
    // to None -- what CPython's StopIteration carries when nothing set it.
    state.builder.position_at_end(done_bb);
    let none = none_value(state);
    state
        .builder
        .build_store(value_ptr, none.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, none.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(push_bb)
        .map_err(builder_error)?;

    // The one push, on the path both edges take. `has_next` was computed in the
    // block that dominates this one, so branching on it again is free.
    state.builder.position_at_end(push_bb);
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "send_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "send_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    push_value(state, unit, RuntimeValue::new(value, tag))?;
    state
        .builder
        .build_conditional_branch(step.has_next, yield_bb, end_bb)
        .map_err(builder_error)?;
    Ok(())
}

/// `END_SEND`: `del STACK[-2]`, dropping the exhausted sub-iterator from under
/// the value `yield from` evaluates to.
///
/// The compile-time entry for that value has to be dropped with it. Blocks are
/// emitted in offset order, so the shadow stacks arrive here from the *yield*
/// path -- the `RESUME` that pushes what `send()` passed, which is None. The
/// value that actually reaches this block came off `SEND`'s other edge and is
/// whatever the sub-iterator returned, so the runtime value is read back from
/// the stack and re-pushed with nothing claimed about it.
pub(crate) fn emit_end_send<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<(), String> {
    let result = pop_value_info(state, unit)?;
    let _sub = pop_value_info(state, unit)?;
    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: result.runtime,
            known_string_id: None,
            known_tag: None,
            known_argparser_id: None,
        },
    )
}
