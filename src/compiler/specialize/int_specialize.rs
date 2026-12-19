use super::*;
use crate::ir;
use crate::ir::types::{BinOp, CmpOp};
use std::collections::HashMap as StdHashMap;

// A native-integer variant of a function whose computed values are provably
// integers, bools or list handles.
//
// Why this exists, in one measurement. `fib(40)`:
//
//   | C, `long`     | 171.7 ms |  the native-integer floor
//   | Codon         | 209.8 ms |
//   | C, `double`   | 295.7 ms |  the double-representation floor
//   | pyib          | 296.1 ms |
//
// pyib is *within noise of hand-written C in the same representation*. Every
// tag the emitter carries -- the runtime tag parameter, the result-tag
// `select`, the string-concat branch on every `+`, the 2^53 range checks --
// together costs approximately nothing, because none of it is on the critical
// path. The whole 1.72x is `fadd`'s four-cycle latency against `add`'s one, in
// a recursion whose additions form a dependency chain.
//
// So the only lever is to stop using a double for arithmetic that is provably
// integral, and the only way to do that without paying for a conversion at
// every operation is to keep the value in an `i64` *across the call boundary*.
// That means a second function with a second signature.
//
// **This handles a deliberately small subset of the IR.** It is not a second
// emitter: it supports constants, locals, integer arithmetic, comparisons,
// branches, and calls to other functions in the subset -- and refuses
// everything else, in which case the function simply has no variant and is
// compiled exactly as before. A restricted pass that bails is far safer than a
// parallel emitter that has to keep up with the real one.
//
// What is deliberately outside the subset, and why:
//
//   * `//` and `%` -- excluded without a complete bound proof. Legacy exact
//     wide inline inputs can require heap normalization; MIN / -1 promotes,
//     and zero must raise where exception state exists. The i64-only ABI can
//     reproduce none of that. `/` is out by construction: its result is float.
//   * `for i in range(a, b, step)` -- a range's bounds are integers, so the
//     loop can be a plain i64 counter rather than a runtime range object. The
//     bounds stay compile-time ids (`range_flow` resolves any range value back
//     to the `MakeRange` that built it), `GetIter` seeds the counter in the
//     pre-header, and `ForIter` turns into compare-and-increment arithmetic
//     exactly as the tagged path's counted loop does. Anything else iterable
//     is out.
//   * `xs[i]` and `xs[i] = v` on a list -- admitted, and the reason is worth
//     recording, because the obvious framing is wrong. Measured against C at
//     n-queens size 13, pyib's whole tagged *access* path -- bounds check,
//     per-element tag load, tag store, the three side tables -- costs 12.8 ms
//     of 410. The +/-2^53 check on every arithmetic result costs 125.4 ms, and
//     that is what an i64 makes cheap: one `icmp` against a constant, where a
//     double needs `fabs` and `fcmp` on the critical dependency chain. So a
//     list access earns its place here not by getting faster itself, but by
//     letting the arithmetic *around* it into the subset.
//
//     A list id rides in the same i64 domain as everything else: it is an index
//     under a generation, exact well under 2^53, so `fptosi` at the call site
//     and a mask here recover it without a second signature.
//
//     An element whose type is proved `Int` or `Bool` enters the i64 domain:
//     the payload column still holds a `double`, so the load converts it once
//     and arithmetic, ordering and carried values stay native after that. An
//     element with no proved type remains a `(payload, tag)` pair and may only
//     take equality through `pyib_deep_equal`. `subscript_uses_ok` enforces the
//     latter restriction without holding the typed case back.
//
//     An out-of-range index *raises* IndexError where the program models
//     exceptions, which this subset has no state to do, so subscripts are
//     admitted only where the tagged path would trap -- the same gate `//` and
//     `%` take.
//   * `len(xs)` on a proved list and list returns -- admitted with new
//     optimizations enabled. Length reads the current table; list returns
//     retain their id and are tagged as lists at the ordinary call boundary.
//   * anything else that allocates, calls a builtin, or touches a global -- all
//     of it reaches the runtime, whose ABI is `double` throughout.
//   * any block with an exception handler.

/// A function that can be compiled against `i64`.
pub(crate) struct IntVariant<'ctx> {
    pub(crate) function: FunctionValue<'ctx>,
    /// Parameter count, so a call site can check arity before converting.
    pub(crate) params: usize,
    /// The function's return is `Bool` -- a comparison -- so the variant
    /// returns `i1` rather than `i64`, and a call site tags the result `bool`.
    pub(crate) returns_bool: bool,
    /// Tag restored at the tagged call boundary; list results carry an id.
    pub(crate) return_tag: u64,
    /// Whether this variant can overflow `i64` (or hit a zero range step) and
    /// therefore returns `{ ret, i1 }` so the tagged call site can replay the
    /// pure function on the tagged BigInt path.
    pub(crate) fallible: bool,
    /// Whether this variant (or any transitive callee) writes to a list or
    /// invokes `pyib_deep_equal`. Impure variants are never fallible and keep
    /// GC frame depth tracking when `state.function_gc` is enabled.
    pub(crate) impure: bool,
}

/// Fixpoint result of [`plan`]: the units that receive an `i64` variant, plus
/// which of them use the fallible `{ ret, i1 }` ABI and which are impure.
pub(crate) struct IntPlan {
    pub(crate) units: BTreeSet<String>,
    pub(crate) fallible: BTreeSet<String>,
    pub(crate) impure: BTreeSet<String>,
}

/// A callee name as the unit table keys it.
///
/// `CallStatic::func` is bare (`fib_recursive`) where a unit is qualified
/// (`__main__:fib_recursive`), and a name that already carries a `:` came from
/// a module reference and is qualified already. Getting this wrong is silent:
/// every callee simply looks ineligible and no variant is ever built.
fn qualify(unit: &str, callee: &str) -> String {
    if callee.contains(':') {
        return callee.to_owned();
    }
    match unit.split_once(':') {
        Some((module, _)) => format!("{module}:{callee}"),
        None => callee.to_owned(),
    }
}

#[cfg(test)]
mod division_eligibility_tests {
    use super::*;

    #[test]
    fn division_cannot_enter_an_unbounded_i64_function() {
        for op in [BinOp::FloorDiv, BinOp::Mod, BinOp::InPlace("//="), BinOp::InPlace("%=")] {
            let mut func = ir::Func::new("f");
            let block = func.new_block(0);
            let lhs = func.new_value();
            let rhs = func.new_value();
            let dst = func.new_value();
            func.block_mut(block).insts = vec![
                ir::Inst::Const { dst: lhs, value: ir::Const::Int(i64::MIN) },
                ir::Inst::Const { dst: rhs, value: ir::Const::Int(-1) },
                ir::Inst::Bin { dst, op, lhs, rhs, offset: 4 },
            ];
            func.block_mut(block).term = ir::Terminator::Return(dst);
            let mut tags = ir::tags::infer_tags(&func);
            // Even an optimistic result tag does not prove bounded operands or
            // that Python's quotient fits the variant's i64 return ABI.
            tags.seed(dst, ir::tags::Tag::Int);
            for exceptions in [false, true] {
                assert!(!eligible("__main__:f", &func, &tags, &BTreeSet::new(), exceptions, true));
            }
        }
    }

    #[test]
    fn checked_arithmetic_is_eligible_only_when_pure() {
        for op in [BinOp::Add, BinOp::Sub, BinOp::Mul] {
            let mut func = ir::Func::new("f");
            let block = func.new_block(0);
            let lhs = func.new_value();
            let rhs = func.new_value();
            let dst = func.new_value();
            func.block_mut(block).insts = vec![
                ir::Inst::Const { dst: lhs, value: ir::Const::Int(10) },
                ir::Inst::Const { dst: rhs, value: ir::Const::Int(20) },
                ir::Inst::Bin { dst, op, lhs, rhs, offset: 4 },
            ];
            func.block_mut(block).term = ir::Terminator::Return(dst);
            let tags = ir::tags::infer_tags(&func);
            assert!(eligible("__main__:f", &func, &tags, &BTreeSet::new(), false, true));
            assert!(eligible("__main__:f", &func, &tags, &BTreeSet::new(), true, true));
            assert!(has_direct_fallible(&func));
        }

        // A function that both mutates a list and performs checked arithmetic
        // cannot safely replay on overflow, so it must be refused.
        let mut impure = ir::Func::new("g");
        impure.param_count = 1;
        impure.locals = vec!["xs".to_owned()];
        let block = impure.new_block(0);
        let list = impure.new_value();
        let idx = impure.new_value();
        let sum = impure.new_value();
        impure.block_mut(block).insts = vec![
            ir::Inst::LoadLocal { dst: list, local: ir::types::LocalId(0) },
            ir::Inst::Const { dst: idx, value: ir::Const::Int(0) },
            ir::Inst::Bin { dst: sum, op: BinOp::Add, lhs: idx, rhs: idx, offset: 4 },
            ir::Inst::SetSubscript { container: list, index: idx, value: sum },
        ];
        impure.block_mut(block).term = ir::Terminator::Return(sum);
        let mut tags = ir::tags::infer_tags(&impure);
        tags.seed(list, ir::tags::Tag::List);
        assert!(!eligible("__main__:g", &impure, &tags, &BTreeSet::new(), false, true));
    }
}

