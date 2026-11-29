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

/// Whether a `numpy` call always returns a newly allocated array or scalar
/// and keeps none of its arguments: the result is this frame's to free, and
/// handing an array to it lets nothing escape.
///
/// A whitelist, and conditional on the call's shape. Anything that can return
/// a view or one of its inputs -- `reshape`, `transpose`, `asarray` -- is
/// absent, and so is any call naming an output buffer, which NumPy returns:
/// `out=` by keyword, or the positional slot that means `out` (a unary
/// ufunc's second argument, a binary ufunc's or `matmul`'s third, a
/// reduction's fourth, a join's third). Everything absent keeps the
/// conservative contract.
pub fn numpy_fresh(member: &str, positional: usize, kwnames: &[String]) -> bool {
    if kwnames.iter().any(|name| name == "out") {
        return false;
    }
    let Some(name) = member.strip_prefix("numpy.") else {
        return false;
    };
    let limit = match name {
        "array" | "zeros" | "ones" | "arange" | "linspace" | "load" => usize::MAX,
        "negative" | "positive" | "absolute" | "abs" | "sqrt" | "exp" | "sin" | "cos" | "tan"
        | "log" | "log10" | "floor" | "ceil" | "square" | "isfinite" | "isnan" | "isinf"
        | "tanh" => 1,
        "add" | "subtract" | "multiply" | "divide" | "true_divide" | "floor_divide" | "power"
        | "equal" | "not_equal" | "less" | "less_equal" | "greater" | "greater_equal"
        | "maximum" | "minimum" | "remainder" | "mod" | "matmul" | "bitwise_and"
        | "bitwise_or" | "bitwise_xor" => 2,
        "logical_and" | "logical_or" | "logical_xor" => 2,
        "invert" | "bitwise_not" | "logical_not" => 1,
        "where" => 3,
        "tril" | "triu" | "argmax" | "argmin" => 2,
        "full" | "full_like" => 3,
        "zeros_like" | "ones_like" => 2,
        "argsort" => 3,
        "round" | "around" => 2,
        "var" | "std" => 1,
        // sum(a, axis, dtype, out) but max(a, axis, out).
        "sum" | "mean" => 3,
        "min" | "amin" | "max" | "amax" | "any" | "all" => 2,
        "concatenate" | "concat" | "stack" => 2,
        _ => return false,
    };
    positional <= limit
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
