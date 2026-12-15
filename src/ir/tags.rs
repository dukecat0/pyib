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

use super::symbols::Symbols;
use super::types::{BinOp, Builtin, Const, Func, Inst, LocalId, Terminator, UnOp, ValueId};
use std::collections::{BTreeSet, HashMap, HashSet};

/// A module-level binding's inferred tag, keyed by `(module, bare name)`.
///
/// The pair is the key because a global's name is module-local: two modules may
/// each define `x`, and joining their stores would invent a type neither has.
/// Imported names alias across modules and so miss here, which only costs a
/// specialisation -- the read falls back to `Top`, never to a wrong tag.
pub type GlobalTags = HashMap<(String, String), Tag>;
/// The element type of a global sequence, keyed `(module, name)`. Parallel to
/// `GlobalTags`, but for the one fact a `Subscript` reads rather than the value
/// itself: a global list of functions stays a list of functions however many
/// calls intervene.
pub type GlobalElems = HashMap<(String, String), Tag>;

/// A parameter's inferred tag, keyed by `(function qualname, parameter index)`.
///
/// A parameter arrives holding whatever the callers pass, so its type is only
/// knowable with every call site in hand -- the same interprocedural shape as
/// globals, joined over arguments rather than stores. A function nothing calls,
/// or one reached only through method dispatch, never appears here and keeps
/// `Top`, which is exactly the conservative answer.
pub type ParamTags = HashMap<(String, usize), Tag>;
/// The element type of a parameter that is a sequence, keyed like `ParamTags`.
///
/// `ParamTags` says `xs` is a list; this says a list *of what*. The pair is the
/// same one `GlobalTags`/`GlobalElems` make for a module binding, and it is
/// needed for the same reason: a subscript reads an element, so without it
/// every `xs[i]` in a function that took `xs` as an argument is unknown -- and
/// with it, `xs[i] + ":"` is a string concatenation the emitter can name, which
/// is what makes it an allocation site a region can free.
pub type ParamElems = HashMap<(String, usize), Tag>;

/// The tag of each *position* of a tuple parameter, agreed over every call site.
///
/// `ParamElems` cannot answer this and never could: it carries one tag for a
/// whole sequence, which is the right shape for a list and the wrong one for a
/// tuple, whose entire purpose is that position 0 and position 1 hold different
/// things. `def part(i_u): i, u = i_u` therefore read both halves as `Bottom`,
/// and `Bottom` operands are what expand five arithmetic operators into a
/// runtime type dispatch -- DESIGN.md#performance finding 10.
///
/// Keyed and joined exactly as `ParamElems` is, with one simplification a list
/// does not get: **a tuple is immutable**, so handing one to a callee cannot
/// invalidate what the caller knew about it. There is no `arg_tuples` shadow
/// map here for the same reason `ParamElems` needs `arg_elems`.
pub type ParamTupleElems = HashMap<(String, usize), Vec<Position>>;

/// One position of a tuple whose length is known: its tag, and the element
/// type when that position is a sequence -- so `i, u = i_u` hands `u` the
/// element type the caller's list had, not just the fact that it is a list.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Position {
    pub tag: Tag,
    pub elem: Option<Tag>,
}

impl Position {
    /// Two paths' views of one position. Element types are agreed rather than
    /// joined, as `ParamElems` are: a disagreement is no answer.
    pub fn join(self, other: Position) -> Position {
        Position {
            tag: self.tag.join(other.tag),
            elem: if self.elem == other.elem { self.elem } else { None },
        }
    }
}

/// The functions a parameter can hold, when every caller passes one this pass
/// can name.
///
/// `ParamTags` says a parameter is `Tag::Function`; this says *which* function,
/// which is what turns `func((i, u))` from a call the fixpoint cannot follow
/// into one it can. Joined by **union** rather than agreement -- two callers
/// passing two different functions is not a disagreement, it is a parameter
/// that holds either -- and dropped entirely when any caller passes something
/// unnameable, because a partial set is worse than none: contributing some of a
/// callee's call sites to its parameter tags claims an agreement the missing
/// site does not share.
///
/// Only names in `followable_functions` may be used through this. See the note
/// there for why the set is not enough on its own.
pub type ParamCallees = HashMap<(String, usize), BTreeSet<String>>;
/// What each function returns, by qualified name. Joined over every `Return` in
/// the function, so a callee that returns a string on one path and a number on
/// another is `Top` -- the join is the whole point, because the *optimistic*
/// version of this fact is what the emitter carries and what cannot be trusted
/// to decide anything (see DESIGN.md, *Stage 4*).
pub type ReturnTags = HashMap<String, Tag>;
/// The element type of what a function returns, keyed like `ReturnTags`.
///
/// `ReturnTags` and `ParamElems`'s reason, one hop earlier: `names =
/// build_names(64)` is where a list's element type is most often lost, because
/// the list is *built* in the callee and every caller sees only the return.
pub type ReturnElems = HashMap<String, Tag>;
/// The parameters a function may change the contents of, keyed like
/// `ParamTags`.
///
/// Handing a list to a callee is what makes the caller forget what it holds:
/// the callee may append something else, and nothing at the call site says
/// otherwise. That rule costs the common shape everything --
/// `names = build(); aggregate(names); parse(names)` loses the element type at
/// the *first* call and never gets it back -- so this is the summary that says
/// which calls actually need to forget. A parameter is in here unless the
/// callee provably only reads it.
pub type ParamMutations = HashSet<(String, usize)>;
/// An instance attribute's inferred tag, keyed by the attribute's *bare name*.
///
/// By name and not by class, because the lattice does not track which class an
/// instance is -- `Tag::Object` is deliberately classless, since the slot table
/// is indexed by class id at runtime. So the join is over every `SetAttr` in
/// the program that writes that name, wherever it is, and it is right for the
/// same reason the global join is: two classes that disagree about `items`
/// join to `Top`, which is the answer that claims nothing.
///
/// This is what an unsettled receiver cost. `self.items` was `Top` however
/// plainly `__init__` assigned a `set()` to it, so every operation on one was
/// dispatched on a runtime tag -- and where an arm was missing, on a guess.
/// Three of those guesses were wrong answers: `len(self.items)` read a set's
/// row id out of the *list* table, `self.items.add(x)` reached a Tk menu's
/// `add` in a program with no GUI, and `s & other` multiplied two row ids.
/// Every one of them is decided by this map.
///
/// A name is absent -- and so reads `Top` -- when anything other than a store
/// could produce it: a method, a property, a class constant, or a name some
/// builtin type reads as an attribute. See `infer_attr_tags`.
/// The units a bare method name can dispatch to, for the names whose every call
/// site is visible. Built by `Program::closed_methods`.
pub type MethodTargets = HashMap<String, Vec<String>>;

#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct AttrTags {
    tags: HashMap<String, Tag>,
    /// The element type of an attribute that holds a sequence, joined over
    /// every store and every `append` in the program, and absent when anything
    /// could put something else in -- `GlobalElems`' rules, applied to a name
    /// rather than to a module binding.
    ///
    /// Read only when the attribute's own tag is a sequence, which is what
    /// makes joining the stores enough: an attribute two classes disagree about
    /// is `Top`, and a `Top` attribute never reaches this map's answer.
    elems: HashMap<String, Tag>,
}

impl AttrTags {
    pub fn new() -> Self {
        Self::default()
    }

    /// What the attribute holds, or `None` where this pass claims nothing.
    pub fn tag(&self, name: &str) -> Option<Tag> {
        self.tags.get(name).copied()
    }

    /// What a sequence attribute holds *elements* of, on the same terms.
    pub fn element(&self, name: &str) -> Option<Tag> {
        self.elems.get(name).copied()
    }

    /// Drop the names the fixpoint never settled, so a reader sees `Top`.
    ///
    /// `Bottom` is the seed the fixpoint ascends from -- see `attr_seed` -- so
    /// it survives every round and means "nothing has claimed this yet". Once
    /// the rounds stop, nothing ever will.
    pub fn settle(&mut self) {
        self.tags.retain(|_, tag| *tag != Tag::Bottom);
        self.elems.retain(|_, tag| *tag != Tag::Bottom);
        let named: HashSet<&String> = self.tags.keys().collect();
        let orphans: Vec<String> =
            self.elems.keys().filter(|name| !named.contains(name)).cloned().collect();
        for name in orphans {
            self.elems.remove(&name);
        }
    }
}

/// What a value is known to be.
///
/// `Int` and `Float` sit under `Number`: all three guarantee a raw numeric
/// payload. `BigInt` instead indexes heap storage and joins these at `Top`. `Bool`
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
    /// A heap/root-bearing integer, never a machine numeric payload.
    BigInt,
    Float,
    /// Machine `Int` joined with `Float`, never a heap integer.
    Number,
    /// A Python `int` of either representation: an inline `Int` or a heap
    /// `BigInt`. What integer arithmetic produces, since even two small
    /// operands can promote. Not under `Number` -- the payload may be a heap
    /// handle, not a number -- and not a raw-f64 proof for any consumer; its
    /// use is ruling out every non-integer runtime tag, so an emitter can
    /// keep only the inline-integer and BigInt arms of its dispatch.
    Integer,
    Bool,
    Str,
    Bytes,
    List,
    Tuple,
    Dict,
    /// A `set`. Its own tag rather than a flavour of `Dict` because everything
    /// downstream keys on it: membership goes to a hash probe rather than a
    /// scan, iteration goes through `pyib_set_to_list`, and printing has to
    /// brace it. See runtime/sets.c for why it is not a dict without values.
    Set,
    Range,
    /// A `numpy` array. Its own tag because nothing downstream can treat it as
    /// a sequence: its elements are a dense C buffer rather than pyib values,
    /// an operator between two of them is elementwise rather than a
    /// concatenation, and `a == b` gives an *array* where every other tag gives
    /// a bool. See DESIGN.md, *Arrays*.
    Array,
    NumpyDtype,
    /// A Python `complex`. Its own tag because its payload is a table id (two
    /// number columns in `runtime/containers.c`), not a number payload -- an
    /// arithmetic operator between two of them is a runtime call, and applying
    /// the numeric path would multiply two row ids.
    Complex,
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
    /// attribute storage, so the lattice has to be able to tell one from an
    /// instance -- without this tag, `p.name` and any *class* attribute called
    /// `name` are indistinguishable and both have to be refused.
    Path,
    /// An open file being read, which for pyib is a snapshot of its contents:
    /// what `Path.open()` returns.
    File,
    /// A `csv.writer` or `csv.DictWriter`: a file plus a dialect, and for a
    /// DictWriter a field order too. The payload indexes a runtime table rather
    /// than being the file id, because two things do not fit in one number.
    CsvWriter,
    /// A compiled regular expression, and one match from it. Both are their own
    /// tag rather than `Object`, because every method on either routes to the
    /// `re` emitters by exactly this.
    Pattern,
    Match,
    /// A file open for writing: what `Path.open("w")` returns.
    ///
    /// Separate from `File` because the payload is a different thing — a live
    /// handle in `runtime/files.c` rather than the string id of the contents —
    /// so no method of one is a method of the other. Both are context managers,
    /// which is the one place they are treated alike.
    WFile,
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
    /// A class carried as a value rather than resolved at its load site: what
    /// `Held = Dog`, `return Cat`, or `build(Cat, x)` put on the stack.
    ///
    /// The payload is the class id, so the only meaningful use of a value
    /// wearing this tag is calling it -- and that is exactly what codegen reads
    /// it for: a `CallValue` whose callee the lattice settled as `Class`
    /// constructs an instance of whichever class the payload names.
    Class,
    /// A native built-in type value. It shares the runtime class tag, but a
    /// constructor can return a scalar rather than a user object. Keeping this
    /// distinct prevents instance escape/region rules from claiming its result.
    BuiltinType,
    /// A function carried as a value rather than resolved at its load site: what
    /// `f = work` or `return work` put on the stack.
    ///
    /// The payload is a compile-time index over the program's plain functions,
    /// so the only meaningful use is calling it -- a `CallValue` whose callee the
    /// lattice settled as `Function` runs whichever function the payload names.
    Function,
    /// A function value that carries captured cells. Its own tag rather than a
    /// flavour of `Function` because the payload is a different thing entirely
    /// -- a list id rather than a function index -- and a `CallValue` has to
    /// read the index out of it and hand the cells to the callee.
    Closure,
    /// A Tk widget. The payload is an id into the Tcl path-name table in
    /// `runtime/tcl.c` (`.`, `.w0`, ...). `DESIGN.md#tkinter` Stage 1.
    Widget,
    /// A Tk variable (`StringVar` etc.). The payload is an id into the Tcl
    /// variable table.
    Var,
    /// A Tk image (`PhotoImage`/`BitmapImage`). The payload is an id into the
    /// Tcl image table.
    Image,
    /// An `enum` member. The payload is a packed `(class_index << 16) | member_index`
    /// as a `double` (exact under 2^53). Distinct from `TAG_INT` so
    /// `Color.RED == 1` is `False` for a plain `Enum`; `IntEnum` overrides.
    Enum,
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
            // Either integer representation. `Bool` stays apart: its runtime
            // tag is what prints `True`, so a join with it keeps `Top`.
            (Int | BigInt | Integer, Int | BigInt | Integer) => Integer,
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

