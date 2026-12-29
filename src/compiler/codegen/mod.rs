use super::*;
use crate::ir;
use inkwell::values::PhiValue;
use std::collections::{HashMap, HashSet};

pub(crate) mod dispatch;
mod gc;
mod inst;
mod numeric;
mod support;

pub(crate) use dispatch::{builtin_base_method_kinds, placeholder_instruction};
use dispatch::known_tag_of;
use dispatch::*;
pub(crate) use gc::has_function_safepoints;
use gc::*;
use inst::*;
pub(crate) use numeric::refuse_bigint;
use numeric::*;
pub(crate) use support::{complex_parts_globals, unboxed_complexes_in};
use support::*;

/// Structural facts shared by all emitted units of one finalized Program.
/// Rebuild for each compile attempt; never reuse across IR transformations.
pub(crate) struct CodegenFacts {
    range_dsts: HashSet<ir::ValueId>,
}

impl CodegenFacts {
    pub(crate) fn new(program: &ir::Program) -> Self {
        let _timer = crate::telemetry::Span::new("codegen_facts");
        // Preserve the existing program-wide ValueId census: this changes its
        // lifetime, not the range-row proof or its key space.
        let range_dsts = program
            .units()
            .filter_map(|(_, lowered)| match lowered {
                crate::ir::program::Lowered::Ok { func, .. } => Some(func),
                crate::ir::program::Lowered::Refused { .. }
                | crate::ir::program::Lowered::Skipped { .. } => None,
            })
            .flat_map(|func| func.blocks.iter())
            .flat_map(|block| block.insts.iter())
            .filter_map(|inst| match inst {
                ir::Inst::MakeRange { dst, .. } => Some(*dst),
                _ => None,
            })
            .collect();
        Self { range_dsts }
    }
}

// Codegen from the IR.
//
// This lives here rather than in `src/ir/` on purpose: the IR must not know
// about `inkwell`, because a pass being testable without an LLVM context is the
// whole reason it exists. Codegen is the consumer, so it sits with the rest of
// the emitter. It becomes `pyib-codegen` at the crate split.
//
// A unit reaches here only if `ir::lower_unit` accepted it and the verifier
// passed. Anything this cannot emit returns `Err`, and the caller falls back to
// the emitter -- so a gap here is a slower compile, never a wrong program.
//
// ONE DELIBERATE COMPROMISE. Arithmetic, comparison and calls are emitted by
// handing the operands to the *existing* emitter helpers through a scratch
// `UnitState`, rather than by building the float ops here. DESIGN.md wants
// codegen dumb -- one match arm per `Inst`, no dispatch decisions -- and this is
// not that yet.
//
// It is the right first step regardless. Those helpers carry semantics that are
// easy to get subtly wrong and expensive to debug through a differential test:
// `//` is a floored division rather than a truncated one, `+` has to dispatch to
// string concatenation on a runtime tag, and `==` has its own rule order.
// Reusing them makes the IR path *identical by construction* to the path it is
// replacing, which is what lets the whole suite be run both ways and compared.
// Replacing them with direct emission is a follow-up that can then be validated
// against a known-good baseline instead of against nothing.
//
// The IR itself has no operand stack. The scratch `UnitState` is an emission
// detail, used two values at a time and never across an instruction boundary.

/// The emitter helpers reached below all take a `UnitState`. Nothing in it is
/// meaningful here -- the stack is used as a two-slot scratchpad and the local
/// map is empty, because locals are resolved through `slots` instead.
fn scratch_unit<'ctx>(
    state: &CompilerState<'ctx>,
    func_name: &str,
) -> Result<UnitState<'ctx>, String> {
    let mut unit = helper_unit_state(state)?;
    unit.unit_name = func_name.to_owned();
    unit.module = func_name
        .split(':')
        .next()
        .unwrap_or("__main__")
        .to_owned();
    // `helper_unit_state` leaves `sp` uninitialised, which is safe for its
    // existing callers because none of them push. This one does, and an undef
    // `sp` means every push writes at a garbage offset and every pop reads one
    // back -- it showed up as `fib(40)` returning 40, because the comparison
    // driving the base case came back as noise.
    state
        .builder
        .build_store(unit.sp_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    Ok(unit)
}

/// A local's `(value, tag)` alloca pair. Always tagged: the IR carries no type
/// information yet, so nothing here can justify unboxing one.
pub(crate) struct Slot<'ctx> {
    pub(crate) value: PointerValue<'ctx>,
    pub(crate) tag: PointerValue<'ctx>,
}


/// Emit `unit` from the IR the `Program` already holds for it.
///
/// `Ok(false)` means "not this one" -- the caller emits it the old way. Only a
/// genuine failure after the point of no return is an `Err`.
///
/// `skipped` collects why a unit that *lowered* was still not emitted. Only
/// those are worth reporting: a unit the lowerer refused is already accounted
/// for by `Program::refusals`, while one that got past it and failed here is the
/// list to work down.
/// Emit `unit` from the IR the whole program lowered it to.
///
/// `Ok(None)` means it was emitted. `Ok(Some(reason))` means it did not lower,
/// or `can_emit` refused it, and `reason` is what the stub should report.
/// `Err` is a codegen failure that must propagate rather than fall back.
pub(crate) fn try_emit_from_ir<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &CodeUnit,
    spec: &SpecializationInfo,
    program: &ir::Program,
    facts: &CodegenFacts,
) -> Result<Option<String>, String> {
    // Lowering, verification and tag inference all happened once, for the whole
    // program, before this loop -- a unit's parameters cannot be inferred from
    // the unit alone. So this reads the answer rather than recomputing it, which
    // is also what stops a second consumer computing a different one.
    let (Some(func), Some(tags)) = (program.func(&unit.name), program.tags(&unit.name)) else {
        // The unit refused to lower; its reason is the stub's reason. A unit
        // that never lowered at all (a class body) never reaches here -- the
        // compile loop skips those before the emission loop.
        let reason = program
            .refusals()
            .find(|(name, _)| *name == unit.name)
            .map(|(_, refusal)| refusal.to_string())
            .unwrap_or_else(|| "it did not lower".to_owned());
        return Ok(Some(reason));
    };
    // A compile-time id -- an argparser's, so far -- is recovered by asking
    // which definition a use sees, so the answer is a third thing the program
    // hands out beside the IR and its tags.
    let empty_origins = ir::origin::Origins::default();
    let origins = program.origins(&unit.name).unwrap_or(&empty_origins);
    if let Err(reason) = can_emit(state, func, &unit.module, tags, origins, &facts.range_dsts) {
        return Ok(Some(reason));
    }
    // Call dispatch inside a function goes through the shared per-shape
    // helpers; a module body keeps it inline (see `outline`).
    let outline = std::mem::replace(&mut state.outline_calls, !func.is_module_body);
    let emitted = emit_func_from_ir(
        state,
        func,
        &unit.module,
        spec,
        tags,
        origins,
        program.degen(&unit.name),
        program.receivers(),
        program.fresh(),
        program.keeps_exceptions(),
        program.global_tags(),
    );
    state.outline_calls = outline;
    emitted?;
    Ok(None)
}

