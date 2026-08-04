//! Tests over hand-built and lowered IR.
//!
//! None of these construct an LLVM context. That is the whole argument for the
//! IR existing: the same facts were previously only checkable by compiling a
//! program and diffing its stdout.

use super::lower::lower_unit;
use super::types::*;
use super::print::print_func;
use super::verify::verify_func;
use crate::compiler::testing::{function, instruction, offset_of};
use serde_json::json;
use std::collections::{HashMap, HashSet};

fn no_functions() -> HashSet<String> {
    HashSet::new()
}

/// No classes, for the units that construct nothing.
fn no_classes() -> HashSet<String> {
    HashSet::new()
}

/// Empty whole-program resolution: no imports, no modules, no builtin members.
/// A unit that names none of those resolves the same with it as without.
fn symbols() -> super::symbols::Symbols {
    super::symbols::Symbols::default()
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
    let func = lower_unit(&add_unit(), &no_functions(), &no_classes(), &symbols()).expect("should lower");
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
    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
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

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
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

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let predecessors = func.predecessors();
    assert!(
        predecessors[&BlockId(0)].contains(&BlockId(1)),
        "the loop header is reached from the back edge"
    );
}

/// `(a if c else b) + 1` — the shape block parameters exist for.
///
/// Both arms leave a value on the stack and the merge consumes it, so the
/// operand stack is *not* empty across those edges. Written out by hand because
/// no program in `tests/` reaches this yet: the constructs that usually produce
/// it (`for`, comprehensions) are still refused for opcodes rather than for
/// stack depth, so without this the mechanism would be untested.
fn conditional_expression_unit() -> crate::compiler::CodeUnit {
    function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(4))),
            instruction("LOAD_FAST").val(json!("a")),
            instruction("JUMP_FORWARD").val(json!(offset_of(5))),
            instruction("LOAD_FAST").val(json!("b")),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("BINARY_OP").repr("+"),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c", "a", "b"])
}

#[test]
fn a_value_live_across_a_merge_becomes_a_block_parameter() {
    let func = lower_unit(&conditional_expression_unit(), &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");

    assert_eq!(func.blocks.len(), 4, "entry, both arms, and the merge");
    assert!(
        func.block(BlockId(0)).params.is_empty(),
        "the entry takes nothing"
    );
    assert_eq!(
        func.block(BlockId(3)).params.len(),
        1,
        "the merge receives the arm's value"
    );

    // Both arms reach the merge, each passing its own value.
    let merge_param = func.block(BlockId(3)).params[0];
    for arm in [BlockId(1), BlockId(2)] {
        match &func.block(arm).term {
            Terminator::Jump { target, args } => {
                assert_eq!(*target, BlockId(3));
                assert_eq!(args.len(), 1, "bb{} passes one value", arm.0);
                assert_ne!(
                    args[0], merge_param,
                    "an edge passes its own value, not the parameter it binds"
                );
            }
            other => panic!("expected a jump from bb{}, got {other:?}", arm.0),
        }
    }
}

#[test]
fn the_printer_shows_parameters_and_edge_arguments() {
    let func = lower_unit(&conditional_expression_unit(), &no_functions(), &no_classes(), &symbols()).expect("should lower");
    let text = print_func(&func);
    assert!(
        text.contains("bb3(%"),
        "the merge declares its parameter, got:\n{text}"
    );
    assert!(
        text.contains("jump bb3(%"),
        "the edge carries an argument, got:\n{text}"
    );
    // A parameterless block still reads exactly as it did before.
    assert!(text.contains("bb0:"), "got:\n{text}");
}

#[test]
fn the_verifier_catches_an_edge_of_the_wrong_arity() {
    let mut func = lower_unit(&conditional_expression_unit(), &no_functions(), &no_classes(), &symbols()).expect("lowers");
    // Drop one arm's argument: the merge still declares a parameter, so the phi
    // it becomes would have no incoming value on this edge.
    if let Terminator::Jump { args, .. } = &mut func.block_mut(BlockId(1)).term {
        args.clear();
    }
    let error = verify_func(&func).expect_err("should reject");
    assert!(
        error.message.contains("passes 0 argument(s)"),
        "{error}"
    );
}

#[test]
fn the_verifier_rejects_parameters_on_the_entry_block() {
    // Nothing binds them: the entry is reached from the function, not an edge.
    let mut func = trivial_func();
    let stray = func.new_value();
    func.block_mut(BlockId(0)).params.push(stray);
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("entry block cannot take parameters"), "{error}");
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

    let func = lower_unit(&unit, &functions, &no_classes(), &symbols()).expect("should lower");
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

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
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
    let func = lower_unit(&unit, &functions, &no_classes(), &symbols()).expect("should lower");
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

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    assert_eq!(func.locals, vec!["x".to_owned()]);
}

