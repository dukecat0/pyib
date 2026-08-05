//! The tag lattice, and the pass that infers one tag per SSA value.
//!
//! Stage 2's opening move. `specialize.rs` does something like this over
//! *bytecode*, threaded through the emitter's stack simulation; this does it
//! over the IR, where a value has a name and a definition, so the result can be
//! asserted on directly. Like the rest of `src/ir/`, it depends on nothing but
//! `std` — the tests below build `Func`s by hand and never construct an LLVM
//! context.
//!
//! It exists because the next chunk of lowering needs it rather than because the
//! emitter would be tidier without it. `emit_load_attr` decides between an
//! instance attribute, a string method, a path method and a module member by
//! reading the receiver's tag; without that fact on an IR value, lowering
//! `LOAD_ATTR` would route `s.upper()` into instance-attribute lookup.

use super::types::{BinOp, Builtin, Const, Func, Inst, LocalId, Terminator, UnOp, ValueId};
use std::collections::HashMap;

/// A module-level binding's inferred tag, keyed by `(module, bare name)`.
///
/// The pair is the key because a global's name is module-local: two modules may
/// each define `x`, and joining their stores would invent a type neither has.
/// Imported names alias across modules and so miss here, which only costs a
/// specialisation -- the read falls back to `Top`, never to a wrong tag.
pub type GlobalTags = HashMap<(String, String), Tag>;

/// A parameter's inferred tag, keyed by `(function qualname, parameter index)`.
///
/// A parameter arrives holding whatever the callers pass, so its type is only
/// knowable with every call site in hand -- the same interprocedural shape as
/// globals, joined over arguments rather than stores. A function nothing calls,
/// or one reached only through method dispatch, never appears here and keeps
/// `Top`, which is exactly the conservative answer.
pub type ParamTags = HashMap<(String, usize), Tag>;
/// What each function returns, by qualified name. Joined over every `Return` in
/// the function, so a callee that returns a string on one path and a number on
/// another is `Top` -- the join is the whole point, because the *optimistic*
/// version of this fact is what the emitter carries and what cannot be trusted
/// to decide anything (see DESIGN.md, *Stage 4*).
pub type ReturnTags = HashMap<String, Tag>;

/// What a value is known to be.
///
/// `Int` and `Float` sit under `Number` because pyib has one runtime number
/// type: the distinction is the compiler's, and both carry TAG_NUMBER. `Bool`
/// is deliberately *not* under it — Python calls it an int, but pyib gives it
/// its own runtime tag, and that tag is what makes it print `True` rather than
/// `1`.
///
/// `allow(dead_code)`: `List`, `Tuple` and `Dict` have no producer yet, because
/// nothing lowers a list or dict literal. They are kept because they are the
/// lattice's shape rather than speculation -- `join` is only meaningful over the
/// whole set. `Object` *is* produced now, by `Construct`.
#[allow(dead_code)]
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Tag {
    /// No value reaches here yet. The seed for the fixpoint, and at the end it
    /// means unreachable — never "could be anything", which is `Top`.
    Bottom,
    Int,
    Float,
    /// `Int` joined with `Float`: numeric, but not known which.
    Number,
    Bool,
    Str,
    List,
    Tuple,
    Dict,
    Range,
    None,
    /// An instance of some class. Which class is deliberately not tracked: the
    /// attribute slot table is indexed by class id *at runtime*, so codegen only
    /// needs to know it is an instance at all.
    Object,
    /// An exception instance: what `except E as e` binds, and what a `raise`
    /// transfers with.
    ///
    /// Not under `Object`, for the same reason `Bool` is not under `Int`: pyib
    /// gives it its own runtime tag, and that tag is what routes `e.args` to the
    /// exception tables rather than to an attribute slot. Which *class* it is
    /// stays untracked -- the code lives in the instance and the handler's match
    /// walks the parent chain at runtime.
    Exception,
    /// `pathlib.Path`. Its attributes and methods live nowhere near an object's
    /// attribute dict, so the lattice has to be able to tell one from an
    /// instance -- without this tag, `p.name` and any *class* attribute called
    /// `name` are indistinguishable and both have to be refused.
    Path,
    /// An open file, which for pyib is a snapshot of its contents: what
    /// `Path.open()` returns, and the only thing `with` accepts.
    File,
    /// `argparse.ArgumentParser`. The payload is a *compile-time* id indexing a
    /// registry of argument definitions, so this tag is what tells codegen the
    /// payload is one -- and its methods are emitted from that registry rather
    /// than called.
    Argparser,
    /// A suspended generator: what calling a generator function leaves behind.
    ///
    /// Iterating one is not a counted loop -- there is no length to reach, only
    /// "step it again" -- so this is the tag `GetIter` reads to tell the two
    /// apart, and the reason a program that merely *defines* a generator no
    /// longer has to keep every loop on the emitter path.
    Generator,
    /// An exception *class* named in the source: `ValueError`, or a subclass.
    ///
    /// A separate tag because the two are not interchangeable anywhere they are
    /// used: `raise` constructs from a class and re-raises an instance, and a
    /// call whose callee wears this tag builds an exception rather than an
    /// object.
    ExcClass,
    Top,
}