/// Whether every value this function computes is provably a Python `int`, and
/// every instruction is one the subset below can emit.
///
/// Called before anything is declared, because a variant that cannot be emitted
/// must not be declared: an internal function with no body fails module
/// verification.
fn eligible(
    unit: &str,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    callable: &BTreeSet<String>,
    uses_exceptions: bool,
    new_optimizations: bool,
) -> bool {
    // The same exclusions `specialize.rs`'s `refinable` draws, and for the same
    // reasons: a module body is the program, a method is reached by runtime
    // dispatch on its receiver, a generator's arguments go into a frame rather
    // than across a call, and `*args` / `**kwargs` arrive packed by the caller.
    if func.is_module_body || func.is_generator || func.vararg.is_some() || func.kwarg.is_some() {
        return false;
    }
    // A function with no parameters is admitted too. The gain is not at the
    // boundary -- there is nothing to pass -- but inside the body: an `i64`
    // loop is an add-recurrence LLVM's scalar evolution can rewrite in closed
    // form, and a `double` one is not, because `fadd` is not associative. The
    // 50M-iteration accumulation in `tests/.codon/sum.py` folds to a constant
    // as an `i64` and runs every iteration as a `double`.

    let is_int = |value: ir::ValueId| {
        matches!(tags.tag(value), ir::tags::Tag::Int | ir::tags::Tag::Integer)
    };
    // A bool is an int here in everything but its tag: the subset carries it
    // as a 0/1 i64, `Cmp` widens the `i1` it makes, and a branch reads the
    // `i1` back. The distinction that survives is the return type -- a
    // function of only bool returns returns `i1` -- so the two are kept apart
    // in `return_kind` below.
    let is_int_or_bool = |value: ir::ValueId| {
        matches!(
            tags.tag(value),
            ir::tags::Tag::Int | ir::tags::Tag::Integer | ir::tags::Tag::Bool
        )
    };
    // A range iterator is not an int -- it has no i64 value -- but the subset
    // can carry one anyway: its bounds live in `flow`, so a block parameter
    // that receives one is simply a parameter the variant has no phi for.
    let flow = range_flow(func);
    // A list travels as its id, which is an integer, so it needs no domain of
    // its own -- but it is not an *int* either, and must never reach
    // arithmetic. `is_list` is where the two part company: it says a value may
    // be carried and passed, and every arm that computes still asks `is_int`.
    let is_list = |value: ir::ValueId| tags.tag(value) == ir::tags::Tag::List;
    let carried = |value: ir::ValueId| is_int_or_bool(value) || is_list(value);
    // A subscript whose element type is known inline `Int` or `Bool` enters
    // the ordinary i64 value domain. Unresolved or potentially-BigInt ones
    // (`Tag::Integer`, `Top`, etc.) stay tagged and have their uses limited
    // to equality.
    let dynamic_subscripts: HashSet<ir::ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter_map(|inst| match inst {
            ir::Inst::Subscript { dst, .. }
                if !matches!(tags.tag(*dst), ir::tags::Tag::Int | ir::tags::Tag::Bool) =>
            {
                Some(*dst)
            }
            _ => None,
        })
        .collect();
    if !subscript_uses_ok(func, &dynamic_subscripts) {
        return false;
    }
    if has_direct_side_effects(func, &dynamic_subscripts) && has_direct_fallible(func) {
        return false;
    }
    let mut return_kind: Option<ir::tags::Tag> = None;

    for block in &func.blocks {
        // A handler means a raise can land here, and the subset has no
        // exception state.
        if block.handler.is_some() {
            return false;
        }
        for param in &block.params {
            if !carried(*param) && !carries_range(&flow, *param) {
                return false;
            }
        }
        for inst in &block.insts {
            let ok = match inst {
                ir::Inst::Const { dst, value } => {
                    matches!(value, ir::Const::Int(_) | ir::Const::Bool(_))
                        && is_int_or_bool(*dst)
                }
                ir::Inst::LoadLocal { dst, .. } => carried(*dst),
                ir::Inst::StoreLocal { val, .. } => carried(*val),
                // Checked `i64` arithmetic (`+`, `-`, `*`) for pure variants.
                // Overflow signals the `{ ret, i1 }` flag and replays on the
                // tagged BigInt path, preserving exact CPython semantics. `//`
                // and `%` stay excluded because of zero-division exceptions
                // and `MIN // -1`.
                ir::Inst::Bin { dst, op, lhs, rhs, .. } => {
                    matches!(op.base(), BinOp::Add | BinOp::Sub | BinOp::Mul)
                        && is_int_or_bool(*lhs)
                        && is_int_or_bool(*rhs)
                        && is_int(*dst)
                }
                ir::Inst::Un { dst, op, val } => {
                    matches!(op, ir::types::UnOp::Neg)
                        && is_int_or_bool(*val)
                        && is_int(*dst)
                }
                // A range with integer bounds: the loop the subset can emit.
                // The result is `Range`, not an int, so the result tag is not
                // checked -- the bounds are the part that has to be integral.
                ir::Inst::MakeRange { start, end, step, .. } => {
                    is_int(*start) && is_int(*end) && is_int(*step)
                }
                ir::Inst::GetIter { iterable, .. } => {
                    // The subset reads a range's bounds from its `MakeRange`,
                    // so the iterable has to be a range this function itself
                    // built. A range from elsewhere -- a parameter, a global --
                    // has no bounds to resolve to, so it is out.
                    carries_range(&flow, *iterable)
                }
                // A comparison's result is an `i1` here rather than a tagged
                // bool, so it may only feed a `Branch` -- checked below. The
                // operands may be ints or bools (a bool compares as 0/1), or a
                // list element, which is where the two shapes part: an element
                // has no i64 form, so it compares through `pyib_deep_equal` and
                // equality is the only question that call answers. Ordering on
                // one would want the runtime's comparison helper and a second
                // value domain to feed it, so it stays out.
                ir::Inst::Cmp { op, lhs, rhs, .. } => {
                    if dynamic_subscripts.contains(lhs) || dynamic_subscripts.contains(rhs) {
                        matches!(op, CmpOp::Eq | CmpOp::Ne)
                            && [lhs, rhs]
                                .iter()
                                .all(|value| {
                                    dynamic_subscripts.contains(value) || is_int_or_bool(**value)
                                })
                    } else {
                        matches!(
                            op,
                            CmpOp::Eq
                                | CmpOp::Ne
                                | CmpOp::Lt
                                | CmpOp::Le
                                | CmpOp::Gt
                                | CmpOp::Ge
                        ) && is_int_or_bool(*lhs)
                            && is_int_or_bool(*rhs)
                    }
                }
                // A list element read and write. The container is a list id, the
                // index an int; the element itself stays tagged on the way out
                // and is `sitofp`'d back on the way in. Only where the tagged
                // path would *trap* on a bad index, since an i64 variant has no
                // exception state to raise IndexError from -- the gate `//` and
                // `%` take, for the same reason.
                ir::Inst::Subscript { container, index, .. } => {
                    !uses_exceptions && is_list(*container) && is_int(*index)
                }
                // The stored value is an int and not a bool, deliberately. The
                // variant carries both as a 0/1 i64, but the *tag* written
                // beside the payload is what `print` and `==` read back, and
                // `xs[i] = True` must leave `True` in the list rather than `1`.
                // Storing a bool would need the bool tag, and the subset has no
                // way to tell the two apart once they are i64s.
                ir::Inst::SetSubscript { container, index, value } => {
                    !uses_exceptions && is_list(*container) && is_int(*index) && is_int(*value)
                }
                ir::Inst::CallStatic { dst, func: callee, args, kwnames } => {
                    kwnames.is_empty()
                        && callable.contains(&qualify(unit, callee))
                        && (is_int_or_bool(*dst) || (new_optimizations && is_list(*dst)))
                        && args.iter().all(|arg| carried(*arg))
                }
                ir::Inst::CallBuiltin {
                    dst,
                    builtin: ir::Builtin::Len,
                    args,
                    key,
                    reverse,
                    sep,
                    end,
                } => {
                    new_optimizations
                        && is_int(*dst)
                        && args.len() == 1
                        && is_list(args[0])
                        && key.is_none()
                        && reverse.is_none()
                        && sep.is_none()
                        && end.is_none()
                }
                _ => false,
            };
            if !ok {
                return false;
            }
        }
        match &block.term {
            ir::Terminator::Return(value) => {
                if !is_int_or_bool(*value) && !(new_optimizations && is_list(*value)) {
                    return false;
                }
                // A variant's return type is one answer, so a function may not
                // mix int, bool and list returns -- the boundary needs one tag.
                // `Int` and `Integer` both return as Python `int`.
                let kind = match tags.tag(*value) {
                    ir::tags::Tag::Int | ir::tags::Tag::Integer => ir::tags::Tag::Int,
                    other => other,
                };
                match return_kind {
                    Some(previous) if previous != kind => return false,
                    _ => return_kind = Some(kind),
                }
            }
            ir::Terminator::Jump { args, .. } => {
                if !args
                    .iter()
                    .all(|arg| carried(*arg) || carries_range(&flow, *arg))
                {
                    return false;
                }
            }
            ir::Terminator::Branch { cond, then_args, else_args, .. } => {
                // The condition is the one value that is not an int: it is a
                // comparison's `i1`. Require it to be defined by a `Cmp` in
                // this same block, which is what keeps `i1`s from having to
                // cross an edge.
                let from_cmp = block.insts.iter().any(
                    |inst| matches!(inst, ir::Inst::Cmp { dst, .. } if dst == cond),
                );
                if !from_cmp
                    || !then_args
                        .iter()
                        .all(|arg| carried(*arg) || carries_range(&flow, *arg))
                    || !else_args
                        .iter()
                        .all(|arg| carried(*arg) || carries_range(&flow, *arg))
                {
                    return false;
                }
            }
            // A range loop. The step defines the element -- no edge carries it
            // -- so it is exempt here, and the tags pass has already tagged it
            // `Int` (a range yields the raw counter). Everything the loop
            // carries besides it must be an int, or another carried range.
            ir::Terminator::ForIter { iter, body_args, exit_args, .. } => {
                if !carries_range(&flow, *iter)
                    || !body_args
                        .iter()
                        .all(|arg| carried(*arg) || carries_range(&flow, *arg))
                    || !exit_args
                        .iter()
                        .all(|arg| carried(*arg) || carries_range(&flow, *arg))
                {
                    return false;
                }
            }
            _ => return false,
        }
    }
    true
}

