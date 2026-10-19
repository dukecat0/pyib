//! pyib's intermediate representation.
//!
//! Stage 1 of DESIGN.md: an explicit CFG between the bytecode and LLVM, so that
//! analysis has somewhere to hang a fact and codegen has nothing left to decide.
//!
//! Two properties are load-bearing and worth stating before anything is added
//! here:
//!
//! * **No `inkwell`.** The whole reason the IR earns its place is that a pass
//!   over it can be unit-tested on a hand-built `Func` with no LLVM context,
//!   which is exactly what the emitter's architecture makes impossible. Nothing
//!   under `types`, `print` or `verify` may depend on anything but `std`.
//!   `lower` is the exception, and only for the bytecode types it reads:
//!   `python_bridge::PyInstruction` and `compiler::CodeUnit`. `CodeUnit` is
//!   really the bridge's type and sits in `compiler` for historical reasons; it
//!   should move when the crate split happens, at which point `lower` depends
//!   on the frontend alone.
//! * **The lowerer refuses rather than guesses.** A unit it does not understand
//!   comes back as a named `LowerError` and keeps taking the existing emitter
//!   path, so constructs can move over one at a time with the suite green.
//!
//! This will become the `pyib-ir` crate; it is a module for now because the
//! crate split buys nothing until there is a second consumer.

pub mod degen;
pub mod dict_updates;
pub mod dictionary;
pub mod scalarize;
pub mod builtins;
pub mod builtin_types;
pub mod escape;
pub mod lower;
pub mod names;
pub mod numpy_fusion;
pub mod origin;
pub mod print;
pub mod program;
pub mod symbols;
pub mod tags;
pub mod types;
pub mod verify;

#[cfg(test)]
mod tests;

// Convenience re-exports for the consumers there are. Everything else stays
// reachable through the modules above, which are public.
//
// The lowering and inference entry points are deliberately *not* here any more:
// outside `src/ir/` the way in is `Program`, because running those steps in the
// right order with the right seeds is the thing that was getting done twice and
// differently.
pub use program::Program;
pub use symbols::{MemberShape, Symbols};
pub use types::{
    BlockId, Builtin, CmpOp, Const, Func, Inst, StarCallee, Terminator, UnOp, ValueId,
};
pub mod effects;
