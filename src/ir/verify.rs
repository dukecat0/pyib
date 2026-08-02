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
fn reachable(func: &Func) -> HashSet<BlockId> {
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

    // Defined *anywhere*, not per block. A stricter rule -- a use must be
    // dominated by its definition -- is the one that actually licenses codegen,
    // but it needs a dominator tree; this catches the shape of mistake a
    // lowering bug makes (a value never defined at all, or used after being
    // renumbered) and is cheap enough to run between every pass.
    let mut defined: HashSet<ValueId> = HashSet::new();
    for block in &func.blocks {
        // A block parameter is a definition, exactly like an instruction's
        // result -- it is where an incoming edge's argument lands.
        for param in &block.params {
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

        for inst in &block.insts {
            for used in inst.used_values() {
                if used.0 >= value_count {
                    return Err(error(func, format!("{where_} uses out-of-range {used}")));
                }
                if !defined.contains(&used) {
                    return Err(error(func, format!("{where_} uses undefined {used}")));
                }
            }
            if let Some(dst) = inst.defined_value() {
                if dst.0 >= value_count {
                    return Err(error(func, format!("{where_} defines out-of-range {dst}")));
                }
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
            if let Terminator::ForIter { body, .. } = &block.term {
                if *body == successor {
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
        if let Terminator::ForIter { element, body, .. } = &block.term {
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