/// Whether every use of a dynamically typed list element is one the subset can
/// emit.
///
/// A subscript whose inferred tag is `Int` or `Bool` has an i64 form and is not
/// in `subscripts`. Every value that is in the set remains the `(payload, tag)`
/// pair the tagged path loads, so it may appear only as an operand of an
/// equality test, which becomes the same `pyib_deep_equal` call. Anywhere else
/// it would need an i64 form it does not have.
///
/// A separate walk rather than a clause in each arm of `eligible`, because the
/// question is about a value's *uses* and the arms are about its definition.
/// Missing a use would be silent: the emitter would look the value up in
/// `values`, find nothing, and fail the compile -- so this is what keeps a
/// refusal at the eligibility gate, where it belongs.
fn subscript_uses_ok(func: &ir::Func, subscripts: &HashSet<ir::ValueId>) -> bool {
    if subscripts.is_empty() {
        return true;
    }
    let untagged = |value: &ir::ValueId| !subscripts.contains(value);
    for block in &func.blocks {
        for inst in &block.insts {
            let ok = match inst {
                // The one permitted use, and only for equality -- `eligible`'s
                // `Cmp` arm draws the same line and rejects ordering.
                ir::Inst::Cmp { op, .. } if matches!(op, CmpOp::Eq | CmpOp::Ne) => true,
                ir::Inst::Cmp { lhs, rhs, .. } => untagged(lhs) && untagged(rhs),
                ir::Inst::StoreLocal { val, .. } => untagged(val),
                ir::Inst::Bin { lhs, rhs, .. } => untagged(lhs) && untagged(rhs),
                ir::Inst::Un { val, .. } => untagged(val),
                ir::Inst::MakeRange { start, end, step, .. } => {
                    untagged(start) && untagged(end) && untagged(step)
                }
                ir::Inst::GetIter { iterable, .. } => untagged(iterable),
                ir::Inst::CallStatic { args, .. } => args.iter().all(untagged),
                ir::Inst::Subscript { container, index, .. } => {
                    untagged(container) && untagged(index)
                }
                ir::Inst::SetSubscript { container, index, value } => {
                    untagged(container) && untagged(index) && untagged(value)
                }
                // Every other instruction is already outside the subset, so
                // `eligible` has refused the function before this matters.
                _ => true,
            };
            if !ok {
                return false;
            }
        }
        let ok = match &block.term {
            ir::Terminator::Return(value) => untagged(value),
            ir::Terminator::Jump { args, .. } => args.iter().all(untagged),
            ir::Terminator::Branch { cond, then_args, else_args, .. } => {
                untagged(cond) && then_args.iter().all(untagged) && else_args.iter().all(untagged)
            }
            ir::Terminator::ForIter { iter, body_args, exit_args, .. } => {
                untagged(iter) && body_args.iter().all(untagged) && exit_args.iter().all(untagged)
            }
            _ => true,
        };
        if !ok {
            return false;
        }
    }
    true
}

/// The bounds of every range iterator in `func`, resolved to its `MakeRange`.
///
/// The tagged path keeps a range's bounds in a runtime table a `GetIter` reads
/// back; the i64 subset has no table, so the bounds have to be found at compile
/// time. A value carries a range if it is a `MakeRange` result, a `GetIter`
/// over one, or a block parameter that receives one across an edge, and each
/// resolves to the bounds of the `MakeRange` that started the flow. `ForIter`
/// reads this to turn the loop into plain i64 arithmetic.
///
/// A range is resolvable only when every edge that carries it agrees on the
/// bounds. A phi fed two different ranges has no single answer, so it is marked
/// conflicted -- `None` -- which is what excludes the function from the subset:
/// `GetIter` over a conflicted value has no bounds to emit. The map is a
/// three-state lattice -- absent, resolved, conflicted -- that only moves
/// forward, which is what makes the fixpoint terminate even when a parameter
/// is fed conflicting bounds.
fn range_flow(
    func: &ir::Func,
) -> StdHashMap<ir::ValueId, Option<(ir::ValueId, ir::ValueId, ir::ValueId)>> {
    let mut bounds = StdHashMap::new();
    loop {
        let mut changed = false;
        for block in &func.blocks {
            for inst in &block.insts {
                match inst {
                    ir::Inst::MakeRange { dst, start, end, step } => {
                        changed |= merge_range_bounds(
                            &mut bounds,
                            *dst,
                            Some((*start, *end, *step)),
                        );
                    }
                    ir::Inst::GetIter { dst, iterable } => {
                        if let Some(known) = bounds.get(iterable).copied().flatten() {
                            changed |= merge_range_bounds(&mut bounds, *dst, Some(known));
                        } else if let Some(state) = bounds.get(iterable).copied() {
                            // The iterable is a conflicted range: its iterator
                            // has no bounds either.
                            changed |= merge_range_bounds(&mut bounds, *dst, state);
                        }
                    }
                    _ => {}
                }
            }
            // A value carried across an edge reaches the target's parameter with
            // the bounds it already has. `edges` excludes `ForIter`'s element,
            // which is the one body parameter no edge supplies and is never a
            // range anyway.
            for (target, args) in block.term.edges() {
                for (arg, param) in args.iter().zip(&func.blocks[target.0 as usize].params) {
                    if let Some(state) = bounds.get(arg).copied() {
                        changed |= merge_range_bounds(&mut bounds, *param, state);
                    }
                }
            }
        }
        if !changed {
            break;
        }
    }
    bounds
}

