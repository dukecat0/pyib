//! Reading a symbol name out of a bytecode instruction.
//!
//! Here rather than in `compiler::analysis`, where these grew up, because
//! `program.rs` needs them and `src/ir/` must not reach into the emitter. They
//! are pure functions over a `PyInstruction`, so the move costs nothing;
//! `analysis` re-exports them and its call sites are unchanged.

use crate::python_bridge::PyInstruction;

/// The name inside `<code object f at 0x...>`, or `None` if that is not what
/// this is.
pub fn parse_code_object_name(code_repr: &str) -> Option<String> {
    let trimmed = code_repr.trim();
    let prefix = "<code object ";
    let rest = trimmed.strip_prefix(prefix)?;
    let end = rest.find(" at ")?;
    let name = &rest[..end];
    (!name.is_empty()).then(|| name.to_owned())
}

/// Strip the call-shape prefixes `dis` writes into an `argrepr`.
pub fn normalize_symbol_name(name: &str) -> String {
    let mut out = name.trim().to_owned();
    if let Some(name) = out.strip_prefix("NULL + ") {
        out = name.trim().to_owned();
    }
    if let Some(name) = out.strip_prefix("NULL|self + ") {
        out = name.trim().to_owned();
    }
    out
}

/// The symbol an instruction names, from `argval` where there is one and from
/// `argrepr` otherwise.
pub fn extract_name(instruction: &PyInstruction) -> Option<String> {
    if let Some(name) = instruction.argval.as_str() {
        if let Some(name) = parse_code_object_name(name) {
            return Some(name);
        }
        return Some(normalize_symbol_name(name));
    }

    let argrepr = instruction.argrepr.trim();
    if !argrepr.is_empty() {
        return Some(normalize_symbol_name(argrepr));
    }
    None
}