#[test]
fn an_unknown_opcode_is_refused_by_name_and_offset() {
    // Deliberately an opcode that cannot ever be supported, rather than one
    // merely unsupported today. Written the other way round, this test named
    // whichever construct was next on the list and broke each time that
    // construct landed -- twice, for `GET_ITER` and then `BUILD_LIST`. What is
    // worth pinning is the refusal *machinery*: it names the thing and points
    // at it.
    let unit = function(
        "f",
        vec![
            instruction("NOT_A_REAL_OPCODE"),
            instruction("RETURN_VALUE"),
        ],
    );
    let error = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect_err("should refuse");
    assert!(
        error.message.contains("NOT_A_REAL_OPCODE"),
        "the refusal names the construct, got {error}"
    );
    assert_eq!(error.offset, Some(offset_of(0)));
}

#[test]
fn a_for_loop_carries_its_iterator_across_both_edges() {
    // The shape the `ForIter` terminator exists for. CPython leaves the iterator
    // on the stack either way -- `END_FOR` pops it on the exhausted path -- and
    // pushes the element on top of it on the other, so the two edges genuinely
    // differ in arity.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("xs")),
            instruction("GET_ITER"),
            instruction("FOR_ITER").val(json!(offset_of(5))),
            instruction("STORE_FAST").val(json!("i")),
            instruction("JUMP_BACKWARD").val(json!(offset_of(2))),
            instruction("END_FOR"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .with_params(&["xs"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");

    match &func.block(BlockId(1)).term {
        Terminator::ForIter {
            element,
            body,
            body_args,
            exit,
            exit_args,
            ..
        } => {
            assert_eq!(exit_args.len(), 1, "the iterator survives the exhausted edge");
            assert_eq!(body_args.len(), 1, "and the taken one");
            // The element is *not* an edge argument -- the step produces it --
            // so the body takes one parameter more than either edge supplies.
            let body_params = &func.block(*body).params;
            assert_eq!(body_params.len(), body_args.len() + 1);
            assert_eq!(
                body_params.last(),
                Some(element),
                "the element must be the parameter codegen will bind"
            );
            assert_eq!(func.block(*exit).params.len(), exit_args.len());
        }
        other => panic!("expected a ForIter, got {other:?}"),
    }
}

#[test]
fn the_verifier_catches_an_element_that_is_not_the_bodys_parameter() {
    // The mistake the rule exists for: minting the element separately leaves it
    // bound to nothing, and the loop variable reads a parameter no edge writes.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("xs")),
            instruction("GET_ITER"),
            instruction("FOR_ITER").val(json!(offset_of(5))),
            instruction("STORE_FAST").val(json!("i")),
            instruction("JUMP_BACKWARD").val(json!(offset_of(2))),
            instruction("END_FOR"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .with_params(&["xs"]);
    let mut func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("lowers");
    let stray = func.new_value();
    if let Terminator::ForIter { element, .. } = &mut func.block_mut(BlockId(1)).term {
        *element = stray;
    }
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("last parameter"), "{error}");
}

#[test]
fn a_generator_is_refused_before_any_lowering() {
    let mut unit = add_unit();
    unit.is_generator = true;
    let error = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect_err("should refuse");
    assert!(error.message.contains("generators"));
    assert_eq!(error.offset, None, "a whole-unit refusal has no offset");
}

// ----------------------------------------------------------- tag lattice

use super::tags::{
    infer_global_tags, infer_tags, infer_tags_full, infer_tags_with_globals, ParamTags, Tag,
};

/// The tag of the value a single-block function returns.
fn returned_tag(unit: &crate::compiler::CodeUnit) -> Tag {
    let func = lower_unit(unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let tags = infer_tags(&func);
    match func.block(BlockId(func.blocks.len() as u32 - 1)).term {
        Terminator::Return(value) => tags.tag(value),
        ref other => panic!("expected a return, got {other:?}"),
    }
}

/// `return <lhs> <op> <rhs>` over two constants.
fn binary_of(lhs: serde_json::Value, symbol: &str, rhs: serde_json::Value) -> Tag {
    returned_tag(&function(
        "f",
        vec![
            instruction("LOAD_CONST").val(lhs),
            instruction("LOAD_CONST").val(rhs),
            instruction("BINARY_OP").repr(symbol),
            instruction("RETURN_VALUE"),
        ],
    ))
}

#[test]
fn the_lattice_puts_int_and_float_under_number_but_not_bool() {
    assert_eq!(Tag::Int.join(Tag::Float), Tag::Number);
    assert_eq!(Tag::Int.join(Tag::Number), Tag::Number);
    assert_eq!(Tag::Int.join(Tag::Int), Tag::Int);
    assert_eq!(Tag::Bottom.join(Tag::Str), Tag::Str);
    assert_eq!(Tag::Str.join(Tag::Int), Tag::Top);

    // Bool keeps its own runtime tag, which is what prints `True` rather than
    // `1`; folding it into the numbers would lose that.
    assert_eq!(Tag::Bool.join(Tag::Int), Tag::Top);
    assert!(!Tag::Bool.is_number());
    assert!(Tag::Int.is_number() && Tag::Float.is_number() && Tag::Number.is_number());
}

#[test]
fn arithmetic_keeps_int_and_float_apart() {
    assert_eq!(binary_of(json!(1), "+", json!(2)), Tag::Int);
    assert_eq!(binary_of(json!(1), "*", json!(2)), Tag::Int);
    assert_eq!(binary_of(json!(1.5), "+", json!(2)), Tag::Number);
    // True division is float even when it divides evenly -- `4 / 2` is `2.0`.
    assert_eq!(binary_of(json!(4), "/", json!(2)), Tag::Float);
    // The one operator that is not arithmetic.
    assert_eq!(binary_of(json!("a"), "+", json!("b")), Tag::Str);
    assert_eq!(binary_of(json!("a"), "+", json!(1)), Tag::Top);
}

#[test]
fn a_comparison_is_a_bool_and_a_builtin_follows_its_rule() {
    let unit = function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!(1)),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("COMPARE_OP").repr("<"),
            instruction("RETURN_VALUE"),
        ],
    );
    assert_eq!(returned_tag(&unit), Tag::Bool);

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
    assert_eq!(returned_tag(&unit), Tag::Int, "len is always an int");
}

#[test]
fn a_local_carries_its_tag_and_a_reassignment_replaces_it() {
    // s = "hi"; s = 1; return s  -- the second store wins, rather than joining
    // with the first and widening to Top.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!("hi")),
            instruction("STORE_FAST").val(json!("s")),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("STORE_FAST").val(json!("s")),
            instruction("LOAD_FAST").val(json!("s")),
            instruction("RETURN_VALUE"),
        ],
    );
    assert_eq!(returned_tag(&unit), Tag::Int);
}