/// Whether a range-tagged value has a row in the range table to read its
/// bounds from.
///
/// `MakeRange` is the sole producer of `Range` tags and mints a row for every
/// value it tags, so a row exists for the whole set the analysis ever marks
/// `Range`; this is how `can_emit` proves the refusal above unreachable without
/// having to name the row itself. The shapes that reach a `GetIter`:
///
///  * the value *is* a `MakeRange` result -- anywhere in the program, since
///    `range_dsts` is collected from every unit. A value is one `ValueId` for
///    its whole function, and `emit_range_bounds` / the `ranges` map key off
///    it, so the block doesn't matter;
///  * a use that `origins` can follow back to such a result -- a load of a
///    sole-written global (its store could be in another function), a phi that
///    folded to one path, anything that crossed an edge as a value rather than
///    a parameter;
///  * a parameter. Its row was minted at a call site this function cannot see;
///    the tag could only have come from a `Range` argument, so the row exists;
///  * a local or global load. It reads a slot, which `origins` does not follow;
///    the slot held a `Range` the analysis already proved row-backed.
fn has_range_row(
    range_dsts: &HashSet<ir::ValueId>,
    func: &ir::Func,
    origins: &ir::origin::Origins,
    value: ir::ValueId,
) -> bool {
    // `range_dsts` is every `MakeRange` result in the whole program, so a
    // result minted in another function -- a module body a global was read back
    // from -- is in it. The `origins` hop is what gets from the *use* to that
    // result: a load of a sole-written global, a phi that folded to one path.
    //
    // A parameter, a local or global load, and an element read out of a
    // container are the shapes `origins` does not resolve: a `load items` reads
    // a slot, a `load global nums` reads a store that lives in a different
    // function, and `xs[1]` reads a buffer. All four are still row-backed --
    // the tag could only have come from a `Range` argument, or from a
    // `MakeRange` whose result something put in the container, and the payload
    // that reaches the loop is that row's id.
    //
    // The subscript arm was added when the element type of a global list built
    // by `append` started being inferred: `for n in xs[1]` over a list of
    // ranges had read as unknown and taken the runtime path, and the moment the
    // lattice could see it was a range this refusal was the only thing standing
    // in the way of the better one.
    range_dsts.contains(&value)
        || origins.of(value).is_some_and(|src| range_dsts.contains(&src))
        || func.blocks.iter().any(|block| block.params.contains(&value))
        || func.blocks.iter().any(|block| {
            block.insts.iter().any(|inst| match inst {
                ir::Inst::LoadLocal { dst, .. }
                | ir::Inst::LoadGlobal { dst, .. }
                | ir::Inst::Subscript { dst, .. } => *dst == value,
                _ => false,
            })
        })
}


