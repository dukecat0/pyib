//! Native-integer *loops*, inside a function the i64 subset refuses whole.
//!
//! `int_specialize.rs` builds a second, `i64`-typed **function** wherever every
//! value in one is provably a Python `int`. That is the right unit when the
//! whole function qualifies and the wrong one for the shape this module exists
//! for -- `tests/.codon/sum.py`:
//!
//! ```python
//! nums = range(50000000)
//! sum = 0
//! for k in nums:
//!     sum = sum + k
//! print("Sum of 50000000 numbers is : ", sum)
//! ```
//!
//! The loop is integer arithmetic and nothing else. The `print` after it is
//! not, and a module body is excluded by construction anyway, so the unit is
//! refused and the accumulation runs on `double`.
//!
//! **The cost is not the arithmetic's throughput.** An `i64` add-recurrence is
//! a closed form LLVM's scalar evolution rewrites -- Codon's build of this
//! program does not run the loop at all, which is why it finishes in process
//! startup. `fadd` is not associative, so the same recurrence on `double` may
//! not be reassociated, folded or vectorised by any pass, and 50M dependent
//! four-cycle adds is what is left: ~70 ms against Codon's ~0 on this machine.
//! DESIGN.md#performance finding 9.
//!
//! So the unit here is a **loop**, and the boundary is the loop's edges rather
//! than a call. Everything the region carries lives in an `i64` alloca:
//!
//!   * the counter, its end and its step, read once out of the tagged
//!     `IteratorSlots` the pre-header already filled
//!   * every block parameter of a block in the region
//!   * every local and every global the region reads or writes
//!
//! Allocas rather than phis on purpose. The tagged path's phis are `(double,
//! i32)` pairs and the region's values are `i64`s, so a region block cannot use
//! them; building `i64` phis instead would mean teaching `wire_edge` two
//! shapes. An alloca per carried value says the same thing to `mem2reg`, which
//! promotes them to exactly those phis before any other pass looks -- and the
//! conversions then sit in the pre-header and the exit, where they run once.
//!
//! ## What the region may contain
//!
//! Deliberately less than `int_specialize`'s subset, because a region is
//! entered from tagged code that keeps running afterwards, and every widening
//! here is a new way for the two to disagree:
//!
//!   * `+`, `-`, `*` on ints, with the same 2^53 trap the tagged path emits at
//!     the same offsets -- `//` and `%` are out until the zero-divisor trap's
//!     interaction with an enclosing handler is worked through
//!   * comparisons, feeding a `Branch` in their own block
//!   * integer and bool constants
//!   * loads and stores of locals and globals whose value is an int there
//!   * one `ForIter` over a range, at the header: a nested loop would need its
//!     own counter seeded from a `GetIter` inside the region
//!
//! and no calls, no allocation, no subscripts, no `return`, and no handler.
//! **No allocation is what makes promoting a global sound**: nothing in the
//! region can run the collector, which is the only other reader of a global's
//! slot, and `safepoint_blocks` independently drops the safepoint from a loop
//! that cannot allocate.
//!
//! ## What a promoted slot must be
//!
//! A slot is carried in with `fptosi` and written back with `sitofp`, so the
//! round trip has to be exact -- and it has to be exact *on a path that never
//! writes it*, because a loop whose range is empty, or whose body takes a
//! branch that skips the store, still leaves the region through the same exit.
//! Writing back a zero there would turn `x = "a"` into `x = 0`.
//!
//! So the rule is not about the region at all: a promoted slot must hold an int
//! **everywhere**. A local qualifies when every load and store of it in this
//! function is tagged `Int`; a global when the whole program's tag for it is
//! `Int`, which is the only answer that holds for a name another unit may
//! write. Then the seed is the value the slot had, a path that skips the store
//! writes that same value back, and the two paths cannot disagree.

use super::*;
use crate::ir;
use crate::ir::types::CmpOp;
use inkwell::values::PhiValue;
use std::collections::BTreeMap;

/// One loop the region emitter can take, keyed in `plan` by its header.
pub(crate) struct IntLoop {
    pub(crate) header: ir::BlockId,
    /// The header and every block reachable from it before it is reached again.
    pub(crate) blocks: BTreeSet<ir::BlockId>,
    /// Locals the region reads or writes, each proved to hold an int at every
    /// point in this function.
    pub(crate) locals: BTreeSet<u32>,
    /// Globals it reads or writes, each proved to hold an int program-wide.
    pub(crate) globals: BTreeSet<String>,
    /// Locals and globals the region stores to, which are what an exit edge
    /// writes back to the tagged slot.
    pub(crate) written_locals: BTreeSet<u32>,
    pub(crate) written_globals: BTreeSet<String>,
}

/// The `i64` allocas one region carries its state in, built in the entry block.
pub(crate) struct IntLoopSlots<'ctx> {
    /// One per block parameter of a block in the region. A parameter that
    /// carries the range iterator has none -- there is no integer to carry.
    pub(crate) params: HashMap<ir::ValueId, PointerValue<'ctx>>,
    pub(crate) locals: HashMap<u32, PointerValue<'ctx>>,
    pub(crate) globals: HashMap<String, PointerValue<'ctx>>,
    /// The counter. Its end is not carried: the pre-header turns it into
    /// `limit`, which is the only thing the loop's test reads.
    pub(crate) current: PointerValue<'ctx>,
    pub(crate) step: PointerValue<'ctx>,
    /// Where the counter stops: `start + trips * step`, computed once in the
    /// pre-header so the loop's exit test is a single `ne` against it.
    pub(crate) limit: PointerValue<'ctx>,
    /// The tagged iterator the pre-header handed in, kept so an exit edge can
    /// pass it on to a parameter that carries it.
    pub(crate) iterator: Option<RuntimeValue<'ctx>>,
    /// Whether any arithmetic in the region left the exactly-representable
    /// range. An `i1` accumulated by the body and read once on the way out --
    /// see `accumulate_overflow`.
    pub(crate) overflowed: PointerValue<'ctx>,
}

