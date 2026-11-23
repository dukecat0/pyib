//! A `dis`-equivalent instruction decoder for CPython 3.12 bytecode.
//!
//! serc hands back correct bytecode. pyib does not consume bytecode: it
//! consumes `dis.get_instructions()` records -- `opname`, `arg`, `argval`,
//! `argrepr`, `offset` -- and several of its lowering decisions read `argrepr`
//! rather than the operand (the operator symbol for `BINARY_OP`, for one). So
//! replacing the CPython subprocess means reproducing `dis`, which is the work
//! in this file.
//!
//! Three things make that more than a loop over bytes:
//!
//! * **Inline caches.** 3.12 reserves data code-units after many opcodes.
//!   `dis` skips them; a decoder that does not reads cache payloads as opcodes
//!   and produces confident nonsense.
//! * **Operand encoding is per-opcode.** `LOAD_GLOBAL` keeps a flag in bit 0
//!   and the name index above it, `LOAD_SUPER_ATTR` uses two flag bits,
//!   `COMPARE_OP` shifts by four, and relative jump targets are measured from
//!   after the caches.
//! * **`argrepr` is a presentation format.** "NULL + foo", "to 146",
//!   "with format", the `MAKE_FUNCTION` flag list. These strings are an
//!   interface pyib already depends on, so they have to match exactly rather
//!   than merely carry the same information.
//!
//! Deliberately not implemented: specialized opcodes (`_deoptop`). serc emits
//! only unquickened bytecode, so nothing here can be specialized -- unlike
//! `dis` reading a live code object from a warm interpreter.

use crate::marshal::{Code, Value};
use crate::opcodes_312 as op;

#[derive(Debug, Clone, PartialEq)]
pub struct Instruction {
    pub offset: usize,
    pub opname: String,
    pub arg: Option<i64>,
    /// Rendered the way `dis` renders it, for comparison purposes.
    pub argval: String,
    pub argrepr: String,
}

const FORMAT_CONVERTERS: [&str; 4] = ["", "str", "repr", "ascii"];
const MAKE_FUNCTION_FLAGS: [&str; 4] = ["defaults", "kwdefaults", "annotations", "closure"];

pub fn decode(code: &Code) -> Vec<Instruction> {
    let bytes = &code.bytecode;
    let cellfree: Vec<String> = code
        .cellvars()
        .into_iter()
        .chain(code.freevars())
        .collect();
    let _ = &cellfree;

    let mut out = Vec::new();
    let mut extended: i64 = 0;
    let mut skip = 0usize;
    let mut index = 0usize;
    while index + 1 < bytes.len() {
        if skip > 0 {
            skip -= 1;
            index += 2;
            continue;
        }
        let opcode = bytes[index];
        let operand = bytes[index + 1];
        skip = usize::from(op::CACHE_ENTRIES[opcode as usize]);

        let takes_arg = op::HASARG[opcode as usize];
        let arg = if takes_arg {
            let value = i64::from(operand) | extended;
            extended = if opcode == op::EXTENDED_ARG { value << 8 } else { 0 };
            Some(value)
        } else {
            extended = 0;
            None
        };

        let name = op::OPNAME[opcode as usize];
        let (argval, argrepr) = match arg {
            None => (String::new(), String::new()),
            Some(value) => render(code, opcode, name, value, index, skip),
        };

        out.push(Instruction {
            offset: index,
            opname: if name.is_empty() {
                format!("<{opcode}>")
            } else {
                name.to_owned()
            },
            arg,
            argval,
            argrepr,
        });
        index += 2;
    }
    out
}

