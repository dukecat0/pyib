use super::*;

/// Candidate loop headers with no hidden live SSA values. At runtime module
/// headers require no active function frame; function headers require exactly
/// one active frame and a rooted direct module caller. The active function's
/// local slots and header parameters are spilled only when collection is due.
/// Deeper calls, callbacks without a registered caller, generator steps, and
/// a function's loops that run an optimized enumerate/zip index loop (see
/// `index_loop_blocks`) retain region-only reclamation until their suspended
/// values can be rooted.
pub(super) fn safepoint_blocks(func: &ir::Func, tags: &ir::tags::TagInfo) -> BTreeSet<ir::BlockId> {
    if func.is_generator {
        return BTreeSet::new();
    }
    let headers = ir::escape::loop_headers(func);
    let Some(tainted) = index_loop_blocks(func, &headers) else {
        return BTreeSet::new();
    };
    headers
        .into_iter()
        .filter(|header| {
            live_across_is_only_parameters(func, *header)
                && loop_can_allocate(func, tags, *header)
                && loop_body_blocks(func, *header).is_disjoint(&tainted)
        })
        .collect()
}

/// The blocks of every loop, in a function, that runs an `enumerate`/`zip`
/// index loop: the index loop itself and every loop around it.
///
/// An index loop's body reads its sources straight from the call's arguments
/// rather than from its block parameters, so a function safepoint anywhere in
/// such a body would not root them. A module safepoint pushes them as extras
/// (see the caller of `emit_safepoint`) and needs no exclusion. Every other
/// value the IR keeps live across a header is a block parameter, so a loop
/// that neither contains an index loop nor sits inside one keeps its
/// safepoint. `None` asks for no safepoint at all: an index loop's `ForIter`
/// that no loop body covers is a shape this reasoning does not account for.
pub(super) fn index_loop_blocks(func: &ir::Func, headers: &BTreeSet<ir::BlockId>) -> Option<BTreeSet<ir::BlockId>> {
    let mut tainted = BTreeSet::new();
    if func.is_module_body {
        return Some(tainted);
    }
    let (_, for_iter_call) = enumerate_index_loops(func);
    let drivers: Vec<ir::BlockId> = func
        .blocks
        .iter()
        .enumerate()
        .filter(|(_, block)| {
            matches!(&block.term, ir::Terminator::ForIter { iter, .. } if for_iter_call.contains_key(iter))
        })
        .map(|(index, _)| ir::BlockId(index as u32))
        .collect();
    for driver in drivers {
        let mut covered = false;
        for header in headers {
            let body = loop_body_blocks(func, *header);
            if body.contains(&driver) {
                covered = true;
                tainted.extend(body);
            }
        }
        if !covered {
            return None;
        }
    }
    Some(tainted)
}

pub(crate) fn has_function_safepoints(func: &ir::Func, tags: &ir::tags::TagInfo) -> bool {
    !safepoint_blocks(func, tags).is_empty()
}

/// The blocks a loop can run between visits to its header: the header itself,
/// up to and including the source of every back edge that lands on it.
///
/// The same `target <= source` rule `escape::loop_headers` uses, read back
/// into a set of blocks. Bodies are contiguous in offset order because Python
/// has no `goto`; a nested loop sits inside its enclosing body and is covered
/// by it.
pub(super) fn loop_body_blocks(func: &ir::Func, header: ir::BlockId) -> BTreeSet<ir::BlockId> {
    let mut body = BTreeSet::new();
    for (index, block) in func.blocks.iter().enumerate() {
        let source = index as u32;
        if source < header.0 {
            continue;
        }
        if block.term.edges().iter().any(|(target, _)| *target == header) {
            for id in header.0..=source {
                body.insert(ir::BlockId(id));
            }
        }
    }
    body
}

