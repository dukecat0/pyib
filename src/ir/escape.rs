//! Where an allocation dies.
//!
//! What DESIGN.md#memory's *Layer 0 — regions* calls the tracking gate. Reporting
//! only: nothing here changes what is emitted.
//! The question it answers, per allocation, is whether the value can still be
//! reached after the region that made it ends — because that is exactly the
//! condition under which rolling the region back would free something live.
//!
//! Two regions are asked about, and the difference between them is the whole
//! point. A value that outlives its *function* is unbounded growth in a
//! long-running program. A value that outlives the *loop body* it was allocated
//! in is unbounded growth in that loop, which is the case DESIGN.md's
//! measurements are made of and the one a user notices. Everything else — an
//! allocation used and dropped within one iteration — is what regions reclaim
//! for free.
//!
//! It lives here rather than in the emitter for the reason every whole-function
//! question does: this needs def-use and a real CFG, and the emitter has
//! neither. See DESIGN.md, *Trapping a stack overflow*, for the last time that
//! was learned the expensive way.

use std::collections::{BTreeMap, BTreeSet, HashMap};

use super::symbols::Symbols;
use super::tags::{Tag, TagInfo};
use super::types::{BlockId, Builtin, Const, Func, Inst, LocalId, Terminator, ValueId};

/// Why a value outlives its region.
#[derive(Clone, PartialEq, Eq, Debug)]
pub enum Reason {
    Returned,
    /// Handed to the caller by a generator, whose frame outlives the step.
    Yielded,
    StoredInAGlobal(String),
    /// Stored into a container, object or exception that itself escapes. The
    /// value named is the thing it was stored into, which is what makes a
    /// report readable: the chain is what the user has to break.
    StoredInto(ValueId),
    Raised,
    /// Passed to a call, so whether it escapes is the callee's business.
    /// Conservative until the analysis goes interprocedural — the honest answer
    /// today, and the report counts these separately so the cost of that
    /// imprecision is visible rather than assumed.
    PassedTo(String),
    /// Captured by a generator frame, which by construction outlives the call
    /// that built it.
    CapturedByGenerator(String),
    /// Read after the loop that allocated it — the loop-region answer only.
    UsedAfterTheLoop,
    /// Reachable through a local slot whose value escapes by some other route.
    /// Kept as its own reason because it is the one an author can act on: the
    /// variable is the thing to stop assigning.
    ThroughLocal(String),
    /// Not this frame's to free. A parameter, a global, an attribute or element
    /// read out of one, or a value the in-flight exception carries: all of them
    /// belong to something that outlives the call, so anything stored into one
    /// outlives it too.
    OwnedElsewhere,
    /// An array a *view* of which escapes. A view owns no buffer -- `a[1:]` is a
    /// descriptor over `a`'s allocation -- so the base has to outlive every view
    /// of it, and the value named is the view, because the view is what the
    /// author would have to stop handing out.
    AliasedByView(ValueId),
}

impl std::fmt::Display for Reason {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Reason::Returned => write!(f, "returned"),
            Reason::Yielded => write!(f, "yielded"),
            Reason::StoredInAGlobal(name) => write!(f, "stored in global '{name}'"),
            Reason::StoredInto(value) => write!(f, "stored into {value}, which escapes"),
            Reason::AliasedByView(value) => {
                write!(f, "shared with {value}, a view of it that escapes")
            }
            Reason::Raised => write!(f, "raised"),
            Reason::PassedTo(name) => write!(f, "passed to {name}()"),
            Reason::CapturedByGenerator(name) => write!(f, "captured by generator {name}()"),
            Reason::UsedAfterTheLoop => write!(f, "read after the loop"),
            Reason::ThroughLocal(name) => write!(f, "reachable through '{name}', which escapes"),
            Reason::OwnedElsewhere => write!(f, "stored into something the caller owns"),
        }
    }
}

/// One allocation and what becomes of it.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Site {
    pub value: ValueId,
    /// What was allocated, in source terms: "list", "dict", "instance".
    pub what: &'static str,
    pub block: BlockId,
    /// Whether the allocation is inside a loop, which is what turns "escapes"
    /// into "grows with the iteration count".
    pub in_loop: bool,
    /// `None` when it dies with its frame.
    pub escapes_frame: Option<Reason>,
    /// `None` when it dies with its loop body, or when it is not in a loop.
    pub escapes_loop: Option<Reason>,
}

impl Site {
    /// The allocations that make a program grow without bound: allocated in a
    /// loop, still reachable when the iteration ends.
    pub fn grows(&self) -> bool {
        self.in_loop && self.escapes_loop.is_some()
    }
}

/// Which methods can keep the receiver they were called on.
///
/// `n.register()` where `register` does `all.append(self)` puts the instance in
/// a global, and nothing at the call site says so. Answering that needs the
/// callee, which is why this is a whole-program fact handed in rather than
/// something one function's analysis can work out -- and why it is the first
/// interprocedural thing the analysis knows.
///
/// It only started to matter when instances became reclaimable. A list is never
/// the receiver of a method that could store it -- `xs.pop()` runs in the
/// runtime, which has nowhere to put a receiver -- so before instances were
/// tracked the question had no consequence.
#[derive(Clone, Debug)]
pub enum Receivers {
    /// Any method might keep its receiver. The honest answer before the
    /// program's methods have been looked at, and what the summary pass below
    /// uses on itself -- which is what keeps that pass one walk rather than a
    /// fixpoint over the call graph.
    Unknown,
    /// These provably cannot. Anything not named here still might, which is
    /// what makes a method the program did not lower -- and so could not be
    /// summarised -- safe by default.
    KnownSafe(BTreeSet<String>),
}

impl Default for Receivers {
    fn default() -> Self {
        Receivers::Unknown
    }
}

impl Receivers {
    fn can_retain(&self, method: &str) -> bool {
        match self {
            Receivers::Unknown => true,
            Receivers::KnownSafe(safe) => !safe.contains(method),
        }
    }
}

/// Which calls hand back a value the caller may treat as its own.
///
/// The counterpart of [`Receivers`], and the second interprocedural fact the
/// analysis knows. `Receivers` asks whether a call keeps something; this asks
/// whether it *gives* something away outright — whether the value it returns
/// was built in the callee's own frame and is reachable from nowhere else.
///
/// It exists for one shape, and the shape is the reason `benchmark_objects`
/// kept 68 bytes an iteration when everything else in the corpus was flat:
///
/// ```python
/// p = p.shifted(...)   # in a loop
/// ```
///
/// The instance is allocated in `shifted`, which returns it — so `shifted`'s
/// region cannot take it. It arrives in the caller as a *call result*, which
/// the analysis treats as owned elsewhere, so the caller's region will not
/// either. Nothing frees it, and the loop grows by one instance an iteration.
/// Knowing the callee built it fresh is what lets the caller take ownership.
///
/// Two key spaces, because the two call shapes name their callee differently.
/// `CallMethod` dispatches on a bare method name, so two classes with a
/// `copy()` are one entry and either of them returning something it did not
/// build disqualifies both. `CallStatic` names a unit directly, but the name at
/// the call site may be bare or already qualified, so it is resolved against
/// the calling unit's module — the same resolution codegen does — and keyed by
/// the resolved unit name.
#[derive(Clone, Debug, Default)]
pub enum Fresh {
    /// Nothing summarised, so no call result may be taken. The safe default,
    /// and what every call result was before this existed.
    #[default]
    Unknown,
    /// These provably hand back an allocation of their own. Anything not named
    /// is assumed not to.
    KnownFresh {
        /// Bare method names, for `CallMethod`.
        methods: BTreeSet<String>,
        /// Resolved unit names, for `CallStatic`.
        units: BTreeSet<String>,
    },
}

impl Fresh {
    fn gives_away_method(&self, name: &str) -> bool {
        match self {
            Fresh::Unknown => false,
            Fresh::KnownFresh { methods, .. } => methods.contains(name),
        }
    }

    fn gives_away_unit(&self, name: &str) -> bool {
        match self {
            Fresh::Unknown => false,
            Fresh::KnownFresh { units, .. } => units.contains(name),
        }
    }
}

/// The unit name a `CallStatic::func` names, resolved the way codegen does.
///
/// The name at the call site may be bare (`helper`) or already qualified
/// (`m:helper`); `Symbols` resolves a bare one against the calling module and
/// follows aliases for a qualified one, which is what `resolve_ir_name` in
/// `ir_codegen.rs` does with the same two entry points.
fn resolve_static_target(symbols: &Symbols, module: &str, name: &str) -> String {
    if name.contains(':') {
        symbols.resolve_key(name)
    } else {
        symbols.resolve(module, name)
    }
}

/// The instruction that defines `value`, if any does.
fn defining_inst<'a>(func: &'a Func, value: ValueId) -> Option<&'a Inst> {
    func.blocks
        .iter()
        .flat_map(|block| &block.insts)
        .find(|inst| inst.defined_value() == Some(value))
}

/// Whether `value` is an allocation this frame made and nothing else can reach
/// through the act of making it.
///
/// The `__init__` clause is the one that is not obvious. `Construct` records
/// its *arguments* as escaping, but says nothing about the instance — and an
/// `__init__` that does `registry.append(self)` has put the instance somewhere
/// the caller cannot see. `Receivers` already summarises exactly that question
/// for every method including `__init__`, so this asks it rather than assuming.
fn is_fresh_allocation(
    func: &Func,
    tags: &TagInfo,
    receivers: &Receivers,
    value: ValueId,
) -> bool {
    let Some(inst) = defining_inst(func, value) else {
        return false;
    };
    if allocates(inst, tags).is_none() {
        return false;
    }
    let constructs_instance = matches!(inst, Inst::Construct { .. })
        || matches!(inst, Inst::CallValue { callee, .. } if tags.tag(*callee) == Tag::Class);
    if constructs_instance && receivers.can_retain("__init__") {
        return false;
    }
    true
}

/// Whether `value` is one this frame owns outright: a fresh allocation, or the
/// result of a call whose callee provably hands back an allocation of its own.
///
/// The shared predicate behind both `returns_fresh`'s local-indirection arm and
/// `rebind_reclaimable_locals`'s stored-value arm. The two call shapes are the
/// two halves of `Fresh`: a `CallMethod` is keyed by bare method name, a
/// `CallStatic` by its resolved unit name.
fn value_is_owned(
    func: &Func,
    tags: &TagInfo,
    receivers: &Receivers,
    fresh: &Fresh,
    symbols: &Symbols,
    module: &str,
    value: ValueId,
) -> bool {
    match defining_inst(func, value) {
        Some(Inst::CallMethod { name, generator, .. }) => {
            !*generator && fresh.gives_away_method(name)
        }
        Some(Inst::CallStatic { func: callee, .. }) => {
            fresh.gives_away_unit(&resolve_static_target(symbols, module, callee))
        }
        _ => is_fresh_allocation(func, tags, receivers, value),
    }
}

/// Whether the only thing that ever looks at `value` is a `Return` of it.
///
/// Deliberately blunt. A returned allocation that is *also* stored in a global,
/// appended to a list or passed along an edge is reachable by a second route,
/// and the caller taking ownership of it would free something still named. The
/// cheapest sound way to rule all of that out at once is to require that
/// nothing but the return ever mentions it.
fn used_only_by_returns(func: &Func, value: ValueId) -> bool {
    for block in &func.blocks {
        if block
            .insts
            .iter()
            .any(|inst| inst.used_values().contains(&value))
        {
            return false;
        }
        // Edge arguments count as uses, so a value carried into a block
        // parameter fails here rather than silently qualifying.
        if block.term.used_values().contains(&value)
            && !matches!(&block.term, Terminator::Return(returned) if *returned == value)
        {
            return false;
        }
    }
    true
}

/// Whether every value stored into `local` satisfies `owned`, and the store is
/// each value's only use. The shared half of `returns_fresh`'s local
/// indirection and `rebind_reclaimable_locals`'s stored-value arm: both ask
/// "can this slot's contents be named anywhere else", and the answer is no only
/// when every stored value has no other name.
fn all_stored_owned_and_sole(
    func: &Func,
    local: LocalId,
    mut owned: impl FnMut(ValueId) -> bool,
) -> bool {
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::StoreLocal { local: target, val } = inst {
                if *target == local && (!owned(*val) || !stores_only_into(func, *val, local)) {
                    return false;
                }
            }
        }
    }
    true
}

/// Whether this function's every return hands back an allocation of its own.
///
/// One walk, like [`retains_receiver`], and deliberately not a fixpoint: a
/// function whose return came from a call it made is answered "no", which is
/// the safe direction.
///
/// The returned value has to be the allocation itself, or one level of local
/// indirection around it: `return Point(x, y)` qualifies, and so does
/// `p = Point(x, y); return p`, where `p` is not a parameter and every value
/// stored into it is a fresh allocation used nowhere else. A store-and-load
/// around a *call* result does not — that is still future work, and each case
/// it misses simply leaks as it does today.
pub fn returns_fresh(func: &Func, tags: &TagInfo, receivers: &Receivers) -> bool {
    if func.is_generator {
        return false;
    }
    let caller_owned: BTreeSet<LocalId> = (0..func.param_count as u32)
        .map(LocalId)
        .chain(func.vararg)
        .chain(func.kwarg)
        .collect();
    let mut returns_anything = false;
    for block in &func.blocks {
        let Terminator::Return(value) = &block.term else {
            continue;
        };
        returns_anything = true;
        let fresh = match defining_inst(func, *value) {
            Some(Inst::LoadLocal { local, .. }) if !caller_owned.contains(local) => {
                all_stored_owned_and_sole(func, *local, |stored| {
                    is_fresh_allocation(func, tags, receivers, stored)
                })
            }
            _ => is_fresh_allocation(func, tags, receivers, *value),
        };
        if !fresh || !used_only_by_returns(func, *value) {
            return false;
        }
    }
    returns_anything
}

