//! The whole program, lowered once.
//!
//! This is the first form of the `Program` type DESIGN.md's *The IR* section
//! describes; it holds units by name rather than in an `IndexVec<FuncId>`, and
//! grows into that shape when there is a pass that wants it.
//!
//! It exists because the sequence "lower every unit, join the globals, join the
//! parameters, then infer per-unit tags" is not one step -- it is an outer
//! fixpoint feeding an inner one, and every part of it is a prerequisite for the
//! next. Written out longhand at a call site it is five stages a reader has to
//! keep in order, and it *was* written out longhand at two call sites, which
//! diverged in four ways:
//!
//! * the report seeded globals but not parameters, so it printed `Top` for every
//!   parameter the compile had proved;
//! * it did not compute `hidden_callees`, the soundness rule that keeps a
//!   function with an invisible caller at `Top`;
//! * it did not filter class bodies;
//! * and it ran over the *unpruned* units, because pruning happens inside the
//!   compile.
//!
//! None of those were noticed, because nothing compared the two. So the fix is
//! not to fix them: it is to have one implementation and hand out the result.
//! `tags()` is a lookup, so there is no longer a way for two consumers to
//! compute a tag differently.
//!
//! Like the rest of `src/ir/`, this depends on nothing but `std` and the
//! bytecode types, so it can be exercised on hand-built units with no LLVM
//! context.

use std::collections::{BTreeSet, HashMap, HashSet};

use super::degen::{self, Degen, DegenError};
use super::escape;
use super::lower::{self, LowerError};
use super::names::extract_name;
use super::origin::{self, Origins};
use super::symbols::Symbols;
use super::tags::{
    self, GlobalElems, GlobalTags, ParamCallees, ParamElems, ParamMutations, ParamTags,
    ParamTupleElems, ReturnElems, ReturnTags,
    Tag, TagInfo,
};
use super::types::{BinOp, Func, Inst, StarCallee, Terminator, ValueId};
use super::verify::{verify_func, VerifyError};
use crate::compiler::CodeUnit;

/// Why a unit is not in the IR.
#[derive(Debug)]
pub enum Refusal {
    /// The lowerer refused a construct. Ordinary and expected -- the unit takes
    /// the emitter path instead.
    NotLowered(LowerError),
    /// It lowered but did not verify, which is a bug in the lowerer rather than
    /// an unsupported construct, so it is reported differently.
    Invalid(VerifyError),
    /// A generator body `degen` would not rewrite. Ordinary like a lowering
    /// refusal: the emitter has always lowered generators its own way.
    NotDegenerated(DegenError),
}

impl std::fmt::Display for Refusal {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            // The offset is what makes a refusal findable: "the callee is a
            // value" says nothing about *which* call until you can put it beside
            // a `dis` listing.
            Refusal::NotLowered(error) => match error.offset {
                Some(offset) => write!(f, "{} (offset {offset})", error.message),
                None => write!(f, "{}", error.message),
            },
            Refusal::Invalid(error) => write!(f, "LOWERED BUT INVALID: {error}"),
            Refusal::NotDegenerated(error) => write!(f, "{error}"),
        }
    }
}

/// A unit's outcome.
#[derive(Debug)]
pub enum Lowered {
    Ok {
        func: Func,
        tags: TagInfo,
        /// The resume points and iterator slots `degen` left behind, for a
        /// generator. `None` for everything else, which is most things.
        degen: Option<Degen>,
        /// Blockers the scan claims for a unit that lowered anyway, which means
        /// the scan has drifted from the lowerer. Empty in a healthy program;
        /// see `Program::scan_drift`.
        stale_blockers: BTreeSet<String>,
    },
    Refused {
        reason: Refusal,
        /// *Every* reason it would not lower, not just the first. A planning
        /// aid: "how many units would lower if I supported X" is only
        /// answerable with the full set, because refusals stack behind each
        /// other.
        blockers: BTreeSet<String>,
    },
    /// Neither path emits this unit, so there is nothing to lower.
    ///
    /// Kept apart from `Refused` because the two answer different questions. A
    /// refusal names a capability the IR does not have yet and belongs on the
    /// list to work down; this names a unit with no code to generate at all. On
    /// the test corpus that distinction is 51 units of the 62 that "did not
    /// lower" -- every class body -- which both understated coverage and buried
    /// the eleven real entries underneath them.
    Skipped { reason: &'static str },
}

struct Entry {
    name: String,
    module: String,
    lowered: Lowered,
}

/// A synthetic closure thunk backing a bound builtin method value
/// (e.g. `frozenset(kwlist).__contains__`, `h.append`, `scores.get`).
#[derive(Clone, Debug)]
pub struct BoundBuiltinMethod {
    pub qualname: String,
    pub receiver_tag: Tag,
    pub method_name: String,
    pub arity: usize,
    pub default_none: bool,
}

fn bound_builtin_method_arity(tag: Tag, name: &str) -> Option<(usize, bool)> {
    match (tag, name) {
        (Tag::Set, "__contains__" | "add" | "discard" | "remove" | "issubset" | "issuperset"
            | "union" | "intersection" | "difference" | "symmetric_difference") => Some((1, false)),
        (Tag::Set, "copy" | "clear") => Some((0, false)),
        (Tag::List, "append" | "extend" | "remove" | "count") => Some((1, false)),
        (Tag::List, "copy" | "clear" | "reverse") => Some((0, false)),
        (Tag::Dict, "get" | "setdefault") => Some((2, true)),
        (Tag::Dict, "keys" | "values" | "items" | "copy" | "clear") => Some((0, false)),
        (Tag::Str, "lower" | "upper" | "strip" | "lstrip" | "rstrip" | "title" | "capitalize"
            | "casefold" | "swapcase" | "isdigit" | "isalpha" | "isalnum" | "isspace"
            | "islower" | "isupper") => Some((0, false)),
        (Tag::Str, "startswith" | "endswith" | "join" | "count" | "find" | "rfind") => Some((1, false)),
        _ => None,
    }
}

/// Method names that no implementation of keeps its receiver.
///
/// By bare name, because that is what `CallMethod` dispatches on: two classes
/// with a `close()` are one entry here, and one of them storing `self` is
/// enough to disqualify both. Being conservative by *name* rather than by class
/// is what makes this answerable without knowing the receiver's class, which
/// the lattice deliberately does not track.
///
/// A unit that did not lower is disqualifying for the same reason: there is no
/// body to summarise, so the honest answer about it is "might".
/// Call targets whose every implementation hands back an allocation of its own.
///
/// Same shape and same conservatism as [`safe_receivers`]: a single
/// implementation that returns something it did not build disqualifies the
/// target for every caller.
///
/// Two key spaces, matching the two call shapes. `CallMethod` dispatches on a
/// bare method name, so methods are keyed by that. `CallStatic` names a unit
/// directly, so plain functions are keyed by their unit name — the name a call
/// site resolves to against its own module, which is what `resolve_static_target`
/// in `escape.rs` computes.
fn fresh_returns(program: &Program, symbols: &Symbols) -> escape::Fresh {
    let mut fresh_methods: BTreeSet<String> = BTreeSet::new();
    let mut borrowed_methods: BTreeSet<String> = BTreeSet::new();
    let mut fresh_units: BTreeSet<String> = BTreeSet::new();
    let mut borrowed_units: BTreeSet<String> = BTreeSet::new();
    for entry in &program.entries {
        let Lowered::Ok { func, tags, .. } = &entry.lowered else {
            continue;
        };
        let fresh = escape::returns_fresh(func, tags, program.receivers());
        match method_name(&entry.name) {
            Some(method) => {
                if fresh && !symbols.is_opaque_method(method) {
                    fresh_methods.insert(method.to_owned());
                } else {
                    borrowed_methods.insert(method.to_owned());
                }
            }
            None => {
                if fresh {
                    fresh_units.insert(entry.name.clone());
                } else {
                    borrowed_units.insert(entry.name.clone());
                }
            }
        }
    }
    fresh_methods.retain(|method| !borrowed_methods.contains(method));
    fresh_units.retain(|unit| !borrowed_units.contains(unit));
    escape::Fresh::KnownFresh {
        methods: fresh_methods,
        units: fresh_units,
    }
}

fn safe_receivers(program: &Program, symbols: &Symbols) -> BTreeSet<String> {
    let mut safe: BTreeSet<String> = BTreeSet::new();
    let mut retaining: BTreeSet<String> = BTreeSet::new();
    for entry in &program.entries {
        let Some(method) = method_name(&entry.name) else {
            continue;
        };
        if symbols.is_opaque_method(method) {
            retaining.insert(method.to_owned());
            continue;
        }
        match &entry.lowered {
            Lowered::Ok { func, tags, .. } if !escape::retains_receiver(func, tags) => {
                safe.insert(method.to_owned());
            }
            _ => {
                retaining.insert(method.to_owned());
            }
        }
    }
    safe.retain(|method| !retaining.contains(method));
    safe
}

/// The bare method name of a unit called `module:Class.method`.
///
/// `None` for a plain function or a class body, neither of which is ever a
/// `CallMethod` target.
fn method_name(unit: &str) -> Option<&str> {
    let qualname = unit.split_once(':').map_or(unit, |(_, rest)| rest);
    qualname.rsplit_once('.').map(|(_, method)| method)
}

/// Verify, then `degen`, then verify again.
///
/// Twice on purpose. The first run says the lowerer produced a well-formed
/// function; the second says the pass kept it one, and it is the only thing
/// standing between a spill the pass got wrong and an LLVM phi with a missing
/// incoming, reported from a block whose name says nothing about which pass
/// built it. `degen` empties parameter lists and renames uses, which is exactly
/// the kind of edit the arity rule exists to catch.
/// Truth tests can invoke a tuple's Python-defined __bool__. Make that call
/// explicit before tag/escape/effect analysis, on both frontend paths. Handler
/// edges already belong to the containing block, including conditional jumps.
fn expose_tuple_truthiness(func: &mut Func) {
    fn boolean(func: &mut Func, value: ValueId, out: &mut Vec<Inst>) -> ValueId {
        let dst = func.new_value();
        out.push(Inst::CallBuiltin { dst, builtin: super::types::Builtin::Bool, args: vec![value],
            key: None, reverse: None, sep: None, end: None });
        dst
    }
    for index in 0..func.blocks.len() {
        let mut insts = Vec::new();
        for mut inst in std::mem::take(&mut func.blocks[index].insts) {
            if let Inst::Un { op: super::types::UnOp::Not, val, .. } = &mut inst {
                *val = boolean(func, *val, &mut insts);
            }
            insts.push(inst);
        }
        if let Terminator::Branch { cond, .. } = func.blocks[index].term {
            let tested = boolean(func, cond, &mut insts);
            if let Terminator::Branch { cond, .. } = &mut func.blocks[index].term { *cond = tested; }
        }
        func.blocks[index].insts = insts;
    }
}

fn lower_one(mut func: Func, blockers: BTreeSet<String>) -> Lowered {
    if let Err(error) = verify_func(&func) {
        return Lowered::Refused {
            reason: Refusal::Invalid(error),
            blockers,
        };
    }
    let degen = if func.is_generator {
        match degen::degen(&mut func) {
            Ok(info) => Some(info),
            Err(error) => {
                return Lowered::Refused {
                    reason: Refusal::NotDegenerated(error),
                    blockers,
                }
            }
        }
    } else {
        None
    };
    if let Err(error) = verify_func(&func) {
        return Lowered::Refused {
            reason: Refusal::Invalid(error),
            blockers,
        };
    }
    Lowered::Ok {
        func,
        tags: TagInfo::default(),
        degen,
        stale_blockers: blockers,
    }
}

/// Every unit of a program, lowered and tagged together.
pub struct Program {
    pub analysis: AnalysisStatus,
    entries: Vec<Entry>,
    index: HashMap<String, usize>,
    globals: GlobalTags,
    global_elems: GlobalElems,
    params: ParamTags,
    param_elems: ParamElems,
    param_tuples: ParamTupleElems,
    param_callees: ParamCallees,
    param_mutations: ParamMutations,
    returns: ReturnTags,
    return_elems: ReturnElems,
    /// What every instance attribute holds, joined by name over the whole
    /// program. Computed after the other fixpoints have settled, because a
    /// store's value is usually a call, a global, or a parameter -- and this
    /// exists to make `self.items` a set rather than `Top`.
    attrs: tags::AttrTags,
    origins: HashMap<String, Origins>,
    receivers: escape::Receivers,
    fresh: escape::Fresh,
    keeps_exceptions: bool,
}

#[derive(Default, Debug)]
pub struct AnalysisStatus {
    pub rounds: usize,
    pub converged: bool,
    pub unit_passes: usize,
    pub unit_caps: usize,
    pub per_unit: HashMap<String, (usize, bool)>,
}

impl Program {
    /// Lower every unit, then run the interprocedural tag fixpoint over what
    /// lowered and keep each unit's tags.
    ///
    /// `units` must already be pruned -- this is the program as it will be
    /// compiled, not as it was parsed.
    #[cfg(test)]
    pub fn lower(units: &[CodeUnit], symbols: &Symbols) -> Program {
        Program::lower_with(units, symbols, None)
    }

