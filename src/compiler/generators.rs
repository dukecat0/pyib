//! Generators.
//!
//! Every other unit keeps its frame in allocas, which is fine because the frame
//! dies when the function returns. A generator's does not: it suspends at each
//! `yield` and the next `next()` picks up where it left off, so the locals, the
//! operand stack, and any loop's iterator state all have to outlive the call.
//!
//! So a generator unit gets a *heap* frame instead, and the body becomes a
//! state machine: the entry block switches on a resume index, `YIELD_VALUE`
//! records the next one and returns, and falling off the end reports done.
//!
//! What makes that cheap is that `UnitState` already refers to its frame
//! through pointers -- `local_reprs`, `stack_ptr`, `tag_stack_ptr`, `sp_ptr`.
//! Pointing them at heap memory rather than allocas leaves every other emitter
//! in the compiler unchanged; `push_value` still GEPs `[N x double]` off
//! `stack_ptr` and neither knows nor cares where that memory came from.
//!
//! `yield from` is `SEND` plus `END_SEND` (see `emit_send`), which drives a
//! sub-iterator through the same two entry points a `for` loop uses.
//!
//! Not modelled: `send()` with a value of its own, `throw()`, `close()`, and
//! generator expressions.

use super::*;

/// Per-unit frame layout and the resume points the entry switch dispatches on.
///
/// Resume 0 is the body start. `RETURN_GENERATOR` and the `POP_TOP` after it
/// are never executed inside the function -- building the generator happens at
/// the *call site* -- so the body starts at the instruction after them.
pub(crate) fn collect_generators(units: &[CodeUnit]) -> HashMap<String, GeneratorInfo> {
    let mut generators = HashMap::new();
    for unit in units.iter().filter(|unit| unit.is_generator) {
        let significant: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();

        // Skip RETURN_GENERATOR and its POP_TOP; the body proper starts after.
        let body_start = significant
            .iter()
            .position(|i| i.opname == "RETURN_GENERATOR")
            .and_then(|index| significant.get(index + 2))
            .map(|instruction| instruction.offset)
            .unwrap_or(0);

        let mut resume_offsets = vec![body_start];
        let mut yield_resume = HashMap::new();
        for (index, instruction) in significant.iter().enumerate() {
            if instruction.opname == "YIELD_VALUE" {
                if let Some(next) = significant.get(index + 1) {
                    yield_resume.insert(instruction.offset, resume_offsets.len());
                    resume_offsets.push(next.offset);
                }
            }
        }

        // `SEND` gets slots alongside `FOR_ITER`: a `yield from` over a plain
        // sequence keeps its position exactly the way a `for` loop does, and it
        // spans a suspension by construction, so allocas would restart it from
        // zero on every resume. (A generator sub-iterator ignores them -- its
        // own frame is its position.)
        let iter_index: HashMap<usize, usize> = unit
            .instructions
            .iter()
            .filter(|i| is_iteration_step(&i.opname))
            .enumerate()
            .map(|(index, instruction)| (instruction.offset, index))
            .collect();
        let iter_count = iter_index.len();
        let index = generators.len() as u64;
        generators.insert(
            unit.name.clone(),
            GeneratorInfo {
                index,
                local_count: unit.varnames.len().max(1),
                iter_count,
                // `co_stacksize` is exact, and a generator body is small, so
                // sizing the frame to it rather than to STACK_DEPTH keeps each
                // suspended generator to a few hundred bytes.
                stack_size: unit.stack_size.max(4),
                resume_offsets,
                yield_resume,
                iter_index,
            },
        );
    }
    generators
}

/// Every offset a generator can resume at has to start a basic block, or the
/// entry switch would jump into the middle of one and the values defined
/// earlier in it would not dominate their uses.
pub(crate) fn generator_resume_targets(
    unit: &CodeUnit,
    generators: &HashMap<String, GeneratorInfo>,
) -> HashSet<usize> {
    generators
        .get(&unit.name)
        .map(|info| info.resume_offsets.iter().copied().collect())
        .unwrap_or_default()
}

/// `pyib_gen_*[id]` for one of the i32 tables.
fn gen_i32_slot<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(state, base, state.i32_type.into(), id, name)
}

/// `pyib_gen_values[id]` / `pyib_gen_tags[id]` -- the frame buffers themselves.
fn gen_buffer<'ctx>(
    state: &CompilerState<'ctx>,
    base: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    let slot = emit_id_table_slot(state, base, state.ptr_type.into(), id, name)?;
    Ok(state
        .builder
        .build_load(state.ptr_type, slot, name)
        .map_err(builder_error)?
        .into_pointer_value())
}