impl Tag {
    /// Least upper bound: what is still true when either could have arrived.
    pub fn join(self, other: Self) -> Self {
        use Tag::*;
        match (self, other) {
            (Bottom, tag) | (tag, Bottom) => tag,
            (Top, _) | (_, Top) => Top,
            (left, right) if left == right => left,
            // The one non-trivial edge in the lattice.
            (Int, Float) | (Float, Int) | (Number, Int) | (Int, Number) | (Number, Float)
            | (Float, Number) => Number,
            _ => Top,
        }
    }

    /// Whether this could be a class instance.
    ///
    /// The useful direction is the negative one. Nothing here can *confirm* an
    /// instance -- `self` is a parameter, so it arrives as `Top` -- but it can
    /// rule one out, and that is what attribute lowering needs: a receiver known
    /// to be a string or a list must not reach instance-attribute lookup.
    pub fn could_be_object(self) -> bool {
        matches!(self, Tag::Top | Tag::Bottom | Tag::Object)
    }

    /// Whether this is numeric at all. `Bool` is not: see the note on the enum.
    pub fn is_number(self) -> bool {
        matches!(self, Tag::Int | Tag::Float | Tag::Number)
    }
}

/// One tag per value, as inferred over a whole function.
#[derive(Clone, Debug, Default)]
pub struct TagInfo {
    values: HashMap<ValueId, Tag>,
}

impl TagInfo {
    /// What `value` is known to be.
    ///
    /// `Bottom` for a value in unreachable code, and for one the pass has no
    /// rule for. Consumers should test for the specific tag they want rather
    /// than for the absence of one, so both cases simply mean "no
    /// specialisation" instead of being mistaken for a fact.
    pub fn tag(&self, value: ValueId) -> Tag {
        self.values.get(&value).copied().unwrap_or(Tag::Bottom)
    }
}

fn const_tag(value: &Const) -> Tag {
    match value {
        Const::None => Tag::None,
        Const::Bool(_) => Tag::Bool,
        Const::Int(_) => Tag::Int,
        Const::Float(_) => Tag::Float,
        Const::Str(_) => Tag::Str,
        // Consumed by `MakeFunction` and never read; the placeholder it lowers
        // to is a number, so that is what it is.
        Const::CodeObject(_) => Tag::Number,
        Const::Tuple(_) => Tag::Tuple,
    }
}

fn builtin_tag(builtin: Builtin) -> Tag {
    match builtin {
        // Both return a Python int for anything they accept.
        Builtin::Len | Builtin::Int => Tag::Int,
        Builtin::Float => Tag::Float,
        Builtin::Str => Tag::Str,
        // Both follow their argument, which is not modelled here.
        Builtin::Abs | Builtin::Sum => Tag::Number,
        // `min`/`max` return an element, which may be a string.
        Builtin::Min | Builtin::Max => Tag::Top,
        Builtin::Bool => Tag::Bool,
        Builtin::List | Builtin::Reversed => Tag::List,
        Builtin::Tuple => Tag::Tuple,
        Builtin::Print => Tag::None,
    }
}