/// Every loop in `func` the region emitter can take, keyed by header block.
///
/// Outermost-first and non-overlapping: a header inside another region's blocks
/// is dropped, because the outer region already emits it.
pub(crate) fn plan(
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    index_loops: &HashMap<ir::ValueId, ir::ValueId>,
    module: &str,
    global_tags: &ir::tags::GlobalTags,
) -> BTreeMap<ir::BlockId, IntLoop> {
    if func.is_generator {
        return BTreeMap::new();
    }
    let iterators = iterator_values(func);
    let sources = iterator_sources(func);
    let mut planned: BTreeMap<ir::BlockId, IntLoop> = BTreeMap::new();
    let mut covered: BTreeSet<ir::BlockId> = BTreeSet::new();
    for header in ir::escape::loop_headers(func) {
        if covered.contains(&header) {
            continue;
        }
        let Some(region) =
            eligible(func, tags, &iterators, &sources, index_loops, module, global_tags, header)
        else {
            continue;
        };
        covered.extend(region.blocks.iter().copied());
        planned.insert(header, region);
    }
    planned
}

/// Whether `header` names a loop the region emitter can take, and what it
/// carries if so.
#[allow(clippy::too_many_arguments)]
fn eligible(
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    iterators: &BTreeSet<ir::ValueId>,
    sources: &HashMap<ir::ValueId, ir::ValueId>,
    index_loops: &HashMap<ir::ValueId, ir::ValueId>,
    module: &str,
    global_tags: &ir::tags::GlobalTags,
    header: ir::BlockId,
) -> Option<IntLoop> {
    let blocks = loop_region(func, header);

    // The header drives a plain `for` over a range. `exhausted` is a `yield
    // from`, whose exit edge carries a value the region has no form for, and an
    // `enumerate`/`zip` header is rewritten into an index loop by a pass that
    // owns those blocks already.
    let ir::Terminator::ForIter { iter, exhausted: None, .. } = &func.blocks[header.0 as usize].term
    else {
        return None;
    };
    if index_loops.contains_key(iter) {
        return None;
    }

    // Over a **range**, and nothing else. The whole region reads the
    // iterator's three slots as `start`/`end`/`step` and counts between them,
    // which for a list's iterator are its index, its length and one -- so a
    // `for x in xs` taken here would hand the body the *index* and call it the
    // element. Nothing checked before, because nothing had to: a list's element
    // had no tag, so `is_int_or_bool` refused the loop a step later. Giving an
    // attribute or a parameter a real element type is what made a list's
    // element `Int` and this loop shape reachable for one, and
    // `tests/cases/for_loop_ir.py` is the program that says so -- `early([4, 5, 6],
    // 5)` answered `-1` and `leaks([1, 2, 3])` answered `2`, both of them the
    // index.
    if sources.get(iter).map(|source| tags.tag(*source)) != Some(ir::tags::Tag::Range) {
        return None;
    }

    // Nothing outside may land in the middle: the seeding runs on the edge into
    // the header, so a jump straight into the body would read unwritten slots.
    for (index, block) in func.blocks.iter().enumerate() {
        if blocks.contains(&ir::BlockId(index as u32)) {
            continue;
        }
        for (target, _) in block.term.edges() {
            if blocks.contains(&target) && target != header {
                return None;
            }
        }
    }


    let is_int_or_bool = |value: ir::ValueId| {
        matches!(tags.tag(value), ir::tags::Tag::Int | ir::tags::Tag::Bool)
    };

    let mut region = IntLoop {
        header,
        blocks: blocks.clone(),
        locals: BTreeSet::new(),
        globals: BTreeSet::new(),
        written_locals: BTreeSet::new(),
        written_globals: BTreeSet::new(),
    };

    // Values the region defines itself. A use of anything else -- a value from
    // a dominating block outside -- has no `i64` form here, so the region is
    // refused rather than importing it.
    let mut defined: BTreeSet<ir::ValueId> = BTreeSet::new();
    for id in &blocks {
        let block = &func.blocks[id.0 as usize];
        defined.extend(block.params.iter().copied());
        for inst in &block.insts {
            defined.extend(inst.defined_value());
        }
        if let ir::Terminator::ForIter { element, .. } = &block.term {
            defined.insert(*element);
        }
    }

    for id in &blocks {
        let block = &func.blocks[id.0 as usize];
        // A raise can land here, and the region has no exception state -- and
        // nothing in the subset raises anyway, so this only ever excludes a
        // loop that is inside a `try`.
        if block.handler.is_some() {
            return None;
        }
        for param in &block.params {
            if !iterators.contains(param) && !is_int_or_bool(*param) {
                return None;
            }
        }
        for inst in &block.insts {
            let ok = match inst {
                ir::Inst::Const { dst, value } => {
                    matches!(value, ir::Const::Int(_) | ir::Const::Bool(_)) && is_int_or_bool(*dst)
                }
                ir::Inst::LoadLocal { dst, local } => {
                    region.locals.insert(local.0);
                    is_int_or_bool(*dst)
                }
                ir::Inst::StoreLocal { local, val } => {
                    region.locals.insert(local.0);
                    region.written_locals.insert(local.0);
                    is_int_or_bool(*val)
                }
                ir::Inst::LoadGlobal { dst, name } => {
                    region.globals.insert(name.clone());
                    is_int_or_bool(*dst)
                }
                ir::Inst::StoreGlobal { name, val } => {
                    region.globals.insert(name.clone());
                    region.written_globals.insert(name.clone());
                    is_int_or_bool(*val)
                }
                // This region has neither tags nor heap roots. Without a
                // complete bound proof, promotion must stay in tagged code,
                // including // and % on legacy wide inline integers. Neither
                // a machine trap nor replay of the region is a valid fallback.
                ir::Inst::Bin { .. } => false,
                ir::Inst::Cmp { lhs, rhs, .. } => is_int_or_bool(*lhs) && is_int_or_bool(*rhs),
                _ => false,
            };
            if !ok {
                return None;
            }
            if !inst.used_values().iter().all(|value| defined.contains(value)) {
                return None;
            }
        }
        match &block.term {
            // The one `ForIter`, at the header. A nested loop would need a
            // counter of its own, seeded from a `GetIter` the region has no arm
            // for.
            ir::Terminator::ForIter { .. } if *id == header => {}
            ir::Terminator::Jump { args, .. } => {
                if !args.iter().all(|value| defined.contains(value)) {
                    return None;
                }
            }
            ir::Terminator::Branch { cond, then_args, else_args, .. } => {
                // The condition is an `i1` produced here, never carried: a
                // comparison in this same block, exactly as `int_specialize`
                // requires.
                let from_cmp = block
                    .insts
                    .iter()
                    .any(|inst| matches!(inst, ir::Inst::Cmp { dst, .. } if dst == cond));
                if !from_cmp
                    || !then_args.iter().chain(else_args).all(|value| defined.contains(value))
                {
                    return None;
                }
            }
            _ => return None,
        }
    }

    // Every promoted slot must hold an int outside the region as well as in
    // it, or the value written back on a path that never stored is not the
    // value that was read in. For a local that is this function's own
    // question; for a global it is the whole program's, since another unit may
    // hold the name.
    for local in &region.locals {
        if !local_is_int(func, tags, *local) {
            return None;
        }
    }
    for global in &region.globals {
        if global_tags.get(&(module.to_owned(), global.clone())) != Some(&ir::tags::Tag::Int) {
            return None;
        }
    }

    if region.locals.is_empty() && region.globals.is_empty() {
        // Nothing carried means nothing accumulates, so there is no dependency
        // chain to take off the critical path and no reason to emit a second
        // shape of loop.
        return None;
    }
    Some(region)
}

