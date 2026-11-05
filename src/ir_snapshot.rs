//! Optional packed lowered-body snapshots and compact analysis storage.
//! IR types retain their std-only contract. Generated exhaustive codecs mirror
//! their schema without adding serde to the IR types.
use crate::ir::{tags::Tag, types::*};
use std::mem::size_of;

#[path = "snapshot_schema.rs"]
mod schema;
#[cfg(test)]
pub(crate) use schema::kind;
use schema::FlatConst;
pub(crate) use schema::INST_KINDS;
#[cfg(feature = "compact-ir")]
pub(crate) use schema::INST_NAMES;

pub(crate) const CAPTURED: &str = "snapshot capture completed";
#[derive(Default)]
pub(crate) struct Capture {
    pub(crate) funcs: Vec<Func>,
    pub(crate) refused: Vec<(String, String)>,
    pub(crate) captured: bool,
}
thread_local! {static CAPTURE:std::cell::RefCell<Option<Capture>>=const {std::cell::RefCell::new(None)};}
pub(crate) fn start_capture() {
    CAPTURE.with(|c| {
        assert!(c.borrow().is_none());
        *c.borrow_mut() = Some(Capture::default());
    });
}
pub(crate) fn take_capture() -> Capture {
    CAPTURE.with(|c| c.borrow_mut().take().unwrap())
}
pub(crate) fn capture_lowered(
    units: &[crate::compiler::CodeUnit],
    symbols: &crate::ir::Symbols,
    pre: Option<&std::collections::HashMap<String, Func>>,
) -> bool {
    CAPTURE.with(|slot| {
        let mut slot = slot.borrow_mut();
        let Some(out) = slot.as_mut() else {
            return false;
        };
        let functions = crate::ir::lower::function_names(units);
        let classes = crate::ir::lower::class_names(units);
        for unit in units {
            if crate::ir::lower::is_class_body(unit) {
                continue;
            }
            if let Some(f) = pre.and_then(|m| m.get(&unit.name)) {
                out.funcs.push(f.clone());
            } else {
                match crate::ir::lower::lower_unit(unit, &functions, &classes, symbols) {
                    Ok(f) => out.funcs.push(f),
                    Err(e) => out.refused.push((unit.name.clone(), e.to_string())),
                }
            }
        }
        out.captured = true;
        true
    })
}

