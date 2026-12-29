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
//! Not modelled: `send()` with a value of its own, and `throw()`. A generator
//! expression is a generator unit like any other; what builds it lives in the
//! lowerer's `MAKE_FUNCTION`/`CALL` handling, and what drains one into a list
//! for the sequence builtins is `emit_drain_generator` below.

use super::*;

/// Per-unit frame layout and the resume points the entry switch dispatches on.
///
/// Resume 0 is the body start. `RETURN_GENERATOR` and the `POP_TOP` after it
/// are never executed inside the function -- building the generator happens at
/// the *call site* -- so the body starts at the instruction after them.
pub(crate) fn collect_generators(units: &[CodeUnit]) -> HashMap<String, GeneratorInfo> {
    let mut generators = HashMap::new();
    for unit in units.iter().filter(|unit| unit.is_generator) {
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
                closure_slot: None,
            },
        );
    }
    generators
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

/// Take a row for a new generator: `(id, generation)`.
///
/// Released rows come back through a free list before the watermark moves, so a
/// program that makes generators in a loop stays flat rather than growing a row
/// -- and a frame -- per generator it ever built. The generation is what keeps
/// that sound: a handle to the row's previous occupant carries the generation it
/// had then, and `emit_generator_step` reads the mismatch as "that generator is
/// finished" rather than driving whatever now lives in the row.
fn emit_take_gen_row<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<(IntValue<'ctx>, IntValue<'ctx>), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while taking a generator row".to_owned())?;
    let reuse_bb = state.context.append_basic_block(function, "gen_row_reuse");
    let fresh_bb = state.context.append_basic_block(function, "gen_row_fresh");
    let taken_bb = state.context.append_basic_block(function, "gen_row_taken");

    // The head is biased by one so that zero -- what the global starts at --
    // means the list is empty.
    let head = state
        .builder
        .build_load(state.i32_type, state.gen_free_head_ptr, "gen_free_head")
        .map_err(builder_error)?
        .into_int_value();
    let has_free = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            head,
            state.i32_type.const_zero(),
            "gen_row_has_free",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(has_free, reuse_bb, fresh_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(reuse_bb);
    let reused_id = state
        .builder
        .build_int_sub(head, state.i32_type.const_int(1, false), "gen_row_reused")
        .map_err(builder_error)?;
    // The link to the next free row lives in the `state` column, which a row
    // holding no frame has no other use for.
    let link_slot = gen_i32_slot(state, state.gen_state_ptr, reused_id, "gen_row_link_slot")?;
    let link = state
        .builder
        .build_load(state.i32_type, link_slot, "gen_row_link")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_store(state.gen_free_head_ptr, link)
        .map_err(builder_error)?;
    // Already bumped, by the release that put this row on the list.
    let reused_gen_slot =
        gen_i32_slot(state, state.gen_generation_ptr, reused_id, "gen_row_gen_slot")?;
    let reused_gen = state
        .builder
        .build_load(state.i32_type, reused_gen_slot, "gen_row_gen")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_unconditional_branch(taken_bb)
        .map_err(builder_error)?;
    let reuse_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing block after reusing a generator row".to_owned())?;

    state.builder.position_at_end(fresh_bb);
    let fresh_id = state
        .builder
        .build_load(state.i32_type, state.next_gen_id_ptr, "gen_id")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_int_add(fresh_id, state.i32_type.const_int(1, false), "next_gen_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.next_gen_id_ptr, next)
        .map_err(builder_error)?;
    emit_grow_id_table(
        state,
        fresh_id,
        state.gen_table_capacity_ptr,
        &[state.gen_values_ptr, state.gen_tags_ptr],
        &[
            state.gen_kind_ptr,
            state.gen_state_ptr,
            state.gen_sp_ptr,
            state.gen_generation_ptr,
            state.gen_done_flags_ptr,
        ],
        INITIAL_GEN_TABLE_CAPACITY,
        "gen",
    )?;
    // A fresh row starts at generation 1, never 0: every generator id therefore
    // has a bit set above its index, so an accessor that forgot to unpack one
    // indexes far off the end on the very first generator rather than on some
    // later reuse of a particular row. `DESIGN.md#memory`, *Generations*, records the
    // same device for the tables the runtime owns.
    let fresh_gen = state.i32_type.const_int(1, false);
    let fresh_gen_slot =
        gen_i32_slot(state, state.gen_generation_ptr, fresh_id, "gen_row_fresh_gen_slot")?;
    state
        .builder
        .build_store(fresh_gen_slot, fresh_gen)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(taken_bb)
        .map_err(builder_error)?;
    // `emit_grow_id_table` splits the block, so the edge into `taken_bb` leaves
    // from wherever the builder ended up rather than from `fresh_bb`.
    let fresh_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing block after growing the generator table".to_owned())?;

    state.builder.position_at_end(taken_bb);
    let id_phi = state
        .builder
        .build_phi(state.i32_type, "gen_row_id")
        .map_err(builder_error)?;
    id_phi.add_incoming(&[(&reused_id, reuse_end), (&fresh_id, fresh_end)]);
    let gen_phi = state
        .builder
        .build_phi(state.i32_type, "gen_row_generation")
        .map_err(builder_error)?;
    gen_phi.add_incoming(&[(&reused_gen, reuse_end), (&fresh_gen, fresh_end)]);
    Ok((
        id_phi.as_basic_value().into_int_value(),
        gen_phi.as_basic_value().into_int_value(),
    ))
}

/// Release a finished generator's row: free the frame, retire the id, and put
/// the row on the free list.
///
/// Only ever reached from `emit_generator_step`, and only for a generator that
/// just reported done. A *suspended* generator's frame is exactly what has to
/// survive, and one abandoned mid-iteration is the collector's problem rather
/// than this one.
fn emit_release_gen_row<'ctx>(
    state: &CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<(), String> {
    for (table, label) in [
        (state.gen_values_ptr, "gen_free_values"),
        (state.gen_tags_ptr, "gen_free_tags"),
    ] {
        let slot = emit_id_table_slot(state, table, state.ptr_type.into(), id, label)?;
        let buffer = state
            .builder
            .build_load(state.ptr_type, slot, label)
            .map_err(builder_error)?
            .into_pointer_value();
        state
            .builder
            .build_call(state.free_fn, &[buffer.into()], "")
            .map_err(builder_error)?;
        // Nulled rather than left dangling: the row stays addressable while it
        // sits on the free list, and a null buffer is the readable state for
        // anything that later walks the table looking for frames to trace.
        state
            .builder
            .build_store(slot, state.ptr_type.const_null())
            .map_err(builder_error)?;
    }

    let done_slot = gen_i32_slot(state, state.gen_done_flags_ptr, id, "gen_done_flag_slot")?;
    state
        .builder
        .build_store(done_slot, state.i32_type.const_int(1, false))
        .map_err(builder_error)?;

    // Masked to the id's generation bits, the way the runtime's tables bump
    // theirs: the counter wraps after 2^21 reuses of one row, which is the
    // trade `runtime/pyib_id.h` describes.
    let gen_slot = gen_i32_slot(state, state.gen_generation_ptr, id, "gen_generation_slot")?;
    let generation = state
        .builder
        .build_load(state.i32_type, gen_slot, "gen_generation")
        .map_err(builder_error)?
        .into_int_value();
    let bumped = state
        .builder
        .build_int_add(
            generation,
            state.i32_type.const_int(1, false),
            "gen_generation_next",
        )
        .map_err(builder_error)?;
    let wrapped = state
        .builder
        .build_and(
            bumped,
            state.i32_type.const_int(ID_GEN_MASK, false),
            "gen_generation_wrapped",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_store(gen_slot, wrapped)
        .map_err(builder_error)?;

    let head = state
        .builder
        .build_load(state.i32_type, state.gen_free_head_ptr, "gen_free_head")
        .map_err(builder_error)?
        .into_int_value();
    let link_slot = gen_i32_slot(state, state.gen_state_ptr, id, "gen_free_link_slot")?;
    state
        .builder
        .build_store(link_slot, head)
        .map_err(builder_error)?;
    let biased = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "gen_free_head_next")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.gen_free_head_ptr, biased)
        .map_err(builder_error)?;
    Ok(())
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

    let (id, generation) = emit_take_gen_row(state)?;

    // A frame is a heap allocation the runtime never sees, so it has to be
    // counted here: the collector's threshold is measured in allocations, and
    // every other one pyib makes goes through a runtime function that bumps
    // this counter. Without it a program whose only allocation is generators
    // never reaches the threshold and never collects -- which is not a
    // hypothetical, it is 27.7MB of abandoned frames with a sweep in place and
    // nothing to trigger it.
    state
        .builder
        .build_call(state.rt.get("pyib_gc_note_object_allocation"), &[], "")
        .map_err(builder_error)?;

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
    // Live from here until it runs off the end. A reused row arrives with this
    // set from its previous occupant, and a fresh one arrives holding whatever
    // `realloc` left, so it is written either way rather than assumed.
    let done_slot = gen_i32_slot(state, state.gen_done_flags_ptr, id, "gen_done_flag_slot")?;
    state
        .builder
        .build_store(done_slot, state.i32_type.const_zero())
        .map_err(builder_error)?;

    // Every local's tag is cleared before the arguments go in, and the reason is
    // the collector rather than the body: `mark_roots` traces this region on a
    // suspended generator, and a slot the body has not written yet would
    // otherwise be read as whatever `malloc` left. TAG_FLOAT is 0, so a zeroed
    // slot traces as a number and marks nothing. Only the locals are cleared --
    // the buffers' remaining slots are headroom that nothing traces.
    for index in 0..info.local_count {
        let tag_slot = emit_frame_slot(
            state,
            tags,
            state.i32_type.into(),
            index,
            "gen_local_tag_init",
        )?;
        state
            .builder
            .build_store(tag_slot, state.i32_type.const_zero())
            .map_err(builder_error)?;
    }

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
    if let Some(slot) = info.closure_slot {
        let closure = state
            .builder
            .build_load(state.f64_type, emit_exec_field_ptr(state, ExecField::CurrentClosure)?, "gen_closure")
            .map_err(builder_error)?
            .into_float_value();
        let value_slot = emit_frame_slot(
            state,
            values,
            state.f64_type.into(),
            slot,
            "gen_closure_value",
        )?;
        state
            .builder
            .build_store(value_slot, closure)
            .map_err(builder_error)?;
        let tag_slot = emit_frame_slot(
            state,
            tags,
            state.i32_type.into(),
            slot,
            "gen_closure_tag",
        )?;
        state
            .builder
            .build_store(tag_slot, tag_const(state, TAG_CLOSURE))
            .map_err(builder_error)?;
    }
    let _ = unit;

    Ok(RuntimeValue::new(
        // The row's generation travels in the handle: this is the one table the
        // emitter recycles, so an id has to name an occupant rather than a row.
        emit_pack_id(state, id, generation, "gen_id_f64")?,
        tag_const(state, TAG_GENERATOR),
    ))
}

