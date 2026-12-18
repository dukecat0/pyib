use super::*;

// ------------------------------------------------------------- whole program

use crate::ir::program::{Lowered, Program};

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