/// What `receiver.name(...)` evaluates to, where the receiver's type is settled.
///
/// A settled receiver means a *builtin* method, and those have fixed result
/// types -- the emitters in `string_methods.rs` and `dicts.rs` are where each
/// one is written, and this table has to agree with them: a wrong claim here is
/// a wrong compile-time route, not a missed optimisation. Anything not listed is
/// `Top`, which costs nothing but a fallback.
///
/// The reason it is worth having: `path.strip().upper()` chains, and without a
/// result tag the second call sees an unknown receiver and the whole unit falls
/// back over a method the first call already proved was a string's.
fn method_result(receiver: Tag, name: &str) -> Tag {
    match receiver {
        // No receiver tag yet, so no answer yet -- not "could be anything".
        Tag::Bottom => Tag::Bottom,
        Tag::Str => match name {
            "lower" | "upper" | "strip" | "lstrip" | "rstrip" | "replace" | "join" => Tag::Str,
            "startswith" | "endswith" => Tag::Bool,
            "count" | "index" => Tag::Number,
            "split" => Tag::List,
            _ => Tag::Top,
        },
        // A list method either mutates in place or returns an element, and an
        // element's type is not tracked. Only the two counting ones are fixed.
        Tag::List | Tag::Tuple => match name {
            "count" | "index" => Tag::Number,
            _ => Tag::Top,
        },
        // `.get` returns a *value*, which is not tracked; the views are lists,
        // built fresh by `emit_dict_keys_or_values` and `emit_dict_items`.
        Tag::Dict => match name {
            "keys" | "values" | "items" => Tag::List,
            _ => Tag::Top,
        },
        // A path's three methods, from `pathlib_builtins.rs`. `open` is what
        // gives `with` the file it insists on -- pyib reads the whole file
        // there, so what comes back is a snapshot rather than a handle.
        Tag::Path => match name {
            "open" => Tag::File,
            "exists" => Tag::Bool,
            _ => Tag::Top,
        },
        // A file is its contents: `.read()` is a retag, `.close()` has nothing
        // to release.
        Tag::File => match name {
            "read" => Tag::Str,
            _ => Tag::Top,
        },
        _ => Tag::Top,
    }
}

/// The key a `CallStatic` looks its callee up under.
///
/// `Func::name` is already `module:qualname`, and a call site usually carries
/// the bare name, so this is the same qualification `Symbols` would do for the
/// common case. An aliased cross-module call resolves differently there and
/// misses here, which reads as `Top` -- imprecise rather than wrong, and the
/// same answer this pass gave before it could look anything up at all.
fn qualify(module: &str, name: &str) -> String {
    match name.contains(':') {
        true => name.to_owned(),
        false => format!("{module}:{name}"),
    }
}

fn binary_tag(op: BinOp, lhs: Tag, rhs: Tag) -> Tag {
    // An operand with no tag *yet* is not an operand that could be anything.
    // Answering `Top` here would be a ceiling the join never comes back down
    // from, and the interprocedural fixpoints below run exactly this pass on a
    // half-seeded map -- see `infer_global_tags`.
    if lhs == Tag::Bottom || rhs == Tag::Bottom {
        return Tag::Bottom;
    }
    match op {
        // `+` is the only operator that is not arithmetic: two strings
        // concatenate. Mixed is a TypeError in Python, which pyib does not
        // raise, so nothing is claimed about it.
        BinOp::Add if lhs == Tag::Str && rhs == Tag::Str => Tag::Str,
        // `Path("a") / "b"` joins, and the result is a path -- which is what
        // keeps `deep.mkdir()` on the path emitter after two joins. Only with
        // the path on the left, exactly as `emit_binary_op` routes it.
        BinOp::TrueDiv if lhs == Tag::Path => Tag::Path,
        // True division is float even when it divides evenly: `4 / 2` is `2.0`.
        BinOp::TrueDiv if lhs.is_number() && rhs.is_number() => Tag::Float,
        _ if lhs == Tag::Int && rhs == Tag::Int => Tag::Int,
        _ if lhs.is_number() && rhs.is_number() => Tag::Number,
        _ => Tag::Top,
    }
}

/// How many times the fixpoint may go round.
///
/// The lattice has height four, so a well-formed function converges in far
/// fewer; the bound is only there so a malformed CFG cannot spin. Matches the
/// one `analyze_unit` uses for the same reason.
const MAX_PASSES: usize = 64;