/// What every instance attribute in the program holds, joined by name.
///
/// The shape of `infer_global_tags_with_symbols`, one level in: a store names
/// an attribute the way `StoreGlobal` names a global, and the join over all of
/// them is the only thing true at a read. It runs *after* the global, parameter
/// and return fixpoints rather than inside them, which costs precision when an
/// attribute is assigned from another attribute (`self.b = self.a` reads `Top`
/// on the round that matters) and buys a pass whose cost does not multiply.
///
/// Three exclusions, and each of them is a wrong answer that would otherwise be
/// available:
///
/// * a name any class body binds as a **method, property or class constant**.
///   `p.name` on a class with a `name` property is a call, not a slot read, and
///   the join would hand it the type of an unrelated `self.name = ...`.
/// * a name any builtin type reads as an **attribute**. The receiver of a
///   `GetAttr` the lattice could not settle may be a `Path`, a complex, an
///   exception -- `p.name` again -- and those attributes are the builtins
///   table's answer, not this one's. Method names are deliberately *not*
///   excluded: `s.upper()` lowers to a `CallMethod` rather than a `GetAttr`, so
///   an attribute called `items` is never confused with `dict.items`, and
///   excluding it would give up the very shape this exists for -- a set behind
///   an attribute, whose `update` was being emitted as a *list*'s and silently
///   did nothing.
/// * a name **nothing stores**, which simply never enters the map.
pub fn infer_attr_tags(
    units: &[(String, Func)],
    globals: &GlobalTags,
    global_elems: &GlobalElems,
    params: &ParamTags,
    param_elems: &ParamElems,
    param_mutations: &ParamMutations,
    returns: &ReturnTags,
    return_elems: &ReturnElems,
    seed: &AttrTags,
    methods: &MethodTargets,
    symbols: &Symbols,
) -> AttrTags {
    // The working set is the seed's own names: `attr_seed` decided, before any
    // tag was read, which names a store can be the only source of, and every
    // round since has carried that set forward minus the ones it had to give
    // up. A name outside it is missing from the map, and `GetAttr` reads `Top`
    // for a missing name -- which is what "this pass claims nothing" means.
    let mut attrs: AttrTags = seed.clone();
    // The names whose element type nothing may claim: one place mutating the
    // sequence behind the join's back is enough, and the read that would be
    // wrong is usually somewhere else entirely. `GlobalElems` computes exactly
    // this for a module binding; the rules are that function's, applied to an
    // attribute name. Structural, so it is settled once rather than per round.
    let unnamed: HashSet<String> = units
        .iter()
        .flat_map(|(_, func)| attrs_with_unnamed_mutations(func))
        .collect();
    for name in &unnamed {
        attrs.elems.remove(name);
    }
    // The lattice has height four; the bound only stops a malformed program
    // spinning, matching every other fixpoint here.
    const MAX_PASSES: usize = 8;
    // Recorded per round and applied once the rounds stop, never in the middle
    // of them: on the first round nothing has a tag yet, so *every* name looks
    // unsettled, and dropping one there would drop it for good.
    let mut unsettled: HashSet<String> = HashSet::new();
    let mut unnamed_stores: HashSet<String> = HashSet::new();
    let mut progress = crate::telemetry::Analysis::new("attribute_tags");
    for _ in 0..MAX_PASSES.max(units.len().saturating_mul(4)) {
        progress.step();
        unsettled.clear();
        unnamed_stores.clear();
        let mut next = AttrTags {
            tags: attrs.tags.keys().map(|name| (name.clone(), Tag::Bottom)).collect(),
            elems: attrs.elems.keys().map(|name| (name.clone(), Tag::Bottom)).collect(),
        };
        for (module, func) in units {
            let tags = infer_tags_full_with_symbols(
                func,
                module,
                globals,
                global_elems,
                params,
                param_elems,
                // This reads only what a `SetAttr` stores, which neither a
                // tuple shape nor a devirtualised callee reaches.
                &ParamTupleElems::new(),
                &ParamCallees::new(),
                param_mutations,
                returns,
                return_elems,
                &attrs,
                methods,
                symbols,
            );
            // What this unit *adds* to a sequence attribute, which no store
            // names: `self.history = []` is the only store, so a join built
            // from stores alone would say the list holds nothing however many
            // positions `self.history.append(pos)` puts in it.
            for (name, element) in attr_element_joins(func, &tags) {
                if let Some(entry) = next.elems.get_mut(&name) {
                    *entry = entry.join(element);
                }
            }
            for block in &func.blocks {
                for inst in &block.insts {
                    let Inst::SetAttr { name, val, .. } = inst else {
                        continue;
                    };
                    // The element type, joined the same way as the tag below.
                    // A store of a sequence whose elements this pass cannot name
                    // gives the name up: joining only the stores it *can* name
                    // would answer `Str` for an attribute another store fills
                    // with ints.
                    if next.elems.contains_key(name) {
                        match tags.element_of(*val) {
                            Some(element) if element != Tag::Bottom => {
                                let entry = next.elems.get_mut(name).expect("checked above");
                                *entry = entry.join(element);
                            }
                            // An empty literal names no element and adds none:
                            // `self.neighbours = []` says nothing about what
                            // the appends later put in it, and the appends are
                            // joined in above.
                            Some(_) => {}
                            None if matches!(tags.tag(*val), Tag::List | Tag::Tuple) => {
                                unnamed_stores.insert(name.clone());
                            }
                            None => {}
                        }
                    }
                    let Some(entry) = next.tags.get_mut(name) else {
                        continue;
                    };
                    let tag = tags.tag(*val);
                    // A store whose value no rule reached gives the *name* up,
                    // and gives it up for good -- it is dropped here, so it is
                    // not in the next round's working set and every reader sees
                    // `Top` from now on. A class with `self.best = None` in
                    // `__init__` and `node.best = child` somewhere the pass
                    // cannot follow must not read `None` for an attribute that
                    // holds an instance. Codon's `go` is that program, and the
                    // wrong answer was a compile refusal on `self.bestchild.pos`
                    // -- loud, but wrong.
                    if tag == Tag::Bottom {
                        unsettled.insert(name.clone());
                        continue;
                    }
                    *entry = entry.join(tag);
                }
            }
        }
        // Only ever widens within the working set, so equality is the fixpoint.
        if next == attrs {
            progress.settled();
            break;
        }
        attrs = next;
    }
    // A name a store gave up on claims nothing at all; one whose *elements* a
    // store could not name keeps its tag and loses only the element type.
    if !progress.converged() { return AttrTags::default(); }
    attrs.tags.retain(|name, _| !unsettled.contains(name));
    attrs.elems.retain(|name, _| !unsettled.contains(name) && !unnamed_stores.contains(name));

    attrs
}

/// Attribute names this unit could change the elements of without saying what
/// it put in.
///
/// `globals_with_unnamed_mutations`, keyed by attribute name instead of by
/// module binding, and with the same rules -- a method that is not provably
/// element-preserving, a subscript store, handing the sequence to a callee,
/// aliasing it into a local or a global, or returning it. Keying by *name*
/// rather than by receiver is what makes an alias through another instance
/// (`self.board.squares.append(x)`) a mutation of `squares` like any other.
fn attrs_with_unnamed_mutations(func: &Func) -> HashSet<String> {
    let mut attr_of: HashMap<ValueId, &str> = HashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::GetAttr { dst, name, .. } = inst {
                attr_of.insert(*dst, name.as_str());
            }
        }
    }
    let mut unnamed: HashSet<String> = HashSet::new();
    if attr_of.is_empty() {
        return unnamed;
    }
    let poison = |value: &ValueId, unnamed: &mut HashSet<String>| {
        if let Some(name) = attr_of.get(value) {
            unnamed.insert((*name).to_owned());
        }
    };
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                Inst::CallMethod { obj, name, .. } => match name.as_str() {
                    "append" | "extend" | "sort" | "reverse" | "pop" | "remove" | "clear"
                    | "index" | "count" | "copy" | "keys" | "values" | "items" | "get" => {}
                    _ => poison(obj, &mut unnamed),
                },
                // `xs[i] = v` is *not* here: it names what goes in, so it is a
                // join below rather than a mutation with no name -- which is
                // the whole difference between `self.empties[i] = pos` being
                // readable and not. A slice store puts a whole sequence in and
                // this scan reads no tags, so it stays a refusal.
                Inst::SetSlice { container, .. } => poison(container, &mut unnamed),
                _ => {}
            }
            // A builtin is left out: not one of them mutates a sequence it is
            // given -- `list` and `sorted` copy, `len` and `sum` read -- and
            // counting `len(square.neighbours)` as an unnamed mutation is what
            // took the element type off an attribute the program only reads.
            // A stdlib call is not left out: `random.shuffle(xs)` is one.
            if !matches!(inst, Inst::CallBuiltin { .. }) {
                for argument in mutable_arguments(inst) {
                    poison(argument, &mut unnamed);
                }
            }
            match inst {
                Inst::StoreGlobal { val, .. } | Inst::StoreLocal { val, .. } => {
                    poison(val, &mut unnamed)
                }
                // Storing one attribute into another aliases the sequence under
                // a second name, and this pass follows neither name's mutations
                // to the other.
                Inst::SetAttr { val, .. } => poison(val, &mut unnamed),
                _ => {}
            }
        }
        if let Terminator::Return(value) = &block.term {
            poison(value, &mut unnamed);
        }
    }
    unnamed
}

/// What each sequence attribute this unit adds to is thereby known to hold.
///
/// `global_element_joins` for an attribute name: `append` and `extend` say what
/// goes in, and joining it is what gives `self.history = []` filled by
/// `self.history.append(pos)` an element type at all.
fn attr_element_joins(func: &Func, tags: &TagInfo) -> Vec<(String, Tag)> {
    let mut attr_of: HashMap<ValueId, &str> = HashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::GetAttr { dst, name, .. } = inst {
                attr_of.insert(*dst, name.as_str());
            }
        }
    }
    let mut found: Vec<(String, Tag)> = Vec::new();
    if attr_of.is_empty() {
        return found;
    }
    let claim = |value: &ValueId, element: Tag, found: &mut Vec<(String, Tag)>| {
        // `Bottom` claims nothing, exactly as it does in the store join: the
        // value has no tag *yet*, and the round after this one will have it.
        if element == Tag::Bottom {
            return;
        }
        if let Some(name) = attr_of.get(value) {
            found.push(((*name).to_owned(), element));
        }
    };
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                Inst::CallMethod { obj, name, args, .. } if name == "append" => {
                    if let Some(value) = args.first() {
                        claim(obj, tags.tag(*value), &mut found);
                    }
                }
                Inst::CallMethod { obj, name, args, .. } if name == "extend" => {
                    // Only when the source's element type is known; an unknown
                    // one is what `attrs_with_unnamed_mutations` is for.
                    if let Some(source) = args.first() {
                        if let Some(element) = tags.element_of(*source) {
                            claim(obj, element, &mut found);
                        }
                    }
                }
                // `self.empties[i] = pos` says what the sequence now holds as
                // plainly as an append does.
                Inst::SetSubscript { container, value, .. } => {
                    claim(container, tags.tag(*value), &mut found)
                }
                _ => {}
            }
        }
    }
    found
}

/// Every instance attribute the program stores, seeded `Bottom`.
///
/// The starting point of the attribute fixpoint, and the reason it can start
/// anywhere but `Top`. A name is in here unless something other than a store to
/// an instance could produce it -- see `AttrTags` for that list -- and the
/// three exclusions are structural, so they are settled once, here, rather than
/// on every round.
///
/// `Bottom` is "no store counted yet", the same seed `infer_param_tags` gives a
/// parameter, and for the same reason: an attribute and a parameter can each be
/// the other's only source. `square.move(self.color)` gives `move`'s parameter
/// the tag of the attribute `color`, and `self.color = color` gives the
/// attribute the tag of the parameter. Start both at `Top` and the pair is
/// already a fixpoint, one that answers nothing; start at `Bottom` and the
/// `EMPTY` also stored there carries the pair to `Int`.
pub fn attr_seed(units: &[(String, Func)], symbols: &Symbols) -> AttrTags {
    let mut refused: HashSet<String> = HashSet::new();
    let mut stored: HashSet<String> = HashSet::new();
    for (_, func) in units {
        let literal = |value: &ValueId| func.blocks.iter().flat_map(|block| &block.insts).find_map(|inst| match inst {
            Inst::Const { dst, value: Const::Str(text) } if dst == value => Some(text.clone()),
            _ => None,
        });
        for block in &func.blocks {
            for inst in &block.insts {
                // A store whose attribute name is only known at run time can
                // write any attribute with any value, so no store-site join
                // is an answer for any name: the whole map is given up.
                // `setattr(obj, name, v)` with a variable name, `object.
                // __setattr__` with one, and `super().__setattr__`, which
                // reaches either a raw by-name store or some override.
                let runtime_named = match inst {
                    Inst::CallBuiltin { builtin: Builtin::SetAttr, .. } => true,
                    Inst::CallSuper { name, .. } => name == "__setattr__",
                    Inst::CallMethod { name, args, .. } if name == super::lower::OBJECT_SETATTR => {
                        args.first().and_then(literal).is_none()
                    }
                    // `obj.x = v` through the `__setattr__` protocol (see
                    // `lower_attribute_store`). A receiver whose class does not
                    // override it gets the raw write of `x`, which no `SetAttr`
                    // records, so the join cannot claim `x`.
                    Inst::CallMethod { name, args, .. } if name == "__setattr__" => {
                        match args.first().and_then(literal) {
                            Some(attribute) => {
                                refused.insert(attribute);
                                false
                            }
                            None => true,
                        }
                    }
                    _ => false,
                };
                if runtime_named {
                    return AttrTags::default();
                }
                let Inst::SetAttr { name, .. } = inst else {
                    continue;
                };
                if symbols.is_class_member(name) || super::builtins::any_type_has_attribute(name) {
                    refused.insert(name.clone());
                } else {
                    stored.insert(name.clone());
                }
            }
        }
    }
    let tags: HashMap<String, Tag> = stored
        .into_iter()
        .filter(|name| !refused.contains(name))
        .map(|name| (name, Tag::Bottom))
        .collect();
    AttrTags { elems: tags.clone(), tags }
}

/// One tag per value, as inferred over a whole function.
#[derive(Clone, Debug, Default)]
pub struct TagInfo {
    pub iterations: usize,
    pub converged: bool,
    values: HashMap<ValueId, Tag>,
    /// The element type of a sequence value, when every element agrees. Not part
    /// of `tag()` because a list's tag is `List`; this is what a `Subscript` on
    /// it reads back.
    elems: HashMap<ValueId, Tag>,
    /// The element type an argument had *as it was handed to a call*.
    ///
    /// A separate map because `elems` cannot answer this: passing a list to a
    /// callee drops its element type, since the callee may append something
    /// else (see `mutable_arguments`), so by the end of the pass the fact is
    /// gone from `elems` for every argument. It is still the right answer for
    /// the *callee's parameter*, which holds what the caller passed on entry --
    /// which is what `ParamElems` is joined from.
    arg_elems: HashMap<ValueId, Tag>,
    /// The per-position tags of a tuple value whose length is known. Read by a
    /// subscript at a constant index, and by `infer_param_tags` at a call site.
    tuples: HashMap<ValueId, Vec<Position>>,
    /// The functions a value can be, when it is a function reference or was
    /// carried from one. Read by `infer_param_tags` to follow a `CallValue`.
    callees: HashMap<ValueId, BTreeSet<String>>,
}

impl TagInfo {
    pub fn refine(&mut self, facts: HashMap<ValueId, Tag>) { self.values.extend(facts); }
    pub fn finalize(&mut self, func: &Func) {
        let mut pending = vec![super::types::BlockId(0)];
        let mut reachable = HashSet::new();
        while let Some(id) = pending.pop() {
            if !reachable.insert(id) { continue; }
            let Some(block) = func.blocks.get(id.0 as usize) else { continue; };
            pending.extend(block.term.successors());
            pending.extend(block.handler.iter().map(|h| h.block));
            for value in block.params.iter().copied().chain(block.insts.iter().filter_map(Inst::defined_value)) {
                let tag = self.values.entry(value).or_insert(Tag::Top);
                if *tag == Tag::Bottom { *tag = Tag::Top; }
            }
        }
    }
    /// What `value` is known to be.
    ///
    /// Internal inference may use `Bottom` for unsettled values. Program's
    /// finalized result uses `Top` for unknown reachable values and `Bottom`
    /// for unreachable code. Consumers require a specific proven tag before
    /// specializing, rather than interpreting absence as a proof.
    pub fn tag(&self, value: ValueId) -> Tag {
        self.values.get(&value).copied().unwrap_or(Tag::Bottom)
    }

