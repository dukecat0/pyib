use super::*;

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