#[test]
fn a_local_written_differently_on_two_paths_widens_at_the_merge() {
    // if c: x = 1
    // else: x = "s"
    // return x
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(5))),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("STORE_FAST").val(json!("x")),
            instruction("JUMP_FORWARD").val(json!(offset_of(7))),
            instruction("LOAD_CONST").val(json!("s")),
            instruction("STORE_FAST").val(json!("x")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c"]);
    assert_eq!(returned_tag(&unit), Tag::Top);
}

#[test]
fn an_int_written_on_both_paths_survives_the_merge() {
    // The same shape, but agreeing -- this is the case the lattice exists to
    // keep, and the one a merge must not throw away.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(5))),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("STORE_FAST").val(json!("x")),
            instruction("JUMP_FORWARD").val(json!(offset_of(7))),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("STORE_FAST").val(json!("x")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c"]);
    assert_eq!(returned_tag(&unit), Tag::Int);

    // An int on one path and a float on the other is still numeric.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(5))),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("STORE_FAST").val(json!("x")),
            instruction("JUMP_FORWARD").val(json!(offset_of(7))),
            instruction("LOAD_CONST").val(json!(2.5)),
            instruction("STORE_FAST").val(json!("x")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c"]);
    assert_eq!(returned_tag(&unit), Tag::Number);
}

#[test]
fn a_block_parameter_takes_the_join_of_its_incoming_edges() {
    // `(a if c else b) + 1` with both arms constant, so the merge's parameter
    // is a real join of two edges rather than a single value passed through.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(4))),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("JUMP_FORWARD").val(json!(offset_of(5))),
            instruction("LOAD_CONST").val(json!(2.5)),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("BINARY_OP").repr("+"),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let tags = infer_tags(&func);

    // One arm is an int, the other a float, so the parameter is numeric but not
    // either -- and the addition that consumes it is numeric too.
    let merge = func.block(BlockId(3));
    assert_eq!(merge.params.len(), 1);
    assert_eq!(tags.tag(merge.params[0]), Tag::Number);
    match merge.term {
        Terminator::Return(value) => assert_eq!(tags.tag(value), Tag::Number),
        ref other => panic!("expected a return, got {other:?}"),
    }
}

#[test]
fn a_back_edge_widens_what_the_code_after_the_loop_sees() {
    // total = 0            <- an int before the loop
    // while c:
    //     total = total + 0.5   <- a float inside it
    // return total         <- so numeric, not int
    //
    // This is the case that actually needs a fixpoint. In one pass the exit
    // block is reached from the header while the header still believes `total`
    // is an int, and the back edge that widens it is processed afterwards -- so
    // a single-pass version answers `Int`, confidently and wrongly. Written this
    // way round on purpose: the obvious loop test, where the body agrees with
    // the initialiser, passes with one pass and proves nothing.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!(0)),
            instruction("STORE_FAST").val(json!("total")),
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(9))),
            instruction("LOAD_FAST").val(json!("total")),
            instruction("LOAD_CONST").val(json!(0.5)),
            instruction("BINARY_OP").repr("+"),
            instruction("STORE_FAST").val(json!("total")),
            instruction("JUMP_BACKWARD").val(json!(offset_of(2))),
            instruction("LOAD_FAST").val(json!("total")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c"]);
    assert_eq!(returned_tag(&unit), Tag::Number);
}

#[test]
fn a_loop_reaches_a_fixpoint_through_its_back_edge() {
    // total = 0; while c: total = total + 1; return total
    //
    // The accumulator's tag has to survive the back edge: on the first pass the
    // loop body reads a `total` written before the loop, and on the second it
    // reads one written by the body itself. A single pass would settle for
    // whichever it saw first.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!(0)),
            instruction("STORE_FAST").val(json!("total")),
            instruction("LOAD_FAST").val(json!("c")),
            instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(9))),
            instruction("LOAD_FAST").val(json!("total")),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("BINARY_OP").repr("+"),
            instruction("STORE_FAST").val(json!("total")),
            instruction("JUMP_BACKWARD").val(json!(offset_of(2))),
            instruction("LOAD_FAST").val(json!("total")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["c"]);
    assert_eq!(returned_tag(&unit), Tag::Int);
}