    /// Seed a tag directly, for a test with no program around it.
    ///
    /// The passes derive every tag from the unit they run on, and a hand-built
    /// `Func` has no imports and no registry -- so there is no way to make one
    /// of its values an *array* except to say so. Test-only for exactly that
    /// reason: nothing in the compiler may set a tag it did not infer.
    #[cfg(test)]
    pub fn seed(&mut self, value: ValueId, tag: Tag) {
        self.values.insert(value, tag);
    }

    /// The element type of `value` when the pass proved it is a sequence whose
    /// elements all agree. `None` otherwise.
    pub fn element_of(&self, value: ValueId) -> Option<Tag> {
        self.elems.get(&value).copied()
    }

    /// The element type `value` held where it was passed to a call.
    ///
    /// `element_of` is `None` for such a value by construction -- the call
    /// clears it -- so this is the only way to ask what the callee's parameter
    /// receives. See `arg_elems`.
    /// The tags of `value`'s positions, when it is a tuple the pass could size.
    ///
    /// No `_at_call` twin: a tuple cannot be mutated, so what a caller knew
    /// about one is still true after it is handed on.
    pub fn tuple_of(&self, value: ValueId) -> Option<&[Position]> {
        self.tuples.get(&value).map(Vec::as_slice)
    }

    /// The functions `value` can be. `None` means the pass cannot name them,
    /// which is not the same as "none" -- a caller must treat it as unknown.
    pub fn callees_of(&self, value: ValueId) -> Option<&BTreeSet<String>> {
        self.callees.get(&value)
    }

    pub fn element_at_call(&self, value: ValueId) -> Option<Tag> {
        self.arg_elems.get(&value).copied()
    }
}