    /// The same, with a frontend's IR supplied for the units it already
    /// lowered.
    ///
    /// This is where the two frontends meet. A unit in `prelowered` skips the
    /// bytecode lowerer entirely -- there is no bytecode to read, its `Func`
    /// came from source -- and everything after this point (the tag fixpoint,
    /// escape, degen, the verifier) runs over it exactly as it runs over a
    /// lowered-from-bytecode one. The verifier is what makes that safe to say:
    /// a source `Func` that broke a rule codegen assumes would be refused here
    /// with `Invalid`, the same as a lowerer bug.
    #[cfg(test)]
    pub fn lower_with(
        units: &[CodeUnit],
        symbols: &Symbols,
        prelowered: Option<&HashMap<String, Func>>,
    ) -> Program {
        Self::lower_with_optimizations(units, symbols, prelowered, true)
    }
    pub fn lower_with_optimizations(
        units: &[CodeUnit], symbols: &Symbols, prelowered: Option<&HashMap<String, Func>>, optimizations: bool,
    ) -> Program {
        let construction_timer = crate::telemetry::Span::new("ir_construction");
        // Calls resolve against the bare name the bytecode carries at the call
        // site, which is what these two sets are keyed on -- not the qualified
        // names `Symbols` holds.
        let function_names = lower::function_names(units);
        let class_names = lower::class_names(units);

        let mut entries: Vec<Entry> = Vec::with_capacity(units.len());
        for unit in units {
            // Asked before the lowerer rather than read out of its refusal, so
            // that "not lowered" keeps meaning "the IR cannot do this yet". A
            // class body is only a recipe the compile loop reads at compile
            // time (`collect_classes`) and then never emits, on either path.
            if lower::is_class_body(unit) {
                entries.push(Entry {
                    name: unit.name.clone(),
                    module: unit.module.clone(),
                    lowered: Lowered::Skipped {
                        reason: "a class body, which neither path emits",
                    },
                });
                continue;
            }
            // A source-lowered unit has no instructions, so the blocker scan
            // -- which reads opcodes -- has nothing to say about it and would
            // report an empty set as agreement. Skip it rather than record a
            // vacuous answer; `scan_drift` is about the bytecode lowerer.
            if let Some(func) = prelowered.and_then(|funcs| funcs.get(&unit.name)) {
                entries.push(Entry {
                    name: unit.name.clone(),
                    module: unit.module.clone(),
                    lowered: lower_one(func.clone(), BTreeSet::new()),
                });
                continue;
            }
            let blockers = lower::blockers(unit, &function_names, &class_names);
            let lowered = match lower::lower_unit(unit, &function_names, &class_names, symbols) {
                Ok(func) => lower_one(func, blockers),
                Err(error) => Lowered::Refused {
                    reason: Refusal::NotLowered(error),
                    blockers,
                },
            };
            entries.push(Entry {
                name: unit.name.clone(),
                module: unit.module.clone(),
                lowered,
            });
        }

        for entry in &mut entries {
            if let Lowered::Ok { func, .. } = &mut entry.lowered {
                if symbols.has_tuple_classes() { expose_tuple_truthiness(func); }
                if optimizations { super::scalarize::run(func); }
                if let Err(error) = super::verify::verify_func(func) {
                    entry.lowered = Lowered::Refused { reason: Refusal::Invalid(error), blockers: BTreeSet::new() };
                }
            }
        }
        let index = entries
            .iter()
            .enumerate()
            .map(|(position, entry)| (entry.name.clone(), position))
            .collect();

        let mut program = Program {
            analysis: AnalysisStatus::default(),
            entries,
            index,
            globals: GlobalTags::new(),
            global_elems: GlobalElems::new(),
            params: ParamTags::new(),
            param_elems: ParamElems::new(),
            param_tuples: ParamTupleElems::new(),
            param_callees: ParamCallees::new(),
            param_mutations: ParamMutations::new(),
            returns: ReturnTags::new(),
            return_elems: ReturnElems::new(),
            attrs: tags::AttrTags::new(),
            origins: HashMap::new(),
            // Nothing summarised yet, and until something is, every method is
            // assumed to keep its receiver and to hand back something it
            // borrowed.
            receivers: escape::Receivers::Unknown,
            fresh: escape::Fresh::Unknown,
            // Until every unit's tags are in, the safe answer is that something
            // does -- it is only read after the loop below fills them in.
            keeps_exceptions: true,
        };

        drop(construction_timer);
        // A global's type is whatever any unit writes to it, and a parameter's
        // is whatever any caller passes -- both interprocedural, so both are
        // established over the whole lowered program before any unit's own tags
        // can be. Parameters build on globals rather than jointly, since an
        // argument is often a global load and the reverse -- a global assigned
        // from a parameter -- is rare enough to leave conservative.
        let lowered = program.lowered_pairs();
        // A first answer with no returns known, to seed the fixpoint below: the
        // parameter pass reads globals, so it needs *some* answer before the
        // first round, and a global assigned a constant -- which is most of
        // them -- is already settled by this one.
        let (globals, global_elems) =
            tags::infer_global_tags_with_symbols(&lowered, &ReturnTags::new(), symbols);
        program.globals = globals;
        program.global_elems = global_elems;
        let hidden = program.hidden_callees(units, symbols);
        // IR parameter counts include keyword-only locals; excess positional
        // arguments belong to *args, not to those named slots.
        let positional_counts: HashMap<String, usize> = units
            .iter()
            .map(|unit| (unit.name.clone(), unit.positional_count))
            .collect();
        // Which method names dispatch only to call sites this pass can see, so
        // a method's parameters can be inferred at all. Structural like
        // `hidden_callees`, so it is computed once outside the fixpoint.
        let closed = program.closed_methods(units, &lowered, symbols);
        // Which parameters a callee may change the contents of. Structural --
        // no tag is read to answer it -- so it is computed once here rather
        // than inside the fixpoint below, and every round of that fixpoint
        // reads the same answer.
        program.param_mutations = infer_param_mutations(&lowered, symbols);
        // Every instance attribute, seeded `Bottom`. The attribute join is in
        // the fixpoint below rather than after it, because it is one side of a
        // cycle the parameter pass is the other side of -- see `attr_seed`.
        //
        // Kept as the seed for *every* round rather than handing each round the
        // last one's answer: the attribute pass ascends from `Bottom` on its
        // own, and what a later round has that an earlier one did not is better
        // parameters, not a better starting point. Feeding it its own output
        // would shrink the set of names it may answer for, round on round, and
        // a name one round gave up on could never come back.
        let attr_names = tags::attr_seed(&lowered, symbols);
        program.attrs = attr_names.clone();
        // Parameters a call site passes a value whose tag never settles; see
        // `infer_param_tags`. Grows only, so the fixpoint still terminates.
        let mut forced_top: HashSet<(String, usize)> = HashSet::new();
        // Returns and parameters are mutually dependent and have to be solved
        // together, not in sequence. `def child_of(p, name): return p / name`
        // returns a path only once `p` is known to be one, and `p` is known only
        // from the call sites -- run either fixpoint first and it reads the
        // other's answer as `Top`, which is a ceiling neither comes back down
        // from. Alternating until neither moves costs two extra rounds on the
        // whole corpus and is what makes `child_of(root, "a").exists()` resolve.
        for _ in 0..(lowered.len().saturating_mul(4) + 16).min(4096) {
            program.analysis.rounds += 1;
            // Recomputed from scratch each round rather than joined onto the
            // last one. On the first round no parameter is known yet, so a
            // function returning `p / name` reads `Top` -- and `Top` is a
            // ceiling a join never comes back down from, which would freeze the
            // wrong answer for good. Rebuilding lets the better parameters this
            // round supplies produce a better result.
            let (returns, return_elems) = infer_return_tags(
                &lowered,
                &program.globals,
                &program.global_elems,
                &program.params,
                &program.param_elems,
                &program.param_tuples,
                &program.param_callees,
                &program.param_mutations,
                &hidden,
                &program.attrs,
                &closed,
                &ReturnTags::new(),
                &ReturnElems::new(),
                symbols,
            );
            let (params, param_elems, param_tuples, param_callees, unsettled) = infer_param_tags(
                &lowered,
                &positional_counts,
                &program.globals,
                &program.global_elems,
                &returns,
                &return_elems,
                &program.param_mutations,
                &hidden,
                &closed,
                &program.attrs,
                symbols,
                &forced_top,
            );
            // Globals are in the fixpoint for the same reason returns and
            // parameters are, and it took a closure in a module global to show
            // it: `c = make_counter()` is a store whose value is a *call*, so
            // the seeding round above -- which knows no return tags -- can only
            // join `Top` into `c`, and a `Top` callee is a call the emitter has
            // to dispatch at runtime rather than one it can prove is a closure.
            // Rebuilt from scratch each round, never joined, so the seeded
            // `Top` is discarded rather than frozen.
            let (globals, global_elems) =
                tags::infer_global_tags_with_symbols(&lowered, &returns, symbols);
            // What each instance attribute holds. In the fixpoint rather than
            // after it, because it is one side of a cycle the other passes are
            // the other side of: `square.move(self.color)` gives `move`'s
            // parameter the tag of the attribute `color`, and `self.color =
            // color` gives the attribute the tag of the parameter. Run once at
            // the end, each reads `Top` for the other and the pair settles on
            // nothing -- which is what every attribute of every class in an
            // object-shaped program was doing.
            //
            // Rebuilt from scratch each round like the globals, and seeded with
            // the previous round's answer, so a round can only narrow what an
            // all-`Top` first round claimed. That direction is what keeps it
            // sound: every round's input over-approximates, so every round's
            // output does.
            let attrs = tags::infer_attr_tags(
                &lowered,
                &globals,
                &global_elems,
                &params,
                &param_elems,
                &program.param_mutations,
                &returns,
                &return_elems,
                &attr_names,
                &closed,
                symbols,
            );
            // Settled only when no call site is still passing a value with no
            // tag. One that is, once everything else has stopped moving, will
            // never get one: its parameter is forced to `Top` and the rounds
            // go on, because what that parameter holds feeds back into returns,
            // attributes and other call sites.
            let fresh: Vec<(String, usize)> =
                unsettled.into_iter().filter(|key| !forced_top.contains(key)).collect();
            if returns == program.returns
                && params == program.params
                && param_elems == program.param_elems
                && param_tuples == program.param_tuples
                && param_callees == program.param_callees
                && return_elems == program.return_elems
                && globals == program.globals
                && global_elems == program.global_elems
                && attrs == program.attrs
            {
                if fresh.is_empty() {
                    program.analysis.converged = true;
                    break;
                }
                forced_top.extend(fresh);
            }
            program.returns = returns;
            program.return_elems = return_elems;
            program.params = params;
            program.param_elems = param_elems;
            program.param_tuples = param_tuples;
            program.param_callees = param_callees;
            program.globals = globals;
            program.global_elems = global_elems;
            program.attrs = attrs;
        }
        if !program.analysis.converged {
            // Unfinished interprocedural facts never license specialization.
            program.returns.clear(); program.return_elems.clear();
            program.params.clear(); program.param_elems.clear(); program.param_tuples.clear();
            program.param_callees.clear(); program.globals.clear(); program.global_elems.clear();
            program.attrs = tags::AttrTags::default();
        }
        // An attribute still `Bottom` is one every store to it gave up on, and a
        // parameter still `Bottom` is one no call site reaches. Both claim
        // nothing, and dropping them is what makes a reader see `Top`. Done
        // here rather than inside either pass because `Bottom` is the seed the
        // fixpoint ascends from -- see `attr_seed`.
        program.attrs.settle();
        program.params.retain(|_, tag| *tag != Tag::Bottom);

        // The per-unit pass again, this time kept. The parameter fixpoint ran it
        // once per round and discarded the results; the last round's answer is
        // exactly what a consumer wants, so it is computed once more here rather
        // than by every consumer separately.
        for position in 0..program.entries.len() {
            let module = program.entries[position].module.clone();
            let Lowered::Ok { func, .. } = &program.entries[position].lowered else {
                continue;
            };
            let mut inferred = tags::infer_tags_full_with_symbols(
                func,
                &module,
                &program.globals,
                &program.global_elems,
                &program.params,
                &program.param_elems,
                &program.param_tuples,
                &program.param_callees,
                &program.param_mutations,
                &program.returns,
                &program.return_elems,
                &program.attrs,
                &closed,
                symbols,
            );
            program.analysis.unit_passes += inferred.iterations;
            program.analysis.unit_caps += usize::from(!inferred.converged);
            program.analysis.per_unit.insert(func.name.clone(), (inferred.iterations, inferred.converged));
            inferred.finalize(func);
            if optimizations && program.analysis.converged && inferred.converged {
                let facts = super::dictionary::infer(func, &inferred);
                inferred.refine(facts);
            }
            if let Lowered::Ok { func, tags, .. } = &mut program.entries[position].lowered {
                // Which loops drive a generator is a fact about the iterable, so
                // it is only answerable now -- the lowerer sees one `FOR_ITER`
                // opcode for both shapes. The rewrite renames nothing, so the
                // tags just computed still describe the function afterwards.
                degen::drive(func, &inferred);
                *tags = inferred;
            }
            if let Lowered::Ok { func, .. } = &program.entries[position].lowered {
                if let Err(error) = super::verify::verify_func(func) {
                    program.entries[position].lowered = Lowered::Refused { reason: Refusal::Invalid(error), blockers: BTreeSet::new() };
                }
            }
        }

        // Which definition each use sees, per function. Last, because `degen`
        // and `drive` have both finished rewriting by now and this describes the
        // functions codegen will actually walk.
        let writable = sole_global_writers(units);
        for position in 0..program.entries.len() {
            let name = program.entries[position].name.clone();
            let Lowered::Ok { func, .. } = &program.entries[position].lowered else {
                continue;
            };
            program.origins.insert(name, origin::origins(func, &writable));
        }

        // The one interprocedural fact the escape analysis needs and cannot
        // work out from a single function: whether a method keeps the receiver
        // it was called on. After the tag loop, because the summary reads the
        // tags -- a method body's own allocations are judged by the same
        // lattice as everything else.
        program.receivers = escape::Receivers::KnownSafe(safe_receivers(&program, symbols));
        // After the receivers, and reading them: whether a constructed instance
        // may be given away depends on whether `__init__` kept it, which is a
        // receiver question. One direction only, so no fixpoint between them.
        program.fresh = fresh_returns(&program, symbols);
        // Whether any unit anywhere keeps an exception instance past the frame
        // that handles it. One `true` in the whole program disables the release
        // in every unit -- see `escape::keeps_exceptions` for why the question
        // has to be asked this way round.
        program.keeps_exceptions = program.entries.iter().any(|entry| match &entry.lowered {
            Lowered::Ok { func, tags, .. } => escape::keeps_exceptions(func, tags),
            // A unit that did not lower has no body to read, so the honest
            // answer about it is "might" -- unless it cannot raise or catch at
            // all, which nothing here can tell. Refusals are rare and the cost
            // is only the optimisation.
            Lowered::Refused { .. } => true,
            Lowered::Skipped { .. } => false,
        });

        program
    }