/// Whether every load and store of `local` in this function is an int.
///
/// The question a promoted slot has to answer, and it is asked of the whole
/// function rather than of the region: the seed comes from before the loop and
/// the write-back lands after it, so a store anywhere else that puts something
/// else in the slot is what would make the round trip lossy.
///
/// A local some read checks for being unassigned (`CheckBound` on
/// `$local:name`) is never one: the write-back after a loop whose body did not
/// run would store an int over the TAG_UNSET that check is looking for.
fn local_is_int(func: &ir::Func, tags: &ir::tags::TagInfo, local: u32) -> bool {
    let name = func.locals.get(local as usize).map(String::as_str);
    let checked = func.blocks.iter().flat_map(|block| &block.insts).any(|inst| matches!(inst,
        ir::Inst::CheckBound { name: checked, .. }
            if checked.strip_prefix(ir::lower::UNBOUND_LOCAL_PREFIX).is_some_and(|checked| Some(checked) == name)));
    !checked && func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .all(|inst| match inst {
            ir::Inst::LoadLocal { dst, local: id } if id.0 == local => {
                tags.tag(*dst) == ir::tags::Tag::Int
            }
            ir::Inst::StoreLocal { val, local: id } if id.0 == local => {
                tags.tag(*val) == ir::tags::Tag::Int
            }
            // Every other instruction says nothing about this slot: a local is
            // reached only through these two.
            _ => true,
        })
}

/// The header and every block a back edge to it can run through.
///
/// `ir_codegen`'s `loop_body_blocks` under another name, kept here so the two
/// readers of the same rule do not have to share a private helper: a back edge
/// is an edge to a block that does not come after its source, and the body is
/// every block between the two.
fn loop_region(func: &ir::Func, header: ir::BlockId) -> BTreeSet<ir::BlockId> {
    let mut body = BTreeSet::new();
    body.insert(header);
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

/// Every value that names a range iterator, propagated along edges.
///
/// A `GetIter` mints one, and it then crosses into the loop as a block
/// parameter -- so the header and the body call the same iterator by different
/// names. The fixpoint is what makes both of them recognisable as "not an
/// integer, and not something the region carries".
pub(crate) fn iterator_values(func: &ir::Func) -> BTreeSet<ir::ValueId> {
    let mut carried: BTreeSet<ir::ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter_map(|inst| match inst {
            ir::Inst::GetIter { dst, .. } => Some(*dst),
            _ => None,
        })
        .collect();
    loop {
        let mut changed = false;
        for block in &func.blocks {
            for (target, args) in block.term.edges() {
                for (arg, param) in args.iter().zip(&func.blocks[target.0 as usize].params) {
                    if carried.contains(arg) {
                        changed |= carried.insert(*param);
                    }
                }
            }
        }
        if !changed {
            break;
        }
    }
    carried
}

/// The range each iterator-carrying value came from, by the `GetIter`'s
/// iterable. `iterator_values`' twin, propagated the same way.
fn iterator_sources(func: &ir::Func) -> HashMap<ir::ValueId, ir::ValueId> {
    let mut source: HashMap<ir::ValueId, ir::ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter_map(|inst| match inst {
            ir::Inst::GetIter { dst, iterable } => Some((*dst, *iterable)),
            _ => None,
        })
        .collect();
    loop {
        let mut changed = false;
        for block in &func.blocks {
            for (target, args) in block.term.edges() {
                for (arg, param) in args.iter().zip(&func.blocks[target.0 as usize].params) {
                    if let Some(iterable) = source.get(arg).copied() {
                        changed |= source.insert(*param, iterable).is_none();
                    }
                }
            }
        }
        if !changed {
            break;
        }
    }
    source
}

/// `range(a, b, c)` with all three bounds compile-time integers, for the range
/// `iter` walks.
///
/// Why bother, when the pre-header can read the same three numbers out of the
/// iterator's slots at run time: **the bounds decide whether the loop runs at
/// all.** Scalar evolution can close a `sum += k` recurrence over a counted
/// loop and delete it, and it declines to when the trip count is symbolic --
/// the closed form is `n*(2a + (n-1)d)/2`, which `indvars` judges too expensive
/// to expand against unknowns. With the constants in hand it folds to one
/// `add`, and 50M iterations become none. That is the whole of `sum` after the
/// trap stopped being a side exit.
///
/// `origins` is what makes it reach: `nums = range(50000000)` then `for k in
/// nums` puts a global between the `MakeRange` and the `GetIter`, and resolving
/// through one is exactly what that pass does -- only for a global the whole
/// program stores once, which is the rule that makes reading it back safe.
fn constant_bounds(
    func: &ir::Func,
    origins: &ir::origin::Origins,
    iter: ir::ValueId,
) -> Option<(i64, i64, i64)> {
    let iterable = iterator_sources(func).get(&iter).copied()?;
    let built = origins.of(iterable).unwrap_or(iterable);
    let (start, end, step) = func
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            ir::Inst::MakeRange { dst, start, end, step } if *dst == built => {
                Some((*start, *end, *step))
            }
            _ => None,
        })?;
    let integer = |value: ir::ValueId| {
        let defined = origins.of(value).unwrap_or(value);
        func.blocks
            .iter()
            .flat_map(|block| block.insts.iter())
            .find_map(|inst| match inst {
                ir::Inst::Const { dst, value: ir::Const::Int(number) } if *dst == defined => {
                    Some(*number)
                }
                _ => None,
            })
    };
    Some((integer(start)?, integer(end)?, integer(step)?))
}

