//! The two ways a program becomes IR.
//!
//! DESIGN.md's *Frontend: source, not bytecode* section is the target: parse in
//! Rust, lower AST → HIR → IR, and get real source spans in diagnostics. This
//! module is that frontend, sitting beside the bytecode one rather than
//! replacing it -- which is what stage 6 asks for, and what keeps the suite
//! green while the subset grows.
//!
//! The two paths converge on `ir::Func`. Everything downstream of that -- the
//! tag fixpoint, escape, degen, the verifier, codegen -- is shared and cannot
//! tell them apart. What is *not* yet shared is the pile of whole-program facts
//! the compile still scans bytecode for (classes, imports, the string pool, the
//! globals table); `SourceProgram` carries the source-derived answers for the
//! ones the subset can reach, and the subset is drawn to stop short of the
//! rest.
//!
//! Selection is `PYIB_FRONTEND`:
//!
//! * unset -- native source with silent fallback for JIT, bytecode for AOT;
//! * `bytecode` -- `dis` over a supported CPython subprocess, normalized to the
//!   internal 3.12 instruction dialect;
//! * `source` -- parse in Rust, and fall back to bytecode for a program the
//!   subset does not cover, reporting why;
//! * `source-only` -- parse in Rust and fail rather than fall back, which is
//!   what the frontend's own tests want.

mod ast_passes;
mod dataclasses;
pub mod hir;
pub mod lower;
mod modules;
pub mod parse;
pub mod resolve;
mod stack;
pub(crate) mod virtual_stdlib;

#[cfg(test)]
mod tests;

use std::collections::{BTreeSet, HashMap};
use std::error::Error;
use std::path::Path;

use crate::compiler::CodeUnit;
use crate::ir::Func;
use parse::{Diagnostic, Source};

/// Which frontend to run, from `PYIB_FRONTEND`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Choice {
    Auto,
    Bytecode,
    Source,
    SourceOnly,
}

impl Choice {
    pub fn from_env(jit: bool) -> Result<Self, Box<dyn Error>> {
        match std::env::var("PYIB_FRONTEND").ok().as_deref() {
            None | Some("") => Ok(if jit { Choice::Auto } else { Choice::Bytecode }),
            Some("bytecode") => Ok(Choice::Bytecode),
            Some("source") => Ok(Choice::Source),
            Some("source-only") => Ok(Choice::SourceOnly),
            Some(other) => Err(format!(
                "PYIB_FRONTEND={other} is not one of bytecode, source, source-only"
            )
            .into()),
        }
    }
}

/// What the source frontend produces beside the units themselves.
///
/// Every field here answers a question the compile would otherwise put to the
/// bytecode. They are not extras: a unit with no instructions makes
/// `collect_string_constants` return nothing and `collect_module_globals`
/// return nothing, so without these the module would name a string id and a
/// global that were never created.
#[derive(Debug, Default)]
pub struct SourceProgram {
    /// The IR, by qualified unit name. The compile uses these in place of
    /// running the bytecode lowerer.
    pub funcs: HashMap<String, Func>,
    /// Qualified names of every module-level variable.
    pub globals: BTreeSet<String>,
    /// Every string constant, in first-seen order.
    pub strings: Vec<String>,
    /// Whether the program needs the list tables.
    pub uses_list: bool,
    /// Whether it needs the dict tables.
    pub uses_dict: bool,
    /// Whether it builds a set.
    pub uses_set: bool,
}

/// A loaded program: units for the compile, plus the IR when the source
/// frontend produced it.
pub struct Loaded {
    pub units: Vec<CodeUnit>,
    pub source: Option<SourceProgram>,
    pub fallback: Option<String>,
}

/// Load a script through the chosen frontend.
///
/// The source frontend either compiles the whole program or none of it. A
/// per-unit fallback is not available the way it is for the bytecode lowerer's
/// refusals: the two frontends do not agree on what a unit *is* until the IR
/// exists, so mixing them would mean a compile whose class table came from one
/// and whose bodies came from the other.
pub fn load(script_path: &Path, choice: Choice) -> Result<Loaded, Box<dyn Error>> {
    if choice == Choice::Bytecode {
        return Ok(Loaded {
            units: crate::python_bridge::extract_code_units(script_path)?,
            source: None,
            fallback: None,
        });
    }

    match load_source(script_path) {
        Ok(loaded) => Ok(loaded),
        Err(diagnostic) if matches!(choice, Choice::Auto | Choice::Source) => {
            if choice == Choice::Source {
                eprintln!(
                    "note: the source frontend refused this program ({diagnostic}); using bytecode"
                );
            }
            Ok(Loaded {
                units: crate::python_bridge::extract_code_units(script_path)?,
                source: None,
                fallback: Some(diagnostic.to_string()),
            })
        }
        Err(diagnostic) => Err(diagnostic.into()),
    }
}

fn load_source(script_path: &Path) -> Result<Loaded, Diagnostic> {
    let source = Source::read(script_path).map_err(|err| Diagnostic {
        path: script_path.to_path_buf(),
        line: 1,
        column: 1,
        message: err.to_string(),
    })?;
    let tree = parse::parse(&source)?;
    // The structured HIR remains the short path for simple scripts. Classes,
    // imports and other extended constructs use native AST-to-stack lowering;
    // both routes parse in Rust and converge on the same IR backend.
    let resolved = match resolve::resolve(&source, "__main__", &tree) {
        Ok(resolved) => resolved,
        Err(_) => return stack::load(script_path),
    };

    let mut units = Vec::with_capacity(resolved.module.functions.len());
    let mut funcs = HashMap::with_capacity(resolved.module.functions.len());
    for function in &resolved.module.functions {
        units.push(CodeUnit {
            name: function.qualname.clone(),
            simple_name: function.simple_name.clone(),
            module: function.module.clone(),
            is_module_body: function.is_module_body,
            is_package: false,
            arg_count: function.params.len(),
            positional_count: function.params.len(),
            posonly_count: 0,
            method_default_globals: HashMap::new(),
            method_default_error: None,
            method_decorator_global: None,
            runtime_class_bindings: Vec::new(),
            vararg_name: None,
            kwarg_name: None,
            is_generator: false,
            // Only a generator's frame is sized from this, and a generator is
            // outside the subset. Everything else reads the IR.
            stack_size: 0,
            varnames: function.locals.clone(),
            // The source frontend refuses `nonlocal` and nested `def`, so no
            // unit it builds closes over anything.
            freevars: Vec::new(),
            doc: None,
            // The shell is deliberately empty: these units carry metadata the
            // compile keys on, and their *bodies* are the IR below. A scan that
            // finds nothing here is a scan whose answer `SourceProgram` supplies.
            instructions: Vec::new(),
            exception_table: Vec::new(),
        });
        funcs.insert(function.qualname.clone(), lower::lower_function(function));
    }

    Ok(Loaded {
        units,
        fallback: None,
        source: Some(SourceProgram {
            funcs,
            globals: resolved.module_globals,
            strings: resolved.strings,
            uses_list: resolved.uses_list,
            uses_dict: resolved.uses_dict,
            uses_set: resolved.uses_set,
        }),
    })
}