pub(crate) fn emit_func_from_ir<'ctx>(
    state: &mut CompilerState<'ctx>,
    func: &ir::Func,
    module: &str,
    spec: &SpecializationInfo,
    tags: &ir::tags::TagInfo,
    origins: &ir::origin::Origins,
    degen: Option<&ir::degen::Degen>,
    // Whether a method keeps the receiver it was called on -- a whole-program
    // fact, and the only thing the region's escape analysis reads from outside
    // this function. Without it an instance passed to any method at all has to
    // be assumed to have left.
    receivers: &ir::escape::Receivers,
    // Whether a method hands back an allocation of its own, so a call result
    // can be owned by the caller rather than by nobody. The second
    // whole-program fact, and what makes `p = p.shifted(...)` reclaimable.
    fresh: &ir::escape::Fresh,
    // Whether any unit in the program keeps an exception past the handler that
    // caught it, which is what decides whether a finished handler may release
    // one -- see `escape::keeps_exceptions`.
    keeps_exceptions: bool,
    // What the whole program stores into each module global. A native-integer
    // loop promotes a global into a register for the length of the loop, which
    // is only exact where every unit agrees the name holds an int -- see
    // `int_loops`.
    global_tags: &ir::tags::GlobalTags,
) -> Result<(), String> {
    let function = *state
        .functions
        .get(&func.name)
        .ok_or_else(|| format!("missing function for IR unit {}", func.name))?;

    let entry = state.context.append_basic_block(function, "ir_entry");
    state.builder.position_at_end(entry);
    // Every generated return (including propagation from a helper) restores
    // these marks below. A direct module caller supplies the persistent roots.
    let gc_mark = if state.function_gc {
        Some(
            state
                .builder
                .build_call(state.rt.get("pyib_gc_roots_mark"), &[], "gc_frame_mark")
                .map_err(builder_error)?
                .try_as_basic_value()
                .unwrap_basic()
                .into_int_value(),
        )
    } else {
        None
    };
    let gc_depth = if state.function_gc && !func.is_module_body {
        Some(
            state
                .builder
                .build_call(
                    state.rt.get("pyib_gc_function_enter"),
                    &[],
                    "gc_frame_depth",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .unwrap_basic()
                .into_int_value(),
        )
    } else {
        None
    };

    // A generator's frame outlives the call, so it is heap memory reached
    // through the id this step was called with -- the only parameter it has.
    // `degen` is what makes a body emittable at all, so the two travel together.
    let (generator, degen) = match func.is_generator {
        true => {
            let info = state
                .generators
                .get(&func.name)
                .cloned()
                .ok_or_else(|| format!("{} is a generator with no frame layout", func.name))?;
            let id = function
                .get_nth_param(0)
                .ok_or_else(|| format!("generator {} has no id parameter", func.name))?
                .into_int_value();
            let degen =
                degen.ok_or_else(|| format!("{} suspends but degen did not run", func.name))?;
            (Some((info, emit_generator_frame(state, id)?)), Some(degen))
        }
        false => (None, None),
    };

    // Every local gets a pair of allocas in the entry block, which is what lets
    // mem2reg promote them. This is the SSA construction the lowerer skipped.
    //
    // Except in a generator, where the whole point is that the locals *survive*:
    // they are slots in the heap frame, at their `LocalId` -- which is also
    // where the call site stored the arguments, since the parameters are the
    // first locals. `degen`'s spills and iterator slots are locals like any
    // other, so they land in the frame for free, which is the entire reason a
    // spill was made an ordinary local rather than a construct of its own.
    let mut slots: Vec<Slot<'ctx>> = Vec::with_capacity(func.locals.len());
    let checked_locals: HashSet<&str> = func
        .blocks
        .iter()
        .flat_map(|block| &block.insts)
        .filter_map(|inst| match inst {
            ir::Inst::CheckBound { name, .. } => name.strip_prefix(ir::lower::UNBOUND_LOCAL_PREFIX),
            _ => None,
        })
        .collect();
    for (index, name) in func.locals.iter().enumerate() {
        let ident = sanitize_ident(name);
        if let Some((_, frame)) = &generator {
            slots.push(Slot {
                value: emit_frame_slot(
                    state,
                    frame.values,
                    state.f64_type.into(),
                    index,
                    &format!("{ident}_slot"),
                )?,
                tag: emit_frame_slot(
                    state,
                    frame.tags,
                    state.i32_type.into(),
                    index,
                    &format!("{ident}_tag_slot"),
                )?,
            });
            continue;
        }
        let value = entry_alloca(state, state.f64_type, &format!("{ident}_value"))?;
        let tag = entry_alloca(state, state.i32_type, &format!("{ident}_tag"))?;
        // Zeroed so a local read before its first store is a deterministic
        // `0`/TAG_FLOAT rather than whatever the frame held -- except a local
        // some read checks (`CheckBound` on `$local:name`, from CPython's
        // LOAD_FAST_CHECK), whose tag starts as TAG_UNSET so that read raises
        // UnboundLocalError until a store reaches it. Only those: TAG_UNSET in
        // every slot would be one more tag for every consumer of a slot to
        // tolerate, for reads CPython proved need no check.
        //
        // A generator's cannot be initialised here: this block runs again on
        // every resume, so it would wipe the state the frame exists to keep.
        // `emit_make_generator` zeroes every local's tag when it builds the
        // frame, and the checked ones are set to TAG_UNSET on the way into
        // resume point 0 (`unset_generator_locals` below).
        state
            .builder
            .build_store(value, state.f64_type.const_zero())
            .map_err(builder_error)?;
        let initial = if checked_locals.contains(name.as_str()) { TAG_UNSET } else { 0 };
        state
            .builder
            .build_store(tag, state.i32_type.const_int(initial, false))
            .map_err(builder_error)?;
        slots.push(Slot { value, tag });
    }

    // Parameters arrive as one `(value, tag)` pair each, in declaration order --
    // but not for a generator, which has none. Its arguments were written into
    // the frame's first slots when it was *built*, which is where the loop above
    // just pointed the parameter locals.
    if generator.is_none() {
        for index in 0..func.param_count {
            let value = function
                .get_nth_param((index * 2) as u32)
                .ok_or_else(|| format!("{} is missing parameter {index}", func.name))?
                .into_float_value();
            let tag = function
                .get_nth_param((index * 2 + 1) as u32)
                .ok_or_else(|| format!("{} is missing parameter tag {index}", func.name))?
                .into_int_value();
            state
                .builder
                .build_store(slots[index].value, value)
                .map_err(builder_error)?;
            state
                .builder
                .build_store(slots[index].tag, tag)
                .map_err(builder_error)?;
        }
        // `*args` is the pair after the named ones, carrying the tuple the call
        // site packed. It is bound here rather than in the loop because it is
        // not a parameter the lattice should treat as one.
        if let Some(local) = func.vararg {
            let index = func.param_count;
            let value = function
                .get_nth_param((index * 2) as u32)
                .ok_or_else(|| format!("{} is missing its *args pair", func.name))?
                .into_float_value();
            let tag = function
                .get_nth_param((index * 2 + 1) as u32)
                .ok_or_else(|| format!("{} is missing its *args tag", func.name))?
                .into_int_value();
            let slot = &slots[local.0 as usize];
            state.builder.build_store(slot.value, value).map_err(builder_error)?;
            state.builder.build_store(slot.tag, tag).map_err(builder_error)?;
        }
        if let Some(local) = func.kwarg {
            let index = func.param_count + usize::from(func.vararg.is_some());
            let value = function
                .get_nth_param((index * 2) as u32)
                .ok_or_else(|| format!("{} is missing its **kwargs pair", func.name))?
                .into_float_value();
            let tag = function
                .get_nth_param((index * 2 + 1) as u32)
                .ok_or_else(|| format!("{} is missing its **kwargs tag", func.name))?
                .into_int_value();
            let slot = &slots[local.0 as usize];
            state.builder.build_store(slot.value, value).map_err(builder_error)?;
            state.builder.build_store(slot.tag, tag).map_err(builder_error)?;
        }
    }

    // This frame's region, opened in the entry block so its mark dominates
    // every `Return` and needs no alloca to reach one.
    //
    // Two kinds of unit deliberately get none. A **module body**'s frame is the
    // program, so exiting it frees nothing that was not about to die anyway,
    // and its bindings are globals the analysis already reports as escaping. A
    // **generator**'s frame outlives each step by construction: a value the
    // analysis calls frame-local is still reachable from a local after the next
    // resume, so freeing at the step's return would be a use-after-free. Both
    // are exclusions of the region, not of the analysis -- see DESIGN.md#memory.
    // The `enumerate`/`zip` calls this function consumes directly as a `for`
    // target, found by the pre-scan in `enumerate_index_loops`. A call that
    // qualifies is never built: the loop below iterates its (already
    // materialised) source list by index, so the region must not free what the
    // call's dst names either -- that is the *source*, which the caller holds.
    let (call_loops, for_iter_call) = enumerate_index_loops(func);
    // The complex values whose readers all take the two parts, so no row is
    // built for them at all -- see `unboxed_complexes`.
    let unboxed_complex = unboxed_complexes_in(state, module, func, tags);
    // Where a finished handler may hand its exception's row back. DESIGN.md#memory's
    // first open leak; `escape::handled_exceptions` carries the proof.
    let released_exceptions =
        ir::escape::handled_exceptions(func, tags, receivers, keeps_exceptions);
    let mut region = frame_region(state, func, tags, receivers, fresh, module)?;
    for call in call_loops.keys() {
        region.temporaries.remove(call);
    }
    // Function safepoints additionally require a rooted direct module caller
    // at runtime. Keep the previous module-only behavior in the control mode.
    let safepoints = if func.is_module_body || state.function_gc {
        safepoint_blocks(func, tags)
    } else {
        BTreeSet::new()
    };

    // Before the branch below, not after: `helper_unit_state` builds its
    // allocas at the builder's current position, and appending them once the
    // entry block already had its terminator left the block malformed --
    // "does not have terminator", because the last instruction was an alloca.
    let mut scratch = scratch_unit(state, &func.name)?;
    // Preserve analysis facts for the scratch unit. Checked arithmetic now
    // uses the result tag (or native integer proof), independently of offsets.
    scratch.integer_ops = spec.integer_ops.clone();

    // The loops in this function that can run on `i64` even where the function
    // as a whole cannot -- `int_loops`, and DESIGN.md#performance finding 9. Planned before
    // the blocks exist, because the plan is what decides whose parameters get
    // tagged phis: a region carries its own in allocas instead.
    let int_regions = int_loops::plan(func, tags, &for_iter_call, module, global_tags);
    let int_iterators = int_loops::iterator_values(func);
    let mut int_slots: HashMap<ir::BlockId, int_loops::IntLoopSlots<'ctx>> = HashMap::new();
    for (header, region) in &int_regions {
        int_slots.insert(
            *header,
            int_loops::build_slots(state, func, region, &int_iterators)?,
        );
    }
    // Which region each block belongs to, by its header. A region's blocks are
    // emitted twice: tagged, here, as any other block, and as `i64` by
    // `int_loops::emit` -- the tagged loop runs whenever the native one cannot
    // be entered or has to be replayed.
    let int_region_of: HashMap<ir::BlockId, ir::BlockId> = int_regions
        .iter()
        .flat_map(|(header, region)| region.blocks.iter().map(move |id| (*id, *header)))
        .collect();

    // An iterator's state is three allocas, exactly as the emitter keeps it.
    // Keyed by the IR value naming the iterator, and propagated along edges in
    // `wire_edge` -- that value crosses a block boundary as a *parameter*, so
    // the header and the body call the same iterator by different names, and
    // without the propagation the body would step a fresh unwritten one and
    // loop forever.
    let mut iters: HashMap<ir::ValueId, IteratorSlots<'ctx>> = HashMap::new();
    // A range's real bounds, in the same block. Every `MakeRange` also mints a
    // row in the runtime range table (its payload is the row id), so these
    // compile-time values are only a shortcut for the common case -- a range
    // that crossed an edge arrives as a different value and reads its bounds
    // back out of the table instead. `can_emit` has already checked the value
    // is iterable here.
    let mut ranges: HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>)> =
        HashMap::new();
    // The parser ids this function mints, keyed by the value that built each.
    // Unlike the two above it is not read through the value a use holds but
    // through the *definition* that value resolves to, which is what lets it
    // survive an edge and a global -- see `ir::origin`.
    let mut argparsers: HashMap<ir::ValueId, usize> = HashMap::new();
    // The delimiter a `csv.writer(f, delimiter=...)` / `csv.DictWriter` was built
    // with, keyed by the value that built it, so a later `writerow` on that value
    // writes with the same delimiter. Tracked here rather than in the runtime
    // writer row, which holds only the file.
    let mut csv_delimiters: HashMap<ir::ValueId, u64> = HashMap::new();
    // The `enumerate`/`zip` calls this function consumes directly as a `for`
    // target, lowered as index loops. `enumerate_sources` carries the
    // (already-materialised) source lists from the call's own block to the loop
    // header, where they subscript; `index_loops` carries the counter from the
    // loop header to the body's unpacking subscripts.
    let mut enumerate_sources: HashMap<ir::ValueId, Vec<RuntimeValue<'ctx>>> = HashMap::new();
    let mut index_loops: HashMap<ir::ValueId, (FloatValue<'ctx>, Vec<RuntimeValue<'ctx>>)> =
        HashMap::new();
    // `(re, im)` for every complex the pre-scan proved needs no row. Keyed by
    // the value that produced them, and read only inside that value's own
    // block: a value that crosses an edge is not in `unboxed_complex`.
    let mut complex_parts: HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)> =
        HashMap::new();

    // Blocks up front, so a jump can name one that has not been emitted.
    let blocks: Vec<BasicBlock<'ctx>> = (0..func.blocks.len())
        .map(|index| {
            state
                .context
                .append_basic_block(function, &format!("ir_bb{index}"))
        })
        .collect();
    // A generator re-enters where it left off, which is the one thing `degen`
    // deliberately did *not* turn into IR: the switch is keyed on resume points
    // rather than on values, so a `Switch` terminator over blocks would say the
    // same thing as this list and cost a construct. Every resume block takes no
    // parameters -- the pass emptied them -- so the switch lands at the top of
    // one with nothing to supply.
    // Resume point 0 is the body's first step, and the one place a generator
    // can start the locals its checked reads look at as unset: in a block of
    // its own, between the dispatch and the body. Parameters are skipped --
    // the call site already stored the arguments in their slots.
    let body_start = |degen: &ir::degen::Degen| blocks[degen.resume_blocks.first().map_or(0, |b| b.0 as usize)];
    let unset_generator_locals: Vec<usize> = match &generator {
        Some(_) => func.locals.iter().enumerate()
            .filter(|(index, name)| checked_locals.contains(name.as_str())
                && *index >= func.param_count
                && func.vararg.map_or(true, |local| local.0 as usize != *index)
                && func.kwarg.map_or(true, |local| local.0 as usize != *index))
            .map(|(index, _)| index)
            .collect(),
        None => Vec::new(),
    };
    let first_step = match (&generator, degen) {
        (Some(_), Some(degen)) if !unset_generator_locals.is_empty() => {
            let entry = state.builder.get_insert_block().ok_or("no generator entry block")?;
            let init = state.context.append_basic_block(function, "ir_gen_unset_locals");
            state.builder.position_at_end(init);
            for index in &unset_generator_locals {
                state.builder.build_store(slots[*index].tag, tag_const(state, TAG_UNSET))
                    .map_err(builder_error)?;
            }
            state.builder.build_unconditional_branch(body_start(degen)).map_err(builder_error)?;
            state.builder.position_at_end(entry);
            Some(init)
        }
        _ => None,
    };
    let mut pending_throw_blocks: Vec<(BasicBlock<'ctx>, Option<(ir::BlockId, Vec<ir::types::LocalId>)>)> = Vec::new();
    match (&generator, degen) {
        (Some((_, _)), Some(degen)) => {
            let entry_bb = state.builder.get_insert_block().ok_or("no generator entry block")?;
            let mut make_check = |index: usize, block: ir::BlockId, normal: BasicBlock<'ctx>| -> Result<BasicBlock<'ctx>, String> {
                let check_bb = state.context.append_basic_block(function, &format!("ir_gen_check{index}"));
                let throw_bb = state.context.append_basic_block(function, &format!("ir_gen_throw{index}"));
                state.builder.position_at_end(check_bb);
                let exc_code = state
                    .builder
                    .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcType)?, "gen_resume_exc")
                    .map_err(builder_error)?
                    .into_int_value();
                let is_throw = state
                    .builder
                    .build_int_compare(inkwell::IntPredicate::NE, exc_code, state.i32_type.const_zero(), "gen_is_throw")
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_throw, throw_bb, normal)
                    .map_err(builder_error)?;
                let handler = if index == 0 {
                    None
                } else {
                    degen.throw_handlers.get(&block).cloned()
                };
                pending_throw_blocks.push((throw_bb, handler));
                Ok(check_bb)
            };
            if degen.resume_blocks.len() > 1 {
                let resume = state
                    .builder
                    .build_load(
                        state.i32_type,
                        generator.as_ref().unwrap().1.state_ptr,
                        "ir_gen_resume",
                    )
                    .map_err(builder_error)?
                    .into_int_value();
                let mut cases: Vec<(IntValue<'ctx>, BasicBlock<'ctx>)> = Vec::with_capacity(degen.resume_blocks.len());
                for (index, block) in degen.resume_blocks.iter().enumerate() {
                    let target = match (index, first_step) {
                        (0, Some(init)) => init,
                        _ => blocks[block.0 as usize],
                    };
                    let check_bb = make_check(index, *block, target)?;
                    cases.push((state.i32_type.const_int(index as u64, false), check_bb));
                }
                state.builder.position_at_end(entry_bb);
                state
                    .builder
                    .build_switch(resume, blocks[0], &cases)
                    .map_err(builder_error)?;
            } else {
                let normal = first_step.unwrap_or(blocks[0]);
                let check_bb = make_check(0, degen.resume_blocks[0], normal)?;
                state.builder.position_at_end(entry_bb);
                state
                    .builder
                    .build_unconditional_branch(check_bb)
                    .map_err(builder_error)?;
            }
        }
        // A generator with no suspension at all -- `if False: yield 1` is one --
        // has a single resume point, and a switch of one case is a branch.
        _ => {
            state
                .builder
                .build_unconditional_branch(first_step.unwrap_or(blocks[0]))
                .map_err(builder_error)?;
        }
    }
    // Block parameters become phi nodes, one pair each: a value and a tag.
    //
    // Created for every block before any is filled, because an incoming edge can
    // arrive from a block emitted later -- a loop's back edge always does. Phis
    // must also be the first instructions in their block, and building them all
    // now is what guarantees it: `position_at_end` below appends after them.
    let mut phis: Vec<Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>> = Vec::with_capacity(blocks.len());
    let mut int_entered: HashMap<ir::BlockId, PhiValue<'ctx>> = HashMap::new();
    for (index, block) in func.blocks.iter().enumerate() {
        state.builder.position_at_end(blocks[index]);
        let mut block_phis = Vec::with_capacity(block.params.len());
        for param in &block.params {
            let value = state
                .builder
                .build_phi(state.f64_type, &format!("ir_p{}_value", param.0))
                .map_err(builder_error)?;
            let tag = state
                .builder
                .build_phi(state.i32_type, &format!("ir_p{}_tag", param.0))
                .map_err(builder_error)?;
            block_phis.push((value, tag));
        }
        phis.push(block_phis);
        // A native loop's header also asks whether this entry came from
        // outside the loop. Its incomings are filled once every block is
        // emitted, from the header's predecessors (see below).
        if int_regions.contains_key(&ir::BlockId(index as u32)) {
            let entered = state
                .builder
                .build_phi(state.context.bool_type(), &format!("ir_bb{index}_entered"))
                .map_err(builder_error)?;
            int_entered.insert(ir::BlockId(index as u32), entered);
        }
    }

    for (throw_bb, handler) in pending_throw_blocks {
        state.builder.position_at_end(throw_bb);
        match handler {
            Some((hblock, hlocals)) => {
                let target_phis = &phis[hblock.0 as usize];
                for (local, (phi_v, phi_t)) in hlocals.iter().zip(target_phis.iter()) {
                    let slot = &slots[local.0 as usize];
                    let v = state
                        .builder
                        .build_load(state.f64_type, slot.value, "throw_arg_v")
                        .map_err(builder_error)?
                        .into_float_value();
                    let t = state
                        .builder
                        .build_load(state.i32_type, slot.tag, "throw_arg_t")
                        .map_err(builder_error)?
                        .into_int_value();
                    phi_v.add_incoming(&[(&v, throw_bb)]);
                    phi_t.add_incoming(&[(&t, throw_bb)]);
                }
                state
                    .builder
                    .build_unconditional_branch(blocks[hblock.0 as usize])
                    .map_err(builder_error)?;
            }
            None => {
                state
                    .builder
                    .build_store(
                        emit_exec_field_ptr(state, ExecField::GenDone)?,
                        state.i32_type.const_int(1, false),
                    )
                    .map_err(builder_error)?;
                emit_exc_return(state)?;
            }
        }
    }

    // One landing pad per block that has a handler -- not per raise site and not
    // per exception-table target, which is what the emitter keys them on.
    //
    // The pad is the single LLVM predecessor of the handler for this block, so
    // the handler's phis take exactly one incoming per raising block however
    // many raises it contains. It is created here and filled below, because a
    // raise can be emitted from inside a helper long before the block ends.
    let pads: Vec<Option<BasicBlock<'ctx>>> = func
        .blocks
        .iter()
        .enumerate()
        .map(|(index, block)| {
            block
                .handler
                .as_ref()
                .map(|_| state.context.append_basic_block(function, &format!("ir_pad{index}")))
        })
        .collect();

    // The LLVM blocks the *tagged* emission of each native loop produced, by
    // header: an edge into the header from one of them is a back edge, and
    // every other edge is an entry. Blocks are only ever appended, so what one
    // IR block added is everything after the last block seen before it.
    let mut int_tagged_blocks: HashMap<ir::BlockId, HashSet<BasicBlock<'ctx>>> = int_regions
        .iter()
        .map(|(header, region)| {
            (
                *header,
                region
                    .blocks
                    .iter()
                    .map(|id| blocks[id.0 as usize])
                    .collect(),
            )
        })
        .collect();
    let mut int_replays: HashSet<BasicBlock<'ctx>> = HashSet::new();
    let mut last_seen = function.get_last_basic_block();
    let mut open_region: Option<ir::BlockId> = None;
    let absorb = |last_seen: &mut Option<BasicBlock<'ctx>>,
                  into: Option<&mut HashSet<BasicBlock<'ctx>>>| {
        let mut next = match last_seen {
            Some(block) => block.get_next_basic_block(),
            None => function.get_first_basic_block(),
        };
        let mut into = into;
        while let Some(block) = next {
            if let Some(set) = into.as_mut() {
                set.insert(block);
            }
            *last_seen = Some(block);
            next = block.get_next_basic_block();
        }
    };

    for (index, block) in func.blocks.iter().enumerate() {
        let id = ir::BlockId(index as u32);
        if !int_regions.is_empty() {
            absorb(
                &mut last_seen,
                open_region.and_then(|header| int_tagged_blocks.get_mut(&header)),
            );
            open_region = int_region_of.get(&id).copied();
        }
        // A native-integer loop's `i64` copy is emitted from its header: the
        // header's block dispatches between it and the tagged loop, whose header
        // continues in a block of its own.
        let mut start = blocks[index];
        if let Some(region) = int_regions.get(&id) {
            let region_slots = int_slots
                .get_mut(&id)
                .ok_or_else(|| format!("{}: {id} has no i64 loop slots", func.name))?;
            let entered = *int_entered
                .get(&id)
                .ok_or_else(|| format!("{}: {id} has no entry phi", func.name))?;
            let entry = int_loops::emit(
                state,
                &scratch,
                func,
                tags,
                region,
                region_slots,
                &blocks,
                &phis,
                &slots,
                &int_iterators,
                &origins,
                &iters,
                function,
                entered,
            )?;
            // The `i64` copy is not the tagged loop: none of its blocks is a
            // back edge, and its replays are marked as such below.
            absorb(&mut last_seen, None);
            int_replays.extend(entry.replays);
            if let Some(set) = int_tagged_blocks.get_mut(&id) {
                set.insert(entry.tagged);
            }
            start = entry.tagged;
        }
        state.builder.position_at_end(start);
        // The emitter's raise machinery finds its landing pad through the unit's
        // exception table, so this block's pad is installed as a table of one
        // covering every offset. Every propagation check and every transfer the
        // helpers emit while this block is being built then lands there, without
        // any of them knowing about the IR.
        //
        // An empty table for a block with no handler is exactly right: that is
        // what makes `covering_entry` answer `None`, and the helpers return out
        // of the function with the exception still in flight.
        scratch.exc_table.clear();
        scratch.exc_landing_pads.clear();
        scratch.exc_handler_info.clear();
        if let (Some(handler), Some(pad)) = (block.handler.as_ref(), pads[index]) {
            scratch.exc_table.push(ExceptionEntry {
                start: 0,
                end: usize::MAX,
                target: handler.block.0 as usize,
                depth: 0,
                lasti: false,
            });
            scratch
                .exc_landing_pads
                .insert(handler.block.0 as usize, pad);
        }
        // A value never escapes its block: whatever a successor needs arrives as
        // that successor's parameter. So the map is per block, seeded with the
        // phis, and a stale entry cannot be reached.
        let mut values: HashMap<ir::ValueId, RuntimeValue<'ctx>> = HashMap::new();
        for (param, (value, tag)) in block.params.iter().zip(&phis[index]) {
            values.insert(
                *param,
                RuntimeValue::new(
                    value.as_basic_value().into_float_value(),
                    tag.as_basic_value().into_int_value(),
                ),
            );
        }
        // Before the block's own instructions, so the free covers everything
        // the previous iteration allocated and the mark covers everything this
        // one is about to.
        region.begin_iteration(state, ir::BlockId(index as u32))?;
        // The collector's turn at a supported loop header. Index-loop sources ride
        // beside the params: only the first is the iterator the params name,
        // and the rest are read by the body alone (see the GC-stress find in
        // `enumerate_index_loops`).
        if safepoints.contains(&ir::BlockId(index as u32)) {
            let mut extra: Vec<RuntimeValue<'ctx>> = Vec::new();
            if let ir::Terminator::ForIter { iter, .. } = &block.term {
                if let Some(call) = for_iter_call.get(iter) {
                    if let Some(sources) = enumerate_sources.get(call) {
                        extra = sources.clone();
                    }
                }
            }
            emit_safepoint(
                state,
                &values,
                &block.params,
                &extra,
                &slots,
                func.is_module_body,
            )?;
        }

        let dict_updates = ir::dict_updates::plan(
            &block.insts,
            |value| tags.tag(value) == ir::tags::Tag::Dict,
            state.uses_objects(),
        );
        let mut dict_indices = HashMap::new();
        let array_fusions = if state.new_optimizations && !func.is_generator && block.handler.is_none() {
            ir::numpy_fusion::plan(&block.insts, |value| tags.tag(value), block.term.used_values())
        } else { HashMap::new() };
        let fused_products: HashSet<_> = array_fusions.values().map(|plan| plan.multiply_at).collect();
        let element_reads = if state.new_optimizations && !func.is_generator && block.handler.is_none() {
            ir::numpy_fusion::plan_elements(&block.insts, |value| tags.tag(value), block.term.used_values())
        } else { HashMap::new() };
        let fused_subscripts: HashSet<_> = element_reads.values().map(|plan| plan.subscript_at).collect();
        for (at, inst) in block.insts.iter().enumerate() {
            if fused_products.contains(&at) || fused_subscripts.contains(&at) { continue; }
            if let Some(plan) = element_reads.get(&at) {
                let array = lookup(&values, plan.array, &func.name)?;
                let index = lookup(&values, plan.index, &func.name)?;
                refuse_bigint(state, index, "indexing")?;
                let result = emit_array_element_number(state, &mut scratch, array, index, plan.want_int)?;
                values.insert(plan.dst, result);
                continue;
            }
            if let Some(plan) = array_fusions.get(&at) {
                let array = lookup(&values, plan.array, &func.name)?;
                let scale = lookup(&values, plan.scale, &func.name)?;
                let addend = lookup(&values, plan.addend, &func.name)?;
                let result = emit_array_scale_add(state, array, scale, addend)?;
                region.track(state, plan.dst, result)?;
                values.insert(plan.dst, result);
                continue;
            }
            // Only direct module calls grant collection in the callee. Other
            // call paths may have unenumerated function or C runtime frames.
            let root_call = state.function_gc
                && func.is_module_body
                && call_loops.is_empty()
                && matches!(inst, ir::Inst::CallStatic { .. });
            if root_call {
                // A scalar marker distinguishes an authorized call with no
                // heap roots from a callback with no registered caller.
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_gc_root_push"),
                        &[
                            state.f64_type.const_zero().into(),
                            state.i32_type.const_int(TAG_NONE, false).into(),
                        ],
                        "",
                    )
                    .map_err(builder_error)?;
                // IR values are block-local: successor uses arrive through
                // edge arguments, which the terminator includes in its uses.
                let mut live = BTreeSet::new();
                live.extend(block.term.used_values());
                live.extend(block.handler.iter().flat_map(|h| h.args.iter().copied()));
                for later in block.insts[at..].iter().rev() {
                    if let Some(dst) = later.defined_value() {
                        live.remove(&dst);
                    }
                    live.extend(later.used_values());
                }
                for id in live {
                    push_gc_root(state, lookup(&values, id, &func.name)?)?;
                }
                push_gc_slots(state, &slots)?;
                state
                    .builder
                    .build_call(state.rt.get("pyib_gc_roots_preserve"), &[], "")
                    .map_err(builder_error)?;
            }
            emit_inst(
                state,
                &mut scratch,
                func,
                inst,
                (ir::BlockId(index as u32), at),
                &region,
                &slots,
                &mut values,
                &dict_updates,
                &mut dict_indices,
                &mut iters,
                &mut ranges,
                &mut argparsers,
                &mut csv_delimiters,
                &call_loops,
                &mut enumerate_sources,
                &mut index_loops,
                &unboxed_complex,
                &mut complex_parts,
                &released_exceptions,
                origins,
                tags,
                degen,
            )?;
            // The scalar side of a comparison that branched on an array
            // operand: store its answer beside the array side's and join.
            if let Some((join, payload, tag)) = state.pending_compare_join.take() {
                if let ir::Inst::SetAttr { .. } = inst {
                    if !block_has_terminator(state) {
                        state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                    }
                    state.builder.position_at_end(join);
                }
                if let ir::Inst::Cmp { dst, .. } | ir::Inst::GetAttr { dst, .. } | ir::Inst::CallMethod { dst, .. } = inst {
                    if !block_has_terminator(state) {
                        let scalar = lookup(&values, *dst, &func.name)?;
                        state.builder.build_store(payload, scalar.payload()).map_err(builder_error)?;
                        state.builder.build_store(tag, scalar.tag()).map_err(builder_error)?;
                        state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                    }
                    state.builder.position_at_end(join);
                    let payload = state.builder.build_load(state.f64_type, payload, "untyped_cmp_merged")
                        .map_err(builder_error)?.into_float_value();
                    let tag = state.builder.build_load(state.i32_type, tag, "untyped_cmp_merged_tag")
                        .map_err(builder_error)?.into_int_value();
                    values.insert(*dst, RuntimeValue::new(payload, tag));
                }
            }
            if matches!(inst, ir::Inst::BuildMap { .. } | ir::Inst::BuildConstKeyMap { .. }
                | ir::Inst::BuildSet { .. } | ir::Inst::SetAdd { .. } | ir::Inst::SetUpdate { .. }) {
                emit_propagation_check(state, &scratch, &placeholder_instruction("CALL", 0))?;
            }
            if root_call {
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_gc_roots_restore"),
                        &[gc_mark.unwrap().into()],
                        "",
                    )
                    .map_err(builder_error)?;
            }
        }
        emit_terminator(
            state,
            &mut scratch,
            func,
            &block.term,
            &blocks,
            &phis,
            &values,
            &mut iters,
            &func.name,
            generator.as_ref().map(|(_, frame)| frame.state_ptr),
            degen,
            &region,
            &slots,
            &for_iter_call,
            &enumerate_sources,
            &mut index_loops,
        )?;

        // The pad, once the block that raises into it is complete: it hands the
        // handler what the exception table said it inherits and branches there.
        // Filled last because its arguments are this block's values, and the
        // values map is only complete now.
        if let (Some(handler), Some(pad)) = (block.handler.as_ref(), pads[index]) {
            state.builder.position_at_end(pad);
            if let Some(mark) = gc_mark {
                state
                    .builder
                    .build_call(state.rt.get("pyib_gc_roots_restore"), &[mark.into()], "")
                    .map_err(builder_error)?;
            }
            wire_edge(
                state,
                func,
                &phis,
                handler.block,
                &handler.args,
                &values,
                &mut iters,
                &func.name,
            )?;
            state
                .builder
                .build_unconditional_branch(blocks[handler.block.0 as usize])
                .map_err(builder_error)?;
        }
    }

    if !int_regions.is_empty() {
        absorb(
            &mut last_seen,
            open_region.and_then(|header| int_tagged_blocks.get_mut(&header)),
        );
    }
    // Each native loop's `entered` phi: true on an edge from outside the loop,
    // false on the tagged loop's back edges and on a replay. Read off the
    // header's uses, which are exactly its predecessors' branches -- one per
    // edge, as a phi wants.
    for (header, entered) in &int_entered {
        let inside = &int_tagged_blocks[header];
        let mut next = blocks[header.0 as usize].get_first_use();
        while let Some(edge) = next {
            next = edge.get_next_use();
            let inkwell::values::AnyValueEnum::InstructionValue(branch) = edge.get_user() else {
                continue;
            };
            let Some(from) = branch.get_parent() else {
                continue;
            };
            let outside = !inside.contains(&from) && !int_replays.contains(&from);
            entered.add_incoming(&[(
                &state.context.bool_type().const_int(outside as u64, false),
                from,
            )]);
        }
    }

    // Helpers can emit early returns for pending exceptions. Inspect the
    // completed LLVM function so none can leave a root scope or depth behind.
    if let Some(mark) = gc_mark {
        for block in function.get_basic_blocks() {
            if let Some(end) = block.get_terminator() {
                if end.get_opcode() == inkwell::values::InstructionOpcode::Return {
                    state.builder.position_before(&end);
                    state
                        .builder
                        .build_call(state.rt.get("pyib_gc_roots_restore"), &[mark.into()], "")
                        .map_err(builder_error)?;
                    if let Some(depth) = gc_depth {
                        state
                            .builder
                            .build_call(state.rt.get("pyib_gc_function_leave"), &[depth.into()], "")
                            .map_err(builder_error)?;
                    }
                }
            }
        }
    }

    Ok(())
}