fn const_tag(value: &Const) -> Tag {
    match value {
        Const::None => Tag::None,
        Const::Bool(_) => Tag::Bool,
        Const::Int(_) => Tag::Int,
        Const::BigInt(_) => Tag::BigInt,
        Const::Float(_) => Tag::Float,
        // `del x`'s unset marker: never read as a value -- a read raises
        // first -- so it claims nothing about what the local holds.
        Const::Str(text) if text == super::lower::UNSET_MARK => Tag::Top,
        Const::Str(_) => Tag::Str,
        Const::Complex(_, _) => Tag::Complex,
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
        Builtin::Abs => Tag::Number,
        Builtin::Sum => Tag::Top,
        // `min`/`max` return an element, which may be a string.
        Builtin::Min | Builtin::Max => Tag::Top,
        Builtin::Bool => Tag::Bool,
        Builtin::List | Builtin::Reversed => Tag::List,
        Builtin::Tuple => Tag::Tuple,
        Builtin::Print => Tag::None,
        // Never actually reached: the process is gone. `None` because that is
        // what the value left on the stack has to be tagged as, and because it
        // is what CPython's `exit` would return if it returned.
        Builtin::Exit => Tag::None,
        // Settled from the mode argument instead -- see the `CallBuiltin` arm.
        Builtin::Open => Tag::File,
        // Always a fresh list: `sorted` and `enumerate` build one, and `zip`
        // builds a list of tuples.
        Builtin::Sorted | Builtin::Enumerate | Builtin::Zip | Builtin::Map => Tag::List,
        // `any`/`all` answer a bool.
        Builtin::Any | Builtin::All => Tag::Bool,
        // `round(x)` is an int; `round(x, n)` follows the argument, so the
        // wider claim covers both.
        Builtin::Round => Tag::Number,
        // int ** int is an int only when the exponent is non-negative, which
        // the lattice cannot see -- `Number` is the widest sound claim.
        Builtin::Pow => Tag::Number,
        Builtin::DivMod => Tag::Tuple,
        Builtin::Dict => Tag::Dict,
        // The same set table; frozenness is a row flag the runtime reads, so
        // the lattice has one set shape, not two.
        Builtin::Set | Builtin::Frozenset => Tag::Set,
        Builtin::Bytes => Tag::Bytes,
        Builtin::Repr => Tag::Str,
        Builtin::IsInstance => Tag::Bool,
        Builtin::Ord => Tag::Int,
        Builtin::Chr | Builtin::Hex | Builtin::Input => Tag::Str,
        Builtin::Complex => Tag::Complex,
            Builtin::Next => Tag::Top,
            Builtin::Type => Tag::Class,
            Builtin::GetAttr => Tag::Top,
            Builtin::SetAttr => Tag::None,
            Builtin::HasAttr => Tag::Bool,
            Builtin::IsSubclass => Tag::Bool,
            Builtin::Iter => Tag::List,
            Builtin::Hash => Tag::Int,
            Builtin::Id => Tag::Int,
            Builtin::Slice => Tag::Top,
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
/// What `Path.open(...)` or `open(...)` gives back, decided by its mode argument.
///
/// No argument is `"r"`, so the common `p.open()` keeps the tag it always had.
/// A mode that is not a literal, or is one pyib does not model, settles as
/// `File` here and is refused at emission — the refusal is the honest answer
/// and it wants a message naming the mode, which this has no way to produce.
fn open_result_from(func: &Func, mode: Option<&ValueId>) -> Tag {
    let Some(mode) = mode else {
        return Tag::File;
    };
    match const_str(func, *mode).and_then(super::builtins::open_mode) {
        Some(mode) => mode.tag(),
        None => Tag::File,
    }
}

/// The text of a string constant, when `value` is defined by one.
///
/// A scan rather than a map because it is asked once per `Path.open` in a
/// program, and building an index for that would cost more than it saves.
fn const_str(func: &Func, value: ValueId) -> Option<&str> {
    func.blocks
        .iter()
        .flat_map(|block| &block.insts)
        .find_map(|inst| match inst {
            Inst::Const { dst, value: Const::Str(text) } if *dst == value => Some(text.as_str()),
            _ => None,
        })
}

fn method_result(receiver: Tag, name: &str) -> Tag {
    // No receiver tag yet, so no answer yet -- not "could be anything".
    if receiver == Tag::Bottom {
        return Tag::Bottom;
    }
    // One table, read here and by codegen's routing and its guard. A wrong
    // claim here is a wrong compile-time route rather than a missed
    // optimisation, which is why it is not written down twice.
    //
    // The reason it is worth having at all: `path.strip().upper()` chains, and
    // without a result tag the second call sees an unknown receiver and the
    // whole unit falls back over a method the first call already proved.
    super::builtins::method_of(receiver, name)
        .map(|method| method.returns)
        .unwrap_or(Tag::Top)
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

pub(crate) fn binary_tag(op: BinOp, lhs: Tag, rhs: Tag) -> Tag {
    // An operand with no tag *yet* is not an operand that could be anything.
    // Answering `Top` here would be a ceiling the join never comes back down
    // from, and the interprocedural fixpoints below run exactly this pass on a
    // half-seeded map -- see `infer_global_tags`.
    if lhs == Tag::Bottom || rhs == Tag::Bottom {
        return Tag::Bottom;
    }
    match op.base() {
        // `+` is the only operator that is not arithmetic: two strings
        // concatenate. Mixed is a TypeError in Python, which pyib does not
        // raise, so nothing is claimed about it.
        BinOp::Add if lhs == Tag::Str && rhs == Tag::Str => Tag::Str,
        BinOp::Mod if lhs == Tag::Str => Tag::Str,
        // `Path("a") / "b"` joins, and the result is a path -- which is what
        // keeps `deep.mkdir()` on the path emitter after two joins. Only with
        // the path on the left, exactly as `emit_binary_op` routes it.
        BinOp::TrueDiv if lhs == Tag::Path => Tag::Path,
        // True division is float even when it divides evenly: `4 / 2` is `2.0`.
        // Of any two ints too, a BigInt included: `int / int` is a float or
        // an `OverflowError`, never an int.
        BinOp::TrueDiv
            if matches!(lhs, Tag::Int | Tag::Bool | Tag::Float | Tag::Number | Tag::Integer | Tag::BigInt)
                && matches!(rhs, Tag::Int | Tag::Bool | Tag::Float | Tag::Number | Tag::Integer | Tag::BigInt) =>
        {
            Tag::Float
        }
        // `int ** int` is an int only when the exponent is non-negative, which
        // the lattice cannot see -- `Number` is the widest sound claim, the
        // same answer the `pow()` builtin gives below.
        BinOp::Pow if lhs.is_number() && rhs.is_number() => Tag::Number,
        // Set algebra: `|`, `&`, `-` and `^` between two sets produce a fresh
        // set. `-` is the one that overlaps with arithmetic, and it is the
        // operand tags that tell the two apart -- there is no separate
        // instruction, because there was no separate opcode.
        BinOp::BitOr | BinOp::BitAnd | BinOp::BitXor | BinOp::Sub
            if lhs == Tag::Set && rhs == Tag::Set =>
        {
            Tag::Set
        }
        // Flag algebra (DESIGN.md#enums Stage 4): `|`, `&`, `^` between two enum
        // members fold to a composite, which is still an enum member. This is
        // what keeps a composite stored in a global tagged through to its
        // later uses.
        BinOp::BitOr | BinOp::BitAnd | BinOp::BitXor
            if lhs == Tag::Enum && rhs == Tag::Enum =>
        {
            Tag::Enum
        }
        // Sequence repetition preserves the sequence kind on either side.
        BinOp::Mul if (lhs == Tag::Tuple && rhs.is_number())
            || (lhs.is_number() && rhs == Tag::Tuple) => Tag::Tuple,
        BinOp::Mul if (lhs == Tag::List && rhs.is_number())
            || (lhs.is_number() && rhs == Tag::List) =>
        {
            Tag::List
        }
        // `xs + ys` on two sequences concatenates, and the result follows the
        // left operand's kind -- a list plus a list is a list. Mixed with a
        // tuple, `Top`: the emitter refuses rather than guesses.
        BinOp::Add if lhs == Tag::List && rhs == Tag::List => Tag::List,
        BinOp::Add if lhs == Tag::Tuple && rhs == Tag::Tuple => Tag::Tuple,
        // Elementwise, and the result is an array whatever the operator --
        // including a comparison, which is the one place in the language where
        // `==` does not give a bool. One array operand is enough: the other
        // broadcasts, which is what makes `a * 2` an array.
        _ if lhs == Tag::Array || rhs == Tag::Array => Tag::Array,
        BinOp::MatMul => Tag::Top,
        // A complex operand makes the result a complex -- `z * 2` included,
        // where the number side is coerced the way CPython's arithmetic does.
        // Ops that have no complex meaning (`%`, `//`, the bitwise set) claim
        // this too and are refused at emission, which is where the message can
        // name the operator.
        _ if lhs == Tag::Complex || rhs == Tag::Complex => Tag::Complex,
        // Even two machine-small integers can promote, so the result is an
        // `Integer` of either representation -- never `Int`, and never
        // `Number`, which is reserved for raw numeric payloads. A `Number`
        // operand may be a float at runtime, so that result stays `Top`.
        BinOp::Add | BinOp::Sub | BinOp::Mul | BinOp::FloorDiv | BinOp::Mod
            if matches!(lhs, Tag::Int | Tag::Bool | Tag::BigInt | Tag::Integer)
                && matches!(rhs, Tag::Int | Tag::Bool | Tag::BigInt | Tag::Integer) => Tag::Integer,
        BinOp::Add | BinOp::Sub | BinOp::Mul | BinOp::FloorDiv | BinOp::Mod
            if matches!(lhs, Tag::Int | Tag::Bool | Tag::BigInt | Tag::Integer | Tag::Number)
                && matches!(rhs, Tag::Int | Tag::Bool | Tag::BigInt | Tag::Integer | Tag::Number) => Tag::Top,
        BinOp::FloorDiv | BinOp::Mod
            if matches!(lhs, Tag::Int | Tag::Bool | Tag::Float | Tag::Number)
                && matches!(rhs, Tag::Int | Tag::Bool | Tag::Float | Tag::Number)
                && (lhs == Tag::Float || rhs == Tag::Float) => Tag::Float,
        // A float on either side makes `+`, `-` and `*` a float, as it does in
        // CPython. Only against a small int, a bool or a raw number: those are
        // numeric payloads, where a BigInt operand is a handle.
        BinOp::Add | BinOp::Sub | BinOp::Mul
            if (lhs == Tag::Float || rhs == Tag::Float)
                && matches!(lhs, Tag::Int | Tag::Bool | Tag::Float | Tag::Number)
                && matches!(rhs, Tag::Int | Tag::Bool | Tag::Float | Tag::Number) => Tag::Float,
        _ if lhs == Tag::Int && rhs == Tag::Int => Tag::Int,
        _ if lhs.is_number() && rhs.is_number() => Tag::Number,
        _ => Tag::Top,
    }
}

#[cfg(test)]
mod division_facts_tests {
    use super::*;

    #[test]
    fn integer_division_results_are_not_raw_numeric_payloads() {
        for op in [BinOp::FloorDiv, BinOp::Mod, BinOp::InPlace("//="), BinOp::InPlace("%=")] {
            let integers = [Tag::Int, Tag::Bool, Tag::BigInt, Tag::Integer];
            for left in integers {
                for right in integers {
                    assert_eq!(binary_tag(op, left, right), Tag::Integer, "{left:?} {op:?} {right:?}");
                }
                assert_eq!(binary_tag(op, left, Tag::Number), Tag::Top, "{left:?} {op:?} Number");
                assert_eq!(binary_tag(op, Tag::Number, left), Tag::Top, "Number {op:?} {left:?}");
            }
            assert_eq!(binary_tag(op, Tag::Integer, Tag::Float), Tag::Top);
            for other in [Tag::Int, Tag::Bool, Tag::Float, Tag::Number] {
                assert_eq!(binary_tag(op, Tag::Float, other), Tag::Float);
                assert_eq!(binary_tag(op, other, Tag::Float), Tag::Float);
            }
            assert_eq!(binary_tag(op, Tag::BigInt, Tag::Float), Tag::Top);
            assert_eq!(binary_tag(op, Tag::Object, Tag::Float), Tag::Top);
            assert_eq!(binary_tag(op, Tag::Bottom, Tag::Int), Tag::Bottom);
        }
        assert_eq!(binary_tag(BinOp::Mod, Tag::Str, Tag::Int), Tag::Str);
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
/// Values this instruction hands to a callee, which may therefore mutate them.
///
/// Not the same question as "which values does this use". A receiver is
/// excluded on purpose — see the call site — and so is everything that only
/// *reads* its operands.
fn mutable_arguments(inst: &Inst) -> &[ValueId] {
    match inst {
        Inst::Bin { op, lhs, .. } if op.is_inplace() => std::slice::from_ref(lhs),
        Inst::CallStatic { args, .. }
        | Inst::CallMethod { args, .. }
        | Inst::CallValue { args, .. }
        | Inst::CallBuiltin { args, .. }
        | Inst::CallStdlib { args, .. }
        | Inst::MakeGenerator { args, .. }
        | Inst::Construct { args, .. }
        | Inst::MakeExc { args, .. } => args,
        // A star call hands the whole sequence over, and the callee sees it as
        // its own arguments.
        Inst::CallStar { sequence, .. } => std::slice::from_ref(sequence),
        _ => &[],
    }
}

/// The arguments of `inst` whose *contents* the callee may change.
///
/// `mutable_arguments` answers "which values does this hand over"; this answers
/// the narrower question the element type actually turns on. A call to a named
/// function is asked position by position, so `aggregate(names, records)` --
/// which only ever subscripts `names` -- leaves the caller knowing what `names`
/// holds. Anything else is every argument, as before: a method, a call through
/// a value, a builtin, a star call and a function this cannot resolve are all
/// targets with no summary to read.
pub fn changed_arguments(
    inst: &Inst,
    module: &str,
    param_mutations: &ParamMutations,
    symbols: &Symbols,
) -> Vec<ValueId> {
    let Inst::CallStatic { func: callee, args, .. } = inst else {
        return mutable_arguments(inst).to_vec();
    };
    let qualname = symbols.resolve(module, callee);
    if !symbols.is_static_callee(&qualname) {
        return args.clone();
    }
    // A callee that did not lower has no entry here and so reads as changing
    // nothing, which would be a stale element type in the caller if it could be
    // observed. It cannot: a unit that did not lower is emitted as a stub that
    // prints its reason and exits, so the call this argument crosses is the end
    // of the program.
    args.iter()
        .enumerate()
        .filter(|(index, _)| param_mutations.contains(&(qualname.clone(), *index)))
        .map(|(_, argument)| *argument)
        .collect()
}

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
    infer_tags_with_globals(func, "", &GlobalTags::new(), &GlobalElems::new())
}

/// Infer a tag for every value in `func`, seeding globals but not parameters.
///
/// `allow(dead_code)`: same as `infer_tags` -- kept for the tests that have a
/// global env but no call graph. The binary reaches `infer_tags_full`.
#[allow(dead_code)]
pub fn infer_tags_with_globals(
    func: &Func,
    module: &str,
    globals: &GlobalTags,
    global_elems: &GlobalElems,
) -> TagInfo {
    infer_tags_full_with_symbols(
        func,
        module,
        globals,
        global_elems,
        &ParamTags::new(),
        &ParamElems::new(),
        &ParamTupleElems::new(),
        &ParamCallees::new(),
        &ParamMutations::new(),
        &ReturnTags::new(),
        &ReturnElems::new(),
        &AttrTags::new(),
        &MethodTargets::new(),
        &Symbols::default(),
    )
}

#[cfg(test)]
pub fn infer_tags_full(
    func: &Func,
    module: &str,
    globals: &GlobalTags,
    global_elems: &GlobalElems,
    params: &ParamTags,
    returns: &ReturnTags,
) -> TagInfo {
    infer_tags_full_with_symbols(
        func,
        module,
        globals,
        global_elems,
        params,
        &ParamElems::new(),
        &ParamTupleElems::new(),
        &ParamCallees::new(),
        &ParamMutations::new(),
        returns,
        &ReturnElems::new(),
        &AttrTags::new(),
        &MethodTargets::new(),
        &Symbols::default(),
    )
}

/// Infer a tag for every value in `func`, seeding each `LoadGlobal` from
/// `globals` under `func`'s module and each parameter from `params` under
/// `func`'s name.
///
/// A fixpoint rather than a single pass, for two reasons: a loop header's
/// parameters take their tag from a back edge whose values are computed later,
/// and locals are slots rather than SSA, so a `LoadLocal` sees the join of every
/// store that reaches it.
pub fn infer_tags_full_with_symbols(
    func: &Func,
    module: &str,
    globals: &GlobalTags,
    global_elems: &GlobalElems,
    params: &ParamTags,
    param_elems: &ParamElems,
    // The per-position tags of a tuple parameter, agreed over the call sites.
    param_tuples: &ParamTupleElems,
    // The functions a parameter can hold, united over the call sites.
    param_callees: &ParamCallees,
    param_mutations: &ParamMutations,
    returns: &ReturnTags,
    return_elems: &ReturnElems,
    // What each instance attribute holds, joined by name over the whole
    // program. Empty while the interprocedural fixpoints are still running --
    // this pass is one of their rounds -- and filled for the pass that is kept,
    // which is the one codegen reads.
    attrs: &AttrTags,
    // Which units each *bare method name* can dispatch to, when the whole
    // program's call sites for that name are visible. See
    // `Program::closed_methods`; empty means no method call claims a result.
    methods: &MethodTargets,
    symbols: &Symbols,
) -> TagInfo {
    let _timer = crate::telemetry::Span::new("unit_tags");
    let mut values: HashMap<ValueId, Tag> = HashMap::new();
    // A sequence's element type, when every element agrees -- a list built from
    // five string constants is a list of strings, and a subscript reads one
    // back as `Str` rather than `Top`. Recomputed each pass from the item tags
    // below, which only widen.
    let mut list_elems: HashMap<ValueId, Tag> = HashMap::new();
    // The element type a *block parameter* holds, kept across passes the way
    // `entry_locals` is. `list_elems` is cleared at the top of every pass and
    // rebuilt from the instructions, and a loop-carried list learns what it
    // holds on the *back* edge -- which is walked after the block that needs
    // the answer, so without somewhere to keep it the fact is thrown away at
    // the end of every pass and the list leaves the loop with no element type.
    // That is the shape a comprehension has: `[Square(self, pos) for pos in
    // ...]` appends to a block parameter.
    let mut param_elems_flow: HashMap<ValueId, Tag> = HashMap::new();
    // What each argument held at the call that consumed it, recorded just
    // before the call drops it from `list_elems`. See the field it becomes.
    let mut arg_elems: HashMap<ValueId, Tag> = HashMap::new();
    // A tuple's tags position by position, for the values whose length the pass
    // could see. A tuple is immutable, so unlike `list_elems` nothing has to
    // take this away again -- neither a store into it nor handing it to a
    // callee can change what is in it.
    let mut tuple_elems: HashMap<ValueId, Vec<Position>> = HashMap::new();
    // What each loop iterates, when it is `enumerate(xs)` or `zip(a, b, ...)`:
    // the builtin's arguments, by the iterator value `ForIter` reads. Static,
    // so it is built once. Each element of such a loop is a tuple whose
    // positions are known from the arguments' element types.
    let tuple_iterables = tuple_iterables(func);
    // Which functions a value can be. A function reference names one; a
    // parameter seeded from `param_callees` names whatever its callers pass.
    let mut value_callees: HashMap<ValueId, BTreeSet<String>> = HashMap::new();
    // Entry locals per block. `None` until an edge reaches the block, which is
    // what keeps unreachable code from seeding facts into live code.
    let mut entry_locals: Vec<Option<HashMap<LocalId, Tag>>> = vec![None; func.blocks.len()];
    // The element type a local holds when the local names a sequence, propagated
    // the same way `entry_locals` is -- a list stored to a local in one block
    // and subscripted in another still reads its element type back.
    let mut entry_local_elems: Vec<Option<HashMap<LocalId, Tag>>> = vec![None; func.blocks.len()];
    // The same per-block flow for a local that holds a tuple, so `i, u = i_u`
    // in one block and the arithmetic on `u` in another agree about it.
    let mut entry_local_tuples: Vec<Option<HashMap<LocalId, Vec<Position>>>> =
        vec![None; func.blocks.len()];
    // And for a local that holds a function, so `func` arriving as a parameter
    // and `func(...)` several blocks later are the same question.
    let mut entry_local_callees: Vec<Option<HashMap<LocalId, BTreeSet<String>>>> =
        vec![None; func.blocks.len()];
    // The same per-block flow for globals this function stores itself. A global
    // any unit may write, so the whole-program join (`globals`) is the fallback
    // -- but a *store on the current path* settles the tag for the loads that
    // follow it in this same function, because nothing else can have run in
    // between. That is what keeps a module-body `except ValueError as e:`
    // binding `e` -- which the handler's cleanup later re-stores as `None` --
    // reading as an exception at its `e.args`, exactly as the emitter's
    // flow-sensitive tracking does. A user-function call clears the view,
    // since the callee can `global e` any name.
    let mut entry_globals: Vec<Option<HashMap<String, Tag>>> = vec![None; func.blocks.len()];
    // The element type of a global sequence, propagated the same way. A list
    // built and subscripted in one module body -- `fns = [inc, dbl]` then
    // `fns[0]` -- reads its element back through this, exactly as a local's
    // element type travels through `entry_local_elems`.
    let mut entry_global_elems: Vec<Option<HashMap<String, Tag>>> = vec![None; func.blocks.len()];
    if func.blocks.is_empty() {
        return TagInfo {
            iterations: 0, converged: true,
            values,
            elems: list_elems,
            arg_elems,
            tuples: tuple_elems,
            callees: value_callees,
        };
    }

    // A parameter arrives holding whatever the callers pass -- `Top` unless the
    // interprocedural pass proved every call site agrees on one type. Every
    // other local holds nothing until something stores to it.
    let mut start: HashMap<LocalId, Tag> = HashMap::new();
    // And the element type of one that is a sequence, from the parallel map --
    // absent when no call site agreed on one, which reads exactly as it did
    // before this map existed. A subscript claims nothing from a missing entry
    // (see the `Subscript` arm), so an unknown element type costs the same
    // `Bottom` it always did.
    let mut start_elems: HashMap<LocalId, Tag> = HashMap::new();
    // And the positions of one that is a tuple. Absent means the callers did
    // not agree on a shape, which reads exactly as it did before this map
    // existed: the subscript claims nothing and the value stays `Bottom`.
    let mut start_tuples: HashMap<LocalId, Vec<Position>> = HashMap::new();
    // And the functions one can hold.
    let mut start_callees: HashMap<LocalId, BTreeSet<String>> = HashMap::new();
    for index in 0..func.param_count {
        let tag = params.get(&(func.name.clone(), index)).copied().unwrap_or(Tag::Top);
        start.insert(LocalId(index as u32), tag);
        if let Some(element) = param_elems.get(&(func.name.clone(), index)).copied() {
            start_elems.insert(LocalId(index as u32), element);
        }
        if let Some(positions) = param_tuples.get(&(func.name.clone(), index)) {
            start_tuples.insert(LocalId(index as u32), positions.clone());
        }
        if let Some(names) = param_callees.get(&(func.name.clone(), index)) {
            start_callees.insert(LocalId(index as u32), names.clone());
        }
    }
    entry_locals[0] = Some(start);
    entry_local_elems[0] = Some(start_elems);
    entry_local_tuples[0] = Some(start_tuples);
    entry_local_callees[0] = Some(start_callees);

    // The local a `LoadLocal` read from, so a `SetSubscript` on the loaded value
    // can invalidate the local's element type too. Static -- the loads do not
    // change across passes.
    // The same for a global, so handing one to a callee can invalidate its
    // element type too. At module scope every binding is a global, which is
    // where the local-only version of this let `mixed[1] + 1` compile as string
    // concatenation after a callee appended a number to `mixed`.
    let mut global_of: HashMap<ValueId, String> = HashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::LoadGlobal { dst, name } = inst {
                global_of.insert(*dst, name.clone());
            }
        }
    }
    // The integer a value is when it is an integer constant, so a `Subscript`
    // can say *which* position of a tuple it reads. Static -- a constant does
    // not change across passes -- and built once for the same reason `local_of`
    // is.
    let mut const_ints: HashMap<ValueId, i64> = HashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::Const { dst, value: Const::Int(number) } = inst {
                const_ints.insert(*dst, *number);
            }
        }
    }
    let mut local_of: HashMap<ValueId, LocalId> = HashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::LoadLocal { dst, local } = inst {
                local_of.insert(*dst, *local);
            }
        }
    }

    let mut iterations = 0;
    let mut converged = false;
    for _ in 0..MAX_PASSES.max(func.blocks.len().saturating_mul(2)) {
        iterations += 1;
        let mut changed = false;
        list_elems.clear();
        arg_elems.clear();
        tuple_elems.clear();
        value_callees.clear();
        for (index, block) in func.blocks.iter().enumerate() {
            let Some(mut locals) = entry_locals[index].clone() else {
                continue;
            };
            // What this block's parameters hold, carried over from the edges
            // that reached them on an earlier pass.
            for param in &block.params {
                if let Some(element) = param_elems_flow.get(param).copied() {
                    list_elems.insert(*param, element);
                }
            }
            let mut local_elems: HashMap<LocalId, Tag> =
                entry_local_elems[index].clone().unwrap_or_default();
            let mut local_tuples: HashMap<LocalId, Vec<Position>> =
                entry_local_tuples[index].clone().unwrap_or_default();
            let mut local_callees: HashMap<LocalId, BTreeSet<String>> =
                entry_local_callees[index].clone().unwrap_or_default();
            let mut globals_flow: HashMap<String, Tag> = entry_globals[index].clone().unwrap_or_default();
            let mut global_elems_flow: HashMap<String, Tag> =
                entry_global_elems[index].clone().unwrap_or_default();

            for inst in &block.insts {
                // A user-function call can write any global (`global x` in the
                // callee), so nothing the flow tracked survives it. A builtin
                // or stdlib call cannot -- the runtime has no way to name a
                // module global -- so those keep the view, which is what lets
                // an `except ... as e` binding survive the `print(e)` in a
                // handler body.
                match inst {
                    Inst::CallStatic { .. }
                    | Inst::CallValue { .. }
                    | Inst::CallMethod { .. }
                    | Inst::MakeGenerator { .. }
                    | Inst::CallStar { .. } => {
                        globals_flow.clear();
                        global_elems_flow.clear();
                    }
                    _ => {}
                }
                match inst {
                    // Whatever the caller sent, which nothing here can narrow:
                    // `g.send(x)` may hand over anything, and `next(g)` sends
                    // `None`, so even the two callers together say nothing.
                    Inst::SentValue { dst } => {
                        changed |= widen(&mut values, *dst, Tag::Top);
                    }
                    Inst::Const { dst, value } => {
                        changed |= widen(&mut values, *dst, const_tag(value));
                        // A constant tuple is built rather than carried, and
                        // `[a, b, c]` in 3.12 becomes one extended into a list.
                        // Record its element type so the list and its
                        // subscripts get it too.
                        if let Const::Tuple(items) = value {
                            let mut common = None;
                            for item in items {
                                let item_tag = const_tag(item);
                                match common {
                                    None => common = Some(item_tag),
                                    Some(seen) if seen == item_tag => {}
                                    Some(_) => {
                                        common = Some(Tag::Top);
                                        break;
                                    }
                                }
                            }
                            if let Some(element) = common {
                                list_elems.insert(*dst, element);
                            }
                        }
                    }
                    Inst::Bin { dst, op, lhs, rhs, .. } => {
                        let (lhs_value, rhs_value) = (*lhs, *rhs);
                        let lhs = values.get(lhs).copied().unwrap_or(Tag::Bottom);
                        let rhs = values.get(rhs).copied().unwrap_or(Tag::Bottom);
                        // Nothing is claimed until both operands have one:
                        // joining in a result computed from `Bottom` would let a
                        // half-finished pass publish a fact it has to take back,
                        // and the join only ever widens.
                        if lhs != Tag::Bottom && rhs != Tag::Bottom {
                            changed |= widen(&mut values, *dst, binary_tag(*op, lhs, rhs));
                        }
                        // `[0.0] * n` holds what the list it repeats holds.
                        if op.base() == BinOp::Mul && !op.is_inplace() {
                            let repeated = match (lhs, rhs) {
                                (Tag::List, rhs) if matches!(rhs, Tag::Int | Tag::Bool) => Some(lhs_value),
                                (lhs, Tag::List) if matches!(lhs, Tag::Int | Tag::Bool) => Some(rhs_value),
                                _ => None,
                            };
                            if let Some(element) = repeated.and_then(|list| list_elems.get(&list).copied()) {
                                list_elems.insert(*dst, element);
                            }
                        }
                    }
                    // A comparison is a bool everywhere except against an
                    // array, where it is elementwise and gives an array of
                    // bools. `is`/`is not` stay bools: identity for an array is
                    // its table id, the same as for every other container.
                    Inst::Cmp { dst, op, lhs, rhs } => {
                        let elementwise = matches!(
                            op,
                            super::CmpOp::Eq | super::CmpOp::Ne | super::CmpOp::Lt
                                | super::CmpOp::Le | super::CmpOp::Gt | super::CmpOp::Ge
                        ) && (values.get(lhs).copied() == Some(Tag::Array)
                            || values.get(rhs).copied() == Some(Tag::Array));
                        // In a program with arrays, an untyped operand may
                        // be one at run time, so the answer may be either;
                        // the emitter branches on the operand tags.
                        let untyped = symbols.uses_arrays()
                            && matches!(
                                op,
                                super::CmpOp::Eq | super::CmpOp::Ne | super::CmpOp::Lt
                                    | super::CmpOp::Le | super::CmpOp::Gt | super::CmpOp::Ge
                            )
                            && (values.get(lhs).copied() == Some(Tag::Top)
                                || values.get(rhs).copied() == Some(Tag::Top));
                        // An ordering with an instance on either side is the
                        // instance's rich comparison, whose answer is whatever
                        // `__lt__` returns (`ops::emit_instance_dunder`'s
                        // neighbour in codegen's `Cmp` arm).
                        let ordering = matches!(
                            op,
                            super::CmpOp::Lt | super::CmpOp::Le | super::CmpOp::Gt | super::CmpOp::Ge
                        );
                        let operand = |value| values.get(value).copied();
                        let instance = ordering
                            && ([lhs, rhs].iter().any(|side| operand(side) == Some(Tag::Object))
                                || ([lhs, rhs].iter().any(|side| operand(side) == Some(Tag::Top))
                                    && ["__lt__", "__le__", "__gt__", "__ge__"]
                                        .iter()
                                        .any(|name| symbols.is_class_member(name))));
                        // `==`/`!=` with a possible instance on either side,
                        // where some class's `__eq__`/`__ne__` answers
                        // something other than a bool -- an elementwise
                        // tensor. A `__eq__` returning a bool keeps `Bool`.
                        let equality_name = match op {
                            super::CmpOp::Eq => Some("__eq__"),
                            super::CmpOp::Ne => Some("__ne__"),
                            _ => None,
                        };
                        let rich_equality = equality_name.is_some_and(|name| {
                            [lhs, rhs].iter().any(|side| matches!(operand(side), Some(Tag::Object) | Some(Tag::Top)))
                                && symbols.is_class_member(name)
                                && returns.iter().any(|(target, tag)| {
                                    target.rsplit('.').next() == Some(name)
                                        && !matches!(tag, Tag::Bool | Tag::Bottom)
                                })
                        });
                        let instance = instance || rich_equality;
                        let tag = if elementwise {
                            Tag::Array
                        } else if untyped || instance {
                            Tag::Top
                        } else {
                            Tag::Bool
                        };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    Inst::Un { dst, op, val } => {
                        let tag = match op {
                            UnOp::Not => Tag::Bool,
                            // Negation cannot leave the class its operand is in.
                            // Inversion answers an int for a number (`~5 ==
                            // -6`); a Flag operand keeps its tag at Top, since
                            // the lattice has no Enum-with-kind to claim.
                            UnOp::Neg | UnOp::Invert => {
                                match values.get(val).copied().unwrap_or(Tag::Bottom) {
                                    Tag::Array => Tag::Array,
                                    Tag::Complex => Tag::Complex,
                                    // `-x` can promote the one inline value
                                    // whose negation leaves the small range.
                                    Tag::Int | Tag::Integer if *op == UnOp::Neg => Tag::Integer,
                                    Tag::Number if *op == UnOp::Neg => Tag::Top,
                                    Tag::BigInt if *op == UnOp::Neg => Tag::BigInt,
                                    other if other.is_number() => other,
                                    Tag::Bottom => Tag::Bottom,
                                    _ => Tag::Top,
                                }
                            }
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
                        // The tuple's shape, so `i_u[0]` reads the position the
                        // caller put an int in even though the load is what the
                        // subscript actually names.
                        if let Some(positions) = local_tuples.get(local) {
                            tuple_elems.insert(*dst, positions.clone());
                        }
                        if let Some(names) = local_callees.get(local) {
                            value_callees.insert(*dst, names.clone());
                        }
                        // The element type the local's sequence holds, so a
                        // subscript on the loaded value reads it back.
                        if let Some(element) = local_elems.get(local).copied() {
                            list_elems.insert(*dst, element);
                        }
                    }
                    Inst::StoreLocal { local, val } => {
                        let tag = values.get(val).copied().unwrap_or(Tag::Bottom);
                        // A store *replaces* rather than joins: the slot holds
                        // what was last written to it on this path, and joining
                        // would keep a type the variable has moved on from.
                        // Merging across paths happens at the block edge below.
                        locals.insert(*local, tag);
                        // The sequence's element type, when the value is one.
                        match list_elems.get(val).copied() {
                            Some(element) => {
                                local_elems.insert(*local, element);
                            }
                            None => {
                                local_elems.remove(local);
                            }
                        }
                        // And a tuple's shape, replaced rather than joined for
                        // the same reason the tag above is.
                        match tuple_elems.get(val) {
                            Some(positions) => {
                                local_tuples.insert(*local, positions.clone());
                            }
                            None => {
                                local_tuples.remove(local);
                            }
                        }
                        match value_callees.get(val) {
                            Some(names) => {
                                local_callees.insert(*local, names.clone());
                            }
                            None => {
                                local_callees.remove(local);
                            }
                        }
                    }
                    // Shared between units and written by any of them, so no
                    // single function's view is a fact -- but the whole-program
                    // pass (`infer_global_tags`) joins every store to the name
                    // across every unit, and that join is a fact this can seed
                    // from. Absent from the map means `Top`: an imported alias,
                    // or a name nothing stores.
                    Inst::LoadGlobal { dst, name } => {
                        // The flow view wins when this function stored the
                        // global on the path reaching here: nothing else can
                        // have run between its store and this load. Absent, the
                        // whole-program join is the fact -- an imported alias,
                        // or a name nothing stores, both read `Top` here.
                        let tag = globals_flow
                            .get(name)
                            .copied()
                            .filter(|tag| *tag != Tag::Bottom)
                            .or_else(|| {
                                globals
                                    .get(&(module.to_owned(), name.clone()))
                                    .copied()
                            })
                            .unwrap_or(Tag::Top);
                        changed |= widen(&mut values, *dst, tag);
                        // A global sequence's element type: the flow view first,
                        // then the whole-program join -- the same two sources the
                        // tag above reads.
                        let element = global_elems_flow
                            .get(name)
                            .copied()
                            .or_else(|| {
                                global_elems
                                    .get(&(module.to_owned(), name.clone()))
                                    .copied()
                            });
                        if let Some(element) = element {
                            list_elems.insert(*dst, element);
                        }
                    }
                    // An attribute holds whatever was written to it, from
                    // anywhere -- and `attrs` is the join of every one of those
                    // writes, over the whole program. Before it existed this
                    // arm could only answer `Top` for an instance, and three
                    // wrong answers lived in that gap; see `AttrTags`.
                    //
                    // An exception's two attributes are fixed and are the
                    // builtins table's answer: the args tuple is built when the
                    // instance is, and `__cause__` is an instance or `None`.
                    Inst::GetAttr { dst, obj, name } => {
                        let receiver = values.get(obj).copied().unwrap_or(Tag::Bottom);
                        // A builtin's attributes are fixed and known; a class
                        // instance's are the whole-program join.
                        let tag = match receiver {
                            Tag::Bottom => Tag::Bottom,
                            Tag::Str | Tag::Int | Tag::Float | Tag::Bool | Tag::Tuple
                                if name == "__class__" => Tag::Class,
                            Tag::Object | Tag::Enum | Tag::Top
                                if name == "__class__" && !symbols.is_class_member(name) => Tag::Class,
                            Tag::Str | Tag::Int | Tag::Float | Tag::Bool | Tag::Object | Tag::Enum | Tag::Top
                                // Builtin and user class identities share a
                                // runtime tag but have different result layouts.
                                if name == "__class__" => Tag::Top,
                            Tag::Class if symbols.is_enum_member(name) => Tag::Enum,
                            Tag::Class if name == "__name__" => Tag::Str,
                            Tag::BuiltinType if matches!(name.as_str(), "__name__" | "__qualname__" | "__module__") => Tag::Str,
                            Tag::Enum => match name.as_str() {
                                "name" => Tag::Str,
                                "value" => Tag::Top,
                                _ => Tag::Top,
                            },
                            // A receiver that could be an instance -- settled as
                            // one, or not settled at all. `Top` is the second
                            // case and it is the common one: `self` is a
                            // parameter, so a method reading its own attribute
                            // arrives here with nothing settled. The join is
                            // still sound for it, because the name is only in
                            // the map when *nothing* but a store to an instance
                            // could have produced it -- no method, no property,
                            // no class constant, and no builtin type's
                            // attribute.
                            settled if settled.could_be_object() => {
                                let tag = attrs.tag(name.as_str()).unwrap_or(Tag::Top);
                                // What the sequence holds, so a subscript or a
                                // loop over `self.squares` reads it back. Only
                                // for an attribute the join proved *is* a
                                // sequence: that is what makes the join over
                                // stores enough, since an attribute two classes
                                // disagree about is `Top` and never gets here.
                                if matches!(tag, Tag::List | Tag::Tuple) {
                                    if let Some(element) = attrs.element(name.as_str()) {
                                        list_elems.insert(*dst, element);
                                    }
                                }
                                tag
                            }
                            settled => super::builtins::attribute_of(settled, name)
                                .unwrap_or(Tag::Top),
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
                            // A range iterator keeps the range's tag, so the
                            // `ForIter` below can read it back and tag the element
                            // `Int` -- a range yields the raw counter.
                            Some(Tag::Range) => changed |= widen(&mut values, *dst, Tag::Range),
                            Some(_) => changed |= widen(&mut values, *dst, Tag::Top),
                        }
                        // The sequence's element type travels with the iterator,
                        // so `ForIter` can tag the loop variable with it. Without
                        // this the iterator widens to `Top` and every `for x in
                        // xs` loses what the list was known to hold -- which is
                        // how `str(point)` over a list of instances rendered the
                        // object id as a number instead of calling `__str__`.
                        if let Some(element) = list_elems.get(iterable).copied() {
                            list_elems.insert(*dst, element);
                        }
                    }
                    Inst::MakeRange { dst, .. } => changed |= widen(&mut values, *dst, Tag::Range),
                    Inst::BuildSeq { dst, tuple, items, .. } => {
                        let tag = if *tuple { Tag::Tuple } else { Tag::List };
                        changed |= widen(&mut values, *dst, tag);
                        // The element type, when every item agrees. A list of
                        // string constants is a list of strings, and the
                        // `Subscript` below reads an element back as one.
                        let mut common = None;
                        for item in items {
                            let item_tag = values.get(item).copied().unwrap_or(Tag::Bottom);
                            if item_tag == Tag::Bottom {
                                common = None;
                                break;
                            }
                            match common {
                                None => common = Some(item_tag),
                                Some(seen) if seen == item_tag => {}
                                Some(_) => {
                                    // Heterogeneity is known, rather than not
                                    // inferred yet. Leaving Bottom here lets a
                                    // later global load reuse an earlier type
                                    // after the loop overwrote that binding.
                                    common = Some(Tag::Top);
                                    break;
                                }
                            }
                        }
                        // An empty literal holds `Bottom`: nothing is in it, so
                        // nothing about it is unknown either. That is the
                        // difference an attribute join turns on -- `self.xs =
                        // []` filled by appends has to leave the appends to say
                        // what it holds, rather than refuse the name the way a
                        // list this pass genuinely cannot read does.
                        if let Some(element) = common.or(items.is_empty().then_some(Tag::Bottom)) {
                            list_elems.insert(*dst, element);
                        }
                        // A tuple also records what is at each *position*, which
                        // is the fact `common` above throws away: `(i, u)` has
                        // no one element type and has a perfectly good pair of
                        // them. A `Bottom` anywhere means the pass has no answer
                        // for that item yet, so the whole shape waits for the
                        // round that does -- claiming a half-known shape would
                        // pin a position at a tag a later round cannot lower.
                        if *tuple {
                            let positions: Vec<Position> = items
                                .iter()
                                .map(|item| Position {
                                    tag: values.get(item).copied().unwrap_or(Tag::Bottom),
                                    elem: list_elems.get(item).copied(),
                                })
                                .collect();
                            if !positions.iter().any(|position| position.tag == Tag::Bottom) {
                                tuple_elems.insert(*dst, positions);
                            }
                        }
                    }
                    Inst::BuildMap { dst, .. } | Inst::BuildConstKeyMap { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Dict)
                    }
                    Inst::BuildSet { dst, .. } => changed |= widen(&mut values, *dst, Tag::Set),
                    // Neither produces a value: they mutate the set in place,
                    // exactly as `ListAppend` and `ListExtend` do.
                    Inst::SetAdd { .. } | Inst::SetUpdate { .. } => {}
                    // A subscript reads an element back out of a sequence whose
                    // elements the `BuildSeq` arm above proved to be one type;
                    // otherwise the element holds whatever was put in it, which
                    // nothing tracks.
                    Inst::Subscript { dst, container, index } => {
                        // The supported empty-tuple index on a 0-D NumPy
                        // descriptor yields a typed NumPy scalar descriptor.
                        if values.get(container) == Some(&Tag::Bytes) {
                            changed |= widen(&mut values, *dst, Tag::Int);
                            continue;
                        }
                        if values.get(container) == Some(&Tag::Array) {
                            changed |= widen(&mut values, *dst, Tag::Array);
                            // Array indexing always returns a descriptor, even for a scalar.
                            // Sequence element invalidation does not describe its result type.
                            continue;
                        }
                        // Only when the element type is *known*. `widen` joins,
                        // and `Top` joined with anything is `Top` -- so a single
                        // pass that ran before the element type had settled
                        // would pin this value at `Top` permanently, and no
                        // later pass could recover it. That is what kept a list
                        // built by `.append()` in a loop reading as `Top` even
                        // once the append propagated: the element type arrives a
                        // pass or two after the first subscript is visited.
                        //
                        // Contributing nothing leaves the value at `Bottom`
                        // until it is known, and `Bottom` and `Top` are the same
                        // answer to codegen -- `known_tag_of` maps both to
                        // `None` -- so an element type that never settles costs
                        // exactly what it did before.
                        // A tuple at a constant index answers with that
                        // position rather than with an element type it does not
                        // have. Negative counts from the end, as Python does;
                        // an index the pass cannot fold, or one out of range,
                        // claims nothing and leaves the value where it was.
                        //
                        // The position *replaces* the element type rather than
                        // joining it: `(i, u)` has the common element `Top`, and
                        // a join would hand `i_u[0]` that `Top` too.
                        let position = match (tuple_elems.get(container), const_ints.get(index).copied()) {
                            (Some(positions), Some(offset)) => {
                                let length = positions.len() as i64;
                                let at = if offset < 0 { offset + length } else { offset };
                                (at >= 0 && at < length).then(|| positions[at as usize])
                            }
                            _ => None,
                        };
                        if let Some(Position { elem: Some(elem), .. }) = position {
                            list_elems.insert(*dst, elem);
                        }
                        if let Some(tag) = position.map(|position| position.tag)
                            .or_else(|| list_elems.get(container).copied())
                        {
                            changed |= widen(&mut values, *dst, tag)
                        }
                    }
                    // `w[:, a:b]` is an array view, or a trap: the emitter
                    // checks the container's runtime tag, so nothing else
                    // can come out of it.
                    //
                    // Unless the container is an instance: `t[0, 1:]` is its
                    // `__getitem__`, which answers whatever it returns.
                    Inst::IndexTuple { dst, container, .. } => {
                        let tag = match values.get(container).copied() {
                            Some(Tag::Object) => Tag::Top,
                            Some(Tag::Top) | None if symbols.is_class_member("__getitem__") => Tag::Top,
                            _ => Tag::Array,
                        };
                        changed |= widen(&mut values, *dst, tag);
                    }
                    // A slice of a list is a list and of a tuple a tuple --
                    // `BINARY_SLICE` selects the result tag from the source at
                    // runtime, which is what keeps `args[1:]` a tuple. Anything
                    // else, a string included, is left alone.
                    Inst::Slice { dst, container, .. } => {
                        let tag = match values.get(container).copied().unwrap_or(Tag::Bottom) {
                            Tag::List => Tag::List,
                            Tag::Tuple => Tag::Tuple,
                            Tag::Bytes => Tag::Bytes,
                            // A slice of an array is an array -- a *view* of
                            // one, which is the same type. Settling it is what
                            // lets `a[1:3].sum()` reach the array emitter
                            // rather than refusing on an unsettled receiver.
                            // The `Subscript` arm above deliberately settles
                            // nothing for an array: `a[i]` is an element on a
                            // 1-D array and a row on a 2-D one, and which it is
                            // depends on `ndim`, which is a runtime fact.
                            Tag::Array => Tag::Array,
                            // Not yet known rather than unknowable.
                            Tag::Bottom => Tag::Bottom,
                            _ => Tag::Top,
                        };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    // Replacing an element with the same proved type keeps
                    // the sequence homogeneous, including across a loop edge.
                    Inst::SetSubscript {
                        container, value, ..
                    } if list_elems.get(container).is_some_and(|element| {
                        *element != Tag::Bottom
                            && *element != Tag::Top
                            && values.get(value) == Some(element)
                    }) => {}
                    Inst::SetSubscript { container, .. } | Inst::SetSlice { container, .. } => {
                        // A store into the sequence breaks "every element is
                        // one type", so the element type goes away -- from the
                        // value and from the local that holds it.
                        list_elems.remove(container);
                        if let Some(local) = local_of.get(container).copied() {
                            local_elems.remove(&local);
                        }
                    }
                    // The list being extended takes the source's element type:
                    // `words` extended with a tuple of strings is a list of
                    // strings.
                    Inst::ListExtend { list, source } => {
                        if let Some(element) = list_elems.get(source).copied() {
                            list_elems.insert(*list, element);
                        }
                    }
                    // `xs.append(v)` makes `xs` a sequence of whatever `v` is,
                    // *joined* with whatever it already held. A join rather
                    // than the replace `ListExtend` does: extend takes an
                    // element type that is already settled, where a run of
                    // appends has to widen across all of them, so a list
                    // appended a str on one path and an int on another comes
                    // out `Top` rather than believing the last one.
                    //
                    // This was a no-op, and the cost was not precision but
                    // *memory*: with no element type, `xs[i]` is `Top`, so a
                    // `+` or `.split()` on it is `Top`, so `escape::allocates`
                    // recognises neither -- it keys on the result being a heap
                    // tag -- so the region system never tracks them and nothing
                    // is ever freed. The same loop over a list built by
                    // `.append()` peaked at 663MB against 2MB over a literal.
                    Inst::ListAppend { list, value } => {
                        let element = values.get(value).copied().unwrap_or(Tag::Bottom);
                        let joined = list_elems
                            .get(list)
                            .copied()
                            .unwrap_or(Tag::Bottom)
                            .join(element);
                        list_elems.insert(*list, joined);
                        if let Some(local) = local_of.get(list).copied() {
                            local_elems.insert(local, joined);
                        }
                    }
                    Inst::SetAttr { .. } | Inst::SetSent { .. } => {}
                    Inst::StoreGlobal { name, val } => {
                        // The flow view, for the loads that follow in this
                        // function. A store *replaces* rather than joins, the
                        // same as `StoreLocal`: the slot holds what was last
                        // written on this path, and paths that disagree merge
                        // at the block edge below. `Bottom` is kept, so a store
                        // whose value has no tag yet claims nothing and is
                        // revisited next round.
                        let tag = values.get(val).copied().unwrap_or(Tag::Bottom);
                        globals_flow.insert(name.clone(), tag);
                        // The sequence's element type, when the stored value is
                        // one, for the loads that follow.
                        match list_elems.get(val).copied() {
                            Some(element) => {
                                global_elems_flow.insert(name.clone(), element);
                            }
                            None => {
                                global_elems_flow.remove(name);
                            }
                        }
                    }
                    Inst::MakeFunction { dst, func: name, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Function);
                        value_callees.insert(*dst, BTreeSet::from([name.clone()]));
                    }
                    // What the base's implementation returns is a question
                    // about a unit this pass cannot name -- codegen resolves
                    // the MRO -- so the honest answer is the widest one.
                    Inst::CallSuper { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Top)
                    }
                    Inst::MakeClosure { dst, func: name, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Closure);
                        value_callees.insert(*dst, BTreeSet::from([name.clone()]));
                    }
                    // The closure a call arrived through: a list of cells with
                    // the function index in front, which is a tuple as far as
                    // everything downstream of here is concerned.
                    Inst::BindClosure { dst } => {
                        changed |= widen(&mut values, *dst, Tag::Tuple)
                    }
                    // Interprocedural, and not modelled: the emitter has
                    // `function_return_tags` for this and the IR has no
                    // equivalent yet.
                    // What the callee was proved to return, where the whole
                    // program agrees. This is what lets `child_of(root, \"a\")`
                    // come back a path rather than `Top`, and so what keeps the
                    // `.exists()` after it on the path emitter.
                    // Both shapes return whatever the callee does, and neither
                    // is in the return-tag map: a stdlib member's tag rides its
                    // registry entry, and a `*args` unit is reached without the
                    // call graph the map is built from.
                    Inst::CallStar { dst, .. } => changed |= widen(&mut values, *dst, Tag::Top),
                    Inst::CallStatic { dst, func: callee, .. } => {
                        let qualname = qualify(module, callee);
                        let tag = returns
                            .get(&qualname)
                            .copied()
                            .unwrap_or(Tag::Top);
                        // A returned sequence keeps its element type. `names =
                        // build_names(64)` is where one is most often lost:
                        // the list is built in the callee, so the caller sees
                        // only the return and every `names[i]` after it read
                        // `Bottom`.
                        if let Some(element) = return_elems.get(&qualname).copied() {
                            list_elems.insert(*dst, element);
                        }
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
                    Inst::CallMethod { dst, obj, name, args, generator, .. } => {
                        let tag = match generator {
                            true => Tag::Generator,
                            false => {
                                let receiver = values.get(obj).copied().unwrap_or(Tag::Bottom);
                                // `Path.open` is the one method whose result
                                // type depends on an *argument* rather than on
                                // the receiver: opening for writing gives back
                                // a live handle, opening for reading gives back
                                // the contents. The mode has to be a literal —
                                // `can_emit` refuses anything else — so reading
                                // it here is reading a constant, not guessing.
                                match (receiver, name.as_str()) {
                                    (Tag::Path, "open") => open_result_from(func, args.first()),
                                    // `with f:` over a file: a file is its own
                                    // `__enter__`, and its `__exit__` suppresses
                                    // nothing (codegen's `emit_context_protocol`).
                                    (Tag::File | Tag::WFile, "__enter__") if args.is_empty() => receiver,
                                    (Tag::File | Tag::WFile, "__exit__") if args.len() == 3 => Tag::Bool,
                                    _ => {
                                        let builtin = method_result(receiver, name);
                                        // A user method's result, when every
                                        // call site of the name is visible and
                                        // so every implementation is known:
                                        // the join over what they return. The
                                        // receiver names no class -- that is
                                        // what dispatch is -- so the name is
                                        // what there is to go on, exactly as
                                        // it is for `generator_methods`.
                                        //
                                        // Only where the builtin tables have no
                                        // answer: a settled receiver is a
                                        // builtin type and its methods are
                                        // fixed.
                                        match methods.get(name) {
                                            Some(targets)
                                                if builtin == Tag::Top
                                                    && receiver.could_be_object() =>
                                            {
                                                // The element type comes with
                                                // it, and only when every
                                                // implementation agrees: `for
                                                // pos in board.useful_moves()`
                                                // is the shape that needs it.
                                                let element = targets
                                                    .iter()
                                                    .map(|target| {
                                                        return_elems.get(target).copied()
                                                    })
                                                    .reduce(|left, right| {
                                                        if left == right {
                                                            left
                                                        } else {
                                                            None
                                                        }
                                                    })
                                                    .flatten();
                                                if let Some(element) = element {
                                                    list_elems.insert(*dst, element);
                                                }
                                                // An untyped receiver may also
                                                // be the ndarray a wrapper class
                                                // holds (`self.data.mean()`),
                                                // whose method of the same name
                                                // answers its own type.
                                                let array = if receiver == Tag::Top
                                                    && symbols.uses_arrays()
                                                    && super::builtins::has_method(Tag::Array, name)
                                                {
                                                    method_result(Tag::Array, name)
                                                } else {
                                                    Tag::Bottom
                                                };
                                                targets.iter().fold(array, |seen, target| {
                                                    seen.join(
                                                        returns
                                                            .get(target)
                                                            .copied()
                                                            .unwrap_or(Tag::Top),
                                                    )
                                                })
                                            }
                                            _ => builtin,
                                        }
                                    }
                                }
                            }
                        };
                        changed |= widen(&mut values, *dst, tag);

                        // `xs.append(v)` is a *method call*, not the
                        // `ListAppend` instruction -- that one is the
                        // comprehension opcode. So this is where an
                        // append-built list gets its element type, and it is
                        // the shape almost every list has.
                        //
                        // Joined, not replaced: appends of a str and an int to
                        // the same list widen to `Top` rather than the analysis
                        // believing whichever it saw last.
                        if name == "append" && !*generator {
                            if let Some(value) = args.first() {
                                let element = values.get(value).copied().unwrap_or(Tag::Bottom);
                                let joined = list_elems
                                    .get(obj)
                                    .copied()
                                    .unwrap_or(Tag::Bottom)
                                    .join(element);
                                list_elems.insert(*obj, joined);
                                if let Some(local) = local_of.get(obj).copied() {
                                    local_elems.insert(local, joined);
                                }
                                // And the global, because at module scope every
                                // binding is one -- a list built by appending at
                                // module level would otherwise lose its element
                                // type at the next load.
                                if let Some(name) = global_of.get(obj) {
                                    global_elems_flow.insert(name.clone(), joined);
                                }
                            }
                        }
                    }
                    // The one call whose result type is known.
                    Inst::Construct { dst, class, .. } => changed |= widen(&mut values, *dst, symbols.constructed_tag(module, class)),
                    // A class held as a value is the class id itself, so the
                    // payload's identity is known at compile time.
                    Inst::ClassRef { dst, name } => {
                        let tag = if super::builtin_types::BuiltinType::from_ref(name).is_some() {
                            Tag::BuiltinType
                        } else {
                            Tag::Class
                        };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    // A function held as a value, the same way.
                    Inst::FunctionRef { dst, func: name } => {
                        changed |= widen(&mut values, *dst, Tag::Function);
                        value_callees.insert(*dst, BTreeSet::from([name.clone()]));
                    }
                    // A call through a value. What it returns depends on what
                    // the callee is: a class constructs an instance, an
                    // exception class builds an exception, and anything else
                    // is unprovable here. The first two are what keep a chain
                    // after the call -- `Held("Spot").speak()` -- on this path
                    // instead of falling back.
                    Inst::CallValue { dst, callee, .. } => {
                        let tag = match values.get(callee).copied().unwrap_or(Tag::Bottom) {
                            Tag::Class => symbols.dynamic_class_result(),
                            Tag::NumpyDtype => Tag::Array,
                            Tag::ExcClass => Tag::Exception,
                            Tag::Function | Tag::Closure => value_callees.get(callee)
                                .filter(|names| !names.is_empty())
                                .map(|names| names.iter().fold(Tag::Bottom, |tag, name| {
                                    tag.join(returns.get(&qualify(module, name)).copied().unwrap_or(Tag::Top))
                                }))
                                .unwrap_or(Tag::Top),
                            Tag::Bottom => Tag::Bottom,
                            _ => Tag::Top,
                        };
                        changed |= widen(&mut values, *dst, tag)
                    }
                    Inst::CallBuiltin { dst, builtin, args, .. } => {
                        // `open` is the one builtin whose result tag depends on
                        // an argument: the mode picks a read snapshot or a write
                        // handle. Read as a literal, exactly as `Path.open`'s
                        // arm above does; a non-literal mode settles as `File`
                        // and is refused at emission.
                        let tag = match builtin {
                            Builtin::Open => open_result_from(func, args.get(1)),
                            // `abs(v)` on an instance is its `__abs__`, which
                            // answers whatever it returns.
                            Builtin::Abs if args.first().is_some_and(|arg| matches!(
                                values.get(arg).copied(),
                                Some(Tag::Object) | Some(Tag::Top)
                            ) && (values.get(arg).copied() == Some(Tag::Object) || symbols.is_class_member("__abs__"))) => Tag::Top,
                            _ => builtin_tag(*builtin),
                        };
                        // A copy holds what it copied. `list(range(n))` is the
                        // ordinary way to build a numbered list, and without
                        // this it is a list of nothing in particular -- which
                        // is then what every subscript of it reads.
                        if matches!(
                            builtin,
                            Builtin::List
                                | Builtin::Tuple
                                | Builtin::Reversed
                                | Builtin::Sorted
                        ) {
                            if let Some(source) = args.first() {
                                let element = match values.get(source).copied() {
                                    Some(Tag::Range) => Some(Tag::Int),
                                    _ => list_elems.get(source).copied(),
                                };
                                if let Some(element) = element {
                                    list_elems.insert(*dst, element);
                                }
                            }
                        }
                        changed |= widen(&mut values, *dst, tag)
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
                    Inst::ExcPush { dst, .. } => {
                        changed |= widen(&mut values, *dst, Tag::Top);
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
                    | Inst::ExcHandled { .. }
                    | Inst::CheckBound { .. } => {}
                }

                // A callee can mutate a sequence it was handed, and nothing at
                // the call site says so. `xs = ["a"]; mutate(xs)` where
                // `mutate` does `xs.append(5)` leaves this analysis believing
                // the elements are still strings, and the `xs[1] + 1` after it
                // compiled as *string concatenation*: CPython prints 6, pyib
                // printed "a".
                //
                // That was reachable before appends propagated anything, and
                // propagating them makes it far more reachable -- an
                // append-built list is most lists -- so the two belong in one
                // change. Dropping the element type at the boundary is the
                // conservative direction: the worst case is `Top`, which is
                // where every list was until now.
                //
                // Arguments only, not a method's receiver: `xs.sort()` and
                // `xs.reverse()` permute a list without changing what is in it,
                // and clearing there would give back the memory bug this pass
                // exists to fix.
                // Every argument's element type is recorded for the callee
                // before anything is dropped, and then dropped only for the
                // positions the callee may actually change -- see
                // `ParamMutations`. A call whose target this cannot name keeps
                // the old rule: forget everything handed over.
                for argument in mutable_arguments(inst) {
                    // Before the removal: this is the callee's view of its
                    // parameter, and the removal is only about what the *caller*
                    // may assume afterwards.
                    if let Some(element) = list_elems.get(argument).copied() {
                        arg_elems.insert(*argument, element);
                    }
                }
                for argument in changed_arguments(inst, module, param_mutations, symbols) {
                    // A list's length reads its table directly and cannot
                    // invoke user code or change its elements; `enumerate`,
                    // `zip`, `list` and `tuple` over one copy its elements out,
                    // no more.
                    if matches!(
                        inst,
                        Inst::CallBuiltin {
                            builtin: Builtin::Len | Builtin::Enumerate | Builtin::Zip | Builtin::List | Builtin::Tuple,
                            ..
                        }
                    ) && values.get(&argument) == Some(&Tag::List)
                    {
                        continue;
                    }
                    if matches!(inst, Inst::Bin { op, .. } if op.is_inplace()) {
                        // Globals lack allocation identities in this flow view.
                        // Forget all element assumptions after mutable operators.
                        list_elems.clear(); local_elems.clear();
                        for name in global_elems.keys().filter(|(m, _)| m == module).map(|(_, n)| n)
                            .chain(global_elems_flow.keys()).cloned().collect::<Vec<_>>() {
                            global_elems_flow.insert(name, Tag::Top);
                        }
                    }
                    let argument = &argument;
                    list_elems.remove(argument);
                    if let Some(local) = local_of.get(argument).copied() {
                        local_elems.remove(&local);
                    }
                    if let Some(name) = global_of.get(argument) {
                        // `Top` rather than a removal. `LoadGlobal` falls back
                        // to the *whole-program* element join when the flow view
                        // has no entry, and that join is built from stores --
                        // it cannot see a callee appending through a parameter,
                        // which is exactly what happened here. Recording the
                        // element type as unknown is what stops the fallback
                        // reinstating the stale answer.
                        global_elems_flow.insert(name.clone(), Tag::Top);
                    }
                }
            }

            // The element `ForIter` produces is bound in the body and is not
            // carried by any edge, so it is seeded here rather than by the loop
            // below. A range iterator yields the raw counter, which is an int;
            // nothing tracks what a container holds, so anything else is `Top`.
            if let Terminator::ForIter { iter, element, .. } = &block.term {
                // A range yields the raw counter; a sequence yields whatever it
                // was proved to hold. Anything else is left alone rather than
                // widened to `Top`, for the reason the `Subscript` arm records:
                // `widen` joins, so a pass that ran before the element type
                // settled would pin the loop variable at `Top` permanently.
                match (values.get(iter).copied(), list_elems.get(iter).copied()) {
                    (Some(Tag::Range), _) => changed |= widen(&mut values, *element, Tag::Int),
                    (_, Some(known)) => changed |= widen(&mut values, *element, known),
                    _ => {}
                }
                // `for j, x in enumerate(xs)`: the element is `(int, x)`,
                // whose positions the unpacking subscripts read.
                if let Some((builtin, args)) = tuple_iterables.get(iter) {
                    let mut positions: Vec<Position> = Vec::new();
                    if *builtin == Builtin::Enumerate {
                        positions.push(Position { tag: Tag::Int, elem: None });
                    }
                    // A position whose element type is not known yet is
                    // `Bottom`, which a subscript reads as no claim at all.
                    for arg in args {
                        let tag = list_elems.get(arg).copied().unwrap_or(Tag::Bottom);
                        positions.push(Position { tag, elem: None });
                    }
                    if positions.iter().any(|position| position.tag != Tag::Bottom) {
                        changed |= widen(&mut values, *element, Tag::Tuple);
                        tuple_elems.insert(*element, positions);
                    }
                }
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
                    // The element type crosses the edge with the value. A list
                    // built by appending *inside* a loop is a block parameter --
                    // that is what a comprehension lowers to -- so without this
                    // the list that leaves the loop has no element type however
                    // plainly every append named one, and `self.squares[pos]`
                    // reads `Top` for a list of instances.
                    //
                    // Joined against what the parameter already holds, and a
                    // predecessor that knows nothing leaves it alone: the same
                    // rule the locals merge below applies, for the same reason
                    // -- the back edge of a loop has not been walked yet on the
                    // round that decides it.
                    if let Some(element) = list_elems.get(arg).copied() {
                        let joined = param_elems_flow
                            .get(param)
                            .copied()
                            .unwrap_or(Tag::Bottom)
                            .join(element);
                        if param_elems_flow.get(param).copied() != Some(joined) {
                            param_elems_flow.insert(*param, joined);
                            list_elems.insert(*param, joined);
                            changed = true;
                        }
                    }
                }
                // Which of this edge's element-carrying locals the successor
                // already saw held on an earlier edge, read before the merge
                // below folds this edge in.
                let held_before: HashSet<LocalId> = match &entry_locals[successor] {
                    Some(existing) => local_elems
                        .keys()
                        .filter(|local| {
                            existing.get(local).is_some_and(|tag| *tag != Tag::Bottom)
                        })
                        .copied()
                        .collect(),
                    None => HashSet::new(),
                };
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
                // The element type a local holds travels with the locals.
                // A local that holds a value on one side of the join and no
                // element type for it is `Top` there, not `Bottom`: an item
                // store (`points[i] = Box(i)`) drops the element type, and
                // reading that absence as "nothing yet" let the loop's entry
                // edge decide the element alone, so `[None] * n` read back
                // `None` after the loop had filled it with boxes.
                match &mut entry_local_elems[successor] {
                    Some(existing) => {
                        for (local, tag) in &locals {
                            if *tag != Tag::Bottom
                                && !local_elems.contains_key(local)
                                && existing.get(local).is_some_and(|e| *e != Tag::Top)
                            {
                                existing.insert(*local, Tag::Top);
                                changed = true;
                            }
                        }
                        for (local, element) in &local_elems {
                            let earlier = match existing.get(local).copied() {
                                Some(earlier) => earlier,
                                None if held_before.contains(local) => Tag::Top,
                                None => Tag::Bottom,
                            };
                            let merged = earlier.join(*element);
                            if existing.get(local).copied() != Some(merged) {
                                existing.insert(*local, merged);
                                changed = true;
                            }
                        }
                    }
                    slot @ None => {
                        *slot = Some(local_elems.clone());
                        changed = true;
                    }
                }
                // A tuple's shape travels with the locals too -- and merges
                // by *intersection* rather than by join: two paths that
                // disagree about a position, or about how many there are, leave
                // the successor with no shape at all. A join would have to
                // invent a tag for a position one path knows nothing about, and
                // a wrong position here is a wrong operator, not a missed
                // optimisation.
                match &mut entry_local_tuples[successor] {
                    Some(existing) => {
                        let mut drop: Vec<LocalId> = Vec::new();
                        for (local, positions) in existing.iter_mut() {
                            match local_tuples.get(local) {
                                Some(incoming) if incoming.len() == positions.len() => {
                                    for (slot, tag) in positions.iter_mut().zip(incoming) {
                                        let merged = slot.join(*tag);
                                        if merged != *slot {
                                            *slot = merged;
                                            changed = true;
                                        }
                                    }
                                }
                                _ => drop.push(*local),
                            }
                        }
                        for local in drop {
                            existing.remove(&local);
                            changed = true;
                        }
                    }
                    slot @ None => {
                        *slot = Some(local_tuples.clone());
                        changed = true;
                    }
                }
                // Which functions a local can hold travels with it, united
                // rather than intersected: two paths reaching a call with two
                // different functions means the call can be either, and that is
                // a fact rather than a disagreement. A local one path knows
                // nothing about still drops -- an incomplete set is what makes
                // a devirtualised call wrong.
                // An exception may leave before a later local assignment in
                // this block. Until per-instruction exception states are
                // modelled, its handler cannot inherit normal-exit identities.
                let incoming_callees = if block.handler.as_ref().is_some_and(|h| h.block == target) {
                    None
                } else {
                    Some(&local_callees)
                };
                match &mut entry_local_callees[successor] {
                    Some(existing) => {
                        let mut drop: Vec<LocalId> = Vec::new();
                        for (local, names) in existing.iter_mut() {
                            match incoming_callees.and_then(|incoming| incoming.get(local)) {
                                Some(incoming) => {
                                    for name in incoming {
                                        if names.insert(name.clone()) {
                                            changed = true;
                                        }
                                    }
                                }
                                None => drop.push(*local),
                            }
                        }
                        for local in drop {
                            existing.remove(&local);
                            changed = true;
                        }
                    }
                    slot @ None => {
                        *slot = Some(incoming_callees.cloned().unwrap_or_default());
                        changed = true;
                    }
                }
                // The flow-sensitive global view travels with the locals: a
                // global this function stored stays settled for the successor
                // unless the successor has its own (merged, since different
                // paths may have stored different things).
                match &mut entry_globals[successor] {
                    Some(existing) => {
                        for (name, tag) in &globals_flow {
                            let merged =
                                existing.get(name).copied().unwrap_or(Tag::Bottom).join(*tag);
                            if existing.get(name).copied() != Some(merged) {
                                existing.insert(name.clone(), merged);
                                changed = true;
                            }
                        }
                    }
                    slot @ None => {
                        *slot = Some(globals_flow.clone());
                        changed = true;
                    }
                }
                // The same for a global sequence's element type.
                match &mut entry_global_elems[successor] {
                    Some(existing) => {
                        for (name, element) in &global_elems_flow {
                            let merged = existing
                                .get(name)
                                .copied()
                                .unwrap_or(Tag::Bottom)
                                .join(*element);
                            if existing.get(name).copied() != Some(merged) {
                                existing.insert(name.clone(), merged);
                                changed = true;
                            }
                        }
                    }
                    slot @ None => {
                        *slot = Some(global_elems_flow.clone());
                        changed = true;
                    }
                }
            }

            // A value returned is not passed anywhere, so `Return` needs nothing
            // here; `Unset` cannot reach a pass, because the verifier rejects it.
            debug_assert!(!matches!(block.term, Terminator::Unset));
        }
        // At the fixpoint, an elementwise comparison whose operand never
        // settled (`Bottom`, which codegen reads as unknown, like `Top`) may
        // meet an array at run time in a program with arrays, so its result
        // is `Top` too -- widened only now, because during the passes `Bottom`
        // is also "not reached yet", and a loop comparison widened then could
        // never come back to `Bool`. Widening is a change, so the passes run
        // again over whatever reads the result.
        if !changed && symbols.uses_arrays() {
            for block in &func.blocks {
                for inst in &block.insts {
                    if let Inst::Cmp { dst, op, lhs, rhs } = inst {
                        let unsettled = |value: &ValueId| values.get(value).copied().unwrap_or(Tag::Bottom) == Tag::Bottom;
                        if matches!(op, super::CmpOp::Eq | super::CmpOp::Ne | super::CmpOp::Lt
                                | super::CmpOp::Le | super::CmpOp::Gt | super::CmpOp::Ge)
                            && (unsettled(lhs) || unsettled(rhs))
                            && values.get(dst).copied() != Some(Tag::Top)
                        {
                            changed |= widen(&mut values, *dst, Tag::Top);
                        }
                    }
                }
            }
        }
        // The same at the fixpoint for a loop variable over an iterator that is
        // reached but holds nothing the pass tracks -- an array, a generator, an
        // untyped value. Its element stays `Bottom` during the passes (see the
        // `ForIter` seeding above), and `Bottom` claims nothing: a store built
        // from it never reaches a global's join. At module scope that left
        // `m = 10; for v in arr: m = m - v` reading `m` as an int after the loop
        // although it holds a NumPy scalar. An iterator whose element type is
        // only pending (`Some(Bottom)`, a global list not yet joined) is left
        // alone, so a later round can still settle it.
        if !changed {
            for block in &func.blocks {
                if let Terminator::ForIter { iter, element, .. } = &block.term {
                    let reached = !matches!(values.get(iter).copied(), None | Some(Tag::Bottom) | Some(Tag::Range));
                    if reached
                        && list_elems.get(iter).is_none()
                        && values.get(element).copied().unwrap_or(Tag::Bottom) == Tag::Bottom
                    {
                        changed |= widen(&mut values, *element, Tag::Top);
                    }
                }
            }
        }
        // The same for a subscript. One whose container has no element type
        // claims nothing, which is right while that type may still arrive and
        // wrong once nothing else will move: `total += f(xs)[0]` stored a
        // `Bottom`, the store left `total`'s tag where it was, and the loop read
        // `total` back as the `Int` it started as. A container whose element
        // type is only pending (`Some(Bottom)`, or a tuple position still
        // `Bottom`) is left for a later round, as the iterator above is.
        if !changed {
            for (index, block) in func.blocks.iter().enumerate() {
                if entry_locals[index].is_none() {
                    continue;
                }
                for inst in &block.insts {
                    let Inst::Subscript { dst, container, index: key } = inst else { continue };
                    let settled = |value: &ValueId| {
                        !matches!(values.get(value).copied(), None | Some(Tag::Bottom))
                    };
                    let pending_position = tuple_elems.get(container).is_some_and(|positions| {
                        const_ints.get(key).is_some_and(|offset| {
                            let length = positions.len() as i64;
                            let at = if *offset < 0 { offset + length } else { *offset };
                            at >= 0 && at < length && positions[at as usize].tag == Tag::Bottom
                        })
                    });
                    if settled(container)
                        && settled(key)
                        && !settled(dst)
                        && list_elems.get(container).copied() != Some(Tag::Bottom)
                        && !pending_position
                    {
                        changed |= widen(&mut values, *dst, Tag::Top);
                    }
                }
            }
        }
        if !changed {
            converged = true;
            break;
        }
    }

    if !converged {
        for tag in values.values_mut() { *tag = Tag::Top; }
        list_elems.clear(); arg_elems.clear(); tuple_elems.clear(); value_callees.clear();
    }
    TagInfo {
        iterations, converged,
        values,
        elems: list_elems,
        arg_elems,
        tuples: tuple_elems,
        callees: value_callees,
    }
}

/// Infer one tag per module global, joined over every store in every unit.
///
/// This is the interprocedural half the per-function pass cannot do: a global's
/// type is whatever *any* unit writes to it, so it is only knowable with all the
/// units in hand. A store's value tag may itself depend on a global load, so
/// this is a fixpoint too -- each round re-infers every function against the
/// globals learned so far, then widens each global by the stores that produced.
///
/// Also infers the element type of a global sequence, the same way: a global
/// list of functions stays a list of functions however many calls intervene,
/// where the per-function flow view is cleared by any user call.
///
/// Only ever widens, so it terminates for the same reason the inner pass does:
/// the lattice has finite height. `units` pairs each function with its module,
/// because a global's key is `(module, name)`.
///
/// `returns` is what a store *from a call* reads: `c = make_counter()` says
/// nothing about `c` until the return fixpoint has run, and without it every
/// such global settles at `Top` -- which is why `Program::build` calls this
/// once to seed and then again inside that fixpoint, recomputing from scratch
/// rather than joining onto the seeded answer. Joining would freeze the `Top`
/// the first round produced, for the same reason the round itself is rebuilt.
pub fn infer_global_tags_with_symbols(
    units: &[(String, Func)],
    returns: &ReturnTags,
    symbols: &Symbols,
) -> (GlobalTags, GlobalElems) {
    let mut globals = GlobalTags::new();
    let mut elems = GlobalElems::new();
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
                    elems.insert((module.clone(), name.clone()), Tag::Bottom);
                }
            }
        }
    }
    // The names whose element type nothing may claim, over the whole program --
    // one unit mutating a global behind the join's back is enough, and the read
    // that would be wrong is usually in another unit. Structural, so it is
    // computed once rather than per round.
    let unnamed: std::collections::HashSet<(String, String)> = units
        .iter()
        .flat_map(|(module, func)| {
            globals_with_unnamed_mutations(func)
                .into_iter()
                .map(|name| (module.clone(), name))
        })
        .collect();
    elems.retain(|key, _| !unnamed.contains(key));
    let mut progress = crate::telemetry::Analysis::new("global_tags");
    for _ in 0..MAX_PASSES.max(units.len().saturating_mul(4)) {
        progress.step();
        let mut changed = false;
        for (module, func) in units {
            let tags = infer_tags_full_with_symbols(
                func,
                module,
                &globals,
                &elems,
                &ParamTags::new(),
                &ParamElems::new(),
                &ParamTupleElems::new(),
                &ParamCallees::new(),
                &ParamMutations::new(),
                returns,
                &ReturnElems::new(),
                &AttrTags::new(),
                &MethodTargets::new(),
                symbols,
            );
            // Which globals this unit *mutates* rather than stores, and what
            // that lets into them. The store loop below cannot see any of it:
            // `xs = ["a"]` is the only store, so a whole-program join built
            // from stores alone says `xs` is a list of strings however many
            // ints another function appends to it -- and `xs[1] + 1` then
            // compiles as a string concatenation and prints garbage. Three
            // shapes did exactly that (`tests/cases/global_element_types.py`), and
            // the flow-sensitive view in the pass above cannot reach them
            // because the mutation is in a *different unit* from the read.
            for (name, element) in global_element_joins(func, &tags) {
                let key = (module.clone(), name);
                if unnamed.contains(&key) {
                    continue;
                }
                let existing = elems.get(&key).copied().unwrap_or(Tag::Bottom);
                let joined = existing.join(element);
                if joined != existing {
                    elems.insert(key, joined);
                    changed = true;
                }
            }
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
                        // The element type, joined the same way. `Bottom` claims
                        // nothing, exactly like the value tag -- and neither
                        // does a store into a name something else mutates
                        // behind the join's back.
                        if unnamed.contains(&(module.clone(), name.clone())) {
                            continue;
                        }
                        if let Some(element) = tags.element_of(*val) {
                            if element != Tag::Bottom {
                                let key = (module.clone(), name.clone());
                                let existing = elems.get(&key).copied().unwrap_or(Tag::Bottom);
                                let joined = existing.join(element);
                                if joined != existing {
                                    elems.insert(key, joined);
                                    changed = true;
                                }
                            }
                        }
                    }
                }
            }
        }
        if !changed {
            progress.settled();
            break;
        }
    }
    if !progress.converged() { return (GlobalTags::new(), GlobalElems::new()); }
    (globals, elems)
}