/// Whether a loop can grow the collector's allocation counter, at an
/// allocation site in its body or inside something the body calls.
///
/// A module body's safepoint exists only to run the collector once
/// `pyib_gc_allocated` has grown past the threshold, and `collect()` is
/// reachable from nowhere else. So a loop with neither can never collect: its
/// safepoint is two opaque calls that cannot fire, and omitting it lets LLVM
/// fold, hoist and vectorise the body whole. DESIGN.md#performance finding 1.
pub(super) fn loop_can_allocate(func: &ir::Func, tags: &ir::tags::TagInfo, header: ir::BlockId) -> bool {
    loop_body_blocks(func, header).iter().any(|block| {
        let block = &func.blocks[block.0 as usize];
        block
            .insts
            .iter()
            .any(|inst| inst_can_allocate(tags, inst))
            // Stepping a generator runs its body, which is a different unit and
            // may allocate there -- and the driving loop is the one place a
            // collection can run while the generator is suspended, so the
            // safepoint is what keeps the generator's own roots honest.
            || matches!(block.term, ir::Terminator::StepGen { .. })
    })
}

/// Whether an instruction can grow `pyib_gc_allocated`, directly or through a
/// call it makes. Conservative on shapes the tag lattice cannot prove:
/// anything unknown stays a may-allocate, so a safepoint survives exactly the
/// loops this cannot prove safe.
pub(super) fn inst_can_allocate(tags: &ir::tags::TagInfo, inst: &ir::Inst) -> bool {
    match inst {
        // Container literals, instances, exceptions, generator frames,
        // closures and ranges all take a fresh row (or bump the counter
        // themselves, as `MakeRange` does in the runtime).
        ir::Inst::BuildSeq { .. }
        | ir::Inst::BuildConstKeyMap { .. }
        | ir::Inst::BuildMap { .. }
        | ir::Inst::BuildSet { .. }
        | ir::Inst::Construct { .. }
        | ir::Inst::MakeExc { .. }
        | ir::Inst::MakeGenerator { .. }
        | ir::Inst::MakeClosure { .. }
        | ir::Inst::MakeRange { .. }
        // A complex constant is a row in the complex table -- the same
        // allocation a `MakeRange` is, one column wider.
        | ir::Inst::Const { value: ir::Const::Complex(..), .. }
        | ir::Inst::Const { value: ir::Const::BigInt(_), .. }
        | ir::Inst::Const { value: ir::Const::Tuple(_), .. }
        | ir::Inst::FormatValue { .. }
        | ir::Inst::BuildString { .. }
        | ir::Inst::Slice { .. }
        // A view is a fresh descriptor row.
        | ir::Inst::IndexTuple { .. }
        // `raise ValueError` with no call constructs an instance at the site.
        | ir::Inst::Raise { .. }
        // A call to anything but a proved-non-allocating builtin may allocate
        // inside the callee.
        | ir::Inst::CallSuper { .. }
        | ir::Inst::CallStatic { .. }
        | ir::Inst::CallValue { .. }
        | ir::Inst::CallMethod { .. }
        | ir::Inst::CallStar { .. }
        | ir::Inst::CallStdlib { .. } => true,
        ir::Inst::CallBuiltin { builtin: ir::Builtin::Bool, args, .. }
            if args.first().is_some_and(|arg| matches!(tags.tag(*arg),
                ir::tags::Tag::Bool | ir::tags::Tag::Int | ir::tags::Tag::Float | ir::tags::Tag::Number |
                ir::tags::Tag::Str | ir::tags::Tag::None)) => false,
        ir::Inst::CallBuiltin { builtin, .. } => builtin_can_allocate(*builtin),
        // Iterating a generator (or an enum class, whose members are
        // materialised as a list) runs another unit's body or builds a fresh
        // container, so it counts as a call that may allocate.
        ir::Inst::GetIter { iterable, .. } => matches!(
            tags.tag(*iterable),
            ir::tags::Tag::Generator | ir::tags::Tag::Class | ir::tags::Tag::Enum
        ),
        // A string subscript returns a fresh one-character string; the pointer
        // containers return the element itself.
        ir::Inst::Subscript { container, .. } => !matches!(
            tags.tag(*container),
            ir::tags::Tag::List
                | ir::tags::Tag::Tuple
                | ir::tags::Tag::Dict
                | ir::tags::Tag::Set
        ),
        // Array views/scalars and dtype text allocate at attribute reads too.
        ir::Inst::GetAttr { dst, obj, .. } => matches!(
            tags.tag(*obj), ir::tags::Tag::Array | ir::tags::Tag::NumpyDtype
        ) && matches!(tags.tag(*dst), ir::tags::Tag::Str | ir::tags::Tag::Tuple | ir::tags::Tag::Array),
        // String concatenation and set/array/complex algebra build a fresh
        // container. A result the lattice proves numeric is the one shape that
        // cannot.
        //
        // `Number` counts as numeric, and leaving it out was expensive: it is
        // the join of `Int` and `Float`, so it is what an accumulator settles
        // to -- `total = 0.0` then `total += 1.0` in a module body reads
        // `Number`, not `Float`. Without it the loop was "may allocate", kept
        // its safepoint, and the safepoint's opaque calls pinned the
        // accumulator in memory: a store and a load per iteration where a
        // register would do. Finding 1's whole mechanism, still firing on the
        // most ordinary loop there is. DESIGN.md#performance finding 14.
        ir::Inst::Bin { dst, lhs, rhs, .. } => {
            !matches!(
                tags.tag(*dst),
                ir::tags::Tag::Int
                    | ir::tags::Tag::Float
                    | ir::tags::Tag::Number
                    | ir::tags::Tag::Bool
            ) || matches!(
                tags.tag(*lhs),
                ir::tags::Tag::Str
                    | ir::tags::Tag::Set
                    | ir::tags::Tag::Array
                    | ir::tags::Tag::Complex
            ) || matches!(
                tags.tag(*rhs),
                ir::tags::Tag::Str
                    | ir::tags::Tag::Set
                    | ir::tags::Tag::Array
                    | ir::tags::Tag::Complex
            )
        }
        ir::Inst::Un { op: ir::UnOp::Neg, val, .. } => matches!(
            tags.tag(*val), ir::tags::Tag::Array | ir::tags::Tag::Complex | ir::tags::Tag::BigInt | ir::tags::Tag::Integer | ir::tags::Tag::Int | ir::tags::Tag::Number | ir::tags::Tag::Top | ir::tags::Tag::Bottom
        ),
        // An array comparison yields an array of bools.
        ir::Inst::Cmp { lhs, rhs, .. } => {
            tags.tag(*lhs) == ir::tags::Tag::Array || tags.tag(*rhs) == ir::tags::Tag::Array
        }
        _ => false,
    }
}

