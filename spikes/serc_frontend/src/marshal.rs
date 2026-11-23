//! A reader for CPython's marshal format, version 4.
//!
//! This exists only because `serc`'s `CodeObject` is `pub(crate)`. The compiler
//! has already built the exact structure pyib wants -- bytecode, constants,
//! names, locals, kinds, line and exception tables -- and then seals it, so the
//! only way out of the crate is `CompiledModule::marshal()`. That serializes
//! the tree; this parses it straight back. The round trip is pure waste, and
//! removing it is a visibility change upstream, not new functionality.
//!
//! Scope is the subset a Python module's code tree actually contains. Lists,
//! dicts and sets appear in `co_consts` only as frozensets (from `in {...}`),
//! so the mutable containers are implemented but untested, and complex numbers
//! and `slice` constants are handled because f-strings and subscripts produce
//! them.
//!
//! Reference handling is the part that is easy to get subtly wrong. A type byte
//! with `FLAG_REF` set means "also record this object in the ref table", and
//! CPython *reserves* the slot before reading a container's contents, so a
//! nested object that is itself flagged gets the later index. Appending after
//! the read instead would number them inside-out and every `TYPE_REF` would
//! resolve to the wrong object.

use std::rc::Rc;

const FLAG_REF: u8 = 0x80;

#[derive(Debug, Clone)]
pub enum Value {
    Null,
    None,
    True,
    False,
    StopIteration,
    Ellipsis,
    Int(i64),
    /// Arbitrary-precision integer, kept as a decimal string: the spike only
    /// needs to render it, and pyib's own big integers arrive as decimal too.
    BigInt(String),
    Float(f64),
    Complex(f64, f64),
    Bytes(Vec<u8>),
    Str(String),
    Tuple(Vec<Value>),
    List(Vec<Value>),
    Dict(Vec<(Value, Value)>),
    Set(Vec<Value>),
    FrozenSet(Vec<Value>),
    Slice(Box<Value>, Box<Value>, Box<Value>),
    Code(Rc<Code>),
}

/// A CPython 3.11+ code object. `localsplusnames`/`localspluskinds` replaced the
/// old separate varnames/cellvars/freevars tuples, so the split is done here.
#[derive(Debug)]
pub struct Code {
    pub arg_count: u32,
    pub posonly_count: u32,
    pub kwonly_count: u32,
    pub stack_size: u32,
    pub flags: u32,
    pub bytecode: Vec<u8>,
    pub consts: Vec<Value>,
    pub names: Vec<String>,
    pub localsplus_names: Vec<String>,
    pub localsplus_kinds: Vec<u8>,
    pub filename: String,
    pub name: String,
    pub qualname: String,
    pub first_line: u32,
    pub line_table: Vec<u8>,
    pub exception_table: Vec<u8>,
}

// Bits in co_localspluskinds.
const CO_FAST_LOCAL: u8 = 0x20;
const CO_FAST_CELL: u8 = 0x40;
const CO_FAST_FREE: u8 = 0x80;

impl Code {
    pub fn varnames(&self) -> Vec<String> {
        self.filter_kind(CO_FAST_LOCAL)
    }

    pub fn cellvars(&self) -> Vec<String> {
        self.filter_kind(CO_FAST_CELL)
    }

    pub fn freevars(&self) -> Vec<String> {
        self.filter_kind(CO_FAST_FREE)
    }

    fn filter_kind(&self, bit: u8) -> Vec<String> {
        self.localsplus_names
            .iter()
            .enumerate()
            .filter(|(index, _)| self.localsplus_kinds.get(*index).is_some_and(|k| k & bit != 0))
            .map(|(_, name)| name.clone())
            .collect()
    }

    /// `dis`'s `_varname_from_oparg`: LOAD_FAST and the free-variable opcodes
    /// index `localsplusnames` directly in 3.11+, not the split tuples.
    pub fn varname_from_oparg(&self, arg: usize) -> String {
        self.localsplus_names
            .get(arg)
            .cloned()
            .unwrap_or_else(|| format!("<oparg {arg}>"))
    }

    pub fn is_generator_like(&self) -> bool {
        // CO_GENERATOR | CO_COROUTINE | CO_ASYNC_GENERATOR
        self.flags & (0x20 | 0x80 | 0x200) != 0
    }

    pub fn has_varargs(&self) -> bool {
        self.flags & 0x04 != 0
    }

    pub fn has_varkeywords(&self) -> bool {
        self.flags & 0x08 != 0
    }
}

pub struct Reader<'a> {
    data: &'a [u8],
    pos: usize,
    refs: Vec<Value>,
}

#[derive(Debug)]
pub struct Error(pub String);

impl std::fmt::Display for Error {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}", self.0)
    }
}

impl std::error::Error for Error {}

type Result<T> = std::result::Result<T, Error>;