/// The allocas one region carries its state in, all in the entry block so
/// `mem2reg` can promote them.
pub(crate) fn build_slots<'ctx>(
    state: &CompilerState<'ctx>,
    func: &ir::Func,
    region: &IntLoop,
    iterators: &BTreeSet<ir::ValueId>,
) -> Result<IntLoopSlots<'ctx>, String> {
    let i64_type = state.context.i64_type();
    let mut params = HashMap::new();
    for id in &region.blocks {
        for param in &func.blocks[id.0 as usize].params {
            if iterators.contains(param) {
                continue;
            }
            params.insert(
                *param,
                entry_alloca(state, i64_type, &format!("i64_loop_p{}", param.0))?,
            );
        }
    }
    let mut locals = HashMap::new();
    for local in &region.locals {
        locals.insert(
            *local,
            entry_alloca(state, i64_type, &format!("i64_loop_local{local}"))?,
        );
    }
    let mut globals = HashMap::new();
    for name in &region.globals {
        globals.insert(
            name.clone(),
            entry_alloca(state, i64_type, "i64_loop_global")?,
        );
    }
    Ok(IntLoopSlots {
        params,
        locals,
        globals,
        current: entry_alloca(state, i64_type, "i64_loop_current")?,
        step: entry_alloca(state, i64_type, "i64_loop_step")?,
        limit: entry_alloca(state, i64_type, "i64_loop_limit")?,
        iterator: None,
        overflowed: entry_alloca(state, state.context.bool_type(), "i64_loop_overflowed")?,
    })
}