/// Globals whose element type no join can name, because something mutates one
/// in a way the mutation does not describe.
///
/// The companion to the `StoreGlobal` join in `infer_global_tags_with_symbols`,
/// and the reason it exists is that a store is not the only way something gets
/// into a list. `xs.append(2)`, `xs[1] = 7`, and handing `xs` to a callee that
/// appends are all invisible to a join over stores, so the element type such a
/// join publishes is *stale* -- and a stale element type is a wrong answer, not
/// a missed optimisation: the emitter compiles `xs[1] + 1` as a string
/// concatenation on a number. Three shapes did exactly that, and
/// `tests/cases/global_element_types.py` is them.
///
/// The per-unit pass already defends the reads that follow a mutation *in the
/// same unit* (`global_elems_flow`, and the `Top` it writes when a global is
/// handed to a callee). This is the same defence for a read in another unit,
/// which is where all three of those shapes lived.
///
/// Absent, not `Top`. The two are the same answer to codegen but not to the
/// passes: the `Subscript` arm claims nothing from a missing entry and leaves
/// the value `Bottom`, while a `Top` entry *widens* the subscript -- and a
/// `Top` argument is joined into the callee's parameter where a `Bottom` one is
/// skipped. Writing `Top` here cost `range_containers.py` its answer, by
/// turning a parameter that was `Range` into one that was not.
///
/// Structural, so it is computed once from the units rather than per round: no
/// arm of it reads a tag.
fn globals_with_unnamed_mutations(func: &Func) -> BTreeSet<String> {
    let mut global_of: HashMap<ValueId, &str> = HashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::LoadGlobal { dst, name } = inst {
                global_of.insert(*dst, name.as_str());
            }
        }
    }
    let mut unnamed: BTreeSet<String> = BTreeSet::new();
    if global_of.is_empty() {
        return unnamed;
    }
    let poison = |value: &ValueId, unnamed: &mut BTreeSet<String>| {
        if let Some(name) = global_of.get(value) {
            unnamed.insert((*name).to_owned());
        }
    };
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                // `append` and `extend` name what they add and are joined in
                // by `global_element_joins`; every other method is taken at
                // its word only when it provably cannot introduce a new
                // element type -- a sort permutes, a pop removes -- and
                // anything else, known or not, could.
                Inst::CallMethod { obj, name, .. } => match name.as_str() {
                    "append" | "extend" | "sort" | "reverse" | "pop" | "remove" | "clear"
                    | "index" | "count" | "copy" | "keys" | "values" | "items" | "get" => {}
                    _ => poison(obj, &mut unnamed),
                },
                // A store into the sequence replaces an element with something
                // the store's own value names, but nothing here follows which
                // index -- and one element of another type is enough.
                Inst::SetSubscript { container, .. } | Inst::SetSlice { container, .. } => {
                    poison(container, &mut unnamed)
                }
                _ => {}
            }
            // A global handed to a callee, which may append anything to it --
            // the shape the per-unit pass writes `Top` for, extended to the
            // units that only *read* the global and so never see the call.
            for argument in mutable_arguments(inst) {
                poison(argument, &mut unnamed);
            }
            // An alias is a mutation waiting to happen: `ys = xs` then
            // `ys.append(2)` mutates `xs`, and the append is claimed for `ys`.
            // Nothing here tracks aliases, so the honest answer for a global
            // whose load is stored anywhere is that it is unknown.
            match inst {
                Inst::StoreGlobal { val, .. } | Inst::StoreLocal { val, .. } => {
                    poison(val, &mut unnamed)
                }
                _ => {}
            }
        }
        // Returning one hands it to a caller that may do any of the above.
        if let Terminator::Return(value) = &block.term {
            poison(value, &mut unnamed);
        }
    }
    unnamed
}