/// The frame pointers a generator body works through, derived from its id.
pub(crate) struct GeneratorFrame<'ctx> {
    pub(crate) values: PointerValue<'ctx>,
    pub(crate) tags: PointerValue<'ctx>,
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
/// What a step delivers to the suspension it resumes.
///
/// Three answers rather than two, because "send nothing" and "send `None`" are
/// different instructions here: a `yield from` has already written the value it
/// is passing down (`Inst::SetSent`), and a step that helpfully stored `None`
/// over it would drop every `send()` a delegating generator forwards.
#[derive(Clone, Copy)]
pub(crate) enum StepSent<'ctx> {
    /// `next(g)`, and every `for` over a generator: what CPython sends there.
    NoValue,
    /// `g.send(x)`.
    Value(RuntimeValue<'ctx>),
    /// `yield from`: already written, immediately before this step.
    Preset,
}

pub(crate) fn emit_generator_step<'ctx>(
    state: &mut CompilerState<'ctx>,
    generator: RuntimeValue<'ctx>,
    sent: StepSent<'ctx>,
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

    // generator table id, and the generation the handle was issued against
    let id = emit_id_index(state, generator.payload(), "gen_step_id")?;
    let generation = emit_id_generation(state, generator.payload(), "gen_step_generation")?;

    // In the *entry* block, not here, and that is not a style point. A step is
    // emitted inside the loop that drives the generator, and an alloca is only
    // released when its function returns -- so an alloca left here grows the
    // driving frame by a slot per step. A module body that builds generators in
    // a loop overflowed its stack on that alone, at 200,000 iterations, in the
    // one configuration where these survive: `PYIB_SANITIZE=1` builds without
    // linking the runtime's bitcode, and without it the optimiser does not
    // promote them away. In the entry block they are promotable everywhere and
    // the frame is one slot whatever the loop count.
    let (value_ptr, tag_ptr) = {
        let resume = state
            .builder
            .get_insert_block()
            .ok_or_else(|| "missing block while stepping a generator".to_owned())?;
        let entry = function
            .get_first_basic_block()
            .ok_or_else(|| "a generator step in a function with no entry block".to_owned())?;
        match entry.get_first_instruction() {
            Some(first) => state.builder.position_before(&first),
            None => state.builder.position_at_end(entry),
        }
        let value_ptr = entry_alloca(state, state.f64_type, "gen_step_value")?;
        let tag_ptr = entry_alloca(state, state.i32_type, "gen_step_tag")?;
        state.builder.position_at_end(resume);
        (value_ptr, tag_ptr)
    };
    let live_bb = state.context.append_basic_block(function, "gen_step_live");
    let finished_bb = state.context.append_basic_block(function, "gen_step_finished");
    let after_bb = state.context.append_basic_block(function, "gen_step_after");
    let join_bb = state.context.append_basic_block(function, "gen_step_join");
    let trap_bb = state.context.append_basic_block(function, "gen_step_unknown");

    // Stepping a generator that already finished is legal Python -- `next()` on
    // an exhausted one raises `StopIteration` again -- and here it is also the
    // shape a *stale* handle takes, because a finished generator's row has been
    // released and may already hold someone else's frame. Both are the same
    // question: does this handle still name a live occupant of the row? A
    // generation mismatch says the row moved on; the flag covers the window
    // before it is reused. Either way the answer is done, with no call made.
    let row_generation_slot =
        gen_i32_slot(state, state.gen_generation_ptr, id, "gen_step_generation_slot")?;
    let row_generation = state
        .builder
        .build_load(state.i32_type, row_generation_slot, "gen_step_row_generation")
        .map_err(builder_error)?
        .into_int_value();
    let same_occupant = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            generation,
            row_generation,
            "gen_step_same_occupant",
        )
        .map_err(builder_error)?;
    let done_flag_slot = gen_i32_slot(state, state.gen_done_flags_ptr, id, "gen_step_done_slot")?;
    let done_flag = state
        .builder
        .build_load(state.i32_type, done_flag_slot, "gen_step_done_flag")
        .map_err(builder_error)?
        .into_int_value();
    let still_running = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            done_flag,
            state.i32_type.const_zero(),
            "gen_step_still_running",
        )
        .map_err(builder_error)?;
    let alive = state
        .builder
        .build_and(same_occupant, still_running, "gen_step_alive")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(alive, live_bb, finished_bb)
        .map_err(builder_error)?;

    // An exhausted generator yields nothing, which is `None` -- what CPython's
    // `StopIteration` carries when a generator has already returned.
    state.builder.position_at_end(finished_bb);
    let exhausted = none_value(state);
    state
        .builder
        .build_store(value_ptr, exhausted.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, exhausted.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_exec_field_ptr(state, ExecField::GenDone)?, state.i32_type.const_int(1, false))
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(join_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(live_bb);
    // Written here, in the arm that actually calls: the resume block reads it
    // as its first instruction, so nothing can run another generator between
    // the write and the read. The finished arm never resumes anything, so it
    // has no suspension to deliver to.
    let delivered = match sent {
        StepSent::NoValue => Some(none_value(state)),
        StepSent::Value(value) => Some(value),
        StepSent::Preset => None,
    };
    if let Some(delivered) = delivered {
        state
            .builder
            .build_store(emit_exec_field_ptr(state, ExecField::GenSentValue)?, delivered.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(emit_exec_field_ptr(state, ExecField::GenSentTag)?, delivered.tag())
            .map_err(builder_error)?;
    }
    let kind_slot = gen_i32_slot(state, state.gen_kind_ptr, id, "gen_step_kind_slot")?;
    let kind = state
        .builder
        .build_load(state.i32_type, kind_slot, "gen_step_kind")
        .map_err(builder_error)?
        .into_int_value();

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

    // The step ran. If it reported done the frame is finished with, so the two
    // buffers are freed and the row goes back on the free list here -- at the
    // one place that knows both the id and the outcome. Everything the value
    // being returned needs is already in the allocas, so nothing survives the
    // free. A generator abandoned *before* it finishes never reaches this and
    // is what the collector is still owed.
    state.builder.position_at_end(after_bb);
    let done = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::GenDone)?, "gen_step_done")
        .map_err(builder_error)?
        .into_int_value();
    let finished = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            done,
            state.i32_type.const_zero(),
            "gen_step_finished",
        )
        .map_err(builder_error)?;
    let release_bb = state.context.append_basic_block(function, "gen_step_release");
    state
        .builder
        .build_conditional_branch(finished, release_bb, join_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(release_bb);
    emit_release_gen_row(state, id)?;
    state
        .builder
        .build_unconditional_branch(join_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(join_bb);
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

/// Drain a generator into a fresh list, stepping it until it reports done.
///
/// This is what puts a generator within reach of `sum`, `list`, `sorted`,
/// `any` and their peers: each of those reads list tables directly, and a
/// generator id read as a list id was exactly the crash that proved the gap --
/// reachable before any genexp existed, since `list(g())` compiles to the same
/// shape. Eager rather than lazy, which is the same trade `map` already makes.
pub(crate) fn emit_drain_generator<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    generator: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_drain_generator_limit(state, unit, generator, None)
}

/// Drain at most `limit` items from a generator (unbounded when `limit` is `None`).
/// Stops *before* stepping once `limit` items have been collected, so a caller
/// like `zip(range(n), it)` leaves `it` positioned at element `n`.
pub(crate) fn emit_drain_generator_limit<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    generator: RuntimeValue<'ctx>,
    limit: Option<IntValue<'ctx>>,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while draining a generator".to_owned())?;

    let payload = allocate_list(state, unit)?;
    let count_ptr = if limit.is_some() {
        let ptr = entry_alloca(state, state.i32_type, "drain_count")?;
        state
            .builder
            .build_store(ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
        Some(ptr)
    } else {
        None
    };

    let loop_bb = state.context.append_basic_block(function, "drain_loop");
    let step_bb = state.context.append_basic_block(function, "drain_step");
    let item_bb = state.context.append_basic_block(function, "drain_item");
    let after_bb = state.context.append_basic_block(function, "drain_done");
    state
        .builder
        .build_unconditional_branch(loop_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_bb);
    if let (Some(max_count), Some(ptr)) = (limit, count_ptr) {
        let current = state
            .builder
            .build_load(state.i32_type, ptr, "drain_cur")
            .map_err(builder_error)?
            .into_int_value();
        let reached = state
            .builder
            .build_int_compare(inkwell::IntPredicate::SGE, current, max_count, "drain_at_limit")
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(reached, after_bb, step_bb)
            .map_err(builder_error)?;
    } else {
        state
            .builder
            .build_unconditional_branch(step_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(step_bb);
    let item = emit_generator_step(state, generator, StepSent::NoValue)?;
    emit_propagation_check(state, unit, &placeholder_instruction("CALL", 0))?;
    let done = emit_generator_done(state)?;
    let finished = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            done,
            state.context.bool_type().const_int(0, false),
            "drain_finished",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(finished, after_bb, item_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(item_bb);
    let list = RuntimeValue::new(payload, tag_const(state, TAG_LIST));
    emit_list_append_value(state, unit, list, item)?;
    if let Some(ptr) = count_ptr {
        let current = state
            .builder
            .build_load(state.i32_type, ptr, "drain_cur_inc")
            .map_err(builder_error)?
            .into_int_value();
        let next = state
            .builder
            .build_int_add(current, state.i32_type.const_int(1, false), "drain_next")
            .map_err(builder_error)?;
        state.builder.build_store(ptr, next).map_err(builder_error)?;
    }
    state
        .builder
        .build_unconditional_branch(loop_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_LIST)))
}

/// Materialize an iterable, dispatching generator stepping to generated code.
/// A finalizer can convert its fresh list to the constructor's result layout.
pub(crate) fn emit_dynamic_iterable<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iterable: RuntimeValue<'ctx>,
    materialiser: &str,
    generator_finalizer: Option<&str>,
    limit: Option<IntValue<'ctx>>,
) -> Result<FloatValue<'ctx>, String> {
    // A protocol materialiser (`pyib_value_*`) reports a non-iterable as a
    // TypeError, raised here; the older ones take two arguments and stop.
    let protocol = materialiser.starts_with("pyib_value_");
    let ordinary = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<FloatValue<'ctx>, String> {
        if protocol {
            return emit_protocol_call(state, unit, materialiser, iterable);
        }
        state
            .builder
            .build_call(
                state.rt.get(materialiser),
                &[iterable.payload().into(), iterable.tag().into()],
                "iterable_to_list",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| format!("{materialiser} returned void"))
            .map(|value| value.into_float_value())
    };
    if state.generators.is_empty()
        || iterable.tag().get_zero_extended_constant().is_some_and(|tag| tag != TAG_GENERATOR)
    {
        return ordinary(state, unit);
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while materializing an iterable".to_owned())?;
    let generator_bb = state
        .context
        .append_basic_block(function, "iterable_generator");
    let ordinary_bb = state
        .context
        .append_basic_block(function, "iterable_ordinary");
    let after_bb = state.context.append_basic_block(function, "iterable_ready");
    let is_generator = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            iterable.tag(),
            tag_const(state, TAG_GENERATOR),
            "iterable_is_generator",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_generator, generator_bb, ordinary_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(generator_bb);
    let mut generated = emit_drain_generator_limit(state, unit, iterable, limit)?.payload();
    if let Some(finalizer) = generator_finalizer {
        generated = state.builder.build_call(state.rt.get(finalizer), &[generated.into()], "generator_result")
            .map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or_else(|| format!("{finalizer} returned void"))?.into_float_value();
    }
    let generator_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing generator block".to_owned())?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(ordinary_bb);
    let materialized = ordinary(state, unit)?;
    let ordinary_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing iterable block".to_owned())?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let result = state
        .builder
        .build_phi(state.f64_type, "iterable_list")
        .map_err(builder_error)?;
    result.add_incoming(&[(&generated, generator_end), (&materialized, ordinary_end)]);
    Ok(result.as_basic_value().into_float_value())
}