/// Emit every block of one region, in `i64`.
///
/// `llvm_blocks[header]` becomes the region's **pre-header**: the tagged block
/// every edge from outside already branches to, filled here with the
/// conversions that seed the region and a jump into the loop proper. The real
/// header is a fresh block only the back edge and the pre-header reach, which
/// is what keeps the seeding off the iteration path -- and what lets
/// `wire_edge` stay exactly as it was, wiring the tagged phis of a block it has
/// no idea is a region entry.
#[allow(clippy::too_many_arguments)]
pub(crate) fn emit<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &UnitState<'ctx>,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    region: &IntLoop,
    slots: &mut IntLoopSlots<'ctx>,
    llvm_blocks: &[BasicBlock<'ctx>],
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    locals: &[Slot<'ctx>],
    iterators: &BTreeSet<ir::ValueId>,
    origins: &ir::origin::Origins,
    iters: &HashMap<ir::ValueId, IteratorSlots<'ctx>>,
    function: FunctionValue<'ctx>,
) -> Result<(), String> {
    let i64_type = state.context.i64_type();
    let name = &func.name;
    let header_bb = state.context.append_basic_block(function, "i64_loop_header");

    // The pre-header. Everything read here was put in place by the tagged path
    // -- the phis by `wire_edge`, the iterator's three slots by the `GetIter`
    // that minted it -- so a range that arrived through a global reads back the
    // same as one built in the block above.
    state.builder.position_at_end(llvm_blocks[region.header.0 as usize]);
    let ir::Terminator::ForIter { iter, .. } = &func.blocks[region.header.0 as usize].term else {
        return Err(format!("{name}: an i64 loop header does not drive a `for`"));
    };
    let header_params = &func.blocks[region.header.0 as usize].params;
    for (index, param) in header_params.iter().enumerate() {
        let (value_phi, _) = *phis[region.header.0 as usize]
            .get(index)
            .ok_or_else(|| format!("{name}: {param} has no phi at an i64 loop entry"))?;
        let payload = value_phi.as_basic_value().into_float_value();
        match slots.params.get(param).copied() {
            Some(shadow) => {
                let raw = state
                    .builder
                    .build_float_to_signed_int(payload, i64_type, "i64_loop_arg")
                    .map_err(builder_error)?;
                state.builder.build_store(shadow, raw).map_err(builder_error)?;
            }
            // The parameter that carries the iterator. It has no integer form,
            // and the tagged value is what an exit edge hands on.
            None => {
                let (_, tag_phi) = phis[region.header.0 as usize][index];
                slots.iterator = Some(RuntimeValue::new(
                    payload,
                    tag_phi.as_basic_value().into_int_value(),
                ));
            }
        }
    }

    let iterator_slots = *iters
        .get(iter)
        .ok_or_else(|| format!("{name}: {iter} has no iterator state at an i64 loop entry"))?;
    let bound = |tagged: PointerValue<'ctx>, label: &str| -> Result<IntValue<'ctx>, String> {
        let loaded = state
            .builder
            .build_load(state.f64_type, tagged, "i64_loop_bound")
            .map_err(builder_error)?
            .into_float_value();
        state
            .builder
            .build_float_to_signed_int(loaded, i64_type, label)
            .map_err(builder_error)
    };
    // Compile-time bounds where the range has them, and the slots otherwise.
    // The difference is not three loads: it is whether the trip count is a
    // constant, which is what decides if the loop survives at all.
    let constants = constant_bounds(func, origins, *iter);
    let (start, end, step) = match constants {
        Some((a, b, c)) => (
            i64_type.const_int(a as u64, true),
            i64_type.const_int(b as u64, true),
            i64_type.const_int(c as u64, true),
        ),
        None => (
            bound(iterator_slots.current_ptr, "i64_loop_start")?,
            bound(iterator_slots.end_ptr, "i64_loop_end")?,
            bound(iterator_slots.step_ptr, "i64_loop_step_bound")?,
        ),
    };
    state
        .builder
        .build_store(slots.current, start)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(slots.step, step)
        .map_err(builder_error)?;

    // The counter's **limit**, so the loop's exit test is `current != limit`
    // rather than a `select` between counting up and counting down.
    //
    // That is not a micro-optimisation of three instructions; it is the whole
    // point of the region. Scalar evolution can only rewrite a loop it can
    // count, a `select` between two comparisons is not an affine exit
    // condition, and `sum`'s bounds arrive as *loads* -- the range crossed a
    // global, so nothing folds the direction away. With a limit the counter is
    // `{start,+,step}` exiting on `ne`, the trip count is the `n` computed
    // here, and the accumulation over it is a closed form LLVM evaluates
    // instead of running. Everything below is once, in the pre-header.
    let one = i64_type.const_int(1, false);
    let zero = i64_type.const_zero();
    let positive = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, step, zero, "i64_loop_step_pos")
        .map_err(builder_error)?;
    // `n = ceil((end - start) / step)`, in whichever direction step travels:
    // toward zero for a truncating divide, so the numerator is nudged by one
    // less than a step first.
    let span = state
        .builder
        .build_int_sub(end, start, "i64_loop_span")
        .map_err(builder_error)?;
    let step_down = state
        .builder
        .build_int_sub(step, one, "i64_loop_step_down")
        .map_err(builder_error)?;
    let step_up = state
        .builder
        .build_int_add(step, one, "i64_loop_step_up")
        .map_err(builder_error)?;
    let nudge = state
        .builder
        .build_select(positive, step_down, step_up, "i64_loop_nudge")
        .map_err(builder_error)?
        .into_int_value();
    let numerator = state
        .builder
        .build_int_add(span, nudge, "i64_loop_numerator")
        .map_err(builder_error)?;
    // A zero step never reaches here -- `range(a, b, 0)` is refused where the
    // range is built -- but `sdiv` by it would be undefined rather than merely
    // wrong, so the divisor says so explicitly.
    let divisor_zero = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, step, zero, "i64_loop_step_zero")
        .map_err(builder_error)?;
    let divisor = state
        .builder
        .build_select(divisor_zero, one, step, "i64_loop_divisor")
        .map_err(builder_error)?
        .into_int_value();
    let counted = state
        .builder
        .build_int_signed_div(numerator, divisor, "i64_loop_counted")
        .map_err(builder_error)?;
    // A range that runs the wrong way is empty, not negative.
    let empty = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLT, counted, zero, "i64_loop_empty")
        .map_err(builder_error)?;
    let trips = state
        .builder
        .build_select(empty, zero, counted, "i64_loop_trips")
        .map_err(builder_error)?
        .into_int_value();
    let travelled = state
        .builder
        .build_int_mul(trips, step, "i64_loop_travelled")
        .map_err(builder_error)?;
    let limit = state
        .builder
        .build_int_add(start, travelled, "i64_loop_limit")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(slots.limit, limit)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(slots.overflowed, state.context.bool_type().const_zero())
        .map_err(builder_error)?;

    // Every slot is seeded from the value the tagged path left in it, including
    // one the region only writes: a body that never runs, or a branch that
    // skips the store, leaves through the same exit and writes this back.
    for local in &region.locals {
        let loaded = state
            .builder
            .build_load(state.f64_type, locals[*local as usize].value, "i64_loop_seed")
            .map_err(builder_error)?
            .into_float_value();
        let seeded = state
            .builder
            .build_float_to_signed_int(loaded, i64_type, "i64_loop_seed_int")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(slots.locals[local], seeded)
            .map_err(builder_error)?;
    }
    for global in &region.globals {
        let (value_ptr, _) = global_slot(state, scratch, global)?;
        let loaded = state
            .builder
            .build_load(state.f64_type, value_ptr, "i64_loop_seed")
            .map_err(builder_error)?
            .into_float_value();
        let seeded = state
            .builder
            .build_float_to_signed_int(loaded, i64_type, "i64_loop_seed_int")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(slots.globals[global], seeded)
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_unconditional_branch(header_bb)
        .map_err(builder_error)?;

    // The header's IR block is the pre-header now, so every branch the region
    // makes reads its targets through this rather than out of `llvm_blocks`.
    let target_block = |id: ir::BlockId| match id == region.header {
        true => header_bb,
        false => llvm_blocks[id.0 as usize],
    };

    for id in &region.blocks {
        let block = &func.blocks[id.0 as usize];
        state.builder.position_at_end(target_block(*id));
        // A value never escapes its block here either: whatever a successor
        // needs it takes out of the parameter alloca the edge wrote.
        let mut values: HashMap<ir::ValueId, IntValue<'ctx>> = HashMap::new();
        let mut conditions: HashMap<ir::ValueId, IntValue<'ctx>> = HashMap::new();
        for param in &block.params {
            if let Some(shadow) = slots.params.get(param) {
                let loaded = state
                    .builder
                    .build_load(i64_type, *shadow, "i64_loop_param")
                    .map_err(builder_error)?
                    .into_int_value();
                values.insert(*param, loaded);
            }
        }

        for inst in &block.insts {
            match inst {
                ir::Inst::Const { dst, value } => {
                    let constant = match value {
                        ir::Const::Int(number) => i64_type.const_int(*number as u64, true),
                        ir::Const::Bool(flag) => i64_type.const_int(*flag as u64, false),
                        _ => return Err(format!("{name}: non-int constant in an i64 loop")),
                    };
                    values.insert(*dst, constant);
                }
                ir::Inst::LoadLocal { dst, local } => {
                    let loaded = state
                        .builder
                        .build_load(i64_type, slots.locals[&local.0], "i64_loop_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    values.insert(*dst, loaded);
                }
                ir::Inst::StoreLocal { local, val } => {
                    let value = lookup_loop_int(&values, *val, name)?;
                    state
                        .builder
                        .build_store(slots.locals[&local.0], value)
                        .map_err(builder_error)?;
                }
                ir::Inst::LoadGlobal { dst, name: global } => {
                    let loaded = state
                        .builder
                        .build_load(i64_type, slots.globals[global], "i64_loop_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    values.insert(*dst, loaded);
                }
                ir::Inst::StoreGlobal { name: global, val } => {
                    let value = lookup_loop_int(&values, *val, name)?;
                    state
                        .builder
                        .build_store(slots.globals[global], value)
                        .map_err(builder_error)?;
                }
                ir::Inst::Bin { dst, op, lhs, rhs, .. } => {
                    let left = lookup_loop_int(&values, *lhs, name)?;
                    let right = lookup_loop_int(&values, *rhs, name)?;
                    let (out, overflow) = emit_i64_arithmetic(state, op.base(), left, right)?;
                    // The same boundary as the tagged path:
                    // pyib traps where a double stops representing every integer
                    // exactly, and an i64 loop is an optimisation, not a wider
                    // integer. *Where* it traps is what differs -- see
                    // `accumulate_overflow`.
                    accumulate_overflow(state, slots, out, overflow)?;
                    values.insert(*dst, out);
                }
                ir::Inst::Cmp { dst, op, lhs, rhs } => {
                    let left = lookup_loop_int(&values, *lhs, name)?;
                    let right = lookup_loop_int(&values, *rhs, name)?;
                    let predicate = match op {
                        CmpOp::Eq => inkwell::IntPredicate::EQ,
                        CmpOp::Ne => inkwell::IntPredicate::NE,
                        CmpOp::Lt => inkwell::IntPredicate::SLT,
                        CmpOp::Le => inkwell::IntPredicate::SLE,
                        CmpOp::Gt => inkwell::IntPredicate::SGT,
                        CmpOp::Ge => inkwell::IntPredicate::SGE,
                        other => {
                            return Err(format!("{name}: {other:?} is not in the i64 loop subset"))
                        }
                    };
                    let out = state
                        .builder
                        .build_int_compare(predicate, left, right, "i64_loop_cmp")
                        .map_err(builder_error)?;
                    conditions.insert(*dst, out);
                    let widened = state
                        .builder
                        .build_int_z_extend(out, i64_type, "i64_loop_bool")
                        .map_err(builder_error)?;
                    values.insert(*dst, widened);
                }
                other => return Err(format!("{name}: {other:?} is not in the i64 loop subset")),
            }
        }

        match &block.term {
            ir::Terminator::Jump { target, args } => {
                match region.blocks.contains(target) {
                    true => store_edge(state, func, slots, *target, args, &values, name)?,
                    false => leave(
                        state, scratch, tags, region, slots, phis, locals, iterators, function,
                        *target, args, &values, name,
                    )?,
                }
                state
                    .builder
                    .build_unconditional_branch(target_block(*target))
                    .map_err(builder_error)?;
            }
            ir::Terminator::Branch {
                cond,
                then_block,
                then_args,
                else_block,
                else_args,
            } => {
                let condition = conditions
                    .get(cond)
                    .copied()
                    .ok_or_else(|| format!("{name}: an i64 loop branch is not on a comparison"))?;
                // Where the branch itself goes. Not `target_block(*id)`: the
                // 2^53 trap splits the block it checks in, so by here the
                // builder may be several blocks past the one this IR block
                // started as, and putting the branch back at the start would
                // leave the split's continuation without a terminator.
                let branching = state
                    .builder
                    .get_insert_block()
                    .ok_or_else(|| format!("{name}: no block to branch from in an i64 loop"))?;
                // Each side leaves from a block of its own, so the write-back an
                // exit needs does not run on the edge that stays in the loop.
                // An empty one for the edge that stays is folded before any
                // other pass looks.
                let then_bb = edge_block(
                    state, scratch, func, tags, region, slots, phis, locals, iterators, function,
                    *then_block, then_args, &values, &target_block, name, "i64_loop_then",
                )?;
                let else_bb = edge_block(
                    state, scratch, func, tags, region, slots, phis, locals, iterators, function,
                    *else_block, else_args, &values, &target_block, name, "i64_loop_else",
                )?;
                state.builder.position_at_end(branching);
                state
                    .builder
                    .build_conditional_branch(condition, then_bb, else_bb)
                    .map_err(builder_error)?;
            }
            ir::Terminator::ForIter {
                element,
                body,
                body_args,
                exit,
                exit_args,
                ..
            } => {
                let current = state
                    .builder
                    .build_load(i64_type, slots.current, "i64_loop_current")
                    .map_err(builder_error)?
                    .into_int_value();
                let step = state
                    .builder
                    .build_load(i64_type, slots.step, "i64_loop_step")
                    .map_err(builder_error)?
                    .into_int_value();
                let limit = state
                    .builder
                    .build_load(i64_type, slots.limit, "i64_loop_limit")
                    .map_err(builder_error)?
                    .into_int_value();
                let next = state
                    .builder
                    .build_int_add(current, step, "i64_loop_next")
                    .map_err(builder_error)?;
                // The pre-header already counted the trips and turned them into
                // the value the counter stops on, so the direction of travel is
                // not a question here.
                let has_next = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::NE,
                        current,
                        limit,
                        "i64_loop_has_next",
                    )
                    .map_err(builder_error)?;

                let yield_bb = state.context.append_basic_block(function, "i64_loop_yield");
                let exit_bb = state.context.append_basic_block(function, "i64_loop_leave");
                state
                    .builder
                    .build_conditional_branch(has_next, yield_bb, exit_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(yield_bb);
                state
                    .builder
                    .build_store(slots.current, next)
                    .map_err(builder_error)?;
                // The element is the body's last parameter, produced by the step
                // rather than carried by an edge: a range yields the counter it
                // had before the increment.
                let mut body_values = values.clone();
                body_values.insert(*element, current);
                let mut with_element = body_args.clone();
                with_element.push(*element);
                store_edge(state, func, slots, *body, &with_element, &body_values, name)?;
                state
                    .builder
                    .build_unconditional_branch(target_block(*body))
                    .map_err(builder_error)?;

                state.builder.position_at_end(exit_bb);
                leave(
                    state, scratch, tags, region, slots, phis, locals, iterators, function, *exit,
                    exit_args, &values, name,
                )?;
                state
                    .builder
                    .build_unconditional_branch(target_block(*exit))
                    .map_err(builder_error)?;
            }
            other => return Err(format!("{name}: {other:?} does not end an i64 loop block")),
        }
    }
    Ok(())
}

/// Record that `value` left the exactly-representable range, without leaving
/// the loop to say so.
///
/// `int_specialize`'s `emit_range_trap` branches to a trap block at the check,
/// which is correct and is the wrong shape here: a branch out of the body is a
/// **side exit**, and a loop with one is a loop LLVM may not delete, vectorise
/// or rewrite in closed form. `sum` is the cost of that -- scalar evolution
/// already computes the answer (`add i64 %seed, 1249999975000000` sits in the
/// exit block) and the loop runs 50M times anyway, purely to keep asking
/// whether to trap.
///
/// So the check becomes an `or` into a flag and the *trap* moves to the way
/// out, where `leave` reads it. That is observationally identical rather than
/// merely close: the subset forbids calls, allocation and IO, so nothing
/// between the offending iteration and the exit can be seen -- and the promoted
/// slots are written back after the check, on a path the trap does not reach.
/// The message and the exit status are the ones the tagged path gives.
///
/// What it does not do is remove the work. The flag is a second recurrence, and
/// a predicate over a chrec is not something scalar evolution closes, so the
/// loop still runs -- branch-free and vectorisable now rather than a dependent
/// chain of compares. Deleting it outright needs the bound proved at compile
/// time, which needs the range's constants through the global they cross.
fn accumulate_overflow<'ctx>(
    state: &CompilerState<'ctx>,
    slots: &IntLoopSlots<'ctx>,
    value: IntValue<'ctx>,
    overflow: IntValue<'ctx>,
) -> Result<(), String> {
    let i64_type = state.context.i64_type();
    let limit = i64_type.const_int(1 << 53, false);
    let low = state
        .builder
        .build_int_neg(limit, "i64_loop_range_low")
        .map_err(builder_error)?;
    let above = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGE, value, limit, "i64_loop_above")
        .map_err(builder_error)?;
    let below = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLE, value, low, "i64_loop_below")
        .map_err(builder_error)?;
    let out_of_range = state
        .builder
        .build_or(above, below, "i64_loop_out_of_range")
        .map_err(builder_error)?;
    let out_of_range = state
        .builder
        .build_or(out_of_range, overflow, "i64_loop_unsafe")
        .map_err(builder_error)?;
    let seen = state
        .builder
        .build_load(state.context.bool_type(), slots.overflowed, "i64_loop_seen")
        .map_err(builder_error)?
        .into_int_value();
    let merged = state
        .builder
        .build_or(seen, out_of_range, "i64_loop_overflow")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(slots.overflowed, merged)
        .map_err(builder_error)?;
    Ok(())
}