/// Merge one incoming range state into a value's, moving the lattice forward.
///
/// `incoming` is `Some` when the edge supplies resolved bounds and `None` when
/// it supplies a conflicted range. The merge agrees on equal bounds, narrows a
/// disagreement to conflicted, and never reverses a conflicted value -- the
/// property that terminates the fixpoint.
fn merge_range_bounds(
    bounds: &mut StdHashMap<ir::ValueId, Option<(ir::ValueId, ir::ValueId, ir::ValueId)>>,
    value: ir::ValueId,
    incoming: Option<(ir::ValueId, ir::ValueId, ir::ValueId)>,
) -> bool {
    match bounds.get(&value) {
        // Absent: this is the value's first contact with a range.
        None => {
            bounds.insert(value, incoming);
            true
        }
        Some(previous) if *previous == incoming => false,
        // A value already unresolvable stays so -- it cannot flip back to
        // resolved, and re-conflicting it every pass would never terminate.
        Some(&None) => false,
        // A different resolved range narrows to conflicted.
        Some(_) => {
            bounds.insert(value, None);
            true
        }
    }
}

/// The resolved bounds of a range value, if its flow is unambiguous.
fn resolvable_bounds(
    flow: &StdHashMap<ir::ValueId, Option<(ir::ValueId, ir::ValueId, ir::ValueId)>>,
    value: ir::ValueId,
) -> Option<(ir::ValueId, ir::ValueId, ir::ValueId)> {
    flow.get(&value).copied().flatten()
}

/// Whether `value` carries a range whose bounds are resolvable.
fn carries_range(
    flow: &StdHashMap<ir::ValueId, Option<(ir::ValueId, ir::ValueId, ir::ValueId)>>,
    value: ir::ValueId,
) -> bool {
    flow.get(&value).is_some_and(|state| state.is_some())
}

/// Whether `func` directly performs an observable side effect (`SetSubscript`
/// or dynamic list equality via `pyib_deep_equal`, which can invoke user
/// `__eq__`). A function with side effects cannot replay on overflow.
fn has_direct_side_effects(
    func: &ir::Func,
    dynamic_subscripts: &HashSet<ir::ValueId>,
) -> bool {
    !dynamic_subscripts.is_empty()
        || func.blocks.iter().any(|block| {
            block
                .insts
                .iter()
                .any(|inst| matches!(inst, ir::Inst::SetSubscript { .. }))
        })
}

/// Whether `func` directly contains checked `i64` arithmetic that can overflow
/// and require a tagged BigInt replay.
fn has_direct_fallible(func: &ir::Func) -> bool {
    func.blocks.iter().any(|block| {
        block.insts.iter().any(|inst| match inst {
            ir::Inst::Bin { op, .. } => {
                matches!(op.base(), BinOp::Add | BinOp::Sub | BinOp::Mul)
            }
            ir::Inst::Un { op, .. } => matches!(op, ir::types::UnOp::Neg),
            _ => false,
        })
    })
}

/// Compute the transitive closure of `seed` backward along `CallStatic` edges
/// within `callable`: if `caller` calls `callee` and `callee` is in the set,
/// `caller` joins the set.
fn propagate_over_calls(
    program: &ir::Program,
    callable: &BTreeSet<String>,
    seed: BTreeSet<String>,
) -> BTreeSet<String> {
    let mut set = seed;
    loop {
        let mut changed = false;
        for name in callable {
            if set.contains(name) {
                continue;
            }
            let Some(func) = program.func(name) else {
                continue;
            };
            let calls_member = func.blocks.iter().any(|block| {
                block.insts.iter().any(|inst| match inst {
                    ir::Inst::CallStatic { func: callee, .. } => {
                        set.contains(&qualify(name, callee))
                    }
                    _ => false,
                })
            });
            if calls_member {
                set.insert(name.clone());
                changed = true;
            }
        }
        if !changed {
            break;
        }
    }
    set
}

/// Which units get a variant, as a fixpoint.
///
/// A fixpoint because eligibility is mutually recursive: `fib` is eligible only
/// if the call it makes to itself is to an eligible function. Starting with
/// every candidate and removing the ones that fail converges, where starting
/// empty and adding would never admit a recursive function at all.
///
/// Transitive purity is enforced in the same fixpoint: a variant that can
/// overflow (`fallible`) replays from the tagged entry on failure, so neither
/// it nor any transitive callee may mutate a list or invoke `pyib_deep_equal`.
pub(crate) fn plan(
    program: &ir::Program,
    uses_exceptions: bool,
    new_optimizations: bool,
) -> IntPlan {
    let mut callable: BTreeSet<String> = program
        .units()
        .filter_map(|(name, lowered)| match lowered {
            ir::program::Lowered::Ok { .. } => Some(name.to_owned()),
            _ => None,
        })
        .collect();

    loop {
        let mut direct_fallible = BTreeSet::new();
        let mut direct_impure = BTreeSet::new();
        for name in &callable {
            let (Some(func), Some(tags)) = (program.func(name), program.tags(name)) else {
                continue;
            };
            let dynamic_subscripts: HashSet<ir::ValueId> = func
                .blocks
                .iter()
                .flat_map(|block| block.insts.iter())
                .filter_map(|inst| match inst {
                    ir::Inst::Subscript { dst, .. }
                        if !matches!(tags.tag(*dst), ir::tags::Tag::Int | ir::tags::Tag::Bool) =>
                    {
                        Some(*dst)
                    }
                    _ => None,
                })
                .collect();
            if has_direct_fallible(func) {
                direct_fallible.insert(name.clone());
            }
            if has_direct_side_effects(func, &dynamic_subscripts) {
                direct_impure.insert(name.clone());
            }
        }
        let mut fallible = propagate_over_calls(program, &callable, direct_fallible);
        let mut impure = propagate_over_calls(program, &callable, direct_impure);

        let mut removed = false;
        for name in callable.clone() {
            let (Some(func), Some(tags)) = (program.func(&name), program.tags(&name)) else {
                callable.remove(&name);
                removed = true;
                continue;
            };
            if (fallible.contains(&name) && impure.contains(&name))
                || !eligible(
                    &name,
                    func,
                    tags,
                    &callable,
                    uses_exceptions,
                    new_optimizations,
                )
            {
                callable.remove(&name);
                removed = true;
            }
        }
        if !removed {
            fallible.retain(|name| callable.contains(name));
            impure.retain(|name| callable.contains(name));
            return IntPlan { units: callable, fallible, impure };
        }
    }
}

/// Declare the variants, so a body can call one that has not been emitted yet.
pub(crate) fn declare<'ctx>(
    context: &'ctx Context,
    module: &Module<'ctx>,
    program: &ir::Program,
    plan: &IntPlan,
) -> StdHashMap<String, IntVariant<'ctx>> {
    let i64_type = context.i64_type();
    let bool_type = context.bool_type();
    let mut declared = StdHashMap::new();
    for name in &plan.units {
        let Some(func) = program.func(name) else {
            continue;
        };
        let params: Vec<inkwell::types::BasicMetadataTypeEnum> =
            (0..func.param_count).map(|_| i64_type.into()).collect();
        // A function whose returns join to `Bool` returns `i1`; `plan` has
        // already kept every variant's returns to Int/Integer, Bool or List,
        // so `Top` and `Number` cannot reach here. A list id returns as i64.
        let returns_bool = program.returns(name) == Some(ir::tags::Tag::Bool);
        let return_tag = match program.returns(name) {
            Some(ir::tags::Tag::Bool) => TAG_BOOL,
            Some(ir::tags::Tag::List) => TAG_LIST,
            _ => TAG_INT,
        };
        let fallible = plan.fallible.contains(name);
        let impure = plan.impure.contains(name);
        let return_int = if returns_bool { bool_type } else { i64_type };
        let fn_type = if fallible {
            let pair = context.struct_type(&[return_int.into(), bool_type.into()], false);
            pair.fn_type(&params, false)
        } else {
            return_int.fn_type(&params, false)
        };
        let function = module.add_function(
            &format!("py_fn_{}_i64", sanitize_ident(name)),
            fn_type,
            None,
        );
        function.set_linkage(Linkage::Internal);
        declared.insert(
            name.clone(),
            IntVariant {
                function,
                params: func.param_count,
                returns_bool,
                return_tag,
                fallible,
                impure,
            },
        );
    }
    declared
}

