use super::*;

// ----------------------------------------------------------------- degen

use crate::ir::degen::degen;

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

fn degenerated(unit: &crate::compiler::CodeUnit) -> (Func, crate::ir::degen::Degen) {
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
fn loop_over_a_generator() -> (crate::compiler::CodeUnit, HashSet<String>, crate::ir::symbols::Symbols)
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
    let symbols = crate::ir::symbols::Symbols::new(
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
    assert_eq!(crate::ir::degen::drive(&mut func, &tags), 1);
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
    assert_eq!(crate::ir::degen::drive(&mut func, &tags), 0);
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