/// Widen `id`'s tag to include `tag`, reporting whether that changed anything.
///
/// Only ever widens, which is what makes the fixpoint terminate: the lattice has
/// finite height, so a value can move up it a bounded number of times and never
/// back down.
fn widen(values: &mut HashMap<ValueId, Tag>, id: ValueId, tag: Tag) -> bool {
    let existing = values.get(&id).copied().unwrap_or(Tag::Bottom);
    let joined = existing.join(tag);
    if joined == existing {
        return false;
    }
    values.insert(id, joined);
    true
}

/// Infer a tag for every value in `func`, with no knowledge of globals.
///
/// Every `LoadGlobal` widens to `Top`. This is the pre-interprocedural view.
///
/// `allow(dead_code)`: the binary now always has an interprocedural env to
/// hand, so this convenience form is reached only from the tests -- which is
/// exactly where a hand-built `Func` has no module or callers to seed from.
#[allow(dead_code)]
pub fn infer_tags(func: &Func) -> TagInfo {
    infer_tags_with_globals(func, "", &GlobalTags::new())
}

/// Infer a tag for every value in `func`, seeding globals but not parameters.
///
/// `allow(dead_code)`: same as `infer_tags` -- kept for the tests that have a
/// global env but no call graph. The binary reaches `infer_tags_full`.
#[allow(dead_code)]
pub fn infer_tags_with_globals(func: &Func, module: &str, globals: &GlobalTags) -> TagInfo {
    infer_tags_full(func, module, globals, &ParamTags::new(), &ReturnTags::new())
}

