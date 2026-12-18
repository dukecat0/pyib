use super::*;

// ----------------------------------------------------------- tag lattice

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
    use crate::ir::tags::binary_tag;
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
    use crate::ir::builtins;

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