/// The non-negative constant an IR value is, if it is one.
///
/// Read out of the IR rather than out of the emitted LLVM constant, because two
/// places have to agree about it: the `abs` arm decides whether to emit the
/// `hypot` call at all, and the `Cmp` arm decides whether to replace it. A
/// disagreement would leave a comparison reading a value nothing produced.
pub(super) fn const_threshold(func: &ir::Func, value: ir::ValueId) -> Option<f64> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            ir::Inst::Const { dst, value: ir::Const::Int(number) } if *dst == value => {
                Some(*number as f64)
            }
            ir::Inst::Const { dst, value: ir::Const::Float(number) } if *dst == value => {
                Some(*number)
            }
            _ => None,
        })
        .filter(|number| *number >= 0.0)
}

/// The complex whose magnitude `value` is, when `value` is `abs(z)` on one.
pub(super) fn magnitude_of(func: &ir::Func, tags: &ir::tags::TagInfo, value: ir::ValueId) -> Option<ir::ValueId> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            ir::Inst::CallBuiltin { dst, builtin, args, .. }
                if *dst == value
                    && matches!(builtin, ir::Builtin::Abs)
                    && args.len() == 1
                    && tags.tag(args[0]) == ir::tags::Tag::Complex =>
            {
                Some(args[0])
            }
            _ => None,
        })
}

/// `abs(z) <= 2` and its three siblings, as the parts and the threshold.
///
/// `None` when this comparison is not that shape, which is every other
/// comparison in the program.
pub(super) fn squared_compare(
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    op: ir::CmpOp,
    lhs: ir::ValueId,
    rhs: ir::ValueId,
) -> Option<(ir::ValueId, f64, ir::CmpOp)> {
    if !matches!(op, ir::CmpOp::Lt | ir::CmpOp::Le | ir::CmpOp::Gt | ir::CmpOp::Ge) {
        return None;
    }
    match (magnitude_of(func, tags, lhs), magnitude_of(func, tags, rhs)) {
        (Some(z), None) => const_threshold(func, rhs).map(|limit| (z, limit, op)),
        (None, Some(z)) => const_threshold(func, lhs).map(|limit| (z, limit, op.flipped())),
        _ => None,
    }
}