/// Infer a tag for every value in `func`, seeding each `LoadGlobal` from
/// `globals` under `func`'s module and each parameter from `params` under
/// `func`'s name.
///
/// A fixpoint rather than a single pass, for two reasons: a loop header's
/// parameters take their tag from a back edge whose values are computed later,
/// and locals are slots rather than SSA, so a `LoadLocal` sees the join of every
/// store that reaches it.
pub fn infer_tags_full(
    func: &Func,
    module: &str,
    globals: &GlobalTags,
    params: &ParamTags,
    returns: &ReturnTags,
) -> TagInfo {
    let mut values: HashMap<ValueId, Tag> = HashMap::new();
    // Entry locals per block. `None` until an edge reaches the block, which is
    // what keeps unreachable code from seeding facts into live code.
    let mut entry_locals: Vec<Option<HashMap<LocalId, Tag>>> = vec![None; func.blocks.len()];
    if func.blocks.is_empty() {
        return TagInfo { values };
    }

    // A parameter arrives holding whatever the callers pass -- `Top` unless the
    // interprocedural pass proved every call site agrees on one type. Every
    // other local holds nothing until something stores to it.
    let mut start: HashMap<LocalId, Tag> = HashMap::new();
    for index in 0..func.param_count {
        let tag = params.get(&(func.name.clone(), index)).copied().unwrap_or(Tag::Top);
        start.insert(LocalId(index as u32), tag);
    }
    entry_locals[0] = Some(start);

    for _ in 0..MAX_PASSES {
        let mut changed = false;
        for (index, block) in func.blocks.iter().enumerate() {
            let Some(mut locals) = entry_locals[index].clone() else {
                continue;
            };

            for inst in &block.insts {
                match inst {
                    Inst::Const { dst, value } => changed |= widen(&mut values, *dst, const_tag(value)),
                    Inst::Bin { dst, op, lhs, rhs, .. } => {
                        let lhs = values.get(lhs).copied().unwrap_or(Tag::Bottom);
                        let rhs = values.get(rhs).copied().unwrap_or(Tag::Bottom);
                        // Nothing is claimed until both operands have one:
                        // joining in a result computed from `Bottom` would let a
                        // half-finished pass publish a fact it has to take back,
                        // and the join only ever widens.
                        if lhs != Tag::Bottom && rhs != Tag::Bottom {
                            changed |= widen(&mut values, *dst, binary_tag(*op, lhs, rhs));
                        }
                    }
                    Inst::Cmp { dst, .. } => changed |= widen(&mut values, *dst, Tag::Bool),
                    Inst::Un { dst, op, val } => {
                        let tag = match op {
                            UnOp::Not => Tag::Bool,
                            // Negation cannot leave the class its operand is in.
                            UnOp::Neg => match values.get(val).copied().unwrap_or(Tag::Bottom) {
                                other if other.is_number() => other,
                                Tag::Bottom => Tag::Bottom,
                                _ => Tag::Top,
                            },
                        };
                        if tag != Tag::Bottom {
                            changed |= widen(&mut values, *dst, tag);
                        }
                    }
                    Inst::LoadLocal { dst, local } => {
                        let tag = locals.get(local).copied().unwrap_or(Tag::Bottom);
                        if tag != Tag::Bottom {
                            changed |= widen(&mut values, *dst, tag);
                        }
                    }
                    Inst::StoreLocal { local, val } => {
                        let tag = values.get(val).copied().unwrap_or(Tag::Bottom);
                        // A store *replaces* rather than joins: the slot holds
                        // what was last written to it on this path, and joining
                        // would keep a type the variable has moved on from.
                        // Merging across paths happens at the block edge below.
                        locals.insert(*local, tag);
                    }
                    // Shared between units and written by any of them, so no
                    // single function's view is a fact -- but the whole-program
                    // pass (`infer_global_tags`) joins every store to the name
                    // across every unit, and that join is a fact this can seed
                    // from. Absent from the map means `Top`: an imported alias,
                    // or a name nothing stores.
                    Inst::LoadGlobal { dst, name } => {
                        let tag = globals
                            .get(&(module.to_owned(), name.clone()))
                            .copied()
                            .unwrap_or(Tag::Top);
                        changed |= widen(&mut values, *dst, tag)
                    }
                    // An attribute holds whatever was last written to it, from
                    // anywhere; nothing here can narrow that -- except on an
                    // exception, which has exactly two and both are fixed. The
                    // args tuple is built when the instance is, and `__cause__`
                    // is an instance or `None`, which join to nothing useful.
                    Inst::GetAttr { dst, obj, name } => {
                        let receiver = values.get(obj).copied().unwrap_or(Tag::Bottom);
                        let tag = match (receiver, name.as_str()) {
                            (Tag::Bottom, _) => Tag::Bottom,
                            (Tag::Exception, "args") => Tag::Tuple,
                            // A path's two attributes, and `parent` chains:
                            // `p.parent.parent` stays a path all the way down,
                            // which is what keeps the second read off the
                            // instance-attribute path.
                            (Tag::Path, "parent") => Tag::Path,
                            (Tag::Path, "name") => Tag::Str,
                            _ => Tag::Top,
                        };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    // An iterator is opaque here on purpose: what it *is*
                    // depends on the iterable's tag, and codegen is where that
                    // decision lives.
                    //
                    // With one exception, and it is not a special case: a
                    // generator *is* its own iterator, and `iter(g) is g`. The
                    // tag has to survive the step or the loop that reads it back
                    // -- from a block parameter, which is where every loop reads
                    // its iterator -- would see `Top` and count it. That is the
                    // shape `drive` looks for, so losing the tag here means
                    // losing the second loop shape entirely.
                    //
                    // Nothing is claimed until the iterable itself has a tag,
                    // for the reason the arithmetic arms give: `Top` is a
                    // ceiling the join never comes back down from, so answering
                    // it while the operand is still `Bottom` would make every
                    // loop over a generator in a cycle a counted one.
                    Inst::GetIter { dst, iterable } => {
                        match values.get(iterable).copied() {
                            None | Some(Tag::Bottom) => {}
                            Some(Tag::Generator) => {
                                changed |= widen(&mut values, *dst, Tag::Generator)
                            }
                            Some(_) => changed |= widen(&mut values, *dst, Tag::Top),
                        }
                    }
                    Inst::MakeRange { dst, .. } => changed |= widen(&mut values, *dst, Tag::Range),
                    Inst::BuildSeq { dst, tuple, .. } => {
                        let tag = if *tuple { Tag::Tuple } else { Tag::List };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    Inst::BuildMap { dst, .. } | Inst::BuildConstKeyMap { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Dict)
                    }
                    // An element holds whatever was put in it; nothing tracks
                    // what a container's contents are.
                    Inst::Subscript { dst, .. } => changed |= widen(&mut values, *dst, Tag::Top),
                    // A slice of a list is a list and of a tuple a tuple --
                    // `BINARY_SLICE` selects the result tag from the source at
                    // runtime, which is what keeps `args[1:]` a tuple. Anything
                    // else, a string included, is left alone.
                    Inst::Slice { dst, container, .. } => {
                        let tag = match values.get(container).copied().unwrap_or(Tag::Bottom) {
                            Tag::List => Tag::List,
                            Tag::Tuple => Tag::Tuple,
                            // Not yet known rather than unknowable.
                            Tag::Bottom => Tag::Bottom,
                            _ => Tag::Top,
                        };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    Inst::SetSubscript { .. } => {}
                    Inst::ListExtend { .. } | Inst::ListAppend { .. } => {}
                    Inst::SetAttr { .. } => {}
                    Inst::StoreGlobal { .. } => {}
                    Inst::MakeFunction { dst, .. } => changed |= widen(&mut values, *dst, Tag::Number),
                    // Interprocedural, and not modelled: the emitter has
                    // `function_return_tags` for this and the IR has no
                    // equivalent yet.
                    // What the callee was proved to return, where the whole
                    // program agrees. This is what lets `child_of(root, \"a\")`
                    // come back a path rather than `Top`, and so what keeps the
                    // `.exists()` after it on the path emitter.
                    Inst::CallStatic { dst, func: callee, .. } => {
                        let qualname = qualify(module, callee);
                        let tag = returns
                            .get(&qualname)
                            .copied()
                            .unwrap_or(Tag::Top);
                        changed |= widen(&mut values, *dst, tag)
                    }
                    // Building one is the only way to get a generator, so this
                    // is where the tag comes from -- and `GetIter` needs it to
                    // tell a counted loop from driving a generator.
                    Inst::MakeGenerator { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Generator)
                    }
                    // A method on a receiver the lattice settled is a *builtin*
                    // method, and those have fixed result types. A user method
                    // is `Top` -- except the one fact the receiver cannot
                    // decide, which the lowerer put on the instruction: a name
                    // every class implements with a generator builds one
                    // whichever class it turns out to be.
                    Inst::CallMethod { dst, obj, name, generator, .. } => {
                        let tag = match generator {
                            true => Tag::Generator,
                            false => {
                                let receiver = values.get(obj).copied().unwrap_or(Tag::Bottom);
                                method_result(receiver, name)
                            }
                        };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    // The one call whose result type is known.
                    Inst::Construct { dst, .. } => changed |= widen(&mut values, *dst, Tag::Object),
                    Inst::CallBuiltin { dst, builtin, .. } => {
                        changed |= widen(&mut values, *dst, builtin_tag(*builtin))
                    }
                    // Both render text, whatever they were handed.
                    Inst::FormatValue { dst, .. } | Inst::BuildString { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Str)
                    }
                    // A placeholder in every case but one -- an imported class
                    // is carried as a real `TAG_CLASS` value -- and which it is
                    // depends on the compile's symbol table rather than on
                    // anything here.
                    Inst::Import { dst, .. } | Inst::ImportFrom { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Top)
                    }
                    // The registry declared these where the lowerer read them,
                    // so the fact travels on the instruction rather than needing
                    // a view of the registry here.
                    Inst::ModuleMember { dst, tag, .. } | Inst::CallStdlib { dst, tag, .. } => {
                        changed |= widen(&mut values, *dst, *tag)
                    }
                    // What makes `except E as e:` bind something whose `e.args`
                    // and `str(e)` resolve: the emitter reaches those through
                    // the exception tables on a known tag, and without one here
                    // the IR path would fall back on every handler body.
                    Inst::Catch { dst } | Inst::MakeExc { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Exception)
                    }
                    Inst::ExcClass { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::ExcClass)
                    }
                    // `__exit__` returning false is what re-raises an exception
                    // from the body, and pyib's always does.
                    Inst::ContextExit { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Bool)
                    }
                    Inst::ExcMatches { dst, .. } => changed |= widen(&mut values, *dst, Tag::Bool),
                    Inst::SetCause { .. }
                    | Inst::Raise { .. }
                    | Inst::Reraise
                    | Inst::ExcHandled => {}
                }
            }

            // The element `ForIter` produces is bound in the body and is not
            // carried by any edge, so it is seeded here rather than by the loop
            // below. Nothing tracks what a container holds, so it is `Top`.
            if let Terminator::ForIter { element, .. } = &block.term {
                changed |= widen(&mut values, *element, Tag::Top);
            }

            // Hand the block's locals and its edge arguments to each successor,
            // the exceptional edge included: a handler's parameters arrive from
            // whichever block raised, so leaving that edge out would leave them
            // `Bottom` -- which reads as unreachable rather than as unknown.
            let mut outgoing = block.term.edges();
            if let Some(handler) = &block.handler {
                outgoing.push((handler.block, handler.args.as_slice()));
            }
            for (target, args) in outgoing {
                let successor = target.0 as usize;
                for (arg, param) in args.iter().zip(&func.blocks[successor].params) {
                    let tag = values.get(arg).copied().unwrap_or(Tag::Bottom);
                    if tag != Tag::Bottom {
                        changed |= widen(&mut values, *param, tag);
                    }
                }
                match &mut entry_locals[successor] {
                    Some(existing) => {
                        for (local, tag) in &locals {
                            let merged =
                                existing.get(local).copied().unwrap_or(Tag::Bottom).join(*tag);
                            if existing.get(local).copied() != Some(merged) {
                                existing.insert(*local, merged);
                                changed = true;
                            }
                        }
                    }
                    slot @ None => {
                        *slot = Some(locals.clone());
                        changed = true;
                    }
                }
            }

            // A value returned is not passed anywhere, so `Return` needs nothing
            // here; `Unset` cannot reach a pass, because the verifier rejects it.
            debug_assert!(!matches!(block.term, Terminator::Unset));
        }
        if !changed {
            break;
        }
    }

    TagInfo { values }
}

