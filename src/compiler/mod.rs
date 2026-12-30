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

// Compiler subsystems:
// - `builtins`: native stdlib/module emitters and the module registry
// - `codegen`: IR -> LLVM codegen (consumer of `crate::ir`, keeping IR inkwell-free)
// - `emit`: value, object, container, exception, and protocol LLVM emission helpers
// - `specialize`: analysis, integer/loop specialization, pruning, and call outlining
mod builtins;
mod codegen;
mod declarations;
mod emit;
mod entry;
mod specialize;
#[cfg(test)]
pub(crate) mod testing;
mod types;

pub(crate) use builtins::stdlib::builtin_module_names;
pub(crate) use builtins::stdlib::authoritative_native_members;
pub(crate) use builtins::stdlib::builtin_module_exports;
pub(crate) use builtins::stdlib::is_authoritative_native_module;
pub(crate) use builtins::stdlib::member_shapes as builtin_member_shapes;
pub(crate) use entry::compile;
pub(crate) use entry::SandboxConfig;
pub use types::CodeUnit;

use builtins::*;
use codegen::*;
use emit::*;
use entry::*;
use specialize::*;
use types::*;