/// Wire one edge's arguments into its target's phis.
///
/// The incoming block is read from the builder rather than assumed to be the
/// one this started in: emitting an instruction can split the block -- `+` on
/// unknown tags branches to choose between string concatenation and a float add
/// -- so by the time the terminator is reached, control may be leaving a
/// different block than it entered.
fn wire_edge<'ctx>(
    state: &CompilerState<'ctx>,
    func: &ir::Func,
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    target: ir::BlockId,
    args: &[ir::ValueId],
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    iters: &mut HashMap<ir::ValueId, IteratorSlots<'ctx>>,
    func_name: &str,
) -> Result<(), String> {
    let incoming = state
        .builder
        .get_insert_block()
        .ok_or_else(|| format!("{func_name}: no current block while wiring an edge"))?;
    let params = &func.blocks[target.0 as usize].params;
    for (index, arg) in args.iter().enumerate() {
        let (value_phi, tag_phi) = phis[target.0 as usize][index];
        let runtime = lookup(values, *arg, func_name)?;
        value_phi.add_incoming(&[(&runtime.payload(), incoming)]);
        tag_phi.add_incoming(&[(&runtime.tag(), incoming)]);
        // An iterator arriving as a parameter is the same iterator, so it keeps
        // the same slots. Without this the body would step a fresh, unwritten
        // one and loop forever.
        if let (Some(state_slots), Some(param)) = (iters.get(arg).copied(), params.get(index)) {
            iters.insert(*param, state_slots);
        }
    }
    Ok(())
}

