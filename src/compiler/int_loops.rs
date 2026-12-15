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
//!   * `+`, `-`, `*` on ints, checked against the small range (|x| < 2^53).
//!     A result outside it does not trap or promote here: it sets a flag, and
//!     the way out *replays* the loop on the tagged path, which promotes to
//!     BigInt exactly as CPython would (see "Leaving early" below). `//` and
//!     `%` are out until the zero-divisor raise's interaction with an
//!     enclosing handler is worked through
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
//! function is tagged `Int` or `Integer`; a global when the whole program's tag
//! for it is one of those, which is the only answer that holds for a name
//! another unit may write. Then the seed is the value the slot had, a path that
//! skips the store writes that same value back, and the two paths cannot
//! disagree.
//!
//! `Integer` may be a BigInt at run time, whose payload is a handle rather than
//! a number. That is checked where it can be: the header's own block
//! **dispatches** each entry from outside the loop through a guard that every
//! seed is a small int (or a slot not written yet), and anything else runs the
//! tagged loop, which is emitted beside the region in full.
//!
//! ## Leaving early: replay
//!
//! The tagged loop is also where the region goes when its arithmetic leaves
//! the small range. Nothing the region does is visible outside it -- no calls,
//! no allocation, no IO, and its slots are written back only on a normal exit
//! -- so on overflow the way out branches back to the tagged header with the
//! values it was entered with, and the loop runs again from its start on the
//! path that promotes. The header's `entered` phi (filled in by `ir_codegen`)
//! is false on that edge, so a replay never re-enters the region.
//!
//! ## Proving the flag away
//!
//! The overflow flag is a recurrence of its own, read on the way out, and it
//! alone keeps scalar evolution from replacing a loop like `sum`'s by its
//! closed form. So the pre-header also tries a **run-time bound proof**
//! (`emit_bound_proof`): when every accumulator only adds or subtracts bounded
//! values, `max seed + trips * growth` bounds everything the loop can compute.
//! When that is under 2^52 the pre-header branches to a second copy of the
//! region with no flag at all, and that copy is the one LLVM deletes.

use super::*;
use crate::ir;
use crate::ir::types::{BinOp, CmpOp};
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
    /// Block parameters that only ever hold `None` -- the lowerer carries one
    /// around a loop as a placeholder. They have no `i64` form and need none:
    /// an exit hands on `None`.
    pub(crate) none_params: BTreeSet<ir::ValueId>,
}

/// The `i64` allocas one region carries its state in, built in the entry block.
/// The largest magnitude a small int holds: the tagged path's range, and the
/// one every value entering or computed in a region has to stay inside.
const SMALL_MAX: i64 = (1 << 53) - 1;