#[test]
fn construction_is_the_one_call_whose_result_type_is_known() {
    // `Point(1, 2).x` -- and the attribute is what the tag is *for*: it is the
    // only way a receiver gets confirmed as an instance rather than merely not
    // ruled out, since `self` arrives as a parameter and so as `Top`.
    let mut classes = HashSet::new();
    classes.insert("Point".to_owned());
    let unit = function(
        "f",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_GLOBAL").val(json!("Point")),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("CALL").count(2),
            instruction("LOAD_ATTR").val(json!("x")).count(0),
            instruction("RETURN_VALUE"),
        ],
    );

    let func = lower_unit(&unit, &no_functions(), &classes, &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("new Point(%0, %1)"), "got:\n{text}");

    let tags = infer_tags(&func);
    // The constructed value is an Object; the attribute read off it is not
    // claimed to be anything, because an attribute holds whatever was last
    // written to it from anywhere.
    // By variant rather than by index: `PUSH_NULL` and the load that resolves
    // the callee emit no instruction at all, so positions do not line up with
    // the bytecode.
    let block = func.block(BlockId(0));
    let constructed = block
        .insts
        .iter()
        .find_map(|inst| match inst {
            Inst::Construct { dst, .. } => Some(*dst),
            _ => None,
        })
        .expect("a construction");
    assert_eq!(tags.tag(constructed), Tag::Object);

    let (attr_dst, attr_obj) = block
        .insts
        .iter()
        .find_map(|inst| match inst {
            Inst::GetAttr { dst, obj, .. } => Some((*dst, *obj)),
            _ => None,
        })
        .expect("an attribute read");
    assert_eq!(attr_obj, constructed);
    assert_eq!(tags.tag(attr_obj), Tag::Object, "the receiver is confirmed");
    // An attribute holds whatever was last written to it, from anywhere.
    assert_eq!(tags.tag(attr_dst), Tag::Top);
}

#[test]
fn a_method_call_keeps_its_receiver_separate_from_its_arguments() {
    // Bit 0 on the oparg marks a method call, and the receiver sits *under* the
    // arguments on the operand stack. It comes out as its own field rather than
    // as `args[0]`, because the emitter prepends it as `self` itself.
    //
    // Whether the call is safe to emit is not decided here: pyib dispatches
    // methods by name, so `upper` on an unknown receiver could be a class method
    // or `str.upper`, and telling them apart needs the compiler's method tables.
    // That guard lives in `can_emit`, which is why this asserts shape only.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("p")),
            instruction("LOAD_ATTR").val(json!("shifted")).count(1),
            instruction("LOAD_CONST").val(json!(3)),
            instruction("CALL").count(1),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["p"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    match &func.block(BlockId(0)).insts[2] {
        Inst::CallMethod { obj, name, args, .. } => {
            assert_eq!(name, "shifted");
            assert_eq!(args.len(), 1, "the receiver is not one of the arguments");
            assert_ne!(*obj, args[0]);
        }
        other => panic!("expected a method call, got {other:?}"),
    }
    assert!(print_func(&func).contains(".shifted(%1)"));
}

#[test]
fn a_global_and_a_call_are_not_claimed_to_be_anything() {
    // Both are facts this pass cannot have: a global is shared between units,
    // and a call's return type is interprocedural.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_NAME").val(json!("LIMIT")),
            instruction("RETURN_VALUE"),
        ],
    );
    let mut module_body = unit.clone();
    module_body.is_module_body = true;
    assert_eq!(returned_tag(&module_body), Tag::Top);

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
    let func = lower_unit(&unit, &functions, &no_classes(), &symbols()).expect("should lower");
    let tags = infer_tags(&func);
    match func.block(BlockId(0)).term {
        Terminator::Return(value) => assert_eq!(tags.tag(value), Tag::Top),
        ref other => panic!("expected a return, got {other:?}"),
    }
}

/// A one-block function that stores `value` to module global `name`.
fn stores_global(fn_name: &str, name: &str, value: Const) -> Func {
    let mut func = Func::new(fn_name);
    let entry = func.new_block(0);
    let dst = func.new_value();
    func.block_mut(entry).insts.push(Inst::Const { dst, value });
    func.block_mut(entry).insts.push(Inst::StoreGlobal {
        name: name.to_owned(),
        val: dst,
    });
    func.block_mut(entry).term = Terminator::Return(dst);
    func
}