/// Whether every use of `value` merely *reads* the thing it names.
///
/// A whitelist of two, defaulting to no, because this is the guard that decides
/// whether a second reference to an instance can exist. Reading an attribute
/// and calling a method that provably does not keep its receiver are the two
/// uses that provably create no alias; anything else — a store into another
/// local, an append, an edge argument, a return — might, and is refused
/// without being enumerated.
fn uses_are_reads_only(func: &Func, receivers: &Receivers, value: ValueId) -> bool {
    for block in &func.blocks {
        for inst in &block.insts {
            if !inst.used_values().contains(&value) {
                continue;
            }
            let reads_only = match inst {
                Inst::GetAttr { obj, .. } => *obj == value,
                Inst::CallMethod { obj, name, args, generator, .. } => {
                    *obj == value
                        && !*generator
                        && !receivers.can_retain(name)
                        && !args.contains(&value)
                }
                _ => false,
            };
            if !reads_only {
                return false;
            }
        }
        if block.term.used_values().contains(&value) {
            return false;
        }
    }
    true
}

/// Locals whose previous value dies the moment they are reassigned.
///
/// DESIGN.md#memory's interprocedural case. A region cannot reclaim `p` in
/// `p = p.shifted(...)`: `p` is live at the loop header, so the value the
/// previous iteration left in it is still readable and rolling the iteration
/// back would free it. But the moment `p` is *rebound*, the value it held is
/// unreachable — provided nothing else ever got hold of it, which is what the
/// conditions below establish.
///
/// A local qualifies when all of:
///
///   * it is not a parameter, so what it holds is not the caller's;
///   * every value stored into it is a fresh allocation — this frame's, or one
///     a `Fresh` method handed over — and that store is the value's only use,
///     so no other name for it was ever made;
///   * every value loaded out of it is only ever read: an attribute access, or
///     a call to a method that provably does not keep its receiver.
///
/// The conservative direction is refusing, which leaks exactly as today.
///
/// This is *not* a general last-use analysis and does not try to be. It answers
/// one question — "can the slot's previous occupant still be named?" — and the
/// answer is no only when the value never left the slot.
pub fn rebind_reclaimable_locals(
    func: &Func,
    tags: &TagInfo,
    receivers: &Receivers,
    fresh: &Fresh,
    symbols: &Symbols,
    module: &str,
) -> BTreeSet<LocalId> {
    // A module body's locals are globals, and a generator's frame outlives the
    // call — in both, the slot's previous occupant can still be named by
    // something this function cannot see.
    if func.is_module_body || func.is_generator {
        return BTreeSet::new();
    }
    let caller_owned: BTreeSet<LocalId> = (0..func.param_count as u32)
        .map(LocalId)
        .chain(func.vararg)
        .chain(func.kwarg)
        .collect();

    let mut stored: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();
    let mut loaded: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                Inst::StoreLocal { local, val } => stored.entry(*local).or_default().push(*val),
                Inst::LoadLocal { dst, local } => loaded.entry(*local).or_default().push(*dst),
                _ => {}
            }
        }
    }

    stored
        .iter()
        .filter(|(local, _)| !caller_owned.contains(local))
        .filter(|(local, values)| {
            values.iter().all(|value| {
                // The store into this local has to be the whole life of the
                // value: anything else that mentions it is a second name.
                value_is_owned(func, tags, receivers, fresh, symbols, module, *value)
                    && stores_only_into(func, *value, **local)
            })
        })
        .filter(|(local, _)| {
            loaded
                .get(local)
                .map(|loads| {
                    loads
                        .iter()
                        .all(|load| uses_are_reads_only(func, receivers, *load))
                })
                .unwrap_or(true)
        })
        .map(|(local, _)| *local)
        .collect()
}

/// Whether `value`'s only use is being stored into `local`.
fn stores_only_into(func: &Func, value: ValueId, local: LocalId) -> bool {
    for block in &func.blocks {
        for inst in &block.insts {
            if !inst.used_values().contains(&value) {
                continue;
            }
            match inst {
                Inst::StoreLocal { local: target, val } if *val == value && *target == local => {}
                _ => return false,
            }
        }
        if block.term.used_values().contains(&value) {
            return false;
        }
    }
    true
}

/// Whether this function lets the receiver it was called on outlive the call.
///
/// Asked of a method, whose receiver is its first parameter. The body is walked
/// with that parameter's caller-owned seeding suppressed -- the seeding exists
/// to make a *store into* `self` escape, which is a different question and
/// would answer this one "yes" for every method there is.
///
/// Deliberately one pass and not a fixpoint: a method that calls another method
/// on `self` is answered by `Receivers::Unknown`, so it comes out retaining.
/// That is the safe direction, and the shape is rare enough that the precision
/// is not worth a call graph.
pub fn retains_receiver(func: &Func, tags: &TagInfo) -> bool {
    if func.param_count == 0 {
        return true;
    }
    // A generator method's frame outlives the call by construction, and
    // everything it captured is in it -- the receiver included.
    if func.is_generator {
        return true;
    }
    let receiver = LocalId(0);
    let escaping = escaping_values_seeded(func, tags, &Receivers::Unknown, Some(receiver), &Unseeded::default());
    // `self` reaches the rest of the body through loads, so this asks whether
    // any value that came out of the slot escapes.
    func.blocks
        .iter()
        .flat_map(|block| &block.insts)
        .any(|inst| match inst {
            Inst::LoadLocal { dst, local } => *local == receiver && escaping.contains_key(dst),
            _ => false,
        })
}

/// Every allocation in one function, in definition order.
pub fn analyse(func: &Func, tags: &TagInfo, receivers: &Receivers) -> Vec<Site> {
    let context = StructuralContext::new(func);
    let loops = context.loops();
    let escaping = escaping_values_with_aliases(
        func,
        tags,
        receivers,
        None,
        &Unseeded::default(),
        &context.aliases,
    );
    let mut sites = Vec::new();

    for (index, block) in func.blocks.iter().enumerate() {
        let block_id = BlockId(index as u32);
        for inst in &block.insts {
            let Some(what) = allocates(inst, tags) else {
                continue;
            };
            let Some(value) = inst.defined_value() else {
                continue;
            };
            let enclosing = loops.iter().find(|body| body.contains(&block_id));
            let escapes_frame = escaping.get(&value).cloned();
            let escapes_loop = match (enclosing, &escapes_frame) {
                // Outliving the frame outlives every loop inside it, and the
                // frame reason is the more useful one to report.
                (Some(_), Some(reason)) => Some(reason.clone()),
                (Some(body), None) => {
                    escapes_body(&context, value, body).then_some(Reason::UsedAfterTheLoop)
                }
                (None, _) => None,
            };
            sites.push(Site {
                value,
                what,
                block: block_id,
                in_loop: enclosing.is_some(),
                escapes_frame,
                escapes_loop,
            });
        }
    }
    if std::env::var_os("PYIB_DEBUG_ESCAPE").is_some() {
        eprintln!(
            "SITES[{}]: {:?}",
            func.name,
            sites.iter()
                .map(|s| (s.value, s.what, s.escapes_frame.as_ref().map(|r| r.to_string())))
                .collect::<Vec<_>>()
        );
    }
    sites
}

/// What this instruction allocates, if anything.
///
/// Deliberately asks the *tag* rather than the instruction alone wherever the
/// instruction can go either way: `a + b` allocates when it is string
/// concatenation and does not when it is arithmetic, and a method call
/// allocates when it returns a string or a list. The lattice is what tells the
/// two apart, and getting it wrong in the safe direction here means reporting
/// an allocation that is not one, which the report shows rather than hides.
fn allocates(inst: &Inst, tags: &TagInfo) -> Option<&'static str> {
    let heap = |value: ValueId| -> bool { on_the_heap(tags.tag(value)) };
    match inst {
        Inst::BuildSeq { tuple, .. } => Some(if *tuple { "tuple" } else { "list" }),
        // A constant *tuple* is built rather than carried: `emit_const`
        // allocates a row and appends the elements, so one `LOAD_CONST` inside
        // a loop allocates once per iteration. Every other kind of constant is
        // immediate or interned and allocates nothing.
        //
        // Worth stating because it was the largest thing regions still leaked
        // once ids started being reused: `{"a": i, "b": i + 1}` compiles to a
        // `BUILD_CONST_KEY_MAP` over a constant key tuple, so a dict literal in
        // a loop was building and dropping a tuple nobody counted.
        Inst::Const { value: Const::Tuple(_), .. } => Some("tuple"),
        Inst::Const { value: Const::BigInt(_), .. } => Some("bigint"),
        Inst::BuildMap { .. } | Inst::BuildConstKeyMap { .. } => Some("dict"),
        // A set literal allocates a row and a slot table, both reclaimable by
        // the region exactly as a dict's are. The `set()` builtin is covered
        // by the builtin arm below.
        Inst::BuildSet { .. } => Some("set"),
        Inst::BuildString { .. } => Some("string"),
        // Formatting may return its string argument unchanged. Such a result
        // belongs to the source's owner and cannot be reclaimed as fresh.
        Inst::FormatValue { val, conversion, .. } =>
            ((*conversion == 2 && !matches!(tags.tag(*val), Tag::Tuple | Tag::Object | Tag::Top | Tag::Bottom))
                || tags.tag(*val).is_number()).then_some("string"),
        Inst::Construct { .. } => Some("instance"),
        Inst::MakeExc { .. } => Some("exception"),
        // A call through a value allocates here only when the callee is known
        // to be a class or an exception class -- the two shapes that construct
        // fresh storage in this frame. An unknown callee's result was built by
        // whatever it turned out to be, so it counts as owned elsewhere, the
        // same as any other call result.
        Inst::CallValue { callee, .. } if tags.tag(*callee) == Tag::Class => Some("instance"),
        Inst::CallValue { callee, .. } if tags.tag(*callee) == Tag::ExcClass => {
            Some("exception")
        }
        Inst::MakeGenerator { .. } => Some("generator"),
        // A `range(...)` is a row in `runtime/containers.c`'s range table, and
        // that table recycles now, so the row is this frame's to hand back.
        // Until it did there was nothing to say here: an untrackable
        // allocation and an untracked one measure alike.
        Inst::MakeRange { .. } => Some("range"),
        // A complex constant or `complex(re, im)` is a row in the complex
        // table, which recycles like a range row does.
        Inst::Const { value: Const::Complex(_, _), .. } => Some("complex"),
        Inst::Slice { .. } => Some("slice"),
        // Array arithmetic, negation and comparison always build a fresh
        // array -- `pyib_numpy_binary`, the unary kernels and `matmul` are
        // called without an output buffer -- and so do the NumPy calls
        // `effects::numpy_fresh` names. Freed by the region like any other
        // temporary; a view of one keeps it alive through the view edges below.
        // Before these were counted, every array temporary in a function lived
        // until a collection, and a function more than one call deep never
        // collects: GPT-2's prompt pass held every layer's temporaries at once.
        Inst::Bin { dst, op, .. } if !op.is_inplace() && tags.tag(*dst) == Tag::Array => Some("array"),
        Inst::Un { dst, .. } | Inst::Cmp { dst, .. } if tags.tag(*dst) == Tag::Array => Some("array"),
        Inst::CallStdlib { dst, member, args, kwnames, .. }
            if tags.tag(*dst) == Tag::Array
                && super::effects::numpy_fresh(member, args.len() - kwnames.len(), kwnames) =>
        {
            Some("array")
        }
        // Tag-dependent: an allocation only when the result lives on the heap.
        // For `+` that means string concatenation rather than arithmetic; for
        // `*` it can now mean **list repetition** -- `[None] * n` builds a
        // fresh list this frame owns, and classifying it as a string would
        // free the list's buffers with the string releaser.
        // An exact tuple multiplied by one can be its caller's own tuple.
        Inst::Bin { dst, op, .. } if op.base() == super::types::BinOp::Mul && tags.tag(*dst) == Tag::Tuple => None,
        Inst::Bin { dst, op, .. } if op.is_inplace() && tags.tag(*dst) == Tag::List => None,
        Inst::Bin { op, lhs, rhs, .. }
            if matches!(op.base(), super::types::BinOp::Add | super::types::BinOp::Sub | super::types::BinOp::Mul
                | super::types::BinOp::FloorDiv | super::types::BinOp::Mod)
                && matches!(tags.tag(*lhs), Tag::Int | Tag::Bool | Tag::BigInt | Tag::Integer)
                && matches!(tags.tag(*rhs), Tag::Int | Tag::Bool | Tag::BigInt | Tag::Integer) => Some("bigint"),
        Inst::Bin { dst, .. } => match tags.tag(*dst) {
            Tag::List => Some("list"),
            // `a | b`, `a & b`, `a - b`, `a ^ b` between sets each build a
            // fresh row and slot table -- `pyib_set_union` and its neighbours
            // start with `pyib_set_new()` -- so the result is this frame's the
            // same way a list repetition is.
            Tag::Set => Some("set"),
            // A complex operand makes the result a fresh complex row, the same
            // way a slice makes a slice.
            Tag::Complex => Some("complex"),
            _ => heap(*dst).then_some("string"),
        },
        // A builtin's result is an allocation only when it provably builds a
        // fresh one. `str(n)` of a number always renders a fresh string; of a
        // string it is the value itself, and of an unknown tag it might be
        // either, so only the number case is one this frame owns. Tuple
        // construction can return its input; the other copy builtins build
        // fresh containers. `min`/`max` hand back an
        // element, and every other builtin returns a number or None, so those
        // allocate nothing here.
        Inst::CallBuiltin { builtin, args, .. } => match builtin {
            Builtin::Str => (tags.tag(args[0]).is_number()
                || matches!(tags.tag(args[0]), Tag::BigInt | Tag::Integer)).then_some("string"),
            Builtin::Sum => Some("bigint"),
            Builtin::List | Builtin::Reversed => Some("list"),
            // Exact tuple inputs are returned unchanged; an unsettled input
            // may therefore alias storage owned by another frame.
            Builtin::Tuple => args.first().is_none_or(|arg|
                !matches!(tags.tag(*arg), Tag::Tuple | Tag::Top | Tag::Bottom)).then_some("tuple"),
            // The new container builders: `sorted` copies, `enumerate`/`zip`
            // build fresh tuples inside a fresh list, and `divmod` builds a
            // fresh tuple. All four are this frame's allocation, so they get
            // released by the region like the copy builtins.
            Builtin::Sorted | Builtin::Enumerate | Builtin::Zip | Builtin::Map => Some("list"),
            Builtin::DivMod => Some("tuple"),
            Builtin::Dict => Some("dict"),
            Builtin::Complex => Some("complex"),
            // `frozenset(...)` builds the same row a `set(...)` does -- one
            // table, one flag apart -- so it is the same allocation and was
            // missing only because the tag arm above was written for `set`.
            Builtin::Set | Builtin::Frozenset => Some("set"),
            Builtin::Bytes => Some("list"),
            // Custom __repr__ can return an existing string. The structural
            // and scalar renderers build fresh strings.
            Builtin::Repr => (!matches!(tags.tag(args[0]), Tag::Tuple | Tag::Object | Tag::Top | Tag::Bottom)).then_some("string"),
            // `chr`/`hex` build a string
            // too, and `input()` copies the line into the string table.
            Builtin::Chr | Builtin::Hex | Builtin::Input => Some("string"),
            // `any`/`all`/`round`/`pow`/`ord`/`isinstance` answer a number or a
            // bool, and `min`/`max` hand back an element, so those allocate
            // nothing here.
            _ => None,
        },
        // A builtin method on a builtin receiver that builds a fresh value
        // returns a concrete heap tag -- `s.upper()` a string, `xs.split()` a
        // list. One that hands a value back (`d.get`, `xs.pop`) returns `Top`.
        // A *user* method is not this frame's allocation even when its return
        // tag is concrete: `self.get(k)` returning a tuple from a cache, judged
        // by its `Tuple` tag alone, was freed at the end of the caller's loop
        // iteration while the cache still held it (`tests/cases/
        // cached_method_result.py`). So the receiver must be a builtin type
        // that has this method.
        Inst::CallMethod { dst, obj, name, .. }
            if super::builtins::has_method(tags.tag(*obj), name) => match tags.tag(*dst) {
            Tag::Str => Some("string"),
            Tag::List => Some("list"),
            Tag::Tuple => Some("tuple"),
            Tag::Bytes => Some("list"),
            _ => None,
        },
        // A call *result* is deliberately not an allocation site here. Whatever
        // it is, this frame did not build it: a user function's return value was
        // allocated in the callee's region and promoted, and a builtin's may not
        // be fresh at all -- `min(xs)` hands back an element of `xs` and
        // `os.getenv(k)` a string owned by the environment dict. Counting them
        // inflated both sides of the report, since the seeding then marks every
        // one as owned elsewhere. The callee's own report covers what it
        // allocated.
        _ => None,
    }
}