/// Emit one variant's body.
pub(crate) fn emit<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
) -> Result<(), String> {
    let variant = state
        .int_functions
        .get(name)
        .ok_or_else(|| format!("no i64 variant declared for {name}"))?;
    let function = variant.function;
    let returns_bool = variant.returns_bool;
    let fallible = variant.fallible;
    let impure = variant.impure;
    let i64_type = state.context.i64_type();
    let bool_type = state.context.bool_type();
    let return_int = if returns_bool { bool_type } else { i64_type };
    let fallible_ret_type =
        state.context.struct_type(&[return_int.into(), bool_type.into()], false);

    // The entry block first: LLVM takes a function's *first* block as its
    // entry, and an entry block may have no predecessors. Appending the IR's
    // blocks ahead of it made block 0 the entry and the back edge of any loop
    // its predecessor, which fails verification with "Entry block to function
    // must not have predecessors".
    let entry = state.context.append_basic_block(function, "i64_entry");
    let blocks: Vec<BasicBlock<'ctx>> = (0..func.blocks.len())
        .map(|index| {
            state
                .context
                .append_basic_block(function, &format!("i64_bb{index}"))
        })
        .collect();
    let overflow_bb = if fallible {
        Some(state.context.append_basic_block(function, "i64_overflow"))
    } else {
        None
    };
    state.builder.position_at_end(entry);
    // Dynamic list equality can invoke user code even in an i64 variant.
    // Pure variants never call into the runtime or allocate, so they cannot
    // trigger collection and skip the depth counter.
    let gc_depth = if state.function_gc && impure {
        Some(
            state
                .builder
                .build_call(state.rt.get("pyib_gc_function_enter"), &[], "gc_i64_depth")
                .map_err(builder_error)?
                .try_as_basic_value()
                .unwrap_basic()
                .into_int_value(),
        )
    } else {
        None
    };

    // Locals are allocas, as on the tagged path, so mem2reg can promote them.
    let slots: Vec<PointerValue<'ctx>> = (0..func.locals.len())
        .map(|index| {
            entry_alloca(state, i64_type, &format!("i64_local{index}"))
        })
        .collect::<Result<_, _>>()?;
    for slot in &slots {
        state
            .builder
            .build_store(*slot, i64_type.const_zero())
            .map_err(builder_error)?;
    }
    for index in 0..func.param_count {
        let param = function
            .get_nth_param(index as u32)
            .ok_or_else(|| format!("{name} is missing i64 parameter {index}"))?
            .into_int_value();
        state
            .builder
            .build_store(slots[index], param)
            .map_err(builder_error)?;
    }

    // Which values carry a range iterator, resolved to their bounds -- read by
    // the phi loop below (a carried iterator gets no phi) and by `ForIter`.
    let flow = range_flow(func);

    // A range loop's counter: one alloca per `GetIter`, seeded with the range's
    // start in the pre-header. Created here so the allocas hoist with the
    // locals, then threaded through the CFG so a block parameter that receives
    // an iterator shares the alloca of the `GetIter` that minted it.
    let mut iters: StdHashMap<ir::ValueId, PointerValue<'ctx>> = StdHashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let ir::Inst::GetIter { dst, .. } = inst {
                iters.insert(
                    *dst,
                    entry_alloca(state, i64_type, "i64_iter_current")?,
                );
            }
        }
    }
    loop {
        let mut changed = false;
        for block in &func.blocks {
            for (target, args) in block.term.edges() {
                for (arg, param) in args.iter().zip(&func.blocks[target.0 as usize].params) {
                    if let Some(ptr) = iters.get(arg).copied() {
                        let inserted = iters.insert(*param, ptr);
                        changed |= match inserted {
                            None => true,
                            Some(previous) => previous != ptr,
                        };
                    }
                }
            }
        }
        if !changed {
            break;
        }
    }

    state
        .builder
        .build_unconditional_branch(blocks[0])
        .map_err(builder_error)?;

    // A phi per block parameter, filled in from each edge afterwards. A block
    // parameter that carries a range iterator gets none: the iterator has no
    // i64 value, its bounds live in `flow`, and `ForIter` reads them there.
    let mut phis: StdHashMap<ir::ValueId, inkwell::values::PhiValue<'ctx>> = StdHashMap::new();
    for (index, block) in func.blocks.iter().enumerate() {
        state.builder.position_at_end(blocks[index]);
        for param in &block.params {
            if carries_range(&flow, *param) {
                continue;
            }
            phis.insert(
                *param,
                state
                    .builder
                    .build_phi(i64_type, &format!("i64_phi{}", param.0))
                    .map_err(builder_error)?,
            );
        }
    }

    let mut values: StdHashMap<ir::ValueId, IntValue<'ctx>> = StdHashMap::new();
    let mut conditions: StdHashMap<ir::ValueId, IntValue<'ctx>> = StdHashMap::new();
    // Dynamically typed list elements, which have no i64 form: a payload and
    // the tag the table held beside it, exactly as the tagged path loads them.
    // Typed integer and bool elements go directly into `values` instead.
    let mut elements: StdHashMap<ir::ValueId, RuntimeValue<'ctx>> = StdHashMap::new();
    for block in &func.blocks {
        for param in &block.params {
            if let Some(phi) = phis.get(param) {
                values.insert(*param, phi.as_basic_value().into_int_value());
            }
        }
    }

    let mut end_blocks = blocks.clone();
    for (index, block) in func.blocks.iter().enumerate() {
        state.builder.position_at_end(blocks[index]);
        // Past the phis, which were appended first.
        for inst in &block.insts {
            match inst {
                ir::Inst::Const { dst, value } => {
                    let constant = match value {
                        ir::Const::Int(number) => i64_type.const_int(*number as u64, true),
                        // A bool is a 0/1 int here; only a `Branch` or a
                        // `Return` turns it back into an `i1`.
                        ir::Const::Bool(flag) => i64_type.const_int(*flag as u64, false),
                        _ => {
                            return Err(format!("{name}: non-int constant in an i64 variant"));
                        }
                    };
                    values.insert(*dst, constant);
                }
                ir::Inst::LoadLocal { dst, local } => {
                    let loaded = state
                        .builder
                        .build_load(i64_type, slots[local.0 as usize], "i64_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    values.insert(*dst, loaded);
                }
                ir::Inst::StoreLocal { local, val } => {
                    let value = lookup_int(&values, *val, name)?;
                    state
                        .builder
                        .build_store(slots[local.0 as usize], value)
                        .map_err(builder_error)?;
                }
                ir::Inst::MakeRange { step, .. } => {
                    // No runtime row to mint and no value to carry: the bounds
                    // are ordinary i64 values already in `values`, and `flow`
                    // resolves this range to them for `ForIter`. In a fallible
                    // variant, bail on `step == 0` so the tagged path raises
                    // ValueError just like CPython.
                    if let Some(bail_bb) = overflow_bb {
                        let step_val = lookup_int(&values, *step, name)?;
                        let step_zero = state
                            .builder
                            .build_int_compare(
                                inkwell::IntPredicate::EQ,
                                step_val,
                                i64_type.const_zero(),
                                "i64_range_step_zero",
                            )
                            .map_err(builder_error)?;
                        let ok_bb = state.context.append_basic_block(function, "i64_range_ok");
                        state
                            .builder
                            .build_conditional_branch(step_zero, bail_bb, ok_bb)
                            .map_err(builder_error)?;
                        state.builder.position_at_end(ok_bb);
                    }
                }
                ir::Inst::GetIter { dst, iterable } => {
                    // Seed the loop's counter with the range's start. `GetIter`
                    // sits in the pre-header, which runs once -- the counter is
                    // then carried by the alloca across every iteration.
                    let Some((start, _, _)) = resolvable_bounds(&flow, *iterable) else {
                        return Err(format!("{name}: {iterable} is not a resolvable range"));
                    };
                    let start = lookup_int(&values, start, name)?;
                    let current = iters
                        .get(dst)
                        .copied()
                        .ok_or_else(|| format!("{name}: {dst} has no iterator counter"))?;
                    state
                        .builder
                        .build_store(current, start)
                        .map_err(builder_error)?;
                }
                ir::Inst::Bin { dst, op, lhs, rhs, .. } => {
                    let bail_bb = overflow_bb.ok_or_else(|| {
                        format!("{name}: binary op in non-fallible i64 variant")
                    })?;
                    let op = op.base();
                    let left = lookup_int(&values, *lhs, name)?;
                    let right = lookup_int(&values, *rhs, name)?;
                    let (out, flag) = match op {
                        BinOp::Add | BinOp::Sub | BinOp::Mul => {
                            emit_i64_arithmetic(state, op, left, right)?
                        }
                        other => {
                            return Err(format!("{name}: {other:?} is not in the i64 subset"))
                        }
                    };
                    let ok_bb = state.context.append_basic_block(function, "i64_bin_ok");
                    state
                        .builder
                        .build_conditional_branch(flag, bail_bb, ok_bb)
                        .map_err(builder_error)?;
                    state.builder.position_at_end(ok_bb);
                    values.insert(*dst, out);
                }
                ir::Inst::Un { dst, op, val } => {
                    let bail_bb = overflow_bb.ok_or_else(|| {
                        format!("{name}: unary op in non-fallible i64 variant")
                    })?;
                    let operand = lookup_int(&values, *val, name)?;
                    let (out, flag) = match op {
                        ir::types::UnOp::Neg => {
                            emit_i64_arithmetic(state, BinOp::Sub, i64_type.const_zero(), operand)?
                        }
                        other => {
                            return Err(format!("{name}: {other:?} is not in the i64 subset"))
                        }
                    };
                    let ok_bb = state.context.append_basic_block(function, "i64_un_ok");
                    state
                        .builder
                        .build_conditional_branch(flag, bail_bb, ok_bb)
                        .map_err(builder_error)?;
                    state.builder.position_at_end(ok_bb);
                    values.insert(*dst, out);
                }
                // An element on either side makes this the tagged comparison --
                // `pyib_deep_equal`, the same call the tagged path emits, with
                // the int side rebuilt as the `(payload, TAG_INT)` pair it
                // would have been there. `Ne` is the negation of the answer,
                // which is what the tagged path does with it too.
                ir::Inst::Cmp { dst, op, lhs, rhs }
                    if elements.contains_key(lhs) || elements.contains_key(rhs) =>
                {
                    let operand = |value: ir::ValueId| -> Result<RuntimeValue<'ctx>, String> {
                        match elements.get(&value) {
                            Some(element) => Ok(*element),
                            None => {
                                let raw = lookup_int(&values, value, name)?;
                                let payload = state
                                    .builder
                                    .build_signed_int_to_float(raw, state.f64_type, "i64_cmp_num")
                                    .map_err(builder_error)?;
                                Ok(RuntimeValue::new(payload, tag_const(state, TAG_INT)))
                            }
                        }
                    };
                    let left = operand(*lhs)?;
                    let right = operand(*rhs)?;
                    let equal = emit_deep_equal_call(state, left, right)?;
                    let out = match op {
                        CmpOp::Eq => equal,
                        CmpOp::Ne => state
                            .builder
                            .build_not(equal, "i64_elem_ne")
                            .map_err(builder_error)?,
                        other => {
                            return Err(format!(
                                "{name}: {other:?} on a list element is not in the i64 subset"
                            ))
                        }
                    };
                    conditions.insert(*dst, out);
                    let widened = state
                        .builder
                        .build_int_z_extend(out, i64_type, "i64_elem_bool")
                        .map_err(builder_error)?;
                    values.insert(*dst, widened);
                }
                ir::Inst::Cmp { dst, op, lhs, rhs } => {
                    let left = lookup_int(&values, *lhs, name)?;
                    let right = lookup_int(&values, *rhs, name)?;
                    let predicate = match op {
                        CmpOp::Eq => inkwell::IntPredicate::EQ,
                        CmpOp::Ne => inkwell::IntPredicate::NE,
                        CmpOp::Lt => inkwell::IntPredicate::SLT,
                        CmpOp::Le => inkwell::IntPredicate::SLE,
                        CmpOp::Gt => inkwell::IntPredicate::SGT,
                        CmpOp::Ge => inkwell::IntPredicate::SGE,
                        other => {
                            return Err(format!("{name}: {other:?} is not in the i64 subset"))
                        }
                    };
                    let out = state
                        .builder
                        .build_int_compare(predicate, left, right, "i64_cmp")
                        .map_err(builder_error)?;
                    // The `i1` feeds a `Branch`; a bool value -- feeding a
                    // load, an edge, a call, a return -- is that `i1` widened
                    // to a 0/1 i64.
                    conditions.insert(*dst, out);
                    let widened = state
                        .builder
                        .build_int_z_extend(out, i64_type, "i64_bool")
                        .map_err(builder_error)?;
                    values.insert(*dst, widened);
                }
                ir::Inst::Subscript { dst, container, index } => {
                    let id = lookup_int(&values, *container, name)?;
                    let raw = lookup_int(&values, *index, name)?;
                    let (table, offset) = emit_list_offset(
                        state,
                        function,
                        id,
                        raw,
                        "pyib: list index out of range",
                    )?;
                    let value_ptr =
                        emit_element_ptr(state, state.list_value_ptrs_ptr, table, offset, true)?;
                    let payload = state
                        .builder
                        .build_load(state.f64_type, value_ptr, "i64_list_value")
                        .map_err(builder_error)?
                        .into_float_value();
                    if matches!(
                        tags.tag(*dst),
                        ir::tags::Tag::Int | ir::tags::Tag::Bool
                    ) {
                        if let Some(bail_bb) = overflow_bb {
                            let limit = state
                                .f64_type
                                .const_float(crate::numeric::SMALL_INTEGER_MAX as f64);
                            let low_limit = state
                                .f64_type
                                .const_float(-(crate::numeric::SMALL_INTEGER_MAX as f64));
                            let le_high = state
                                .builder
                                .build_float_compare(
                                    inkwell::FloatPredicate::OLE,
                                    payload,
                                    limit,
                                    "i64_list_le_max",
                                )
                                .map_err(builder_error)?;
                            let ge_low = state
                                .builder
                                .build_float_compare(
                                    inkwell::FloatPredicate::OGE,
                                    payload,
                                    low_limit,
                                    "i64_list_ge_min",
                                )
                                .map_err(builder_error)?;
                            let bounded = state
                                .builder
                                .build_and(le_high, ge_low, "i64_list_bounded")
                                .map_err(builder_error)?;
                            let ok_bb =
                                state.context.append_basic_block(function, "i64_list_elem_ok");
                            state
                                .builder
                                .build_conditional_branch(bounded, ok_bb, bail_bb)
                                .map_err(builder_error)?;
                            state.builder.position_at_end(ok_bb);
                        }
                        let value = state
                            .builder
                            .build_float_to_signed_int(payload, i64_type, "i64_list_int")
                            .map_err(builder_error)?;
                        values.insert(*dst, value);
                    } else {
                        let tag_ptr = emit_element_ptr(
                            state,
                            state.list_tag_ptrs_ptr,
                            table,
                            offset,
                            false,
                        )?;
                        let tag = state
                            .builder
                            .build_load(state.i32_type, tag_ptr, "i64_list_tag")
                            .map_err(builder_error)?
                            .into_int_value();
                        elements.insert(*dst, RuntimeValue::new(payload, tag));
                    }
                }
                ir::Inst::SetSubscript { container, index, value } => {
                    let id = lookup_int(&values, *container, name)?;
                    let raw = lookup_int(&values, *index, name)?;
                    let stored = lookup_int(&values, *value, name)?;
                    let (table, offset) = emit_list_offset(
                        state,
                        function,
                        id,
                        raw,
                        "pyib: list assignment index out of range",
                    )?;
                    let value_ptr =
                        emit_element_ptr(state, state.list_value_ptrs_ptr, table, offset, true)?;
                    let tag_ptr =
                        emit_element_ptr(state, state.list_tag_ptrs_ptr, table, offset, false)?;
                    // Back to the runtime's representation: the payload is the
                    // double every table column holds, and `TAG_INT` is what
                    // the tagged path writes beside it. `eligible` admits only
                    // an int here, so the tag is a constant rather than a
                    // question -- see the note there about `True`.
                    let payload = state
                        .builder
                        .build_signed_int_to_float(stored, state.f64_type, "i64_list_store_value")
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_store(value_ptr, payload)
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_store(tag_ptr, tag_const(state, TAG_INT))
                        .map_err(builder_error)?;
                }
                ir::Inst::CallBuiltin {
                    dst,
                    builtin: ir::Builtin::Len,
                    args,
                    ..
                } => {
                    let id = lookup_int(&values, args[0], name)?;
                    let (_, length) = emit_list_length(state, id)?;
                    let length = state
                        .builder
                        .build_int_z_extend(length, i64_type, "i64_len")
                        .map_err(builder_error)?;
                    values.insert(*dst, length);
                }
                ir::Inst::CallStatic {
                    dst,
                    func: callee,
                    args,
                    ..
                } => {
                    let callee_variant = state
                        .int_functions
                        .get(&qualify(name, callee))
                        .ok_or_else(|| format!("{name}: no i64 variant for '{callee}'"))?;
                    let target = callee_variant.function;
                    let callee_returns_bool = callee_variant.returns_bool;
                    let callee_fallible = callee_variant.fallible;
                    let arguments: Vec<inkwell::values::BasicMetadataValueEnum> = args
                        .iter()
                        .map(|arg| lookup_int(&values, *arg, name).map(Into::into))
                        .collect::<Result<_, _>>()?;
                    let raw = state
                        .builder
                        .build_call(target, &arguments, "i64_call")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| format!("{name}: i64 call returned void"))?;
                    let out = if callee_fallible {
                        let bail_bb = overflow_bb.ok_or_else(|| {
                            format!("{name}: fallible call inside non-fallible i64 variant")
                        })?;
                        let pair = raw.into_struct_value();
                        let val = state
                            .builder
                            .build_extract_value(pair, 0, "i64_call_val")
                            .map_err(builder_error)?
                            .into_int_value();
                        let ovf = state
                            .builder
                            .build_extract_value(pair, 1, "i64_call_ovf")
                            .map_err(builder_error)?
                            .into_int_value();
                        let ok_bb = state.context.append_basic_block(function, "i64_call_ok");
                        state
                            .builder
                            .build_conditional_branch(ovf, bail_bb, ok_bb)
                            .map_err(builder_error)?;
                        state.builder.position_at_end(ok_bb);
                        val
                    } else {
                        raw.into_int_value()
                    };
                    // A bool-returning callee answers `i1`; as a value it is the
                    // 0/1 i64 every other bool is.
                    if callee_returns_bool {
                        let widened = state
                            .builder
                            .build_int_z_extend(out, i64_type, "i64_call_bool")
                            .map_err(builder_error)?;
                        values.insert(*dst, widened);
                    } else {
                        values.insert(*dst, out);
                    }
                }
                other => return Err(format!("{name}: {other:?} is not in the i64 subset")),
            }
        }

        end_blocks[index] = state
            .builder
            .get_insert_block()
            .ok_or_else(|| format!("{name}: lost insert block in i64 variant"))?;

        match &block.term {
            ir::Terminator::Return(value) => {
                let out = lookup_int(&values, *value, name)?;
                // A bool-returning variant answers `i1` -- the 0/1 i64 narrows
                // back to it -- and a call site widens it again.
                let ret_val = if returns_bool {
                    state
                        .builder
                        .build_int_truncate(out, bool_type, "i64_ret_bool")
                        .map_err(builder_error)?
                } else {
                    out
                };
                if fallible {
                    let pair = state
                        .builder
                        .build_insert_value(fallible_ret_type.get_undef(), ret_val, 0, "i64_ret_val")
                        .map_err(builder_error)?
                        .into_struct_value();
                    let pair = state
                        .builder
                        .build_insert_value(pair, bool_type.const_zero(), 1, "i64_ret_ok")
                        .map_err(builder_error)?
                        .into_struct_value();
                    state.builder.build_return(Some(&pair)).map_err(builder_error)?;
                } else {
                    state.builder.build_return(Some(&ret_val)).map_err(builder_error)?;
                }
            }
            ir::Terminator::Jump { target, .. } => {
                state
                    .builder
                    .build_unconditional_branch(blocks[target.0 as usize])
                    .map_err(builder_error)?;
            }
            ir::Terminator::Branch { cond, then_block, else_block, .. } => {
                let condition = conditions
                    .get(cond)
                    .copied()
                    .ok_or_else(|| format!("{name}: branch condition is not a comparison"))?;
                state
                    .builder
                    .build_conditional_branch(
                        condition,
                        blocks[then_block.0 as usize],
                        blocks[else_block.0 as usize],
                    )
                    .map_err(builder_error)?;
            }
            // A range loop: a counted i64 loop, the analogue of the tagged
            // path's counted range loop. The bounds come from `flow`, the
            // counter from the alloca `GetIter` seeded, and the element from
            // the pre-increment counter -- a range yields the raw counter.
            ir::Terminator::ForIter {
                iter,
                element,
                body,
                body_args,
                exit,
                exit_args,
                ..
            } => {
                let Some((_start, end, step)) = resolvable_bounds(&flow, *iter) else {
                    return Err(format!("{name}: {iter} has no resolvable range bounds"));
                };
                let end = lookup_int(&values, end, name)?;
                let step = lookup_int(&values, step, name)?;
                let current_ptr = iters
                    .get(iter)
                    .copied()
                    .ok_or_else(|| format!("{name}: {iter} has no iterator counter"))?;
                let current = state
                    .builder
                    .build_load(i64_type, current_ptr, "i64_iter_current")
                    .map_err(builder_error)?
                    .into_int_value();
                // A range counts toward its end, up or down.
                let step_positive = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::SGT,
                        step,
                        i64_type.const_zero(),
                        "i64_iter_step_pos",
                    )
                    .map_err(builder_error)?;
                let has_next_pos = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::SLT,
                        current,
                        end,
                        "i64_iter_has_next_pos",
                    )
                    .map_err(builder_error)?;
                let has_next_neg = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::SGT,
                        current,
                        end,
                        "i64_iter_has_next_neg",
                    )
                    .map_err(builder_error)?;
                let has_next = state
                    .builder
                    .build_select(step_positive, has_next_pos, has_next_neg, "i64_iter_has_next")
                    .map_err(builder_error)?
                    .into_int_value();

                let yield_bb = state.context.append_basic_block(function, "i64_iter_yield");

                // The exhausted edge leaves from `end_blocks[index]`, before the branch.
                wire_i64_edge(
                    &phis,
                    &values,
                    &flow,
                    func,
                    *exit,
                    exit_args,
                    end_blocks[index],
                    name,
                )?;
                state
                    .builder
                    .build_conditional_branch(has_next, yield_bb, blocks[exit.0 as usize])
                    .map_err(builder_error)?;

                state.builder.position_at_end(yield_bb);
                let next = if let Some(bail_bb) = overflow_bb {
                    let (sum, ovf) = emit_i64_arithmetic(state, BinOp::Add, current, step)?;
                    let step_ok_bb =
                        state.context.append_basic_block(function, "i64_iter_step_ok");
                    state
                        .builder
                        .build_conditional_branch(ovf, bail_bb, step_ok_bb)
                        .map_err(builder_error)?;
                    state.builder.position_at_end(step_ok_bb);
                    sum
                } else {
                    state
                        .builder
                        .build_int_add(current, step, "i64_iter_next")
                        .map_err(builder_error)?
                };
                state
                    .builder
                    .build_store(current_ptr, next)
                    .map_err(builder_error)?;
                let yield_end = state
                    .builder
                    .get_insert_block()
                    .ok_or_else(|| format!("{name}: lost yield block in i64 variant"))?;
                // The element is the body's last parameter, produced by the
                // step rather than carried by an edge.
                values.insert(*element, current);
                let mut body_args_with_element = body_args.clone();
                body_args_with_element.push(*element);
                wire_i64_edge(
                    &phis,
                    &values,
                    &flow,
                    func,
                    *body,
                    &body_args_with_element,
                    yield_end,
                    name,
                )?;
                state
                    .builder
                    .build_unconditional_branch(blocks[body.0 as usize])
                    .map_err(builder_error)?;
            }
            other => return Err(format!("{name}: {other:?} is not in the i64 subset")),
        }
    }

    if let Some(bail_bb) = overflow_bb {
        state.builder.position_at_end(bail_bb);
        let pair = state
            .builder
            .build_insert_value(
                fallible_ret_type.get_undef(),
                return_int.const_zero(),
                0,
                "i64_ovf_val",
            )
            .map_err(builder_error)?
            .into_struct_value();
        let pair = state
            .builder
            .build_insert_value(pair, bool_type.const_int(1, false), 1, "i64_ovf_flag")
            .map_err(builder_error)?
            .into_struct_value();
        state.builder.build_return(Some(&pair)).map_err(builder_error)?;
    }

    // Wire the phis, now that every block's values exist. `ForIter` is absent
    // on purpose: its edges were wired while it was emitted, because the body
    // edge leaves from the yield block the step created.
    for (index, block) in func.blocks.iter().enumerate() {
        let edges: Vec<(ir::BlockId, &Vec<ir::ValueId>)> = match &block.term {
            ir::Terminator::Jump { target, args } => vec![(*target, args)],
            ir::Terminator::Branch { then_block, then_args, else_block, else_args, .. } => {
                vec![(*then_block, then_args), (*else_block, else_args)]
            }
            _ => Vec::new(),
        };
        for (target, args) in edges {
            wire_i64_edge(&phis, &values, &flow, func, target, args, end_blocks[index], name)?;
        }
    }
    if let Some(depth) = gc_depth {
        for block in function.get_basic_blocks() {
            if let Some(end) = block.get_terminator() {
                if end.get_opcode() == inkwell::values::InstructionOpcode::Return {
                    state.builder.position_before(&end);
                    state
                        .builder
                        .build_call(state.rt.get("pyib_gc_function_leave"), &[depth.into()], "")
                        .map_err(builder_error)?;
                }
            }
        }
    }
    Ok(())
}