/// Produce `dis`'s `argval` and `argrepr` for one instruction.
fn render(
    code: &Code,
    opcode: u8,
    name: &str,
    arg: i64,
    offset: usize,
    caches: usize,
) -> (String, String) {
    let slot = opcode as usize;
    let index = arg.max(0) as usize;

    if op::HASCONST[slot] {
        let value = code.consts.get(index);
        let rendered = value.map(python_repr).unwrap_or_else(|| "<missing>".to_owned());
        return (rendered.clone(), rendered);
    }
    if op::HASNAME[slot] {
        // 3.12 packs flags into the low bits for these three.
        let (shifted, prefix) = match name {
            "LOAD_GLOBAL" => (index >> 1, if arg & 1 != 0 { "NULL + " } else { "" }),
            "LOAD_ATTR" => (index >> 1, if arg & 1 != 0 { "NULL|self + " } else { "" }),
            "LOAD_SUPER_ATTR" => (index >> 2, if arg & 1 != 0 { "NULL|self + " } else { "" }),
            _ => (index, ""),
        };
        let found = code
            .names
            .get(shifted)
            .cloned()
            .unwrap_or_else(|| format!("<name {shifted}>"));
        let repr = if prefix.is_empty() || found.is_empty() {
            found.clone()
        } else {
            format!("{prefix}{found}")
        };
        return (found, repr);
    }
    if op::HASJABS[slot] {
        let target = index * 2;
        return (target.to_string(), format!("to {target}"));
    }
    if op::HASJREL[slot] {
        let delta = (arg * 2) as isize;
        let signed = if op::IS_BACKWARD_JUMP[slot] { -delta } else { delta };
        // Measured from after this instruction AND its inline caches.
        let target = (offset as isize + 2 + signed + 2 * caches as isize).max(0) as usize;
        return (target.to_string(), format!("to {target}"));
    }
    if op::HASLOCAL[slot] || op::HASFREE[slot] {
        let found = code.varname_from_oparg(index);
        return (found.clone(), found);
    }
    if op::HASCOMPARE[slot] {
        let found = op::COMPARE_OPS
            .get(index >> 4)
            .copied()
            .unwrap_or("<compare>")
            .to_owned();
        return (found.clone(), found);
    }
    match name {
        "FORMAT_VALUE" => {
            let converter = FORMAT_CONVERTERS[(index & 0x3).min(3)];
            let with_format = index & 0x4 != 0;
            let mut repr = converter.to_owned();
            if with_format {
                if !repr.is_empty() {
                    repr.push_str(", ");
                }
                repr.push_str("with format");
            }
            (format!("({converter}, {with_format})"), repr)
        }
        "MAKE_FUNCTION" => {
            let flags: Vec<&str> = MAKE_FUNCTION_FLAGS
                .iter()
                .enumerate()
                .filter(|(bit, _)| index & (1 << bit) != 0)
                .map(|(_, label)| *label)
                .collect();
            (arg.to_string(), flags.join(", "))
        }
        "BINARY_OP" => {
            let symbol = op::NB_OPS.get(index).copied().unwrap_or("<nb_op>");
            (arg.to_string(), symbol.to_owned())
        }
        "CALL_INTRINSIC_1" => (
            arg.to_string(),
            op::INTRINSIC_1.get(index).copied().unwrap_or("<intrinsic>").to_owned(),
        ),
        "CALL_INTRINSIC_2" => (
            arg.to_string(),
            op::INTRINSIC_2.get(index).copied().unwrap_or("<intrinsic>").to_owned(),
        ),
        _ => (arg.to_string(), String::new()),
    }
}

/// Python's `repr`, for the constant kinds that reach `co_consts`.
///
/// A code object's repr embeds its address, which cannot be reproduced and is
/// not information: it is normalized to a stable form here, and the comparison
/// harness normalizes CPython's side to match.
pub fn python_repr(value: &Value) -> String {
    match value {
        Value::None => "None".to_owned(),
        Value::True => "True".to_owned(),
        Value::False => "False".to_owned(),
        Value::Null => "NULL".to_owned(),
        Value::StopIteration => "StopIteration".to_owned(),
        Value::Ellipsis => "Ellipsis".to_owned(),
        Value::Int(number) => number.to_string(),
        Value::BigInt(text) => text.clone(),
        Value::Float(number) => float_repr(*number),
        // A complex's components use repr's digits WITHOUT the trailing `.0`
        // that a bare float gets: CPython prints `(1+3j)`, not `(1.0+3.0j)`.
        // A positive-zero real part is dropped entirely, so `complex(0, 3)` is
        // `3j`, while `-0.0` keeps its sign and so keeps the long form.
        Value::Complex(real, imag) => {
            let drop_real = *real == 0.0 && real.is_sign_positive();
            if drop_real {
                format!("{}j", component_repr(*imag))
            } else {
                format!(
                    "({}{}{}j)",
                    component_repr(*real),
                    if imag.is_sign_negative() { "" } else { "+" },
                    component_repr(*imag)
                )
            }
        }
        Value::Bytes(bytes) => bytes_repr(bytes),
        Value::Str(text) => string_repr(text),
        Value::Tuple(items) => {
            if items.len() == 1 {
                format!("({},)", python_repr(&items[0]))
            } else {
                format!("({})", join(items))
            }
        }
        Value::List(items) => format!("[{}]", join(items)),
        Value::Set(items) => format!("{{{}}}", join(items)),
        Value::FrozenSet(items) => format!("frozenset({{{}}})", join(items)),
        Value::Dict(pairs) => {
            let body: Vec<String> = pairs
                .iter()
                .map(|(key, value)| format!("{}: {}", python_repr(key), python_repr(value)))
                .collect();
            format!("{{{}}}", body.join(", "))
        }
        Value::Slice(start, stop, step) => format!(
            "slice({}, {}, {})",
            python_repr(start),
            python_repr(stop),
            python_repr(step)
        ),
        Value::Code(code) => format!("<code object {}>", code.name),
    }
}