    /// `(module, func)` for every unit that lowered, which is what the
    /// whole-program passes join over.
    fn lowered_pairs(&self) -> Vec<(String, Func)> {
        self.entries
            .iter()
            .filter_map(|entry| match &entry.lowered {
                Lowered::Ok { func, .. } => Some((entry.module.clone(), func.clone())),
                Lowered::Refused { .. } | Lowered::Skipped { .. } => None,
            })
            .collect()
    }

    /// Functions a unit that did *not* lower even references by name.
    ///
    /// Parameter inference joins the argument tags at every *visible* call site.
    /// A unit that does not lower is invisible to it, so a function that unit
    /// calls has a caller whose arguments are never counted -- and seeding its
    /// parameters from the calls that *are* visible would specialise it on a
    /// type some hidden caller does not pass. So any function a non-lowering
    /// unit (a module body blocked by an unsupported opcode, a class body, a
    /// helper that itself refused) even references by name is marked here, and
    /// `infer_param_tags` leaves its parameters `Top`.
    fn hidden_callees(&self, units: &[CodeUnit], symbols: &Symbols) -> HashSet<String> {
        let mut hidden = HashSet::new();
        for unit in units {
            if matches!(self.get(&unit.name), Some(Lowered::Ok { .. })) {
                continue;
            }
            for instruction in &unit.instructions {
                // A callee is always loaded as a name -- pyib has no
                // first-class functions -- so these are the only opcodes that
                // can introduce a hidden call, and scanning them keeps a
                // constant string that happens to match a function name from
                // marking it.
                if !matches!(
                    instruction.opname.as_str(),
                    "LOAD_GLOBAL" | "LOAD_NAME" | "LOAD_DEREF"
                ) {
                    continue;
                }
                if let Some(name) = extract_name(instruction) {
                    let qualname = symbols.resolve(&unit.module, &name);
                    if symbols.is_static_callee(&qualname) {
                        hidden.insert(qualname);
                    }
                }
            }
        }
        hidden
    }