/// `g.send(x)`, `g.close()`, `g.throw(E)`.
///
/// `send` is a step with a value: the pair `emit_generator_step` writes is what
/// the resumed `yield` evaluates to, so the whole of it is passing the argument
/// along. The other two raise *inside* the generator in CPython, and pyib has
/// no way to resume a body with an exception already in flight -- so both are
/// modelled as "the generator ends here", which is exactly what CPython does
/// for a body with no handler around its `yield`, and refused when any
/// generator in the program has one. `has_handlers` carries that fact.
///
/// `throw` puts the exception in flight and hands back `None`; the propagation
/// check the caller emits after every method call is what transfers to the
/// handler or returns. That is the same route a callee's exception takes.
pub(crate) fn emit_generator_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "send" => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("send() takes exactly one value, got {}", args.len()),
                ));
            }
            emit_generator_step_checked(
                state,
                unit,
                instruction,
                receiver,
                StepSent::Value(args[0].runtime),
                None,
            )
        }
        "throw" => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("throw() takes exactly 1 argument here, got {}", args.len()),
                ));
            }
            emit_raise_value(state, unit, args[0])?;
            emit_generator_step_checked(
                state,
                unit,
                instruction,
                receiver,
                StepSent::NoValue,
                None,
            )
        }
        "close" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("close() takes no arguments, got {}", args.len()),
                ));
            }
            emit_generator_close(state, unit, instruction, receiver)?;
            Ok(none_value(state))
        }
        other => Err(error_at(
            instruction,
            format!("'{other}' is not a method of a generator"),
        )),
    }
}

