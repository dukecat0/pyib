//! Where an allocation dies.
//!
//! MEMORY.md stage 2, and reporting only: nothing here changes what is emitted.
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

use std::collections::{BTreeMap, BTreeSet};

use super::tags::{Tag, TagInfo};
use super::types::{BlockId, Func, Inst, LocalId, Terminator, ValueId};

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
}

impl std::fmt::Display for Reason {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Reason::Returned => write!(f, "returned"),
            Reason::Yielded => write!(f, "yielded"),
            Reason::StoredInAGlobal(name) => write!(f, "stored in global '{name}'"),
            Reason::StoredInto(value) => write!(f, "stored into {value}, which escapes"),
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

/// Every allocation in one function, in definition order.
pub fn analyse(func: &Func, tags: &TagInfo) -> Vec<Site> {
    let loops = loop_bodies(func);
    let escaping = escaping_values(func);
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
                    escapes_body(func, value, body).then_some(Reason::UsedAfterTheLoop)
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
        Inst::BuildMap { .. } | Inst::BuildConstKeyMap { .. } => Some("dict"),
        Inst::BuildString { .. } | Inst::FormatValue { .. } => Some("string"),
        Inst::Construct { .. } => Some("instance"),
        Inst::MakeExc { .. } => Some("exception"),
        Inst::MakeGenerator { .. } => Some("generator"),
        Inst::Slice { .. } => Some("slice"),
        // Tag-dependent: an allocation only when the result lives on the heap,
        // which for `+` means string concatenation rather than arithmetic.
        Inst::Bin { dst, .. } => heap(*dst).then_some("string"),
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

/// Whether a tag names something with a table entry behind it.
///
/// Numbers, bools and `None` are immediate: they are the payload itself, and
/// nothing is allocated for them. A `Range` is three numbers the emitter keeps
/// in registers. Everything else indexes a table that has to be freed.
fn on_the_heap(tag: Tag) -> bool {
    matches!(
        tag,
        Tag::Str
            | Tag::List
            | Tag::Tuple
            | Tag::Dict
            | Tag::Object
            | Tag::Exception
            | Tag::Path
            | Tag::File
    )
}

/// Values that outlive the function frame, with the first reason found.
///
/// A fixpoint, because escaping is transitive through containers: an element is
/// only as reachable as the list holding it. Seeded with the places a value
/// leaves the frame outright and then propagated backwards along "was stored
/// into" edges until nothing new escapes.
fn escaping_values(func: &Func) -> BTreeMap<ValueId, Reason> {
    let mut escaping: BTreeMap<ValueId, Reason> = BTreeMap::new();
    // (stored value, the thing it was stored into)
    let mut stored_into: Vec<(ValueId, ValueId)> = Vec::new();
    // Values a local slot has held, and values read back out of it. A store and
    // a load are separate SSA values, so without joining them `xs = [1, 2]`
    // followed by `return xs` looks like an allocation nothing reads.
    let mut stored_to_local: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();
    let mut loaded_from_local: BTreeMap<LocalId, Vec<ValueId>> = BTreeMap::new();

    let mut escape = |escaping: &mut BTreeMap<ValueId, Reason>, value: ValueId, reason: Reason| {
        escaping.entry(value).or_insert(reason);
    };

    // A parameter belongs to the caller, so storing into one stores into
    // something that outlives this frame -- `self.items = []` in an `__init__`
    // is the case that matters, and it is in essentially every class. The
    // `*args` tuple is a parameter too.
    let caller_owned: BTreeSet<LocalId> = (0..func.param_count as u32)
        .map(LocalId)
        .chain(func.vararg)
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
                // itself older than this frame: a global, an attribute, an
                // element, the exception in flight. Storing into one of these
                // has to count as escaping, and the cheapest sound way to say
                // so is to treat the read value as escaping outright.
                Inst::LoadGlobal { dst, .. }
                | Inst::GetAttr { dst, .. }
                | Inst::Subscript { dst, .. }
                | Inst::Catch { dst }
                | Inst::ImportFrom { dst, .. }
                | Inst::ModuleMember { dst, .. } => {
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                Inst::StoreGlobal { name, val } => {
                    escape(&mut escaping, *val, Reason::StoredInAGlobal(name.clone()));
                }
                Inst::SetAttr { obj, val, .. } => stored_into.push((*val, *obj)),
                Inst::SetSubscript { container, value, .. } => stored_into.push((*value, *container)),
                Inst::ListAppend { list, value } => stored_into.push((*value, *list)),
                Inst::ListExtend { list, source } => stored_into.push((*source, *list)),
                Inst::BuildSeq { dst, items, .. } => {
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
                    let _ = dst;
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
                Inst::CallMethod { dst, obj, name, args, .. } => {
                    for arg in args {
                        escape(&mut escaping, *arg, Reason::PassedTo(name.clone()));
                    }
                    // A mutating method retains into the receiver -- `.append`
                    // and `.extend` arrive as their own instructions, but a user
                    // method reached this way can store anything into `self`, so
                    // the arguments count as stored into the receiver as well as
                    // passed.
                    for arg in args {
                        stored_into.push((*arg, *obj));
                    }
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                Inst::CallStar { dst, callee, sequence } => {
                    let name = match callee {
                        super::types::StarCallee::Stdlib(name)
                        | super::types::StarCallee::Static(name) => name.clone(),
                    };
                    escape(&mut escaping, *sequence, Reason::PassedTo(name));
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
                }
                // Builtins and stdlib functions read their arguments and return
                // a fresh value -- `len`, `str`, `os.path.join`. None of them
                // retains, which is why the `retains` column MEMORY.md wants on
                // `Sig` is not needed until the analysis crosses into the
                // runtime's own data structures. The *result* is still treated
                // as owned elsewhere, since `list(xs)` may hand back `xs`.
                Inst::CallBuiltin { dst, .. } | Inst::CallStdlib { dst, .. } => {
                    escape(&mut escaping, *dst, Reason::OwnedElsewhere);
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
    // and anything a local held escapes if what comes back out of it does.
    // Bounded by the number of edges, since each pass either adds a value to
    // the set or stops.
    loop {
        let mut changed = false;
        for (value, container) in &stored_into {
            if escaping.contains_key(value) || !escaping.contains_key(container) {
                continue;
            }
            escaping.insert(*value, Reason::StoredInto(*container));
            changed = true;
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
    escaping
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
/// edge. That miscompiled `tests/branch_tag_merge.py` into `[4, 0, 4]`, the 0
/// being a list freed while a local still named it.
fn live_in_locals(func: &Func) -> Vec<BTreeSet<LocalId>> {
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
fn escapes_body(func: &Func, value: ValueId, body: &BTreeSet<BlockId>) -> bool {
    let mut stored_locals: BTreeSet<LocalId> = BTreeSet::new();

    for (index, block) in func.blocks.iter().enumerate() {
        let inside = body.contains(&BlockId(index as u32));
        for inst in &block.insts {
            if inside {
                if let Inst::StoreLocal { local, val } = inst {
                    if *val == value {
                        stored_locals.insert(*local);
                    }
                }
            } else if inst.used_values().contains(&value) {
                return true;
            }
        }
        if !inside && block.term.used_values().contains(&value) {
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
        let live = live_in_locals(func);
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
