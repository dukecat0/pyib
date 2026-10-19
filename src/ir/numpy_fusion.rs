//! Eliminate an unobserved array temporary in `(array * float) + array`.
//! Only plain loads/constants may separate the operations. Calls, mutations,
//! handlers and externally used intermediate values keep eager evaluation.
use super::tags::Tag;
use super::types::{BinOp, Inst, ValueId};
use std::collections::HashMap;

#[derive(Clone, Copy, Debug)]
pub struct ScaleAdd {
    pub multiply_at: usize,
    pub array: ValueId,
    pub scale: ValueId,
    pub addend: ValueId,
    pub dst: ValueId,
}

pub fn plan(
    insts: &[Inst],
    tag: impl Fn(ValueId) -> Tag,
    external_uses: impl IntoIterator<Item = ValueId>,
) -> HashMap<usize, ScaleAdd> {
    if !insts.iter().any(|inst| {
        matches!(inst,
        Inst::Bin { op: BinOp::Mul, lhs, rhs, .. }
            if tag(*lhs) == Tag::Array && tag(*rhs) == Tag::Float)
    }) {
        return HashMap::new();
    }
    let mut reads = HashMap::<ValueId, usize>::new();
    for value in insts
        .iter()
        .flat_map(Inst::used_values)
        .chain(external_uses)
    {
        *reads.entry(value).or_default() += 1;
    }
    let mut result = HashMap::new();
    for (at, inst) in insts.iter().enumerate() {
        let Inst::Bin {
            dst: product,
            op: BinOp::Mul,
            lhs: array,
            rhs: scale,
            ..
        } = inst
        else {
            continue;
        };
        if reads.get(product) != Some(&1) || tag(*array) != Tag::Array || tag(*scale) != Tag::Float
        {
            continue;
        }
        for (next, inst) in insts.iter().enumerate().skip(at + 1) {
            match inst {
                Inst::Const { .. } | Inst::LoadLocal { .. } | Inst::LoadGlobal { .. } => {}
                Inst::Bin {
                    dst,
                    op: BinOp::Add,
                    lhs,
                    rhs,
                    ..
                } if lhs == product && tag(*rhs) == Tag::Array => {
                    result.insert(
                        next,
                        ScaleAdd {
                            multiply_at: at,
                            array: *array,
                            scale: *scale,
                            addend: *rhs,
                            dst: *dst,
                        },
                    );
                    break;
                }
                _ => break,
            }
        }
    }
    result
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ir::types::{Const, LocalId};

    fn expression() -> Vec<Inst> {
        vec![
            Inst::Const {
                dst: ValueId(1),
                value: Const::Float(2.0),
            },
            Inst::Bin {
                dst: ValueId(2),
                op: BinOp::Mul,
                lhs: ValueId(0),
                rhs: ValueId(1),
                offset: 0,
            },
            Inst::LoadGlobal {
                dst: ValueId(3),
                name: "b".into(),
            },
            Inst::Bin {
                dst: ValueId(4),
                op: BinOp::Add,
                lhs: ValueId(2),
                rhs: ValueId(3),
                offset: 2,
            },
        ]
    }

    fn tag(id: ValueId) -> Tag {
        if id == ValueId(1) {
            Tag::Float
        } else {
            Tag::Array
        }
    }

    #[test]
    fn unobserved_temporary_can_cross_plain_loads() {
        let plan = plan(&expression(), tag, [ValueId(4)]);
        assert_eq!(plan.len(), 1);
        assert_eq!(plan[&3].multiply_at, 1);
    }

    #[test]
    fn storing_the_intermediate_keeps_it_materialized() {
        let mut insts = expression();
        insts.insert(
            2,
            Inst::StoreLocal {
                local: LocalId(0),
                val: ValueId(2),
            },
        );
        assert!(plan(&insts, tag, []).is_empty());
    }

    #[test]
    fn any_mutation_ends_the_proof() {
        let mut insts = expression();
        insts.insert(
            2,
            Inst::StoreLocal {
                local: LocalId(0),
                val: ValueId(0),
            },
        );
        assert!(plan(&insts, tag, []).is_empty());
    }

    #[test]
    fn carried_intermediate_and_dynamic_factor_are_excluded() {
        assert!(plan(&expression(), tag, [ValueId(2)]).is_empty());
        assert!(plan(&expression(), |_| Tag::Top, []).is_empty());
    }
}