/// The builtins that never allocate, so a loop calling only them stays
/// safepoint-free. Anything not listed allocates -- `str`, `sorted`,
/// `enumerate` and the rest all build a fresh object.
pub(super) fn builtin_can_allocate(builtin: ir::Builtin) -> bool {
    !matches!(
        builtin,
        ir::Builtin::Len
            | ir::Builtin::Abs
            | ir::Builtin::Min
            | ir::Builtin::Max
            | ir::Builtin::Int
            | ir::Builtin::Float
            | ir::Builtin::Round
            | ir::Builtin::Pow
            | ir::Builtin::IsInstance
            | ir::Builtin::Ord
            // `next` steps a generator when its argument is one, running the
            // body -- a different unit that may allocate.
            | ir::Builtin::Exit
    )
}

/// Whether the header's parameters are the *whole* live set there.
///
/// The claim this rests on: in a module body every binding is a global, and an
/// expression cannot span a statement, so the only SSA values that cross a loop
/// header are the ones the header takes as parameters -- the iterator, and
/// whatever the loop carries. That is an argument, so it is checked rather than
/// trusted: a value defined before the header and used at or after it would be
/// live in a register the collector cannot see, and finding one drops the
/// safepoint instead of guessing.
pub(super) fn live_across_is_only_parameters(func: &ir::Func, header: ir::BlockId) -> bool {
    let parameters: BTreeSet<ir::ValueId> = func.blocks[header.0 as usize]
        .params
        .iter()
        .copied()
        .collect();
    let mut defined_before: BTreeSet<ir::ValueId> = BTreeSet::new();
    for block in &func.blocks[..header.0 as usize] {
        defined_before.extend(block.params.iter().copied());
        defined_before.extend(block.insts.iter().filter_map(|inst| inst.defined_value()));
    }
    for block in &func.blocks[header.0 as usize..] {
        let used = block
            .insts
            .iter()
            .flat_map(|inst| inst.used_values())
            .chain(block.term.used_values())
            .chain(block.handler.iter().flat_map(|h| h.args.iter().copied()));
        for value in used {
            if defined_before.contains(&value) && !parameters.contains(&value) {
                return false;
            }
        }
    }
    true
}

