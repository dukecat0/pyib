use crate::python_bridge::{ExceptionEntry, PyInstruction};
use inkwell::basic_block::BasicBlock;
use inkwell::builder::{Builder, BuilderError};
use inkwell::context::Context;
use inkwell::memory_buffer::MemoryBuffer;
use inkwell::module::{Linkage, Module};
use inkwell::passes::PassBuilderOptions;
use inkwell::targets::{CodeModel, InitializationConfig, RelocMode, Target, TargetMachine};
use inkwell::types::{
    ArrayType, BasicType, BasicTypeEnum, FloatType, IntType, PointerType, StructType,
};
use inkwell::values::{
    BasicMetadataValueEnum, FloatValue, FunctionValue, IntValue, PointerValue, StructValue,
};
use inkwell::{AddressSpace, FloatPredicate, OptimizationLevel};
use serde_json::Value as JsonValue;
use std::collections::{BTreeSet, HashMap, HashSet};

// The submodules form one namespace, not a layered API: each is a slice of the
// same emitter and calls freely across the others. So every module re-exports
// into `compiler` here, and each module pulls the whole namespace back in with
// `use super::*`. That keeps the flat namespace these files were written
// against, which is why almost everything is `pub(crate)` -- read it as "the
// rest of the emitter", not as an interface offered outward.
//
// These were `include!`d fragments until they became real modules. The point of
// the change is that a fragment cannot hold a `cfg(test)` module, so the pure
// analysis passes had nowhere to put unit tests.
mod analysis;
mod builtin_types;
mod thread_local;
mod declarations;
mod argparse_builtins;
mod csv_builtins;
mod json_builtins;
mod bytes_builtins;
mod protocol;
mod collections_builtins;
mod dunder;
mod int_specialize;
mod calls;
mod dicts;
mod entry;
mod env_builtins;
mod equality;
mod exceptions;
mod heap_strings;
// Codegen from `crate::ir`. Here rather than under `src/ir/` because the IR
// must stay free of `inkwell`; this is its consumer.
// Native-integer *loops* inside a function the i64 subset refuses whole.
// See int_loops.rs; `int_specialize`'s unit is a function, this one's is a loop.
mod int_loops;
mod ir_codegen;
mod iteration;
mod lists;
mod generators;
/// `numpy` codegen. Its own module for the reason `sets.rs` is: the array is
/// its own table with its own rules, and every emitter here is one call into
/// runtime/arrays.c rather than a loop the compiler owns.
mod numpy_builtins;
mod objects;
mod runtime_methods;
// Call dispatch emitted once per call shape; see the module's header.
mod outline;
mod ops;
mod os_builtins;
mod path_builtins;
mod pathlib_builtins;
mod printing;
mod pruning;
// Declarations for the linked C runtime (`runtime/`), as opposed to the
// helpers below that the emitter still builds itself.
mod runtime_decls;
/// `set` codegen. Its own module rather than a corner of `dicts.rs` because the
/// set is not a dict here -- see runtime/sets.c.
mod sets;
mod specialize;
mod stack;
// The registry of natively provided stdlib modules. Adding a function is a row
// there plus an emitter; see DESIGN.md#standard-library.
mod stdlib;
pub(crate) use stdlib::builtin_module_names;
mod stats_builtins;
mod string_methods;
mod strings;
mod tk_builtins;
// `re`, over the Thompson NFA in runtime/regex.c.
mod re_builtins;
mod random_builtins;
mod urllib_builtins;
// The emitters are only referenced from the registry rows that exist when the
// build found readline, so the module is gated with them -- otherwise a
// machine without readline compiles 26 never-called functions.
#[cfg(pyib_readline)]
mod readline_builtins;
#[cfg(test)]
pub(crate) mod testing;
mod types;

pub(crate) use entry::compile;
use entry::*;
pub use types::CodeUnit;

use analysis::*;
use builtin_types::*;
use thread_local::*;
use argparse_builtins::*;
use csv_builtins::*;
use json_builtins::*;
use bytes_builtins::*;
use protocol::*;
use dunder::*;
use int_specialize::*;
use calls::*;
use dicts::*;
use env_builtins::*;
use equality::*;
use exceptions::*;
use heap_strings::*;
use ir_codegen::*;
use iteration::*;
use lists::*;
use generators::*;
use numpy_builtins::*;
use objects::*;
use runtime_methods::*;
use outline::*;
use ops::*;
use os_builtins::*;
use path_builtins::*;
use pathlib_builtins::*;
use printing::*;
use pruning::*;
use runtime_decls::*;
use sets::*;
use specialize::*;
use stack::*;
use stats_builtins::*;
use stdlib::*;
use string_methods::*;
use strings::*;
use tk_builtins::*;
use re_builtins::*;
use random_builtins::*;
use urllib_builtins::*;
#[cfg(pyib_readline)]
use readline_builtins::*;
use types::*;