    /// Bare method names whose every call site this pass can see, mapped to the
    /// units that implement them.
    ///
    /// A method call names no callee -- that is what dispatch is -- so
    /// `infer_param_tags` had no rule for one, and every parameter of every
    /// method in the program stayed `Top`. That is what an object-shaped program
    /// costs: `self.pos = pos` stores a `Top`, so `AttrTags` reads `Top` for
    /// `pos`, so `a.pos != b.pos` compares two runtime tags through
    /// `pyib_deep_equal` and `self.ledges += 1` cannot be an integer add.
    ///
    /// The answer is keyed by the *name* rather than by a class, for the reason
    /// `AttrTags` and `Symbols::generator_methods` already are: `Tag::Object` is
    /// classless, so a receiver names no class, and the join over every
    /// implementation of the name is the only sound answer available. It is an
    /// over-approximation twice over -- a subclass inheriting the method is
    /// covered because the base's unit is in the list, and `xs.append(x)` on a
    /// list joins into a user class's `append` if the program has one -- and
    /// both directions only ever widen a parameter, which is the safe way to be
    /// wrong.
    ///
    /// Soundness is the visibility of the *callers*, and the rest of this
    /// function is the list of ways a caller hides:
    ///
    /// * a unit that did not lower, which can call anything it mentions -- the
    ///   same rule `hidden_callees` applies to a named function. A unit with no
    ///   instructions cannot be asked at all (the source frontend keeps none),
    ///   and one of those closes nothing.
    /// * a dunder, which the *runtime* calls: `__eq__` from a dict probe,
    ///   `__repr__` from the printer. Those callers are not in any IR.
    ///   `__init__` is the exception -- nothing in the runtime constructs -- and
    ///   it has a call site of its own in `Construct`.
    /// * a name read as a value rather than called (`GetAttr`), reached through
    ///   `super()`, or handed a star call: three callers with no argument list.
    /// * a class carried as a value (`ClassRef`), or an exception built
    ///   (`MakeExc`), either of which reaches an `__init__` through a path with
    ///   no argument list here.
    /// * a generator method, which is built rather than called.
    fn closed_methods(
        &self,
        units: &[CodeUnit],
        lowered: &[(String, Func)],
        symbols: &Symbols,
    ) -> HashMap<String, Vec<String>> {
        let mut hidden: HashSet<String> = HashSet::new();
        for unit in units {
            if matches!(self.get(&unit.name), Some(Lowered::Ok { .. })) {
                continue;
            }
            if unit.instructions.is_empty() {
                return HashMap::new();
            }
            for instruction in &unit.instructions {
                // The opcodes that *read* a name. A class body stores its own
                // methods with `STORE_NAME`, so counting a store would refuse
                // every method in the program -- a class body is exactly the
                // kind of unit that does not lower.
                if !matches!(
                    instruction.opname.as_str(),
                    "LOAD_GLOBAL"
                        | "LOAD_NAME"
                        | "LOAD_DEREF"
                        | "LOAD_ATTR"
                        | "LOAD_METHOD"
                        | "LOAD_SUPER_ATTR"
                ) {
                    continue;
                }
                if let Some(name) = extract_name(instruction) {
                    hidden.insert(name);
                }
            }
        }

        // Whether any exception the program raises could run an `__init__` this
        // pass cannot see the arguments of. `MakeExc`'s class is a value rather
        // than a name, so which class it builds is not answerable here -- but
        // if no *exception* class in the program defines an `__init__` at all,
        // no `MakeExc` can reach one, and raising is not a caller.
        let exception_init = lowered.iter().any(|(_, func)| {
            let Some((module, scope)) = func.name.split_once(':') else {
                return false;
            };
            let Some(owner) = scope.strip_suffix(".__init__") else {
                return false;
            };
            symbols.is_exception_class(module, owner)
        });
        let mut builds_exception = false;
        for (_, func) in lowered {
            for block in &func.blocks {
                for inst in &block.insts {
                    match inst {
                        Inst::GetAttr { name, .. } | Inst::CallSuper { name, .. } => {
                            hidden.insert(name.clone());
                        }
                        // A synthetic descriptor call may fall back to storing
                        // a plain field on an unrelated class. Its real setter
                        // implementations alone cannot summarize that escape.
                        Inst::CallMethod { name, .. } if name.starts_with("$pyib$set$") || name.starts_with("$pyib$del$") => {
                            hidden.insert(name.clone());
                        }
                        Inst::ClassRef { .. } => {
                            hidden.insert("__init__".to_owned());
                            hidden.insert("__new__".to_owned());
                        }
                        Inst::InitSubclass { .. } => {
                            hidden.insert("__init_subclass__".to_owned());
                        }
                        Inst::MakeExc { .. } => builds_exception = true,
                        Inst::CallStar { callee: StarCallee::Static(callee), .. } => {
                            if let Some(method) = method_name_of(callee, symbols) {
                                hidden.insert(method);
                            }
                        }
                        _ => {}
                    }
                }
            }
        }

        if builds_exception && exception_init {
            hidden.insert("__init__".to_owned());
        }

        let mut methods: HashMap<String, Vec<String>> = HashMap::new();
        for (_, func) in lowered {
            let Some(method) = method_name_of(&func.name, symbols) else {
                continue;
            };
            if symbols.is_opaque_method(&method) { continue; }
            if method.starts_with("__") && method.ends_with("__") && method != "__init__" {
                continue;
            }
            if symbols.is_generator_method(&method) {
                continue;
            }
            // `@staticmethod` binds nothing and `@classmethod` binds the
            // receiver's class, so neither one's parameter 0 is the receiver --
            // which is the rule the join below applies. `Ticket.build`'s `cls`
            // read `Object` and the `cls("plain")` inside it stopped being a
            // construction; `tests/cases/inheritance.py` is the program that says so.
            if symbols.is_unbound_method(&method) {
                continue;
            }
            methods.entry(method).or_default().push(func.name.clone());
        }
        methods.retain(|name, _| !hidden.contains(name));
        methods
    }

    fn get(&self, unit: &str) -> Option<&Lowered> {
        self.index.get(unit).map(|position| &self.entries[*position].lowered)
    }

    /// The IR for `unit`, or `None` if it refused.
    pub fn func(&self, unit: &str) -> Option<&Func> {
        match self.get(unit)? {
            Lowered::Ok { func, .. } => Some(func),
            Lowered::Refused { .. } | Lowered::Skipped { .. } => None,
        }
    }

    /// Where `unit` does integer arithmetic that can leave the exactly
    /// representable range, by source-or-bytecode offset.
    ///
    /// This is the 2^53 check's input, and it lives here because the check has
    /// to be the same on both frontends. It used to come from
    /// `specialize::analyze`, an abstract interpretation over opcodes -- so a
    /// unit lowered from source, which has no opcodes, got an empty set and its
    /// arithmetic silently wrapped instead of trapping. The same fact is
    /// already in the tag lattice, which is the whole reason the lattice
    /// exists.
    ///
    /// Deliberately the same rule the bytecode analysis applied, not a better
    /// one: both operands provably `Int`, and an operator that can carry two
    /// in-range integers out of range. `//`, `%` and `/` cannot -- the first two
    /// shrink a magnitude and the third is true division, whose result is a
    /// float in Python and so exactly what the double already holds. `**` is
    /// left out because the old rule left it out; adding it would be a new trap
    /// on the bytecode path and belongs in its own change with its own
    /// measurement.
    pub fn integer_ops(&self, unit: &str) -> HashSet<usize> {
        let (Some(func), Some(tags)) = (self.func(unit), self.tags(unit)) else {
            return HashSet::new();
        };
        func.blocks
            .iter()
            .flat_map(|block| block.insts.iter())
            .filter_map(|inst| match inst {
                Inst::Bin {
                    op: BinOp::Add | BinOp::Sub | BinOp::Mul,
                    lhs,
                    rhs,
                    offset,
                    ..
                } if tags.tag(*lhs) == Tag::Int && tags.tag(*rhs) == Tag::Int => Some(*offset),
                _ => None,
            })
            .collect()
    }

    /// `unit`'s tags, seeded with the whole-program view of its module's globals
    /// and its own parameters.
    ///
    /// A lookup, not a computation: every consumer sees the same answer because
    /// there is only one.
    pub fn tags(&self, unit: &str) -> Option<&TagInfo> {
        match self.get(unit)? {
            Lowered::Ok { tags, .. } => Some(tags),
            Lowered::Refused { .. } | Lowered::Skipped { .. } => None,
        }
    }

    /// Every module-level binding's tag, joined over every store in the whole
    /// program -- keyed `(module, bare name)`, exactly as `infer_global_tags`
    /// built it.
    ///
    /// A consumer wanting one global's tag reads it here rather than from a
    /// unit's `TagInfo`: a `TagInfo` only carries the loads *that unit* makes,
    /// and the question "is this name always a complex" is about the stores,
    /// which live in whatever unit assigns it. Codegen asks it to decide a
    /// global's *representation* (see `complex_globals` in `entry.rs`), and a
    /// representation has to be the same at every load and store in the
    /// program, so it can only come from the whole-program answer.
    pub fn global_tags(&self) -> &GlobalTags {
        &self.globals
    }

    /// What `unit` returns, joined over every `Return` in it -- `None` when it
    /// returns nowhere the pass could see. The i64 subset reads this to choose
    /// a variant's return type (`i1` when the join is `Bool`).
    pub fn returns(&self, unit: &str) -> Option<Tag> {
        self.returns.get(unit).copied()
    }

    /// Which definition each of `unit`'s uses sees.
    ///
    /// Empty rather than absent for a unit that refused, so a consumer asking
    /// about one gets the conservative answer instead of having to check twice.
    pub fn origins(&self, unit: &str) -> Option<&Origins> {
        self.origins.get(unit)
    }

    /// `unit`'s resume points and iterator slots, if it is a generator that
    /// `degen` rewrote.
    pub fn degen(&self, unit: &str) -> Option<&Degen> {
        match self.get(unit)? {
            Lowered::Ok { degen, .. } => degen.as_ref(),
            Lowered::Refused { .. } | Lowered::Skipped { .. } => None,
        }
    }

    /// Which methods provably do not keep the receiver they were called on.
    ///
    /// What the escape analysis consults before it lets an instance die with
    /// the frame that built it. Everything not named is assumed to keep it.
    pub fn receivers(&self) -> &escape::Receivers {
        &self.receivers
    }

    /// Whether any unit puts an exception instance somewhere that outlives the
    /// frame that handles it.
    ///
    /// The whole-program half of DESIGN.md#memory's first open leak: a handler may only
    /// release what it caught if *nothing* anywhere kept a name for it, because
    /// the frame that raised it is usually not the frame that catches it. See
    /// `escape::keeps_exceptions`.
    pub fn keeps_exceptions(&self) -> bool {
        self.keeps_exceptions
    }

    /// Which methods provably hand back an allocation the caller may own.
    ///
    /// What lets a call result be reclaimed at all — without it, `p = f()` in a
    /// loop is a value no region on either side of the call will take.
    pub fn fresh(&self) -> &escape::Fresh {
        &self.fresh
    }

    /// Every unit and its outcome, in the order the units arrived.
    pub fn units(&self) -> impl Iterator<Item = (&str, &Lowered)> {
        self.entries
            .iter()
            .map(|entry| (entry.name.as_str(), &entry.lowered))
    }