/// Infer one tag per module global, joined over every store in every unit.
///
/// This is the interprocedural half the per-function pass cannot do: a global's
/// type is whatever *any* unit writes to it, so it is only knowable with all the
/// units in hand. A store's value tag may itself depend on a global load, so
/// this is a fixpoint too -- each round re-infers every function against the
/// globals learned so far, then widens each global by the stores that produced.
///
/// Only ever widens, so it terminates for the same reason the inner pass does:
/// the lattice has finite height. `units` pairs each function with its module,
/// because a global's key is `(module, name)`.
pub fn infer_global_tags(units: &[(String, Func)]) -> GlobalTags {
    let mut globals = GlobalTags::new();
    // Seed every name any unit stores with `Bottom`, for the reason
    // `infer_param_tags` seeds parameters that way: a missing entry reads `Top`,
    // and a global whose value depends on *another* global would be joined at
    // `Top` on the first round, before that other one was inferred -- a ceiling
    // the join never comes back down from. `b = a[1:]` is exactly that shape,
    // and it left `b` unknown in `table_growth.py` however many rounds ran.
    for (module, func) in units {
        for block in &func.blocks {
            for inst in &block.insts {
                if let Inst::StoreGlobal { name, .. } = inst {
                    globals.insert((module.clone(), name.clone()), Tag::Bottom);
                }
            }
        }
    }
    for _ in 0..MAX_PASSES {
        let mut changed = false;
        for (module, func) in units {
            let tags = infer_tags_with_globals(func, module, &globals);
            for block in &func.blocks {
                for inst in &block.insts {
                    if let Inst::StoreGlobal { name, val } = inst {
                        let tag = tags.tag(*val);
                        // A store whose value the pass has no tag for yet
                        // (`Bottom`) claims nothing: joining it in would be a
                        // no-op, and it will be revisited next round once the
                        // value has one.
                        if tag != Tag::Bottom {
                            let key = (module.clone(), name.clone());
                            let existing = globals.get(&key).copied().unwrap_or(Tag::Bottom);
                            let joined = existing.join(tag);
                            if joined != existing {
                                globals.insert(key, joined);
                                changed = true;
                            }
                        }
                    }
                }
            }
        }
        if !changed {
            break;
        }
    }
    globals
}