/// Close a generator/coroutine by throwing `GeneratorExit` into its suspended
/// frame when alive: swallows `GeneratorExit`/`StopIteration` and normal
/// return, raises `RuntimeError` if it ignores `GeneratorExit` and yields, and
/// propagates any other exception.
fn emit_generator_close<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    generator: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while closing a generator".to_owned())?;
    let id = emit_id_index(state, generator.payload(), "gen_close_id")?;
    let generation = emit_id_generation(state, generator.payload(), "gen_close_generation")?;
    let row_generation_slot =
        gen_i32_slot(state, state.gen_generation_ptr, id, "gen_close_generation_slot")?;
    let row_generation = state
        .builder
        .build_load(state.i32_type, row_generation_slot, "gen_close_row_generation")
        .map_err(builder_error)?
        .into_int_value();
    let same_occupant = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            generation,
            row_generation,
            "gen_close_same_occupant",
        )
        .map_err(builder_error)?;
    let done_flag_slot = gen_i32_slot(state, state.gen_done_flags_ptr, id, "gen_close_done_slot")?;
    let done_flag = state
        .builder
        .build_load(state.i32_type, done_flag_slot, "gen_close_done_flag")
        .map_err(builder_error)?
        .into_int_value();
    let still_running = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            done_flag,
            state.i32_type.const_zero(),
            "gen_close_still_running",
        )
        .map_err(builder_error)?;
    let alive = state
        .builder
        .build_and(same_occupant, still_running, "gen_close_alive")
        .map_err(builder_error)?;

    let live_bb = state.context.append_basic_block(function, "gen_close_live");
    let exc_bb = state.context.append_basic_block(function, "gen_close_exc");
    let swallow_bb = state.context.append_basic_block(function, "gen_close_swallow");
    let ok_bb = state.context.append_basic_block(function, "gen_close_ok");
    let ignored_bb = state.context.append_basic_block(function, "gen_close_ignored");
    let after_bb = state.context.append_basic_block(function, "gen_close_after");
    state
        .builder
        .build_conditional_branch(alive, live_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(live_bb);
    let gen_exit_code = state
        .exc_classes
        .builtin_code("GeneratorExit")
        .ok_or_else(|| "GeneratorExit missing from builtin exceptions".to_owned())?;
    let exit_msg = state
        .f64_type
        .const_float(string_id(state, "generator exit")? as f64);
    emit_raise_builtin_in_flight(
        state,
        state.i32_type.const_int(gen_exit_code, false),
        exit_msg,
    )?;
    let _ = emit_generator_step(state, generator, StepSent::NoValue)?;
    let exc_code = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcType)?, "gen_close_exc_code")
        .map_err(builder_error)?
        .into_int_value();
    let raised = state
        .builder
        .build_int_compare(inkwell::IntPredicate::NE, exc_code, state.i32_type.const_zero(), "gen_close_raised")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(raised, exc_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(exc_bb);
    let is_gen_exit = state
        .builder
        .build_call(
            state.exc_matches_fn,
            &[exc_code.into(), state.i32_type.const_int(gen_exit_code, false).into()],
            "gen_close_is_exit",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_exc_matches returned void".to_owned())?
        .into_int_value();
    let is_stop = state
        .builder
        .build_call(
            state.exc_matches_fn,
            &[exc_code.into(), state.i32_type.const_int(EXC_CODE_STOPITERATION, false).into()],
            "gen_close_is_stop",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_exc_matches returned void".to_owned())?
        .into_int_value();
    let swallow = state
        .builder
        .build_or(is_gen_exit, is_stop, "gen_close_do_swallow")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(swallow, swallow_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(swallow_bb);
    store_exc_type(state, state.i32_type.const_zero())?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(ok_bb);
    let done = emit_generator_done(state)?;
    state
        .builder
        .build_conditional_branch(done, after_bb, ignored_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(ignored_bb);
    emit_generator_finish(state, generator)?;
    let ignored_msg = state
        .f64_type
        .const_float(string_id(state, "generator ignored GeneratorExit")? as f64);
    emit_raise_builtin_in_flight(
        state,
        state.i32_type.const_int(EXC_CODE_RUNTIME, false),
        ignored_msg,
    )?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let _ = (unit, instruction);
    Ok(())
}

/// End a generator without resuming it: mark the row done and hand it back.
///
/// The live test is `emit_generator_step`'s -- a handle names a live occupant
/// only while the row's generation still matches and its done flag is clear --
/// because closing an exhausted generator, or a stale handle to a reused row,
/// has to be the no-op CPython's `close()` is rather than a second free of
/// someone else's frame.
fn emit_generator_finish<'ctx>(
    state: &mut CompilerState<'ctx>,
    generator: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while closing a generator".to_owned())?;
    let id = emit_id_index(state, generator.payload(), "gen_close_id")?;
    let generation = emit_id_generation(state, generator.payload(), "gen_close_generation")?;
    let row_generation_slot =
        gen_i32_slot(state, state.gen_generation_ptr, id, "gen_close_generation_slot")?;
    let row_generation = state
        .builder
        .build_load(state.i32_type, row_generation_slot, "gen_close_row_generation")
        .map_err(builder_error)?
        .into_int_value();
    let same_occupant = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            generation,
            row_generation,
            "gen_close_same_occupant",
        )
        .map_err(builder_error)?;
    let done_flag_slot = gen_i32_slot(state, state.gen_done_flags_ptr, id, "gen_close_done_slot")?;
    let done_flag = state
        .builder
        .build_load(state.i32_type, done_flag_slot, "gen_close_done_flag")
        .map_err(builder_error)?
        .into_int_value();
    let still_running = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            done_flag,
            state.i32_type.const_zero(),
            "gen_close_still_running",
        )
        .map_err(builder_error)?;
    let alive = state
        .builder
        .build_and(same_occupant, still_running, "gen_close_alive")
        .map_err(builder_error)?;
    let release_bb = state.context.append_basic_block(function, "gen_close_release");
    let after_bb = state.context.append_basic_block(function, "gen_close_after");
    state
        .builder
        .build_conditional_branch(alive, release_bb, after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(release_bb);
    emit_release_gen_row(state, id)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    Ok(())
}

/// Whether the last `emit_generator_step` finished the generator.
pub(crate) fn emit_generator_done<'ctx>(
    state: &CompilerState<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let done = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::GenDone)?, "gen_done")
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

