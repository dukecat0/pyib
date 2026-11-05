//! Tests for the source frontend.
//!
//! All of them run without an LLVM context, which is the property `src/ir/`
//! bought and the reason the frontend was built against the IR rather than
//! against the emitter: a program goes source → HIR → `Func` → verifier in one
//! function call, so a lowering bug is a failing assertion here rather than a
//! wrong number at the end of a compiled binary.

use std::path::PathBuf;

use super::hir;
use super::lower::lower_function;
use super::parse::Source;
use super::resolve;
use crate::ir::types::Terminator;
use crate::ir::verify::verify_func;

fn source(text: &str) -> Source {
    Source::new(PathBuf::from("test.py"), text.to_owned())
}

/// Resolve a program, or panic with the refusal.
fn resolved(text: &str) -> resolve::Resolved {
    let source = source(text);
    let tree = super::parse::parse(&source).expect("the test program should parse");
    resolve::resolve(&source, "__main__", &tree).expect("the test program should resolve")
}

/// The refusal a program produces, as `line:column: message`.
fn refusal(text: &str) -> String {
    let source = source(text);
    let diagnostic = match super::parse::parse(&source) {
        Err(diagnostic) => diagnostic,
        Ok(tree) => resolve::resolve(&source, "__main__", &tree)
            .err()
            .expect("the test program should have been refused"),
    };
    format!(
        "{}:{}: {}",
        diagnostic.line, diagnostic.column, diagnostic.message
    )
}

/// Lower every unit and check it against the verifier, returning them by name.
fn lowered(text: &str) -> Vec<(String, crate::ir::Func)> {
    resolved(text)
        .module
        .functions
        .iter()
        .map(|function| {
            let func = lower_function(function);
            if let Err(error) = verify_func(&func) {
                panic!("{} did not verify: {error}", function.qualname);
            }
            (function.qualname.clone(), func)
        })
        .collect()
}

#[test]
fn arbitrary_integer_literals_reach_source_ir_without_rounding() {
    let digits = "123456789012345678901234567890123456789012345678901234567890";
    let units = lowered(&format!("a = {digits}\nb = -{digits}\n"));
    let text = crate::ir::print::print_func(&units[0].1);
    assert!(text.contains(&format!("const {digits}")), "{text}");
    assert!(text.contains(&format!("const -{digits}")), "{text}");
}

#[test]
fn radix_integer_literals_and_repeated_negative_signs_are_canonical_decimal() {
    for source in [format!("0x1_{}", "0".repeat(24)), format!("0o1{}", "0".repeat(32)), format!("0b1_{}", "0".repeat(96))] {
        let units = lowered(&format!("a = {source}\nb = --{source}\n"));
        let text = crate::ir::print::print_func(&units[0].1);
        assert_eq!(text.matches("const 79228162514264337593543950336").count(), 2, "{source}: {text}");
    }
}

#[test]
fn a_module_body_and_its_functions_become_units() {
    let units = lowered("def f(x):\n    return x + 1\n\nprint(f(2))\n");
    let names: Vec<&str> = units.iter().map(|(name, _)| name.as_str()).collect();
    // The module body first, which is the order `main` runs them in.
    assert_eq!(names, ["__main__:<module>", "__main__:f"]);

    let (_, module) = &units[0];
    assert!(module.is_module_body);
    let (_, f) = &units[1];
    assert_eq!(f.param_count, 1);
    assert_eq!(f.locals, ["x"]);
}

#[test]
fn a_function_local_is_a_slot_and_a_module_variable_is_a_global() {
    let units = lowered("total = 0\n\ndef add(n):\n    step = n\n    return step + total\n");
    let (_, module) = &units[0];
    assert!(module
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .any(|inst| matches!(inst, crate::ir::Inst::StoreGlobal { name, .. } if name == "total")));

    let (_, add) = &units[1];
    // `step` is bound in the function, so it is a slot; `total` is not, so it
    // is read from the module.
    assert_eq!(add.locals, ["n", "step"]);
    assert!(add
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .any(|inst| matches!(inst, crate::ir::Inst::LoadGlobal { name, .. } if name == "total")));
}

#[test]
fn every_block_ends_in_a_terminator() {
    // Both arms return, which leaves the join unreachable and unterminated
    // until `finish` closes it. The verifier is what would catch it.
    let units = lowered("def pick(c):\n    if c:\n        return 1\n    else:\n        return 2\n");
    let (_, pick) = &units[1];
    assert!(pick
        .blocks
        .iter()
        .all(|block| !matches!(block.term, Terminator::Unset)));
}

#[test]
fn a_loop_threads_its_iterator_through_block_parameters() {
    let units = lowered("def run(n):\n    total = 0\n    for i in range(n):\n        if i:\n            continue\n        total += i\n    return total\n");
    let (_, run) = &units[1];
    let for_iter = run
        .blocks
        .iter()
        .find_map(|block| match &block.term {
            Terminator::ForIter {
                body, body_args, ..
            } => Some((*body, body_args.len())),
            _ => None,
        })
        .expect("the loop should lower to a ForIter");
    // The element is produced by the step, so the body takes exactly one more
    // parameter than the edge supplies.
    assert_eq!(run.block(for_iter.0).params.len(), for_iter.1 + 1);
}