/// The trap the body deferred, on the way out of the region.
fn emit_deferred_trap<'ctx>(
    state: &mut CompilerState<'ctx>,
    slots: &IntLoopSlots<'ctx>,
    function: FunctionValue<'ctx>,
) -> Result<(), String> {
    let seen = state
        .builder
        .build_load(
            state.context.bool_type(),
            slots.overflowed,
            "i64_loop_seen_exit",
        )
        .map_err(builder_error)?
        .into_int_value();
    let trap_bb = state
        .context
        .append_basic_block(function, "i64_loop_range_trap");
    let ok_bb = state
        .context
        .append_basic_block(function, "i64_loop_range_ok");
    state
        .builder
        .build_conditional_branch(seen, trap_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(trap_bb);
    emit_trap(
        state,
        "pyib: integer arithmetic exceeded 2**53, where a float stops representing every integer exactly",
    )?;
    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// An edge that stays inside the region: write each argument into the
/// parameter alloca the target reads it back out of.
fn store_edge<'ctx>(
    state: &CompilerState<'ctx>,
    func: &ir::Func,
    slots: &IntLoopSlots<'ctx>,
    target: ir::BlockId,
    args: &[ir::ValueId],
    values: &HashMap<ir::ValueId, IntValue<'ctx>>,
    name: &str,
) -> Result<(), String> {
    for (arg, param) in args.iter().zip(&func.blocks[target.0 as usize].params) {
        // A parameter carrying the iterator has no alloca: the counter is the
        // region's, not the edge's.
        let Some(shadow) = slots.params.get(param).copied() else {
            continue;
        };
        let value = lookup_loop_int(values, *arg, name)?;
        state
            .builder
            .build_store(shadow, value)
            .map_err(builder_error)?;
    }
    Ok(())
}

/// A block that does the region's exit work and then jumps on, for a `Branch`
/// whose two sides do not both leave.
///
/// An edge that stays inside needs no block of its own -- the stores can go in
/// the branching block -- but building one either way keeps this to one shape,
/// and an empty block with one predecessor is folded before anything else runs.
#[allow(clippy::too_many_arguments)]
fn edge_block<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &UnitState<'ctx>,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    region: &IntLoop,
    slots: &IntLoopSlots<'ctx>,
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    locals: &[Slot<'ctx>],
    iterators: &BTreeSet<ir::ValueId>,
    function: FunctionValue<'ctx>,
    target: ir::BlockId,
    args: &[ir::ValueId],
    values: &HashMap<ir::ValueId, IntValue<'ctx>>,
    target_block: &dyn Fn(ir::BlockId) -> BasicBlock<'ctx>,
    name: &str,
    label: &str,
) -> Result<BasicBlock<'ctx>, String> {
    let edge = state.context.append_basic_block(function, label);
    state.builder.position_at_end(edge);
    if region.blocks.contains(&target) {
        store_edge(state, func, slots, target, args, values, name)?;
    } else {
        leave(
            state, scratch, tags, region, slots, phis, locals, iterators, function, target, args,
            values, name,
        )?;
    }
    state
        .builder
        .build_unconditional_branch(target_block(target))
        .map_err(builder_error)?;
    Ok(edge)
}

