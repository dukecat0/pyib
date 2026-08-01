//! Tests over hand-built and lowered IR.
//!
//! None of these construct an LLVM context. That is the whole argument for the
//! IR existing: the same facts were previously only checkable by compiling a
//! program and diffing its stdout.

use super::types::*;
use super::{lower_unit, print_func, verify_func};
use crate::compiler::testing::{function, instruction, offset_of};
use serde_json::json;
use std::collections::HashSet;

fn no_functions() -> HashSet<String> {
    HashSet::new()
}

/// `def f(): return 1 + 2`
fn add_unit() -> crate::compiler::CodeUnit {
    function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!(1)),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("BINARY_OP").repr("+"),
            instruction("RETURN_VALUE"),
        ],
    )
}

#[test]
fn straight_line_arithmetic_lowers_and_verifies() {
    let func = lower_unit(&add_unit(), &no_functions()).expect("should lower");
    verify_func(&func).expect("should verify");

    assert_eq!(
        print_func(&func),
        "\
func f() {
  bb0:  ; offset 0
    %0 = const 1
    %1 = const 2
    %2 = %0 + %1
    return %2
}
"
    );
}

#[test]
fn int_and_float_constants_stay_distinguishable() {
    // The runtime has one number type; the IR does not, and losing the
    // distinction here is what forced the specializer to recover it from the
    // bytecode later.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!(2)),
            instruction("LOAD_CONST").val(json!(2.0)),
            instruction("BINARY_OP").repr("+"),
            instruction("RETURN_VALUE"),
        ],
    );
    let func = lower_unit(&unit, &no_functions()).expect("should lower");
    let text = print_func(&func);
    assert!(text.contains("const 2\n"), "an int prints without a point");
    assert!(text.contains("const 2.0"), "a float keeps its point");
}

#[test]
fn a_branch_becomes_two_successors_and_a_merge() {
    // if c: x = 1
    // return x
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(4))),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("STORE_FAST").val(json!("x")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c"]);

    let func = lower_unit(&unit, &no_functions()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert_eq!(func.blocks.len(), 3, "entry, the taken arm, and the merge");

    // `POP_JUMP_IF_FALSE` jumps when false, so the *else* arm is the target and
    // the fallthrough is the body -- the IR has one branch shape and the arms
    // swap rather than the condition being negated.
    match &func.block(BlockId(0)).term {
        Terminator::Branch {
            then_block,
            else_block,
            ..
        } => {
            assert_eq!(*then_block, BlockId(1), "fallthrough runs the body");
            assert_eq!(*else_block, BlockId(2), "the jump skips it");
        }
        other => panic!("expected a branch, got {other:?}"),
    }

    let predecessors = func.predecessors();
    assert_eq!(
        predecessors[&BlockId(2)],
        vec![BlockId(0), BlockId(1)],
        "the merge is reached from the branch and from the body"
    );
}

#[test]
fn a_backward_jump_closes_a_loop() {
    // while c: pass
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(3))),
            instruction("JUMP_BACKWARD").val(json!(offset_of(0))),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .with_params(&["c"]);

    let func = lower_unit(&unit, &no_functions()).expect("should lower");
    verify_func(&func).expect("should verify");
    let predecessors = func.predecessors();
    assert!(
        predecessors[&BlockId(0)].contains(&BlockId(1)),
        "the loop header is reached from the back edge"
    );
}

#[test]
fn a_call_resolves_to_its_target() {
    // g(2)
    let mut functions = HashSet::new();
    functions.insert("g".to_owned());
    let unit = function(
        "f",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_GLOBAL").val(json!("g")),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("CALL").count(1),
            instruction("RETURN_VALUE"),
        ],
    );

    let func = lower_unit(&unit, &functions).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(
        print_func(&func).contains("call g(%0)"),
        "got {}",
        print_func(&func)
    );
}

#[test]
fn a_builtin_is_resolved_separately_from_a_user_function() {
    let unit = function(
        "f",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_GLOBAL").val(json!("len")),
            instruction("LOAD_FAST").val(json!("xs")),
            instruction("CALL").count(1),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["xs"]);

    let func = lower_unit(&unit, &no_functions()).expect("should lower");
    assert!(print_func(&func).contains("builtin len(%0)"));
}