#[test]
fn nested_loops_carry_both_iterators() {
    let units = lowered(
        "def grid(n):\n    total = 0\n    for i in range(n):\n        for j in range(n):\n            total += i * j\n    return total\n",
    );
    let (_, grid) = &units[1];
    // The inner loop's blocks carry the outer iterator as well as their own,
    // which is what makes the inner body's back edge legal.
    let deepest = grid
        .blocks
        .iter()
        .map(|block| block.params.len())
        .max()
        .expect("a function has blocks");
    assert_eq!(deepest, 3, "outer iterator, inner iterator, element");
}

#[test]
fn a_short_circuit_spills_its_siblings() {
    // `a` is computed before the `or` opens a block and consumed by the call
    // after it closes, so it cannot stay a value.
    let units = lowered("def f(a, b, c):\n    return max(a, b or c)\n");
    let (_, f) = &units[1];
    assert!(
        f.locals.iter().any(|name| name.starts_with(".s")),
        "expected a spill slot, got {:?}",
        f.locals
    );
}

#[test]
fn a_straight_line_call_spills_nothing() {
    let units = lowered("def f(a, b):\n    return max(a, b + 1)\n");
    let (_, f) = &units[1];
    assert_eq!(f.locals, ["a", "b"]);
}

#[test]
fn a_chained_comparison_becomes_two_comparisons_joined_by_and() {
    let units = lowered("def f(a):\n    return 0 < a < 10\n");
    let (_, f) = &units[1];
    let comparisons = f
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter(|inst| matches!(inst, crate::ir::Inst::Cmp { .. }))
        .count();
    assert_eq!(comparisons, 2);
}

#[test]
fn string_constants_and_globals_come_back_for_the_compile_to_intern() {
    let resolved = resolved("name = \"pyib\"\nprint(name, \"hello\")\n");
    assert_eq!(resolved.strings, ["pyib", "hello"]);
    assert_eq!(
        resolved.module_globals.iter().collect::<Vec<_>>(),
        ["__main__:name"]
    );
    assert!(!resolved.uses_list);
}

#[test]
fn a_sequence_asks_for_the_list_tables() {
    assert!(resolved("xs = [1, 2]\n").uses_list);
    assert!(resolved("print(sorted([1]))\n").uses_list);
}

#[test]
fn an_unsupported_construct_is_named_and_placed() {
    assert_eq!(
        refusal("x = 1\nwith open(\"f\") as handle:\n    pass\n"),
        "2:1: `with` is not supported yet"
    );
    assert_eq!(
        refusal("def f():\n    class C:\n        pass\n"),
        "2:5: `class` is not supported yet"
    );
    assert_eq!(refusal("x = {**{1: 2}}\n"), "1:5: dictionary unpacking is not supported yet");
    assert_eq!(refusal("x = y\n"), "1:5: `y` is not defined");
    assert_eq!(
        refusal("def f():\n    pass\n\ng = f\n"),
        "4:5: using the function `f` as a value"
    );
}

#[test]
fn a_syntax_error_points_at_the_source() {
    let message = refusal("def f(:\n    pass\n");
    assert!(message.starts_with("1:7: "), "got {message}");
}

#[test]
fn a_line_and_column_are_one_based_and_count_characters() {
    let source = source("x = 1\ny = \"é\" + z\n");
    assert_eq!(source.line_col(0), (1, 1));
    assert_eq!(source.line_col(6), (2, 1));
    // Past the multi-byte character: the column is where a reader's cursor is,
    // not how many bytes precede it.
    let offset = source.text.find('z').expect("z is in the program");
    assert_eq!(source.line_col(offset), (2, 11));
}

#[test]
fn an_annotation_is_erased_rather_than_refused() {
    // The bytecode frontend strips these before compiling (`EraseAnnotations`),
    // and for the same reason: there is nothing to write `__annotations__` to.
    let units = lowered("def f(x: int) -> int:\n    y: int = x\n    z: int\n    return y\n");
    let (_, f) = &units[1];
    assert_eq!(f.locals, ["x", "y"]);
}

#[test]
fn an_elif_chain_nests() {
    let units = lowered("def f(x):\n    if x == 1:\n        return 1\n    elif x == 2:\n        return 2\n    else:\n        return 3\n");
    let (_, f) = &units[1];
    let branches = f
        .blocks
        .iter()
        .filter(|block| matches!(block.term, Terminator::Branch { .. }))
        .count();
    assert_eq!(branches, 2);
}

#[test]
fn unreachable_statements_after_a_return_are_dropped() {
    let units = lowered("def f():\n    return 1\n    print(2)\n");
    let (_, f) = &units[1];
    assert!(!f
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .any(|inst| matches!(inst, crate::ir::Inst::CallBuiltin { .. })));
}

#[test]
fn a_span_survives_into_the_instruction_offset() {
    // `offset` is a source byte offset on this path, which is what makes it a
    // usable key and, unlike a bytecode offset, meaningful to a reader.
    let text = "def f(a):\n    return a + 1\n";
    let units = lowered(text);
    let (_, f) = &units[1];
    let offset = f
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            crate::ir::Inst::Bin { offset, .. } => Some(*offset),
            _ => None,
        })
        .expect("the addition should lower to a Bin");
    assert_eq!(&text[offset..offset + 5], "a + 1");
}

#[test]
fn the_hir_carries_a_span_for_every_expression() {
    let resolved = resolved("x = 1 + 2\n");
    let hir::Stmt::Assign { value, .. } = &resolved.module.functions[0].body[0] else {
        panic!("the first statement is an assignment");
    };
    assert_eq!(value.span(), hir::Span::new(4, 9));
}