/// Spill the live values and ask the collector whether to run.
///
/// One push per block parameter and one call, once per iteration. That is the
/// whole of the "spill only what the analysis already computed" idea: a
/// statepoint would spill every live value at every call, and this spills a
/// handful at one instruction per loop.
///
/// All of it now sits under an inlined `pyib_gc_allocated >= pyib_gc_threshold`.
/// The pushes exist only so that a collection can see what is live, so on an
/// iteration that cannot collect they are pure cost -- and `pyib_gc_safepoint`
/// on such an iteration is a call that loads, compares and resets a stack that
/// nothing pushed to. What is left in the common case is a load, a compare and
/// a branch that is not taken.
///
/// DESIGN.md#performance finding 1 names this as the weaker fallback and takes the stronger
/// one instead: drop the safepoint entirely from a loop whose body cannot
/// allocate. That is `loop_can_allocate`, and it still runs first. This is for
/// the loops it leaves behind -- the ones that *can* allocate, and so pay in
/// full on every iteration for a collection that happens on almost none.
///
/// Two facts make the guard sound. The threshold is a real variable rather than
/// a compile-time constant, so `PYIB_GC_STRESS` still collects at every
/// safepoint by pinning it at 0, and a collector that has disabled itself puts
/// it out of reach; both are collect.c's doing, and neither needs the emitted
/// test to know anything. And nothing allocates between the test and the pushes
/// -- they are adjacent in the same block -- so a counter that has not reached
/// the threshold here cannot have reached it by the time the roots would have
/// mattered.
pub(super) fn emit_safepoint<'ctx>(
    state: &CompilerState<'ctx>,
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    params: &[ir::ValueId],
    extra: &[RuntimeValue<'ctx>],
    slots: &[Slot<'ctx>],
    module: bool,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "safepoint emitted outside a function".to_owned())?;
    let take = state.context.append_basic_block(function, "safepoint_take");
    let after = state.context.append_basic_block(function, "safepoint_after");

    let allocated = state
        .builder
        .build_load(state.i32_type, state.gc_allocated_ptr, "gc_allocated")
        .map_err(builder_error)?
        .into_int_value();
    let threshold = state
        .builder
        .build_load(state.i32_type, state.gc_threshold_ptr, "gc_threshold")
        .map_err(builder_error)?
        .into_int_value();
    // Signed: the threshold reaches INT32_MAX when the collector gives up, and
    // both operands are `int32_t` in the runtime.
    let due = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGE, allocated, threshold, "gc_due")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(due, take, after)
        .map_err(builder_error)?;
    state.builder.position_at_end(take);
    if state.function_gc {
        let allowed = state
            .builder
            .build_call(
                state.rt.get("pyib_gc_can_collect"),
                &[state
                    .context
                    .bool_type()
                    .const_int(u64::from(module), false)
                    .into()],
                "gc_allowed",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .unwrap_basic()
            .into_int_value();
        let rooted = state
            .context
            .append_basic_block(function, "safepoint_rooted");
        state
            .builder
            .build_conditional_branch(allowed, rooted, after)
            .map_err(builder_error)?;
        state.builder.position_at_end(rooted);
    }
    if !module {
        push_gc_slots(state, slots)?;
    }

    for param in params {
        let Some(value) = values.get(param) else {
            continue;
        };
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_root_push"),
                &[value.payload().into(), value.tag().into()],
                "",
            )
            .map_err(builder_error)?;
    }
    // An index loop's `zip` sources are read by the *body* without being the
    // iterator itself, so the params above do not root them: the second source
    // of a zip would be collected while the loop still reads it. The first
    // source is the iterator and is already among the params; a second push of
    // it is harmless.
    for value in extra {
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_root_push"),
                &[value.payload().into(), value.tag().into()],
                "",
            )
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_call(state.rt.get("pyib_gc_safepoint"), &[], "")
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after)
        .map_err(builder_error)?;
    // The caller goes on emitting the loop body here, so the builder has to
    // leave on the join rather than inside the branch it just filled.
    state.builder.position_at_end(after);
    Ok(())
}

pub(super) fn push_gc_root<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    if value
        .tag()
        .get_zero_extended_constant()
        .is_some_and(|tag| matches!(tag, TAG_FLOAT | TAG_INT | TAG_BOOL | TAG_NONE))
    {
        return Ok(());
    }
    state
        .builder
        .build_call(
            state.rt.get("pyib_gc_root_push"),
            &[value.payload().into(), value.tag().into()],
            "",
        )
        .map_err(builder_error)?;
    Ok(())
}

