//! The IR verifier.
//!
//! Runs between passes. Its job is to turn a malformed IR into a named error at
//! the pass that produced it, rather than into a miscompile discovered by
//! whichever test program happens to exercise the broken block.
//!
//! Every rule here is one the codegen is allowed to assume.

use super::types::{BlockId, Func, Terminator, ValueId};
use std::collections::HashSet;

/// Where a rule was broken, in terms a person can act on.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct VerifyError {
    pub func: String,
    pub message: String,
}

impl std::fmt::Display for VerifyError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}: {}", self.func, self.message)
    }
}

fn error(func: &Func, message: impl Into<String>) -> VerifyError {
    VerifyError {
        func: func.name.clone(),
        message: message.into(),
    }
}

/// Blocks reachable from the entry, in no particular order.
pub(crate) fn reachable(func: &Func) -> HashSet<BlockId> {
    let mut seen = HashSet::new();
    if func.blocks.is_empty() {
        return seen;
    }
    let mut pending = vec![BlockId(0)];
    while let Some(id) = pending.pop() {
        if !seen.insert(id) {
            continue;
        }
        let Some(block) = func.blocks.get(id.0 as usize) else {
            continue;
        };
        for successor in block.term.successors() {
            pending.push(successor);
        }
        // The exceptional edge counts: a handler is reached only this way, and
        // treating it as unreachable would make the rule below fire on every
        // program that catches anything.
        if let Some(handler) = &block.handler {
            pending.push(handler.block);
        }
    }
    seen
}

