use super::*;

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

fn sites(func: &Func) -> Vec<crate::ir::escape::Site> {
    // `Unknown` rather than a summarised set: these funcs are hand-built and
    // have no program around them, so the conservative answer about a method's
    // receiver is the only honest one to hand in. None of them calls a method.
    sites_tagged(func, &crate::ir::tags::TagInfo::default())
}

fn sites_tagged(func: &Func, tags: &crate::ir::tags::TagInfo) -> Vec<crate::ir::escape::Site> {
    crate::ir::escape::analyse(func, tags, &crate::ir::escape::Receivers::Unknown)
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
            let aliases = crate::ir::escape::Aliases::of(&f);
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
fn returns_a_slice_of(tag: crate::ir::tags::Tag) -> (Func, crate::ir::tags::TagInfo, ValueId, ValueId) {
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

    let mut tags = crate::ir::tags::TagInfo::default();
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
    let (func, tags, base, view) = returns_a_slice_of(crate::ir::tags::Tag::Array);
    let sites = sites_tagged(&func, &tags);
    let base_site = sites.iter().find(|site| site.value == base).expect("the base is a site");
    let view_site = sites.iter().find(|site| site.value == view).expect("the view is a site");
    assert_eq!(view_site.escapes_frame, Some(crate::ir::escape::Reason::Returned));
    assert_eq!(
        base_site.escapes_frame,
        Some(crate::ir::escape::Reason::AliasedByView(view)),
        "the base has to outlive a view of it that escapes"
    );
}

/// The half that keeps the rule honest: a *list* slice is a copy, so the same
/// shape must leave the base free to die with the frame. Without this the rule
/// could be written for every container and would quietly stop lists being
/// reclaimed.
#[test]
fn a_list_does_not_escape_when_a_slice_of_it_escapes() {
    let (func, tags, base, _) = returns_a_slice_of(crate::ir::tags::Tag::List);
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
    assert_eq!(sites[0].escapes_frame, Some(crate::ir::escape::Reason::Returned));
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
    assert_eq!(sites[1].escapes_frame, Some(crate::ir::escape::Reason::Returned));
    assert_eq!(
        sites[0].escapes_frame,
        Some(crate::ir::escape::Reason::StoredInto(outer)),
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
        Some(crate::ir::escape::Reason::UsedAfterTheLoop)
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
        Some(crate::ir::escape::Reason::UsedAfterTheLoop)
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
        Some(crate::ir::escape::Reason::ThroughLocal("xs".to_owned()))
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
        Some(crate::ir::escape::Reason::StoredInto(loaded)),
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
        Some(crate::ir::escape::Reason::UsedAfterTheLoop),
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

    let rebound = crate::ir::lower::rebound_functions(&units);
    assert!(
        rebound.contains("__main__:triple"),
        "a decorated def's name holds the decorator's result"
    );
    assert!(
        !rebound.contains("__main__:logged"),
        "a plain def's own store is not a rebinding"
    );

    let names = crate::ir::lower::function_names(&units);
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

    let names = crate::ir::lower::function_names(&[method, plain]);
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