pub(super) fn push_gc_slots<'ctx>(state: &CompilerState<'ctx>, slots: &[Slot<'ctx>]) -> Result<(), String> {
    for slot in slots {
        let value = state
            .builder
            .build_load(state.f64_type, slot.value, "gc_local_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, slot.tag, "gc_local_tag")
            .map_err(builder_error)?
            .into_int_value();
        push_gc_root(state, RuntimeValue::new(value, tag))?;
    }
    Ok(())
}

/// Open a region for this frame, and work out which allocations it owns.
///
/// The set comes from `escape::analyse`: an allocation with no way out of the
/// frame is one the region may free at `Return`. Everything else -- returned,
/// stored into a global or into something the caller owns, passed to a call,
/// captured by a generator -- is simply not tracked, so the runtime never sees
/// it. The conservative direction is *not tracking*, which leaks exactly as
/// today.
pub(super) fn frame_region<'ctx>(
    state: &CompilerState<'ctx>,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    receivers: &ir::escape::Receivers,
    fresh: &ir::escape::Fresh,
    module: &str,
) -> Result<FrameRegion<'ctx>, String> {
    if func.is_generator || func.is_module_body {
        return Ok(FrameRegion {
            mark: None,
            temporaries: Default::default(),
            reclaimed_locals: Default::default(),
            loop_marks: HashMap::new(),
            deep_owned: Default::default(),
        });
    }
    let sites = ir::escape::analyse(func, tags, receivers);
    // Locals whose previous occupant dies at every rebind. These are freed at
    // the store rather than by any region -- see `release_before_rebind`.
    let reclaimed_locals =
        ir::escape::rebind_reclaimable_locals(func, tags, receivers, fresh, &state.symbols, module);
    // An allocation that a reclaimed local takes ownership of must *not* also be
    // a region temporary, or it would be released twice: once at the rebind and
    // again when the frame rolls back. The second release would land on a row
    // the first one freed and something else has since been given, which is a
    // live instance freed -- the one way this optimisation could corrupt rather
    // than leak. One owner per value, and the rebind is the earlier one.
    let owned_by_a_local: std::collections::BTreeSet<ir::ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| &block.insts)
        .filter_map(|inst| match inst {
            ir::Inst::StoreLocal { local, val } if reclaimed_locals.contains(local) => Some(*val),
            _ => None,
        })
        .collect();
    // One log serves both region kinds, which is what keeps the runtime from
    // needing to know they exist -- but only if everything appended during an
    // iteration is safe for that iteration's exit to free. So an allocation
    // that outlives its loop and not its frame is *not tracked at all*: it
    // leaks exactly as it does today rather than being freed early. Two sites
    // in the whole test corpus and none in platformdirs, against the
    // alternative of a second log threaded through every entry point.
    let temporaries: std::collections::BTreeSet<ir::ValueId> = sites
        .iter()
        .filter(|site| match site.in_loop {
            true => site.escapes_loop.is_none(),
            false => site.escapes_frame.is_none(),
        })
        .map(|site| site.value)
        .filter(|value| !owned_by_a_local.contains(value))
        .collect();
    if temporaries.is_empty() && reclaimed_locals.is_empty() {
        // Nothing to free, so nothing to open. Keeps a call out of every
        // function that merely does arithmetic.
        return Ok(FrameRegion {
            mark: None,
            temporaries,
            reclaimed_locals,
            loop_marks: HashMap::new(),
            deep_owned: Default::default(),
        });
    }
    // A slot per loop that actually has something to reclaim; a loop whose
    // allocations all escape it gets no per-iteration calls.
    let mut loop_marks = HashMap::new();
    let reclaiming_loops: std::collections::BTreeSet<ir::BlockId> = sites
        .iter()
        .filter(|site| site.in_loop && site.escapes_loop.is_none())
        .filter_map(|site| ir::escape::enclosing_loop_header(func, site.block))
        .collect();
    for header in reclaiming_loops {
        let slot = entry_alloca(state, state.i32_type, "loop_mark_slot")?;
        state
            .builder
            .build_store(slot, state.i32_type.const_all_ones())
            .map_err(builder_error)?;
        loop_marks.insert(header, slot);
    }
    // A function with reclaimed locals and no temporaries needs no region at
    // all: a rebind release is a call at a store, with nothing logged and
    // nothing to roll back.
    let mark = match temporaries.is_empty() {
        true => None,
        false => Some(
            state
                .builder
                .build_call(state.rt.get("pyib_region_enter"), &[], "region_mark")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_region_enter returned void".to_owned())?
                .into_int_value(),
        ),
    };
    // Of those temporaries, the ones whose elements go with them. Asked after
    // the set is known, and intersected with it: a container the region does
    // not free at all has nothing to free deeply either.
    let deep_owned: std::collections::BTreeSet<ir::ValueId> =
        ir::escape::deep_owned(func, tags, receivers)
            .into_iter()
            .filter(|value| temporaries.contains(value))
            .collect();
    Ok(FrameRegion {
        mark,
        temporaries,
        reclaimed_locals,
        loop_marks,
        deep_owned,
    })
}