impl<'a> Reader<'a> {
    pub fn new(data: &'a [u8]) -> Self {
        Self { data, pos: 0, refs: Vec::new() }
    }

    /// Parse the single object a marshalled module consists of.
    pub fn read_object(&mut self) -> Result<Value> {
        let code = self.byte()?;
        let flag = code & FLAG_REF != 0;
        let kind = code & !FLAG_REF;
        // Reserve before reading, so a nested flagged object takes a later
        // index -- see the module comment.
        let slot = if flag {
            self.refs.push(Value::Null);
            Some(self.refs.len() - 1)
        } else {
            None
        };
        let value = self.read_body(kind)?;
        if let Some(index) = slot {
            self.refs[index] = value.clone();
        }
        Ok(value)
    }

    fn read_body(&mut self, kind: u8) -> Result<Value> {
        match kind {
            b'0' => Ok(Value::Null),
            b'N' => Ok(Value::None),
            b'T' => Ok(Value::True),
            b'F' => Ok(Value::False),
            b'S' => Ok(Value::StopIteration),
            b'.' => Ok(Value::Ellipsis),
            b'i' => Ok(Value::Int(i64::from(self.i32()?))),
            b'l' => self.long(),
            b'g' => Ok(Value::Float(f64::from_le_bytes(self.array::<8>()?))),
            b'y' => {
                let real = f64::from_le_bytes(self.array::<8>()?);
                let imag = f64::from_le_bytes(self.array::<8>()?);
                Ok(Value::Complex(real, imag))
            }
            b's' => {
                let len = self.size()?;
                Ok(Value::Bytes(self.take(len)?.to_vec()))
            }
            // Unicode in its four encodings. `t`/`A`/`Z` differ from `u`/`a`/`z`
            // only by interning, which does not survive into a parsed tree.
            b'u' | b't' => {
                let len = self.size()?;
                let bytes = self.take(len)?.to_vec();
                Ok(Value::Str(String::from_utf8_lossy(&bytes).into_owned()))
            }
            b'a' | b'A' => {
                let len = self.size()?;
                let bytes = self.take(len)?.to_vec();
                Ok(Value::Str(String::from_utf8_lossy(&bytes).into_owned()))
            }
            b'z' | b'Z' => {
                let len = usize::from(self.byte()?);
                let bytes = self.take(len)?.to_vec();
                Ok(Value::Str(String::from_utf8_lossy(&bytes).into_owned()))
            }
            b'(' => {
                let len = self.size()?;
                Ok(Value::Tuple(self.items(len)?))
            }
            b')' => {
                let len = usize::from(self.byte()?);
                Ok(Value::Tuple(self.items(len)?))
            }
            b'[' => {
                let len = self.size()?;
                Ok(Value::List(self.items(len)?))
            }
            b'<' => {
                let len = self.size()?;
                Ok(Value::Set(self.items(len)?))
            }
            b'>' => {
                let len = self.size()?;
                Ok(Value::FrozenSet(self.items(len)?))
            }
            b'{' => {
                let mut pairs = Vec::new();
                loop {
                    let key = self.read_object()?;
                    if matches!(key, Value::Null) {
                        break;
                    }
                    pairs.push((key, self.read_object()?));
                }
                Ok(Value::Dict(pairs))
            }
            b':' => {
                let start = self.read_object()?;
                let stop = self.read_object()?;
                let step = self.read_object()?;
                Ok(Value::Slice(Box::new(start), Box::new(stop), Box::new(step)))
            }
            b'r' => {
                let index = self.i32()? as usize;
                self.refs
                    .get(index)
                    .cloned()
                    .ok_or_else(|| Error(format!("marshal ref {index} out of range")))
            }
            b'c' => self.code(),
            other => Err(Error(format!(
                "unsupported marshal type {:?} (0x{other:02x}) at offset {}",
                other as char,
                self.pos - 1
            ))),
        }
    }

    fn code(&mut self) -> Result<Value> {
        let arg_count = self.i32()? as u32;
        let posonly_count = self.i32()? as u32;
        let kwonly_count = self.i32()? as u32;
        let stack_size = self.i32()? as u32;
        let flags = self.i32()? as u32;
        let bytecode = self.expect_bytes("co_code")?;
        let consts = self.expect_tuple("co_consts")?;
        let names = self.expect_strings("co_names")?;
        let localsplus_names = self.expect_strings("co_localsplusnames")?;
        let localsplus_kinds = self.expect_bytes("co_localspluskinds")?;
        let filename = self.expect_string("co_filename")?;
        let name = self.expect_string("co_name")?;
        let qualname = self.expect_string("co_qualname")?;
        let first_line = self.i32()? as u32;
        let line_table = self.expect_bytes("co_linetable")?;
        let exception_table = self.expect_bytes("co_exceptiontable")?;
        Ok(Value::Code(Rc::new(Code {
            arg_count,
            posonly_count,
            kwonly_count,
            stack_size,
            flags,
            bytecode,
            consts,
            names,
            localsplus_names,
            localsplus_kinds,
            filename,
            name,
            qualname,
            first_line,
            line_table,
            exception_table,
        })))
    }