/// What `emit` leaves for the tagged emission of the same loop: where the
/// tagged header continues, and the blocks that replay into it.
pub(crate) struct IntLoopEntry<'ctx> {
    /// The tagged header's body. The header's own block keeps the phis and
    /// dispatches; the tagged loop runs on from here.
    pub(crate) tagged: BasicBlock<'ctx>,
    /// Blocks that branch back to the header to replay the loop tagged. Their
    /// edges are not entries from outside, so `entered` reads false on them.
    pub(crate) replays: Vec<BasicBlock<'ctx>>,
}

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
        let Some(region) = eligible(
            func,
            tags,
            &iterators,
            &sources,
            index_loops,
            module,
            global_tags,
            header,
        ) else {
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
    let ir::Terminator::ForIter {
        iter,
        exhausted: None,
        ..
    } = &func.blocks[header.0 as usize].term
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

    // `Integer` is an int that may have been promoted to a BigInt. The region
    // takes it anyway: the guard at its entry checks that every value it seeds
    // from is a small int at run time, and an operation that would leave the
    // small range replays the loop on the tagged path, which promotes.
    let is_int_or_bool = |value: ir::ValueId| {
        matches!(
            tags.tag(value),
            ir::tags::Tag::Int | ir::tags::Tag::Bool | ir::tags::Tag::Integer
        )
    };

    let mut region = IntLoop {
        header,
        blocks: blocks.clone(),
        locals: BTreeSet::new(),
        globals: BTreeSet::new(),
        written_locals: BTreeSet::new(),
        written_globals: BTreeSet::new(),
        none_params: BTreeSet::new(),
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
            if tags.tag(*param) == ir::tags::Tag::None {
                region.none_params.insert(*param);
                continue;
            }
            if !iterators.contains(param) && !is_int_or_bool(*param) {
                return None;
            }
        }
        for inst in &block.insts {
            let ok = match inst {
                ir::Inst::Const { dst, value } => {
                    let small = match value {
                        ir::Const::Int(number) => number.unsigned_abs() <= SMALL_MAX as u64,
                        ir::Const::Bool(_) => true,
                        _ => false,
                    };
                    small && is_int_or_bool(*dst)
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
                // `+`, `-` and `*`, checked against the small range. Promotion
                // stays in tagged code: an out-of-range result sets the
                // overflow flag, and the way out replays the whole loop on the
                // tagged path from the state it was entered with (`leave`).
                // `//` and `%` the same way: a zero divisor sets the flag, and
                // the replay is what raises `ZeroDivisionError`, at the same
                // iteration and inside the same handlers.
                ir::Inst::Bin {
                    dst, op, lhs, rhs, ..
                } => {
                    matches!(
                        op.base(),
                        BinOp::Add | BinOp::Sub | BinOp::Mul | BinOp::FloorDiv | BinOp::Mod
                    )
                        && is_int_or_bool(*lhs)
                        && is_int_or_bool(*rhs)
                        && matches!(tags.tag(*dst), ir::tags::Tag::Int | ir::tags::Tag::Integer)
                }
                ir::Inst::Cmp { lhs, rhs, .. } => is_int_or_bool(*lhs) && is_int_or_bool(*rhs),
                _ => false,
            };
            if !ok {
                return None;
            }
            if !inst
                .used_values()
                .iter()
                .all(|value| defined.contains(value))
            {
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
            ir::Terminator::Branch {
                cond,
                then_args,
                else_args,
                ..
            } => {
                // The condition is an `i1` produced here, never carried: a
                // comparison in this same block, exactly as `int_specialize`
                // requires.
                let from_cmp = block
                    .insts
                    .iter()
                    .any(|inst| matches!(inst, ir::Inst::Cmp { dst, .. } if dst == cond));
                if !from_cmp
                    || !then_args
                        .iter()
                        .chain(else_args)
                        .all(|value| defined.contains(value))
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
        if !matches!(
            global_tags.get(&(module.to_owned(), global.clone())),
            Some(ir::tags::Tag::Int | ir::tags::Tag::Integer)
        ) {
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
    !checked
        && func
            .blocks
            .iter()
            .flat_map(|block| block.insts.iter())
            .all(|inst| match inst {
                ir::Inst::LoadLocal { dst, local: id } if id.0 == local => {
                    matches!(tags.tag(*dst), ir::tags::Tag::Int | ir::tags::Tag::Integer)
                }
                ir::Inst::StoreLocal { val, local: id } if id.0 == local => {
                    matches!(tags.tag(*val), ir::tags::Tag::Int | ir::tags::Tag::Integer)
                }
                // Every other instruction says nothing about this slot: a local is
                // reached only through these two.
                _ => true,
            })
}

/// The header and every block a back edge to it can run through.
fn loop_region(func: &ir::Func, header: ir::BlockId) -> BTreeSet<ir::BlockId> {
    // The natural loop: what the header reaches without passing through
    // itself, and what reaches the header again. An index range was close, and
    // took in the unreachable `trap` block a `break` leaves behind, which no
    // region can carry -- so a loop with a `break` was never one.
    let mut reached = BTreeSet::from([header]);
    let mut work = vec![header];
    while let Some(id) = work.pop() {
        for (target, _) in func.blocks[id.0 as usize].term.edges() {
            if target != header && reached.insert(target) {
                work.push(target);
            }
        }
    }
    let mut body = BTreeSet::from([header]);
    let mut changed = true;
    while changed {
        changed = false;
        for id in &reached {
            if body.contains(id) {
                continue;
            }
            let returns = func.blocks[id.0 as usize]
                .term
                .edges()
                .iter()
                .any(|(target, _)| body.contains(target));
            if returns {
                body.insert(*id);
                changed = true;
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
/// `add`, and 50M iterations become none -- in the proved copy of the region,
/// the one without the overflow flag.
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
            ir::Inst::MakeRange {
                dst,
                start,
                end,
                step,
            } if *dst == built => Some((*start, *end, *step)),
            _ => None,
        })?;
    let integer = |value: ir::ValueId| {
        let defined = origins.of(value).unwrap_or(value);
        func.blocks
            .iter()
            .flat_map(|block| block.insts.iter())
            .find_map(|inst| match inst {
                ir::Inst::Const {
                    dst,
                    value: ir::Const::Int(number),
                } if *dst == defined => Some(*number),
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
            if iterators.contains(param) || region.none_params.contains(param) {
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
    entered: PhiValue<'ctx>,
) -> Result<IntLoopEntry<'ctx>, String> {
    let i64_type = state.context.i64_type();
    let name = &func.name;
    let header_bb = state
        .context
        .append_basic_block(function, "i64_loop_header");
    let guard_bb = state.context.append_basic_block(function, "i64_loop_guard");
    let pre_bb = state
        .context
        .append_basic_block(function, "i64_loop_preheader");
    let tagged_bb = state
        .context
        .append_basic_block(function, "i64_loop_tagged");
    // The region's own copy of every block but the header, which is
    // `header_bb`. The tagged blocks stay what they are: the tagged loop is
    // emitted beside this one, and runs whenever this one cannot.
    let fast_blocks: HashMap<ir::BlockId, BasicBlock<'ctx>> = region
        .blocks
        .iter()
        .filter(|id| **id != region.header)
        .map(|id| {
            (
                *id,
                state
                    .context
                    .append_basic_block(function, &format!("i64_loop_bb{}", id.0)),
            )
        })
        .collect();
    let mut replays: Vec<BasicBlock<'ctx>> = Vec::new();

    // The dispatch, in the header's own block after its phis. Only an entry
    // from outside the loop may take the region: a back edge of the tagged
    // loop is mid-iteration, and a replay has just come from the region.
    state
        .builder
        .position_at_end(llvm_blocks[region.header.0 as usize]);
    state
        .builder
        .build_conditional_branch(
            entered.as_basic_value().into_int_value(),
            guard_bb,
            tagged_bb,
        )
        .map_err(builder_error)?;

    // The guard: every value the region seeds from must be a small int now.
    // `Integer` admits a BigInt, whose payload is a handle rather than a
    // number, and a local or global the region only writes may still hold its
    // zeroed start. Anything else runs the tagged loop.
    state.builder.position_at_end(guard_bb);
    let small = |state: &CompilerState<'ctx>,
                 payload: FloatValue<'ctx>,
                 tag: IntValue<'ctx>,
                 zero_ok: bool|
     -> Result<IntValue<'ctx>, String> {
        let is = |want: u64| {
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    tag,
                    tag_const(state, want),
                    "i64_loop_guard_tag",
                )
                .map_err(builder_error)
        };
        let integral = state
            .builder
            .build_or(is(TAG_INT)?, is(TAG_BOOL)?, "i64_loop_guard_int")
            .map_err(builder_error)?;
        let magnitude = state
            .builder
            .build_float_compare(
                inkwell::FloatPredicate::OLE,
                payload,
                state.f64_type.const_float(SMALL_MAX as f64),
                "i64_loop_guard_high",
            )
            .map_err(builder_error)?;
        let floor = state
            .builder
            .build_float_compare(
                inkwell::FloatPredicate::OGE,
                payload,
                state.f64_type.const_float(-(SMALL_MAX as f64)),
                "i64_loop_guard_low",
            )
            .map_err(builder_error)?;
        let bounded = state
            .builder
            .build_and(magnitude, floor, "i64_loop_guard_bounded")
            .map_err(builder_error)?;
        let mut ok = state
            .builder
            .build_and(integral, bounded, "i64_loop_guard_small")
            .map_err(builder_error)?;
        if zero_ok {
            // A slot no store has reached yet: tag 0 and payload 0.0.
            let unwritten = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    tag,
                    state.i32_type.const_zero(),
                    "i64_loop_guard_unwritten",
                )
                .map_err(builder_error)?;
            let zero = state
                .builder
                .build_float_compare(
                    inkwell::FloatPredicate::OEQ,
                    payload,
                    state.f64_type.const_zero(),
                    "i64_loop_guard_zero",
                )
                .map_err(builder_error)?;
            let fresh = state
                .builder
                .build_and(unwritten, zero, "i64_loop_guard_fresh")
                .map_err(builder_error)?;
            ok = state
                .builder
                .build_or(ok, fresh, "i64_loop_guard_ok")
                .map_err(builder_error)?;
        }
        Ok(ok)
    };
    let mut admitted = state.context.bool_type().const_int(1, false);
    for (index, param) in func.blocks[region.header.0 as usize]
        .params
        .iter()
        .enumerate()
    {
        if !slots.params.contains_key(param) {
            continue;
        }
        let (value_phi, tag_phi) = phis[region.header.0 as usize][index];
        let ok = small(
            state,
            value_phi.as_basic_value().into_float_value(),
            tag_phi.as_basic_value().into_int_value(),
            false,
        )?;
        admitted = state
            .builder
            .build_and(admitted, ok, "i64_loop_guard_all")
            .map_err(builder_error)?;
    }
    for local in &region.locals {
        let slot = &locals[*local as usize];
        let payload = state
            .builder
            .build_load(state.f64_type, slot.value, "i64_loop_guard_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, slot.tag, "i64_loop_guard_tag")
            .map_err(builder_error)?
            .into_int_value();
        let ok = small(state, payload, tag, true)?;
        admitted = state
            .builder
            .build_and(admitted, ok, "i64_loop_guard_all")
            .map_err(builder_error)?;
    }
    for global in &region.globals {
        let (value_ptr, tag_ptr) = global_slot(state, scratch, global)?;
        let payload = state
            .builder
            .build_load(state.f64_type, value_ptr, "i64_loop_guard_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, tag_ptr, "i64_loop_guard_tag")
            .map_err(builder_error)?
            .into_int_value();
        let ok = small(state, payload, tag, true)?;
        admitted = state
            .builder
            .build_and(admitted, ok, "i64_loop_guard_all")
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_conditional_branch(admitted, pre_bb, tagged_bb)
        .map_err(builder_error)?;

    // The pre-header. Everything read here was put in place by the tagged path
    // -- the phis by `wire_edge`, the iterator's three slots by the `GetIter`
    // that minted it -- so a range that arrived through a global reads back the
    // same as one built in the block above.
    state.builder.position_at_end(pre_bb);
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
                state
                    .builder
                    .build_store(shadow, raw)
                    .map_err(builder_error)?;
            }
            // A `None` placeholder: an exit hands on `None` itself.
            None if region.none_params.contains(param) => {}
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
    let mut seeds: Vec<FloatValue<'ctx>> = header_params
        .iter()
        .enumerate()
        .filter(|(_, param)| slots.params.contains_key(param))
        .map(|(index, _)| {
            phis[region.header.0 as usize][index]
                .0
                .as_basic_value()
                .into_float_value()
        })
        .collect();
    for local in &region.locals {
        let loaded = state
            .builder
            .build_load(
                state.f64_type,
                locals[*local as usize].value,
                "i64_loop_seed",
            )
            .map_err(builder_error)?
            .into_float_value();
        seeds.push(loaded);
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
        seeds.push(loaded);
        let seeded = state
            .builder
            .build_float_to_signed_int(loaded, i64_type, "i64_loop_seed_int")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(slots.globals[global], seeded)
            .map_err(builder_error)?;
    }
    // A second copy of the loop for entries the bound proof covers, without
    // the overflow flag. The flag is a recurrence of its own, and its being
    // read on the way out is the one thing keeping LLVM from replacing a loop
    // like `sum`'s by its closed form -- an invariant select on it is not
    // unswitched, so the choice is made here, once, by a branch.
    let mut versions = vec![(header_bb, fast_blocks, false)];
    match emit_bound_proof(state, func, region, start, limit, trips, &seeds)? {
        Some(proved) => {
            let proved_header = state
                .context
                .append_basic_block(function, "i64_loop_proved_header");
            let proved_blocks: HashMap<ir::BlockId, BasicBlock<'ctx>> = region
                .blocks
                .iter()
                .filter(|id| **id != region.header)
                .map(|id| {
                    (
                        *id,
                        state
                            .context
                            .append_basic_block(function, &format!("i64_loop_proved_bb{}", id.0)),
                    )
                })
                .collect();
            state
                .builder
                .build_conditional_branch(proved, proved_header, header_bb)
                .map_err(builder_error)?;
            versions.push((proved_header, proved_blocks, true));
        }
        None => {
            state
                .builder
                .build_unconditional_branch(header_bb)
                .map_err(builder_error)?;
        }
    }

    // Every branch the region makes reads its targets through this: its own
    // blocks inside, the tagged blocks outside.
    for (version_header, version_blocks, proved) in &versions {
        let target_block = |id: ir::BlockId| match id == region.header {
            true => *version_header,
            false => version_blocks
                .get(&id)
                .copied()
                .unwrap_or(llvm_blocks[id.0 as usize]),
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
                    ir::Inst::Bin {
                        dst, op, lhs, rhs, ..
                    } => {
                        let left = lookup_loop_int(&values, *lhs, name)?;
                        let right = lookup_loop_int(&values, *rhs, name)?;
                        let out = match op.base() {
                            // Floor division and modulo of two small ints
                            // are small, so the only thing to record is a
                            // zero divisor -- in the proved copy too, since the
                            // bound proof says nothing about divisors.
                            base @ (BinOp::FloorDiv | BinOp::Mod) => {
                                let (out, zero) = emit_i64_floor_divmod(state, base, left, right)?;
                                record_replay(state, slots, zero)?;
                                out
                            }
                            base => {
                                let (out, overflow) = emit_i64_arithmetic(state, base, left, right)?;
                                // The same boundary as the tagged path: a
                                // double stops representing every integer
                                // exactly past 2^53, and the region has no
                                // BigInt. Past it the loop is replayed on the
                                // tagged path -- see `accumulate_overflow`.
                                // The proved copy needs no check.
                                if !*proved {
                                    accumulate_overflow(state, slots, out, overflow)?;
                                }
                                out
                            }
                        };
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
                                return Err(format!(
                                    "{name}: {other:?} is not in the i64 loop subset"
                                ))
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
                    other => {
                        return Err(format!("{name}: {other:?} is not in the i64 loop subset"))
                    }
                }
            }

            match &block.term {
                ir::Terminator::Jump { target, args } => {
                    match region.blocks.contains(target) {
                        true => store_edge(state, func, slots, *target, args, &values, name)?,
                        false => leave(
                            state,
                            scratch,
                            tags,
                            region,
                            slots,
                            phis,
                            locals,
                            iterators,
                            function,
                            llvm_blocks,
                            &mut replays,
                            *target,
                            args,
                            &values,
                            name,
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
                    let condition = conditions.get(cond).copied().ok_or_else(|| {
                        format!("{name}: an i64 loop branch is not on a comparison")
                    })?;
                    // Where the branch itself goes. Not `target_block(*id)`: an
                    // emitted check may split the block it is in, so by here the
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
                        state,
                        scratch,
                        func,
                        tags,
                        region,
                        slots,
                        phis,
                        locals,
                        iterators,
                        function,
                        llvm_blocks,
                        &mut replays,
                        *then_block,
                        then_args,
                        &values,
                        &target_block,
                        name,
                        "i64_loop_then",
                    )?;
                    let else_bb = edge_block(
                        state,
                        scratch,
                        func,
                        tags,
                        region,
                        slots,
                        phis,
                        locals,
                        iterators,
                        function,
                        llvm_blocks,
                        &mut replays,
                        *else_block,
                        else_args,
                        &values,
                        &target_block,
                        name,
                        "i64_loop_else",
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
                        state,
                        scratch,
                        tags,
                        region,
                        slots,
                        phis,
                        locals,
                        iterators,
                        function,
                        llvm_blocks,
                        &mut replays,
                        *exit,
                        exit_args,
                        &values,
                        name,
                    )?;
                    state
                        .builder
                        .build_unconditional_branch(target_block(*exit))
                        .map_err(builder_error)?;
                }
                other => return Err(format!("{name}: {other:?} does not end an i64 loop block")),
            }
        }
    }
    Ok(IntLoopEntry {
        tagged: tagged_bb,
        replays,
    })
}

/// A run-time proof, in the pre-header, that nothing the region computes on
/// this entry can leave the small range -- so the overflow flag is never set
/// and the loop can go without it.
///
/// The flag is a second recurrence, and a predicate over one is not something
/// scalar evolution closes, so with it `sum`'s 50M-iteration accumulation runs
/// every iteration; without it the loop is an add-recurrence LLVM rewrites in
/// closed form. The proof covers the common shape: **accumulators** -- values
/// read from a carried slot -- may only be added to or subtracted from
/// **bounded** values: constants, the loop's own element, and sums and
/// products of those. An accumulator then grows by at most `G`, the sum of the
/// bounds of everything added to one, per iteration; so every carried value
/// stays within `max(|seeds|, B) + (trips + 1) * G`, where `B` bounds the
/// bounded values themselves. Anything else -- two accumulators combined, an
/// accumulator multiplied -- grows faster than that, and gets no proof.
///
/// The arithmetic is in `double`, compared against 2^52 rather than 2^53 - 1:
/// the margin is far more than the rounding of a handful of operations, and an
/// overflow to infinity fails the comparison, which is the safe answer.
#[allow(clippy::too_many_arguments)]
fn emit_bound_proof<'ctx>(
    state: &CompilerState<'ctx>,
    func: &ir::Func,
    region: &IntLoop,
    start: IntValue<'ctx>,
    limit: IntValue<'ctx>,
    trips: IntValue<'ctx>,
    seeds: &[FloatValue<'ctx>],
) -> Result<Option<IntValue<'ctx>>, String> {
    enum Kind<'ctx> {
        Bounded(FloatValue<'ctx>),
        Accumulator,
        Unknown,
    }
    let f64_type = state.f64_type;
    let fabs = |value: FloatValue<'ctx>| -> Result<FloatValue<'ctx>, String> {
        let function = match state.module.get_function("llvm.fabs.f64") {
            Some(function) => function,
            None => state.module.add_function(
                "llvm.fabs.f64",
                f64_type.fn_type(&[f64_type.into()], false),
                None,
            ),
        };
        Ok(state
            .builder
            .build_call(function, &[value.into()], "i64_loop_proof_abs")
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or("llvm.fabs.f64 returned void")?
            .into_float_value())
    };
    let max = |a: FloatValue<'ctx>, b: FloatValue<'ctx>| -> Result<FloatValue<'ctx>, String> {
        let greater = state
            .builder
            .build_float_compare(inkwell::FloatPredicate::OGT, a, b, "i64_loop_proof_gt")
            .map_err(builder_error)?;
        Ok(state
            .builder
            .build_select(greater, a, b, "i64_loop_proof_max")
            .map_err(builder_error)?
            .into_float_value())
    };
    let to_f64 = |value: IntValue<'ctx>, label: &str| {
        state
            .builder
            .build_signed_int_to_float(value, f64_type, label)
            .map_err(builder_error)
    };
    // The element is between `start` and `limit`, whichever way it counts.
    let element_bound = max(
        fabs(to_f64(start, "i64_loop_proof_start")?)?,
        fabs(to_f64(limit, "i64_loop_proof_limit")?)?,
    )?;

    let mut seed_max = f64_type.const_zero();
    for seed in seeds {
        seed_max = max(seed_max, fabs(*seed)?)?;
    }

    // A variable is bounded when every value the region stores to it is: then
    // what a load reads is one of those or what it held on entry. Proving that
    // goes in rounds, each trusting only the variables an earlier round proved,
    // so no bound is ever derived from itself (`x = x + x` stays unproved).
    #[derive(Clone, PartialEq, Eq, PartialOrd, Ord)]
    enum Var<'a> {
        Local(u32),
        Global(&'a str),
    }
    let mut proven: BTreeMap<Var, FloatValue<'ctx>> = BTreeMap::new();
    // A variable the region only reads holds its seed throughout.
    for local in region.locals.difference(&region.written_locals) {
        proven.insert(Var::Local(*local), seed_max);
    }
    for global in region.globals.difference(&region.written_globals) {
        proven.insert(Var::Global(global), seed_max);
    }
    loop {
        let mut kinds: HashMap<ir::ValueId, Kind<'ctx>> = HashMap::new();
        let mut growth = f64_type.const_zero();
        let mut bounded_max = element_bound;
        let mut stores: BTreeMap<Var, Option<FloatValue<'ctx>>> = BTreeMap::new();
        let mut unknown = false;
        for id in &region.blocks {
            for param in &func.blocks[id.0 as usize].params {
                kinds.insert(*param, Kind::Accumulator);
            }
        }
        // After the params: the element is one, the body block's.
        for id in &region.blocks {
            if let ir::Terminator::ForIter { element, .. } = &func.blocks[id.0 as usize].term {
                kinds.insert(*element, Kind::Bounded(element_bound));
            }
        }
        for id in &region.blocks {
            for inst in &func.blocks[id.0 as usize].insts {
                let (dst, kind) = match inst {
                    ir::Inst::Const { dst, value } => {
                        let magnitude = match value {
                            ir::Const::Int(number) => number.unsigned_abs() as f64,
                            _ => 1.0,
                        };
                        (*dst, Kind::Bounded(f64_type.const_float(magnitude)))
                    }
                    ir::Inst::LoadLocal { dst, local } => (
                        *dst,
                        match proven.get(&Var::Local(local.0)) {
                            Some(bound) => Kind::Bounded(*bound),
                            None => Kind::Accumulator,
                        },
                    ),
                    ir::Inst::LoadGlobal { dst, name } => (
                        *dst,
                        match proven.get(&Var::Global(name)) {
                            Some(bound) => Kind::Bounded(*bound),
                            None => Kind::Accumulator,
                        },
                    ),
                    ir::Inst::StoreLocal { val, .. } | ir::Inst::StoreGlobal { val, .. } => {
                        let var = match inst {
                            ir::Inst::StoreLocal { local, .. } => Var::Local(local.0),
                            ir::Inst::StoreGlobal { name, .. } => Var::Global(name),
                            _ => unreachable!(),
                        };
                        let stored = match kinds.get(val) {
                            Some(Kind::Bounded(bound)) => Some(*bound),
                            _ => None,
                        };
                        let entry = stores.entry(var).or_insert(stored);
                        *entry = match (*entry, stored) {
                            (Some(a), Some(b)) => Some(max(a, b)?),
                            _ => None,
                        };
                        continue;
                    }
                    // A comparison is 0 or 1.
                    ir::Inst::Cmp { dst, .. } => (*dst, Kind::Bounded(f64_type.const_float(1.0))),
                    ir::Inst::Bin {
                        dst, op, lhs, rhs, ..
                    } => {
                        let kind = match (op.base(), kinds.get(lhs), kinds.get(rhs)) {
                            (
                                BinOp::Add | BinOp::Sub,
                                Some(Kind::Bounded(a)),
                                Some(Kind::Bounded(b)),
                            ) => Kind::Bounded(
                                state
                                    .builder
                                    .build_float_add(*a, *b, "i64_loop_proof_sum")
                                    .map_err(builder_error)?,
                            ),
                            (BinOp::Mul, Some(Kind::Bounded(a)), Some(Kind::Bounded(b))) => {
                                Kind::Bounded(
                                    state
                                        .builder
                                        .build_float_mul(*a, *b, "i64_loop_proof_product")
                                        .map_err(builder_error)?,
                                )
                            }
                            // |a % b| < |b| and |a // b| <= |a|, whatever the other is.
                            (BinOp::Mod, Some(Kind::Bounded(_) | Kind::Accumulator), Some(Kind::Bounded(b)))
                            | (BinOp::FloorDiv, Some(Kind::Bounded(b)), Some(Kind::Bounded(_) | Kind::Accumulator)) => {
                                Kind::Bounded(*b)
                            }
                            (
                                BinOp::Add | BinOp::Sub,
                                Some(Kind::Accumulator),
                                Some(Kind::Bounded(b)),
                            )
                            | (
                                BinOp::Add | BinOp::Sub,
                                Some(Kind::Bounded(b)),
                                Some(Kind::Accumulator),
                            ) => {
                                growth = state
                                    .builder
                                    .build_float_add(growth, *b, "i64_loop_proof_growth")
                                    .map_err(builder_error)?;
                                Kind::Accumulator
                            }
                            _ => {
                                unknown = true;
                                Kind::Unknown
                            }
                        };
                        (*dst, kind)
                    }
                    _ => continue,
                };
                if let Kind::Bounded(bound) = &kind {
                    bounded_max = max(bounded_max, *bound)?;
                }
                kinds.insert(dst, kind);
            }
        }
        let mut promoted = false;
        for (var, bound) in stores {
            if let (Some(bound), false) = (bound, proven.contains_key(&var)) {
                // What it held on entry is one of the seeds.
                proven.insert(var, max(bound, seed_max)?);
                promoted = true;
            }
        }
        if promoted {
            continue;
        }
        if unknown {
            return Ok(None);
        }
        let seed_max = max(seed_max, bounded_max)?;
        let iterations = state
            .builder
            .build_float_add(
                to_f64(trips, "i64_loop_proof_trips")?,
                f64_type.const_float(1.0),
                "i64_loop_proof_iterations",
            )
            .map_err(builder_error)?;
        let grown = state
            .builder
            .build_float_mul(iterations, growth, "i64_loop_proof_grown")
            .map_err(builder_error)?;
        let reach = state
            .builder
            .build_float_add(seed_max, grown, "i64_loop_proof_reach")
            .map_err(builder_error)?;
        let proved = state
            .builder
            .build_float_compare(
                inkwell::FloatPredicate::OLE,
                reach,
                f64_type.const_float((1u64 << 52) as f64),
                "i64_loop_proved",
            )
            .map_err(builder_error)?;
        return Ok(Some(proved));
    }
}

/// Record that `value` left the exactly-representable range, without leaving
/// the loop to say so.
///
/// A branch out of the body at the check would be a **side exit**, and a loop
/// with one is a loop LLVM may not delete, vectorise or rewrite in closed form.
/// So the check is an `or` into a flag, and the way out reads it once: set, it
/// replays the loop on the tagged path (`emit_replay_on_overflow`). That is
/// observationally identical, because nothing between the offending iteration
/// and the exit can be seen -- the subset forbids calls, allocation and IO, and
/// the promoted slots are written back only on the path that did not overflow.
///
/// The flag is still a recurrence, which scalar evolution does not close, so a
/// loop with it still runs, branch-free. Where `emit_bound_proof` succeeds the
/// copy of the region that runs has no flag, and no check.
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

/// Python's `//` or `%` of two i64s, rounding toward negative infinity, and
/// whether the divisor was zero. A zero divisor is divided by one instead, so
/// the instruction itself never traps; the flag sends the loop to its replay.
fn emit_i64_floor_divmod<'ctx>(
    state: &CompilerState<'ctx>,
    op: BinOp,
    left: IntValue<'ctx>,
    right: IntValue<'ctx>,
) -> Result<(IntValue<'ctx>, IntValue<'ctx>), String> {
    let i64_type = state.context.i64_type();
    let builder = &state.builder;
    let zero = builder
        .build_int_compare(inkwell::IntPredicate::EQ, right, i64_type.const_zero(), "i64_loop_div_zero")
        .map_err(builder_error)?;
    let divisor = builder
        .build_select(zero, i64_type.const_int(1, false), right, "i64_loop_divisor")
        .map_err(builder_error)?
        .into_int_value();
    let remainder = builder
        .build_int_signed_rem(left, divisor, "i64_loop_rem")
        .map_err(builder_error)?;
    // C rounds toward zero; Python toward negative infinity. The two differ
    // exactly when the remainder is nonzero and its sign is not the divisor's.
    let inexact = builder
        .build_int_compare(inkwell::IntPredicate::NE, remainder, i64_type.const_zero(), "i64_loop_inexact")
        .map_err(builder_error)?;
    let signs = builder
        .build_xor(remainder, divisor, "i64_loop_signs")
        .map_err(builder_error)?;
    let opposite = builder
        .build_int_compare(inkwell::IntPredicate::SLT, signs, i64_type.const_zero(), "i64_loop_opposite")
        .map_err(builder_error)?;
    let adjust = builder
        .build_and(inexact, opposite, "i64_loop_adjust")
        .map_err(builder_error)?;
    let out = match op {
        BinOp::Mod => {
            let correction = builder
                .build_select(adjust, divisor, i64_type.const_zero(), "i64_loop_mod_fix")
                .map_err(builder_error)?
                .into_int_value();
            builder
                .build_int_add(remainder, correction, "i64_loop_mod")
                .map_err(builder_error)?
        }
        _ => {
            let quotient = builder
                .build_int_signed_div(left, divisor, "i64_loop_quot")
                .map_err(builder_error)?;
            let correction = builder
                .build_int_z_extend(adjust, i64_type, "i64_loop_div_fix")
                .map_err(builder_error)?;
            builder
                .build_int_sub(quotient, correction, "i64_loop_floordiv")
                .map_err(builder_error)?
        }
    };
    Ok((out, zero))
}

/// Set the replay flag when `condition` holds, with no range check.
fn record_replay<'ctx>(
    state: &CompilerState<'ctx>,
    slots: &IntLoopSlots<'ctx>,
    condition: IntValue<'ctx>,
) -> Result<(), String> {
    let seen = state
        .builder
        .build_load(state.context.bool_type(), slots.overflowed, "i64_loop_seen")
        .map_err(builder_error)?
        .into_int_value();
    let merged = state
        .builder
        .build_or(seen, condition, "i64_loop_overflow")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(slots.overflowed, merged)
        .map_err(builder_error)?;
    Ok(())
}

/// The way out of a region whose arithmetic left the small range: back to the
/// loop's header, to run the whole loop again on the tagged path.
///
/// Replaying from the entry is exact because nothing the region did is visible
/// yet. It makes no calls, allocates nothing and prints nothing, and it writes
/// the tagged locals and globals only on the way out -- after this check. So
/// the header's phis still hold the values the loop was entered with, the
/// tagged slots still hold theirs, and the iterator's slots were only read.
/// The header's phis take themselves as the incoming value on the replay edge,
/// and `entered` takes false there, so the dispatch runs the tagged loop.
///
/// The check is one flag the body accumulated (`accumulate_overflow`) rather
/// than a branch at each operation: a side exit is what keeps scalar evolution
/// from rewriting the loop, and replaying from the start instead of the failing
/// iteration is what lets the body stay free of one.
fn emit_replay_on_overflow<'ctx>(
    state: &mut CompilerState<'ctx>,
    region: &IntLoop,
    slots: &IntLoopSlots<'ctx>,
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    function: FunctionValue<'ctx>,
    llvm_blocks: &[BasicBlock<'ctx>],
    replays: &mut Vec<BasicBlock<'ctx>>,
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
    let replay_bb = state
        .context
        .append_basic_block(function, "i64_loop_replay");
    let ok_bb = state
        .context
        .append_basic_block(function, "i64_loop_range_ok");
    state
        .builder
        .build_conditional_branch(seen, replay_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(replay_bb);
    for (value_phi, tag_phi) in &phis[region.header.0 as usize] {
        value_phi.add_incoming(&[(&value_phi.as_basic_value(), replay_bb)]);
        tag_phi.add_incoming(&[(&tag_phi.as_basic_value(), replay_bb)]);
    }
    state
        .builder
        .build_unconditional_branch(llvm_blocks[region.header.0 as usize])
        .map_err(builder_error)?;
    replays.push(replay_bb);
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
    llvm_blocks: &[BasicBlock<'ctx>],
    replays: &mut Vec<BasicBlock<'ctx>>,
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
            state,
            scratch,
            tags,
            region,
            slots,
            phis,
            locals,
            iterators,
            function,
            llvm_blocks,
            replays,
            target,
            args,
            values,
            name,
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
    llvm_blocks: &[BasicBlock<'ctx>],
    replays: &mut Vec<BasicBlock<'ctx>>,
    target: ir::BlockId,
    args: &[ir::ValueId],
    values: &HashMap<ir::ValueId, IntValue<'ctx>>,
    name: &str,
) -> Result<(), String> {
    // Before anything is written back: the body deferred every 2^53 check to
    // here. A loop that left the small range is replayed on the tagged path,
    // which promotes to BigInt where this one would have to trap.
    emit_replay_on_overflow(state, region, slots, phis, function, llvm_blocks, replays)?;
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
        state
            .builder
            .build_store(slot.value, payload)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(slot.tag, int_tag)
            .map_err(builder_error)?;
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
        state
            .builder
            .build_store(value_ptr, payload)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, int_tag)
            .map_err(builder_error)?;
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
            None if region.none_params.contains(arg) => none_value(state),
            None => {
                return Err(format!(
                    "{name}: {arg} leaves an i64 loop with no i64 value"
                ))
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