/// What each global sequence this unit adds to is thereby known to hold.
///
/// The precise half of the pair above: `append` and `extend` say what goes in,
/// and joining it is what gives a global list built by appending -- which is
/// how most global lists exist -- an element type at all. A name in
/// `globals_with_unnamed_mutations` is not asked; nothing it holds can be
/// trusted.
fn global_element_joins(func: &Func, tags: &TagInfo) -> Vec<(String, Tag)> {
    let mut global_of: HashMap<ValueId, &str> = HashMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::LoadGlobal { dst, name } = inst {
                global_of.insert(*dst, name.as_str());
            }
        }
    }
    let mut found: Vec<(String, Tag)> = Vec::new();
    if global_of.is_empty() {
        return found;
    }
    let claim = |value: &ValueId, element: Tag, found: &mut Vec<(String, Tag)>| {
        // `Bottom` claims nothing, exactly as it does in the store join: the
        // value has no tag *yet*, and the round after this one will have it.
        if element == Tag::Bottom {
            return;
        }
        if let Some(name) = global_of.get(value) {
            found.push(((*name).to_owned(), element));
        }
    };
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                Inst::CallMethod { obj, name, args, .. } if name == "append" => {
                    if let Some(value) = args.first() {
                        claim(obj, tags.tag(*value), &mut found);
                    }
                }
                Inst::CallMethod { obj, name, args, .. } if name == "extend" => {
                    // Only when the source's element type is known; an unknown
                    // one is what `globals_with_unnamed_mutations` is for.
                    if let Some(source) = args.first() {
                        match tags.element_of(*source) {
                            Some(element) => claim(obj, element, &mut found),
                            None => found.push((
                                global_of.get(obj).map(|name| (*name).to_owned()).unwrap_or_default(),
                                Tag::Top,
                            )),
                        }
                    }
                }
                // The comprehension append, which is a different instruction
                // from the method of the same name.
                Inst::ListAppend { list, value } => claim(list, tags.tag(*value), &mut found),
                Inst::ListExtend { list, source } => {
                    if let Some(element) = tags.element_of(*source) {
                        claim(list, element, &mut found);
                    }
                }
                _ => {}
            }
        }
    }
    found.retain(|(name, _)| !name.is_empty());
    found
}