fn join(items: &[Value]) -> String {
    items.iter().map(python_repr).collect::<Vec<_>>().join(", ")
}

/// Python's `repr` for a float, which Rust's `{}` is not.
///
/// Both produce the shortest round-tripping digits, but they disagree on
/// presentation in two ways that matter here, because `argrepr` is compared
/// literally: Python writes an integral float with a trailing `.0`, and Python
/// switches to exponential form when the decimal point falls outside
/// `-4 < decpt <= 16`, where Rust always writes it out in full. `1e-05` and
/// `-1e+30` are the cases that turn up in ordinary source.
fn float_repr(number: f64) -> String {
    format_float(number, true)
}

/// One component of a complex number: the same digits, but never padded to a
/// decimal point.
fn component_repr(number: f64) -> String {
    format_float(number, false)
}

fn format_float(number: f64, force_point: bool) -> String {
    if number.is_nan() {
        return "nan".to_owned();
    }
    if number.is_infinite() {
        return if number > 0.0 { "inf".to_owned() } else { "-inf".to_owned() };
    }

    // `{:e}` gives the shortest round-trip mantissa and a base-10 exponent.
    let scientific = format!("{number:e}");
    let (mantissa, exponent) = scientific
        .split_once('e')
        .map(|(m, e)| (m.to_owned(), e.parse::<i32>().unwrap_or(0)))
        .unwrap_or((scientific.clone(), 0));
    // decpt is where the decimal point sits relative to the digit string, the
    // same quantity CPython's format_float_short switches on.
    let decpt = exponent + 1;
    if decpt <= -4 || decpt > 16 {
        let sign = if exponent < 0 { '-' } else { '+' };
        return format!("{mantissa}e{sign}{:02}", exponent.abs());
    }

    let mut text = format!("{number}");
    if force_point && !text.contains('.') && !text.contains('e') {
        text.push_str(".0");
    }
    text
}

fn string_repr(text: &str) -> String {
    // Python prefers single quotes unless the string contains one and no
    // double quote.
    let quote = if text.contains('\'') && !text.contains('"') { '"' } else { '\'' };
    let mut out = String::with_capacity(text.len() + 2);
    out.push(quote);
    for character in text.chars() {
        match character {
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if c == quote => {
                out.push('\\');
                out.push(c);
            }
            // Python escapes anything non-printable. The C0 and C1 control
            // ranges plus DEL cover what turns up in real source; a complete
            // implementation would consult Unicode categories, which is why
            // this is the one place the spike knowingly approximates.
            c if (c as u32) < 0x20 || (c as u32) == 0x7f || (0x80..=0x9f).contains(&(c as u32)) => {
                out.push_str(&format!("\\x{:02x}", c as u32));
            }
            c => out.push(c),
        }
    }
    out.push(quote);
    out
}

fn bytes_repr(bytes: &[u8]) -> String {
    // Same quote rule as `str`: prefer `'`, switch to `"` when the value has a
    // single quote and no double quote. Pickle payloads in test suites are full
    // of embedded quotes, so getting this wrong is not an edge case.
    let quote = if bytes.contains(&b'\'') && !bytes.contains(&b'"') { b'"' } else { b'\'' };
    let mut out = String::from("b");
    out.push(quote as char);
    for byte in bytes {
        match byte {
            b'\\' => out.push_str("\\\\"),
            b'\n' => out.push_str("\\n"),
            b'\r' => out.push_str("\\r"),
            b'\t' => out.push_str("\\t"),
            b if *b == quote => {
                out.push('\\');
                out.push(quote as char);
            }
            0x20..=0x7e => out.push(*byte as char),
            other => out.push_str(&format!("\\x{other:02x}")),
        }
    }
    out.push(quote as char);
    out
}