/// Add the incoming phi values an edge supplies, from `from`.
///
/// A range iterator travels in an edge's arguments without being an int, so a
/// parameter that carries one is skipped -- the iterator has no phi. `ForIter`'
/// element also appears in `args`; it is the one parameter no edge carries, the
/// step defines it, and wiring happens with the element already in `values`.
fn wire_i64_edge<'ctx>(
    phis: &StdHashMap<ir::ValueId, inkwell::values::PhiValue<'ctx>>,
    values: &StdHashMap<ir::ValueId, IntValue<'ctx>>,
    flow: &StdHashMap<ir::ValueId, Option<(ir::ValueId, ir::ValueId, ir::ValueId)>>,
    func: &ir::Func,
    target: ir::BlockId,
    args: &[ir::ValueId],
    from: BasicBlock<'ctx>,
    name: &str,
) -> Result<(), String> {
    for (arg, param) in args.iter().zip(&func.blocks[target.0 as usize].params) {
        if carries_range(flow, *param) {
            continue;
        }
        let Some(phi) = phis.get(param) else {
            return Err(format!("{name}: {param} has no i64 phi"));
        };
        let value = lookup_int(values, *arg, name)?;
        phi.add_incoming(&[(&value, from)]);
    }
    Ok(())
}

fn lookup_int<'ctx>(
    values: &StdHashMap<ir::ValueId, IntValue<'ctx>>,
    id: ir::ValueId,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    values
        .get(&id)
        .copied()
        .ok_or_else(|| format!("{name}: i64 value {id} was never defined"))
}