/// The shared `(value, tag)` pointers backing a module global.
///
/// Resolved through the alias map, so `from m import LIMIT` reaches *m*'s
/// storage rather than a same-named one here. `can_emit` has already checked
/// the key exists, which is what makes the miss unreachable.
pub(crate) fn global_slot<'ctx>(
    state: &CompilerState<'ctx>,
    scratch: &UnitState<'ctx>,
    name: &str,
) -> Result<(PointerValue<'ctx>, PointerValue<'ctx>), String> {
    let key = resolve_ir_name(state, &scratch.module, name);
    state
        .module_globals
        .get(&key)
        .copied()
        .ok_or_else(|| format!("no module global '{key}' after can_emit accepted it"))
}

/// The imaginary-part slot of a global carried as two doubles, or `None` for an
/// ordinary one-slot global.
///
/// The set is the whole program's -- see `complex_globals` in `entry.rs` -- so
/// every load and store of a name gets the same answer, in whatever unit it is
/// emitted. That is the invariant the representation rests on: a slot pair is
/// only ever written as parts and only ever read as parts.
fn complex_global_slot<'ctx>(
    state: &CompilerState<'ctx>,
    scratch: &UnitState<'ctx>,
    name: &str,
) -> Option<PointerValue<'ctx>> {
    let key = resolve_ir_name(state, &scratch.module, name);
    state.complex_globals.get(&key).copied()
}