pub(crate) const MAX_IMAGE: usize = 16 * 1024 * 1024;
#[cfg(feature = "compact-ir")]
pub(crate) const MAX_FILE: usize = 96 + MAX_IMAGE * 5;
const MAX_ALLOC: usize = 64 * 1024 * 1024;
const HEADER: usize = 96;
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) enum Error {
    Truncated,
    Tag,
    Length,
    Constant,
    Utf8,
    Context,
    Schema,
    Integrity,
    Version,
    Limit,
}
trait Wire: Sized {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error>;
    fn get(r: &mut Reader) -> Result<Self, Error>;
    fn skip(r: &mut Reader) -> Result<(), Error>;
}
struct Reader<'a> {
    bytes: &'a [u8],
    pos: usize,
    index: Vec<u32>,
    hist: [u64; INST_KINDS],
    budget: usize,
    track: bool,
}
impl<'a> Reader<'a> {
    fn new(bytes: &'a [u8]) -> Self {
        Self {
            bytes,
            pos: 0,
            index: vec![],
            hist: [0; INST_KINDS],
            budget: MAX_ALLOC,
            track: false,
        }
    }
    fn take(&mut self, n: usize) -> Result<&'a [u8], Error> {
        let end = self.pos.checked_add(n).ok_or(Error::Length)?;
        let out = self.bytes.get(self.pos..end).ok_or(Error::Truncated)?;
        self.pos = end;
        Ok(out)
    }
    fn byte(&mut self) -> Result<u8, Error> {
        Ok(self.take(1)?[0])
    }
    fn count(&mut self) -> Result<usize, Error> {
        let n = uleb(self)?;
        if n > self.bytes.len() - self.pos {
            return Err(Error::Length);
        }
        Ok(n)
    }
    fn claim(&mut self, n: usize) -> Result<(), Error> {
        self.budget = self.budget.checked_sub(n).ok_or(Error::Limit)?;
        Ok(())
    }
}
fn length(mut n: usize, w: &mut Vec<u8>) {
    loop {
        let b = (n & 127) as u8;
        n >>= 7;
        w.push(b | if n != 0 { 128 } else { 0 });
        if n == 0 {
            break;
        }
    }
}
fn uleb(r: &mut Reader) -> Result<usize, Error> {
    let mut out = 0u64;
    for i in 0..10 {
        let b = r.byte()?;
        if i == 9 && b > 1 {
            return Err(Error::Length);
        }
        out |= ((b & 127) as u64) << (i * 7);
        if b & 128 == 0 {
            if i > 0 && b == 0 {
                return Err(Error::Length);
            }
            return usize::try_from(out).map_err(|_| Error::Length);
        }
    }
    Err(Error::Length)
}
macro_rules! scalar {
    ($t:ty,$n:expr) => {
        impl Wire for $t {
            fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
                w.extend_from_slice(&self.to_le_bytes());
                Ok(())
            }
            fn get(r: &mut Reader) -> Result<Self, Error> {
                Ok(Self::from_le_bytes(r.take($n)?.try_into().unwrap()))
            }
            fn skip(r: &mut Reader) -> Result<(), Error> {
                r.take($n)?;
                Ok(())
            }
        }
    };
}
scalar!(u32, 4);
scalar!(u64, 8);
scalar!(i64, 8);
scalar!(f64, 8);
impl Wire for u8 {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        w.push(*self);
        Ok(())
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        r.byte()
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        r.byte()?;
        Ok(())
    }
}
impl Wire for bool {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        w.push(u8::from(*self));
        Ok(())
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        match r.byte()? {
            0 => Ok(false),
            1 => Ok(true),
            _ => Err(Error::Tag),
        }
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        Self::get(r)?;
        Ok(())
    }
}
impl Wire for usize {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        (*self as u64).put(w)
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        usize::try_from(u64::get(r)?).map_err(|_| Error::Length)
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        u64::skip(r)
    }
}
macro_rules! id {
    ($t:ty) => {
        impl Wire for $t {
            fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
                self.0.put(w)
            }
            fn get(r: &mut Reader) -> Result<Self, Error> {
                Ok(Self(u32::get(r)?))
            }
            fn skip(r: &mut Reader) -> Result<(), Error> {
                u32::skip(r)
            }
        }
    };
}
id!(ValueId);
id!(BlockId);
id!(LocalId);
impl<T: Wire> Wire for Vec<T> {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        length(self.len(), w);
        for item in self {
            item.put(w)?;
        }
        Ok(())
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        let n = r.count()?;
        r.claim(n.checked_mul(size_of::<T>()).ok_or(Error::Limit)?)?;
        let mut out = Vec::with_capacity(n);
        for _ in 0..n {
            out.push(T::get(r)?);
        }
        Ok(out)
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        let n = r.count()?;
        for _ in 0..n {
            T::skip(r)?;
        }
        Ok(())
    }
}
impl<T: Wire> Wire for Option<T> {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        match self {
            None => w.push(0),
            Some(v) => {
                w.push(1);
                v.put(w)?;
            }
        }
        Ok(())
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        match r.byte()? {
            0 => Ok(None),
            1 => Ok(Some(T::get(r)?)),
            _ => Err(Error::Tag),
        }
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        match r.byte()? {
            0 => Ok(()),
            1 => T::skip(r),
            _ => Err(Error::Tag),
        }
    }
}
impl<A: Wire, B: Wire> Wire for (A, B) {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        self.0.put(w)?;
        self.1.put(w)
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        Ok((A::get(r)?, B::get(r)?))
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        A::skip(r)?;
        B::skip(r)
    }
}
impl Wire for String {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        length(self.len(), w);
        w.extend_from_slice(self.as_bytes());
        Ok(())
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        let n = r.count()?;
        r.claim(n)?;
        String::from_utf8(r.take(n)?.to_vec()).map_err(|_| Error::Utf8)
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        let n = r.count()?;
        r.take(n)?;
        Ok(())
    }
}
impl Wire for &'static str {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        length(self.len(), w);
        w.extend_from_slice(self.as_bytes());
        Ok(())
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        let value = String::get(r)?;
        [
            "+=", "-=", "*=", "/=", "//=", "%=", "**=", "|=", "&=", "^=", "<<=", ">>=",
        ]
        .into_iter()
        .find(|s| *s == value)
        .ok_or(Error::Tag)
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        String::skip(r)
    }
}
fn flatten(c: &Const, nodes: &mut Vec<FlatConst>, depth: usize) -> Result<u32, Error> {
    if depth > 64 {
        return Err(Error::Limit);
    }
    let node = match c {
        Const::None => FlatConst::None,
        Const::Bool(v) => FlatConst::Bool(*v),
        Const::Int(v) => FlatConst::Int(*v),
        Const::BigInt(v) => FlatConst::BigInt(v.clone()),
        Const::Float(v) => FlatConst::Float(*v),
        Const::Str(v) => FlatConst::Str(v.clone()),
        Const::CodeObject(v) => FlatConst::CodeObject(v.clone()),
        Const::Complex(a, b) => FlatConst::Complex(*a, *b),
        Const::Tuple(items) => {
            let mut ids = Vec::with_capacity(items.len());
            for item in items {
                ids.push(flatten(item, nodes, depth + 1)?);
            }
            FlatConst::Tuple(ids)
        }
    };
    let id = u32::try_from(nodes.len()).map_err(|_| Error::Limit)?;
    nodes.push(node);
    Ok(id)
}
impl Wire for Const {
    fn put(&self, w: &mut Vec<u8>) -> Result<(), Error> {
        let mut nodes = Vec::new();
        flatten(self, &mut nodes, 1)?;
        nodes.put(w)
    }
    fn get(r: &mut Reader) -> Result<Self, Error> {
        let nodes = Vec::<FlatConst>::get(r)?;
        let mut out: Vec<Option<Const>> = Vec::with_capacity(nodes.len());
        for node in nodes {
            let value = match node {
                FlatConst::None => Const::None,
                FlatConst::Bool(v) => Const::Bool(v),
                FlatConst::Int(v) => Const::Int(v),
                FlatConst::BigInt(v) => Const::BigInt(v),
                FlatConst::Float(v) => Const::Float(v),
                FlatConst::Str(v) => Const::Str(v),
                FlatConst::CodeObject(v) => Const::CodeObject(v),
                FlatConst::Complex(a, b) => Const::Complex(a, b),
                FlatConst::Tuple(ids) => {
                    let mut items = Vec::with_capacity(ids.len());
                    for id in ids {
                        items.push(
                            out.get_mut(id as usize)
                                .and_then(Option::take)
                                .ok_or(Error::Constant)?,
                        );
                    }
                    Const::Tuple(items)
                }
            };
            out.push(Some(value));
        }
        let last = out.pop().flatten().ok_or(Error::Constant)?;
        if out.iter().any(Option::is_some) {
            return Err(Error::Constant);
        }
        Ok(last)
    }
    fn skip(r: &mut Reader) -> Result<(), Error> {
        let n = r.count()?;
        if n == 0 {
            return Err(Error::Constant);
        }
        let mut used = vec![false; n];
        let mut depths = vec![1u32; n];
        for i in 0..n {
            match r.byte()? {
                0 => {}
                1 => bool::skip(r)?,
                2 => i64::skip(r)?,
                // FlatConst wire ordinals must match the generated schema;
                // BigInt is decimal text, never an i64 or float payload.
                3 | 5 | 7 => String::skip(r)?,
                4 => f64::skip(r)?,
                8 => {
                    f64::skip(r)?;
                    f64::skip(r)?;
                }
                6 => {
                    let children = r.count()?;
                    for _ in 0..children {
                        let id = u32::get(r)? as usize;
                        if id >= i || used[id] {
                            return Err(Error::Constant);
                        }
                        used[id] = true;
                        depths[i] = depths[i].max(depths[id] + 1);
                        if depths[i] > 64 {
                            return Err(Error::Limit);
                        }
                    }
                }
                _ => return Err(Error::Tag),
            }
        }
        if used[..n - 1].iter().any(|v| !*v) {
            return Err(Error::Constant);
        }
        Ok(())
    }
}