pub(crate) fn emit_next<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.is_empty() || args.len() > 2 {
        return Err(format!(
            "next expected 1 or 2 arguments, got {}",
            args.len()
        ));
    }
    let generator = args[0].runtime;
    let default = if args.len() == 2 { Some(args[1]) } else { None };
    emit_generator_step_checked(state, unit, instruction, generator, StepSent::NoValue, default)
}

fn emit_generator_step_checked<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    generator: RuntimeValue<'ctx>,
    sent: StepSent<'ctx>,
    default: Option<StackValueInfo<'ctx>>,
) -> Result<RuntimeValue<'ctx>, String> {

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function for next()".to_owned())?;
    let entry = function
        .get_first_basic_block()
        .ok_or_else(|| "next() in a function with no entry block".to_owned())?;
    let (value_ptr, tag_ptr) = {
        let resume = state
            .builder
            .get_insert_block()
            .ok_or_else(|| "missing block for next()".to_owned())?;
        match entry.get_first_instruction() {
            Some(first) => state.builder.position_before(&first),
            None => state.builder.position_at_end(entry),
        }
        let vp = entry_alloca(state, state.f64_type, "next_value")?;
        let tp = entry_alloca(state, state.i32_type, "next_tag")?;
        state.builder.position_at_end(resume);
        (vp, tp)
    };

    let stepped = emit_generator_step(state, generator, sent)?;
    emit_propagation_check(state, unit, instruction)?;
    let done = emit_generator_done(state)?;
    let exhausted_bb = state.context.append_basic_block(function, "next_exhausted");
    let ok_bb = state.context.append_basic_block(function, "next_ok");
    let after_bb = state.context.append_basic_block(function, "next_after");
    state
        .builder
        .build_conditional_branch(done, exhausted_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(exhausted_bb);
    if let Some(default_val) = default {
        state
            .builder
            .build_store(value_ptr, default_val.runtime.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, default_val.runtime.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    } else if state.uses_exceptions {
        // A generator's return value becomes StopIteration's sole argument;
        // falling off the end (or stepping it again) has no arguments.
        let empty_bb = state
            .context
            .append_basic_block(function, "next_empty_return");
        let value_bb = state
            .context
            .append_basic_block(function, "next_return_value");
        let empty = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                stepped.tag(),
                tag_const(state, TAG_NONE),
                "next_return_none",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(empty, empty_bb, value_bb)
            .map_err(builder_error)?;
        for (block, has_value) in [(empty_bb, false), (value_bb, true)] {
            state.builder.position_at_end(block);
            let mut args = Vec::new();
            if has_value {
                push_value(state, unit, stepped)?;
                args.push(pop_value_info(state, unit)?);
            }
            let code = state
                .i32_type
                .const_int(crate::compiler::emit::exceptions::EXC_CODE_STOPITERATION, false);
            let exception =
                crate::compiler::emit::exceptions::emit_construct_exception(state, unit, code, &args)?;
            push_value(state, unit, exception)?;
            let exception = pop_value_info(state, unit)?;
            crate::compiler::emit::exceptions::emit_raise_value(state, unit, exception)?;
            crate::compiler::emit::exceptions::emit_raise_transfer(state, unit, instruction)?;
        }
    } else {
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "next_stopiteration_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(ok_bb);
    state
        .builder
        .build_store(value_ptr, stepped.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, stepped.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "next_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "next_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(value, tag))
}