fn lookup<'ctx>(
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    id: ir::ValueId,
    func_name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    values
        .get(&id)
        .copied()
        .ok_or_else(|| format!("{func_name}: {id} is not defined in this block"))
}


fn emit_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    value: &ir::Const,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(match value {
        ir::Const::None => none_value(state),
        ir::Const::NotImplemented => RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_NOTIMPLEMENTED),
        ),
        ir::Const::Bool(flag) => RuntimeValue::new(
            state.f64_type.const_float(f64::from(u8::from(*flag))),
            tag_const(state, TAG_BOOL),
        ),
        ir::Const::Int(number) => RuntimeValue::new(
            state.f64_type.const_float(crate::numeric::integer_payload(*number)?),
            tag_const(state, TAG_INT),
        ),
        ir::Const::BigInt(decimal) => emit_bigint_literal(state, decimal)?,
        ir::Const::Float(number) => RuntimeValue::new(
            state.f64_type.const_float(*number),
            tag_const(state, TAG_FLOAT),
        ),
        // Never read: `MakeFunction` is the only consumer, and it discards it.
        // The emitter pushes the same placeholder here.
        ir::Const::CodeObject(_) => RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_FLOAT),
        ),
        // Built element by element rather than carried across as a literal:
        // the elements are constants themselves, so this emits each one and
        // hands the lot to the sequence builder. Building here rather than
        // pushing the elements and letting `BuildSeq` pop them back is what
        // makes a long literal work: the operand stack is a fixed
        // `STACK_DEPTH` array, and a constant tuple has no bound -- `xs =
        // [...]` over more than a thousand items compiles to one `LOAD_CONST`
        // of the whole tuple. The emitter builds its constant tuples the same
        // way, in `emit_const_array_tuple`.
        ir::Const::Tuple(items) => {
            let mut elements = Vec::with_capacity(items.len());
            for item in items {
                elements.push(emit_const(state, scratch, item)?);
            }
            emit_build_sequence_value(state, scratch, &elements, TAG_TUPLE)?
        }
        ir::Const::Str(text) if text == ir::lower::UNSET_MARK => RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_UNSET),
        ),
        ir::Const::Str(text) => {
            // Interned by `collect_string_constants` before any unit compiles,
            // and every string in the IR came from a `LOAD_CONST`, so a miss is
            // a bug rather than a runtime condition.
            let id = string_id(state, text)?;
            runtime_string_value(state, id)?
        }
        ir::Const::Complex(re, im) => {
            let id = state
                .builder
                .build_call(
                    state.rt.get("pyib_complex_new"),
                    &[
                        state.f64_type.const_float(*re).into(),
                        state.f64_type.const_float(*im).into(),
                    ],
                    "complex_const",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
                .into_float_value();
            RuntimeValue::new(id, tag_const(state, TAG_COMPLEX))
        }
    })
}