pub(crate) struct Packed {
    pub(crate) bytes: Vec<u8>,
    #[cfg(test)]
    pub(crate) image: Vec<u8>,
    #[cfg(test)]
    pub(crate) index: Vec<u32>,
    #[cfg(test)]
    pub(crate) hist: [u64; INST_KINDS],
}
fn hash(bytes: &[u8]) -> u64 {
    bytes.iter().fold(0xcbf29ce484222325, |h, b| {
        (h ^ *b as u64).wrapping_mul(0x100000001b3)
    })
}
fn schema_bytes() -> [u8; 32] {
    let mut out = [0; 32];
    for (i, b) in out.iter_mut().enumerate() {
        *b = u8::from_str_radix(&schema::SCHEMA[i * 2..i * 2 + 2], 16).unwrap();
    }
    out
}
fn inspect(image: &[u8], track: bool) -> Result<Reader<'_>, Error> {
    inspect_limited(image, track, MAX_IMAGE)
}
fn inspect_limited(image: &[u8], track: bool, limit: usize) -> Result<Reader<'_>, Error> {
    if image.len() > limit {
        return Err(Error::Limit);
    }
    let mut outer = Reader::new(image);
    let n = uleb(&mut outer)?;
    if n != image.len() - outer.pos {
        return Err(Error::Length);
    }
    let body = &image[outer.pos..];
    let mut r = Reader::new(body);
    r.track = track;
    while r.pos < body.len() {
        Func::skip(&mut r)?;
    }
    Ok(r)
}
pub(crate) fn pack(funcs: &[Func], context: [u8; 32]) -> Result<Packed, Error> {
    let mut body = Vec::new();
    for f in funcs {
        f.put(&mut body)?;
    }
    let mut image = Vec::new();
    length(body.len(), &mut image);
    image.extend_from_slice(&body);
    let r = inspect(&image, true)?;
    let index = r.index;
    #[cfg(test)]
    let hist = r.hist;
    let mut bytes = Vec::new();
    bytes.extend_from_slice(b"PYIBSNAP");
    bytes.extend_from_slice(&1u32.to_le_bytes());
    bytes.extend_from_slice(&schema_bytes());
    bytes.extend_from_slice(&context);
    bytes.extend_from_slice(&(image.len() as u64).to_le_bytes());
    bytes.extend_from_slice(&(index.len() as u32).to_le_bytes());
    bytes.extend_from_slice(&[0; 8]);
    for item in &index {
        bytes.extend_from_slice(&item.to_le_bytes());
    }
    bytes.extend_from_slice(&image);
    let sum = hash(&bytes[HEADER..]);
    bytes[88..96].copy_from_slice(&sum.to_le_bytes());
    Ok(Packed {
        bytes,
        #[cfg(test)]
        image,
        #[cfg(test)]
        index,
        #[cfg(test)]
        hist,
    })
}
#[cfg(test)]
pub(crate) struct View {
    pub(crate) image: Vec<u8>,
    pub(crate) index: Vec<u32>,
    pub(crate) hist: [u64; INST_KINDS],
}
pub(crate) struct BorrowedView<'a> {
    pub(crate) image: &'a [u8],
    pub(crate) index: Vec<u32>,
    pub(crate) hist: [u64; INST_KINDS],
}
pub(crate) fn open_borrowed(bytes: &[u8], context: [u8; 32]) -> Result<BorrowedView<'_>, Error> {
    if bytes.len() < HEADER {
        return Err(Error::Truncated);
    }
    if &bytes[..8] != b"PYIBSNAP" || u32::from_le_bytes(bytes[8..12].try_into().unwrap()) != 1 {
        return Err(Error::Version);
    }
    if bytes[12..44] != schema_bytes() {
        return Err(Error::Schema);
    }
    if bytes[44..76] != context {
        return Err(Error::Context);
    }
    let len = usize::try_from(u64::from_le_bytes(bytes[76..84].try_into().unwrap()))
        .map_err(|_| Error::Length)?;
    let count = u32::from_le_bytes(bytes[84..88].try_into().unwrap()) as usize;
    if len > MAX_IMAGE || count > MAX_IMAGE {
        return Err(Error::Limit);
    }
    let start = HEADER
        .checked_add(count.checked_mul(4).ok_or(Error::Length)?)
        .ok_or(Error::Length)?;
    if start.checked_add(len) != Some(bytes.len()) {
        return Err(Error::Length);
    }
    if hash(&bytes[HEADER..]) != u64::from_le_bytes(bytes[88..96].try_into().unwrap()) {
        return Err(Error::Integrity);
    }
    let image = &bytes[start..];
    let r = inspect(image, true)?;
    if r.index.len() != count
        || r.index
            .iter()
            .enumerate()
            .any(|(i, v)| v.to_le_bytes() != bytes[HEADER + i * 4..HEADER + i * 4 + 4])
    {
        return Err(Error::Length);
    }
    Ok(BorrowedView {
        image,
        index: r.index,
        hist: r.hist,
    })
}
#[cfg(test)]
pub(crate) fn open(bytes: &[u8], context: [u8; 32]) -> Result<View, Error> {
    let view = open_borrowed(bytes, context)?;
    Ok(View {
        image: view.image.to_vec(),
        index: view.index,
        hist: view.hist,
    })
}
#[cfg(test)]
pub(crate) fn validate_copy(image: &[u8]) -> Result<Vec<u8>, Error> {
    inspect(image, false)?;
    Ok(image.to_vec())
}
#[cfg(test)]
pub(crate) fn load_image(image: &[u8]) -> Result<View, Error> {
    load_image_limited(image, MAX_IMAGE)
}
#[cfg(test)]
pub(crate) fn load_image_limited(image: &[u8], limit: usize) -> Result<View, Error> {
    let r = inspect_limited(image, true, limit)?;
    Ok(View {
        image: image.to_vec(),
        index: r.index,
        hist: r.hist,
    })
}
#[cfg(test)]
pub(crate) fn histogram(view: &View, repeats: usize) -> [u64; INST_KINDS] {
    histogram_borrowed(&view.image, &view.index, repeats)
}
pub(crate) fn histogram_borrowed(image: &[u8], index: &[u32], repeats: usize) -> [u64; INST_KINDS] {
    let mut frame = Reader::new(image);
    let _ = uleb(&mut frame).unwrap();
    let body = &image[frame.pos..];
    let mut hist = [0; INST_KINDS];
    for _ in 0..repeats {
        for &offset in index.iter().rev() {
            hist[body[offset as usize] as usize] += 1;
        }
    }
    hist
}
#[cfg(test)]
pub(crate) fn materialize(image: &[u8]) -> Result<Vec<Func>, Error> {
    materialize_limited(image, MAX_IMAGE, MAX_ALLOC)
}
#[cfg(test)]
pub(crate) fn materialize_limited(
    image: &[u8],
    limit: usize,
    allocation_budget: usize,
) -> Result<Vec<Func>, Error> {
    inspect_limited(image, false, limit)?;
    let mut frame = Reader::new(image);
    let n = uleb(&mut frame)?;
    if n != image.len() - frame.pos {
        return Err(Error::Length);
    }
    let mut r = Reader::new(&image[frame.pos..]);
    r.budget = allocation_budget;
    let mut out = Vec::new();
    while r.pos < r.bytes.len() {
        r.claim(size_of::<Func>())?;
        out.push(Func::get(&mut r)?);
    }
    Ok(out)
}
#[cfg(test)]
pub(crate) fn schema_id() -> u64 {
    u64::from_str_radix(&schema::SCHEMA[..14], 16).unwrap()
}
#[cfg(feature = "compact-ir")]
pub(crate) fn schema_fingerprint() -> &'static str {
    schema::SCHEMA
}

#[cfg(test)]
#[path = "ir_snapshot_tests.rs"]
mod tests;
