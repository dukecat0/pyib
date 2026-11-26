//! Tests over hand-built and lowered IR.
//!
//! None of these construct an LLVM context. That is the whole argument for the
//! IR existing: the same facts were previously only checkable by compiling a
//! program and diffing its stdout.

use super::lower::{blockers, covering_entry, leaders, lower_unit};
use super::types::*;
use super::print::print_func;
use super::verify::verify_func;
use crate::compiler::testing::{function, instruction, offset_of};
use crate::python_bridge::ExceptionEntry;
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
fn bigint_constants_lower_exactly_nested_and_keep_small_float_bool_distinct() {
    let huge = "-12345678901234567890123456789012345678901234567890";
    let unit = function("f", vec![
        instruction("LOAD_CONST").val(json!([
            {"__pyib_bigint__": huge}, [9007199254740992u64, 18446744073709551615u64],
            9007199254740991i64, true, 9007199254740992.0, "12345678901234567890"
        ])), instruction("RETURN_VALUE"),
    ]);
    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("exact constants lower");
    verify_func(&func).unwrap();
    let expected = Const::Tuple(vec![Const::BigInt(huge.to_owned()),
        Const::Tuple(vec![Const::Int(9007199254740992), Const::BigInt("18446744073709551615".to_owned())]),
        Const::Int(9007199254740991), Const::Bool(true), Const::Float(9007199254740992.0),
        Const::Str("12345678901234567890".to_owned())]);
    assert!(func.blocks.iter().flat_map(|b| &b.insts).any(|i|
        matches!(i, Inst::Const { value, .. } if *value == expected)));
}