fn emit_terminator<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    func_ir: &ir::Func,
    term: &ir::Terminator,
    blocks: &[BasicBlock<'ctx>],
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    iters: &mut HashMap<ir::ValueId, IteratorSlots<'ctx>>,
    func_name: &str,
    gen_state_ptr: Option<PointerValue<'ctx>>,
    degen: Option<&ir::degen::Degen>,
    region: &FrameRegion<'ctx>,
    slots: &[Slot<'ctx>],
    // The index-loop rewrite's state, shared with `emit_inst`: which
    // `ForIter`s consume an `enumerate`/`zip` result directly, the source lists
    // each call iterates, and the counter each loop's element is.
    for_iter_call: &HashMap<ir::ValueId, ir::ValueId>,
    enumerate_sources: &HashMap<ir::ValueId, Vec<RuntimeValue<'ctx>>>,
    index_loops: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, Vec<RuntimeValue<'ctx>>)>,
) -> Result<(), String> {
    match term {
        ir::Terminator::Jump { target, args } => {
            wire_edge(state, func_ir, phis, *target, args, values, iters, func_name)?;
            state
                .builder
                .build_unconditional_branch(blocks[target.0 as usize])
                .map_err(builder_error)?;
        }
        ir::Terminator::Branch {
            cond,
            then_block,
            then_args,
            else_block,
            else_args,
        } => {
            let value = lookup(values, *cond, func_name)?;
            // Truthiness rather than a bare compare: `if xs:` on a list is
            // emptiness, not a payload test.
            push_value(state, scratch, value)?;
            let info = pop_value_info(state, scratch)?;
            let truthy = emit_truthy(state, scratch, info)?;
            // After `emit_truthy`, which may have split the block -- so both
            // edges are wired from wherever the builder actually is now.
            wire_edge(state, func_ir, phis, *then_block, then_args, values, iters, func_name)?;
            wire_edge(state, func_ir, phis, *else_block, else_args, values, iters, func_name)?;
            state
                .builder
                .build_conditional_branch(
                    truthy,
                    blocks[then_block.0 as usize],
                    blocks[else_block.0 as usize],
                )
                .map_err(builder_error)?;
        }
        ir::Terminator::Return(value) => {
            let runtime = lookup(values, *value, func_name)?;
            // Before the return itself, and after the value is in hand: what is
            // being returned escapes by definition, so it is not tracked, and
            // freeing the frame's temporaries cannot touch it.
            region.exit(state, slots)?;
            // A generator returning means it is *exhausted*, not that it
            // produced a value, and the flag is what the driving loop reads to
            // stop -- `emit_unit_return`'s generator path, which this cannot
            // call because the rest of it runs the end-of-program cleanup.
            if gen_state_ptr.is_some() {
                let gen_done_ptr = emit_exec_field_ptr(state, ExecField::GenDone)?;
                state
                    .builder
                    .build_store(gen_done_ptr, state.i32_type.const_int(1, false))
                    .map_err(builder_error)?;
            }
            // Otherwise `emit_unit_return`'s non-generator, no-cleanup path:
            // neither applies to anything the lowerer accepts.
            emit_tagged_return(state, runtime)?;
        }
        ir::Terminator::ForIter {
            iter,
            element,
            body,
            body_args,
            exit,
            exit_args,
            exhausted,
        } => {
            let slots = *iters
                .get(iter)
                .ok_or_else(|| format!("{func_name}: {iter} has no iterator state"))?;
            let receiver = lookup(values, *iter, func_name)?;
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| format!("{func_name}: no function while stepping an iterator"))?;
            // Dynamic `GetIter` stores `step == 0.0` for a live `TAG_GENERATOR`
            // (impossible for `range`, which forbids step 0, and every sequence
            // uses step 1) so `for x in param:` and `iter(gen)` stay lazy.
            if !state.generators.is_empty() && for_iter_call.get(iter).is_none() {
                let raw_step = state
                    .builder
                    .build_load(state.f64_type, slots.step_ptr, "ir_iter_raw_step")
                    .map_err(builder_error)?
                    .into_float_value();
                let is_gen = state
                    .builder
                    .build_float_compare(
                        inkwell::FloatPredicate::OEQ,
                        raw_step,
                        state.f64_type.const_float(0.0),
                        "ir_iter_is_lazy_gen",
                    )
                    .map_err(builder_error)?;
                let gen_bb = state.context.append_basic_block(function, "ir_iter_gen_step");
                let gen_yield_bb = state.context.append_basic_block(function, "ir_iter_gen_yield");
                let gen_done_bb = state.context.append_basic_block(function, "ir_iter_gen_done");
                let counted_bb = state.context.append_basic_block(function, "ir_iter_counted");
                state
                    .builder
                    .build_conditional_branch(is_gen, gen_bb, counted_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(gen_bb);
                let sent_mode = if exhausted.is_some() { StepSent::Preset } else { StepSent::NoValue };
                let stepped = emit_generator_step(state, receiver, sent_mode)?;
                emit_propagation_check(state, scratch, &placeholder_instruction("CALL", 0))?;
                let finished = emit_generator_done(state)?;
                state
                    .builder
                    .build_conditional_branch(finished, gen_done_bb, gen_yield_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(gen_done_bb);
                let mut gen_done_values = values.clone();
                let mut gen_done_args = exit_args.clone();
                if let Some(exhausted) = exhausted {
                    gen_done_values.insert(*exhausted, stepped);
                    gen_done_args.push(*exhausted);
                }
                wire_edge(state, func_ir, phis, *exit, &gen_done_args, &gen_done_values, iters, func_name)?;
                state
                    .builder
                    .build_unconditional_branch(blocks[exit.0 as usize])
                    .map_err(builder_error)?;

                state.builder.position_at_end(gen_yield_bb);
                let mut gen_yield_values = values.clone();
                gen_yield_values.insert(*element, stepped);
                let mut gen_yield_args = body_args.clone();
                gen_yield_args.push(*element);
                wire_edge(state, func_ir, phis, *body, &gen_yield_args, &gen_yield_values, iters, func_name)?;
                state
                    .builder
                    .build_unconditional_branch(blocks[body.0 as usize])
                    .map_err(builder_error)?;

                state.builder.position_at_end(counted_bb);
            }
            emit_dict_iteration_check(state, scratch, receiver, slots.end_ptr)?;
            let step = emit_iter_step(state, slots)?;

            let yield_bb = state.context.append_basic_block(function, "ir_iter_yield");

            // A `yield from` over a sequence evaluates to `None`: a list has no
            // return value, and this is the whole of what the exhausted edge
            // leaves behind. `for` leaves nothing, so there is nothing to add.
            let mut done_values = values.clone();
            let mut done_args = exit_args.clone();
            if let Some(exhausted) = exhausted {
                done_values.insert(*exhausted, none_value(state));
                done_args.push(*exhausted);
            }
            // The exhausted edge leaves from here; the taken one leaves from
            // `yield_bb`, after the element exists. Wiring each from where it
            // actually leaves is why `wire_edge` reads the builder's block.
            wire_edge(state, func_ir, phis, *exit, &done_args, &done_values, iters, func_name)?;
            state
                .builder
                .build_conditional_branch(step.has_next, yield_bb, blocks[exit.0 as usize])
                .map_err(builder_error)?;

            state.builder.position_at_end(yield_bb);
            state
                .builder
                .build_store(slots.current_ptr, step.next)
                .map_err(builder_error)?;
            // An index-loop `enumerate`/`zip` needs no element fetch at all:
            // the counter the loop is already stepping *is* the index, and the
            // body's unpacking subscripts read the sources with it. One counter,
            // tagged `Int`, in place of the tuple `pyib_enumerate` would have
            // built.
            let item = match for_iter_call.get(iter) {
                Some(call) => {
                    let sources = enumerate_sources
                        .get(call)
                        .ok_or_else(|| format!("{func_name}: index loop has no sources"))?
                        .clone();
                    index_loops.insert(*element, (step.current, sources));
                    RuntimeValue::new(step.current, tag_const(state, TAG_INT))
                }
                None => {
                    emit_iter_item(state, scratch, tagged(receiver), step.current)?
                }
            };
            // The element is the body's last parameter, so it goes on the end of
            // the edge's arguments -- no edge carries it, the step made it.
            let mut with_element = values.clone();
            with_element.insert(*element, item);
            let mut args = body_args.clone();
            args.push(*element);
            wire_edge(state, func_ir, phis, *body, &args, &with_element, iters, func_name)?;
            state
                .builder
                .build_unconditional_branch(blocks[body.0 as usize])
                .map_err(builder_error)?;
        }
        // The other loop shape: step the generator, and let the `done` flag it
        // sets decide whether what came back is an item or the end. No position
        // to keep and no length to reach -- the generator's own frame is its
        // place, which is what `degen` built.
        ir::Terminator::StepGen {
            gen,
            item,
            body,
            body_args,
            exit,
            exit_args,
            exhausted,
        } => {
            let generator = lookup(values, *gen, func_name)?;
            // `Preset`, not `NoValue`: a `yield from` wrote what it is passing
            // down in this very block (`Inst::SetSent`), and a plain `for` over
            // a generator wrote `None` there for the same reason.
            let stepped = emit_generator_step(state, generator, StepSent::Preset)?;
            emit_propagation_check(state, scratch, &placeholder_instruction("CALL", 0))?;
            let finished = emit_generator_done(state)?;

            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| format!("{func_name}: no function while stepping a generator"))?;
            let yield_bb = state.context.append_basic_block(function, "ir_gen_yield");

            // The step that reports "done" returns the sub-generator's *return
            // value*, which is exactly what `result = yield from g()` evaluates
            // to -- so the same value is the item on one edge and the result on
            // the other, and which one it is is what `done` says.
            let mut done_values = values.clone();
            let mut done_args = exit_args.clone();
            if let Some(exhausted) = exhausted {
                done_values.insert(*exhausted, stepped);
                done_args.push(*exhausted);
            }
            // Wired from wherever the step left the builder: dispatching on the
            // generator's kind is a switch, so this is not the block the
            // terminator started in.
            wire_edge(state, func_ir, phis, *exit, &done_args, &done_values, iters, func_name)?;
            state
                .builder
                .build_conditional_branch(finished, blocks[exit.0 as usize], yield_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(yield_bb);
            let mut with_item = values.clone();
            with_item.insert(*item, stepped);
            let mut args = body_args.clone();
            args.push(*item);
            wire_edge(state, func_ir, phis, *body, &args, &with_item, iters, func_name)?;
            state
                .builder
                .build_unconditional_branch(blocks[body.0 as usize])
                .map_err(builder_error)?;
        }
        // Leave with the exception in flight, for the caller's own propagation
        // check to find. No cleanup runs: a list the caller might catch and read
        // has to stay alive.
        ir::Terminator::Propagate => {
            if gen_state_ptr.is_some() {
                state.builder.build_store(emit_exec_field_ptr(state, ExecField::GenDone)?, state.i32_type.const_int(1, false))
                    .map_err(builder_error)?;
            }
            emit_exc_return(state)?;
        }
        ir::Terminator::Trap(reason) => emit_trap(state, reason)?,
        // Record where to come back to, then return the value with `done` clear.
        // Nothing else: `degen` put everything that has to survive into
        // frame-backed locals, so this is the whole of a suspension.
        ir::Terminator::Suspend { value, resume } => {
            let runtime = lookup(values, *value, func_name)?;
            let state_ptr = gen_state_ptr
                .ok_or_else(|| format!("{func_name}: a suspension outside a generator"))?;
            // The index is the resume list's position, which is what the entry
            // switch above was built from -- one list, so the switch and the
            // suspension cannot disagree about which point is which.
            let index = degen
                .and_then(|degen| {
                    degen
                        .resume_blocks
                        .iter()
                        .position(|block| block == resume)
                })
                .ok_or_else(|| format!("{func_name}: bb{} is not a resume point", resume.0))?;
            state
                .builder
                .build_store(state_ptr, state.i32_type.const_int(index as u64, false))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(emit_exec_field_ptr(state, ExecField::GenDone)?, state.i32_type.const_zero())
                .map_err(builder_error)?;
            emit_tagged_return(state, runtime)?;
        }
        // `degen` is what erases these, and it runs on every generator before
        // codegen sees one -- so this is the pass having been skipped rather
        // than an unsupported construct.
        ir::Terminator::Yield { .. } => {
            return Err(format!("{func_name}: a suspension needs the degen pass"));
        }
        ir::Terminator::Unset => {
            return Err(format!("{func_name}: the verifier let an unset terminator through"));
        }
    }
    Ok(())
}