#[cfg(test)]
pub fn infer_global_tags(
    units: &[(String, Func)],
    returns: &ReturnTags,
) -> (GlobalTags, GlobalElems) {
    infer_global_tags_with_symbols(units, returns, &Symbols::default())
}


/// The loops that iterate `enumerate(xs)` (one argument) or `zip(a, b, ...)`
/// (two or more, no `strict`), by every value that names the iterator: the
/// `GetIter` and each block parameter it is carried into. A parameter reached
/// by two different iterators names neither.
fn tuple_iterables(func: &Func) -> HashMap<ValueId, (Builtin, Vec<ValueId>)> {
    let mut built: HashMap<ValueId, (Builtin, Vec<ValueId>)> = HashMap::new();
    for inst in func.blocks.iter().flat_map(|block| block.insts.iter()) {
        if let Inst::CallBuiltin { dst, builtin, args, key: None, reverse: None, .. } = inst {
            let fits = match builtin {
                Builtin::Enumerate => args.len() == 1,
                Builtin::Zip => args.len() >= 2,
                _ => false,
            };
            if fits {
                built.insert(*dst, (*builtin, args.clone()));
            }
        }
    }
    let mut source: HashMap<ValueId, Option<ValueId>> = HashMap::new();
    for inst in func.blocks.iter().flat_map(|block| block.insts.iter()) {
        if let Inst::GetIter { dst, iterable } = inst {
            if built.contains_key(iterable) {
                source.insert(*dst, Some(*iterable));
            }
        }
    }
    loop {
        let mut changed = false;
        for block in &func.blocks {
            for (target, args) in block.term.edges() {
                for (arg, param) in args.iter().zip(&func.blocks[target.0 as usize].params) {
                    let Some(incoming) = source.get(arg).copied() else { continue };
                    let merged = match source.get(param).copied() {
                        None => incoming,
                        Some(existing) if existing == incoming => existing,
                        Some(_) => None,
                    };
                    if source.get(param).copied() != Some(merged) {
                        source.insert(*param, merged);
                        changed = true;
                    }
                }
            }
        }
        if !changed {
            break;
        }
    }
    source
        .into_iter()
        .filter_map(|(value, iterable)| Some((value, built.get(&iterable?)?.clone())))
        .collect()
}