    /// Rewrite bound builtin container/string method reads (`frozenset(xs).__contains__`,
    /// `h.append`, `scores.get`, ...) into closures over tiny synthetic thunks.
    /// Returns the descriptors of newly added thunk units so `entry.rs` can declare
    /// and emit them alongside user functions.
    pub fn rewrite_bound_builtin_methods(&mut self) -> Vec<BoundBuiltinMethod> {
        let mut needed: std::collections::BTreeMap<(String, String), BoundBuiltinMethod> =
            std::collections::BTreeMap::new();
        for entry in &mut self.entries {
            let Lowered::Ok { func, tags, .. } = &mut entry.lowered else {
                continue;
            };
            let mut refined: HashMap<super::types::ValueId, Tag> = HashMap::new();
            for block_idx in 0..func.blocks.len() {
                let mut rewritten = Vec::with_capacity(func.blocks[block_idx].insts.len());
                let old_insts = std::mem::take(&mut func.blocks[block_idx].insts);
                for inst in old_insts {
                    if let Inst::GetAttr { dst, obj, ref name } = inst {
                        let recv_tag = tags.tag(obj);
                        if let Some((arity, default_none)) = bound_builtin_method_arity(recv_tag, name) {
                            let tag_label = format!("{recv_tag:?}");
                            let qualname = format!("$bound:{tag_label}:{name}");
                            needed.entry((tag_label, name.clone())).or_insert_with(|| {
                                BoundBuiltinMethod {
                                    qualname: qualname.clone(),
                                    receiver_tag: recv_tag,
                                    method_name: name.clone(),
                                    arity,
                                    default_none,
                                }
                            });
                            let cells = func.new_value();
                            rewritten.push(Inst::BuildSeq {
                                dst: cells,
                                items: vec![obj],
                                tuple: true,
                            });
                            rewritten.push(Inst::MakeClosure {
                                dst,
                                func: qualname,
                                cells,
                            });
                            refined.insert(cells, Tag::Tuple);
                            refined.insert(dst, Tag::Closure);
                            continue;
                        }
                    }
                    rewritten.push(inst);
                }
                func.blocks[block_idx].insts = rewritten;
            }
            if !refined.is_empty() {
                tags.refine(refined);
            }
        }
        let specs: Vec<BoundBuiltinMethod> = needed.into_values().collect();
        for spec in &specs {
            let mut func = Func::new(spec.qualname.clone());
            func.param_count = spec.arity;
            for i in 0..spec.arity {
                func.locals.push(format!("a{i}"));
            }
            let entry_block = func.new_block(0);
            let closure = func.new_value();
            let one = func.new_value();
            let recv = func.new_value();
            let mut insts = vec![
                Inst::BindClosure { dst: closure },
                Inst::Const { dst: one, value: super::types::Const::Int(1) },
                Inst::Subscript { dst: recv, container: closure, index: one },
            ];
            let mut call_args = Vec::with_capacity(spec.arity);
            for i in 0..spec.arity {
                let v = func.new_value();
                insts.push(Inst::LoadLocal { dst: v, local: super::types::LocalId(i as u32) });
                call_args.push(v);
            }
            let result = func.new_value();
            insts.push(Inst::CallMethod {
                dst: result,
                obj: recv,
                name: spec.method_name.clone(),
                args: call_args.clone(),
                kwnames: Vec::new(),
                generator: false,
            });
            func.block_mut(entry_block).insts = insts;
            func.block_mut(entry_block).term = super::types::Terminator::Return(result);

            let mut tags = TagInfo::default();
            let mut facts = HashMap::new();
            facts.insert(closure, Tag::Tuple);
            facts.insert(one, Tag::Int);
            facts.insert(recv, spec.receiver_tag);
            for v in call_args {
                facts.insert(v, Tag::Top);
            }
            facts.insert(result, Tag::Top);
            tags.refine(facts);
            self.index.insert(spec.qualname.clone(), self.entries.len());
            self.entries.push(Entry {
                name: spec.qualname.clone(),
                module: "$bound".to_owned(),
                lowered: Lowered::Ok {
                    func,
                    tags,
                    degen: None,
                    stale_blockers: BTreeSet::new(),
                },
            });
        }
        specs
    }

    /// Rewrite bound instance method reads (`repr = aRepr.repr`, `cb = obj.step`)
    /// into `TAG_CLOSURE` values over synthetic thunks when the receiver is
    /// statically known to be `Tag::Object` and `name` unambiguously names an
    /// instance method (not a slot, property, class constant, or class/static
    /// method) with a single arity across defining classes.
    pub fn rewrite_bound_object_methods(
        &mut self,
        methods: &HashMap<String, (usize, Option<String>)>,
        emit_all: bool,
    ) -> Vec<BoundBuiltinMethod> {
        if methods.is_empty() {
            return Vec::new();
        }
        let mut needed: std::collections::BTreeMap<String, BoundBuiltinMethod> =
            std::collections::BTreeMap::new();
        if emit_all {
            for (name, &(arity, _)) in methods {
                let qualname = format!("$bound:Object:{name}");
                needed.insert(name.clone(), BoundBuiltinMethod {
                    qualname,
                    receiver_tag: Tag::Object,
                    method_name: name.clone(),
                    arity,
                    default_none: false,
                });
            }
        }
        for entry in &mut self.entries {
            let Lowered::Ok { func, tags, .. } = &mut entry.lowered else {
                continue;
            };
            let mut refined: HashMap<super::types::ValueId, Tag> = HashMap::new();
            for block_idx in 0..func.blocks.len() {
                let mut rewritten = Vec::with_capacity(func.blocks[block_idx].insts.len());
                let old_insts = std::mem::take(&mut func.blocks[block_idx].insts);
                for inst in old_insts {
                    if let Inst::GetAttr { dst, obj, ref name } = inst {
                        if tags.tag(obj) == Tag::Object {
                            if let Some(&(arity, _)) = methods.get(name) {
                                let qualname = format!("$bound:Object:{name}");
                                needed.entry(name.clone()).or_insert_with(|| BoundBuiltinMethod {
                                    qualname: qualname.clone(),
                                    receiver_tag: Tag::Object,
                                    method_name: name.clone(),
                                    arity,
                                    default_none: false,
                                });
                                let cells = func.new_value();
                                rewritten.push(Inst::BuildSeq {
                                    dst: cells,
                                    items: vec![obj],
                                    tuple: true,
                                });
                                rewritten.push(Inst::MakeClosure {
                                    dst,
                                    func: qualname,
                                    cells,
                                });
                                refined.insert(cells, Tag::Tuple);
                                refined.insert(dst, Tag::Closure);
                                continue;
                            }
                        }
                    }
                    rewritten.push(inst);
                }
                func.blocks[block_idx].insts = rewritten;
            }
            if !refined.is_empty() {
                tags.refine(refined);
            }
        }
        let specs: Vec<BoundBuiltinMethod> = needed.into_values().collect();
        for spec in &specs {
            let mut func = Func::new(spec.qualname.clone());
            func.param_count = spec.arity;
            for i in 0..spec.arity {
                func.locals.push(format!("a{i}"));
            }
            let entry_block = func.new_block(0);
            let closure = func.new_value();
            let one = func.new_value();
            let recv = func.new_value();
            let mut insts = vec![
                Inst::BindClosure { dst: closure },
                Inst::Const { dst: one, value: super::types::Const::Int(1) },
                Inst::Subscript { dst: recv, container: closure, index: one },
            ];
            let mut call_args = Vec::with_capacity(spec.arity);
            for i in 0..spec.arity {
                let v = func.new_value();
                insts.push(Inst::LoadLocal { dst: v, local: super::types::LocalId(i as u32) });
                call_args.push(v);
            }
            let result = func.new_value();
            insts.push(Inst::CallMethod {
                dst: result,
                obj: recv,
                name: spec.method_name.clone(),
                args: call_args.clone(),
                kwnames: Vec::new(),
                generator: false,
            });
            func.block_mut(entry_block).insts = insts;
            func.block_mut(entry_block).term = super::types::Terminator::Return(result);

            let mut tags = TagInfo::default();
            let mut facts = HashMap::new();
            facts.insert(closure, Tag::Tuple);
            facts.insert(one, Tag::Int);
            facts.insert(recv, Tag::Object);
            for v in call_args {
                facts.insert(v, Tag::Top);
            }
            facts.insert(result, Tag::Top);
            tags.refine(facts);
            self.index.insert(spec.qualname.clone(), self.entries.len());
            self.entries.push(Entry {
                name: spec.qualname.clone(),
                module: "$bound".to_owned(),
                lowered: Lowered::Ok {
                    func,
                    tags,
                    degen: None,
                    stale_blockers: BTreeSet::new(),
                },
            });
        }
        specs
    }

    /// Why each unit that is not in the IR is not in it.
    ///
    /// Skipped units are not among them: nothing is generated for one on either
    /// path, so it is not work the IR path is missing.
    pub fn refusals(&self) -> impl Iterator<Item = (&str, &Refusal)> {
        self.entries.iter().filter_map(|entry| match &entry.lowered {
            Lowered::Refused { reason, .. } => Some((entry.name.as_str(), reason)),
            Lowered::Ok { .. } | Lowered::Skipped { .. } => None,
        })
    }

    pub fn lowered_count(&self) -> usize {
        self.entries
            .iter()
            .filter(|entry| matches!(entry.lowered, Lowered::Ok { .. }))
            .count()
    }

    /// Units either path would actually emit -- the denominator that means
    /// something. Counting the skipped ones made coverage look like 369/431
    /// when the units in question have no code to generate at all.
    pub fn emittable_count(&self) -> usize {
        self.entries
            .iter()
            .filter(|entry| !matches!(entry.lowered, Lowered::Skipped { .. }))
            .count()
    }