/// This frame's region: where it started, and which allocations belong to it.
///
/// DESIGN.md#memory Layer 0. `mark` is the value `pyib_region_enter` returned in the
/// entry block, which dominates every `Return`, so no alloca is needed to carry
/// it. `None` means this unit has no region at all -- see `frame_region` for
/// the two kinds that do not.
///
/// `temporaries` are the allocations the escape analysis proved nothing outside
/// the frame can reach. Only those are tracked, so the runtime frees exactly
/// what it was handed and decides nothing.
pub(super) struct FrameRegion<'ctx> {
    mark: Option<inkwell::values::IntValue<'ctx>>,
    pub(super) temporaries: std::collections::BTreeSet<ir::ValueId>,
    /// Locals whose previous occupant is released at every rebind, because the
    /// analysis proved the slot was that value's only name. Freed at the store
    /// and never logged, so these are outside the region system entirely --
    /// which is the point: what dies here dies mid-iteration, and a region can
    /// only free at a boundary.
    reclaimed_locals: std::collections::BTreeSet<ir::types::LocalId>,
    /// A slot per loop header holding that loop's mark, so an iteration can
    /// free what the previous one left. An alloca rather than an SSA value
    /// because the header is reached both from outside the loop and from its
    /// own back edge, and only the second of those has a previous iteration to
    /// free -- the slot starts at the sentinel `-1`, which `pyib_region_exit`
    /// ignores, so the first arrival needs no branch to skip the free.
    loop_marks: HashMap<ir::BlockId, PointerValue<'ctx>>,
    /// Of `temporaries`, the containers whose elements die with them --
    /// `escape::deep_owned`. Tracked through `pyib_region_track_deep`, which is
    /// the same log entry with one flag set.
    deep_owned: std::collections::BTreeSet<ir::ValueId>,
}

impl<'ctx> FrameRegion<'ctx> {
    /// Hand a freshly allocated value to the region, if this site is one of
    /// its temporaries.
    pub(super) fn track(
        &self,
        state: &CompilerState<'ctx>,
        dst: ir::ValueId,
        value: RuntimeValue<'ctx>,
    ) -> Result<(), String> {
        if self.mark.is_none() || !self.temporaries.contains(&dst) {
            return Ok(());
        }
        // A container the analysis proved owns its elements is tracked by the
        // door that frees them too. DESIGN.md#memory's second open leak, and
        // `escape::deep_owned` is the whole of the proof -- the difference here
        // is one call.
        if self.deep_owned.contains(&dst) {
            state
                .builder
                .build_call(
                    state.rt.get("pyib_region_track_deep"),
                    &[value.payload().into()],
                    "",
                )
                .map_err(builder_error)?;
            return Ok(());
        }
        state
            .builder
            .build_call(
                state.rt.get("pyib_region_track"),
                &[value.payload().into(), value.tag().into()],
                "",
            )
            .map_err(builder_error)?;
        Ok(())
    }

    /// Release what a local holds, immediately before it is overwritten.
    ///
    /// The whole of DESIGN.md#memory's interprocedural case, and the only reclamation
    /// in the compiler that is not a region: `p = p.shifted(...)` kills the
    /// instance `p` held at the store, which is neither the end of the
    /// iteration (the loop rolls back before the store, and `p` is live across
    /// the header anyway) nor the end of the frame (400,000 iterations too
    /// late). So the free goes exactly where the death is.
    ///
    /// What makes it sound is entirely `rebind_reclaimable_locals`: the slot is
    /// the value's only name, so overwriting the slot is the last reference
    /// going away. Nothing is checked here, the same division regions keep.
    ///
    /// The slot's tag is what decides -- a local starts life zeroed, which is
    /// `TAG_FLOAT`, so the first rebind releases nothing without needing a
    /// branch to say so.
    pub(super) fn release_before_rebind(
        &self,
        state: &CompilerState<'ctx>,
        local: ir::types::LocalId,
        slot: &Slot<'ctx>,
    ) -> Result<(), String> {
        if !self.reclaimed_locals.contains(&local) {
            return Ok(());
        }
        self.release_slot(state, slot)
    }