/// Build a generator: reserve an id, allocate its frame, store the arguments
/// into the parameter slots, and leave it at resume point 0.
///
/// This is what *calling* a generator function does. The body does not run
/// until something iterates it.
pub(crate) fn emit_make_generator<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    qualname: &str,
    args: &[RuntimeValue<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let info = state
        .generators
        .get(qualname)
        .cloned()
        .ok_or_else(|| format!("'{qualname}' is not a generator"))?;

    let id = state
        .builder
        .build_load(state.i32_type, state.next_gen_id_ptr, "gen_id")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "next_gen_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.next_gen_id_ptr, next)
        .map_err(builder_error)?;
    emit_grow_id_table(
        state,
        id,
        state.gen_table_capacity_ptr,
        &[state.gen_values_ptr, state.gen_tags_ptr],
        &[state.gen_kind_ptr, state.gen_state_ptr, state.gen_sp_ptr],
        INITIAL_GEN_TABLE_CAPACITY,
        "gen",
    )?;

    let values = state
        .builder
        .build_call(
            state.malloc_fn,
            &[state
                .i32_type
                .const_int(info.value_slots() as u64 * 8, false)
                .into()],
            "gen_values_buf",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "malloc returned void".to_owned())?
        .into_pointer_value();
    let tags = state
        .builder
        .build_call(
            state.malloc_fn,
            &[state
                .i32_type
                .const_int(info.tag_slots() as u64 * 4, false)
                .into()],
            "gen_tags_buf",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "malloc returned void".to_owned())?
        .into_pointer_value();

    let store_ptr = |state: &CompilerState<'ctx>,
                     base: PointerValue<'ctx>,
                     value: PointerValue<'ctx>,
                     name: &str|
     -> Result<(), String> {
        let slot = emit_id_table_slot(state, base, state.ptr_type.into(), id, name)?;
        state
            .builder
            .build_store(slot, value)
            .map_err(builder_error)?;
        Ok(())
    };
    store_ptr(state, state.gen_values_ptr, values, "gen_values_slot")?;
    store_ptr(state, state.gen_tags_ptr, tags, "gen_tags_slot")?;

    let kind_slot = gen_i32_slot(state, state.gen_kind_ptr, id, "gen_kind_slot")?;
    state
        .builder
        .build_store(kind_slot, state.i32_type.const_int(info.index, false))
        .map_err(builder_error)?;
    let state_slot = gen_i32_slot(state, state.gen_state_ptr, id, "gen_state_slot")?;
    state
        .builder
        .build_store(state_slot, state.i32_type.const_zero())
        .map_err(builder_error)?;
    let sp_slot = gen_i32_slot(state, state.gen_sp_ptr, id, "gen_sp_slot")?;
    state
        .builder
        .build_store(sp_slot, state.i32_type.const_zero())
        .map_err(builder_error)?;

    // The arguments become the first locals, which is where `LOAD_FAST` will
    // look for them once the body starts.
    for (index, arg) in args.iter().enumerate() {
        let value_slot = unsafe {
            state
                .builder
                .build_gep(
                    state.f64_type,
                    values,
                    &[state.i32_type.const_int(index as u64, false)],
                    "gen_arg_value",
                )
                .map_err(builder_error)?
        };
        state
            .builder
            .build_store(value_slot, arg.payload())
            .map_err(builder_error)?;
        let tag_slot = unsafe {
            state
                .builder
                .build_gep(
                    state.i32_type,
                    tags,
                    &[state.i32_type.const_int(index as u64, false)],
                    "gen_arg_tag",
                )
                .map_err(builder_error)?
        };
        state
            .builder
            .build_store(tag_slot, arg.tag())
            .map_err(builder_error)?;
    }
    let _ = unit;

    Ok(RuntimeValue::new(
        // generator table id, generation 0 (the generator table never recycles)
        emit_pack_id(state, id, state.i32_type.const_zero(), "gen_id_f64")?,
        tag_const(state, TAG_GENERATOR),
    ))
}

/// The frame pointers a generator body works through, derived from its id.
pub(crate) struct GeneratorFrame<'ctx> {
    pub(crate) values: PointerValue<'ctx>,
    pub(crate) tags: PointerValue<'ctx>,
    pub(crate) sp_ptr: PointerValue<'ctx>,
    pub(crate) state_ptr: PointerValue<'ctx>,
}

/// Load a generator's frame, for use at the top of its step function.
pub(crate) fn emit_generator_frame<'ctx>(
    state: &CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<GeneratorFrame<'ctx>, String> {
    Ok(GeneratorFrame {
        values: gen_buffer(state, state.gen_values_ptr, id, "gen_values")?,
        tags: gen_buffer(state, state.gen_tags_ptr, id, "gen_tags")?,
        sp_ptr: gen_i32_slot(state, state.gen_sp_ptr, id, "gen_sp")?,
        state_ptr: gen_i32_slot(state, state.gen_state_ptr, id, "gen_state")?,
    })
}