#[test]
fn a_load_with_the_null_bit_does_not_stack_two_callees() {
    // 3.12 emits `LOAD_GLOBAL (NULL + g)` inside a function -- one instruction
    // doing what PUSH_NULL and a load do at module level. Treating the marker
    // and the resolved callee as two entries would leave one stranded, which is
    // what made an inner call pop the outer call's target in the emitter.
    let mut functions = HashSet::new();
    functions.insert("g".to_owned());
    let unit = function(
        "f",
        vec![
            instruction("LOAD_GLOBAL").val(json!("g")),
            instruction("CALL").count(0),
            instruction("RETURN_VALUE"),
        ],
    );
    let func = lower_unit(&unit, &functions).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(print_func(&func).contains("call g()"));
}

#[test]
fn locals_are_interned_so_repeated_names_share_a_slot() {
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("x")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("BINARY_OP").repr("+"),
            instruction("STORE_FAST").val(json!("x")),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .with_params(&["x"]);

    let func = lower_unit(&unit, &no_functions()).expect("should lower");
    assert_eq!(func.locals, vec!["x".to_owned()]);
}

#[test]
fn a_construct_outside_the_subset_is_refused_by_name() {
    // A `for` loop keeps its iterator on the stack across the back edge, which
    // is exactly what the no-block-parameters rule excludes.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("xs")),
            instruction("GET_ITER"),
            instruction("FOR_ITER").val(json!(offset_of(5))),
            instruction("STORE_FAST").val(json!("i")),
            instruction("JUMP_BACKWARD").val(json!(offset_of(2))),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .with_params(&["xs"]);

    let error = lower_unit(&unit, &no_functions()).expect_err("should refuse");
    assert!(
        error.message.contains("GET_ITER"),
        "the refusal names the construct, got {error}"
    );
    assert_eq!(error.offset, Some(offset_of(1)));
}

#[test]
fn a_generator_is_refused_before_any_lowering() {
    let mut unit = add_unit();
    unit.is_generator = true;
    let error = lower_unit(&unit, &no_functions()).expect_err("should refuse");
    assert!(error.message.contains("generators"));
    assert_eq!(error.offset, None, "a whole-unit refusal has no offset");
}

// ------------------------------------------------------------- verifier

/// A minimal well-formed function: `return 0`.
fn trivial_func() -> Func {
    let mut func = Func::new("t");
    let entry = func.new_block(0);
    let dst = func.new_value();
    func.block_mut(entry).insts.push(Inst::Const {
        dst,
        value: Const::Int(0),
    });
    func.block_mut(entry).term = Terminator::Return(dst);
    func
}

#[test]
fn the_verifier_accepts_a_well_formed_function() {
    verify_func(&trivial_func()).expect("should verify");
}

#[test]
fn the_verifier_catches_a_missing_terminator() {
    let mut func = trivial_func();
    func.block_mut(BlockId(0)).term = Terminator::Unset;
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("no terminator"), "{error}");
}

#[test]
fn the_verifier_catches_an_undefined_use() {
    let mut func = trivial_func();
    // A value that was never defined: the shape a renumbering bug leaves.
    func.block_mut(BlockId(0)).term = Terminator::Return(ValueId(99));
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("undefined"), "{error}");
}

#[test]
fn the_verifier_catches_a_branch_to_nowhere() {
    let mut func = trivial_func();
    func.block_mut(BlockId(0)).term = Terminator::Jump(BlockId(7));
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("branches to bb7"), "{error}");
}

#[test]
fn the_verifier_catches_a_value_defined_twice() {
    let mut func = trivial_func();
    let dst = ValueId(0);
    func.block_mut(BlockId(0)).insts.push(Inst::Const {
        dst,
        value: Const::Int(1),
    });
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("defined more than once"), "{error}");
}

#[test]
fn the_verifier_catches_a_local_out_of_range() {
    let mut func = trivial_func();
    func.block_mut(BlockId(0)).insts.push(Inst::StoreLocal {
        local: LocalId(3),
        val: ValueId(0),
    });
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("names local #3"), "{error}");
}
