//! Tests over hand-built and lowered IR.
//!
//! None of these construct an LLVM context. That is the whole argument for the
//! IR existing: the same facts were previously only checkable by compiling a
//! program and diffing its stdout.

use super::lower::{blockers, covering_entry, leaders, lower_unit};
use super::print::print_func;
use super::symbols::Symbols;
use super::tags::{
    infer_global_tags, infer_tags, infer_tags_full, infer_tags_with_globals, ParamTags,
    ReturnTags, Tag,
};
use super::types::*;
use super::verify::verify_func;
use crate::compiler::testing::{function, instruction, offset_of};
use crate::python_bridge::ExceptionEntry;
use serde_json::json;
use std::collections::{HashMap, HashSet};


mod degen;
mod escape;
mod handlers_and_calls;
mod lowering;
mod program;
mod tags;

pub(super) fn no_functions() -> HashSet<String> {
    HashSet::new()
}

/// No classes, for the units that construct nothing.
pub(super) fn no_classes() -> HashSet<String> {
    HashSet::new()
}

/// Empty whole-program resolution: no imports, no modules, no builtin members.
/// A unit that names none of those resolves the same with it as without.
pub(super) fn symbols() -> super::symbols::Symbols {
    super::symbols::Symbols::default()
}

/// `def f(): return 1 + 2`
pub(super) fn add_unit() -> crate::compiler::CodeUnit {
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

/// A minimal well-formed function: `return 0`.
pub(super) fn trivial_func() -> Func {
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

