//! Language effects and retained-reference contracts. Unknown calls fail closed.
use super::types::{Inst, ValueId};

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum ResultOwnership {
    Unknown,
    Fresh,
    Retains(Vec<usize>),
}

#[derive(Clone, Debug)]
pub struct CallContract {
    pub result: ResultOwnership,
    pub external: bool,
}

pub fn stdlib(name: &str) -> CallContract {
    let result = match name {
        "re.compile" => ResultOwnership::Retains(vec![0]),
        "re.search" | "re.match" | "re.fullmatch" => ResultOwnership::Retains(vec![0, 1]),
        // These materialize their output before returning; they keep no inputs.
        "re.findall" | "re.split" | "re.sub" | "re.subn" | "re.escape" => ResultOwnership::Fresh,
        _ => ResultOwnership::Unknown,
    };
    let external = matches!(result, ResultOwnership::Unknown);
    CallContract { result, external }
}

#[derive(Clone, Debug, Default)]
// Keep the full contract visible even before each descriptor has a production consumer.
pub struct Effects {
    pub may_raise: bool,
    #[cfg_attr(not(test), allow(dead_code))]
    pub may_trap: bool,
    #[cfg_attr(not(test), allow(dead_code))]
    pub user_code: bool,
    #[cfg_attr(not(test), allow(dead_code))]
    pub allocate: bool,
    #[cfg_attr(not(test), allow(dead_code))]
    pub collect: bool,
    pub mutate: Vec<ValueId>,
    #[cfg_attr(not(test), allow(dead_code))]
    pub unknown_mutation: bool,
}

pub fn of(inst: &Inst) -> Effects {
    use Inst::*;
    match inst {
        Const { value: super::types::Const::BigInt(_), .. } => Effects {
            may_trap: true, allocate: true, ..Effects::default()
        },
        Const { .. } | LoadLocal { .. } | StoreLocal { .. } | LoadGlobal { .. } => {
            Effects::default()
        }
        CheckBound { .. } => Effects {
            may_raise: true, may_trap: true, allocate: true, ..Effects::default()
        },
        Bin { lhs, op, .. } => Effects {
            may_raise: true,
            may_trap: true,
            user_code: true,
            allocate: true,
            mutate: if op.is_inplace() { vec![*lhs] } else { vec![] },
            unknown_mutation: true,
            ..Effects::default()
        },
        Cmp { .. } | GetAttr { .. } | SetAttr { .. } | Subscript { .. } | FormatValue { .. }
        | BuildMap { .. } | BuildConstKeyMap { .. } | BuildSet { .. }
        | SetAdd { .. } | SetUpdate { .. } => Effects {
            may_raise: true,
            may_trap: true,
            user_code: true,
            allocate: true,
            unknown_mutation: true,
            ..Effects::default()
        },
        CallStdlib { member, .. } => Effects {
            may_raise: true,
            may_trap: true,
            allocate: true,
            user_code: stdlib(member).external,
            unknown_mutation: stdlib(member).external,
            ..Effects::default()
        },
        SetSubscript { container, .. } => Effects {
            may_raise: true,
            may_trap: true,
            user_code: true,
            mutate: vec![*container],
            unknown_mutation: true,
            ..Effects::default()
        },
        CallStatic { .. }
        | CallMethod { .. }
        | CallSuper { .. }
        | CallValue { .. }
        | CallBuiltin { .. }
        | CallStar { .. }
        | Construct { .. }
        | Slice { .. } => Effects {
            may_raise: true,
            may_trap: true,
            user_code: true,
            allocate: true,
            unknown_mutation: true,
            ..Effects::default()
        },
        // These can terminate on an unsupported operation or resource failure,
        // but their current emitter does not produce a catchable exception.
        // Collection belongs to CFG safepoints, never to allocation alone.
        _ => Effects {
            may_trap: true,
            allocate: true,
            user_code: true,
            unknown_mutation: true,
            ..Effects::default()
        },
    }
}

#[cfg(test)]
mod tests {
    use super::super::types::{BinOp, Const};
    use super::*;
    #[test]
    fn materializing_a_bigint_constant_can_allocate() {
        let effects = of(&Inst::Const {
            dst: ValueId(0), value: Const::BigInt("9007199254740992".to_owned()),
        });
        assert!(effects.allocate && effects.may_trap);
        assert!(!effects.collect && !effects.user_code);
    }

    #[test]
    fn retained_references_and_mutation_are_explicit() {
        assert_eq!(
            stdlib("re.search").result,
            ResultOwnership::Retains(vec![0, 1])
        );
        assert!(stdlib("unknown.call").external);
        let op = Inst::Bin {
            dst: ValueId(2),
            lhs: ValueId(0),
            rhs: ValueId(1),
            op: BinOp::from_symbol("+=").unwrap(),
            offset: 0,
        };
        let effects = of(&op);
        assert!(effects.may_raise && effects.user_code && effects.unknown_mutation && !effects.collect);
        assert_eq!(effects.mutate, vec![ValueId(0)]);
        let constant = of(&Inst::Const {
            dst: ValueId(0),
            value: Const::Int(1),
        });
        assert!(!constant.may_raise && !constant.may_trap && !constant.allocate);
    }
}