    fn items(&mut self, count: usize) -> Result<Vec<Value>> {
        let mut out = Vec::with_capacity(count.min(4096));
        for _ in 0..count {
            out.push(self.read_object()?);
        }
        Ok(out)
    }

    fn long(&mut self) -> Result<Value> {
        // CPython's digit-based long: a signed count of 15-bit digits, little
        // endian. Reassembled as a decimal string by repeated multiply-add,
        // which is enough for a constant that only has to be printed.
        let count = self.i32()?;
        let negative = count < 0;
        let digit_count = count.unsigned_abs() as usize;
        // The stream holds 15-bit digits least-significant first, so they must
        // all be read before the Horner loop below, which consumes them
        // most-significant first. Folding them in stream order instead builds a
        // completely different number that still looks plausible.
        let mut digits = Vec::with_capacity(digit_count);
        for _ in 0..digit_count {
            digits.push(u32::from(u16::from_le_bytes(self.array::<2>()?)));
        }
        // Accumulated in base 1e9 limbs, so the decimal string below is just
        // the limbs printed in order.
        let mut value: Vec<u32> = vec![0];
        for digit in digits.into_iter().rev() {
            let mut carry = u64::from(digit);
            for slot in value.iter_mut() {
                let product = u64::from(*slot) * 32768 + carry;
                *slot = (product % 1_000_000_000) as u32;
                carry = product / 1_000_000_000;
            }
            while carry > 0 {
                value.push((carry % 1_000_000_000) as u32);
                carry /= 1_000_000_000;
            }
        }
        let mut text = String::new();
        if negative {
            text.push('-');
        }
        text.push_str(&value.last().copied().unwrap_or(0).to_string());
        for slot in value.iter().rev().skip(1) {
            text.push_str(&format!("{slot:09}"));
        }
        Ok(Value::BigInt(text))
    }

    fn expect_bytes(&mut self, field: &str) -> Result<Vec<u8>> {
        match self.read_object()? {
            Value::Bytes(bytes) => Ok(bytes),
            other => Err(Error(format!("{field} is not bytes: {other:?}"))),
        }
    }

    fn expect_string(&mut self, field: &str) -> Result<String> {
        match self.read_object()? {
            Value::Str(text) => Ok(text),
            other => Err(Error(format!("{field} is not a string: {other:?}"))),
        }
    }

    fn expect_tuple(&mut self, field: &str) -> Result<Vec<Value>> {
        match self.read_object()? {
            Value::Tuple(items) => Ok(items),
            other => Err(Error(format!("{field} is not a tuple: {other:?}"))),
        }
    }

    fn expect_strings(&mut self, field: &str) -> Result<Vec<String>> {
        self.expect_tuple(field)?
            .into_iter()
            .map(|value| match value {
                Value::Str(text) => Ok(text),
                other => Err(Error(format!("{field} holds a non-string: {other:?}"))),
            })
            .collect()
    }

    fn byte(&mut self) -> Result<u8> {
        let value = *self
            .data
            .get(self.pos)
            .ok_or_else(|| Error("marshal data ended early".to_owned()))?;
        self.pos += 1;
        Ok(value)
    }

    fn array<const N: usize>(&mut self) -> Result<[u8; N]> {
        let slice = self.take(N)?;
        let mut out = [0u8; N];
        out.copy_from_slice(slice);
        Ok(out)
    }

    fn take(&mut self, len: usize) -> Result<&'a [u8]> {
        let end = self
            .pos
            .checked_add(len)
            .filter(|end| *end <= self.data.len())
            .ok_or_else(|| Error(format!("marshal wanted {len} bytes past the end")))?;
        let slice = &self.data[self.pos..end];
        self.pos = end;
        Ok(slice)
    }

    fn i32(&mut self) -> Result<i32> {
        Ok(i32::from_le_bytes(self.array::<4>()?))
    }

    /// A length field. CPython masks the sign bit off container sizes.
    fn size(&mut self) -> Result<usize> {
        let raw = self.i32()?;
        if raw < 0 {
            return Err(Error(format!("negative marshal size {raw}")));
        }
        Ok(raw as usize)
    }
}

/// Walk a code tree depth-first, module body first, matching the order
/// `python_bytecode.py` produces by recursing through `co_consts`.
pub fn collect_code_objects(root: &Rc<Code>) -> Vec<Rc<Code>> {
    let mut out = Vec::new();
    push_code(root, &mut out);
    out
}

fn push_code(code: &Rc<Code>, out: &mut Vec<Rc<Code>>) {
    out.push(Rc::clone(code));
    for value in &code.consts {
        if let Value::Code(nested) = value {
            push_code(nested, out);
        }
    }
}