/// Whether a method on this receiver provably cannot retain its *arguments*.
///
/// True only for the builtin types with no mutating method at all: a `str` and a
/// `tuple` are immutable, so every method the runtime offers on one reads its
/// arguments and returns something fresh. There is no `s.append(x)` to put an
/// argument anywhere that outlives the call.
///
/// A mutable builtin -- list, dict, set -- is deliberately not here even though
/// its methods are equally the runtime's, because the question is not who runs
/// the method but where the argument ends up: `xs.append(v)` puts `v` in `xs`,
/// and `xs` may outlive the loop the argument was allocated in.
fn method_receiver_is_immutable(tag: Tag) -> bool {
    matches!(tag, Tag::Str | Tag::Tuple)
}

/// Whether a method reached on a receiver of this tag could keep the receiver
/// past the call.
///
/// Only a method the *program* wrote can: it has `self` in hand and a global to
/// put it in. Every method the lattice can name a builtin receiver for --
/// `xs.pop()`, `s.upper()`, `d.get()`, `p.name` -- runs in the runtime, which
/// has nowhere to store a receiver even in principle.
///
/// So this is the lattice question "might this be an instance", and the default
/// for anything the lattice could not pin down is yes. `Generator` counts: a
/// generator's frame holds what it was handed, `Exception` because a handler can
/// bind and store one, and `Top` because it is the absence of an answer.
fn method_can_retain_receiver(tag: Tag) -> bool {
    !matches!(
        tag,
        Tag::Str
            | Tag::List
            | Tag::Tuple
            | Tag::Dict
            // A `set` receiver is `runtime/sets.c`'s, exactly as a dict's is:
            // `s.add`, `s.update` and the rest have nowhere to keep `s` either.
            // Its absence here was not a judgement about sets -- the tag simply
            // was not added when they landed -- and it cost the whole shape:
            // `s = set()` followed by `s.add(i)` in a loop inside a function
            // left the set untracked and leaked 205 B/iter.
            | Tag::Set
            | Tag::Path
            | Tag::File
            | Tag::Range
            | Tag::Argparser
            | Tag::Int
            | Tag::BigInt
            | Tag::Integer
            | Tag::Float
            | Tag::Number
            | Tag::Bool
            | Tag::None
    )
}

/// Whether a tag names something with a table entry behind it.
///
/// Machine numbers, bools and `None` are immediate: they are the payload itself, and
/// nothing is allocated for them. A `Range` is three numbers the emitter keeps
/// in registers. Everything else indexes a table that has to be freed.
fn on_the_heap(tag: Tag) -> bool {
    matches!(
        tag,
        Tag::Str
            | Tag::BigInt
            | Tag::List
            | Tag::Tuple
            | Tag::Dict
            | Tag::Object
            | Tag::Exception
            | Tag::Path
            | Tag::File
    )
}

/// What a *second* question needs the ordinary pass to leave unseeded.
///
/// `escaping_values_seeded` marks a value read out of somewhere `OwnedElsewhere`
/// on sight: an element out of a container, an instance out of a handler. That
/// is the right answer to its own question -- no region may treat one as this
/// frame's allocation -- and no answer at all to "is it still reachable when
/// the thing that owns it ends", which is what `deep_owned` and
/// `handled_exceptions` ask. Each names what it is asking about here, and the
/// rest of the propagation is unchanged: a value that is returned or stored is
/// still marked, by the reason it actually escapes for.
#[derive(Default)]
pub(crate) struct Unseeded {
    /// Containers whose element reads the frame owns -- `deep_owned`.
    pub(crate) containers: BTreeSet<ValueId>,
    /// Whether a caught exception counts as the frame's -- `handled_exceptions`.
    pub(crate) catches: bool,
}

/// Which SSA ids name the same container.
///
/// A list travels: across an edge as the argument to the next block's
/// parameter, and through a local slot on a store and the load after it -- and
/// every hop mints a fresh SSA id, so `append x to %19` and `read %27 from ps`
/// name one list through five different ids. Unioned here are exactly those two
/// flows; nothing else is claimed to alias.
///
/// A local that held two different lists in its life unions them too --
/// conservative in the direction of keeping allocations alive, which is the
/// direction a miss-free escape analysis errs in.
///
/// One definition rather than two, because both questions in this file turn on
/// it: whether an escape reaches a container, and whether every element read
/// out of one dies with the region. A second scan that drifted from this one
/// would answer the second question about a different set of ids than the
/// first.
pub(crate) struct Aliases {
    roots: HashMap<ValueId, ValueId>,
    members: HashMap<ValueId, Vec<ValueId>>,
}

impl Aliases {
    pub(crate) fn of(func: &Func) -> Aliases {
        #[cfg(test)]
        tests::prepared(0);
        let _timer = crate::telemetry::Span::new("aliases");
        fn find(parent: &mut HashMap<ValueId, ValueId>, value: ValueId) -> ValueId {
            let mut root = value;
            while let Some(next) = parent.get(&root).copied() {
                if next == root {
                    break;
                }
                root = next;
            }
            let mut cursor = value;
            while let Some(next) = parent.get(&cursor).copied() {
                if next == root {
                    break;
                }
                parent.insert(cursor, root);
                cursor = next;
            }
            root
        }
        fn union(parent: &mut HashMap<ValueId, ValueId>, a: ValueId, b: ValueId) {
            let ra = find(parent, a);
            let rb = find(parent, b);
            if ra != rb {
                parent.insert(ra, rb);
            }
        }

        let mut parent: HashMap<ValueId, ValueId> = HashMap::new();
        for block in &func.blocks {
            for inst in &block.insts {
                if let Inst::Bin { dst, lhs, op, .. } = inst {
                    if op.is_inplace() { union(&mut parent, *dst, *lhs); }
                }
            }
            for (target, args) in block.term.edges() {
                let params = &func.blocks[target.0 as usize].params;
                for (arg, param) in args.iter().zip(params) {
                    union(&mut parent, *arg, *param);
                }
            }
        }
        let mut stored_to_local: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();
        let mut loaded_from_local: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();
        for block in &func.blocks {
            for inst in &block.insts {
                match inst {
                    Inst::StoreLocal { local, val } => {
                        stored_to_local.entry(*local).or_default().push(*val)
                    }
                    Inst::LoadLocal { dst, local } => {
                        loaded_from_local.entry(*local).or_default().push(*dst)
                    }
                    _ => {}
                }
            }
        }
        for (local, stored) in &stored_to_local {
            let loads = loaded_from_local.get(local).cloned().unwrap_or_default();
            if let (Some(first), Some(_)) = (stored.first(), loads.first()) {
                for value in stored.iter().chain(&loads) {
                    union(&mut parent, *first, *value);
                }
            }
        }

        // Collapse to one root per class, and remember every member: a question
        // about a container has to ask the *whole* class, because which member a
        // propagation happens to mark first is an accident of union order.
        let mut roots: HashMap<ValueId, ValueId> = HashMap::new();
        for id in parent.keys().copied().collect::<Vec<_>>() {
            let root = find(&mut parent, id);
            roots.insert(id, root);
        }
        let mut members: HashMap<ValueId, Vec<ValueId>> = HashMap::new();
        for (id, root) in &roots {
            members.entry(*root).or_default().push(*id);
        }
        // A root can be the escaped one while never appearing as a non-root key,
        // so every class counts its own root among its members.
        for root in roots.values().copied().collect::<BTreeSet<_>>() {
            members.entry(root).or_default().push(root);
        }
        Aliases { roots, members }
    }

    /// The class `value` belongs to. An id that never aliased anything is its
    /// own root and is not a key here, so both sides resolve with the same
    /// fallback.
    pub(crate) fn root_of(&self, value: ValueId) -> ValueId {
        *self.roots.get(&value).unwrap_or(&value)
    }

    pub(crate) fn same(&self, a: ValueId, b: ValueId) -> bool {
        self.root_of(a) == self.root_of(b)
    }

    /// Every id naming the same container as `value`, `value` included.
    pub(crate) fn members_of(&self, value: ValueId) -> Vec<ValueId> {
        match self.members.get(&self.root_of(value)) {
            Some(members) => members.clone(),
            None => vec![value],
        }
    }
}

/// Immutable function structure shared by the queries in one invocation.
///
/// This borrows the function, so none of the prepared facts can become stale.
/// Only structure is cached: each value still gets its own carrier fixpoint
/// and escape verdict. Loops stay lazy for `deep_owned`'s early returns, and
/// local liveness is built only if a body query reaches its header check.
struct StructuralContext<'a> {
    func: &'a Func,
    aliases: Aliases,
    loops: std::cell::OnceCell<Vec<BTreeSet<BlockId>>>,
    live_in: std::cell::OnceCell<Vec<BTreeSet<LocalId>>>,
}

impl<'a> StructuralContext<'a> {
    fn new(func: &'a Func) -> Self {
        Self {
            func,
            aliases: Aliases::of(func),
            loops: std::cell::OnceCell::new(),
            live_in: std::cell::OnceCell::new(),
        }
    }

    fn loops(&self) -> &[BTreeSet<BlockId>] {
        self.loops.get_or_init(|| loop_bodies(self.func))
    }

    fn live_in_locals(&self) -> &[BTreeSet<LocalId>] {
        self.live_in.get_or_init(|| live_in_locals(self.func))
    }
}

/// Values that outlive the function frame, with the first reason found.
///
/// A fixpoint, because escaping is transitive through containers: an element is
/// only as reachable as the list holding it. Seeded with the places a value
/// leaves the frame outright and then propagated backwards along "was stored
/// into" edges until nothing new escapes.
/// `exempt` is the one parameter *not* seeded as caller-owned, which is how
/// `retains_receiver` asks whether that parameter escapes rather than what
/// escapes into it. `None` for the ordinary allocation-site question.
fn escaping_values_seeded(
    func: &Func,
    tags: &TagInfo,
    receivers: &Receivers,
    exempt: Option<LocalId>,
    ours: &Unseeded,
) -> BTreeMap<ValueId, Reason> {
    // Built before the walk rather than after it, because the `Subscript` arm
    // asks it: `reads_are_ours` names classes, and an instruction names one id
    // of a class.
    let aliases = Aliases::of(func);
    escaping_values_with_aliases(func, tags, receivers, exempt, ours, &aliases)
}