/// A pointer into one of the frame buffers.
pub(crate) fn emit_frame_slot<'ctx>(
    state: &CompilerState<'ctx>,
    buffer: PointerValue<'ctx>,
    element: BasicTypeEnum<'ctx>,
    index: usize,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    unsafe {
        state
            .builder
            .build_gep(
                element,
                buffer,
                &[state.i32_type.const_int(index as u64, false)],
                name,
            )
            .map_err(builder_error)
    }
}

/// Run a generator one step: returns the yielded value, with `pyib_gen_done`
/// set when the generator finished instead of yielding.
///
/// Dispatches on the stored `kind`, so a loop over a generator whose origin is
/// only known at runtime still reaches the right function -- the same shape
/// method calls use for a receiver's class.
pub(crate) fn emit_generator_step<'ctx>(
    state: &mut CompilerState<'ctx>,
    generator: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function for a generator step".to_owned())?;

    let mut candidates: Vec<(u64, String)> = state
        .generators
        .iter()
        .map(|(name, info)| (info.index, name.clone()))
        .collect();
    candidates.sort_by_key(|(index, _)| *index);
    if candidates.is_empty() {
        return Err("no generators in this program".to_owned());
    }

    // generator table id
    let id = emit_id_index(state, generator.payload(), "gen_step_id")?;
    let kind_slot = gen_i32_slot(state, state.gen_kind_ptr, id, "gen_step_kind_slot")?;
    let kind = state
        .builder
        .build_load(state.i32_type, kind_slot, "gen_step_kind")
        .map_err(builder_error)?
        .into_int_value();

    let after_bb = state.context.append_basic_block(function, "gen_step_after");
    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "gen_step_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "gen_step_tag")
        .map_err(builder_error)?;
    let trap_bb = state.context.append_basic_block(function, "gen_step_unknown");

    let mut cases = Vec::new();
    for (index, name) in &candidates {
        let case_bb = state.context.append_basic_block(function, "gen_step_case");
        cases.push((state.i32_type.const_int(*index, false), case_bb, name.clone()));
    }
    state
        .builder
        .build_switch(
            kind,
            trap_bb,
            &cases
                .iter()
                .map(|(value, block, _)| (*value, *block))
                .collect::<Vec<_>>(),
        )
        .map_err(builder_error)?;

    for (_, case_bb, name) in &cases {
        state.builder.position_at_end(*case_bb);
        let callee = *state
            .functions
            .get(name)
            .ok_or_else(|| format!("missing generator function '{name}'"))?;
        let returned = state
            .builder
            .build_call(callee, &[id.into()], "gen_step_call")
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "generator step returned void".to_owned())?
            .into_struct_value();
        let value = state
            .builder
            .build_extract_value(returned, 0, "gen_step_v")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_extract_value(returned, 1, "gen_step_t")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(value_ptr, value)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, tag)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(trap_bb);
    emit_trap(state, "pyib: value is not a generator")?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue::new(
        state
        .builder
        .build_load(state.f64_type, value_ptr, "gen_step_value_load")
        .map_err(builder_error)?
        .into_float_value(),
        state
        .builder
        .build_load(state.i32_type, tag_ptr, "gen_step_tag_load")
        .map_err(builder_error)?
        .into_int_value(),
    ))
}

/// Return a `{value, tag}` pair straight out of a generator step.
///
/// Deliberately not `emit_unit_return`: that one runs the end-of-program
/// cleanup, which is right for a function that is finished and wrong for a
/// generator that is only suspended.
pub(crate) fn emit_tagged_return<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let mut packed = state.tagged_type.get_undef();
    packed = state
        .builder
        .build_insert_value(packed, value.payload(), 0, "gen_ret_v")
        .map_err(builder_error)?
        .into_struct_value();
    packed = state
        .builder
        .build_insert_value(packed, value.tag(), 1, "gen_ret_t")
        .map_err(builder_error)?
        .into_struct_value();
    state
        .builder
        .build_return(Some(&packed))
        .map_err(builder_error)?;
    Ok(())
}

/// Whether the last `emit_generator_step` finished the generator.
pub(crate) fn emit_generator_done<'ctx>(
    state: &CompilerState<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let done = state
        .builder
        .build_load(state.i32_type, state.gen_done_ptr, "gen_done")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            done,
            state.i32_type.const_zero(),
            "gen_finished",
        )
        .map_err(builder_error)
}