/// Trap on a zero divisor, matching the tagged path's behaviour without
/// exceptions (`emit_zero_division_trap`): the same check and the same message,
/// because a variant containing division is only built when the program has no
/// exceptions -- see `eligible`.
/// The list table row and its current length. Never cache either across calls:
/// another function can observe the same list through an alias.
fn emit_list_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<(IntValue<'ctx>, IntValue<'ctx>), String> {
    let i64_type = state.context.i64_type();
    // The row the id names. `ops.rs`'s `emit_id_index` does this from the
    // double payload; here the id is already an integer, so it is the mask
    // alone -- the generation lives above bit 32 and is not part of the row.
    let masked = state
        .builder
        .build_and(id, i64_type.const_int(ID_INDEX_MASK, false), "i64_list_id_masked")
        .map_err(builder_error)?;
    let table = state
        .builder
        .build_int_truncate(masked, state.i32_type, "i64_list_id")
        .map_err(builder_error)?;

    let lengths = state.list_lengths_ptr;
    let length_ptr =
        emit_id_table_slot(state, lengths, state.i32_type.into(), table, "i64_list_length_ptr")?;
    let length = state
        .builder
        .build_load(state.i32_type, length_ptr, "i64_list_len")
        .map_err(builder_error)?
        .into_int_value();

    Ok((table, length))
}