/// The same propagation with aliases supplied by an invocation's context.
fn escaping_values_with_aliases(
    func: &Func,
    tags: &TagInfo,
    receivers: &Receivers,
    exempt: Option<LocalId>,
    ours: &Unseeded,
    aliases: &Aliases,
) -> BTreeMap<ValueId, Reason> {
    let mut escaping: BTreeMap<ValueId, Reason> = BTreeMap::new();
    // (stored value, the thing it was stored into)
    let mut stored_into: Vec<(ValueId, ValueId)> = Vec::new();
    // (base array, a view of it). The propagation below runs this the *other*
    // way round from `stored_into`: a view escaping is what makes its base
    // escape, because the view is a descriptor over the base's buffer and
    // freeing the base would leave it reading freed memory. The collector
    // already knows this -- `mark_value`'s `PYIB_TAG_ARRAY` case marks
    // base-through-view -- and until arrays could be *indexed* no Python syntax
    // built a view, so there was nothing here to say it to.
    let mut views: Vec<(ValueId, ValueId)> = Vec::new();
    // Values a local slot has held, and values read back out of it. A store and
    // a load are separate SSA values, so without joining them `xs = [1, 2]`
    // followed by `return xs` looks like an allocation nothing reads.
    let mut stored_to_local: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();
    let mut loaded_from_local: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();
    // A read back out of a container, and the container: `(the value the read
    // produced, what it was read from)`. The mirror of `stored_into` below --
    // see the propagation, where missing this direction freed instances the
    // caller was still holding.
    let mut reads_from: Vec<(ValueId, ValueId)> = Vec::new();

    let escape = |escaping: &mut BTreeMap<ValueId, Reason>, value: ValueId, reason: Reason| {
        escaping.entry(value).or_insert(reason);
    };

    // A parameter belongs to the caller, so storing into one stores into
    // something that outlives this frame -- `self.items = []` in an `__init__`
    // is the case that matters, and it is in essentially every class. The
    // `*args` tuple and `**kwargs` dict are parameters too.
    let caller_owned: BTreeSet<LocalId> = (0..func.param_count as u32)
        .map(LocalId)
        .chain(func.vararg)
        .chain(func.kwarg)
        .filter(|local| Some(*local) != exempt)
        .collect();

    for block in &func.blocks {
        // What a block receives is whatever its predecessors sent, so an
        // escaping parameter makes every argument sent along that edge escape.
        // Modelled as a store into the parameter, which is what it is.
        for (target, args) in block.term.edges() {
            let params = &func.blocks[target.0 as usize].params;
            for (arg, param) in args.iter().zip(params) {
                stored_into.push((*arg, *param));
            }
        }
        for inst in &block.insts {
            match inst {
                Inst::StoreLocal { local, val } => {
                    stored_to_local.entry(*local).or_default().push(*val);
                    if caller_owned.contains(local) {
                        // Rebinding a parameter does not reach the caller, but
                        // it is not worth the precision to prove it here.
                        escape(&mut escaping, *val, Reason::OwnedElsewhere);
                    }
                }
                Inst::LoadLocal { dst, local } => {
                    loaded_from_local.entry(*local).or_default().push(*dst);
                    if caller_owned.contains(local) {
                        escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                    }
                }
                // Everything read out of something older than this frame is
                // itself older than this frame: a global, the exception in
                // flight. Storing into one of these has to count as escaping,
                // and the cheapest sound way to say so is to treat the read
                // value as escaping outright.
                //
                // An element or attribute read is *also* a read -- but not of
                // something older than this frame: what comes out of a local
                // list was built in it. The read still escapes (it is leaving,
                // most often), and the propagation below walks that backwards:
                // if what came out escapes, everything that went in does too.
                Inst::LoadGlobal { dst, .. }
                | Inst::ImportFrom { dst, .. }
                | Inst::ModuleMember { dst, .. } => {
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                // A caught exception, seeded the same way and for the same
                // reason -- the instance was made somewhere else, so no region
                // may treat it as this frame's allocation. `handled_exceptions`
                // asks the other question, whether it is still reachable when
                // the handler ends, and needs the seeding left off exactly as
                // `deep_owned` does for an element read.
                Inst::Catch { dst } | Inst::ExcPush { dst, .. } => {
                    if !ours.catches {
                        escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                    }
                }
                Inst::GetAttr { dst, obj, .. } => {
                    // An array's attributes are views (`.T`) or fresh values
                    // (`.shape`), never another owner's; see the subscript arm.
                    if tags.tag(*obj) != Tag::Array {
                        escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                    }
                    reads_from.push((*dst, *obj));
                }
                Inst::Subscript { dst, container, .. } => {
                    // "Owned elsewhere" is the right answer to *this* pass's
                    // question -- the container owns the element, so no region
                    // should track it as an allocation of its own -- and it is
                    // no answer at all to `deep_owned`'s, which is whether the
                    // element outlives the region. That pass runs this one
                    // again with its candidates named here, and the seed is
                    // what it needs left off: everything below still applies,
                    // so a read that is returned or stored is still marked, by
                    // the reason it actually escapes for.
                    // Not for an array. Its subscript is a row view or a fresh
                    // scalar, never an element some other owner holds, and it
                    // is never tracked as an allocation either -- so the seed
                    // protects nothing, while through the view edge below it
                    // marked the array itself escaping: `float(y[0])` kept
                    // every `y` a function built alive until a collection. A
                    // view that really escapes -- returned, stored -- is still
                    // marked, by the reason it escapes for.
                    if !ours.containers.contains(&aliases.root_of(*container))
                        && tags.tag(*container) != Tag::Array
                    {
                        escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                    }
                    // An array subscript is recorded as a view below as well;
                    // both edges are true, and claiming one that does not
                    // exist costs a report rather than a wrong answer.
                    reads_from.push((*dst, *container));
                }
                Inst::StoreGlobal { name, val } => {
                    escape(&mut escaping, *val, Reason::StoredInAGlobal(name.clone()));
                }
                // A defaults tuple lands in the function-defaults table, which
                // the generated module owns the way it owns its globals -- and
                // which the collector marks as a root. Escaping is what keeps
                // the region analysis from ever calling it frame-local; without
                // this, a `def` inside a loop would free the tuple the table
                // still names.
                Inst::MakeFunction { defaults, kwdefaults, .. } => {
                    for value in defaults.iter().chain(kwdefaults.iter()) {
                        escape(&mut escaping, *value, Reason::OwnedElsewhere);
                    }
                }
                // An iterator retained by a generator frame still needs its
                // source, even when GetIter returns the same runtime handle.
                Inst::GetIter { dst, iterable } => stored_into.push((*iterable, *dst)),
                Inst::SetAttr { obj, val, .. } => stored_into.push((*val, *obj)),
                // `d[k] = v` retains BOTH, because for a dict the index *is*
                // the key and the dict holds it for as long as the row lives.
                // Retaining only the value is what made every dict with a
                // runtime-built string key read a recycled row: the key was
                // treated as a frame temporary, freed at the region's exit, and
                // the dict kept its id -- so `len(d)` was right while any
                // lookup or key iteration trapped on the generation check. The
                // `BuildMap` arm below always retained both; `d[k] = v` is the
                // same store written differently and had not.
                //
                // Unconditional rather than gated on the container being a
                // dict. A list or array index is a number, which owns no row,
                // so the only values this pessimizes are a BigInt index or a
                // slice marker, and the cost there is a missed early free
                // rather than a premature one -- the direction
                // DESIGN.md#product-and-compatibility-contract rule 5 requires.
                // The sibling analysis in `escapes_body` has no tag
                // information at all, so gating here would also make the two
                // disagree about the same instruction.
                Inst::SetSubscript { container, index, value } => {
                    stored_into.push((*value, *container));
                    stored_into.push((*index, *container));
                }
                // A slice store copies the value's *elements* in, so the
                // conservative edge is the same one an element store takes:
                // what was assigned is treated as retained by the container.
                // The copies are shallow, so `xs[a:b] = ys` keeps `ys` itself
                // unretained -- but `ys`'s members are now reachable through
                // `xs`, and claiming less would let a region free them under
                // it. Its bounds are not keys, so unlike `SetSubscript` above
                // there is nothing else to retain.
                Inst::SetSlice { container, value, .. } => {
                    stored_into.push((*value, *container))
                }
                Inst::ListAppend { list, value } => stored_into.push((*value, *list)),
                Inst::SetAdd { set, value } => stored_into.push((*value, *set)),
                Inst::SetUpdate { set, source } => stored_into.push((*source, *set)),
                // A closure *holds* its cells, so a closure that escapes takes
                // them with it -- and each cell holds the captured value, which
                // the `BuildSeq` arm below already chains. Without this the
                // region frees the cells when the enclosing frame exits and the
                // returned closure reads a recycled row: a segfault on the
                // first program that returned one, which is how it was found.
                // DESIGN.md#memory warned about exactly this shape for generator
                // frames; a closure is the same hazard with a different name.
                Inst::MakeClosure { dst, cells, .. } => stored_into.push((*cells, *dst)),
                Inst::ListExtend { list, source } => stored_into.push((*source, *list)),
                Inst::BuildSeq { dst, items, .. } => {
                    stored_into.extend(items.iter().map(|item| (*item, *dst)));
                }
                Inst::BuildSet { dst, items } => {
                    stored_into.extend(items.iter().map(|item| (*item, *dst)));
                }
                Inst::BuildConstKeyMap { dst, keys, values } => {
                    stored_into.push((*keys, *dst));
                    stored_into.extend(values.iter().map(|value| (*value, *dst)));
                }
                Inst::BuildMap { dst, pairs } => {
                    for (key, value) in pairs {
                        stored_into.push((*key, *dst));
                        stored_into.push((*value, *dst));
                    }
                }
                Inst::BuildString { dst, parts } => {
                    // The parts are *read* to build a new buffer, not retained,
                    // so this is not a store edge. Listed to say so: the same
                    // shape as `BuildSeq` and deliberately not the same rule.
                    let _ = (dst, parts);
                }
                Inst::MakeExc { dst, args, cls } => {
                    stored_into.extend(args.iter().map(|arg| (*arg, *dst)));
                    stored_into.push((*cls, *dst));
                }
                Inst::SetCause { exc, cause } => stored_into.push((*cause, *exc)),
                Inst::Raise { exc } => escape(&mut escaping, *exc, Reason::Raised),
                // A generator's frame is heap-allocated and outlives the call
                // that built it, so everything handed to one escapes -- there
                // is no region that could roll it back.
                Inst::MakeGenerator { func: name, args, .. } => {
                    for arg in args {
                        escape(
                            &mut escaping,
                            *arg,
                            Reason::CapturedByGenerator(name.clone()),
                        );
                    }
                }
                Inst::Construct { dst, class, args, .. } => {
                    for arg in args {
                        escape(&mut escaping, *arg, Reason::PassedTo(class.clone()));
                    }
                    // The instance itself leaves if `__init__` put it
                    // somewhere. `registry.append(self)` in a constructor is
                    // the same hazard `CallMethod` consults `receivers` about,
                    // and nothing at the construction site says it happened --
                    // but a `Construct` is its own instruction, so it did not
                    // ask, and an instance a constructor had registered was
                    // reported as dying with the frame that built it. The
                    // region then freed it while a global still named it, and
                    // reading one back segfaulted.
                    if receivers.can_retain("__init__") {
                        escape(&mut escaping, *dst, Reason::PassedTo(class.clone()));
                    }
                }
                // A call through a value. A known class callee constructs a
                // fresh instance in this frame, exactly like `Construct` -- the
                // arguments go into `__init__`, and the instance is this
                // frame's to track. A known exception class does the same for
                // an exception. Anything else is the shape a call result is
                // always treated as: built elsewhere, and nothing handed to it
                // is provably kept.
                Inst::CallValue { dst, callee, args, .. } => {
                    match tags.tag(*callee) {
                        Tag::Class => {
                            for arg in args {
                                escape(
                                    &mut escaping,
                                    *arg,
                                    Reason::PassedTo("a class value".to_owned()),
                                );
                            }
                            // Same as `Construct` above: a constructor that
                            // keeps `self` takes the instance with it.
                            if receivers.can_retain("__init__") {
                                escape(
                                    &mut escaping,
                                    *dst,
                                    Reason::PassedTo("a class value".to_owned()),
                                );
                            }
                        }
                        Tag::ExcClass => {
                            for arg in args {
                                escape(
                                    &mut escaping,
                                    *arg,
                                    Reason::PassedTo("an exception class value".to_owned()),
                                );
                            }
                            let _ = dst;
                        }
                        _ => {
                            // Calling a closure can hand out any of its captured
                            // values, or retain them elsewhere. The callee is
                            // an implicit argument just as its explicit args
                            // are: keeping only the result alive cannot recover
                            // its aliases back into the closure's cells.
                            escape(&mut escaping, *callee, Reason::PassedTo("a value callee".to_owned()));
                            for arg in args {
                                escape(
                                    &mut escaping,
                                    *arg,
                                    Reason::PassedTo("a value callee".to_owned()),
                                );
                            }
                            escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                        }
                    }
                }
                // The result of a call is a value some other frame allocated and
                // handed to this one, and nothing here knows whether the callee
                // also kept a reference. Treating it as escaping is what stops
                // this frame from freeing something the callee still holds;
                // narrowing it is the interprocedural step.
                Inst::CallStatic { dst, func: name, args, .. } => {
                    for arg in args {
                        escape(&mut escaping, *arg, Reason::PassedTo(name.clone()));
                    }
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                // Everything a `super()` call touches leaves this frame: the
                // arguments go to the base's implementation, and so does the
                // receiver -- which is `self`, a parameter, and so already
                // owned elsewhere.
                Inst::CallSuper { dst, obj, name, args, .. } => {
                    for arg in args {
                        escape(&mut escaping, *arg, Reason::PassedTo(name.clone()));
                    }
                    escape(&mut escaping, *obj, Reason::PassedTo(name.clone()));
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                Inst::CallMethod { dst, obj, name, args, generator, .. } => {
                    if tags.tag(*obj) == Tag::Pattern && matches!(name.as_str(), "search" | "match" | "fullmatch") {
                        stored_into.push((*obj, *dst));
                        if let Some(subject) = args.first() { stored_into.push((*subject, *dst)); }
                    }
                    // An argument escapes by being passed unless the receiver
                    // is an *immutable* builtin, which is the one case where
                    // the callee provably has nowhere to put it: a method on a
                    // string or a tuple runs in the runtime, and the runtime
                    // cannot store into a value it may not mutate, so every
                    // such method reads its arguments and builds fresh.
                    //
                    // `",".join(parts)` is the shape this frees: the list is
                    // built in the frame, join copies characters out of it and
                    // keeps nothing, and treating it as escaping leaked the
                    // list and every string in it -- 161 B/iter in a loop
                    // inside a function.
                    //
                    // A *mutable* receiver keeps the conservative answer, and
                    // the `stored_into` edge below is not a substitute for it:
                    // `points.append(Point(...))` in a loop stores into a list
                    // that is itself frame-local, so nothing in the chain
                    // escapes the frame, and the instance would be freed at the
                    // end of the iteration while the list still names it. That
                    // is `tests/cases/object_regions.py`, which segfaults when this
                    // is widened to every builtin receiver.
                    let tuple_method = tags.tag(*obj) == Tag::Tuple && super::builtins::method_of(Tag::Tuple, name).is_none();
                    if *generator || tuple_method || !method_receiver_is_immutable(tags.tag(*obj)) {
                        for arg in args {
                            escape(&mut escaping, *arg, Reason::PassedTo(name.clone()));
                        }
                    }
                    // The *receiver* can leave too, and two things have to agree
                    // that it cannot before it stays. The lattice has to say
                    // this is a builtin receiver -- `xs.pop()` and `s.upper()`
                    // run in the runtime, which has nowhere to put a receiver
                    // even in principle -- or, for anything that might be an
                    // instance, `receivers` has to name the method as one that
                    // provably does not keep it.
                    //
                    // It matters because instances are tracked now. Without it
                    // `n = Node(); n.register()` frees an instance a global
                    // still names, which is the shape stage 3 records
                    // `across_a_loop` catching for lists -- a wrong answer, not
                    // a crash.
                    //
                    // A call that *builds* a generator is not a call at all: the
                    // receiver goes into a frame that outlives it.
                    if *generator {
                        escape(
                            &mut escaping,
                            *obj,
                            Reason::CapturedByGenerator(name.clone()),
                        );
                    } else if (tuple_method || method_can_retain_receiver(tags.tag(*obj)))
                        && receivers.can_retain(name)
                    {
                        escape(&mut escaping, *obj, Reason::PassedTo(name.clone()));
                    }
                    // A mutating method retains into the receiver -- `.append`
                    // and `.extend` arrive as their own instructions, but a user
                    // method reached this way can store anything into `self`, so
                    // the arguments count as stored into the receiver as well as
                    // passed.
                    for arg in args {
                        stored_into.push((*arg, *obj));
                    }
                    // A builtin method that builds a fresh value is this frame's
                    // to track; one that hands a value back, or a user method,
                    // returns something owned elsewhere.
                    if allocates(inst, tags).is_none() {
                        escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                    }
                }
                Inst::CallStar { dst, callee, sequence } => {
                    let name = match callee {
                        super::types::StarCallee::Stdlib(name)
                        | super::types::StarCallee::Static(name) => name.clone(),
                    };
                    escape(&mut escaping, *sequence, Reason::PassedTo(name));
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                // Builtin results are treated
                // as owned elsewhere, since `min(xs)` may hand back an element
                // of `xs` -- except the builtins that provably build a fresh
                // value here (`str(n)` of a number, `list`/`reversed`, or
                // `tuple` with a known non-tuple input),
                // which `allocates` names and which this frame therefore owns.
                Inst::CallBuiltin { dst, builtin, args, reverse, .. } => {
                    if *builtin == Builtin::Tuple {
                        if let Some(source) = args.first() { views.push((*source, *dst)); }
                    }
                    // Rendering and truthiness may run user methods, even on
                    // immutable tuples and elements nested inside containers.
                    // A callback can retain its receiver in a global.
                    if matches!(builtin, Builtin::Print | Builtin::Repr | Builtin::Str |
                        Builtin::Bool | Builtin::Any | Builtin::All) {
                        for arg in args {
                            if matches!(tags.tag(*arg), Tag::Object | Tag::Tuple | Tag::List | Tag::Dict | Tag::Set | Tag::Top | Tag::Bottom) {
                                escape(&mut escaping, *arg, Reason::PassedTo("a value protocol".into()));
                            }
                        }
                    }
                    // Attribute access by run-time name can reach a user
                    // `__setattr__`/`__getattr__`, which may keep the name
                    // (a registry keyed by it) or the value; `setattr` stores
                    // the value even without one.
                    if matches!(builtin, Builtin::SetAttr | Builtin::GetAttr | Builtin::HasAttr) {
                        for arg in args {
                            escape(&mut escaping, *arg, Reason::PassedTo(builtin.name().into()));
                        }
                    }
                    if let Some(reverse) = reverse {
                        escape(&mut escaping, *reverse, Reason::PassedTo("__bool__".into()));
                    }
                    if allocates(inst, tags).is_none() {
                        escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                    }
                }
                Inst::FormatValue { val, .. } if matches!(tags.tag(*val), Tag::Object | Tag::Tuple | Tag::List | Tag::Dict | Tag::Set | Tag::Top | Tag::Bottom) => {
                    escape(&mut escaping, *val, Reason::PassedTo("a rendering protocol".into()));
                }
                Inst::FormatValue { dst, val, conversion, .. } if *conversion != 2
                    && matches!(tags.tag(*val), Tag::Str | Tag::Path | Tag::Top | Tag::Bottom) => {
                    // Formatting can return the input string. An escaping
                    // result keeps its source alive without claiming that
                    // every formatting operation has the same identity.
                    views.push((*val, *dst));
                }
                Inst::Bin { dst, lhs, rhs, op, .. } if op.base() == super::types::BinOp::Mul
                    && matches!(tags.tag(*dst), Tag::Tuple | Tag::Top | Tag::Bottom)
                    && allocates(inst, tags) != Some("bigint") => {
                    // Like tuple(source), the result can reuse its source or
                    // retain its children in a new tuple. Keep both lifetimes.
                    for source in [lhs, rhs] {
                        if matches!(tags.tag(*source), Tag::Tuple | Tag::Top | Tag::Bottom) {
                            views.push((*source, *dst));
                        }
                    }
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                Inst::Bin { dst, lhs, rhs, op, .. } if op.is_inplace()
                    && allocates(inst, tags) != Some("bigint") => {
                    views.push((*lhs, *dst));
                    // Sequence extension copies references into its receiver.
                    // Keep their source's contents if the result escapes.
                    if matches!(tags.tag(*lhs), Tag::List | Tag::Set | Tag::Top | Tag::Bottom) {
                        stored_into.push((*rhs, *dst));
                    }
                }
                // A NumPy call that always builds a fresh result and keeps no
                // argument: the result is this frame's, and handing an array
                // to it lets nothing escape. See `effects::numpy_fresh`.
                Inst::CallStdlib { member: name, args, kwnames, .. }
                    if super::effects::numpy_fresh(name, args.len() - kwnames.len(), kwnames) => {}
                Inst::CallStdlib { dst, member: name, args, .. } => {
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                    let contract = super::effects::stdlib(name);
                    if contract.external {
                        for arg in args { escape(&mut escaping, *arg, Reason::PassedTo(name.clone())); }
                    }
                    match contract.result {
                        super::effects::ResultOwnership::Retains(indices) => {
                            for index in indices {
                                if let Some(arg) = args.get(index) { stored_into.push((*arg, *dst)); }
                            }
                        }
                        _ => {}
                    }
                }
                _ => {}
            }
        }
        match &block.term {
            Terminator::Return(value) => escape(&mut escaping, *value, Reason::Returned),
            Terminator::Yield { value, .. } => escape(&mut escaping, *value, Reason::Yielded),
            _ => {}
        }
    }

    // Every syntax that builds a view over an array, in one place.
    //
    // The direction to err in is *claiming* an alias, not missing one: a claim
    // that is not true keeps a base alive a little longer, and a miss frees a
    // buffer something is still reading. So `reshape` is in here even though
    // numpy only sometimes returns a view -- it copies when the source is not
    // contiguous, because `a[::2].reshape(3, 2)` cannot be described by strides
    // -- and contiguity is not a fact this analysis has. `copy` is the one that
    // stays out, because it never aliases: it allocates.
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                Inst::Slice { dst, container, .. } if tags.tag(*container) == Tag::Array => {
                    views.push((*container, *dst));
                }
                // `w[:, a:b]` is always a view, of an array or -- for an
                // untyped container, such as a `load_file` dict value -- of
                // whatever the runtime check finds is one. Recorded for any
                // container: claiming an alias costs a report, missing one
                // frees a buffer the view still reads.
                Inst::IndexTuple { dst, container, .. } => {
                    views.push((*container, *dst));
                }
                // `grid[1]` is a row *view* of a 2-D array. On a 1-D array the
                // same syntax reads an element, which aliases nothing -- the
                // pair is recorded either way, because which one it is depends
                // on `ndim` and nothing here knows it. Claiming an alias that
                // does not exist costs a report, not a wrong answer.
                Inst::Subscript { dst, container, .. } if tags.tag(*container) == Tag::Array => {
                    views.push((*container, *dst));
                }
                Inst::GetAttr { dst, obj, name } if name == "T" && tags.tag(*obj) == Tag::Array => {
                    views.push((*obj, *dst));
                }
                Inst::CallMethod { dst, obj, name, .. }
                    if matches!(name.as_str(), "reshape" | "transpose" | "swapaxes" | "squeeze")
                        && tags.tag(*obj) == Tag::Array =>
                {
                    views.push((*obj, *dst));
                }
                _ => {}
            }
        }
    }

    // `aliases` is prepared before the walk, because the walk above
    // needs it too -- see `Aliases`, the one definition of "the same
    // container", shared with `deep_owned` so the two cannot drift.
    let same_container = |a: ValueId, b: ValueId| -> bool { aliases.same(a, b) };
    // A container counts as escaped when it or any id aliased to it does.
    let container_escaped = |escaping: &BTreeMap<ValueId, Reason>, container: ValueId| -> bool {
        aliases
            .members_of(container)
            .iter()
            .any(|member| escaping.contains_key(member))
    };

    // A local is a container too: what a store puts in, a load takes out, and
    // the two are different SSA values. Joining them is what makes `xs = [1, 2]`
    // followed by `return xs` an escape rather than an allocation nothing reads
    // -- the single most common shape there is, and the analysis missed it
    // until a program was run through it.
    let through_locals: Vec<(ValueId, ValueId, LocalId)> = stored_to_local
        .iter()
        .flat_map(|(local, stored)| {
            let loads = loaded_from_local.get(local).cloned().unwrap_or_default();
            stored.iter().flat_map(move |value| {
                let local = *local;
                let value = *value;
                loads.clone().into_iter().map(move |load| (value, load, local))
            })
        })
        .collect();

    // Propagate: anything stored into an escaping container escapes with it,
    // anything a local held escapes if what comes back out of it does, and
    // -- the mirror of the first rule -- a read out of a container that
    // escapes takes everything stored into that container with it. That last
    // direction is why `return ps[0]` used to segfault: the read was marked
    // owned elsewhere, the instances stored into the list were not marked at
    // all, and the region freed them at frame exit while the caller still
    // held one. Bounded by the number of edges, since each pass either adds a
    // value to the set or stops.
    loop {
        let mut changed = false;
        for (value, container) in &stored_into {
            if escaping.contains_key(value) || !container_escaped(&escaping, *container) {
                continue;
            }
            escaping.insert(*value, Reason::StoredInto(*container));
            changed = true;
        }
        // A view escaping takes its base with it. Read in the opposite
        // direction from `stored_into` above: there the container escaping
        // condemns what is in it, here the *contents* escaping condemn what
        // they are a window onto.
        for (base, view) in &views {
            if escaping.contains_key(base) || !escaping.contains_key(view) {
                continue;
            }
            escaping.insert(*base, Reason::AliasedByView(*view));
            changed = true;
        }
        // A read out of a container that escapes takes everything stored into
        // that container with it -- the mirror of the `stored_into` rule, and
        // the one direction this analysis was missing: an instance kept in a
        // local list, one element returned, and the region freed every
        // instance in the list at frame exit while the caller still held the
        // element. A segfault on `return ps[0]`, which is how it was found.
        for (read, source) in &reads_from {
            if !escaping.contains_key(read) {
                continue;
            }
            for (value, container) in &stored_into {
                if escaping.contains_key(value) {
                    continue;
                }
                if same_container(*container, *source) {
                    escaping.insert(*value, Reason::StoredInto(*container));
                    changed = true;
                }
            }
        }
        for (value, load, local) in &through_locals {
            if escaping.contains_key(value) || !escaping.contains_key(load) {
                continue;
            }
            escaping.insert(
                *value,
                Reason::ThroughLocal(func.local_name(*local).to_owned()),
            );
            changed = true;
        }
        if !changed {
            break;
        }
    }
    if std::env::var_os("PYIB_DEBUG_ESCAPE").is_some() {
        eprintln!(
            "SEED[{}] stored={:?} reads={:?} esc={:?}",
            func.name,
            stored_into,
            reads_from,
            escaping.iter().map(|(v, r)| (v.0, r.to_string())).collect::<Vec<_>>()
        );
    }
    escaping
}

/// Containers whose *elements* the frame owns as well.
///
/// DESIGN.md#memory's second open leak. A region frees a container's row and buffers
/// and never its elements, because an element is ordinarily owned by the site
/// that made it — `xs.append(p)` puts an instance in a list and `p` is the
/// site. `"a:b".split(":")` has no such site: the runtime allocates the pieces
/// inside the call, so nothing in the IR names them and nothing ever frees
/// them. 80 B an iteration, and 193 MB on `tests/cases/benchmark_dataset.py`.
///
/// What the region needs before it can free them is ownership *per element*,
/// which is three conditions and every one of them is a way to get a
/// use-after-free wrong:
///
/// 1. **The container was built with its contents.** Only a call that allocates
///    every element itself qualifies (`split` and its neighbours), and only
///    when the receiver is a string — `pyib_str_split` builds each piece with
///    `pyib_str_new`, never handing back the subject's own id, so no element is
///    shared with anything the caller already holds.
///    Numeric `divmod` also builds both results itself: heap integers are fresh
///    allocations, never borrowed operand handles; float/small results are
///    immediate. Its tuple can use the same element-lifetime proof.
/// 2. **Nothing but a read ever touches it.** A mutation could put a value the
///    frame does *not* own into the list (`parts.append(kept)`), and handing the
///    list to a callee could do the same out of sight — so the uses are a
///    whitelist: read an element, iterate it, ask its length, bind it to a
///    local, carry it along an edge. Anything else disqualifies it.
/// 3. **No element outlives the region.** This is the one DESIGN.md#memory said needed
///    a new answer, and it does: `parts[0]` is seeded "owned elsewhere" by the
///    ordinary analysis, which is the right answer to *that* question (the list
///    owns it, so no region should track it separately) and no answer at all to
///    this one. So the seeding is suppressed for reads of a candidate and the
///    propagation is asked again: returned, yielded, stored in a global, stored
///    into something that escapes, passed to something that keeps it — every
///    route the analysis already knows, now asked of the element rather than of
///    the list.
///
/// A container in a loop has a fourth thing to prove, and it is the same one
/// its own site proves: the region that frees it is the *iteration's*, so an
/// element read in one iteration and used after the loop would be freed under
/// the reader. `escapes_body` is that question and is asked of every read.
pub fn deep_owned(func: &Func, tags: &TagInfo, receivers: &Receivers) -> BTreeSet<ValueId> {
    let candidates: Vec<ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter_map(|inst| match inst {
            Inst::CallMethod { dst, obj, name, .. }
                if builds_its_elements(name) && tags.tag(*obj) == Tag::Str =>
            {
                Some(*dst)
            }
            Inst::CallBuiltin { dst, builtin: Builtin::DivMod, .. } => Some(*dst),
            _ => None,
        })
        .collect();
    if candidates.is_empty() {
        return BTreeSet::new();
    }

    let context = StructuralContext::new(func);
    let aliases = &context.aliases;
    // Condition 2, and every element read out of the containers that pass it.
    // A read is a subscript, or the element a `for` binds — which arrives
    // through a `GetIter` on the container, so the iterator is followed to the
    // loop that steps it.
    let reading: Vec<(ValueId, Vec<ValueId>)> = candidates
        .into_iter()
        .filter_map(|value| {
            container_reads(func, &aliases.members_of(value)).map(|reads| (value, reads))
        })
        .collect();
    if reading.is_empty() {
        return BTreeSet::new();
    }

    // Condition 3: one run of the propagation with those reads left unseeded,
    // then every read is asked the ordinary question.
    let roots: BTreeSet<ValueId> = reading
        .iter()
        .map(|(value, _)| aliases.root_of(*value))
        .collect();
    let escaping = escaping_values_with_aliases(
        func,
        tags,
        receivers,
        None,
        &Unseeded { containers: roots, ..Unseeded::default() },
        aliases,
    );
    // Innermost-first, the order `analyse` uses, so a container's verdict and
    // the region that will free it are decided by the same loop.
    let loops = context.loops();
    let deep: BTreeSet<ValueId> = reading
        .into_iter()
        .filter(|(value, reads)| {
            let body = loops
                .iter()
                .find(|body| body.iter().any(|block| defines_in(func, *block, *value)));
            reads.iter().all(|read| {
                !escaping.contains_key(read)
                    && match body {
                        Some(body) => !escapes_body(&context, *read, body),
                        None => true,
                    }
            })
        })
        .map(|(value, _)| value)
        .collect();
    if std::env::var_os("PYIB_DEBUG_ESCAPE").is_some() {
        eprintln!("DEEP[{}]: {:?}", func.name, deep);
    }
    deep
}

/// Whether `block` is where `value` is defined.
fn defines_in(func: &Func, block: BlockId, value: ValueId) -> bool {
    func.blocks[block.0 as usize]
        .insts
        .iter()
        .any(|inst| inst.defined_value() == Some(value))
}

/// The methods that allocate every element of what they return.
///
/// A short list on purpose, and the test each entry has to pass is in the
/// runtime rather than here: `pyib_str_split` and its neighbours build each
/// piece with `pyib_str_new`, so no piece is an id the caller already holds.
/// `partition` is absent because it is a *tuple* the emitter builds around
/// runtime strings, and `keys` / `values` / `items` are absent because their
/// elements are the dict's, not fresh.
fn builds_its_elements(name: &str) -> bool {
    matches!(name, "split" | "rsplit" | "splitlines")
}

/// Every element read out of this container class, or `None` if some use of it
/// is not a read at all.
///
/// The whitelist is condition 2 of `deep_owned`, and it is deliberately short.
/// Anything not here — a method call on the container, being passed to a
/// function, being stored into another container, being returned — either can
/// put something the frame does not own into the list or can take an element
/// somewhere this cannot follow, and either is a use-after-free rather than a
/// missed reclamation.
fn container_reads(func: &Func, members: &[ValueId]) -> Option<Vec<ValueId>> {
    let is_member = |value: ValueId| members.iter().any(|member| *member == value);
    let mut reads: Vec<ValueId> = Vec::new();
    // Iterators over the container, so the element a `for` binds counts as a
    // read of it. The iterator is not the container -- it is a cursor over one
    // -- so it gets its own set rather than joining the alias class, which
    // would make an escape of the iterator an escape of the list.
    let mut iterators: BTreeSet<ValueId> = BTreeSet::new();
    for block in &func.blocks {
        for inst in &block.insts {
            if let Inst::GetIter { dst, iterable } = inst {
                if is_member(*iterable) {
                    iterators.insert(*dst);
                }
            }
        }
    }
    // An iterator travels along the loop's back edge like anything else, so the
    // block parameter it arrives as is the same cursor.
    loop {
        let mut grew = false;
        for block in &func.blocks {
            for (target, args) in block.term.edges() {
                let params = &func.blocks[target.0 as usize].params;
                for (arg, param) in args.iter().zip(params) {
                    if iterators.contains(arg) && iterators.insert(*param) {
                        grew = true;
                    }
                }
            }
        }
        if !grew {
            break;
        }
    }

    // An iterator that is used for anything but stepping is one this cannot
    // follow -- `yield from` hands a sub-iterator to the caller, and the caller
    // pulls the elements. No syntax reaches here today, which is exactly why it
    // is checked rather than assumed.
    for block in &func.blocks {
        for inst in &block.insts {
            if inst.used_values().iter().any(|used| iterators.contains(used)) {
                return None;
            }
        }
        let stepping = matches!(&block.term, Terminator::ForIter { iter, .. } if iterators.contains(iter));
        if !stepping && block.term.used_values().iter().any(|used| iterators.contains(used)) {
            // An edge argument is the same cursor arriving in the next block,
            // which the fixpoint above already followed.
            let carried: BTreeSet<ValueId> = block
                .term
                .edges()
                .into_iter()
                .flat_map(|(_, args)| args.iter().copied().collect::<Vec<_>>())
                .collect();
            if block
                .term
                .used_values()
                .iter()
                .any(|used| iterators.contains(used) && !carried.contains(used))
            {
                return None;
            }
        }
    }

    for block in &func.blocks {
        for inst in &block.insts {
            for used in inst.used_values() {
                if !is_member(used) {
                    continue;
                }
                match inst {
                    Inst::Subscript { dst, container, .. } if is_member(*container) => {
                        reads.push(*dst)
                    }
                    Inst::GetIter { iterable, .. } if is_member(*iterable) => {}
                    // `len(parts)`, which reads a count and keeps nothing.
                    Inst::CallBuiltin { builtin: Builtin::Len, args, .. }
                        if args.len() == 1 && is_member(args[0]) => {}
                    // Binding it to a local, which `Aliases` has already made
                    // part of the class.
                    Inst::StoreLocal { val, .. } if is_member(*val) => {}
                    _ => return None,
                }
            }
        }
        match &block.term {
            // The element a `for` binds is a read of whatever the iterator is
            // stepping. Every other terminator use of a member -- returning it,
            // yielding it -- is not a read at all and disqualifies the class.
            Terminator::ForIter { iter, element, .. } if iterators.contains(iter) => {
                reads.push(*element);
            }
            term => {
                if term.used_values().iter().any(|used| is_member(*used)) {
                    return None;
                }
            }
        }
    }
    Some(reads)
}

/// Whether this unit lets an exception instance outlive the frame that handles
/// it.
///
/// The one question `handled_exceptions` cannot answer from inside the function
/// that catches: the instance was very often built somewhere else, and the
/// frame that built it may have kept a name for it before raising —
///
/// ```python
/// kept = []
/// def boom():
///     err = ValueError("x")
///     kept.append(err)          # a name in a global
///     raise err
/// ```
///
/// — after which the handler's release frees a row `kept[0]` still names. That
/// program printed the *third* exception's message for the first, which is how
/// this was found. So the release is a whole-program fact: it is only emitted
/// when no unit anywhere keeps one, which `Program::keeps_exceptions` joins.
///
/// Deliberately syntactic rather than a propagation. The question is not "does
/// this particular instance escape" but "does this program ever put an
/// exception anywhere", and a scan that a reader can check against the list
/// below is worth more here than precision: a program that stashes exceptions
/// loses the optimisation entirely, and almost none do.
pub fn keeps_exceptions(func: &Func, tags: &TagInfo) -> bool {
    // A generator's frame outlives the call, so a handler inside one can leave
    // the instance in a slot the next resume reads.
    if func.is_generator {
        return func
            .blocks
            .iter()
            .flat_map(|block| block.insts.iter())
            .any(|inst| matches!(inst, Inst::Catch { .. }));
    }
    let is_exception = |value: &ValueId| tags.tag(*value) == Tag::Exception;
    for block in &func.blocks {
        for inst in &block.insts {
            let kept = match inst {
                // Frame-scoped, and what the per-site walk already reasons
                // about.
                Inst::StoreLocal { .. } | Inst::LoadLocal { .. } => false,
                // The unwind, which is the whole point of building one.
                Inst::Raise { .. } | Inst::MakeExc { .. } => false,
                // A cause is stored into another exception and nothing ever
                // releases a cause, so the chain stays readable.
                Inst::SetCause { .. } => false,
                // Reads: matching a handler, `str(e)`, `print(e)`.
                Inst::ExcMatches { .. } | Inst::GetAttr { .. } => false,
                Inst::CallBuiltin { builtin, args, .. } => {
                    !matches!(
                        builtin,
                        Builtin::Str | Builtin::Repr | Builtin::Print | Builtin::Bool | Builtin::Len
                    ) && args.iter().any(is_exception)
                }
                other => other.used_values().iter().any(is_exception),
            };
            if kept {
                return true;
            }
        }
        // Returning or yielding one hands it to a caller that may do anything
        // with it. An edge argument is the same instance arriving in the next
        // block of this frame, which is not.
        match &block.term {
            Terminator::Return(value) | Terminator::Yield { value, .. } => {
                if is_exception(value) {
                    return true;
                }
            }
            _ => {}
        }
    }
    false
}

/// Where the exception a handler caught may be released.
///
/// DESIGN.md#memory's first open leak. The exception table recycles, but only the
/// collector hands a row back, and a loop inside a function reaches no
/// safepoint -- so `try: raise ValueError(...) except ValueError as e:` in one
/// costs 152 B an iteration and grows without bound, where the same loop at
/// module level is flat. A region cannot reach it: the instance leaves the
/// frame that built it through the unwind (`Reason::Raised`) and is commonly
/// caught in a different frame than it was raised in, so there is no site whose
/// rollback owns it.
///
/// What there is instead is a *point*: `ExcHandled` is `POP_EXCEPT`, the moment
/// the handler finishes normally, and Python's own answer is that the exception
/// dies there -- which is why CPython emits `del e` immediately after it. The
/// return value is the `ExcHandled` sites where that is provably true here,
/// as `(block, instruction index)`.
///
/// Five things have to hold, and every one of them is a way to free something
/// still reachable. The first is the whole program's and the rest are this
/// function's:
///
/// 0. **No unit anywhere keeps an exception**, because the frame that *raised*
///    it may have kept a name before the unwind and this function cannot see
///    that. `keeps_exceptions` above, joined by `Program`.
/// 1. **Nothing kept the instance here.** Every value that carries it -- the `Catch`
///    result, the block parameters it is passed as, the loads of a local it was
///    stored into -- has to be one the ordinary propagation does not mark. The
///    `Catch` seeding is suppressed for the run (see `Unseeded`), because that
///    seeding answers a different question.
/// 2. **Nothing read `e.args`.** The args tuple is built with the instance and
///    owned by it, so it is released with it; a program that read the tuple out
///    would be left holding a freed row. Refused wholesale rather than tracked,
///    because reading `.args` in a hot loop is not a shape worth the analysis.
/// 3. **No name for it survives the point.** Walked forward from the site: a
///    path ends at the next `Catch`, which is where the runtime's
///    "currently handled" slot and every carrier are overwritten; before that,
///    a use of a carrier or a load of a local still holding it is a hazard. The
///    local `del e` puts in is what usually kills the last name, and it is read
///    from the site's own block.
/// 4. **Nothing re-raises it.** A bare `raise` re-raises whatever that same
///    runtime slot names, so a `Reraise` reachable before the next `Catch` is
///    the same hazard as a use. This is what refuses the cleanup block every
///    `try` ends with, whose shape is `catch`, `handled`, `reraise`.
pub fn handled_exceptions(
    func: &Func,
    tags: &TagInfo,
    receivers: &Receivers,
    program_keeps_exceptions: bool,
) -> BTreeSet<(BlockId, usize)> {
    let mut sites: BTreeSet<(BlockId, usize)> = BTreeSet::new();
    // Condition 0, and the only one that is not about this function: somewhere
    // in the program an instance is put where it outlives the handler. See
    // `keeps_exceptions`.
    if program_keeps_exceptions {
        return sites;
    }
    let handled: Vec<(BlockId, usize)> = func
        .blocks
        .iter()
        .enumerate()
        .flat_map(|(index, block)| {
            block.insts.iter().enumerate().filter_map(move |(at, inst)| {
                matches!(inst, Inst::ExcHandled { .. }).then_some((BlockId(index as u32), at))
            })
        })
        .collect();
    if handled.is_empty() {
        return sites;
    }

    // Condition 2, first because it is the cheapest and it settles the whole
    // function.
    let reads_args = func.blocks.iter().flat_map(|block| block.insts.iter()).any(|inst| {
        matches!(inst, Inst::GetAttr { obj, name, .. }
            if name == "args" && tags.tag(*obj) == Tag::Exception)
    });
    if reads_args {
        return sites;
    }

    // Condition 1. `carriers` is every value that can name the instance and
    // `instance_locals` every slot it was put in -- a forward flow rather than
    // the alias class, which would also sweep in the `None` the `del` stores
    // and every later read of it.
    let (carriers, instance_locals) = exception_carriers(func);
    if carriers.is_empty() {
        return sites;
    }
    let escaping = escaping_values_seeded(
        func,
        tags,
        receivers,
        None,
        &Unseeded { catches: true, ..Unseeded::default() },
    );
    if carriers.iter().any(|value| escaping.contains_key(value)) {
        return sites;
    }

    for (block, at) in handled {
        if nothing_survives(func, block, at, &carriers, &instance_locals) {
            sites.insert((block, at));
        }
    }
    if std::env::var_os("PYIB_DEBUG_ESCAPE").is_some() {
        eprintln!("HANDLED[{}]: {:?}", func.name, sites);
    }
    sites
}

/// Every value that can name a caught exception, and every local one is stored
/// into.
///
/// Forward flow only: the `Catch` result, what it becomes when passed along an
/// edge, and what a load takes back out of a slot it was stored into. A load is
/// included because the handler reads `e` through one; the price is that a load
/// *after* the `del` is a carrier too, which costs a refusal and never an
/// unsound acceptance.
fn exception_carriers(func: &Func) -> (BTreeSet<ValueId>, BTreeSet<LocalId>) {
    let mut carriers: BTreeSet<ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter_map(|inst| match inst {
            Inst::Catch { dst } | Inst::ExcPush { dst, .. } => Some(*dst),
            _ => None,
        })
        .collect();
    let mut locals: BTreeSet<LocalId> = BTreeSet::new();
    loop {
        let mut grew = false;
        for block in &func.blocks {
            for inst in &block.insts {
                match inst {
                    Inst::StoreLocal { local, val } if carriers.contains(val) => {
                        grew |= locals.insert(*local);
                    }
                    Inst::LoadLocal { dst, local } if locals.contains(local) => {
                        grew |= carriers.insert(*dst);
                    }
                    _ => {}
                }
            }
            for (target, args) in block.term.edges() {
                let params = &func.blocks[target.0 as usize].params;
                for (arg, param) in args.iter().zip(params) {
                    if carriers.contains(arg) {
                        grew |= carriers.insert(*param);
                    }
                }
            }
        }
        if !grew {
            return (carriers, locals);
        }
    }
}

/// Conditions 3 and 4: nothing that can name the exception, and no `Reraise`,
/// is reachable from this `ExcHandled` before the next `Catch`.
///
/// The walk stops at a `Catch` because that is where every name is replaced:
/// the runtime's currently-handled slot is overwritten, and the carriers are
/// re-defined by the same instruction. Without that stop a loop would refuse
/// every site it contains, since the handler's own body is reachable from its
/// own end by the back edge.
///
/// A local is killed by a store to it, and only in the site's own block, which
/// is where the `del e` a handler ends with lands. Beyond that block a local
/// that still holds the instance is treated as live for the rest of the walk --
/// the conservative direction, and one that costs nothing on the shape this is
/// for.
fn nothing_survives(
    func: &Func,
    block: BlockId,
    at: usize,
    carriers: &BTreeSet<ValueId>,
    instance_locals: &BTreeSet<LocalId>,
) -> bool {
    // What the site's own block clears after the release point.
    let mut live_locals = instance_locals.clone();
    for inst in func.blocks[block.0 as usize].insts.iter().skip(at + 1) {
        if let Inst::StoreLocal { local, val } = inst {
            if !carriers.contains(val) {
                live_locals.remove(local);
            }
        }
    }

    let hazard = |inst: &Inst, live: &BTreeSet<LocalId>| -> bool {
        match inst {
            // Storing the `None` that ends the handler is not a read of what
            // the slot held, which is the whole point of looking at the site's
            // own block first.
            Inst::StoreLocal { val, .. } => carriers.contains(val),
            Inst::LoadLocal { local, .. } => live.contains(local),
            Inst::Reraise => true,
            other => other.used_values().iter().any(|used| carriers.contains(used)),
        }
    };

    let mut seen: BTreeSet<BlockId> = BTreeSet::new();
    let mut queue: Vec<(BlockId, usize)> = vec![(block, at + 1)];
    while let Some((current, start)) = queue.pop() {
        // The site's own block is walked from the release point; every other
        // block from its top, and only once -- a second visit would carry the
        // same state, since the only per-path fact (`live_locals`) is fixed
        // after the first block.
        if start == 0 && !seen.insert(current) {
            continue;
        }
        let body = &func.blocks[current.0 as usize];
        let mut stop = false;
        for inst in body.insts.iter().skip(start) {
            if matches!(inst, Inst::Catch { .. }) {
                stop = true;
                break;
            }
            if hazard(inst, &live_locals) {
                return false;
            }
        }
        if stop {
            continue;
        }
        if body.term.used_values().iter().any(|used| carriers.contains(used)) {
            return false;
        }
        for (target, _) in body.term.edges() {
            queue.push((target, 0));
        }
        // A raise in this block lands in its handler, which is a path out of
        // here like any other.
        if let Some(handler) = &body.handler {
            queue.push((handler.block, 0));
        }
    }
    true
}

/// The header of the innermost loop containing `block`, if any.
///
/// The same innermost-first order `analyse` uses, so a site's verdict and the
/// region that will free it are decided by the same loop.
pub fn enclosing_loop_header(func: &Func, block: BlockId) -> Option<BlockId> {
    loop_bodies(func)
        .into_iter()
        .find(|body| body.contains(&block))
        .and_then(|body| body.into_iter().next())
}

/// The header block of every loop: where a back edge lands.
///
/// Codegen closes and reopens a loop region here, so this and `loop_bodies`
/// must agree about what a loop is -- hence one definition rather than a second
/// scan that could drift from it.
pub fn loop_headers(func: &Func) -> BTreeSet<BlockId> {
    func.blocks
        .iter()
        .enumerate()
        .flat_map(|(index, block)| {
            block
                .term
                .edges()
                .into_iter()
                .map(move |(target, _)| (index as u32, target))
        })
        .filter(|(source, target)| target.0 <= *source)
        .map(|(_, target)| target)
        .collect()
}

/// The blocks of each loop body, innermost first.
///
/// A back edge is an edge to a block that does not come after its source, and
/// the body is every block between the two. That is exact for bytecode from
/// CPython: blocks are in offset order (`Func::block_offsets`) and Python has
/// no `goto`, so a loop is a contiguous range of offsets.
fn loop_bodies(func: &Func) -> Vec<BTreeSet<BlockId>> {
    #[cfg(test)]
    tests::prepared(1);
    let mut bodies: Vec<(u32, u32)> = Vec::new();
    for (index, block) in func.blocks.iter().enumerate() {
        let source = index as u32;
        for (target, _) in block.term.edges() {
            if target.0 <= source {
                bodies.push((target.0, source));
            }
        }
    }
    // Innermost first, so `analyse` finds the tightest region a value is in.
    bodies.sort_by_key(|(low, high)| high - low);
    bodies
        .into_iter()
        .map(|(low, high)| (low..=high).map(BlockId).collect())
        .collect()
}

/// Which locals are live on entry to each block: read before being written, on
/// some path out of it.
///
/// Textbook backward liveness, and it is here for one specific question -- is a
/// local live at a loop's *header*, meaning the value the previous iteration
/// left in it can still be read. Without it, `v = [1, 2, 3]` in a loop whose top
/// does `len(v)` looks iteration-local: the store and the load are both inside
/// the body, so no check on the body's boundary sees the value crossing the back
/// edge. That miscompiled `tests/cases/branch_tag_merge.py` into `[4, 0, 4]`, the 0
/// being a list freed while a local still named it.
fn live_in_locals(func: &Func) -> Vec<BTreeSet<LocalId>> {
    #[cfg(test)]
    tests::prepared(2);
    let mut live_in: Vec<BTreeSet<LocalId>> = vec![BTreeSet::new(); func.blocks.len()];
    loop {
        let mut changed = false;
        // Backwards over blocks: not required for correctness, since this
        // iterates to a fixpoint either way, but it converges in one pass for
        // the forward-only CFGs most units have.
        for index in (0..func.blocks.len()).rev() {
            let block = &func.blocks[index];
            let mut live: BTreeSet<LocalId> = block
                .term
                .successors()
                .iter()
                .flat_map(|successor| live_in[successor.0 as usize].iter().copied())
                .collect();
            for inst in block.insts.iter().rev() {
                match inst {
                    // A store kills what was there: a later read sees this
                    // value, not whatever the slot held before.
                    Inst::StoreLocal { local, .. } => {
                        live.remove(local);
                    }
                    Inst::LoadLocal { local, .. } => {
                        live.insert(*local);
                    }
                    _ => {}
                }
            }
            if live != live_in[index] {
                live_in[index] = live;
                changed = true;
            }
        }
        if !changed {
            break;
        }
    }
    live_in
}

/// Whether `value`, defined inside `body`, is still reachable once the loop
/// ends.
///
/// Two ways it can be. Directly: some instruction outside the body reads it.
/// Or through a local: the loop stores it into a slot that is read outside,
/// which is the ordinary `result = ...` accumulation and the shape that makes a
/// loop grow.
fn escapes_body(context: &StructuralContext<'_>, value: ValueId, body: &BTreeSet<BlockId>) -> bool {
    let func = context.func;
    let aliases = &context.aliases;
    let mut carriers = BTreeSet::from([aliases.root_of(value)]);
    // An element lives as long as the container retaining it, including when
    // either travels through block parameters or local slots. Nested
    // comprehensions carry their result across precisely those edges.
    loop {
        let before = carriers.len();
        for block in &func.blocks {
            for inst in &block.insts {
                let mut retain = |item: ValueId, container: ValueId| {
                    if carriers.contains(&aliases.root_of(item)) {
                        carriers.insert(aliases.root_of(container));
                    }
                };
                match inst {
                    Inst::GetIter { dst, iterable } => retain(*iterable, *dst),
                    Inst::ListAppend { list, value } => retain(*value, *list),
                    Inst::SetAdd { set, value } => retain(*value, *set),
                    Inst::SetUpdate { set, source } => retain(*source, *set),
                    Inst::ListExtend { list, source } => retain(*source, *list),
                    Inst::SetAttr { obj, val, .. } => retain(*val, *obj),
                    // Both, for the reason `escaping_values_with_aliases`
                    // gives: a dict retains its key as well as its value, and
                    // this analysis has no tags to tell a dict from a list, so
                    // it retains the index either way.
                    Inst::SetSubscript {
                        container,
                        index,
                        value,
                    } => {
                        retain(*value, *container);
                        retain(*index, *container);
                    }
                    Inst::SetSlice {
                        container, value, ..
                    } => retain(*value, *container),
                    Inst::BuildSeq { dst, items, .. } | Inst::BuildSet { dst, items } => {
                        for item in items {
                            retain(*item, *dst);
                        }
                    }
                    Inst::BuildMap { dst, pairs } => {
                        for (key, value) in pairs {
                            retain(*key, *dst);
                            retain(*value, *dst);
                        }
                    }
                    Inst::BuildConstKeyMap { dst, keys, values } => {
                        retain(*keys, *dst);
                        for value in values {
                            retain(*value, *dst);
                        }
                    }
                    Inst::MakeClosure { dst, cells, .. } => retain(*cells, *dst),
                    Inst::MakeExc { dst, args, cls } => {
                        retain(*cls, *dst);
                        for arg in args {
                            retain(*arg, *dst);
                        }
                    }
                    Inst::SetCause { exc, cause } => retain(*cause, *exc),
                    Inst::CallMethod {
                        obj, args, name, ..
                    } if matches!(
                        name.as_str(),
                        "append" | "extend" | "insert" | "add" | "update" | "setdefault"
                    ) =>
                    {
                        for arg in args {
                            retain(*arg, *obj);
                        }
                    }
                    _ => {}
                }
            }
        }
        if carriers.len() == before {
            break;
        }
    }
    let carries = |value: &ValueId| carriers.contains(&aliases.root_of(*value));
    let mut stored_locals: BTreeSet<LocalId> = BTreeSet::new();

    for (index, block) in func.blocks.iter().enumerate() {
        let inside = body.contains(&BlockId(index as u32));
        for inst in &block.insts {
            if inside {
                if let Inst::StoreLocal { local, val } = inst {
                    if carries(val) {
                        stored_locals.insert(*local);
                    }
                }
            } else if inst.used_values().iter().any(&carries) {
                return true;
            }
        }
        if !inside && block.term.used_values().iter().any(&carries) {
            return true;
        }
    }

    if stored_locals.is_empty() {
        return false;
    }
    // A local outlives the iteration -- it is a frame slot, not an iteration
    // slot -- so if the loop's *header* can read one before writing it, the
    // value the previous iteration left there is still live. That is a read
    // entirely inside the body, which no boundary check would catch.
    if let Some(header) = body.iter().next() {
        let live = context.live_in_locals();
        if stored_locals
            .iter()
            .any(|local| live[header.0 as usize].contains(local))
        {
            return true;
        }
    }
    // A load of one of those locals from outside the body reaches the value the
    // loop left there. Approximate in the safe direction: it does not ask
    // whether the *last* iteration is the one that stored it, because any
    // iteration's value being readable afterwards is enough to make rolling the
    // region back wrong.
    for (index, block) in func.blocks.iter().enumerate() {
        if body.contains(&BlockId(index as u32)) {
            continue;
        }
        for inst in &block.insts {
            if let Inst::LoadLocal { local, .. } = inst {
                if stored_locals.contains(local) {
                    return true;
                }
            }
        }
    }
    false
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::cell::Cell;

    // Count [aliases, loop bodies, local liveness], not elapsed time. Thread-local counters keep
    // the contract deterministic when the rest of the suite runs in parallel.
    thread_local! {
        static PREPARATIONS: Cell<[usize; 3]> = const { Cell::new([0; 3]) };
    }

    pub(super) fn prepared(kind: usize) {
        PREPARATIONS.with(|counts| {
            let mut next = counts.get();
            next[kind] += 1;
            counts.set(next);
        });
    }

    fn measured<T>(run: impl FnOnce() -> T) -> (T, [usize; 3]) {
        PREPARATIONS.with(|counts| counts.set([0; 3]));
        let result = run();
        (result, PREPARATIONS.with(Cell::get))
    }

    fn jump(func: &mut Func, from: BlockId, to: BlockId) {
        func.block_mut(from).term = Terminator::Jump { target: to, args: vec![] };
    }

    fn branch(func: &mut Func, from: BlockId, back: BlockId, exit: BlockId) {
        let cond = func.new_value();
        func.block_mut(from).insts.push(Inst::Const { dst: cond, value: Const::Bool(true) });
        func.block_mut(from).term = Terminator::Branch {
            cond, then_block: back, then_args: vec![], else_block: exit, else_args: vec![],
        };
    }

    fn finish(func: &mut Func, block: BlockId) {
        let dst = func.new_value();
        func.block_mut(block).insts.push(Inst::Const { dst, value: Const::None });
        func.block_mut(block).term = Terminator::Return(dst);
    }

    fn list(func: &mut Func, block: BlockId) -> ValueId {
        let dst = func.new_value();
        func.block_mut(block).insts.push(Inst::BuildSeq { dst, items: vec![], tuple: false });
        dst
    }

    fn load(func: &mut Func, block: BlockId, local: LocalId) {
        let dst = func.new_value();
        func.block_mut(block).insts.push(Inst::LoadLocal { dst, local });
    }

    fn allocating(count: usize, looping: bool) -> Func {
        let mut func = Func::new("structural_preparations");
        let entry = func.new_block(0);
        let body = func.new_block(2);
        let exit = func.new_block(4);
        jump(&mut func, entry, body);
        for index in 0..count {
            let local = func.local(&format!("slot{index}"));
            let val = list(&mut func, body);
            func.block_mut(body).insts.push(Inst::StoreLocal { local, val });
        }
        if looping { branch(&mut func, body, body, exit); }
        else { jump(&mut func, body, exit); }
        finish(&mut func, exit);
        func
    }

    #[test]
    fn bigint_storage_is_heap_bearing_and_allocations_are_tracked() {
        assert!(on_the_heap(Tag::BigInt));
        assert!(!Tag::BigInt.is_number());
        let mut func = Func::new("bigint_storage");
        let block = func.new_block(0);
        let dst = func.new_value();
        func.block_mut(block).insts.push(Inst::Const {
            dst, value: Const::BigInt("123456789012345678901234567890".to_owned()),
        });
        func.block_mut(block).term = Terminator::Return(dst);
        let tags = super::super::tags::infer_tags(&func);
        assert_eq!(tags.tag(dst), Tag::BigInt);
        assert_eq!(allocates(&func.block(block).insts[0], &tags), Some("bigint"));
    }

    #[test]
    fn promoting_integer_arithmetic_tracks_conditional_heap_storage() {
        let mut func = Func::new("bigint_promotion");
        let block = func.new_block(0);
        let lhs = func.new_value();
        let rhs = func.new_value();
        let dst = func.new_value();
        func.block_mut(block).insts.extend([
            Inst::Const { dst: lhs, value: Const::Int(9007199254740991) },
            Inst::Const { dst: rhs, value: Const::Int(1) },
            Inst::Bin { dst, op: super::super::types::BinOp::Add, lhs, rhs, offset: 0 },
        ]);
        // A second operation on the possibly-promoted result: still an
        // integer of either representation, and still a possible allocation.
        let chained = func.new_value();
        func.block_mut(block).insts.push(
            Inst::Bin { dst: chained, op: super::super::types::BinOp::Mul, lhs: dst, rhs, offset: 0 },
        );
        func.block_mut(block).term = Terminator::Return(chained);
        let tags = super::super::tags::infer_tags(&func);
        assert_eq!(tags.tag(dst), Tag::Integer);
        assert_eq!(tags.tag(chained), Tag::Integer);
        assert_eq!(allocates(&func.block(block).insts[2], &tags), Some("bigint"));
        assert_eq!(allocates(&func.block(block).insts[3], &tags), Some("bigint"));
    }

    #[test]
    fn analyse_structural_preparations_are_bounded_per_invocation() {
        let mut observed = Vec::new();
        for count in [1, 24] {
            let func = allocating(count, true);
            let (sites, counts) = measured(|| analyse(&func, &TagInfo::default(), &Receivers::Unknown));
            assert_eq!(sites.len(), count);
            assert!(sites.iter().all(|site| site.in_loop && !site.grows() && site.escapes_frame.is_none()));
            observed.push(counts);
        }
        assert_eq!(observed, vec![[1, 1, 1]; 2], "aliases, loop bodies, local liveness must each be prepared once, regardless of allocation count");
    }

    #[test]
    fn analyse_without_loops_does_not_prepare_local_liveness() {
        let func = allocating(24, false);
        let (sites, counts) = measured(|| analyse(&func, &TagInfo::default(), &Receivers::Unknown));
        assert!(sites.iter().all(|site| !site.in_loop && site.escapes_loop.is_none()));
        assert_eq!(counts, [1, 1, 0]);
    }

    #[test]
    fn nested_loops_keep_the_innermost_boundary_for_each_site() {
        let mut func = Func::new("nested_boundaries");
        let entry = func.new_block(0);
        let outer = func.new_block(2);
        let inner = func.new_block(4);
        let latch = func.new_block(6);
        let exit = func.new_block(8);
        jump(&mut func, entry, outer);
        let outer_value = list(&mut func, outer);
        jump(&mut func, outer, inner);
        let inner_value = list(&mut func, inner);
        let discarded = list(&mut func, inner);
        let local = func.local("inner_result");
        func.block_mut(inner).insts.push(Inst::StoreLocal { local, val: inner_value });
        branch(&mut func, inner, inner, latch);
        load(&mut func, latch, local);
        branch(&mut func, latch, outer, exit);
        finish(&mut func, exit);

        let sites = analyse(&func, &TagInfo::default(), &Receivers::Unknown);
        for (value, expected) in [(outer_value, None), (inner_value, Some(Reason::UsedAfterTheLoop)), (discarded, None)] {
            let site = sites.iter().find(|site| site.value == value).unwrap();
            assert!(site.in_loop);
            assert_eq!(site.escapes_frame, None);
            assert_eq!(site.escapes_loop, expected);
        }
    }

    #[test]
    fn header_read_before_overwrite_keeps_the_previous_iteration_alive() {
        for read_first in [true, false] {
            let mut func = allocating(1, true);
            let body = BlockId(1);
            let local = LocalId(0);
            let dst = func.new_value();
            let at = if read_first { 0 } else { 2 };
            func.block_mut(body).insts.insert(at, Inst::LoadLocal { dst, local });
            let sites = analyse(&func, &TagInfo::default(), &Receivers::Unknown);
            assert_eq!(sites[0].escapes_frame, None);
            assert_eq!(sites[0].escapes_loop, read_first.then_some(Reason::UsedAfterTheLoop));
        }
    }

    fn splitting(count: usize, reads: usize, looping: bool) -> (Func, TagInfo, BTreeSet<ValueId>) {
        let mut func = Func::new("deep_structural_preparations");
        let entry = func.new_block(0);
        let body = func.new_block(2);
        let exit = func.new_block(4);
        let text = func.new_value();
        let index = func.new_value();
        func.block_mut(entry).insts.push(Inst::Const { dst: text, value: Const::Str("a:b".into()) });
        func.block_mut(entry).insts.push(Inst::Const { dst: index, value: Const::Int(0) });
        jump(&mut func, entry, body);
        let mut tags = TagInfo::default();
        tags.seed(text, Tag::Str);
        let mut candidates = BTreeSet::new();
        for n in 0..count {
            let dst = func.new_value();
            candidates.insert(dst);
            tags.seed(dst, Tag::List);
            func.block_mut(body).insts.push(Inst::CallMethod {
                dst, obj: text, name: "split".into(), args: vec![], kwnames: vec![], generator: false,
            });
            for r in 0..reads {
                let val = func.new_value();
                let local = func.local(&format!("element{n}_{r}"));
                func.block_mut(body).insts.push(Inst::Subscript { dst: val, container: dst, index });
                func.block_mut(body).insts.push(Inst::StoreLocal { local, val });
            }
        }
        if looping { branch(&mut func, body, body, exit); }
        else { jump(&mut func, body, exit); }
        finish(&mut func, exit);
        (func, tags, candidates)
    }

    #[test]
    fn deep_owned_structural_preparations_are_bounded_per_invocation() {
        let mut observed = Vec::new();
        for (count, reads) in [(1, 1), (12, 3)] {
            let (func, tags, expected) = splitting(count, reads, true);
            let (deep, counts) = measured(|| deep_owned(&func, &tags, &Receivers::Unknown));
            assert_eq!(deep, expected);
            observed.push(counts);
        }
        assert_eq!(observed, vec![[1, 1, 1]; 2], "reuse the candidate aliases and lazy liveness for all element reads");
    }

    #[test]
    fn divmod_owns_fresh_elements_only_while_their_reads_do_not_escape() {
        for escape in ["discard", "return_element", "store_element", "return_pair"] {
            let mut func = Func::new("divmod_elements");
            let block = func.new_block(0);
            let lhs = func.new_value();
            let rhs = func.new_value();
            let pair = func.new_value();
            let index = func.new_value();
            let element = func.new_value();
            func.block_mut(block).insts.extend([
                Inst::Const { dst: lhs, value: Const::BigInt("123456789012345678901234567890".into()) },
                Inst::Const { dst: rhs, value: Const::BigInt("9007199254740993".into()) },
                Inst::CallBuiltin { dst: pair, builtin: Builtin::DivMod, args: vec![lhs, rhs],
                    key: None, reverse: None, sep: None, end: None },
                Inst::Const { dst: index, value: Const::Int(0) },
                Inst::Subscript { dst: element, container: pair, index },
            ]);
            match escape {
                "return_element" => func.block_mut(block).term = Terminator::Return(element),
                "return_pair" => func.block_mut(block).term = Terminator::Return(pair),
                "store_element" => {
                    func.block_mut(block).insts.push(Inst::StoreGlobal { name: "kept".into(), val: element });
                    finish(&mut func, block);
                }
                _ => finish(&mut func, block),
            }
            let tags = super::super::tags::infer_tags(&func);
            let deep = deep_owned(&func, &tags, &Receivers::Unknown);
            assert_eq!(deep.contains(&pair), escape == "discard", "{escape}");
        }
    }

    #[test]
    fn deep_owned_preserves_lazy_preparations() {
        let (func, tags, expected) = splitting(12, 3, false);
        let (deep, counts) = measured(|| deep_owned(&func, &tags, &Receivers::Unknown));
        assert_eq!(deep, expected);
        assert_eq!(counts, [1, 1, 0]);

        let func = allocating(12, true);
        let (deep, counts) = measured(|| deep_owned(&func, &TagInfo::default(), &Receivers::Unknown));
        assert!(deep.is_empty());
        assert_eq!(counts, [0; 3], "no split candidates means no structural work");

        let (mut func, tags, candidates) = splitting(1, 1, true);
        let container = *candidates.first().unwrap();
        let item = func.new_value();
        func.block_mut(BlockId(1)).insts.push(Inst::Const { dst: item, value: Const::Int(0) });
        func.block_mut(BlockId(1)).insts.push(Inst::ListAppend { list: container, value: item });
        let (deep, counts) = measured(|| deep_owned(&func, &tags, &Receivers::Unknown));
        assert!(deep.is_empty());
        assert_eq!(counts, [1, 0, 0], "rejected candidates need neither loops nor liveness");
    }

    #[test]
    fn deep_owned_elements_obey_header_read_before_overwrite() {
        for read_first in [true, false] {
            let (mut func, tags, candidates) = splitting(2, 1, true);
            // The second candidate remains reclaimable either way: the shared
            // structure must not share the first element's carrier verdict.
            let dst = func.new_value();
            let at = if read_first { 0 } else { 3 };
            func.block_mut(BlockId(1)).insts.insert(at, Inst::LoadLocal { dst, local: LocalId(0) });
            let mut expected = candidates;
            if read_first { expected.pop_first(); }
            let (deep, counts) = measured(|| deep_owned(&func, &tags, &Receivers::Unknown));
            assert_eq!(deep, expected);
            assert_eq!(counts, [1, 1, 1]);
        }
    }
}
