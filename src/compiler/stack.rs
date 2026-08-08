use super::*;

pub(crate) fn push_bool<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<(), String> {
    push_value(
        state,
        unit,
        RuntimeValue::new(value, tag_const(state, TAG_BOOL)),
    )
}

pub(crate) fn push_value<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let known_string_id = if is_const_string_tag(state, value.tag()) {
        const_string_id(state, value.payload())
    } else {
        None
    };
    let known_tag = value.tag().get_zero_extended_constant();
    let known_argparser_id = if known_tag == Some(TAG_ARGPARSER) {
        value.payload().get_constant().map(|(raw, _)| raw as usize)
    } else {
        None
    };
    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: value,
            known_string_id,
            known_tag,
            known_argparser_id,
        },
    )
}

/// Trap if `slot` -- the index this access is about to use -- is not in the
/// unit's operand stack.
///
/// The GEPs either side of this are *in bounds* and nothing checks `sp`, so
/// stepping off the end is neither a trap nor a compile error: the access lands
/// past the alloca, the value comes back wrong, and the program prints
/// something plausible. That is how a list literal of 3033 strings turned into
/// a report about Unicode case tables. Sizing each unit to `co_stacksize`
/// removed the fixed 1024-slot ceiling and the slack with it -- the frame now
/// fits exactly, so an emitter push the bytecode did not predict is over the
/// end by one rather than by a thousand, and this is the check that catches the
/// sizing being wrong.
///
/// One unsigned compare covers both directions, which is why the parameter is
/// the slot rather than `sp`: a pop from an empty stack computes `0 - 1`, and
/// reading that as unsigned puts it above any capacity. The same is true of an
/// `sp` already corrupted downwards by an earlier underflow, so a stack that
/// has gone wrong stays caught on every later access instead of only the first.
/// It is the trick `pyib_id_index` documents for table indices.
///
/// It is a *runtime* check because neither compile-time model of the stack can
/// answer the question. The emitter's shadow stacks are linear -- one entry per
/// `push_value`, whichever branch actually runs -- so at a merge they stand at
/// the sum of the branches rather than at `sp`: the two arms of `a if c else b`
/// leave them one deeper than the runtime stack ever gets. The specializer's
/// abstract stack is CFG-correct but not depth-faithful, since `meet_state`
/// clears it whenever two predecessors disagree; over a module body it drifts
/// to several times `co_stacksize`. Both were tried, and both report overflows
/// on programs that are fine.
///
/// The cost is the same trade `pyib_id_index` already makes for table reads,
/// and it is smaller than it looks: `sp` is an alloca that mem2reg promotes, so
/// in straight-line code the compare folds to a constant and the branch
/// disappears before it reaches the back end.
fn emit_stack_guard<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    slot: IntValue<'ctx>,
    trap: &str,
    label: &str,
) -> Result<(), String> {
    let capacity = state
        .i32_type
        .const_int(u64::from(unit.stack_type.len()), false);
    let block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "stack guard emitted outside a block".to_owned())?;
    let function = block
        .get_parent()
        .ok_or_else(|| "stack guard emitted outside a function".to_owned())?;
    let trap_bb = state
        .context
        .append_basic_block(function, &format!("stack_{label}_bad"));
    let continue_bb = state
        .context
        .append_basic_block(function, &format!("stack_{label}_ok"));
    let outside = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::UGE,
            slot,
            capacity,
            &format!("stack_{label}_outside"),
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(outside, trap_bb, continue_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(trap_bb);
    // NUL-terminated: the runtime takes it as a `const char *`, where
    // `intern_cstr_global`'s callers otherwise carry the length separately.
    let (unit_name, _) = intern_cstr_global(state, &format!("{}\0", unit.unit_name));
    state
        .builder
        .build_call(
            state.rt.get(trap),
            &[unit_name.into(), slot.into(), capacity.into()],
            "",
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(continue_bb);
    Ok(())
}

pub(crate) fn push_value_info<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value_info: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let value = value_info.runtime;
    let sp = state
        .builder
        .build_load(state.i32_type, unit.sp_ptr, "sp")
        .map_err(builder_error)?
        .into_int_value();
    emit_stack_guard(state, unit, sp, "pyib_trap_stack_overflow", "push")?;
    let zero = state.i32_type.const_zero();
    let slot = unsafe {
        state
            .builder
                .build_in_bounds_gep(unit.stack_type, unit.stack_ptr, &[zero, sp], "push_slot")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(slot, value.payload())
        .map_err(builder_error)?;
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                    unit.tag_stack_type,
                unit.tag_stack_ptr,
                &[zero, sp],
                "push_tag_slot",
            )
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(tag_slot, value.tag())
        .map_err(builder_error)?;
    let next_sp = state
        .builder
        .build_int_add(sp, state.i32_type.const_int(1, false), "sp_inc")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.sp_ptr, next_sp)
        .map_err(builder_error)?;
    unit.known_string_stack.push(value_info.known_string_id);
    unit.known_tag_stack.push(value_info.known_tag);
    unit.known_argparser_id_stack.push(value_info.known_argparser_id);
    unit.none_stack.push(false);
    unit.known_slice_stack.push(None);
    Ok(())
}