/// Adjust negative indices and check bounds in i64 before narrowing to a table
/// offset. Eligibility excludes programs requiring IndexError propagation.
fn emit_list_offset<'ctx>(
    state: &mut CompilerState<'ctx>,
    function: FunctionValue<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
    message: &str,
) -> Result<(IntValue<'ctx>, IntValue<'ctx>), String> {
    let (table, length) = emit_list_length(state, id)?;
    let i64_type = state.context.i64_type();
    // Check the original index before narrowing: 2^32 must not become zero.
    let length = state
        .builder
        .build_int_z_extend(length, i64_type, "i64_list_length")
        .map_err(builder_error)?;
    let raw = index;
    let is_negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            raw,
            i64_type.const_zero(),
            "i64_list_index_neg",
        )
        .map_err(builder_error)?;
    let adjusted = state
        .builder
        .build_int_add(raw, length, "i64_list_index_plus_len")
        .map_err(builder_error)?;
    let offset = state
        .builder
        .build_select(is_negative, adjusted, raw, "i64_list_index")
        .map_err(builder_error)?
        .into_int_value();

    let not_negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGE,
            offset,
            i64_type.const_zero(),
            "i64_list_index_ok_low",
        )
        .map_err(builder_error)?;
    let within = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            offset,
            length,
            "i64_list_index_ok_high",
        )
        .map_err(builder_error)?;
    let in_range = state
        .builder
        .build_and(not_negative, within, "i64_list_index_in_range")
        .map_err(builder_error)?;
    let bad_bb = state.context.append_basic_block(function, "i64_list_index_bad");
    let ok_bb = state.context.append_basic_block(function, "i64_list_index_ok");
    state
        .builder
        .build_conditional_branch(in_range, ok_bb, bad_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad_bb);
    emit_trap(state, message)?;
    state.builder.position_at_end(ok_bb);
    let offset = state
        .builder
        .build_int_truncate(offset, state.i32_type, "i64_list_offset")
        .map_err(builder_error)?;
    Ok((table, offset))
}

/// One element slot: the per-list base pointer out of `base_table`, then the
/// offset within it. `payload` picks the element type -- a `double` for the
/// value column, an `i32` for the tag column.
fn emit_element_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    base_table: PointerValue<'ctx>,
    table: IntValue<'ctx>,
    offset: IntValue<'ctx>,
    payload: bool,
) -> Result<PointerValue<'ctx>, String> {
    let slot = emit_id_table_slot(
        state,
        base_table,
        state.ptr_type.into(),
        table,
        "i64_list_base_slot",
    )?;
    let base = state
        .builder
        .build_load(state.ptr_type, slot, "i64_list_base")
        .map_err(builder_error)?
        .into_pointer_value();
    let element = if payload {
        state.f64_type.into()
    } else {
        BasicTypeEnum::from(state.i32_type)
    };
    unsafe {
        state
            .builder
            .build_in_bounds_gep(element, base, &[offset], "i64_list_element_ptr")
            .map_err(builder_error)
    }
}

/// Checked signed 64-bit arithmetic via LLVM overflow intrinsics.
///
/// Overflow intrinsics preserve a flag even when the wrapped result is small.
/// Both native functions and loop regions must check that flag before reboxing.
pub(crate) fn emit_i64_arithmetic<'ctx>(
    state: &CompilerState<'ctx>,
    op: BinOp,
    left: IntValue<'ctx>,
    right: IntValue<'ctx>,
) -> Result<(IntValue<'ctx>, IntValue<'ctx>), String> {
    let name = match op {
        BinOp::Add => "llvm.sadd.with.overflow.i64",
        BinOp::Sub => "llvm.ssub.with.overflow.i64",
        BinOp::Mul => "llvm.smul.with.overflow.i64",
        _ => return Err("non-arithmetic operation in checked i64 emission".to_owned()),
    };
    let i64_type = state.context.i64_type();
    let result_type = state
        .context
        .struct_type(&[i64_type.into(), state.context.bool_type().into()], false);
    let intrinsic = state.module.get_function(name).unwrap_or_else(|| {
        state.module.add_function(
            name,
            result_type.fn_type(&[i64_type.into(), i64_type.into()], false),
            None,
        )
    });
    let result = state
        .builder
        .build_call(intrinsic, &[left.into(), right.into()], "checked_i64")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "checked i64 intrinsic returned void".to_owned())?
        .into_struct_value();
    Ok((
        state
            .builder
            .build_extract_value(result, 0, "checked_i64_value")
            .map_err(builder_error)?
            .into_int_value(),
        state
            .builder
            .build_extract_value(result, 1, "checked_i64_overflow")
            .map_err(builder_error)?
            .into_int_value(),
    ))
}