/// Leave the region: write every promoted slot back where the tagged path
/// reads it, and hand the target block's phis the tagged form of each argument.
#[allow(clippy::too_many_arguments)]
fn leave<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &UnitState<'ctx>,
    tags: &ir::tags::TagInfo,
    region: &IntLoop,
    slots: &IntLoopSlots<'ctx>,
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    locals: &[Slot<'ctx>],
    iterators: &BTreeSet<ir::ValueId>,
    function: FunctionValue<'ctx>,
    target: ir::BlockId,
    args: &[ir::ValueId],
    values: &HashMap<ir::ValueId, IntValue<'ctx>>,
    name: &str,
) -> Result<(), String> {
    // Before anything is written back: the body deferred every 2^53 check to
    // here, and a trap must not be preceded by the stores of a program that was
    // never going to reach them.
    emit_deferred_trap(state, slots, function)?;
    let i64_type = state.context.i64_type();
    let int_tag = tag_const(state, TAG_INT);

    // Only what the region actually stored: a slot it merely read still holds
    // the value the tagged path put there, tag and all.
    for local in &region.written_locals {
        let raw = state
            .builder
            .build_load(i64_type, slots.locals[local], "i64_loop_out")
            .map_err(builder_error)?
            .into_int_value();
        let payload = state
            .builder
            .build_signed_int_to_float(raw, state.f64_type, "i64_loop_out_value")
            .map_err(builder_error)?;
        let slot = &locals[*local as usize];
        state.builder.build_store(slot.value, payload).map_err(builder_error)?;
        state.builder.build_store(slot.tag, int_tag).map_err(builder_error)?;
    }
    for global in &region.written_globals {
        let raw = state
            .builder
            .build_load(i64_type, slots.globals[global], "i64_loop_out")
            .map_err(builder_error)?
            .into_int_value();
        let payload = state
            .builder
            .build_signed_int_to_float(raw, state.f64_type, "i64_loop_out_value")
            .map_err(builder_error)?;
        let (value_ptr, tag_ptr) = global_slot(state, scratch, global)?;
        state.builder.build_store(value_ptr, payload).map_err(builder_error)?;
        state.builder.build_store(tag_ptr, int_tag).map_err(builder_error)?;
    }
    let incoming = state
        .builder
        .get_insert_block()
        .ok_or_else(|| format!("{name}: no current block while leaving an i64 loop"))?;
    for (index, arg) in args.iter().enumerate() {
        let (value_phi, tag_phi) = *phis[target.0 as usize].get(index).ok_or_else(|| {
            format!("{name}: {target:?} has no phi for the argument an i64 loop leaves with")
        })?;
        // The one argument with no integer form is the iterator, which leaves
        // as the tagged value the pre-header handed in. Asking `iterators`
        // rather than taking a miss in `values` for one: a value absent because
        // it was never emitted must be an error here, not silently the loop's
        // range.
        let runtime = match values.get(arg).filter(|_| !iterators.contains(arg)) {
            Some(raw) => {
                let payload = state
                    .builder
                    .build_signed_int_to_float(*raw, state.f64_type, "i64_loop_exit_value")
                    .map_err(builder_error)?;
                let tag = match tags.tag(*arg) {
                    ir::tags::Tag::Bool => tag_const(state, TAG_BOOL),
                    _ => int_tag,
                };
                RuntimeValue::new(payload, tag)
            }
            None if iterators.contains(arg) => slots
                .iterator
                .ok_or_else(|| format!("{name}: {arg} leaves an i64 loop with no tagged form"))?,
            None => {
                return Err(format!("{name}: {arg} leaves an i64 loop with no i64 value"))
            }
        };
        value_phi.add_incoming(&[(&runtime.payload(), incoming)]);
        tag_phi.add_incoming(&[(&runtime.tag(), incoming)]);
    }
    Ok(())
}

fn lookup_loop_int<'ctx>(
    values: &HashMap<ir::ValueId, IntValue<'ctx>>,
    id: ir::ValueId,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    values
        .get(&id)
        .copied()
        .ok_or_else(|| format!("{name}: {id} has no i64 value in this loop"))
}
