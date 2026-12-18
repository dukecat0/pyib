use super::*;

// ------------------------------------------------------------- verifier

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

    let symbols = crate::ir::symbols::Symbols::default()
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
        crate::ir::symbols::Symbols::default()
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
    let symbols = crate::ir::symbols::Symbols::default()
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
    let symbols = crate::ir::symbols::Symbols::default().with_modules(
        HashMap::from([("__main__:os".to_owned(), "os".to_owned())]),
        HashSet::from(["os".to_owned(), "os.path".to_owned()]),
        HashMap::from([(
            "os.path.join".to_owned(),
            crate::ir::symbols::MemberShape::Callable(Tag::Str),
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
    let symbols = crate::ir::symbols::Symbols::new(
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

use crate::ir::origin::origins;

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