/// A one-block function that loads module global `name` and returns it, paired
/// with the value the load defines.
fn loads_global(fn_name: &str, name: &str) -> (Func, ValueId) {
    let mut func = Func::new(fn_name);
    let entry = func.new_block(0);
    let dst = func.new_value();
    func.block_mut(entry).insts.push(Inst::LoadGlobal {
        dst,
        name: name.to_owned(),
    });
    func.block_mut(entry).term = Terminator::Return(dst);
    (func, dst)
}

#[test]
fn a_global_settles_to_what_the_program_stores_to_it() {
    // One unit writes the global a string, another reads it. The reader alone
    // cannot know the type -- see `a_global_and_a_call_are_not_claimed_to_be
    // _anything` -- but the whole-program pass joins the store into it.
    let writer = stores_global("m", "greeting", Const::Str("hi".to_owned()));
    let (reader, loaded) = loads_global("f", "greeting");
    let globals = infer_global_tags(&[
        ("__main__".to_owned(), writer),
        ("__main__".to_owned(), reader.clone()),
    ]);
    assert_eq!(globals.get(&("__main__".to_owned(), "greeting".to_owned())), Some(&Tag::Str));

    let tags = infer_tags_with_globals(&reader, "__main__", &globals);
    assert_eq!(tags.tag(loaded), Tag::Str);
}

#[test]
fn a_global_written_two_types_widens_to_top() {
    // Conservative by construction: a name assigned a string in one place and an
    // int in another cannot be specialised, so the join must be `Top` and the
    // reader must get no fact it would be wrong to trust.
    let as_str = stores_global("m", "x", Const::Str("s".to_owned()));
    let as_int = stores_global("g", "x", Const::Int(1));
    let (reader, loaded) = loads_global("f", "x");
    let globals = infer_global_tags(&[
        ("__main__".to_owned(), as_str),
        ("__main__".to_owned(), as_int),
    ]);
    assert_eq!(globals.get(&("__main__".to_owned(), "x".to_owned())), Some(&Tag::Top));

    let tags = infer_tags_with_globals(&reader, "__main__", &globals);
    assert_eq!(tags.tag(loaded), Tag::Top);
}

#[test]
fn a_globals_type_does_not_leak_across_modules() {
    // The key is `(module, name)`, so `x` being a string in one module says
    // nothing about `x` in another -- reading the second still yields `Top`.
    let writer = stores_global("a", "x", Const::Str("s".to_owned()));
    let (reader, loaded) = loads_global("b", "x");
    let globals = infer_global_tags(&[
        ("mod_a".to_owned(), writer),
        ("mod_b".to_owned(), reader.clone()),
    ]);
    assert_eq!(globals.get(&("mod_a".to_owned(), "x".to_owned())), Some(&Tag::Str));
    assert_eq!(globals.get(&("mod_b".to_owned(), "x".to_owned())), None);

    let tags = infer_tags_with_globals(&reader, "mod_b", &globals);
    assert_eq!(tags.tag(loaded), Tag::Top);
}

/// A one-block function `def f(p): return p`, paired with the value the return
/// reads, so a test can seed `p`'s tag and see it reach a use.
fn returns_its_param(fn_name: &str, param: &str) -> (Func, ValueId) {
    let mut func = Func::new(fn_name);
    func.param_count = 1;
    func.local(param);
    let entry = func.new_block(0);
    let dst = func.new_value();
    func.block_mut(entry).insts.push(Inst::LoadLocal { dst, local: LocalId(0) });
    func.block_mut(entry).term = Terminator::Return(dst);
    (func, dst)
}

#[test]
fn a_parameter_takes_the_tag_its_callers_agree_on() {
    // With no call-site fact a parameter is `Top`; seeded with one, the tag
    // reaches every use of the parameter, which is what lets a receiver passed
    // in as an argument settle its method routing.
    let (func, returned) = returns_its_param("f", "p");

    let bare = infer_tags_full(&func, "__main__", &Default::default(), &ParamTags::new());
    assert_eq!(bare.tag(returned), Tag::Top);

    let mut params = ParamTags::new();
    params.insert(("f".to_owned(), 0), Tag::Str);
    let seeded = infer_tags_full(&func, "__main__", &Default::default(), &params);
    assert_eq!(seeded.tag(returned), Tag::Str);
}

// ------------------------------------------------------------- whole program

use super::program::{Lowered, Program};
use super::symbols::Symbols;

/// `Symbols` for a program whose only bindings are the named functions, none of
/// them imported, aliased or generators.
fn plain_symbols(functions: &[&str]) -> Symbols {
    let names: HashSet<String> = functions.iter().map(|name| (*name).to_owned()).collect();
    Symbols::new(
        HashMap::new(),
        names.clone(),
        HashSet::new(),
        HashSet::new(),
        HashSet::new(),
        names,
    )
}