pub(crate) fn emit_swap<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let depth = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .filter(|value| *value >= 2)
        .ok_or_else(|| error_at(instruction, "SWAP has an invalid depth"))?;
    let mut items = Vec::with_capacity(depth);
    for _ in 0..depth {
        items.push(pop_value_info(state, unit)?);
    }
    items.swap(0, depth - 1);
    for item in items.into_iter().rev() {
        push_value_info(state, unit, item)?;
    }
    Ok(())
}

pub(crate) fn pop_value<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(pop_value_info(state, unit)?.runtime)
}

pub(crate) fn pop_value_info<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<StackValueInfo<'ctx>, String> {
    let known_string_id = unit.known_string_stack.pop().flatten();
    let known_tag = unit.known_tag_stack.pop().flatten();
    let known_argparser_id = unit.known_argparser_id_stack.pop().flatten();
    let _ = unit.none_stack.pop();
    let _ = unit.known_slice_stack.pop();
    let sp = state
        .builder
        .build_load(state.i32_type, unit.sp_ptr, "sp")
        .map_err(builder_error)?
        .into_int_value();
    let next_sp = state
        .builder
        .build_int_sub(sp, state.i32_type.const_int(1, false), "sp_dec")
        .map_err(builder_error)?;
    // Before the store, so a stack that has gone wrong is reported at the pop
    // that did it rather than at whatever pushes next. That distance is what
    // made the generator bug expensive: the entry block re-zeroed `sp` on every
    // resume, the loop's `FOR_ITER` popped an empty stack, and the fault landed
    // later and elsewhere -- in another generator's locals, because a heap
    // frame's neighbour is somebody else's frame.
    emit_stack_guard(state, unit, next_sp, "pyib_trap_stack_underflow", "pop")?;
    state
        .builder
        .build_store(unit.sp_ptr, next_sp)
        .map_err(builder_error)?;
    let zero = state.i32_type.const_zero();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                    unit.stack_type,
                unit.stack_ptr,
                &[zero, next_sp],
                "pop_slot",
            )
            .map_err(builder_error)?
    };
    let value = state
        .builder
        .build_load(state.f64_type, slot, "pop_val")
        .map_err(builder_error)?
        .into_float_value();
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                    unit.tag_stack_type,
                unit.tag_stack_ptr,
                &[zero, next_sp],
                "pop_tag_slot",
            )
            .map_err(builder_error)?
    };
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "pop_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(StackValueInfo {
        runtime: RuntimeValue::new(value, tag),
        known_string_id,
        known_tag,
        known_argparser_id,
    })
}