#[test]
fn malformed_bigint_markers_are_refused_by_lowering() {
    for value in [json!({"__pyib_bigint__": "-0"}), json!({"__pyib_bigint__": "9007199254740992", "extra": 1}),
        json!([0, [{"__pyib_bigint__": 9007199254740992u64}]]), json!({"__pyib_bigint__": "1e100"})] {
        let unit = function("f", vec![instruction("LOAD_CONST").val(value.clone()), instruction("RETURN_VALUE")]);
        assert!(lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).is_err(), "accepted {value}");
    }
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
            instruction("LOAD_GLOBAL").count(1).val(json!("g")),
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
fn a_yield_suspends_into_the_block_that_resumes() {
    // `yield 1` then `yield 2`: each suspension ends its block, and what
    // follows is where the next step resumes -- the same points the emitter's
    // entry switch dispatches on. The `None` a `send()` would deliver is
    // materialised by the resume block rather than carried by the edge, because
    // pyib does not model sending a value.
    //
    // The `RETURN_GENERATOR` prologue is dropped: building the generator
    // happens at the call site, and the entry switch resumes past it.
    let mut unit = function(
        "g",
        vec![
            instruction("RETURN_GENERATOR"),
            instruction("POP_TOP"),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("YIELD_VALUE"),
            instruction("POP_TOP"),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("YIELD_VALUE"),
            instruction("POP_TOP"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    );
    unit.is_generator = true;

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(func.is_generator, "degen reads this");
    let text = print_func(&func);
    assert!(text.contains("yield %0 -> bb1(%1)"), "got {text}");
    assert!(text.contains("yield %3 -> bb2(%4)"), "got {text}");
    assert!(!text.contains("makefunction"), "the prologue is dropped: {text}");
    // Three blocks, not one: a suspension is a terminator, so the resume point
    // is a block of its own.
    assert_eq!(func.blocks.len(), 3, "got {text}");
}

#[test]
fn yield_from_is_a_loop_whose_exhausted_edge_carries_the_result() {
    // 3.12 lowers `yield from x` to a two-instruction loop: `SEND` steps the
    // sub-iterator and either falls through to the `YIELD_VALUE` that re-yields
    // the item, or jumps to `END_SEND` carrying the sub-iterator's *result*. So
    // it is `ForIter` with both edges one deeper, and the result obeys the same
    // rule the element does: the step produces it, so no edge can carry it.
    let mut unit = function(
        "g",
        vec![
            instruction("RETURN_GENERATOR"),
            instruction("POP_TOP"),
            instruction("LOAD_FAST").val(json!("items")),
            instruction("GET_YIELD_FROM_ITER"),
            instruction("LOAD_CONST").val(serde_json::Value::Null),
            instruction("SEND").val(json!(offset_of(8))),
            instruction("YIELD_VALUE"),
            instruction("JUMP_BACKWARD").val(json!(offset_of(5))),
            instruction("END_SEND"),
            instruction("POP_TOP"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .with_params(&["items"]);
    unit.is_generator = true;

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("sendto "), "got {text}");
    let (exit, exhausted) = func
        .blocks
        .iter()
        .find_map(|block| match &block.term {
            Terminator::ForIter { exit, exhausted: Some(exhausted), .. } => {
                Some((*exit, *exhausted))
            }
            _ => None,
        })
        .unwrap_or_else(|| panic!("expected a delegating loop: {text}"));
    assert_eq!(
        func.block(exit).params.last(),
        Some(&exhausted),
        "the result is the exit's last parameter: {text}"
    );
}

#[test]
fn dead_code_traps_rather_than_lowering() {
    // A block nothing reaches is not lowered at all: its arithmetic on the
    // operand stack is fiction, and an edge out of it is an edge the verifier is
    // right to reject. `yield from` is what forced this -- the `JUMP_BACKWARD`
    // after its `CLEANUP_THROW` is a block of its own, unreachable, and jumping
    // into the middle of a live loop with an empty stack.
    let unit = function(
        "f",
        vec![
            instruction("RETURN_CONST").val(json!(1)),
            // Never reached, and not lowerable either -- which is the point:
            // dead code cannot refuse a unit it cannot affect.
            instruction("BINARY_OP").repr("@"),
            instruction("RETURN_VALUE"),
        ],
    );
    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(
        matches!(func.block(BlockId(1)).term, Terminator::Trap(_)),
        "got {}",
        print_func(&func)
    );
}

#[test]
fn a_generator_epilogue_converts_stopiteration_and_propagates_other_errors() {
    let mut unit = function(
        "g",
        vec![
            instruction("LOAD_ASSERTION_ERROR"),
            instruction("RAISE_VARARGS").count(1),
            instruction("CALL_INTRINSIC_1").repr("INTRINSIC_STOPITERATION_ERROR"),
            instruction("RERAISE"),
        ],
    );
    unit.is_generator = true;
    unit.exception_table.push(ExceptionEntry { start: 0, end: 4, target: 4, depth: 0, lasti: true });

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("RuntimeError") && text.contains("StopIteration"), "got {text}");
    assert!(text.contains("generator raised StopIteration"), "got {text}");
    assert_eq!(func.blocks.iter().filter(|block| block.term == Terminator::Propagate).count(), 2);
}

// ----------------------------------------------------------------- degen

use super::degen::degen;

/// `def g(): yield 1; yield 2` -- two suspensions, nothing crossing either.
fn two_yield_generator() -> crate::compiler::CodeUnit {
    let mut unit = function(
        "g",
        vec![
            instruction("RETURN_GENERATOR"),
            instruction("POP_TOP"),
            instruction("LOAD_CONST").val(json!(1)),
            instruction("YIELD_VALUE"),
            instruction("POP_TOP"),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("YIELD_VALUE"),
            instruction("POP_TOP"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    );
    unit.is_generator = true;
    unit
}

/// `def g(items): for v in items: yield v` -- the shape that spills, because
/// the loop's iterator is on the operand stack across the suspension.
fn yielding_loop_generator() -> crate::compiler::CodeUnit {
    let mut unit = function(
        "g",
        vec![
            instruction("RETURN_GENERATOR"),
            instruction("POP_TOP"),
            instruction("LOAD_FAST").val(json!("items")),
            instruction("GET_ITER"),
            instruction("FOR_ITER").val(json!(offset_of(10))),
            instruction("STORE_FAST").val(json!("v")),
            instruction("LOAD_FAST").val(json!("v")),
            instruction("YIELD_VALUE"),
            instruction("POP_TOP"),
            instruction("JUMP_BACKWARD").val(json!(offset_of(4))),
            instruction("END_FOR"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .with_params(&["items"]);
    unit.is_generator = true;
    unit
}

fn degenerated(unit: &crate::compiler::CodeUnit) -> (Func, super::degen::Degen) {
    let mut func = lower_unit(unit, &no_functions(), &no_classes(), &symbols()).expect("lowers");
    verify_func(&func).expect("should verify before degen");
    let info = degen(&mut func).expect("should degen");
    // The second verify is the point of the pass having one: it empties
    // parameter lists and renames uses, which is exactly what the arity rule
    // exists to catch.
    verify_func(&func).expect("should verify after degen");
    (func, info)
}

#[test]
fn degen_numbers_the_resume_points_from_the_entry_block() {
    // Resume 0 is where a generator nothing has stepped starts, because that is
    // the state `emit_make_generator` writes into the frame. The rest follow the
    // suspensions in block order.
    let (func, info) = degenerated(&two_yield_generator());
    assert_eq!(info.resume_blocks, vec![BlockId(0), BlockId(1), BlockId(2)]);
    let text = print_func(&func);
    assert!(!text.contains("yield "), "degen erases every yield: {text}");
    assert!(text.contains("suspend %0 -> bb1"), "got {text}");
    assert!(text.contains("suspend %3 -> bb2"), "got {text}");
}

#[test]
fn a_dead_value_on_the_resume_edge_costs_no_frame_slot() {
    // The `None` a `send()` would deliver is on every resume edge, and read by
    // nothing: CPython's `POP_TOP` discarded it and the pop is gone by the time
    // the IR exists. Spilling it anyway would cost a frame slot per suspension
    // in every generator there is.
    let (func, _) = degenerated(&two_yield_generator());
    assert!(
        !func.locals.iter().any(|name| name.starts_with("$spill")),
        "nothing here has to survive: {:?}",
        func.locals
    );
}

#[test]
fn a_value_that_crosses_a_suspension_becomes_a_local() {
    // The loop's iterator is on the operand stack when the body yields, so it
    // arrives at the resume block as a parameter -- and a parameter is a phi
    // incoming from a block that *returned*. It has to travel through the frame
    // instead, which for a generator means an ordinary local.
    let (func, _) = degenerated(&yielding_loop_generator());
    let text = print_func(&func);
    assert!(text.contains("store $spill0 = "), "got {text}");
    assert!(text.contains("= load $spill0"), "got {text}");
    // And the resume block takes nothing, which is what makes `Suspend` a
    // terminator codegen can emit without wiring a phi it cannot reach.
    for block in &func.blocks {
        if let Terminator::Suspend { resume, .. } = block.term {
            assert!(
                func.block(resume).params.is_empty(),
                "bb{} still takes parameters: {text}",
                resume.0
            );
        }
    }
}

#[test]
fn every_loop_in_a_generator_gets_frame_backed_iterator_slots() {
    // An alloca is fresh on every resume, so a loop spanning a `yield` would
    // start over -- silently, with the right exit code. Three locals per
    // iterator is what codegen puts its current/end/step in instead.
    let (func, info) = degenerated(&yielding_loop_generator());
    assert_eq!(info.iter_locals.len(), 1, "one loop, one set of slots");
    let slots = info.iter_locals.values().next().expect("one iterator");
    let names: Vec<&str> = slots.iter().map(|local| func.local_name(*local)).collect();
    assert_eq!(names, vec!["$iter0.current", "$iter0.end", "$iter0.step"]);
}

#[test]
fn degen_refuses_a_resume_block_reached_any_other_way() {
    // The reloads go in at the top of the resume block, so every way in has to
    // have stored the spills first. An ordinary jump into one would arrive with
    // the locals holding whatever the last suspension left.
    let mut func = lower_unit(
        &two_yield_generator(),
        &no_functions(),
        &no_classes(),
        &symbols(),
    )
    .expect("lowers");
    let stray = func.block(BlockId(1)).params.clone();
    func.block_mut(BlockId(2)).term = Terminator::Jump {
        target: BlockId(1),
        args: stray,
    };
    let error = degen(&mut func).expect_err("should refuse");
    assert!(error.message.contains("reaches resume block bb1"), "{error}");
}

/// `for v in gen(): pass` at module level, with `gen` a generator function.
fn loop_over_a_generator() -> (crate::compiler::CodeUnit, HashSet<String>, super::symbols::Symbols)
{
    let unit = function(
        "m",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_NAME").val(json!("gen")),
            instruction("CALL").count(0),
            instruction("GET_ITER"),
            instruction("FOR_ITER").val(json!(offset_of(7))),
            instruction("STORE_NAME").val(json!("v")),
            instruction("JUMP_BACKWARD").val(json!(offset_of(4))),
            instruction("END_FOR"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .as_module_body();
    let functions: HashSet<String> = ["gen".to_owned()].into_iter().collect();
    let symbols = super::symbols::Symbols::new(
        HashMap::new(),
        ["__main__:gen".to_owned()].into_iter().collect(),
        HashSet::new(),
        HashSet::new(),
        ["__main__:gen".to_owned()].into_iter().collect(),
        ["__main__:gen".to_owned()].into_iter().collect(),
    );
    (unit, functions, symbols)
}

#[test]
fn an_iterator_over_a_generator_is_the_generator() {
    // `iter(g) is g`, and the tag has to say so. Every loop reads its iterator
    // back from a block parameter, so a tag dropped at `GetIter` is a tag the
    // loop never sees -- and the loop would count a generator id as a list id.
    let (unit, functions, symbols) = loop_over_a_generator();
    let func = lower_unit(&unit, &functions, &no_classes(), &symbols).expect("lowers");
    let tags = infer_tags(&func);
    let iterator = match func.block(BlockId(0)).insts.last() {
        Some(Inst::GetIter { dst, .. }) => *dst,
        other => panic!("expected a getiter, got {other:?}"),
    };
    assert_eq!(tags.tag(iterator), Tag::Generator);
}

#[test]
fn a_loop_the_lattice_proves_is_a_generator_gets_the_second_shape() {
    // Which loop a `for` is cannot be read off the bytecode: `FOR_ITER` is the
    // same opcode either way, and the answer is a fact about the iterable. So
    // the lowerer emits the counted shape and `drive` rewrites what the tags
    // settle.
    let (unit, functions, symbols) = loop_over_a_generator();
    let mut func = lower_unit(&unit, &functions, &no_classes(), &symbols).expect("lowers");
    assert!(
        matches!(func.block(BlockId(1)).term, Terminator::ForIter { .. }),
        "the lowerer emits one shape: {}",
        print_func(&func)
    );

    let tags = infer_tags(&func);
    assert_eq!(super::degen::drive(&mut func, &tags), 1);
    verify_func(&func).expect("should verify after drive");
    assert!(
        print_func(&func).contains("stepgen "),
        "got {}",
        print_func(&func)
    );
}

#[test]
fn a_loop_over_anything_else_stays_counted() {
    // The rewrite is not "this program has generators": a loop over a provable
    // list in a program that defines one elsewhere is a counted loop like any
    // other, and counting it is the whole point of having tags.
    let unit = function(
        "f",
        vec![
            instruction("BUILD_LIST").count(0),
            instruction("GET_ITER"),
            instruction("FOR_ITER").val(json!(offset_of(5))),
            instruction("STORE_FAST").val(json!("i")),
            instruction("JUMP_BACKWARD").val(json!(offset_of(2))),
            instruction("END_FOR"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    );
    let mut func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("lowers");
    let tags = infer_tags(&func);
    assert_eq!(super::degen::drive(&mut func, &tags), 0);
}

#[test]
fn degen_leaves_everything_that_is_not_a_generator_alone() {
    let mut func = lower_unit(&add_unit(), &no_functions(), &no_classes(), &symbols())
        .expect("lowers");
    let before = func.clone();
    let error = degen(&mut func).expect_err("should refuse");
    assert!(error.message.contains("not a generator"), "{error}");
    assert_eq!(func, before, "a refusal must not have edited anything");
}

// ----------------------------------------------------------- tag lattice

use super::tags::{
    infer_global_tags, infer_tags, infer_tags_full, infer_tags_with_globals, ParamTags,
    ReturnTags, Tag,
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
fn an_exception_keeps_its_own_tag_through_a_handler() {
    // The point of `Tag::Exception`: what `catch` binds is provably an
    // exception, so `e.args` reaches the exception tables and `str(e)` the
    // renderer -- and without it every handler body falls back to a runtime
    // dispatch over a receiver the compiler had already proved.
    let mut func = Func::new("t");
    let entry = func.new_block(0);
    let handler = func.new_block(10);

    let called = func.new_value();
    func.block_mut(entry).insts.push(Inst::CallStatic {
        dst: called,
        func: "f".to_owned(),
        args: Vec::new(),
        kwnames: Vec::new(),
    });
    func.block_mut(entry).term = Terminator::Return(called);
    func.block_mut(entry).handler = Some(Handler {
        block: handler,
        args: Vec::new(),
    });

    let caught = func.new_value();
    let cls = func.new_value();
    let matched = func.new_value();
    let args = func.new_value();
    func.block_mut(handler).insts.push(Inst::Catch { dst: caught });
    func.block_mut(handler).insts.push(Inst::ExcClass {
        dst: cls,
        name: "ValueError".to_owned(),
    });
    func.block_mut(handler).insts.push(Inst::ExcMatches {
        dst: matched,
        exc: caught,
        cls,
    });
    func.block_mut(handler).insts.push(Inst::GetAttr {
        dst: args,
        obj: caught,
        name: "args".to_owned(),
    });
    func.block_mut(handler).term = Terminator::Return(args);
    verify_func(&func).expect("should verify");

    let tags = infer_tags(&func);
    assert_eq!(tags.tag(caught), Tag::Exception);
    assert_eq!(tags.tag(cls), Tag::ExcClass);
    assert_eq!(tags.tag(matched), Tag::Bool);
    // The args tuple is built when the instance is, so this one attribute is
    // known where no other attribute is.
    assert_eq!(tags.tag(args), Tag::Tuple);

    // An instance and a class are not interchangeable anywhere they are used,
    // and neither is an object: an exception has no attribute slots.
    assert_eq!(Tag::Exception.join(Tag::ExcClass), Tag::Top);
    assert_eq!(Tag::Exception.join(Tag::Object), Tag::Top);
    assert!(!Tag::Exception.could_be_object());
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
    // An int of either representation: two small operands can promote.
    assert_eq!(binary_of(json!(1), "+", json!(2)), Tag::Integer);
    assert_eq!(binary_of(json!(1), "*", json!(2)), Tag::Integer);
    assert_eq!(binary_of(json!(1.5), "+", json!(2)), Tag::Number);
    // True division is float even when it divides evenly -- `4 / 2` is `2.0`.
    assert_eq!(binary_of(json!(4), "/", json!(2)), Tag::Float);
    // The one operator that is not arithmetic.
    assert_eq!(binary_of(json!("a"), "+", json!("b")), Tag::Str);
    assert_eq!(binary_of(json!("a"), "+", json!(1)), Tag::Top);
}

#[test]
fn promoting_integer_arithmetic_never_proves_a_machine_numeric_payload() {
    use super::tags::binary_tag;
    // Joining the two integer representations is an `Integer`, which is
    // neither a number (no raw payload proof) nor anything else.
    assert_eq!(Tag::BigInt.join(Tag::Int), Tag::Integer);
    assert_eq!(Tag::Integer.join(Tag::Int), Tag::Integer);
    assert_eq!(Tag::Integer.join(Tag::BigInt), Tag::Integer);
    assert_eq!(Tag::Integer.join(Tag::Float), Tag::Top);
    assert_eq!(Tag::Integer.join(Tag::Number), Tag::Top);
    assert_eq!(Tag::Integer.join(Tag::Bool), Tag::Top);
    assert!(!Tag::Integer.is_number());
    assert!(!Tag::Integer.could_be_object());
    assert_eq!(Tag::BigInt.join(Tag::Float), Tag::Top);
    assert_eq!(Tag::BigInt.join(Tag::Number), Tag::Top);
    assert_eq!(Tag::BigInt.join(Tag::BigInt), Tag::BigInt);
    assert!(!Tag::BigInt.is_number());
    assert!(!Tag::BigInt.could_be_object());
    for op in [BinOp::Add, BinOp::Sub, BinOp::Mul, BinOp::FloorDiv, BinOp::Mod,
               BinOp::InPlace("+="), BinOp::InPlace("-="), BinOp::InPlace("*="),
               BinOp::InPlace("//="), BinOp::InPlace("%=")] {
        for lhs in [Tag::Int, Tag::Bool, Tag::BigInt, Tag::Integer, Tag::Number] {
            for rhs in [Tag::Int, Tag::Bool, Tag::BigInt, Tag::Integer, Tag::Number] {
                let result = binary_tag(op, lhs, rhs);
                // Never a raw machine payload, whatever the operands.
                assert!(!result.is_number(), "{lhs:?} {op:?} {rhs:?} gave {result:?}");
                let expected = if lhs == Tag::Number || rhs == Tag::Number {
                    Tag::Top
                } else {
                    Tag::Integer
                };
                assert_eq!(result, expected, "{lhs:?} {op:?} {rhs:?}");
            }
        }
    }
    // Existing numeric and nonnumeric shape proofs remain unchanged.
    // Floor division can promote too (including i64::MIN // -1).
    assert_eq!(binary_tag(BinOp::FloorDiv, Tag::Int, Tag::Int), Tag::Integer);
    assert_eq!(binary_tag(BinOp::TrueDiv, Tag::Int, Tag::Int), Tag::Float);
    assert_eq!(binary_tag(BinOp::Mul, Tag::Float, Tag::Float), Tag::Number);
    assert_eq!(binary_tag(BinOp::Mul, Tag::List, Tag::Int), Tag::List);
    assert_eq!(binary_tag(BinOp::Add, Tag::Tuple, Tag::Tuple), Tag::Tuple);
    assert_eq!(binary_tag(BinOp::Sub, Tag::Set, Tag::Set), Tag::Set);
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
    // either. Addition may promote when that parameter is an int; its result
    // must not inherit the raw-payload proof.
    let merge = func.block(BlockId(3));
    assert_eq!(merge.params.len(), 1);
    assert_eq!(tags.tag(merge.params[0]), Tag::Number);
    match merge.term {
        Terminator::Return(value) => assert_eq!(tags.tag(value), Tag::Top),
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
    // The accumulator's promoting result has to survive the back edge: the
    // small initializer cannot prove that repeated addition stays small, so
    // the fixpoint settles on an int of either representation, not `Int`.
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
    assert_eq!(returned_tag(&unit), Tag::Integer);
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
            instruction("LOAD_GLOBAL").count(1).val(json!("g")),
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
    let (globals, _) = infer_global_tags(
        &[
            ("__main__".to_owned(), writer),
            ("__main__".to_owned(), reader.clone()),
        ],
        &ReturnTags::new(),
    );
    assert_eq!(globals.get(&("__main__".to_owned(), "greeting".to_owned())), Some(&Tag::Str));

    let tags = infer_tags_with_globals(&reader, "__main__", &globals, &Default::default());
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
    let (globals, _) = infer_global_tags(
        &[
            ("__main__".to_owned(), as_str),
            ("__main__".to_owned(), as_int),
        ],
        &ReturnTags::new(),
    );
    assert_eq!(globals.get(&("__main__".to_owned(), "x".to_owned())), Some(&Tag::Top));

    let tags = infer_tags_with_globals(&reader, "__main__", &globals, &Default::default());
    assert_eq!(tags.tag(loaded), Tag::Top);
}

#[test]
fn a_globals_type_does_not_leak_across_modules() {
    // The key is `(module, name)`, so `x` being a string in one module says
    // nothing about `x` in another -- reading the second still yields `Top`.
    let writer = stores_global("a", "x", Const::Str("s".to_owned()));
    let (reader, loaded) = loads_global("b", "x");
    let (globals, _) = infer_global_tags(
        &[("mod_a".to_owned(), writer), ("mod_b".to_owned(), reader.clone())],
        &ReturnTags::new(),
    );
    assert_eq!(globals.get(&("mod_a".to_owned(), "x".to_owned())), Some(&Tag::Str));
    assert_eq!(globals.get(&("mod_b".to_owned(), "x".to_owned())), None);

    let tags = infer_tags_with_globals(&reader, "mod_b", &globals, &Default::default());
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

    let bare = infer_tags_full(
        &func,
        "__main__",
        &Default::default(),
        &Default::default(),
        &ParamTags::new(),
        &ReturnTags::new(),
    );
    assert_eq!(bare.tag(returned), Tag::Top);

    let mut params = ParamTags::new();
    params.insert(("f".to_owned(), 0), Tag::Str);
    let seeded = infer_tags_full(
        &func,
        "__main__",
        &Default::default(),
        &Default::default(),
        &params,
        &ReturnTags::new(),
    );
    assert_eq!(seeded.tag(returned), Tag::Str);
}

#[test]
fn star_unpacking_is_subscripts_and_a_slice() {
    // `head, *middle, tail = xs`. The star's bounds depend on the length, so
    // `len` becomes an ordinary value and the arithmetic ordinary instructions
    // -- no instruction of its own, the same way `UNPACK_SEQUENCE` needs none.
    let unit = function(
        "m",
        vec![
            instruction("LOAD_NAME").val(json!("xs")),
            // one before the star, one after: 1 | (1 << 8)
            instruction("UNPACK_EX").count(1 + (1 << 8)),
            instruction("STORE_NAME").val(json!("head")),
            instruction("STORE_NAME").val(json!("middle")),
            instruction("STORE_NAME").val(json!("tail")),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .as_module_body();

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("builtin len("), "the tail is found from the length: {text}");
    assert!(text.contains(" - "), "and `len - after` is a subtraction: {text}");
    // The star is a slice, then copied: a star target is a list even when what
    // it unpacked was a tuple.
    assert!(text.contains("builtin list("), "got {text}");
}

#[test]
fn one_table_answers_what_a_builtin_has() {
    use super::builtins;

    // The result tags the lattice used to carry itself.
    assert_eq!(builtins::method_of(Tag::Str, "upper").map(|m| m.returns), Some(Tag::Str));
    assert_eq!(builtins::method_of(Tag::Str, "split").map(|m| m.returns), Some(Tag::List));
    assert_eq!(builtins::method_of(Tag::Dict, "keys").map(|m| m.returns), Some(Tag::List));
    assert_eq!(builtins::method_of(Tag::Path, "open").map(|m| m.returns), Some(Tag::File));
    assert_eq!(builtins::method_of(Tag::File, "read").map(|m| m.returns), Some(Tag::Str));
    assert!(builtins::method_of(Tag::Str, "mkdir").is_none());

    // A tuple shares list's storage and its two counting methods.
    assert_eq!(builtins::method_of(Tag::Tuple, "count").map(|m| m.returns), Some(Tag::Number));
    assert_eq!(builtins::method_of(Tag::Tuple, "index").map(|m| m.returns), Some(Tag::Number));
    for name in ["append", "extend", "clear", "pop", "sort", "reverse", "insert", "remove"] {
        assert!(builtins::method_of(Tag::Tuple, name).is_none(), "tuple claimed {name}");
        assert!(builtins::method_of(Tag::List, name).is_some(), "list lost {name}");
    }

    // Attributes, including the chaining one.
    assert_eq!(builtins::attribute_of(Tag::Path, "parent"), Some(Tag::Path));
    assert_eq!(builtins::attribute_of(Tag::Path, "name"), Some(Tag::Str));
    assert_eq!(builtins::attribute_of(Tag::Exception, "args"), Some(Tag::Tuple));
    assert_eq!(builtins::attribute_of(Tag::Object, "args"), None);

    // What a guard asks about an unsettled receiver.
    assert!(builtins::any_type_has_member("parent"));
    assert!(builtins::any_type_has_member("read"));
    assert!(!builtins::any_type_has_member("no_builtin_has_this"));
}

#[test]
fn a_call_takes_the_tag_its_callee_returns() {
    // The fourth whole-program fact. Without it every `CallStatic` is `Top`, so
    // `child_of(root, "a").exists()` cannot reach the path emitter however well
    // the argument is known -- which is the case that asked for this pass.
    let (func, returned) = returns_its_param("f", "p");
    let mut caller = Func::new("g");
    let call = caller.new_value();
    let entry = caller.new_block(0);
    caller.block_mut(entry).insts.push(Inst::CallStatic {
        dst: call,
        func: "f".to_owned(),
        args: Vec::new(),
        kwnames: Vec::new(),
    });
    caller.block_mut(entry).term = Terminator::Return(call);
    let _ = returned;

    let bare = infer_tags_full(
        &caller,
        "__main__",
        &Default::default(),
        &Default::default(),
        &ParamTags::new(),
        &ReturnTags::new(),
    );
    assert_eq!(bare.tag(call), Tag::Top, "no fact, no claim");

    // The callee is keyed by qualname, which is what a bare call site qualifies
    // to inside its own module.
    let mut returns = ReturnTags::new();
    returns.insert("__main__:f".to_owned(), Tag::Path);
    let seeded = infer_tags_full(
        &caller,
        "__main__",
        &Default::default(),
        &Default::default(),
        &ParamTags::new(),
        &returns,
    );
    assert_eq!(seeded.tag(call), Tag::Path);
    let _ = func;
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

/// A function whose entry block raises into a handler that inherits one value:
/// the shape every covered block has. `%0` is live across the range, `%1` is
/// the call that can raise, and the handler takes `%0` as its parameter.
fn func_with_a_handler() -> Func {
    let mut func = Func::new("t");
    let entry = func.new_block(0);
    let handler = func.new_block(20);

    let live = func.new_value();
    func.block_mut(entry).insts.push(Inst::Const {
        dst: live,
        value: Const::Int(1),
    });
    let called = func.new_value();
    func.block_mut(entry).insts.push(Inst::CallStatic {
        dst: called,
        func: "f".to_owned(),
        args: Vec::new(),
        kwnames: Vec::new(),
    });
    func.block_mut(entry).term = Terminator::Return(called);
    func.block_mut(entry).handler = Some(Handler {
        block: handler,
        args: vec![live],
    });

    let inherited = func.new_value();
    func.block_mut(handler).params = vec![inherited];
    func.block_mut(handler).term = Terminator::Return(inherited);
    func
}

#[test]
fn the_verifier_accepts_a_handler_edge() {
    verify_func(&func_with_a_handler()).expect("should verify");
}

#[test]
fn the_verifier_catches_a_handler_edge_of_the_wrong_arity() {
    // The handler's parameters are the operand-stack values the table says it
    // inherits, so an edge that supplies fewer is a phi with a missing incoming.
    let mut func = func_with_a_handler();
    func.block_mut(BlockId(0)).handler.as_mut().expect("has one").args.clear();
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("with 0 argument(s)"), "{error}");
}

#[test]
fn the_verifier_catches_a_handler_argument_defined_too_late() {
    // The rule the exceptional edge needs and no ordinary edge does: it can be
    // taken at the call, so a value defined *after* the call is not available
    // where the transfer happens -- however well-defined it looks in the block.
    let mut func = func_with_a_handler();
    let late = func.new_value();
    func.block_mut(BlockId(0)).insts.push(Inst::Const {
        dst: late,
        value: Const::Int(2),
    });
    func.block_mut(BlockId(0)).handler.as_mut().expect("has one").args = vec![late];

    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("after the first instruction that can raise"), "{error}");
}

#[test]
fn a_value_before_the_first_raise_is_a_legal_handler_argument() {
    // The other side of the same rule, and the one the lowerer relies on:
    // `PUSH_EXC_INFO`'s placeholder is built at the top of a handler block and
    // handed to that block's own cleanup handler.
    let mut func = func_with_a_handler();
    let early = func.new_value();
    func.block_mut(BlockId(0)).insts.insert(
        0,
        Inst::Const {
            dst: early,
            value: Const::Int(2),
        },
    );
    func.block_mut(BlockId(0)).handler.as_mut().expect("has one").args = vec![early];
    verify_func(&func).expect("should verify");
}

#[test]
fn the_verifier_catches_a_jump_into_a_handler_with_nothing_in_flight() {
    // A handler runs on an exception, so entering it without one would reach
    // `catch` with whatever was raised last -- or nothing at all. CPython never
    // emits such an edge: no handler target in `tests/` is also a jump target.
    let mut func = func_with_a_handler();
    let handler = BlockId(1);
    let args = vec![func.block(BlockId(0)).insts[0].defined_value().expect("a const")];
    func.block_mut(BlockId(0)).term = Terminator::Jump { target: handler, args };

    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("with nothing in flight"), "{error}");
}

#[test]
fn an_explicit_raise_may_jump_into_its_handler() {
    // `raise X` inside a `try` is the one ordinary edge into a handler, and it
    // is legitimate because the `Raise` before it puts the exception in flight
    // -- so the handler's `catch` finds the same state an implicit raise leaves.
    let mut func = func_with_a_handler();
    let handler = BlockId(1);
    let exc = func.block(BlockId(0)).insts[0].defined_value().expect("a const");
    func.block_mut(BlockId(0)).insts.push(Inst::Raise { exc });
    func.block_mut(BlockId(0)).term = Terminator::Jump {
        target: handler,
        args: vec![exc],
    };
    verify_func(&func).expect("should verify");
}

#[test]
fn the_verifier_catches_a_catch_that_is_not_at_the_top() {
    let mut func = func_with_a_handler();
    let first = func.new_value();
    func.block_mut(BlockId(1)).insts.push(Inst::Const {
        dst: first,
        value: Const::Int(0),
    });
    let caught = func.new_value();
    func.block_mut(BlockId(1)).insts.push(Inst::Catch { dst: caught });
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("rather than first"), "{error}");

    // And one outside a handler entirely: nothing raises into bb0, so there is
    // no exception for it to take.
    let mut func = func_with_a_handler();
    let caught = func.new_value();
    func.block_mut(BlockId(0)).insts.insert(0, Inst::Catch { dst: caught });
    let error = verify_func(&func).expect_err("should reject");
    assert!(error.message.contains("nothing reaches it with an exception"), "{error}");
}

#[test]
fn the_printer_shows_the_handler_on_the_block_header() {
    // On the header rather than among the instructions, because it is the
    // block's property and a reader wants it before the calls that can take it.
    let text = print_func(&func_with_a_handler());
    assert!(text.contains("bb0:  ; offset 0  handler bb1(%0)"), "got {text}");
    assert!(text.contains("bb1(%2):  ; offset 20\n"), "got {text}");
}

#[test]
fn only_the_operations_pyib_raises_from_carry_a_handler() {
    // A name load has no NameError here, but all operators may invoke a dunder.
    // Getting this wrong in the widening direction
    // costs blocks; in the narrowing direction it loses an exception.
    let raises = |inst: Inst| inst.can_raise();
    assert!(raises(Inst::Bin {
        dst: ValueId(0),
        op: BinOp::FloorDiv,
        lhs: ValueId(1),
        rhs: ValueId(2),
        offset: 0,
    }));
    assert!(raises(Inst::Bin {
        dst: ValueId(0),
        op: BinOp::Add,
        lhs: ValueId(1),
        rhs: ValueId(2),
        offset: 0,
    }));
    assert!(raises(Inst::Subscript {
        dst: ValueId(0),
        container: ValueId(1),
        index: ValueId(2),
    }));
    assert!(!raises(Inst::LoadGlobal {
        dst: ValueId(0),
        name: "x".to_owned(),
    }));
}

/// One exception-table entry, in the offsets `function` assigns.
fn entry(start: usize, end: usize, target: usize, depth: usize) -> ExceptionEntry {
    ExceptionEntry { start, end, target, depth, lasti: false }
}

#[test]
fn a_handler_target_is_a_leader_even_though_nothing_jumps_to_it() {
    // A handler is entered from the table, not from a jump, so none of the
    // ordinary leader rules would start a block there -- and measured over
    // `tests/`, no handler target is also a jump target, so this rule is the
    // only thing that makes the handler a block at all.
    let instructions: Vec<_> = (0..6).map(|_| instruction("POP_TOP")).collect();
    let unit = function("m", instructions);
    let table = vec![entry(offset_of(0), offset_of(3), offset_of(4), 0)];

    let heads = leaders(&unit.instructions, &table);
    assert!(heads.contains(&offset_of(4)), "the target starts a block: {heads:?}");
}

#[test]
fn a_block_ends_where_the_covering_entry_changes() {
    // The handler a raise reaches hangs off the block, so a block whose halves
    // sit under different entries would need two of them. Three changes here --
    // into the outer range, into the nested one, and back out -- and each has to
    // start a block, even though nothing jumps to any of those offsets.
    let instructions: Vec<_> = (0..8).map(|_| instruction("POP_TOP")).collect();
    let unit = function("m", instructions);
    let table = vec![
        entry(offset_of(1), offset_of(6), offset_of(7), 0),
        entry(offset_of(3), offset_of(5), offset_of(7), 1),
    ];

    let heads = leaders(&unit.instructions, &table);
    assert!(heads.contains(&offset_of(1)), "range start: {heads:?}");
    assert!(heads.contains(&offset_of(3)), "the nested range takes over: {heads:?}");
    assert!(heads.contains(&offset_of(5)), "and hands back: {heads:?}");
    assert!(heads.contains(&offset_of(6)), "range end: {heads:?}");
    assert!(!heads.contains(&offset_of(2)), "nothing changes here: {heads:?}");
    assert!(!heads.contains(&offset_of(4)), "nor here: {heads:?}");
}

#[test]
fn the_innermost_entry_is_the_one_that_covers() {
    // Nested `try`s: the inner handler's range sits inside the outer one's, so
    // the shorter range is the nearer handler. Getting this backwards sends a
    // raise past the handler that should catch it.
    let table = vec![
        entry(offset_of(0), offset_of(9), offset_of(9), 0),
        entry(offset_of(3), offset_of(5), offset_of(7), 1),
    ];
    assert_eq!(covering_entry(&table, offset_of(4)), Some(&table[1]));
    assert_eq!(covering_entry(&table, offset_of(6)), Some(&table[0]));
    assert_eq!(covering_entry(&table, offset_of(9)), None, "end is exclusive");
    assert_eq!(covering_entry(&[], offset_of(0)), None);
}

/// `try: x = a // b` / `except: ...`, as CPython lays it out: the body, the
/// handler at the target, and the cleanup entry covering the handler itself.
fn try_except_unit() -> crate::compiler::CodeUnit {
    let mut unit = function(
        "m",
        vec![
            // 0..6: the try body. `//` can raise, which is what gives the block
            // its handler edge.
            instruction("LOAD_FAST").val(json!("a")),
            instruction("LOAD_FAST").val(json!("b")),
            instruction("BINARY_OP").repr("//"),
            instruction("STORE_FAST").val(json!("x")),
            // 8: past the range, where both paths meet.
            instruction("LOAD_FAST").val(json!("x")),
            instruction("RETURN_VALUE"),
            // 12: the handler. It divides too, so it is a block that both
            // catches and can raise -- which is the case the handover rule is
            // about.
            instruction("PUSH_EXC_INFO"),
            instruction("POP_TOP"),
            instruction("LOAD_FAST").val(json!("a")),
            instruction("LOAD_FAST").val(json!("b")),
            instruction("BINARY_OP").repr("//"),
            instruction("POP_TOP"),
            instruction("POP_EXCEPT"),
            instruction("LOAD_CONST").val(json!(0)),
            instruction("RETURN_VALUE"),
            // 30: the handler's own cleanup, which re-raises.
            instruction("COPY").count(3),
            instruction("POP_EXCEPT"),
            instruction("RERAISE").count(1),
        ],
    )
    .with_params(&["a", "b"]);
    unit.exception_table = vec![
        entry(offset_of(0), offset_of(4), offset_of(6), 0),
        ExceptionEntry {
            start: offset_of(6),
            end: offset_of(12),
            target: offset_of(15),
            depth: 1,
            lasti: true,
        },
    ];
    unit
}

#[test]
fn a_try_block_hands_the_handler_what_the_table_says_it_inherits() {
    let unit = try_except_unit();
    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);

    // The body's block raises into the handler with nothing to hand over: the
    // entry's depth is zero, so the handler takes no parameters.
    assert!(text.contains("bb0:  ; offset 0  handler bb2\n"), "got {text}");
    // The handler takes the exception from `catch` rather than from the edge,
    // and PUSH_EXC_INFO saves the previous active exception below it.
    assert!(text.contains("%3 = catch"), "got {text}");
    assert!(text.contains("%4 = push_exc %3"), "got {text}");
    // Its own cleanup entry is `depth 1`, so what it hands over is that slot.
    assert!(text.contains("handler bb4(%4)"), "got {text}");
    // The cleanup handler: one inherited value, a `lasti` slot, and a re-raise
    // that leaves the function because nothing covers it.
    assert!(text.contains("bb4(%8):"), "got {text}");
    assert!(text.contains("handled %8"), "the cleanup restores the outer handler: {text}");
    assert!(text.contains("raise %10"), "RERAISE uses the caught exception: {text}");
    assert!(text.contains("propagate"), "got {text}");
}

#[test]
fn a_handler_target_is_a_leader_and_its_depth_becomes_its_parameters() {
    // The two facts a handler block cannot get from an edge: that it is a block
    // at all, and how many values it takes. Both come from the table.
    let unit = try_except_unit();
    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    let cleanup = func
        .blocks
        .iter()
        .position(|block| matches!(block.insts.first(), Some(Inst::Catch { .. })) && !block.params.is_empty())
        .expect("the cleanup handler exists");
    assert_eq!(func.blocks[cleanup].params.len(), 1, "depth 1 means one parameter");
    assert_eq!(func.block_offsets[cleanup], offset_of(15));
}

#[test]
fn a_body_that_cannot_raise_still_names_its_handler() {
    // `try: z = 42 // 2` folds to a constant before pyib sees it, so the body
    // has nothing that can raise -- and the handler is still live code the
    // statement after the `try` is reached from. Dropping the edge would leave
    // an unreachable block branching into live code.
    let mut unit = function(
        "m",
        vec![
            instruction("LOAD_CONST").val(json!(21)),
            instruction("STORE_FAST").val(json!("z")),
            instruction("LOAD_FAST").val(json!("z")),
            instruction("RETURN_VALUE"),
            instruction("PUSH_EXC_INFO"),
            instruction("POP_TOP"),
            instruction("POP_EXCEPT"),
            instruction("LOAD_CONST").val(json!(0)),
            instruction("RETURN_VALUE"),
        ],
    );
    unit.exception_table = vec![entry(offset_of(0), offset_of(2), offset_of(4), 0)];

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(
        func.blocks[0].handler.is_some(),
        "the table says where a raise goes, whether or not this compiler can get there"
    );
}

#[test]
fn a_handler_target_on_an_extended_arg_prefix_settles_onto_its_instruction() {
    // CPython points a handler at the first code unit of its instruction, and
    // for a wide argument that is the `EXTENDED_ARG` prefix. `except E as name:`
    // in a module with more than 256 constants reaches it: the cleanup handler
    // opens with `LOAD_CONST None`, whose index needs the prefix. The lowerer
    // drops the prefix, so an unsettled target named no block and the whole
    // unit was refused with "an exception handler target is not a block leader".
    let mut unit = function(
        "m",
        vec![
            instruction("LOAD_CONST").val(json!(21)),
            instruction("STORE_FAST").val(json!("z")),
            instruction("LOAD_FAST").val(json!("z")),
            instruction("RETURN_VALUE"),
            instruction("EXTENDED_ARG").count(1),
            instruction("PUSH_EXC_INFO"),
            instruction("POP_TOP"),
            instruction("POP_EXCEPT"),
            instruction("LOAD_CONST").val(json!(0)),
            instruction("RETURN_VALUE"),
        ],
    );
    unit.exception_table = vec![entry(offset_of(0), offset_of(2), offset_of(4), 0)];

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let handler = func.blocks[0].handler.as_ref().expect("the covered block keeps its handler");
    assert_eq!(
        func.block_offsets[handler.block.0 as usize],
        offset_of(5),
        "the handler is entered at the instruction the prefix widens"
    );
}

#[test]
fn an_explicit_raise_transfers_through_the_same_edge() {
    // `raise ValueError("x")` inside a `try`: the class is a value, the call
    // that follows builds the instance, and the transfer is an ordinary jump
    // into the handler carrying what an implicit raise there would carry.
    let mut unit = function(
        "m",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_NAME").val(json!("ValueError")),
            instruction("LOAD_CONST").val(json!("x")),
            instruction("CALL").count(1),
            instruction("RAISE_VARARGS").count(1),
            instruction("PUSH_EXC_INFO"),
            instruction("POP_TOP"),
            instruction("POP_EXCEPT"),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .as_module_body();
    unit.exception_table = vec![entry(offset_of(0), offset_of(5), offset_of(5), 0)];

    let symbols = super::symbols::Symbols::default()
        .with_exceptions(HashSet::from(["ValueError".to_owned()]), HashSet::new());
    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("exception ValueError"), "got {text}");
    assert!(text.contains("raise-value"), "the call builds an instance: {text}");
    assert!(text.contains("raise %"), "got {text}");
}

#[test]
fn the_three_ways_an_exception_class_reaches_its_call() {
    // The marker that says "a call is coming" is spelled three ways for an
    // exception class, and each one was a bug before it was a test:
    //
    // * a separate `PUSH_NULL` -- covered above;
    // * bit 0 of `LOAD_GLOBAL`, which is what `raise ValueError("x")` inside a
    //   function compiles to;
    // * nothing at all, for `LOAD_ASSERTION_ERROR`, which pushes the class and
    //   leaves the marker to be invented here -- and dropped again when a
    //   message-less `assert` never calls it.
    let excs = || {
        super::symbols::Symbols::default()
            .with_exceptions(HashSet::from(["ValueError".to_owned()]), HashSet::new())
    };

    let folded = function(
        "f",
        vec![
            instruction("LOAD_GLOBAL").val(json!("ValueError")).count(1),
            instruction("LOAD_CONST").val(json!("x")),
            instruction("CALL").count(1),
            instruction("RAISE_VARARGS").count(1),
        ],
    );
    let func = lower_unit(&folded, &no_functions(), &no_classes(), &excs()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(print_func(&func).contains("raise-value"), "{}", print_func(&func));

    let with_message = function(
        "f",
        vec![
            instruction("LOAD_ASSERTION_ERROR"),
            instruction("LOAD_CONST").val(json!("not equal")),
            instruction("CALL").count(0),
            instruction("RAISE_VARARGS").count(1),
        ],
    );
    let func =
        lower_unit(&with_message, &no_functions(), &no_classes(), &excs()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("exception AssertionError"), "got {text}");
    assert!(text.contains("raise-value"), "got {text}");

    let bare = function(
        "f",
        vec![
            instruction("LOAD_ASSERTION_ERROR"),
            instruction("RAISE_VARARGS").count(1),
        ],
    );
    let func = lower_unit(&bare, &no_functions(), &no_classes(), &excs()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(!text.contains("raise-value"), "nothing called it: {text}");
    assert!(text.contains("propagate"), "got {text}");
}

#[test]
fn a_raise_with_no_handler_leaves_the_function() {
    let unit = function(
        "f",
        vec![
            instruction("LOAD_NAME").val(json!("ValueError")),
            instruction("RAISE_VARARGS").count(1),
        ],
    );
    let symbols = super::symbols::Symbols::default()
        .with_exceptions(HashSet::from(["ValueError".to_owned()]), HashSet::new());
    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(matches!(func.blocks[0].term, Terminator::Propagate), "{}", print_func(&func));
}

#[test]
fn calling_a_generator_function_builds_one_rather_than_calling_it() {
    // None of the body runs at the call site: it reserves a frame and leaves it
    // suspended. That is a different instruction, not a call whose callee
    // happens to be a generator -- and it is where `Tag::Generator` comes from,
    // which is what tells a counted loop from driving one.
    let unit = function(
        "m",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_NAME").val(json!("gen")),
            instruction("CALL").count(0),
            instruction("RETURN_VALUE"),
        ],
    )
    .as_module_body();

    let mut functions = no_functions();
    functions.insert("gen".to_owned());
    let symbols = Symbols::new(
        HashMap::new(),
        ["__main__:gen".to_owned()].into_iter().collect(),
        HashSet::new(),
        HashSet::new(),
        ["__main__:gen".to_owned()].into_iter().collect(),
        ["__main__:gen".to_owned()].into_iter().collect(),
    );

    let func = lower_unit(&unit, &functions, &no_classes(), &symbols).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("%0 = generator gen()"), "got {text}");
    assert_eq!(infer_tags(&func).tag(ValueId(0)), Tag::Generator);
}

#[test]
fn a_comprehension_appends_past_the_values_between_it_and_its_list() {
    // 3.12 inlines a comprehension, so the list it is filling sits *under* the
    // iterator and the element while the loop runs -- `LIST_APPEND 2` here. The
    // check that matters is the second one: reaching down must not disturb what
    // is above, or the `FOR_ITER` after it steps something that is not the
    // iterator.
    let unit = function(
        "f",
        vec![
            instruction("BUILD_LIST").count(0),
            instruction("LOAD_FAST").val(json!("it")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("LIST_APPEND").count(2),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["it", "x"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(text.contains("append %2 to %0"), "got {text}");
    assert!(text.contains("return %1"), "the iterator is still on top: {text}");
}

#[test]
fn a_borrowed_comprehension_slot_is_an_ordinary_load() {
    // `LOAD_FAST_AND_CLEAR` saves whatever the loop variable's slot held so the
    // `STORE_FAST` after the comprehension can put it back. pyib has no unbound
    // locals, so there is nothing to clear -- and the saved value is only ever
    // stored back, never read. The emitter's arm reduces to the same load.
    let unit = function(
        "f",
        vec![
            instruction("LOAD_FAST_AND_CLEAR").val(json!("n")),
            instruction("RETURN_VALUE"),
        ],
    );

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    assert!(print_func(&func).contains("%0 = load n"), "{}", print_func(&func));
}

#[test]
fn a_delete_lowers_to_nothing_and_leaves_the_stack_alone() {
    // `except E as e:` ends with an implicit `finally: del e`, which is where
    // DELETE_NAME comes from in every unit that has one -- so this arm exists
    // for the exception work rather than for `del` (DESIGN.md, *Exceptions in
    // the IR*). It emits nothing, matching the emitter's own arm: pyib has no
    // unbound binding to leave behind.
    //
    // The check that matters is the second one. A delete that popped would
    // shift every stack position after it, and in a handler that is the
    // exception itself.
    let unit = function(
        "m",
        vec![
            instruction("LOAD_CONST").val(json!(1)),
            instruction("STORE_NAME").val(json!("e")),
            instruction("LOAD_CONST").val(json!(2)),
            instruction("DELETE_NAME").val(json!("e")),
            instruction("RETURN_VALUE"),
        ],
    )
    .as_module_body();

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let text = print_func(&func);
    assert!(!text.contains("delete"), "the delete emits nothing: {text}");
    assert!(text.contains("return %1"), "the stack is untouched: {text}");
    assert!(
        !blockers(&unit, &no_functions(), &no_classes()).contains("opcode:DELETE_NAME"),
        "the scan has to agree with the lowerer"
    );
}

#[test]
fn an_f_string_keeps_its_format_spec_outside_the_concatenation() {
    // `f"n={x:>3}"`: a literal chunk, then the substitution, whose spec sits
    // *above* the value on the stack. Bit 2 of the oparg is what says so. The
    // spec belongs to `format`, not the concatenation, which still has two
    // parts and not three.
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
    assert!(text.contains("%3 = format %1 spec=Some"), "got {text}");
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
    // `print(x, file=f)`: `sep` and `end` are the two `print` takes, and every
    // other keyword on a builtin is refused. Dropping the name silently would
    // print to the wrong place with no sign of it.
    let unit = function(
        "f",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_GLOBAL").val(json!("print")),
            instruction("LOAD_FAST").val(json!("x")),
            instruction("LOAD_CONST").val(json!("")),
            instruction("KW_NAMES").val(json!(["file"])),
            instruction("CALL").count(2),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["x"]);

    let error = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect_err("should refuse");
    assert!(error.message.contains("keyword arguments"), "{error}");
}

#[test]
fn print_carries_its_separator_and_terminator() {
    // `print(x, sep="")`: the two keywords `print` does take travel on the
    // instruction beside the values, because the separator need not be a
    // literal -- `print(*parts, sep=delim)` is ordinary Python.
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

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let printed = print_func(&func);
    assert!(printed.contains("sep="), "got {printed}");
    // The separator is not an argument to print: it would be printed as one.
    assert!(printed.contains("builtin print(%"), "got {printed}");
}

#[test]
fn a_call_through_a_subscripted_attribute_is_not_a_method_call() {
    // `self.fs[i](v)`: CPython emits a standalone `PUSH_NULL`, an attribute
    // load with the method bit *clear*, and a subscript. Reading the marker at
    // the load made this `self.fs(...)` and refused the unit for a method no
    // class defines; the callee is the subscript's result.
    let unit = function(
        "f",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_FAST").val(json!("self")),
            instruction("LOAD_ATTR").count(0).val(json!("fs")),
            instruction("LOAD_FAST").val(json!("i")),
            instruction("BINARY_SUBSCR"),
            instruction("LOAD_FAST").val(json!("v")),
            instruction("CALL").count(1),
            instruction("RETURN_VALUE"),
        ],
    )
    .with_params(&["self", "i", "v"]);

    let func = lower_unit(&unit, &no_functions(), &no_classes(), &symbols()).expect("should lower");
    verify_func(&func).expect("should verify");
    let printed = print_func(&func);
    assert!(printed.contains(".fs"), "the attribute is still read: {printed}");
    assert!(!printed.contains(".fs("), "not a method call: {printed}");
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
    // Class construction now requires the module's pre-collected native
    // layout. Supply B's metadata as a real module would, without changing
    // the base-argument stack shape this regression exercises.
    let symbols = super::symbols::Symbols::new(
        HashMap::new(),
        no_functions(),
        HashSet::from(["__main__:A".to_owned(), "__main__:B".to_owned()]),
        HashSet::new(),
        HashSet::new(),
        HashSet::new(),
    );
    let unit = function(
        "m",
        vec![
            instruction("PUSH_NULL"),
            instruction("LOAD_BUILD_CLASS"),
            instruction("LOAD_CONST").val(json!("<code object B at 0x0, file \"m.py\", line 1>")),
            instruction("MAKE_FUNCTION").count(0),
            instruction("LOAD_CONST").val(json!("B")),
            instruction("LOAD_NAME").val(json!("A")),
            instruction("CALL").count(3),
            instruction("STORE_NAME").val(json!("B")),
            instruction("RETURN_CONST").val(serde_json::Value::Null),
        ],
    )
    .as_module_body();

    let func = lower_unit(&unit, &no_functions(), &classes, &symbols).expect("should lower");
    verify_func(&func).expect("should verify");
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
    let (globals, _) =
        infer_global_tags(&[("__main__".to_owned(), func)], &ReturnTags::new());
    assert_eq!(globals[&("__main__".to_owned(), "a".to_owned())], Tag::List);
    assert_eq!(
        globals[&("__main__".to_owned(), "b".to_owned())],
        Tag::List,
        "a slice of a list is a list, once the list is known"
    );
}

use super::origin::origins;

/// The globals a test says are written once. Named rather than inferred here:
/// the census is `Program`'s, over the whole program's bytecode, and these tests
/// are about what the pass does with the answer.
fn sole(names: &[&str]) -> HashSet<String> {
    names.iter().map(|name| (*name).to_owned()).collect()
}

/// `p = <def>` then a load of `p`, in one block.
fn stored_and_reloaded() -> (Func, ValueId, ValueId) {
    let mut func = Func::new("m");
    func.is_module_body = true;
    let entry = func.new_block(0);
    let built = func.new_value();
    let reloaded = func.new_value();
    func.block_mut(entry).insts.push(Inst::Const {
        dst: built,
        value: Const::Int(7),
    });
    func.block_mut(entry).insts.push(Inst::StoreGlobal {
        name: "p".to_owned(),
        val: built,
    });
    func.block_mut(entry).insts.push(Inst::LoadGlobal {
        dst: reloaded,
        name: "p".to_owned(),
    });
    func.block_mut(entry).term = Terminator::Return(reloaded);
    (func, built, reloaded)
}

#[test]
fn a_global_written_once_resolves_to_its_definition() {
    // The whole reason the pass exists: an argparser's id is minted at the
    // construction, and `parser = ArgumentParser()` at module level puts a
    // memory round trip between that and every use.
    let (func, built, reloaded) = stored_and_reloaded();
    let origins = origins(&func, &sole(&["p"]));
    assert_eq!(origins.of(reloaded), Some(built));
    assert_eq!(origins.of(built), Some(built), "a definition is its own origin");
}

#[test]
fn a_global_something_else_may_write_resolves_to_nothing() {
    // Same function, and the store is right there -- but another unit writing
    // the name means the load cannot know which store it sees, since pyib does
    // not model the order module bodies and calls run in.
    let (func, _, reloaded) = stored_and_reloaded();
    let origins = origins(&func, &sole(&[]));
    assert_eq!(origins.of(reloaded), None);
}

/// `if c: x = a else: x = b`, then a load of `x` at the merge.
fn stored_on_one_or_both_arms(both: bool) -> (Func, ValueId) {
    let mut func = Func::new("m");
    func.is_module_body = true;
    let entry = func.new_block(0);
    let then_block = func.new_block(2);
    let else_block = func.new_block(4);
    let merge = func.new_block(6);
    let cond = func.new_value();
    let first = func.new_value();
    let second = func.new_value();
    let reloaded = func.new_value();
    let slot = func.local("x");

    func.block_mut(entry).insts.push(Inst::Const {
        dst: cond,
        value: Const::Bool(true),
    });
    func.block_mut(entry).insts.push(Inst::Const {
        dst: first,
        value: Const::Int(1),
    });
    func.block_mut(entry).term = Terminator::Branch {
        cond,
        then_block,
        then_args: Vec::new(),
        else_block,
        else_args: Vec::new(),
    };
    func.block_mut(then_block).insts.push(Inst::StoreLocal { local: slot, val: first });
    func.block_mut(then_block).term = Terminator::Jump { target: merge, args: Vec::new() };
    if both {
        func.block_mut(else_block).insts.push(Inst::StoreLocal { local: slot, val: first });
    } else {
        func.block_mut(else_block).insts.push(Inst::Const {
            dst: second,
            value: Const::Int(2),
        });
        func.block_mut(else_block).insts.push(Inst::StoreLocal { local: slot, val: second });
    }
    func.block_mut(else_block).term = Terminator::Jump { target: merge, args: Vec::new() };
    func.block_mut(merge).insts.push(Inst::LoadLocal { dst: reloaded, local: slot });
    func.block_mut(merge).term = Terminator::Return(reloaded);
    (func, reloaded)
}

#[test]
fn two_arms_that_store_different_definitions_settle_nothing() {
    let (func, reloaded) = stored_on_one_or_both_arms(false);
    assert_eq!(origins(&func, &sole(&[])).of(reloaded), None);
}

#[test]
fn two_arms_that_store_the_same_definition_settle_it() {
    // The join is by definition, not by path: a name both arms bind to the same
    // construction is still that construction at the merge.
    let (func, reloaded) = stored_on_one_or_both_arms(true);
    assert!(origins(&func, &sole(&[])).of(reloaded).is_some());
}

#[test]
fn a_loop_header_sees_the_definition_the_entry_edge_carries() {
    // The case a monotone "join everything, every round" version gets wrong: on
    // the first round the back edge has not been walked, and treating an
    // unvisited predecessor as unknown poisons the header for good.
    let mut func = Func::new("m");
    func.is_module_body = true;
    let entry = func.new_block(0);
    let header = func.new_block(2);
    let exit = func.new_block(4);
    let built = func.new_value();
    let cond = func.new_value();
    let reloaded = func.new_value();
    let slot = func.local("p");

    func.block_mut(entry).insts.push(Inst::Const {
        dst: built,
        value: Const::Int(7),
    });
    func.block_mut(entry).insts.push(Inst::StoreLocal { local: slot, val: built });
    func.block_mut(entry).term = Terminator::Jump { target: header, args: Vec::new() };

    func.block_mut(header).insts.push(Inst::LoadLocal { dst: reloaded, local: slot });
    func.block_mut(header).insts.push(Inst::Const {
        dst: cond,
        value: Const::Bool(true),
    });
    func.block_mut(header).term = Terminator::Branch {
        cond,
        then_block: header,
        then_args: Vec::new(),
        else_block: exit,
        else_args: Vec::new(),
    };
    func.block_mut(exit).term = Terminator::Return(reloaded);

    assert_eq!(origins(&func, &sole(&[])).of(reloaded), Some(built));
}

#[test]
fn a_block_parameter_both_edges_agree_on_resolves() {
    // A value crossing an edge is a parameter, which is where the emitter's
    // side map gives up -- it clears at every jump target.
    let mut func = Func::new("m");
    let entry = func.new_block(0);
    let then_block = func.new_block(2);
    let else_block = func.new_block(4);
    let merge = func.new_block(6);
    let built = func.new_value();
    let cond = func.new_value();
    let param = func.new_value();
    let left = func.new_value();
    let right = func.new_value();
    func.block_mut(then_block).params.push(left);
    func.block_mut(else_block).params.push(right);

    func.block_mut(entry).insts.push(Inst::Const {
        dst: built,
        value: Const::Int(7),
    });
    func.block_mut(entry).insts.push(Inst::Const {
        dst: cond,
        value: Const::Bool(true),
    });
    func.block_mut(entry).term = Terminator::Branch {
        cond,
        then_block,
        then_args: vec![built],
        else_block,
        else_args: vec![built],
    };
    func.block_mut(then_block).term = Terminator::Jump { target: merge, args: vec![left] };
    func.block_mut(else_block).term = Terminator::Jump { target: merge, args: vec![right] };
    func.block_mut(merge).params.push(param);
    func.block_mut(merge).term = Terminator::Return(param);

    verify_func(&func).expect("should verify");
    assert_eq!(origins(&func, &sole(&[])).of(param), Some(built));
}

// ---------------------------------------------------------------- escape

/// `def f(): xs = [1, 2]; return 0`
///
/// Lowered from bytecode rather than hand-built, so the shapes under test are
/// the ones the lowerer actually produces.
fn builds_a_list(then: Vec<crate::python_bridge::PyInstruction>) -> Func {
    let mut instructions = vec![
        instruction("LOAD_CONST").val(json!(1)),
        instruction("LOAD_CONST").val(json!(2)),
        instruction("BUILD_LIST").count(2),
    ];
    instructions.extend(then);
    lower_unit(
        &function("f", instructions),
        &no_functions(),
        &no_classes(),
        &symbols(),
    )
    .expect("should lower")
}

fn sites(func: &Func) -> Vec<super::escape::Site> {
    // `Unknown` rather than a summarised set: these funcs are hand-built and
    // have no program around them, so the conservative answer about a method's
    // receiver is the only honest one to hand in. None of them calls a method.
    sites_tagged(func, &super::tags::TagInfo::default())
}

fn sites_tagged(func: &Func, tags: &super::tags::TagInfo) -> Vec<super::escape::Site> {
    super::escape::analyse(func, tags, &super::escape::Receivers::Unknown)
}

#[test]
fn local_alias_union_preserves_cartesian_classes_and_empty_sides() {
    for stores in 0..5 {
        for loads in 0..5 {
            let mut f = Func::new("aliases");
            let b = f.new_block(0);
            let local = f.local("x");
            let mut values = Vec::new();
            for i in 0..stores {
                let dst = f.new_value();
                values.push(dst);
                f.block_mut(b).insts.push(Inst::Const { dst, value: Const::Int(i) });
                f.block_mut(b).insts.push(Inst::StoreLocal { local, val: dst });
            }
            for _ in 0..loads {
                let dst = f.new_value();
                values.push(dst);
                f.block_mut(b).insts.push(Inst::LoadLocal { dst, local });
            }
            let aliases = super::escape::Aliases::of(&f);
            for a in &values {
                for c in &values {
                    assert_eq!(aliases.same(*a, *c), a == c || (stores > 0 && loads > 0));
                }
            }
        }
    }
}

/// `container[:]` returned, with the container's tag seeded.
///
/// The base is a `BuildSeq` because it has to be an *allocation site* for the
/// analysis to report it at all; what makes it an array is the seeded tag,
/// which is the only input the view rule reads. There is no way to build a real
/// array here -- they come from the numpy registry, which lives in the compiler
/// rather than in the IR.
fn returns_a_slice_of(tag: super::tags::Tag) -> (Func, super::tags::TagInfo, ValueId, ValueId) {
    let mut func = Func::new("f");
    let entry = func.new_block(0);
    let base = func.new_value();
    let bound = func.new_value();
    let view = func.new_value();
    func.block_mut(entry).insts.push(Inst::BuildSeq {
        dst: base,
        items: Vec::new(),
        tuple: false,
    });
    func.block_mut(entry).insts.push(Inst::Const {
        dst: bound,
        value: Const::Int(0),
    });
    func.block_mut(entry).insts.push(Inst::Slice {
        dst: view,
        container: base,
        start: bound,
        end: bound,
        step: bound,
        start_none: true,
        end_none: true,
        step_none: true,
    });
    func.block_mut(entry).term = Terminator::Return(view);

    let mut tags = super::tags::TagInfo::default();
    tags.seed(base, tag);
    (func, tags, base, view)
}

/// A view keeps its base alive, and only an *array's* does.
///
/// An array slice owns no buffer -- it is a descriptor over the base's -- so a
/// base freed while a view of it is live leaves the view reading freed memory.
/// The collector has known this since arrays landed (`mark_value` marks
/// base-through-view); the escape analysis could not have, because until
/// indexing landed no Python syntax built a view at all.
#[test]
fn an_array_escapes_when_a_view_of_it_escapes() {
    let (func, tags, base, view) = returns_a_slice_of(super::tags::Tag::Array);
    let sites = sites_tagged(&func, &tags);
    let base_site = sites.iter().find(|site| site.value == base).expect("the base is a site");
    let view_site = sites.iter().find(|site| site.value == view).expect("the view is a site");
    assert_eq!(view_site.escapes_frame, Some(super::escape::Reason::Returned));
    assert_eq!(
        base_site.escapes_frame,
        Some(super::escape::Reason::AliasedByView(view)),
        "the base has to outlive a view of it that escapes"
    );
}

/// The half that keeps the rule honest: a *list* slice is a copy, so the same
/// shape must leave the base free to die with the frame. Without this the rule
/// could be written for every container and would quietly stop lists being
/// reclaimed.
#[test]
fn a_list_does_not_escape_when_a_slice_of_it_escapes() {
    let (func, tags, base, _) = returns_a_slice_of(super::tags::Tag::List);
    let sites = sites_tagged(&func, &tags);
    let base_site = sites.iter().find(|site| site.value == base).expect("the base is a site");
    assert_eq!(base_site.escapes_frame, None, "a list slice copies; the list stays behind");
}

#[test]
fn a_list_that_never_leaves_dies_with_its_frame() {
    let func = builds_a_list(vec![
        instruction("STORE_FAST").val(json!("xs")),
        instruction("LOAD_CONST").val(json!(0)),
        instruction("RETURN_VALUE"),
    ]);
    let sites = sites(&func);
    assert_eq!(sites.len(), 1, "one allocation: {sites:?}");
    assert_eq!(sites[0].what, "list");
    assert_eq!(sites[0].escapes_frame, None, "nothing carries it out");
}

#[test]
fn a_returned_list_escapes_its_frame() {
    let func = builds_a_list(vec![instruction("RETURN_VALUE")]);
    let sites = sites(&func);
    assert_eq!(sites.len(), 1, "one allocation: {sites:?}");
    assert_eq!(sites[0].escapes_frame, Some(super::escape::Reason::Returned));
}

#[test]
fn an_element_escapes_with_the_container_holding_it() {
    // The transitive half, and the reason the analysis is a fixpoint rather
    // than a scan: the inner list is never returned, stored or passed
    // anywhere -- it is only put inside something that is returned.
    let mut func = Func::new("f");
    let entry = func.new_block(0);
    let inner = func.new_value();
    let outer = func.new_value();
    func.block_mut(entry).insts.push(Inst::BuildSeq {
        dst: inner,
        items: Vec::new(),
        tuple: false,
    });
    func.block_mut(entry).insts.push(Inst::BuildSeq {
        dst: outer,
        items: vec![inner],
        tuple: false,
    });
    func.block_mut(entry).term = Terminator::Return(outer);

    let sites = sites(&func);
    assert_eq!(sites.len(), 2);
    assert_eq!(sites[1].escapes_frame, Some(super::escape::Reason::Returned));
    assert_eq!(
        sites[0].escapes_frame,
        Some(super::escape::Reason::StoredInto(outer)),
        "the element escapes because its container does"
    );
}

/// A loop whose body allocates, with the result reaching a local. `read_after`
/// decides whether anything outside the loop reads that local -- which is the
/// difference between an allocation regions reclaim each iteration and one that
/// makes the loop grow.
fn loop_allocating_into_a_local(read_after: bool) -> Func {
    let mut func = Func::new("f");
    let entry = func.new_block(0);
    let body = func.new_block(2);
    let exit = func.new_block(4);
    let slot = func.local("acc");

    func.block_mut(entry).term = Terminator::Jump {
        target: body,
        args: Vec::new(),
    };

    let built = func.new_value();
    func.block_mut(body).insts.push(Inst::BuildSeq {
        dst: built,
        items: Vec::new(),
        tuple: false,
    });
    func.block_mut(body).insts.push(Inst::StoreLocal {
        local: slot,
        val: built,
    });
    let cond = func.new_value();
    func.block_mut(body).insts.push(Inst::Const {
        dst: cond,
        value: Const::Bool(true),
    });
    // The back edge: what makes `body` a loop.
    func.block_mut(body).term = Terminator::Branch {
        cond,
        then_block: body,
        then_args: Vec::new(),
        else_block: exit,
        else_args: Vec::new(),
    };

    if read_after {
        let seen = func.new_value();
        func.block_mut(exit).insts.push(Inst::LoadLocal {
            dst: seen,
            local: slot,
        });
    }
    // Returns a constant either way, so the *frame* answer is the same in both
    // and the loop answer is the only thing the two fixtures differ in. An
    // earlier version returned the loaded local, which made the value escape
    // the frame as well and tested two things at once.
    let result = func.new_value();
    func.block_mut(exit).insts.push(Inst::Const {
        dst: result,
        value: Const::Int(0),
    });
    func.block_mut(exit).term = Terminator::Return(result);
    func
}

#[test]
fn an_allocation_read_after_its_loop_escapes_the_loop() {
    let func = loop_allocating_into_a_local(true);
    let sites = sites(&func);
    assert_eq!(sites.len(), 1);
    assert!(sites[0].in_loop, "the allocation is inside the back edge");
    assert_eq!(
        sites[0].escapes_loop,
        Some(super::escape::Reason::UsedAfterTheLoop)
    );
    assert!(sites[0].grows(), "in a loop and outliving it is growth");
    assert_eq!(
        sites[0].escapes_frame, None,
        "it never leaves the function, which is why the loop region is the one that matters"
    );
}

#[test]
fn an_allocation_the_loop_drops_each_iteration_does_not() {
    // Same function, minus the read after the loop. This is the case regions
    // reclaim for free, and the one that has to come back clean or the analysis
    // would report every allocation in every loop.
    let func = loop_allocating_into_a_local(false);
    let sites = sites(&func);
    assert_eq!(sites.len(), 1);
    assert!(sites[0].in_loop);
    assert_eq!(sites[0].escapes_loop, None);
    assert!(!sites[0].grows());
}

#[test]
fn a_nested_list_retained_through_block_parameters_outlives_its_loop() {
    let mut func = Func::new("nested");
    let entry = func.new_block(0);
    let body = func.new_block(2);
    let latch = func.new_block(4);
    let exit = func.new_block(6);
    let outer = func.new_value();
    let inner = func.new_value();
    let carried = func.new_value();
    let condition = func.new_value();
    func.block_mut(entry).insts.push(Inst::BuildSeq {
        dst: outer,
        items: vec![],
        tuple: false,
    });
    func.block_mut(entry).term = Terminator::Jump {
        target: body,
        args: vec![],
    };
    func.block_mut(body).insts.push(Inst::BuildSeq {
        dst: inner,
        items: vec![],
        tuple: false,
    });
    func.block_mut(body).term = Terminator::Jump {
        target: latch,
        args: vec![inner],
    };
    func.block_mut(latch).params.push(carried);
    func.block_mut(latch).insts.push(Inst::ListAppend {
        list: outer,
        value: carried,
    });
    func.block_mut(latch).insts.push(Inst::Const {
        dst: condition,
        value: Const::Bool(true),
    });
    func.block_mut(latch).term = Terminator::Branch {
        cond: condition,
        then_block: body,
        then_args: vec![],
        else_block: exit,
        else_args: vec![],
    };
    let size = func.new_value();
    let result = func.new_value();
    func.block_mut(exit).insts.push(Inst::CallBuiltin {
        dst: size,
        builtin: Builtin::Len,
        args: vec![outer],
        key: None,
        reverse: None,
        sep: None,
        end: None,
    });
    func.block_mut(exit).insts.push(Inst::Const {
        dst: result,
        value: Const::None,
    });
    func.block_mut(exit).term = Terminator::Return(result);
    let sites = sites(&func);
    let inner = sites.iter().find(|site| site.value == inner).unwrap();
    assert_eq!(inner.escapes_frame, None);
    assert_eq!(
        inner.escapes_loop,
        Some(super::escape::Reason::UsedAfterTheLoop)
    );
}

#[test]
fn a_list_returned_through_a_local_escapes() {
    // The shape the analysis missed until a program was run through it, and the
    // most common one there is: the allocation and the `return` are joined only
    // by a local slot, and a store and a load are separate SSA values.
    let func = builds_a_list(vec![
        instruction("STORE_FAST").val(json!("xs")),
        instruction("LOAD_FAST").val(json!("xs")),
        instruction("RETURN_VALUE"),
    ]);
    let sites = sites(&func);
    assert_eq!(sites.len(), 1, "one allocation: {sites:?}");
    assert_eq!(
        sites[0].escapes_frame,
        Some(super::escape::Reason::ThroughLocal("xs".to_owned()))
    );
}

#[test]
fn storing_into_a_parameter_escapes_because_the_caller_owns_it() {
    // `self.items = []` in an `__init__`, which is in essentially every class.
    // The list is never returned, stored globally or passed anywhere -- it is
    // put inside an object this frame did not allocate, and freeing it at
    // return would leave the caller holding a dangling id.
    let mut func = Func::new("f");
    func.param_count = 1;
    let owner = func.local("o");
    let entry = func.new_block(0);
    let built = func.new_value();
    let loaded = func.new_value();
    let result = func.new_value();

    func.block_mut(entry).insts.push(Inst::BuildSeq {
        dst: built,
        items: Vec::new(),
        tuple: false,
    });
    func.block_mut(entry).insts.push(Inst::LoadLocal {
        dst: loaded,
        local: owner,
    });
    func.block_mut(entry).insts.push(Inst::SetAttr {
        obj: loaded,
        name: "items".to_owned(),
        val: built,
    });
    func.block_mut(entry).insts.push(Inst::Const {
        dst: result,
        value: Const::Int(0),
    });
    func.block_mut(entry).term = Terminator::Return(result);

    let sites = sites(&func);
    assert_eq!(sites.len(), 1);
    assert_eq!(
        sites[0].escapes_frame,
        Some(super::escape::Reason::StoredInto(loaded)),
        "the parameter it was stored into is the caller's"
    );
}

#[test]
fn a_local_that_is_only_written_still_dies_with_the_frame() {
    // The other side of joining stores and loads: a local nothing reads back
    // must not drag its value into the escaping set, or the analysis would
    // refuse to reclaim anything ever assigned to a variable -- which is
    // everything worth reclaiming.
    let func = builds_a_list(vec![
        instruction("STORE_FAST").val(json!("xs")),
        instruction("LOAD_CONST").val(json!(0)),
        instruction("RETURN_VALUE"),
    ]);
    let sites = sites(&func);
    assert_eq!(sites.len(), 1);
    assert_eq!(sites[0].escapes_frame, None);
}

#[test]
fn a_value_a_later_iteration_reads_does_not_die_with_its_iteration() {
    // `tests/cases/branch_tag_merge.py`'s `across_a_loop`, reduced: the loop reads a
    // local at the top and writes it further down, so the value one iteration
    // stores is what the *next* one reads. Both the store and the load are
    // inside the body, so no check on the body's boundary sees it cross the back
    // edge -- freeing at the top of the next iteration printed `[4, 0, 4]`
    // where CPython prints `[4, 3, 4]`, the 0 being a list freed while a local
    // still named it.
    let mut func = Func::new("f");
    let slot = func.local("v");
    let entry = func.new_block(0);
    let body = func.new_block(2);
    let exit = func.new_block(4);

    func.block_mut(entry).term = Terminator::Jump {
        target: body,
        args: Vec::new(),
    };

    // The read of the previous iteration's value, before this one stores.
    let seen = func.new_value();
    func.block_mut(body).insts.push(Inst::LoadLocal {
        dst: seen,
        local: slot,
    });
    let built = func.new_value();
    func.block_mut(body).insts.push(Inst::BuildSeq {
        dst: built,
        items: Vec::new(),
        tuple: false,
    });
    func.block_mut(body).insts.push(Inst::StoreLocal {
        local: slot,
        val: built,
    });
    let cond = func.new_value();
    func.block_mut(body).insts.push(Inst::Const {
        dst: cond,
        value: Const::Bool(true),
    });
    func.block_mut(body).term = Terminator::Branch {
        cond,
        then_block: body,
        then_args: Vec::new(),
        else_block: exit,
        else_args: Vec::new(),
    };

    let result = func.new_value();
    func.block_mut(exit).insts.push(Inst::Const {
        dst: result,
        value: Const::Int(0),
    });
    func.block_mut(exit).term = Terminator::Return(result);

    let sites = sites(&func);
    assert_eq!(sites.len(), 1);
    assert!(sites[0].in_loop);
    assert_eq!(
        sites[0].escapes_loop,
        Some(super::escape::Reason::UsedAfterTheLoop),
        "the local is live at the header, so the previous value can still be read"
    );
}

#[test]
fn a_decorated_def_stops_naming_its_unit() {
    // `@logged def triple` compiles to the decorator's `CALL` and then a store
    // of `triple`, so the name holds what the decorator returned rather than
    // the unit. Leaving it in `function_names` resolved `triple(4)` to the
    // undecorated unit -- the whole feature, silently undone, with no refusal
    // to point at.
    //
    // A plain `def` ends in `MAKE_FUNCTION` before its store, which is the one
    // thing that tells the two apart in the bytecode.
    let module = function(
        "__main__",
        vec![
            instruction("MAKE_FUNCTION"),
            instruction("STORE_NAME").val(json!("logged")),
            instruction("LOAD_NAME").val(json!("logged")),
            instruction("MAKE_FUNCTION"),
            instruction("CALL").count(0),
            instruction("STORE_NAME").val(json!("triple")),
        ],
    )
    .as_module_body();
    let logged = function("logged", vec![instruction("RETURN_CONST").val(json!(1))]);
    let triple = function("triple", vec![instruction("RETURN_CONST").val(json!(1))]);
    let units = [module, logged, triple];

    let rebound = super::lower::rebound_functions(&units);
    assert!(
        rebound.contains("__main__:triple"),
        "a decorated def's name holds the decorator's result"
    );
    assert!(
        !rebound.contains("__main__:logged"),
        "a plain def's own store is not a rebinding"
    );

    let names = super::lower::function_names(&units);
    assert!(names.contains("logged"), "the decorator is still callable by name");
    assert!(
        !names.contains("triple"),
        "the decorated name resolves to the global the store bound, not the unit"
    );
}

#[test]
fn a_global_assigned_from_a_call_takes_the_callees_return_tag() {
    // `c = make_counter()` says nothing about `c` until the return fixpoint has
    // run, so the global pass has to be *inside* it. Run before it, as it was,
    // every such global settled at `Top` -- and a `Top` callee could only be
    // dispatched as a class, so a closure in a module global refused to
    // compile. Passing the return tags in is what makes the store claim
    // something.
    let mut module = Func::new("__main__");
    let entry = module.new_block(0);
    let called = module.new_value();
    module.block_mut(entry).insts.push(Inst::CallStatic {
        dst: called,
        func: "make_counter".to_owned(),
        args: Vec::new(),
        kwnames: Vec::new(),
    });
    module.block_mut(entry).insts.push(Inst::StoreGlobal {
        name: "counter".to_owned(),
        val: called,
    });
    module.block_mut(entry).term = Terminator::Return(called);
    let units = [("__main__".to_owned(), module)];

    let (unknown, _) = infer_global_tags(&units, &ReturnTags::new());
    assert_eq!(
        unknown.get(&("__main__".to_owned(), "counter".to_owned())),
        Some(&Tag::Top),
        "with no return tags the store can only claim the widest answer"
    );

    let mut returns = ReturnTags::new();
    returns.insert("__main__:make_counter".to_owned(), Tag::Closure);
    let (known, _) = infer_global_tags(&units, &returns);
    assert_eq!(
        known.get(&("__main__".to_owned(), "counter".to_owned())),
        Some(&Tag::Closure),
        "the callee's proved return tag is what the global holds"
    );
}

#[test]
fn a_method_name_does_not_shadow_a_module_variable() {
    // `function_names` is what a name load consults to decide whether a name is
    // something callable, and it used to collect the bare name of *every* unit
    // -- methods included. A module-level `total` beside a `Wide.total` method
    // then resolved to a pending callee, pushed nothing, and the next
    // instruction popped whatever was underneath: in
    // `tests/cases/class_attr_slots.py`, the loop's iterator.
    let method = function("Wide.total", vec![instruction("RETURN_CONST").val(json!(1))]);
    let plain = function("helper", vec![instruction("RETURN_CONST").val(json!(1))]);

    let names = super::lower::function_names(&[method, plain]);
    assert!(names.contains("helper"), "a module-level def is callable by name");
    assert!(
        !names.contains("total"),
        "a method is only ever reached through a receiver, so its bare name is \
         not a callable global"
    );
}

#[test]
fn list_length_and_same_kind_stores_preserve_element_facts() {
    for (stored, expected) in [
        (Const::Int(7), Tag::Int),
        (Const::Bool(true), Tag::Bottom),
        (Const::Float(1.5), Tag::Bottom),
        (Const::Str("mixed".into()), Tag::Bottom),
    ] {
        let mut func = Func::new("f");
        let entry = func.new_block(0);
        let local = func.local("values");
        let initial = func.new_value();
        let list = func.new_value();
        let loaded = func.new_value();
        let length = func.new_value();
        let index = func.new_value();
        let value = func.new_value();
        let after = func.new_value();
        let read = func.new_value();
        func.block_mut(entry).insts = vec![
            Inst::Const {
                dst: initial,
                value: Const::Int(3),
            },
            Inst::BuildSeq {
                dst: list,
                items: vec![initial],
                tuple: false,
            },
            Inst::StoreLocal { local, val: list },
            Inst::LoadLocal { dst: loaded, local },
            Inst::CallBuiltin {
                dst: length,
                builtin: Builtin::Len,
                args: vec![loaded],
                key: None,
                reverse: None,
                sep: None,
                end: None,
            },
            Inst::Const {
                dst: index,
                value: Const::Int(0),
            },
            Inst::Const {
                dst: value,
                value: stored,
            },
            Inst::SetSubscript {
                container: loaded,
                index,
                value,
            },
            Inst::LoadLocal { dst: after, local },
            Inst::Subscript {
                dst: read,
                container: after,
                index,
            },
        ];
        func.block_mut(entry).term = Terminator::Return(read);
        verify_func(&func).expect("valid sequence mutation");
        assert_eq!(infer_tags(&func).tag(read), expected);
    }
}

/// `w[:, a:b]` as CPython 3.12 emits it: two `BUILD_SLICE`s, a `BUILD_TUPLE`
/// of them, then the subscript.
fn multi_axis_index(store: bool) -> crate::compiler::CodeUnit {
    let mut ops = vec![instruction("LOAD_FAST").val(json!("w"))];
    if store {
        ops.insert(0, instruction("LOAD_FAST").val(json!("v")));
    }
    ops.extend([
        instruction("LOAD_CONST").val(json!(null)),
        instruction("LOAD_CONST").val(json!(null)),
        instruction("BUILD_SLICE").count(2),
        instruction("LOAD_FAST").val(json!("a")),
        instruction("LOAD_FAST").val(json!("b")),
        instruction("BUILD_SLICE").count(2),
        instruction("BUILD_TUPLE").count(2),
    ]);
    if store {
        ops.push(instruction("STORE_SUBSCR"));
        ops.push(instruction("LOAD_CONST").val(json!(null)));
    } else {
        ops.push(instruction("BINARY_SUBSCR"));
    }
    ops.push(instruction("RETURN_VALUE"));
    function("f", ops).with_params(&["w", "a", "b", "v"])
}

#[test]
fn a_tuple_of_slices_lowers_to_one_index_tuple() {
    let func = lower_unit(&multi_axis_index(false), &no_functions(), &no_classes(), &symbols())
        .expect("should lower");
    verify_func(&func).expect("should verify");
    let insts: Vec<&Inst> = func.blocks.iter().flat_map(|block| block.insts.iter()).collect();
    let index = insts
        .iter()
        .find_map(|inst| match inst {
            Inst::IndexTuple { items, slices, .. } => Some((items.len(), slices.clone())),
            _ => None,
        })
        .expect("an IndexTuple");
    assert_eq!(index, (6, vec![true, true]));
    // Neither the tuple nor a lone slice survives as a value of its own.
    assert!(!insts.iter().any(|inst| matches!(inst, Inst::BuildSeq { .. } | Inst::Slice { .. })));
    assert!(print_func(&func).contains("[%"), "{}", print_func(&func));
}

#[test]
fn assigning_through_a_multi_axis_slice_is_refused() {
    let error = lower_unit(&multi_axis_index(true), &no_functions(), &no_classes(), &symbols())
        .expect_err("a store through the placeholder would write element zero");
    assert!(format!("{error:?}").contains("multi-axis slice"), "{error:?}");
}