pub fn verify_func(func: &Func) -> Result<(), VerifyError> {
    if func.blocks.is_empty() {
        return Err(error(func, "a function needs at least an entry block"));
    }
    if func.param_count > func.locals.len() {
        return Err(error(
            func,
            format!(
                "param_count {} exceeds the {} locals",
                func.param_count,
                func.locals.len()
            ),
        ));
    }
    if func.block_offsets.len() != func.blocks.len() {
        return Err(error(
            func,
            "block_offsets and blocks disagree on how many blocks there are",
        ));
    }

    let block_count = func.blocks.len() as u32;
    let value_count = func.value_count();
    let local_count = func.locals.len() as u32;
    let live = reachable(func);
    let handlers: HashSet<BlockId> = func
        .blocks
        .iter()
        .filter_map(|block| block.handler.as_ref().map(|handler| handler.block))
        .collect();
    // Blocks that can only be entered with an exception in flight: the handlers
    // above, plus wherever an explicit `raise` jumps. The second case is not
    // always also the first -- CPython's cleanup entry for a bare `raise`
    // covers nothing that raises implicitly, so its handler is reached by that
    // jump alone.
    let mut in_flight = handlers.clone();
    for block in &func.blocks {
        let raises = matches!(
            block.insts.last(),
            Some(super::types::Inst::Raise { .. }) | Some(super::types::Inst::Reraise)
        );
        if raises {
            in_flight.extend(block.term.successors());
        }
    }

    // Global uniqueness and existence, followed by the emitter's stricter
    // block-local availability rule. Edges transfer values via parameters.
    let mut defined: HashSet<ValueId> = HashSet::new();
    for block in &func.blocks {
        // A block parameter is a definition, exactly like an instruction's
        // result -- it is where an incoming edge's argument lands.
        for param in &block.params {
            if param.0 >= value_count { return Err(error(func, format!("out-of-range parameter {param}"))); }
            if !defined.insert(*param) {
                return Err(error(
                    func,
                    format!("{param} is a parameter of more than one block"),
                ));
            }
        }
        for inst in &block.insts {
            if let Some(dst) = inst.defined_value() {
                if !defined.insert(dst) {
                    return Err(error(func, format!("{dst} is defined more than once")));
                }
            }
        }
    }

    // The entry takes its arguments from the function, not from an edge, so a
    // parameter there would have nothing to bind it.
    if !func.blocks[0].params.is_empty() {
        return Err(error(func, "the entry block cannot take parameters"));
    }

    for (index, block) in func.blocks.iter().enumerate() {
        let id = BlockId(index as u32);
        let where_ = format!("bb{index}");

        if matches!(block.term, Terminator::Unset) {
            // An unreachable block with no terminator is a lowering leftover
            // rather than a hazard, but it still cannot reach codegen.
            return Err(error(func, format!("{where_} has no terminator")));
        }

        let mut available: HashSet<ValueId> = block.params.iter().copied().collect();
        for inst in &block.insts {
            for used in inst.used_values() {
                if used.0 >= value_count {
                    return Err(error(func, format!("{where_} uses out-of-range {used}")));
                }
                if !defined.contains(&used) {
                    return Err(error(func, format!("{where_} uses undefined {used}")));
                }
                if !available.contains(&used) {
                    return Err(error(func, format!("{where_} uses {used} before its block-local definition")));
                }
            }
            if let Some(dst) = inst.defined_value() {
                if dst.0 >= value_count {
                    return Err(error(func, format!("{where_} defines out-of-range {dst}")));
                }
                available.insert(dst);
            }
            let local = match inst {
                super::types::Inst::LoadLocal { local, .. }
                | super::types::Inst::StoreLocal { local, .. } => Some(*local),
                _ => None,
            };
            if let Some(local) = local {
                if local.0 >= local_count {
                    return Err(error(
                        func,
                        format!("{where_} names local #{} of {local_count}", local.0),
                    ));
                }
            }
        }

        for used in block.term.used_values() {
            if !defined.contains(&used) {
                return Err(error(
                    func,
                    format!("{where_}'s terminator uses undefined {used}"),
                ));
            }
            if !available.contains(&used) {
                return Err(error(func, format!("{where_}'s terminator uses unavailable {used}")));
            }
        }
        for (successor, args) in block.term.edges() {
            if successor.0 >= block_count {
                return Err(error(
                    func,
                    format!("{where_} branches to bb{} of {block_count}", successor.0),
                ));
            }
            // The rule codegen rests on: an edge supplies exactly the values its
            // target declares. Without it a phi would be missing an incoming,
            // which LLVM reports far from the pass that caused it.
            //
            // `ForIter`'s body is the one exception, and a checked one: the step
            // produces the element, so the body takes exactly one parameter more
            // than the edge supplies. That is verified separately below.
            let mut expected = func.blocks[successor.0 as usize].params.len();
            if let Terminator::ForIter { body, exit, exhausted, .. }
            | Terminator::StepGen { body, exit, exhausted, .. } = &block.term
            {
                if *body == successor {
                    expected = expected.saturating_sub(1);
                }
                // And the same again on the other side for a `yield from`,
                // whose exhausted edge leaves the sub-iterator's result behind.
                if *exit == successor && exhausted.is_some() {
                    expected = expected.saturating_sub(1);
                }
            }
            if args.len() != expected {
                return Err(error(
                    func,
                    format!(
                        "{where_} passes {} argument(s) to bb{}, which takes {expected}",
                        args.len(),
                        successor.0
                    ),
                ));
            }
        }

        // The element has to be where codegen expects to bind it: the body's
        // last parameter. Nothing else can supply it, so a body that declares
        // none, or declares a different one last, would leave the loop variable
        // reading whatever the edge happened to pass.
        if let Terminator::ForIter { element, body, exit, exhausted, .. }
        | Terminator::StepGen { item: element, body, exit, exhausted, .. } = &block.term
        {
            let params = &func.blocks[body.0 as usize].params;
            match params.last() {
                Some(last) if last == element => {}
                _ => {
                    return Err(error(
                        func,
                        format!(
                            "{where_} steps an iterator into bb{}, which does not                              take {element} as its last parameter",
                            body.0
                        ),
                    ));
                }
            }
            // The same rule for the result a `yield from` leaves on its
            // exhausted edge, and it needs saying separately because the two
            // sides of the loop are different blocks: nothing else can supply
            // it, so `yield from` would evaluate to a parameter no edge writes.
            if let Some(exhausted) = exhausted {
                let params = &func.blocks[exit.0 as usize].params;
                match params.last() {
                    Some(last) if last == exhausted => {}
                    _ => {
                        return Err(error(
                            func,
                            format!(
                                "{where_} exhausts into bb{}, which does not take {exhausted} \
                                 as its last parameter",
                                exit.0
                            ),
                        ));
                    }
                }
            }
        }

        // The exceptional edge, which no terminator names and so none of the
        // rules above reach.
        if let Some(handler) = &block.handler {
            if handler.block.0 >= block_count {
                return Err(error(
                    func,
                    format!(
                        "{where_} raises into bb{} of {block_count}",
                        handler.block.0
                    ),
                ));
            }
            let expected = func.blocks[handler.block.0 as usize].params.len();
            if handler.args.len() != expected {
                return Err(error(
                    func,
                    format!(
                        "{where_} raises into bb{} with {} argument(s), which takes {expected}",
                        handler.block.0,
                        handler.args.len()
                    ),
                ));
            }

            // The rule the exceptional edge needs and no ordinary edge does: it
            // can be taken at *any* raising instruction in the block, so an
            // argument defined after the first of them is not available where
            // the transfer happens. LLVM would reject the phi far from here.
            //
            // Only values defined in *this* block are checked, because that is
            // the hazard this edge introduces. A value from another block is as
            // weakly checked as any ordinary use is, pending a dominator tree.
            let cut = block.first_raising().unwrap_or(block.insts.len());
            let handler_available: HashSet<ValueId> = block.params.iter().copied()
                .chain(block.insts[..cut].iter().filter_map(|i| i.defined_value())).collect();
            let too_late: HashSet<ValueId> = block.insts[cut..]
                .iter()
                .filter_map(|inst| inst.defined_value())
                .collect();
            for arg in &handler.args {
                if too_late.contains(arg) {
                    return Err(error(
                        func,
                        format!(
                            "{where_} hands {arg} to its handler, but defines it after the \
                             first instruction that can raise"
                        ),
                    ));
                }
                if !defined.contains(arg) {
                    return Err(error(func, format!("{where_} hands over undefined {arg}")));
                }
                if !handler_available.contains(arg) {
                    return Err(error(func, format!("{where_} hands unavailable {arg} to its handler")));
                }
            }
        }

        // A handler runs on an exception, so one has to be in flight when the
        // block is entered. The exceptional edge guarantees that by
        // construction; an ordinary edge into a handler is legitimate only from
        // an explicit `raise`, which is a jump preceded by `Raise` or `Reraise`.
        // Anything else would reach `Catch` with a stale exception -- or none.
        for (successor, _) in block.term.edges() {
            if successor.0 < block_count && handlers.contains(&successor) {
                let raises = matches!(
                    block.insts.last(),
                    Some(super::types::Inst::Raise { .. }) | Some(super::types::Inst::Reraise)
                );
                if !raises {
                    return Err(error(
                        func,
                        format!(
                            "{where_} jumps into handler bb{} with nothing in flight",
                            successor.0
                        ),
                    ));
                }
            }
        }

        // `Catch` is the landing pad's body, so it belongs at the top of a block
        // that is one. Anywhere else it would take an exception that is not in
        // flight, and a second one in the same block would take it twice.
        for (position, inst) in block.insts.iter().enumerate() {
            if !matches!(inst, super::types::Inst::Catch { .. }) {
                continue;
            }
            if position != 0 {
                return Err(error(
                    func,
                    format!("{where_} catches at instruction {position} rather than first"),
                ));
            }
            if !in_flight.contains(&id) {
                return Err(error(
                    func,
                    format!("{where_} catches, but nothing reaches it with an exception"),
                ));
            }
        }

        // Reachability is not required, but an unreachable block that branches
        // into live code would confuse any pass reading predecessors.
        if !live.contains(&id) {
            for successor in block.term.successors() {
                if live.contains(&successor) {
                    return Err(error(
                        func,
                        format!("unreachable {where_} branches into live bb{}", successor.0),
                    ));
                }
            }
        }
    }

    Ok(())
}

#[cfg(test)]
mod contract_tests {
    use super::*;
    use crate::ir::types::{Const, Inst, UnOp};
    #[test]
    fn forward_and_cross_block_uses_are_rejected() {
        let mut func = Func::new("bad");
        let entry = func.new_block(0);
        let next = func.new_block(1);
        let x = func.new_value();
        let y = func.new_value();
        func.block_mut(entry).insts = vec![
            Inst::Un { dst: y, op: UnOp::Neg, val: x },
            Inst::Const { dst: x, value: Const::Int(1) },
        ];
        func.block_mut(entry).term = Terminator::Jump { target: next, args: vec![] };
        func.block_mut(next).term = Terminator::Return(x);
        assert!(verify_func(&func).unwrap_err().message.contains("before"));
        func.block_mut(entry).insts.reverse();
        assert!(verify_func(&func).unwrap_err().message.contains("unavailable"));
    }
}
