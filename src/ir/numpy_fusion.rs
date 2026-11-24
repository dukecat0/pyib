//! Eliminate unobserved array temporaries:
//!
//! - `(array * float) + array` -- the scaled product is never materialized;
//! - `float(array[i])` / `int(array[i])` -- the NumPy scalar `array[i]` builds
//!   is never materialized; the element is read straight out of the buffer.
//!
//! Only plain loads/constants may separate the operations. Calls, mutations,
//! handlers and externally used intermediate values keep eager evaluation.
use super::tags::Tag;
use super::types::{BinOp, Builtin, Inst, ValueId};
use std::collections::HashMap;

/// `float(a[i])` or `int(a[i])` where `a[i]` is read by nothing else.
///
/// Unfused, the subscript allocates a 0-D NumPy scalar -- a table row, an
/// 8-byte buffer, collector debt -- and the conversion reads one double back
/// out of it, leaving the scalar for the collector. In an element loop over
/// logits that allocation is the whole cost. The fused form reads the element
/// with the same bounds check and the same conversion, and allocates nothing.
#[derive(Clone, Copy, Debug)]
pub struct ElementNumber {
    pub subscript_at: usize,
    pub array: ValueId,
    pub index: ValueId,
    pub dst: ValueId,
    pub want_int: bool,
}

/// Keyed by the conversion's position; `subscript_at` is skipped.
pub fn plan_elements(
    insts: &[Inst],
    tag: impl Fn(ValueId) -> Tag,
    external_uses: impl IntoIterator<Item = ValueId>,
) -> HashMap<usize, ElementNumber> {
    if !insts.iter().any(|inst| {
        matches!(inst, Inst::Subscript { container, index, .. }
            if tag(*container) == Tag::Array && tag(*index) == Tag::Int)
    }) {
        return HashMap::new();
    }
    let reads = read_counts(insts, external_uses);
    let mut result = HashMap::new();
    for (at, inst) in insts.iter().enumerate() {
        let Inst::Subscript { dst: element, container: array, index } = inst else {
            continue;
        };
        if reads.get(element) != Some(&1) || tag(*array) != Tag::Array || tag(*index) != Tag::Int {
            continue;
        }
        for (next, inst) in insts.iter().enumerate().skip(at + 1) {
            match inst {
                Inst::Const { .. } | Inst::LoadLocal { .. } | Inst::LoadGlobal { .. } => {}
                Inst::CallBuiltin { dst, builtin: builtin @ (Builtin::Float | Builtin::Int), args,
                                    key: None, reverse: None, sep: None, end: None }
                    if args.as_slice() == [*element] =>
                {
                    result.insert(next, ElementNumber {
                        subscript_at: at,
                        array: *array,
                        index: *index,
                        dst: *dst,
                        want_int: matches!(builtin, Builtin::Int),
                    });
                    break;
                }
                _ => break,
            }
        }
    }
    result
}

fn read_counts(
    insts: &[Inst],
    external_uses: impl IntoIterator<Item = ValueId>,
) -> HashMap<ValueId, usize> {
    let mut reads = HashMap::<ValueId, usize>::new();
    for value in insts.iter().flat_map(Inst::used_values).chain(external_uses) {
        *reads.entry(value).or_default() += 1;
    }
    reads
}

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
    let reads = read_counts(insts, external_uses);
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

    /// `float(a[i])`: v0 is the array, v1 the index, v2 the element.
    fn element(builtin: Builtin) -> Vec<Inst> {
        vec![
            Inst::Subscript { dst: ValueId(2), container: ValueId(0), index: ValueId(1) },
            Inst::CallBuiltin {
                dst: ValueId(3),
                builtin,
                args: vec![ValueId(2)],
                key: None,
                reverse: None,
                sep: None,
                end: None,
            },
        ]
    }

    fn element_tag(id: ValueId) -> Tag {
        match id.0 {
            0 => Tag::Array,
            1 => Tag::Int,
            _ => Tag::Top,
        }
    }

    #[test]
    fn converted_element_is_read_in_place() {
        let plan = plan_elements(&element(Builtin::Float), element_tag, [ValueId(3)]);
        assert_eq!(plan.len(), 1);
        assert_eq!(plan[&1].subscript_at, 0);
        assert!(!plan[&1].want_int);
        assert!(plan_elements(&element(Builtin::Int), element_tag, [])[&1].want_int);
    }

    #[test]
    fn observed_element_or_other_conversion_stays_a_scalar() {
        // The scalar itself escapes, so it has to exist.
        assert!(plan_elements(&element(Builtin::Float), element_tag, [ValueId(2)]).is_empty());
        // str(a[i]) prints NumPy's scalar text, not a Python float's.
        assert!(plan_elements(&element(Builtin::Str), element_tag, []).is_empty());
        // An untyped container may not be an array at all.
        assert!(plan_elements(&element(Builtin::Float), |_| Tag::Top, []).is_empty());
        // A non-integer index (a slice, a tuple) is not an element read.
        let float_index = |id: ValueId| if id.0 == 1 { Tag::Float } else { element_tag(id) };
        assert!(plan_elements(&element(Builtin::Float), float_index, []).is_empty());
    }

    #[test]
    fn intervening_call_ends_the_element_proof() {
        let mut insts = element(Builtin::Float);
        insts.insert(1, Inst::StoreLocal { local: LocalId(0), val: ValueId(0) });
        assert!(plan_elements(&insts, element_tag, []).is_empty());
    }
}