    /// Release whatever a slot currently holds.
    ///
    /// Shared by the rebind and by the frame's exit, which are the two moments
    /// a reclaimed local's occupant dies: overwritten, or gone with the frame.
    fn release_slot(&self, state: &CompilerState<'ctx>, slot: &Slot<'ctx>) -> Result<(), String> {
        let previous = state
            .builder
            .build_load(state.f64_type, slot.value, "dead_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, slot.tag, "dead_value_tag")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_call(
                state.rt.get("pyib_release_value"),
                &[previous.into(), tag.into()],
                "",
            )
            .map_err(builder_error)?;
        Ok(())
    }

    /// Hand a freshly constructed instance to the region.
    ///
    /// An instance is two things: a row in the object table holding its class
    /// and the id of its storage, and that storage -- a row in the slots table,
    /// `count` values and `count` tags. Both come back now, because both tables
    /// are the runtime's: `pyib_object_release` releases the storage and then
    /// puts the row on the object free list.
    ///
    /// This used to track the *storage* id under a negative pseudo-kind, and
    /// leave the row behind. That was not a choice about what was worth freeing
    /// -- it was that the object table belonged to the generated module, so
    /// `regions.c` could not name it. The row was 12 bytes an instance that
    /// nothing ever reclaimed.
    pub(super) fn track_instance(
        &self,
        state: &mut CompilerState<'ctx>,
        _scratch: &UnitState<'ctx>,
        dst: ir::ValueId,
        object: RuntimeValue<'ctx>,
    ) -> Result<(), String> {
        if self.mark.is_none() || !self.temporaries.contains(&dst) {
            return Ok(());
        }
        state
            .builder
            .build_call(
                state.rt.get("pyib_region_track"),
                &[object.payload().into(), object.tag().into()],
                "",
            )
            .map_err(builder_error)?;
        Ok(())
    }

    /// Start an iteration: free what the previous one allocated, then mark
    /// where this one begins.
    ///
    /// Emitted at the top of a loop header, which is the one place that runs
    /// exactly once per iteration *and* dominates the whole body. Freeing on
    /// the way in rather than on the way out is what avoids splitting every
    /// edge that leaves the loop -- a `break` and the exhausted edge would each
    /// need their own exit otherwise. The cost is that the last iteration's
    /// temporaries outlive the loop; they are freed with the frame instead.
    pub(super) fn begin_iteration(
        &self,
        state: &CompilerState<'ctx>,
        header: ir::BlockId,
    ) -> Result<(), String> {
        let Some(slot) = self.loop_marks.get(&header) else {
            return Ok(());
        };
        let previous = state
            .builder
            .build_load(state.i32_type, *slot, "loop_mark")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_call(state.rt.get("pyib_region_exit"), &[previous.into()], "")
            .map_err(builder_error)?;
        let mark = state
            .builder
            .build_call(state.rt.get("pyib_region_enter"), &[], "loop_region")
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_region_enter returned void".to_owned())?
            .into_int_value();
        state.builder.build_store(*slot, mark).map_err(builder_error)?;
        Ok(())
    }

    /// Free everything the frame allocated and did not let out. Emitted before
    /// a `Return`; a frame left by an exception simply does not reach one, and
    /// leaks its region rather than unbalancing anyone else's.
    ///
    /// A reclaimed local's *last* occupant is freed here rather than by the
    /// region, because the region does not own it -- the rebind release does,
    /// and the last one never gets rebound. Without this the shape that only
    /// ever stores the local once per call leaks every instance it builds,
    /// which is precisely what the `object_in_call` ratchet caught: 1.5 B/iter
    /// became 21.8 the moment these values stopped being region temporaries.
    ///
    /// Releasing at the return is sound for exactly the reason the rebind is:
    /// the slot was the value's only name, and `uses_are_reads_only` refused
    /// the local outright if anything returned it or passed it along an edge.
    pub(super) fn exit(&self, state: &CompilerState<'ctx>, slots: &[Slot<'ctx>]) -> Result<(), String> {
        for local in &self.reclaimed_locals {
            self.release_slot(state, &slots[local.0 as usize])?;
        }
        let Some(mark) = self.mark else {
            return Ok(());
        };
        state
            .builder
            .build_call(state.rt.get("pyib_region_exit"), &[mark.into()], "")
            .map_err(builder_error)?;
        Ok(())
    }
}

