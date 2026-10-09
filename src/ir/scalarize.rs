//! Eliminate one fixed-size, block-local sequence whose identity is unobserved.
//! Escapes, mutation, dynamic indices, handlers carrying the value, and
//! generator frames exclude the complete alias class.
use super::{
    escape::Aliases,
    types::{Builtin, Const, Func, Inst, ValueId},
};
use std::collections::{BTreeMap, HashMap, HashSet};

pub fn run(func: &mut Func) -> usize {
    if func.is_generator {
        return 0;
    }
    let aliases = Aliases::of(func);
    let mut candidates: HashMap<ValueId, (usize, ValueId, Vec<ValueId>)> = HashMap::new();
    let _timer = crate::telemetry::Span::new("scalarize");
    let mut invalid = HashSet::new();
    let positions: HashMap<ValueId, (usize, usize)> = func
        .blocks
        .iter()
        .enumerate()
        .flat_map(|(b, block)| {
            block
                .insts
                .iter()
                .enumerate()
                .filter_map(move |(i, inst)| inst.defined_value().map(|v| (v, (b, i))))
        })
        .collect();
    let constants: HashMap<_, _> = func
        .blocks
        .iter()
        .flat_map(|b| &b.insts)
        .filter_map(|i| {
            if let Inst::Const {
                dst,
                value: Const::Int(n),
            } = i
            {
                Some((*dst, *n))
            } else {
                None
            }
        })
        .collect();
    for (at, block) in func.blocks.iter().enumerate() {
        for inst in &block.insts {
            if let Inst::BuildSeq { dst, items, .. } = inst {
                let root = aliases.root_of(*dst);
                if items.len() > 8 || candidates.insert(root, (at, *dst, items.clone())).is_some() {
                    invalid.insert(root);
                }
            }
        }
    }
    for (at, block) in func.blocks.iter().enumerate() {
        for (position, inst) in block.insts.iter().enumerate() {
            if let Some(dst) = inst.defined_value() {
                let root = aliases.root_of(dst);
                if let Some((owner, allocation, _)) = candidates.get(&root) {
                    if at != *owner
                        || (dst != *allocation && !matches!(inst, Inst::LoadLocal { .. }))
                    {
                        invalid.insert(root);
                    }
                    if matches!(inst, Inst::LoadLocal { local, .. } if (local.0 as usize) < func.param_count)
                    {
                        invalid.insert(root);
                    }
                    if position < positions[allocation].1 {
                        invalid.insert(root);
                    }
                }
            }
            for v in inst.used_values() {
                let root = aliases.root_of(v);
                let Some((owner, allocation, items)) = candidates.get(&root) else {
                    continue;
                };
                let allowed = match inst {
                    Inst::StoreLocal { .. } => true,
                    Inst::Subscript {
                        container, index, ..
                    } if v == *container && v != *index => constants
                        .get(index)
                        .is_some_and(|n| *n >= -(items.len() as i64) && *n < items.len() as i64),
                    Inst::CallBuiltin {
                        builtin: Builtin::Len,
                        args,
                        ..
                    } => args.len() == 1,
                    _ => false,
                };
                if at != *owner || !allowed || position <= positions[allocation].1 {
                    invalid.insert(root);
                }
            }
        }
        for v in block
            .term
            .used_values()
            .into_iter()
            .chain(block.handler.iter().flat_map(|h| h.args.iter().copied()))
        {
            invalid.insert(aliases.root_of(v));
        }
    }
    candidates.retain(|r, _| !invalid.contains(r));
    let mut replacements = BTreeMap::new();
    for block in &mut func.blocks {
        block.insts.retain_mut(|inst| {
            match inst {
                Inst::Subscript {
                    dst,
                    container,
                    index,
                } => {
                    if let Some((_, _, items)) = candidates.get(&aliases.root_of(*container)) {
                        let n = constants[index];
                        let n = if n < 0 { n + items.len() as i64 } else { n };
                        replacements.insert(*dst, items[n as usize]);
                        return false;
                    }
                }
                Inst::CallBuiltin {
                    dst,
                    builtin: Builtin::Len,
                    args,
                    ..
                } => {
                    if let Some((_, _, items)) = args
                        .first()
                        .and_then(|v| candidates.get(&aliases.root_of(*v)))
                    {
                        *inst = Inst::Const {
                            dst: *dst,
                            value: Const::Int(items.len() as i64),
                        };
                    }
                }
                Inst::BuildSeq { dst, .. } | Inst::LoadLocal { dst, .. }
                    if candidates.contains_key(&aliases.root_of(*dst)) =>
                {
                    return false;
                }
                Inst::StoreLocal { val, .. } if candidates.contains_key(&aliases.root_of(*val)) => {
                    return false;
                }
                _ => {}
            }
            true
        });
        // All replacements refer to element definitions before the allocation.
        // Resolve chains for nested shapes before changing any remaining use.
    }
    let keys: Vec<_> = replacements.keys().copied().collect();
    for key in keys {
        let mut v = replacements[&key];
        for _ in 0..replacements.len() {
            let Some(next) = replacements.get(&v) else {
                break;
            };
            v = *next;
        }
        replacements.insert(key, v);
    }
    for block in &mut func.blocks {
        for inst in &mut block.insts {
            inst.replace_uses(&replacements);
        }
        block.term.replace_uses(&replacements);
        if let Some(h) = &mut block.handler {
            for v in &mut h.args {
                if let Some(new) = replacements.get(v) {
                    *v = *new;
                }
            }
        }
    }
    candidates.len()
}

#[cfg(test)]
mod tests {
    use super::super::{types::Terminator, verify::verify_func};
    use super::*;
    fn shape() -> Func {
        let mut f = Func::new("shape");
        let b = f.new_block(0);
        let a = f.new_value();
        let seq = f.new_value();
        let ix = f.new_value();
        let out = f.new_value();
        f.block_mut(b).insts = vec![
            Inst::Const {
                dst: a,
                value: Const::Int(7),
            },
            Inst::BuildSeq {
                dst: seq,
                items: vec![a],
                tuple: true,
            },
            Inst::Const {
                dst: ix,
                value: Const::Int(-1),
            },
            Inst::Subscript {
                dst: out,
                container: seq,
                index: ix,
            },
        ];
        f.block_mut(b).term = Terminator::Return(out);
        f
    }
    #[test]
    fn fixed_index_eliminates_allocation_and_verifies() {
        let mut f = shape();
        assert_eq!(run(&mut f), 1);
        verify_func(&f).unwrap();
        assert!(
            !f.blocks[0]
                .insts
                .iter()
                .any(|i| matches!(i, Inst::BuildSeq { .. }))
        );
    }
    #[test]
    fn observable_identity_and_generator_frames_remain() {
        let mut f = shape();
        f.blocks[0].term = Terminator::Return(ValueId(1));
        assert_eq!(run(&mut f), 0);
        let mut f = shape();
        f.is_generator = true;
        assert_eq!(run(&mut f), 0);
    }

    #[test]
    fn invalid_index_and_mutation_preserve_the_allocation() {
        let mut f = shape();
        f.blocks[0].insts[2] = Inst::Const {
            dst: ValueId(2),
            value: Const::Int(1),
        };
        assert_eq!(run(&mut f), 0);
        let mut f = shape();
        f.blocks[0].insts.push(Inst::SetSubscript {
            container: ValueId(1),
            index: ValueId(2),
            value: ValueId(0),
        });
        assert_eq!(run(&mut f), 0);
    }
}
