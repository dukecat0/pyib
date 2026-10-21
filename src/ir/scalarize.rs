//! Eliminate fixed-size, block-local sequences whose identity is unobserved.
//! Model fixed-index list writes in a virtual heap and forward reads in program
//! order, adapting Bolz et al., "Allocation Removal by Partial Evaluation in a
//! Tracing JIT" (PEPM 2011), sections 4–5, DOI: 10.1145/1929501.1929508.
//! Unlike that paper, we do not materialize escaping virtual objects: escapes,
//! resizing, dynamic/invalid indices, tuple writes, handlers carrying the value,
//! and generator frames exclude the complete alias class before rewriting.
use super::{
    escape::Aliases,
    types::{Builtin, Const, Func, Inst, ValueId},
};
use std::collections::{BTreeMap, HashMap, HashSet};

struct Candidate {
    block: usize,
    allocation: ValueId,
    items: Vec<ValueId>,
    tuple: bool,
}

pub fn run(func: &mut Func) -> usize {
    if func.is_generator {
        return 0;
    }
    let aliases = Aliases::of(func);
    let mut candidates: HashMap<ValueId, Candidate> = HashMap::new();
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
            if let Inst::BuildSeq { dst, items, tuple } = inst {
                let root = aliases.root_of(*dst);
                if items.len() > 8
                    || candidates
                        .insert(
                            root,
                            Candidate {
                                block: at,
                                allocation: *dst,
                                items: items.clone(),
                                tuple: *tuple,
                            },
                        )
                        .is_some()
                {
                    invalid.insert(root);
                }
            }
        }
    }
    for (at, block) in func.blocks.iter().enumerate() {
        for (position, inst) in block.insts.iter().enumerate() {
            if let Some(dst) = inst.defined_value() {
                let root = aliases.root_of(dst);
                if let Some(candidate) = candidates.get(&root) {
                    if at != candidate.block
                        || (dst != candidate.allocation && !matches!(inst, Inst::LoadLocal { .. }))
                    {
                        invalid.insert(root);
                    }
                    if matches!(inst, Inst::LoadLocal { local, .. } if (local.0 as usize) < func.param_count)
                    {
                        invalid.insert(root);
                    }
                    if position < positions[&candidate.allocation].1 {
                        invalid.insert(root);
                    }
                }
            }
            for v in inst.used_values() {
                let root = aliases.root_of(v);
                let Some(candidate) = candidates.get(&root) else {
                    continue;
                };
                let items = &candidate.items;
                let allowed = match inst {
                    Inst::StoreLocal { .. } => true,
                    Inst::Subscript {
                        container, index, ..
                    } if v == *container && v != *index => constants
                        .get(index)
                        .is_some_and(|n| *n >= -(items.len() as i64) && *n < items.len() as i64),
                    Inst::SetSubscript {
                        container,
                        index,
                        value,
                    } if !candidate.tuple && v == *container && v != *index && v != *value => {
                        constants
                            .get(index)
                            .is_some_and(|n| *n >= -(items.len() as i64) && *n < items.len() as i64)
                    }
                    Inst::CallBuiltin {
                        builtin: Builtin::Len,
                        args,
                        ..
                    } => args.len() == 1,
                    _ => false,
                };
                if at != candidate.block
                    || !allowed
                    || position <= positions[&candidate.allocation].1
                {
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
                    if let Some(candidate) = candidates.get(&aliases.root_of(*container)) {
                        let items = &candidate.items;
                        let n = constants[index];
                        let n = if n < 0 { n + items.len() as i64 } else { n };
                        replacements.insert(*dst, items[n as usize]);
                        return false;
                    }
                }
                Inst::SetSubscript {
                    container,
                    index,
                    value,
                } => {
                    if let Some(candidate) = candidates.get_mut(&aliases.root_of(*container)) {
                        let n = constants[index];
                        let n = if n < 0 {
                            n + candidate.items.len() as i64
                        } else {
                            n
                        };
                        candidate.items[n as usize] = *value;
                        return false;
                    }
                }
                Inst::CallBuiltin {
                    dst,
                    builtin: Builtin::Len,
                    args,
                    ..
                } => {
                    if let Some(candidate) = args
                        .first()
                        .and_then(|v| candidates.get(&aliases.root_of(*v)))
                    {
                        *inst = Inst::Const {
                            dst: *dst,
                            value: Const::Int(candidate.items.len() as i64),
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
        // Each read captures the virtual element at that point, not its final
        // contents. Resolve chains of forwarded reads before changing uses.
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
        assert!(!f.blocks[0]
            .insts
            .iter()
            .any(|i| matches!(i, Inst::BuildSeq { .. })));
    }
    #[test]
    fn fixed_index_writes_forward_in_program_order_through_aliases() {
        let mut f = shape();
        let local = f.local("xs");
        if let Inst::BuildSeq { tuple, .. } = &mut f.blocks[0].insts[1] {
            *tuple = false;
        }
        let alias = f.new_value();
        let replacement = f.new_value();
        let after = f.new_value();
        let sum = f.new_value();
        f.blocks[0].insts.extend([
            Inst::StoreLocal {
                local,
                val: ValueId(1),
            },
            Inst::LoadLocal { dst: alias, local },
            Inst::Const {
                dst: replacement,
                value: Const::Int(19),
            },
            Inst::SetSubscript {
                container: alias,
                index: ValueId(2),
                value: replacement,
            },
            Inst::Subscript {
                dst: after,
                container: ValueId(1),
                index: ValueId(2),
            },
            Inst::Bin {
                dst: sum,
                op: super::super::types::BinOp::Add,
                lhs: ValueId(3),
                rhs: after,
                offset: 0,
            },
        ]);
        f.blocks[0].term = Terminator::Return(sum);
        verify_func(&f).unwrap();
        assert_eq!(run(&mut f), 1, "the updated list must remain virtual");
        verify_func(&f).unwrap();
        assert!(
            matches!(f.blocks[0].insts.last(), Some(Inst::Bin { lhs: ValueId(0), rhs, .. }) if *rhs == replacement)
        );
        assert!(!f.blocks[0].insts.iter().any(|i| matches!(
            i,
            Inst::BuildSeq { .. }
                | Inst::SetSubscript { .. }
                | Inst::Subscript { .. }
                | Inst::StoreLocal { .. }
                | Inst::LoadLocal { .. }
        )));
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
    fn invalid_read_and_tuple_write_preserve_the_allocation() {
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

    #[test]
    fn invalid_list_writes_preserve_bounds_errors_and_self_references() {
        // All must retain the allocation and store, not just skip forwarding
        // one read: mutation is observable through the whole alias class.
        for index in [0, 1, -2, i64::MIN] {
            let mut f = shape();
            if let Inst::BuildSeq { tuple, .. } = &mut f.blocks[0].insts[1] {
                *tuple = false;
            }
            let ix = f.new_value();
            f.blocks[0].insts.push(Inst::Const {
                dst: ix,
                value: Const::Int(index),
            });
            f.blocks[0].insts.push(Inst::SetSubscript {
                container: ValueId(1),
                index: ix,
                // A valid index still cannot make a self-reference virtual.
                value: if index == 0 { ValueId(1) } else { ValueId(0) },
            });
            verify_func(&f).unwrap();
            let before = format!("{:?}", f.blocks);
            assert_eq!(run(&mut f), 0);
            assert_eq!(format!("{:?}", f.blocks), before);
        }
    }

    #[test]
    fn dynamic_list_write_and_escaping_mutation_remain_materialized() {
        for escape in [false, true] {
            let mut f = shape();
            if let Inst::BuildSeq { tuple, .. } = &mut f.blocks[0].insts[1] {
                *tuple = false;
            }
            let index = if escape {
                ValueId(2)
            } else {
                let ix = f.new_value();
                f.blocks[0].insts.push(Inst::LoadGlobal {
                    dst: ix,
                    name: "index".into(),
                });
                ix
            };
            f.blocks[0].insts.push(Inst::SetSubscript {
                container: ValueId(1),
                index,
                value: ValueId(0),
            });
            if escape {
                f.blocks[0].term = Terminator::Return(ValueId(1));
            }
            verify_func(&f).unwrap();
            let before = format!("{:?}", f.blocks);
            assert_eq!(run(&mut f), 0);
            assert_eq!(format!("{:?}", f.blocks), before);
        }
    }
}
