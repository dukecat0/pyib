//! Reuse a successful dictionary read's entry for a later store in one block.
//!
//! Calls and mutations end the proof: deletion can move entries, and arbitrary
//! user code can mutate either the dictionary or its key. Programs with classes
//! are excluded because arithmetic and key equality can call user operators.
//! LLVM indices remain block-local; no identity claim crosses a CFG edge.

use std::collections::HashMap;

use super::types::{Inst, LocalId, ValueId};

/// Store instruction positions mapped to the subscript that found their entry.
pub fn plan(
    insts: &[Inst],
    is_dict: impl Fn(ValueId) -> bool,
    has_objects: bool,
) -> HashMap<usize, ValueId> {
    let mut stores = HashMap::new();
    if has_objects {
        return stores;
    }
    // Repeated loads of an unchanged local name the same runtime value, even
    // when the whole-function origin pass cannot settle a loop-carried local.
    let mut locals: HashMap<LocalId, ValueId> = HashMap::new();
    let mut aliases: HashMap<ValueId, ValueId> = HashMap::new();
    let mut read = None;
    for (at, inst) in insts.iter().enumerate() {
        let identity = |value| aliases.get(&value).copied().unwrap_or(value);
        match inst {
            Inst::LoadLocal { dst, local } => {
                let source = *locals.entry(*local).or_insert(*dst);
                aliases.insert(*dst, source);
            }
            Inst::StoreLocal { local, val } => {
                locals.insert(*local, identity(*val));
            }
            Inst::Const { .. } | Inst::LoadGlobal { .. } => {}
            Inst::Bin { .. } if super::effects::of(inst).mutate.is_empty() => {}
            Inst::Subscript {
                dst,
                container,
                index,
            } => {
                // A second lookup may call equality on another key. Keep only
                // its own result, rather than carrying an earlier entry over it.
                read = is_dict(*container).then(|| (identity(*container), identity(*index), *dst));
            }
            Inst::SetSubscript {
                container, index, ..
            } => {
                if let Some((dict, key, found)) = read {
                    if is_dict(*container)
                        && dict == identity(*container)
                        && key == identity(*index)
                    {
                        stores.insert(at, found);
                    }
                }
                read = None;
            }
            _ => {
                read = None;
                // A call can resume a closure, so do not carry local identities
                // through unknown effects either.
                locals.clear();
            }
        }
    }
    stores
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ir::types::{BinOp, Const};

    fn update(middle: Vec<Inst>, key: LocalId) -> Vec<Inst> {
        let mut insts = vec![
            Inst::LoadLocal {
                dst: ValueId(0),
                local: LocalId(0),
            },
            Inst::LoadLocal {
                dst: ValueId(1),
                local: LocalId(1),
            },
            Inst::Subscript {
                dst: ValueId(2),
                container: ValueId(0),
                index: ValueId(1),
            },
        ];
        insts.extend(middle);
        insts.extend([
            Inst::LoadLocal {
                dst: ValueId(5),
                local: LocalId(0),
            },
            Inst::LoadLocal {
                dst: ValueId(6),
                local: key,
            },
            Inst::SetSubscript {
                container: ValueId(5),
                index: ValueId(6),
                value: ValueId(2),
            },
        ]);
        insts
    }

    fn dictionaries(value: ValueId) -> bool {
        matches!(value.0, 0 | 5)
    }

    #[test]
    fn repeated_local_reads_reuse_the_entry_across_builtin_arithmetic() {
        let insts = update(
            vec![
                Inst::Const {
                    dst: ValueId(3),
                    value: Const::Int(1),
                },
                Inst::Bin {
                    dst: ValueId(4),
                    op: BinOp::Add,
                    lhs: ValueId(2),
                    rhs: ValueId(3),
                    offset: 0,
                },
            ],
            LocalId(1),
        );
        assert_eq!(
            plan(&insts, dictionaries, false),
            HashMap::from([(7, ValueId(2))])
        );
        assert!(plan(&insts, dictionaries, true).is_empty());
    }

    #[test]
    fn calls_and_container_mutations_end_the_proof() {
        for barrier in [
            Inst::CallStatic {
                dst: ValueId(3),
                func: "mutate".into(),
                args: vec![],
                kwnames: vec![],
            },
            Inst::SetSubscript {
                container: ValueId(0),
                index: ValueId(1),
                value: ValueId(2),
            },
        ] {
            let insts = update(vec![barrier], LocalId(1));
            assert!(!plan(&insts, dictionaries, false).contains_key(&(insts.len() - 1)));
        }
    }

    #[test]
    fn rebinding_keys_or_dictionaries_does_not_reuse_the_old_entry() {
        for local in [LocalId(0), LocalId(1)] {
            let insts = update(
                vec![
                    Inst::Const {
                        dst: ValueId(3),
                        value: Const::Int(42),
                    },
                    Inst::StoreLocal {
                        local,
                        val: ValueId(3),
                    },
                ],
                LocalId(1),
            );
            assert!(plan(&insts, dictionaries, false).is_empty());
        }
        assert!(plan(&update(vec![], LocalId(2)), dictionaries, false).is_empty());
        assert!(plan(&update(vec![], LocalId(1)), |_| false, false).is_empty());
    }
}