/// `def run(): shout("hi")` and `def shout(text): return text`.
///
/// The smallest program where a parameter's tag is only knowable from another
/// unit -- which is why it takes a whole `Program` to see it.
fn caller_and_callee() -> Vec<crate::compiler::CodeUnit> {
    let caller = function(
        "__main__:run",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_GLOBAL").val(json!("shout")),
            instruction("LOAD_CONST").val(json!("hi")),
            instruction("CALL").count(1),
            instruction("RETURN_VALUE"),
        ],
    );
    let callee = function(
        "__main__:shout",
        vec![
            instruction("LOAD_FAST").val(json!("text")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["text"]);
    vec![caller, callee]
}

#[test]
fn a_parameter_tag_reaches_the_unit_that_reads_it() {
    // The whole reason `Program` exists. `shout`'s parameter is a string only
    // because of what `run` passes, so no per-unit pass can see it -- and a
    // consumer that ran the per-unit pass itself, seeding globals but not
    // parameters, reported `Top` here while codegen had already proved `Str`.
    // Now there is one answer, and this is it.
    let units = caller_and_callee();
    let program = Program::lower(&units, &plain_symbols(&["__main__:run", "__main__:shout"]));

    let func = program.func("__main__:shout").expect("should lower");
    let tags = program.tags("__main__:shout").expect("should be tagged");
    let Terminator::Return(returned) = func.blocks[0].term else {
        panic!("expected a return");
    };
    assert_eq!(tags.tag(returned), Tag::Str);
}

#[test]
fn a_hidden_caller_keeps_a_parameter_at_top() {
    // Joining over *visible* call sites only is how a parameter settles at all,
    // and it is sound only because a function some non-lowering unit can reach
    // is excluded. Here the module body refuses -- `MATCH_CLASS` is not lowered
    // -- and it names `shout`, so the string `run` passes must not be trusted.
    let mut units = caller_and_callee();
    let mut body = function(
        "__main__:<module>",
        vec![
            instruction("LOAD_NAME").val(json!("shout")),
            instruction("MATCH_CLASS"),
            instruction("RETURN_VALUE"),
        ],
    );
    body.is_module_body = true;
    units.push(body);

    let symbols = plain_symbols(&["__main__:run", "__main__:shout"]);
    let program = Program::lower(&units, &symbols);
    assert!(
        program.func("__main__:<module>").is_none(),
        "the module body must refuse, or it is not a hidden caller"
    );

    let func = program.func("__main__:shout").expect("should lower");
    let tags = program.tags("__main__:shout").expect("should be tagged");
    let Terminator::Return(returned) = func.blocks[0].term else {
        panic!("expected a return");
    };
    assert_eq!(tags.tag(returned), Tag::Top);
}

#[test]
fn no_unit_lowers_despite_its_blockers() {
    // `blockers` is a hand-maintained duplicate of the opcodes `lower_inst`
    // accepts, kept because it answers "every reason, not the first". The check
    // that it has not drifted used to be a comment printed into a report file;
    // it is a fact the `Program` holds now, so it can be asserted.
    let units = caller_and_callee();
    let program = Program::lower(&units, &plain_symbols(&["__main__:run", "__main__:shout"]));

    let drifted: Vec<&str> = program.scan_drift().map(|(name, _)| name).collect();
    assert!(drifted.is_empty(), "lowered despite blockers: {drifted:?}");
}

#[test]
fn a_refused_unit_reports_every_blocker_not_the_first() {
    let unit = function(
        "__main__:f",
        vec![
            instruction("MATCH_CLASS"),
            instruction("SETUP_WITH"),
            instruction("RETURN_VALUE"),
        ],
    );
    let program = Program::lower(&[unit], &plain_symbols(&[]));

    assert!(program.func("__main__:f").is_none());
    assert_eq!(program.lowered_count(), 0);
    let Some(Lowered::Refused { blockers, .. }) =
        program.units().map(|(_, lowered)| lowered).next()
    else {
        panic!("expected a refusal");
    };
    assert!(blockers.contains("opcode:MATCH_CLASS"), "{blockers:?}");
    assert!(blockers.contains("opcode:SETUP_WITH"), "{blockers:?}");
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
    func.block_mut(BlockId(0)).term = Terminator::Jump {
        target: BlockId(7),
        args: Vec::new(),
    };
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

#[test]
fn copy_and_swap_are_stack_shape_and_emit_nothing() {
    // `a, b = b, a` in miniature: two loads, a SWAP, two stores. In SSA a
    // value is immutable, so both opcodes only move ids around -- the emitter
    // has to move runtime slots because its stack is memory.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("a")),
            instruction("LOAD_FAST").val(json!("b")),
            instruction("SWAP").count(2),
            instruction("COPY").count(2),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["a", "b"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert_eq!(
        print_func(&func),
        "\
func f(a, b) {
  bb0:  ; offset 0
    %0 = load a
    %1 = load b
    return %1
}
"
    );
}

#[test]
fn unpack_sequence_becomes_one_subscript_per_target() {
    // Every index is a constant, which is the whole difference from UNPACK_EX,
    // so this needs no instruction of its own.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("pair")),
            instruction("UNPACK_SEQUENCE").count(2),
            instruction("STORE_FAST").val(json!("a")),
            instruction("STORE_FAST").val(json!("b")),
            instruction("LOAD_FAST").val(json!("a")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["pair"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    // Right to left, so the first element ends up on top and the STORE_FASTs
    // that follow bind in source order.
    assert!(text.contains("%1 = const 1"), "got {text}");
    assert!(text.contains("%2 = %0[%1]"), "got {text}");
    assert!(text.contains("%3 = const 0"), "got {text}");
    assert!(text.contains("%4 = %0[%3]"), "got {text}");
    assert!(text.contains("store a = %4"), "got {text}");
    assert!(text.contains("store b = %2"), "got {text}");
}

#[test]
fn an_import_consumes_its_constants_and_leaves_a_placeholder() {
    // `from m import f`: CPython pushes the level and the fromlist for
    // `IMPORT_NAME`, and `IMPORT_FROM` reads a member off the module *without*
    // consuming it -- the `POP_TOP` at the end of the statement does that. Get
    // either half wrong and every stack depth after the import is off by one.
    let unit = function(
        "m",
        vec![
            instruction("LOAD_CONST").val(json!(0)),
            instruction("LOAD_CONST").val(json!("f")),
            instruction("IMPORT_NAME").val(json!("m")),
            instruction("IMPORT_FROM").val(json!("f")),
            instruction("STORE_NAME").val(json!("f")),
            instruction("POP_TOP"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .as_module_body();

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("%2 = import m"), "got {text}");
    assert!(text.contains("%3 = import from f"), "got {text}");
    assert!(text.contains("store global f = %3"), "got {text}");
    assert!(func.is_module_body, "the alias rules turn on this");
}

#[test]
fn an_f_string_drops_its_format_spec_and_concatenates_the_rest() {
    // `f"n={x:>3}"`: a literal chunk, then the substitution, whose spec sits
    // *above* the value on the stack. Bit 2 of the oparg is what says so, and
    // leaving the spec on the stack would put it in the concatenation -- so the
    // check that matters is that `concat` has two parts and not three.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!("n=")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("LOAD_CONST").val(json!(">3")),
            instruction("FORMAT_VALUE").count(0x04),
            instruction("BUILD_STRING").count(2),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["x"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("%3 = format %1"), "got {text}");
    assert!(text.contains("%4 = concat %0, %3"), "got {text}");
}

#[test]
fn a_none_jump_builds_the_comparison_the_opcode_folded_in() {
    // CPython emits POP_JUMP_IF_NOT_NONE rather than IS_OP + a branch whenever
    // the operand is the literal None, so `if x is None` never reaches IS_OP.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST").val(json!("x")),
            instruction("POP_JUMP_IF_NOT_NONE").val(json!(offset_of(4))),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("RETURN_VALUE"),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["x"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("%1 = const None"), "got {text}");
    assert!(text.contains("%2 = %0 is not %1"), "got {text}");
    // The negation went into the comparison, so the branch takes the jump when
    // its condition holds -- unlike POP_JUMP_IF_FALSE, where the arms swap.
    match &func.block(BlockId(0)).term {
        Terminator::Branch { then_block, else_block, .. } => {
            assert_eq!(*then_block, BlockId(2), "not-None jumps away");
            assert_eq!(*else_block, BlockId(1), "None falls through");
        }
        other => panic!("expected a branch, got {other:?}"),
    }
}

#[test]
fn keyword_names_ride_the_call_rather_than_the_stack() {
    // KW_NAMES names the *trailing* arguments of the call that follows; which
    // parameter each fills is `bind_call_arguments`' answer, not the IR's.
    let mut functions = HashSet::new();
    functions.insert("g".to_owned());
    let unit = function(
        "f",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_GLOBAL").val(json!("g")),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("KW_NAMES").val(json!(["step"])),
            instruction("CALL").count(2),
            instruction("RETURN_VALUE"),
        ],
    );

    let func = lower_unit(&unit, &functions, &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(
        print_func(&func).contains("call g(%0, step=%1)"),
        "got {}",
        print_func(&func)
    );
}

#[test]
fn keyword_names_with_no_call_after_them_are_refused() {
    // They are not propagated along edges, because CPython puts the call
    // immediately after. If that ever stopped holding, the names would drift
    // onto some later call and bind the wrong argument -- so it refuses instead.
    let unit = function(
        "f",
        vec![
            instruction("KW_NAMES").val(json!(["step"])),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("RETURN_VALUE"),
        ],
    );

    let error = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect_err("should refuse");
    assert!(error.message.contains("KW_NAMES with no call"), "{error}");
}

#[test]
fn keywords_on_a_builtin_are_refused_rather_than_dropped() {
    // `print(x, sep="")`: the emitter refuses it too, and dropping the names
    // silently would print with the default separator.
    let unit = function(
        "f",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_GLOBAL").val(json!("print")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("LOAD_CONST").val(json!("")),
            instruction("KW_NAMES").val(json!(["sep"])),
            instruction("CALL").count(2),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["x"]);

    let error = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect_err("should refuse");
    assert!(error.message.contains("keyword arguments"), "{error}");
}

#[test]
fn a_module_member_resolves_through_the_registry() {
    // `os.path.join(a, b)`: the load of `os` leaves a marker, `path` chains a
    // second one, and only `join` resolves -- to a call, not to a value.
    let symbols = super::symbols::Symbols::default().with_modules(
        HashMap::from([("__main__:os".to_owned(), "os".to_owned())]),
        HashSet::from(["os".to_owned(), "os.path".to_owned()]),
        HashMap::from([(
            "os.path.join".to_owned(),
            super::symbols::MemberShape::Callable(Tag::Str),
        )]),
    );
    let unit = function(
        "m",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_NAME").val(json!("os")),
            instruction("LOAD_ATTR").val(json!("path")),
            instruction("LOAD_ATTR").val(json!("join")),
            instruction("LOAD_CONST").val(json!("a")),
            instruction("LOAD_CONST").val(json!("b")),
            instruction("CALL").count(2),
            instruction("RETURN_VALUE"),
        ],
    )
    .as_module_body();

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("stdlib os.path.join(%0, %1)"), "got {text}");
    // The registry's declared tag reaches the lattice without it knowing the
    // registry exists.
    let tags = infer_tags(&func);
    match func.block(BlockId(0)).term {
        Terminator::Return(value) => assert_eq!(tags.tag(value), Tag::Str),
        ref other => panic!("expected a return, got {other:?}"),
    }
}

#[test]
fn a_method_on_a_string_result_keeps_its_tag() {
    // `s.strip().upper()`. Without a result tag on the first call the second
    // sees an unknown receiver, and the unit falls back over a method the first
    // call already proved was a string's.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_CONST").val(json!(" hi ")),
            instruction("LOAD_ATTR").count(1).val(json!("strip")),
            instruction("CALL").count(0),
            instruction("LOAD_ATTR").count(1).val(json!("upper")),
            instruction("CALL").count(0),
            instruction("RETURN_VALUE"),
        ],
    );

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    let tags = infer_tags(&func);
    match func.block(BlockId(0)).term {
        Terminator::Return(value) => assert_eq!(tags.tag(value), Tag::Str),
        ref other => panic!("expected a return, got {other:?}"),
    }
}

#[test]
fn a_base_class_is_an_argument_rather_than_a_callee() {
    // `class B(A)`: between LOAD_BUILD_CLASS and its CALL a name is a base, not
    // something to call. Resolving it to a callee left the argument off the
    // stack and refused every subclassing program for "too few arguments".
    let classes = HashSet::from(["A".to_owned()]);
    let unit = function(
        "m",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_BUILD_CLASS"),
            instruction("LOAD_CONST").val(json!("<code B>")),
            instruction("MAKE_FUNCTION").count(0),
            instruction("LOAD_CONST").val(json!("B")),
            instruction("LOAD_NAME").val(json!("A")),
            instruction("CALL").count(3),
            instruction("STORE_NAME").val(json!("B")),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .as_module_body();

    lower_unit(&unit, &no_functions(), &classes, &symbols()).expect("should lower");
}

#[test]
fn a_global_with_the_null_bit_still_marks_its_call() {
    // `sep.join(parts)`: 3.12 folds the PUSH_NULL into LOAD_GLOBAL's bit 0 and
    // leaves the attribute load *without* the method bit. Dropping the marker
    // left the CALL with no callee at all.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_GLOBAL").count(1).val(json!("sep")),
            instruction("LOAD_ATTR").count(2).val(json!("join")),
            instruction("LOAD_FAST").val(json!("parts")),
            instruction("CALL").count(1),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["parts"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(print_func(&func).contains(".join("), "got {}", print_func(&func));
}

#[test]
fn a_global_fixpoint_does_not_poison_a_name_that_depends_on_another() {
    // `a = [1]` then `b = a[1:]`. On the first round `a` has no tag yet, and
    // answering `Top` for the slice would join `b` at `Top` -- a ceiling the
    // join never comes back down from, so `b.append(...)` could never route.
    let unit = function(
        "m",
        vec![
            instruction("LOAD_CONST").val(json!(1)),
            instruction("BUILD_LIST").count(1),
            instruction("STORE_NAME").val(json!("a")),
            instruction("LOAD_NAME").val(json!("a")),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("LOAD_CONST").val(serde_json::Value::Null),
            instruction("BINARY_SLICE"),
            instruction("STORE_NAME").val(json!("b")),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .as_module_body();

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    let globals = infer_global_tags(&[("__main__".to_owned(), func)]);
    assert_eq!(globals[&("__main__".to_owned(), "a".to_owned())], Tag::List);
    assert_eq!(
        globals[&("__main__".to_owned(), "b".to_owned())],
        Tag::List,
        "a slice of a list is a list, once the list is known"
    );
}