    /// Units the blocker scan and the lowerer disagree about.
    ///
    /// `blockers` is a hand-maintained duplicate of what `lower_inst` accepts,
    /// kept because it answers a question the lowerer cannot ("every reason, not
    /// the first"). A unit that lowers while the scan claims a blocker means the
    /// two have drifted. This is the check -- empty in a healthy program, and
    /// assertable rather than only printable.
    ///
    /// `allow(dead_code)`: the binary reports drift per unit inside the
    /// `PYIB_EMIT_IR` report, where a reader sees it beside the unit it is about.
    /// This is the whole-program form, and it exists so a test can assert on it,
    /// which is the point -- the check used to be a printed comment.
    #[allow(dead_code)]
    pub fn scan_drift(&self) -> impl Iterator<Item = (&str, &BTreeSet<String>)> {
        self.entries.iter().filter_map(|entry| match &entry.lowered {
            Lowered::Ok { stale_blockers, .. } if !stale_blockers.is_empty() => {
                Some((entry.name.as_str(), stale_blockers))
            }
            _ => None,
        })
    }
}

/// Module-level names exactly one instruction in the whole program writes.
///
/// The licence for reading a definition back out of a global. One store site
/// means the value a load sees is the one that store put there or nothing at all
/// -- a program that reads before writing is already broken -- while two mean a
/// load has to know which ran, which is an order this compiler does not model.
///
/// Counted over the *bytecode* rather than over the lowered functions, because a
/// unit that refused to lower still runs and still stores; counting only what
/// lowered would call a name sole-written on the strength of not being able to
/// see its other writer. Names are compared bare (`m:LIMIT` as `LIMIT`), which
/// can only overcount -- see `origin::bare_name`.
fn sole_global_writers(units: &[CodeUnit]) -> HashSet<String> {
    let mut counts: HashMap<String, usize> = HashMap::new();
    for unit in units {
        for instruction in &unit.instructions {
            // `STORE_FAST` is a function local, which no other unit can reach,
            // and the pass tracks those from the instructions themselves.
            if !matches!(instruction.opname.as_str(), "STORE_NAME" | "STORE_GLOBAL") {
                continue;
            }
            if let Some(name) = extract_name(instruction) {
                *counts.entry(origin::bare_name(&name).to_owned()).or_insert(0) += 1;
            }
        }
    }
    counts
        .into_iter()
        .filter(|(_, count)| *count == 1)
        .map(|(name, _)| name)
        .collect()
}

/// Join the argument tags at every visible static call site, to fixpoint.
///
/// Seeded `Bottom`, not `Top`. `Top` is the safe default everywhere else ("could
/// be anything") but wrong here: a chain `a -> b -> c` would, on the first round
/// before `b`'s parameter was seeded, read it as `Top` and pass `Top` on to `c`,
/// and since the join only ever widens *up*, `Top` is a ceiling nothing comes
/// back down from. Starting at `Bottom` lets a real tag propagate hop by hop.
/// The `Bottom` entries -- parameters no static call reaches -- are stripped at
/// the end, so codegen sees them missing and falls back to `Top` as before.
/// What each function returns, joined over every `Return` in it.
///
/// The fourth whole-program fact, and the one the emitter has an *unsound*
/// version of: `function_return_tags` is optimistic, which is why the emitter
/// demoted it to a hint and why decoding a NaN-boxed value with it failed eight
/// programs. This one is a join -- a function returning a string on one path and
/// a number on another is `Top`, and a function whose returns are not all
/// visible never gets an entry at all.
///
/// Three kinds of terminator are deliberately not joined in:
///
/// * `Propagate` leaves with an exception in flight, and the caller's
///   propagation check redirects before it reads the value. The packed `None`
///   it returns is never observed, so counting it would make almost every
///   function `Top` for a path nothing takes.
/// * `Yield` belongs to a generator, whose call site is `MakeGenerator` rather
///   than `CallStatic` -- it is tagged `Generator` where it is built.
/// * `Trap` does not return.

/// Which parameters a function may change the contents of.
///
/// The summary `changed_arguments` reads, and the reason it exists: without it,
/// handing a list to any function is the end of knowing what it holds, so
/// `names = build(); aggregate(names); parse(names)` loses the element type at
/// the first call and `parse` sees an unknown list. `aggregate` only ever
/// subscripts it.
///
/// A parameter is *in* the set -- may be changed -- unless every one of these
/// is true of it, which is the same list `globals_with_unnamed_mutations`
/// checks for a module binding, one scope down:
///
/// * no method is called on it but one that provably cannot introduce a new
///   element -- a sort permutes, a pop removes;
/// * nothing is assigned into it by index or slice;
/// * it is not stored anywhere, which would alias it under another name;
/// * it is not returned, which hands it to a caller that may do any of this;
/// * it is not passed on to a call this cannot resolve, or to a position of a
///   resolvable one that is itself in the set.
///
/// The last clause is why this is a fixpoint. It only ever *adds*, so it
/// settles, and it starts empty -- which is the optimistic direction and is
/// only sound because a round that discovers a mutation adds every caller that
/// passes a parameter into it.
fn infer_param_mutations(lowered: &[(String, Func)], symbols: &Symbols) -> ParamMutations {
    let mut progress = crate::telemetry::Analysis::new("parameter_mutations");
    const MAX_PASSES: usize = 64;
    let mut mutating = ParamMutations::new();
    for _ in 0..MAX_PASSES.max(lowered.len().saturating_mul(4)) {
        progress.step();
        let mut changed = false;
        for (module, func) in lowered {
            if func.param_count == 0 {
                continue;
            }
            // Which value is a load of which parameter. A parameter reassigned
            // inside the body makes a later load name something else, and
            // treating that as the parameter is the conservative direction.
            let mut param_of: HashMap<super::types::ValueId, usize> = HashMap::new();
            for block in &func.blocks {
                for inst in &block.insts {
                    if let Inst::LoadLocal { dst, local } = inst {
                        if (local.0 as usize) < func.param_count {
                            param_of.insert(*dst, local.0 as usize);
                        }
                    }
                }
            }
            if param_of.is_empty() {
                continue;
            }
            let mark = |value: &super::types::ValueId,
                            mutating: &mut ParamMutations,
                            changed: &mut bool| {
                if let Some(index) = param_of.get(value).copied() {
                    if mutating.insert((func.name.clone(), index)) {
                        *changed = true;
                    }
                }
            };
            for block in &func.blocks {
                for inst in &block.insts {
                    match inst {
                        Inst::CallMethod { obj, name, .. } => match name.as_str() {
                            "sort" | "reverse" | "pop" | "remove" | "clear" | "index"
                            | "count" | "copy" | "keys" | "values" | "items" | "get" => {}
                            _ => mark(obj, &mut mutating, &mut changed),
                        },
                        Inst::SetSubscript { container, .. }
                        | Inst::SetSlice { container, .. } => {
                            mark(container, &mut mutating, &mut changed)
                        }
                        Inst::ListAppend { list, .. } | Inst::ListExtend { list, .. } => {
                            mark(list, &mut mutating, &mut changed)
                        }
                        // Storing it gives it a second name, and this does not
                        // follow names.
                        Inst::StoreGlobal { val, .. } | Inst::StoreLocal { val, .. } => {
                            mark(val, &mut mutating, &mut changed)
                        }
                        _ => {}
                    }
                    // Passed on: to a position of a named function that is
                    // itself in the set, or to any target with no summary.
                    for argument in tags::changed_arguments(inst, module, &mutating, symbols) {
                        mark(&argument, &mut mutating, &mut changed);
                    }
                }
                if let Terminator::Return(value) = &block.term {
                    mark(value, &mut mutating, &mut changed);
                }
            }
        }
        if !changed {
            progress.settled();
            return mutating;
        }
    }
    // Missing mutations must never be read as a proof of purity.
    lowered.iter().flat_map(|(_, f)| (0..f.param_count).map(|i| (f.name.clone(), i))).collect()
}

fn infer_return_tags(
    lowered: &[(String, Func)],
    globals: &GlobalTags,
    global_elems: &GlobalElems,
    params: &ParamTags,
    param_elems: &ParamElems,
    param_tuples: &ParamTupleElems,
    param_callees: &ParamCallees,
    param_mutations: &ParamMutations,
    hidden_callees: &HashSet<String>,
    attrs: &tags::AttrTags,
    methods: &tags::MethodTargets,
    seed: &ReturnTags,
    seed_elems: &ReturnElems,
    symbols: &Symbols,
) -> (ReturnTags, ReturnElems) {
    const MAX_PASSES: usize = 64;
    let mut returns = seed.clone();
    // The element type of a returned sequence, joined the same way and over the
    // same terminators. Absent rather than `Bottom` when the returns disagree:
    // a missing entry is "unknown", which is what every consumer already
    // handled, so a function returning a list of strings on one path and a list
    // of numbers on another simply drops out.
    let mut return_elems = seed_elems.clone();
    let mut elem_seen: HashMap<String, Option<Tag>> = HashMap::new();
    // Seeded `Bottom` for the same reason parameters are: a missing entry reads
    // `Top`, and a function returning the result of another would be joined at
    // the ceiling on the first round, before that other one was inferred.
    // A generator is skipped outright -- nothing calls it with `CallStatic`.
    for (_, func) in lowered {
        if func.is_generator {
            continue;
        }
        if returns.contains_key(&func.name) {
            continue;
        }
        let start = if hidden_callees.contains(&func.name) {
            Tag::Top
        } else {
            Tag::Bottom
        };
        returns.insert(func.name.clone(), start);
    }
    let mut progress = crate::telemetry::Analysis::new("return_tags");
    for _ in 0..MAX_PASSES.max(lowered.len().saturating_mul(4)) {
        progress.step();
        let mut changed = false;
        for (module, func) in lowered {
            if func.is_generator {
                continue;
            }
            let tags = tags::infer_tags_full_with_symbols(
                func,
                module,
                globals,
                global_elems,
                params,
                param_elems,
                param_tuples,
                param_callees,
                param_mutations,
                &returns,
                &return_elems,
                attrs,
                methods,
                symbols,
            );
            for block in &func.blocks {
                let Terminator::Return(value) = &block.term else {
                    continue;
                };
                let tag = tags.tag(*value);
                if tag == Tag::Bottom {
                    continue;
                }
                let existing = returns.get(&func.name).copied().unwrap_or(Tag::Bottom);
                let joined = existing.join(tag);
                if joined != existing {
                    returns.insert(func.name.clone(), joined);
                    changed = true;
                }
                // One `Return` claiming an element type is not enough: another
                // may return a sequence of something else, or nothing the pass
                // can name. `None` in `elem_seen` is "these returns disagree",
                // and it is sticky.
                let element = tags.element_of(*value);
                let seen = elem_seen.entry(func.name.clone()).or_insert(element);
                if *seen != element {
                    *seen = None;
                }
            }
        }
        if !changed {
            progress.settled();
            break;
        }
    }
    if !progress.converged() { return (ReturnTags::new(), ReturnElems::new()); }
    // A function still `Bottom` returns from nowhere the pass could see -- every
    // path propagates, or the returns were all unreachable. `Top` is what a
    // missing entry means, and it is what such a function has to be.
    returns.retain(|_, tag| *tag != Tag::Bottom);
    for (name, element) in elem_seen {
        match element {
            Some(tag) if tag != Tag::Bottom && returns.contains_key(&name) => {
                return_elems.insert(name, tag);
            }
            _ => {
                return_elems.remove(&name);
            }
        }
    }
    (returns, return_elems)
}

/// The function names whose every reference this pass can follow.
///
/// Contributing an *indirect* call site to a callee's parameter tags is only
/// sound when every one of that callee's call sites is visible. `params` joins
/// over the sites it sees and narrows a parameter to their agreement, so a site
/// it never visits is not a missed optimisation -- it is a parameter claimed to
/// hold something it does not.
///
/// A reference the pass can follow is one that goes straight into a position
/// this fixpoint reads: an argument of a `CallStatic`, or the callee of a
/// `CallValue`. Everything else disqualifies the name -- stored to a global or
/// a local, put in a list, returned, handed to a builtin, carried across an
/// edge. A local round trip (`f = work` then `f()`) is deliberately out even
/// though the tag pass could follow it: the census is a use scan, and adding
/// dataflow to it to buy that shape can come with a benchmark that wants it.
///
/// A function a non-lowering unit can reach is out for the same reason, which
/// is what `hidden` carries in.
// With `static_only`, even forwarding a function as a call argument excludes
// it. Target-identity proofs cannot assume the indirect-call census is complete:
// a forwarded parameter can escape again inside another function.
fn followable_functions(
    lowered: &[(String, Func)],
    hidden: &HashSet<String>,
    static_only: bool,
) -> HashSet<String> {
    // Every value that names a function, and which function it names. The two
    // instructions are kept apart because their *binding* store is treated
    // differently below.
    let mut named: Vec<HashMap<ValueId, (String, bool)>> = Vec::with_capacity(lowered.len());
    let mut all: HashSet<String> = HashSet::new();
    // Every module global anything reads back. A `def` binds its name as a
    // global, and that binding is not an escape by itself -- but a `LoadGlobal`
    // of it is a function value arriving somewhere this scan cannot follow, so
    // the name is out as soon as one exists.
    let mut loaded: HashSet<(String, String)> = HashSet::new();
    for (module, func) in lowered {
        let mut here = HashMap::new();
        for block in &func.blocks {
            for inst in &block.insts {
                match inst {
                    Inst::FunctionRef { dst, func: name } => {
                        all.insert(name.clone());
                        here.insert(*dst, (name.clone(), false));
                    }
                    Inst::MakeFunction { dst, func: name, .. } => {
                        all.insert(name.clone());
                        here.insert(*dst, (name.clone(), true));
                    }
                    Inst::LoadGlobal { name, .. } => {
                        loaded.insert((module.clone(), name.clone()));
                    }
                    _ => {}
                }
            }
        }
        named.push(here);
    }

    let mut escaped: HashSet<String> = hidden.clone();
    for ((_, func), here) in lowered.iter().zip(&named) {
        if here.is_empty() {
            continue;
        }
        for block in &func.blocks {
            for inst in &block.insts {
                // The two positions the fixpoint reads, plus the store a `def`
                // makes of its own name. Everything else an instruction touches
                // is a use this scan cannot follow.
                let allowed: &[ValueId] = match inst {
                    Inst::CallStatic { args, .. } if !static_only => args,
                    Inst::CallValue { callee, .. } if !static_only => std::slice::from_ref(callee),
                    // `def f` lowers to `MakeFunction` then `store global f`.
                    // That store is the binding rather than a value going
                    // somewhere -- and it is only harmless because a
                    // `LoadGlobal` of the same name takes the name out below.
                    Inst::StoreGlobal { name, val } => {
                        match here.get(val) {
                            Some((qualname, true)) if binding_of(qualname) == name => {
                                std::slice::from_ref(val)
                            }
                            _ => &[],
                        }
                    }
                    _ => &[],
                };
                for used in inst.used_values() {
                    if allowed.contains(&used) {
                        continue;
                    }
                    if let Some((name, _)) = here.get(&used) {
                        escaped.insert(name.clone());
                    }
                }
            }
            // A value crossing an edge is parked somewhere this scan does not
            // follow, and a returned one leaves the unit entirely.
            let mut leaving: Vec<ValueId> = block.term.used_values();
            for (_, args) in block.term.edges() {
                leaving.extend(args.iter().copied());
            }
            if let Some(handler) = &block.handler {
                leaving.extend(handler.args.iter().copied());
            }
            for used in leaving {
                if let Some((name, _)) = here.get(&used) {
                    escaped.insert(name.clone());
                }
            }
        }
    }
    all.into_iter()
        .filter(|name| {
            !escaped.contains(name)
                && !loaded.contains(&(module_of(name).to_owned(), binding_of(name).to_owned()))
        })
        .collect()
}

/// The bare name a qualified one binds -- `__main__:f` is bound as `f`.
fn binding_of(qualname: &str) -> &str {
    qualname.rsplit(':').next().unwrap_or(qualname)
}

/// The bare method name a unit qualname ends in, when the unit is a method.
///
/// `__main__:Square.find` is `find`; `__main__:outer.<locals>.inner` is not a
/// method, and neither is a unit whose owner is not a class.
fn method_name_of(qualname: &str, symbols: &Symbols) -> Option<String> {
    let (module, scope) = qualname.split_once(':')?;
    let (owner, method) = scope.rsplit_once('.')?;
    symbols.is_class(&format!("{module}:{owner}")).then(|| method.to_owned())
}

/// The module a qualified name lives in.
fn module_of(qualname: &str) -> &str {
    match qualname.split_once(':') {
        Some((module, _)) => module,
        None => "",
    }
}

fn infer_param_tags(
    lowered: &[(String, Func)],
    positional_counts: &HashMap<String, usize>,
    globals: &GlobalTags,
    global_elems: &GlobalElems,
    returns: &ReturnTags,
    return_elems: &ReturnElems,
    param_mutations: &ParamMutations,
    hidden_callees: &HashSet<String>,
    methods: &tags::MethodTargets,
    attrs: &tags::AttrTags,
    symbols: &Symbols,
    forced_top: &HashSet<(String, usize)>,
) -> (ParamTags, ParamElems, ParamTupleElems, ParamCallees, HashSet<(String, usize)>) {
    // The lattice has finite height; the bound only stops a malformed graph
    // spinning, matching the inner pass's `MAX_PASSES`.
    const MAX_PASSES: usize = 64;
    // Seed each parameter `Bottom` -- "no caller seen yet" -- so a lookup never
    // misses to `Top` mid-fixpoint, *except* a function some non-lowering unit
    // calls: its hidden caller can pass anything, so it starts and stays `Top`.
    // The join only widens, so `Top` here is a ceiling nothing narrows below, and
    // a hidden-caller function that itself lowers then passes `Top` on to
    // everything it calls -- which is what keeps the whole result sound.
    let mut params = ParamTags::new();
    // The element type of an argument, joined over the same call sites. Not
    // seeded, and absent rather than `Bottom` when the callers disagree: a
    // missing entry means "unknown", which is what every consumer read before
    // this map existed. `None` in `elem_seen` is that disagreement. Like tuple
    // shapes below, observations are rebuilt each round so an incomplete first
    // round cannot permanently hide an element type learned by the fixpoint.
    let mut elem_seen: HashMap<(String, usize), Option<Tag>> = HashMap::new();
    // A tuple parameter's shape, agreed rather than joined over the same call
    // sites -- two callers passing tuples of different lengths, or of different
    // things at a position, leave the callee with no shape, which is the answer
    // it had before this map existed. `None` is that disagreement and it is
    // sticky within one round, exactly as it is for `elem_seen`.
    // Rebuilt from scratch each round rather than accumulated. On the first
    // round an argument can still be shapeless or have no element type;
    // recording that forever would pin the entry at `None`, even when later
    // rounds work out the answer. `infer_global_tags` rebuilds for the same
    // reason. Within one round the rule is the sound one: a call site that
    // hands over a sequence this round whose contents cannot be named leaves
    // the callee with no element type or tuple shape.
    let mut tuple_seen: HashMap<(String, usize), Option<Vec<Tag>>> = HashMap::new();
    // Which functions a parameter can hold, rebuilt each round for the same
    // reason `tuple_seen` is. `None` is "a caller passed something this pass
    // cannot name", and it is what keeps a partial set from being used.
    let mut callee_seen: HashMap<(String, usize), Option<BTreeSet<String>>> = HashMap::new();
    // The names whose every reference the pass can follow. Structural, so it is
    // computed once rather than per round.
    let followable = followable_functions(lowered, hidden_callees, false);
    let static_callers = followable_functions(lowered, hidden_callees, true);
    // How many parameters each callee has, so a call that fills fewer of them
    // than that can say so. See `join_argument`'s caller.
    let param_counts: HashMap<&str, usize> =
        lowered.iter().map(|(_, func)| (func.name.as_str(), func.param_count)).collect();
    for (_, func) in lowered {
        let seed = if hidden_callees.contains(&func.name) {
            Tag::Top
        } else {
            Tag::Bottom
        };
        for index in 0..func.param_count {
            params.insert((func.name.clone(), index), seed);
            // A function something invisible calls is handed anything at all,
            // so its parameters can claim no element type either.
            if hidden_callees.contains(&func.name) {
                elem_seen.insert((func.name.clone(), index), None);
            }
        }
    }
    // Parameters some call site passes a value whose tag never settled -- see
    // `unsettled` below. Their callers can pass anything, so, like a hidden
    // callee's, they start and stay `Top`.
    for key in forced_top {
        if params.contains_key(key) {
            params.insert(key.clone(), Tag::Top);
        }
    }
    // The parameters a call site handed a `Bottom` argument in the last round:
    // a value whose tag has not settled. Within the fixpoint that means "not
    // known yet", and the observation waits for a later round. A `Bottom`
    // that survives to the end means "unknown", which is `Top` to codegen --
    // so the caller, `Program::analyze`, forces these parameters to `Top` and
    // runs again. Skipping them for good is what let `b.step(xs[0])`, with
    // `xs`'s elements unknown, leave `step`'s parameter holding only what a
    // by-name dispatch from another class's call site put there -- an array --
    // and compile `count + 1` on an int as array arithmetic.
    let mut unsettled: HashSet<(String, usize)> = HashSet::new();
    let mut progress = crate::telemetry::Analysis::new("parameter_tags");
    for _ in 0..MAX_PASSES.max(lowered.len().saturating_mul(4)) {
        progress.step();
        let mut changed = false;
        // Built once a round rather than once a unit: the round after this one
        // picks up whatever it learns, which is what a fixpoint is for, and
        // rebuilding it per unit is the same answer at a cost that scales with
        // the program.
        let param_elems = elems_of(&elem_seen);
        let param_tuples = tuples_of(&tuple_seen);
        let param_callees = callee_sets_of(&callee_seen);
        // This round's element types, shapes, and callee sets, from this
        // round's tags. A
        // function something invisible calls is handed anything at all, so it
        // starts with neither and keeps neither.
        let mut round_elems: HashMap<(String, usize), Option<Tag>> = HashMap::new();
        let mut round_tuples: HashMap<(String, usize), Option<Vec<Tag>>> = HashMap::new();
        let mut round_callees: HashMap<(String, usize), Option<BTreeSet<String>>> = HashMap::new();
        let mut round_bottoms: HashSet<(String, usize)> = HashSet::new();
        for (_, func) in lowered {
            if hidden_callees.contains(&func.name) {
                for index in 0..func.param_count {
                    round_elems.insert((func.name.clone(), index), None);
                    round_tuples.insert((func.name.clone(), index), None);
                }
            }
            // A visible static call must not publish a partial target set for
            // a function also reached through a container, returned value or
            // forwarded callback. Keep these parameters' identities unknown.
            if !static_callers.contains(&func.name) {
                for index in 0..func.param_count {
                    round_callees.insert((func.name.clone(), index), None);
                }
            }
        }
        for (module, func) in lowered {
            let tags = tags::infer_tags_full_with_symbols(
                func,
                module,
                globals,
                global_elems,
                &params,
                &param_elems,
                &param_tuples,
                &param_callees,
                param_mutations,
                returns,
                return_elems,
                attrs,
                methods,
                symbols,
            );
            for block in &func.blocks {
                for inst in &block.insts {
                    // Which functions this instruction calls, and with what.
                    // A `CallStatic` names one; a `CallValue` names as many as
                    // the callee value can be, and only when the pass can name
                    // them *all* and can follow every reference to each -- see
                    // `followable_functions`.
                    //
                    // `keywords` is how many of the trailing `args` a keyword
                    // names, and `receiver` is the value filling parameter 0
                    // when the call has one that is not in `args` -- a method's
                    // `self`, and the instance a `Construct` is building.
                    let (targets, args, keywords, receiver): (
                        Vec<String>,
                        &Vec<ValueId>,
                        usize,
                        Option<ValueId>,
                    ) = match inst {
                        Inst::CallStatic { func: callee, args, kwnames, .. } => {
                            let qualname = symbols.resolve(module, callee);
                            if !symbols.is_static_callee(&qualname) {
                                continue;
                            }
                            (vec![qualname], args, kwnames.len(), None)
                        }
                        Inst::CallValue { callee, args, kwnames, .. } if kwnames.is_empty() => {
                            match tags.callees_of(*callee) {
                                Some(names)
                                    if names.iter().all(|name| followable.contains(name)) =>
                                {
                                    (names.iter().cloned().collect(), args, 0, None)
                                }
                                _ => continue,
                            }
                        }
                        // Dispatch, so the targets are every implementation of
                        // the name -- and only when `closed_methods` could see
                        // that every caller is one of these.
                        Inst::CallMethod { obj, name, args, kwnames, .. } => {
                            // A receiver the lattice settled as a builtin --
                            // a set, a list, a string -- dispatches to that
                            // type's method, never to a user class's. Without
                            // this, `hash_set.add(self.hash)` would hand its
                            // argument to `EmptySet.add`, because both are
                            // called `add` and the targets are keyed by name.
                            if !tags.tag(*obj).could_be_object() {
                                continue;
                            }
                            match methods.get(name) {
                                Some(targets) => {
                                    (targets.clone(), args, kwnames.len(), Some(*obj))
                                }
                                None => continue,
                            }
                        }
                        // `__init__`, whose receiver is the instance being
                        // built. The class is named here, so the target is
                        // exact -- unless the class inherits its `__init__`,
                        // which this cannot resolve and which falls back to
                        // every implementation of the name.
                        Inst::Construct { dst, class, args, kwnames } => {
                            let Some(every) = methods.get("__init__") else {
                                continue;
                            };
                            let own = format!("{}.__init__", symbols.resolve(module, class));
                            let targets = if every.contains(&own) {
                                vec![own]
                            } else {
                                every.clone()
                            };
                            (targets, args, kwnames.len(), Some(*dst))
                        }
                        _ => continue,
                    };
                    // A keyword argument fills a parameter this pass cannot
                    // name, so only the leading positional ones are placed.
                    let positional = args.len() - keywords;
                    let offset = usize::from(receiver.is_some());
                    for qualname in &targets {
                    let count = param_counts
                        .get(qualname.as_str())
                        .copied()
                        .unwrap_or(offset + positional);
                    let positional_limit = positional_counts
                        .get(qualname)
                        .copied()
                        .unwrap_or(0)
                        .min(count);
                    let bound_positionals =
                        positional.min(positional_limit.saturating_sub(offset));
                    // Which value fills which parameter. `None` is a parameter
                    // this call site fills with something the pass cannot see:
                    // a keyword argument, whose position it does not work out,
                    // or one taking its *default*, whose value is not in the IR
                    // at all -- the emitter fills those in at the call site.
                    // Both have to widen the parameter to `Top`, or `def f(x=1)`
                    // called once as `f("a")` and once as `f()` leaves `x`
                    // reading `Str` for a parameter that also holds `1`.
                    let mut bound: Vec<(usize, Option<ValueId>)> = Vec::new();
                    if let Some(obj) = receiver {
                        bound.push((0, Some(obj)));
                    }
                    for (index, arg) in args.iter().take(bound_positionals).enumerate() {
                        bound.push((index + offset, Some(*arg)));
                    }
                    for index in (offset + bound_positionals)..count {
                        bound.push((index, None));
                    }
                    for (index, arg) in bound {
                        let tag = match arg {
                            Some(arg) => tags.tag(arg),
                            None => Tag::Top,
                        };
                        let key = (qualname.clone(), index);
                        // Callable-set completeness is independent of the tag
                        // lattice: a reachable subscript can stay Bottom while
                        // still passing a function this pass cannot name.
                        // Rebuild each round so deferred forwarding can recover
                        // a complete set once its identities become known.
                        let names = arg.and_then(|arg| tags.callees_of(arg).cloned());
                        match round_callees.entry(key.clone()) {
                            std::collections::hash_map::Entry::Vacant(slot) => {
                                slot.insert(names);
                            }
                            std::collections::hash_map::Entry::Occupied(mut slot) => {
                                match (slot.get_mut(), names) {
                                    (Some(seen), Some(incoming)) => seen.extend(incoming),
                                    // One caller the pass cannot name is enough:
                                    // the set would be missing whatever it
                                    // passes.
                                    (slot_names, _) => *slot_names = None,
                                }
                            }
                        }
                        // Tag, element-type and tuple-shape inference still
                        // defers Bottom observations until a later round --
                        // and reports them, in case no later round settles
                        // them (see `unsettled`).
                        if tag == Tag::Bottom {
                            round_bottoms.insert(key);
                            continue;
                        }
                        let existing = params.get(&key).copied().unwrap_or(Tag::Bottom);
                        let joined = existing.join(tag);
                        if joined != existing {
                            params.insert(key.clone(), joined);
                            changed = true;
                        }
                        // The element type, agreed over callers rather than
                        // joined: two callers passing lists of different things
                        // leave the callee with no answer, which is the answer
                        // it had before.
                        // `element_at_call`, not `element_of`: handing a list
                        // to a callee is what clears its element type in the
                        // caller, so by the end of the pass `element_of` is
                        // `None` for every argument. What the callee's parameter
                        // holds is the view from *before* that clearing.
                        let element = arg.and_then(|arg| tags.element_at_call(arg));
                        match round_elems.entry(key.clone()) {
                            std::collections::hash_map::Entry::Vacant(slot) => {
                                slot.insert(element);
                            }
                            std::collections::hash_map::Entry::Occupied(mut slot) => {
                                if *slot.get() != element {
                                    slot.insert(None);
                                }
                            }
                        }
                        // And the shape, when the argument is a tuple this
                        // caller could size. No `_at_call` twin is needed: a
                        // tuple is immutable, so handing one on cannot change
                        // what is in it.
                        let shape = arg.and_then(|arg| tags.tuple_of(arg).map(<[Tag]>::to_vec));
                        match round_tuples.entry(key.clone()) {
                            std::collections::hash_map::Entry::Vacant(slot) => {
                                slot.insert(shape);
                            }
                            std::collections::hash_map::Entry::Occupied(mut slot) => {
                                if *slot.get() != shape {
                                    slot.insert(None);
                                }
                            }
                        }
                    }
                    }
                }
            }
        }
        if round_elems != elem_seen {
            elem_seen = round_elems;
            changed = true;
        }
        if round_tuples != tuple_seen {
            tuple_seen = round_tuples;
            changed = true;
        }
        if round_callees != callee_seen {
            callee_seen = round_callees;
            changed = true;
        }
        unsettled = round_bottoms;
        if !changed {
            progress.settled();
            break;
        }
    }
    if !progress.converged() {
        return (ParamTags::new(), ParamElems::new(), ParamTupleElems::new(), ParamCallees::new(),
                HashSet::new());
    }
    // A parameter already `Top` gains nothing from being forced there.
    unsettled.retain(|key| params.get(key).is_some_and(|tag| *tag != Tag::Top));
    // A parameter still `Bottom` is one no call site has reached *yet*. It is
    // kept as `Bottom` rather than dropped, because this pass runs inside the
    // interprocedural fixpoint and a dropped entry reads `Top` -- which is a
    // ceiling, and one that pins the attribute join on the other side of the
    // cycle at `Top` with it. `Program::analyze` drops them once the fixpoint
    // has settled, so codegen still sees the `Top` default rather than a
    // spurious "unreachable".
    let settled: HashSet<(String, usize)> = params
        .iter()
        .filter(|(_, tag)| **tag != Tag::Bottom)
        .map(|(key, _)| key.clone())
        .collect();
    let mut param_elems = elems_of(&elem_seen);
    // A parameter no call reaches has no tag either, so it can claim no
    // element type: the two maps have to agree about which parameters are
    // known at all.
    param_elems.retain(|key, _| settled.contains(key));
    let mut param_tuples = tuples_of(&tuple_seen);
    param_tuples.retain(|key, _| settled.contains(key));
    let mut param_callees = callee_sets_of(&callee_seen);
    param_callees.retain(|key, _| settled.contains(key));
    (params, param_elems, param_tuples, param_callees, unsettled)
}

/// The callee sets every caller agreed on, as the map the tag pass reads.
///
/// `elems_of`'s and `tuples_of`'s twin. `None` is "a caller passed a function
/// this pass cannot name" and drops out, because a set missing one entry is
/// what makes a devirtualised call claim an agreement that does not hold.
fn callee_sets_of(seen: &HashMap<(String, usize), Option<BTreeSet<String>>>) -> ParamCallees {
    seen.iter()
        .filter_map(|(key, names)| match names {
            Some(names) if !names.is_empty() => Some((key.clone(), names.clone())),
            _ => None,
        })
        .collect()
}

/// The tuple shapes every caller agreed on, as the map the tag pass reads.
///
/// `elems_of`'s twin. `None` is a disagreement and drops out; so does a shape
/// with a `Bottom` in it, which is a position the pass has no answer for yet
/// rather than a claim about one.
fn tuples_of(seen: &HashMap<(String, usize), Option<Vec<Tag>>>) -> ParamTupleElems {
    seen.iter()
        .filter_map(|(key, shape)| match shape {
            Some(positions) if !positions.iter().any(|tag| *tag == Tag::Bottom) => {
                Some((key.clone(), positions.clone()))
            }
            _ => None,
        })
        .collect()
}

/// The entries every caller agreed on, as the map the tag pass reads.
///
/// `None` is a disagreement and drops out; so does `Bottom`, which is a value
/// the pass has no answer for yet rather than a claim about one.
fn elems_of(seen: &HashMap<(String, usize), Option<Tag>>) -> ParamElems {
    seen.iter()
        .filter_map(|(key, element)| match element {
            Some(tag) if *tag != Tag::Bottom => Some((key.clone(), *tag)),
            _ => None,
        })
        .collect()
}
