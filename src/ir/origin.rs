//! Which definition a use sees.
//!
//! The IR names every definition, and for most facts that is enough: a tag hangs
//! off the value and travels with it. A *compile-time id* cannot travel that
//! way. An `argparse.ArgumentParser` is an index into a registry the compiler
//! builds while emitting, and `parser.add_argument("name")` is emitted out of
//! that registry rather than called -- so the id has to be recovered at the use,
//! and what the use holds is a value that has been through a `store global` and
//! a `load global`, which is a memory round trip. The emitter keeps a side map
//! keyed by local name for exactly this (`known_argparser_id_locals`) and clears
//! it at every jump target.
//!
//! This is that side map written as a question the IR can answer: *which
//! instruction defined the value this use sees?* Once a use resolves to a
//! definition, whatever codegen recorded when it emitted that definition is
//! reachable again -- the parser id, the interned string, anything keyed by
//! `ValueId`.
//!
//! What it deliberately does *not* do is make an LLVM value defined in one block
//! usable in another. `MakeRange`'s bounds are runtime values, and reaching them
//! across an edge is a dominance question rather than an identity one. The
//! range table answers that question now -- `MakeRange` mints a row and a
//! `GetIter` reads it back -- so this module is not how a cross-edge range gets
//! its bounds; it is still how `can_emit` proves the row exists. The refusal
//! that used to stand in for the missing table stays in codegen, narrowed to
//! the one shape that has no row at all.
//!
//! Like the rest of `src/ir/`, this depends on nothing but `std`.

use std::collections::{HashMap, HashSet};

use super::types::{BlockId, Func, Inst, LocalId, Terminator, ValueId};

/// Where a value can be parked between its definition and its use.
///
/// Globals are keyed by the name they are written with; the whole-program census
/// the caller supplies is what makes reading one back safe at all.
#[derive(Clone, PartialEq, Eq, Hash, Debug)]
enum Slot {
    Local(LocalId),
    Global(String),
}

/// What a slot or a value holds, as a three-point lattice.
///
/// `Bottom` is "nothing reaches here yet" -- the seed that lets a loop header be
/// joined before its back edge has been walked, and never an answer at the end.
/// `Unknown` is "more than one definition, or one that is itself unsettled",
/// which is what a consumer must refuse on.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Cell {
    Bottom,
    Def(ValueId),
    Unknown,
}

impl Cell {
    fn join(self, other: Cell) -> Cell {
        match (self, other) {
            (Cell::Bottom, cell) | (cell, Cell::Bottom) => cell,
            (Cell::Def(left), Cell::Def(right)) if left == right => Cell::Def(left),
            _ => Cell::Unknown,
        }
    }
}

/// The slot state at a program point.
///
/// Absent means `Unknown`, not `Bottom`: a slot nothing has written along this
/// path holds whatever was there when the function was entered -- for a global,
/// whatever a module body that ran earlier left. Only *values* start at bottom.
type State = HashMap<Slot, Cell>;

fn read(state: &State, slot: &Slot) -> Cell {
    state.get(slot).copied().unwrap_or(Cell::Unknown)
}

/// One function's answer: the definition each value ultimately came from.
///
/// A value with no entry is unsettled -- a parameter its edges disagree about,
/// or a read from a slot something else could have written. Consumers refuse
/// rather than guess, so a missing entry is the conservative answer and not a
/// hole.
#[derive(Clone, Debug, Default)]
pub struct Origins {
    map: HashMap<ValueId, ValueId>,
}

impl Origins {
    /// The instruction-defined value `value` came from, if exactly one does.
    pub fn of(&self, value: ValueId) -> Option<ValueId> {
        self.map.get(&value).copied()
    }
}

/// Resolve every value in `func` to the definition it came from.
///
/// `resolvable_globals` names the globals exactly one store in the whole program
/// writes. Anything else reads as unknown however this function stores it: a
/// call between the store and the load could have replaced it, and a module body
/// that runs later certainly could. The census is the caller's because it is a
/// whole-program fact and this is a per-function pass.
pub fn origins(func: &Func, resolvable_globals: &HashSet<String>) -> Origins {
    let mut progress = crate::telemetry::Analysis::new("origins");
    let predecessors = predecessors(func);
    // A value a *terminator* defines -- `FOR_ITER`'s element, and what an
    // exhausted `SEND` hands back. Both are also the successor block's last
    // parameter, so they have to be settled here rather than joined over the
    // edges, which carry one argument fewer by construction.
    let stepped = stepped_values(func);

    let mut outs: Vec<Option<State>> = vec![None; func.blocks.len()];
    let mut values: HashMap<ValueId, Cell> = HashMap::new();

    // Rounds, not a worklist: the corpus's largest function is 60 blocks and the
    // whole pass is a few microseconds either way. The cap is a safety net --
    // states only climb the lattice once a block has been reached, so it is
    // never hit -- and hitting it gives up on the whole function rather than
    // reporting a half-converged answer.
    let rounds = func.blocks.len() * 2 + 8;
    let mut converged = false;
    for _ in 0..rounds {
        progress.step();
        let previous_outs = outs.clone();
        let previous_values = values.clone();
        values = HashMap::new();

        for (index, block) in func.blocks.iter().enumerate() {
            // Reachability decides the join. A predecessor with no state yet is
            // one this round has not walked -- skipping it is what lets a loop
            // header settle from its entry edge instead of being poisoned by a
            // back edge that has not run.
            let incoming: Vec<&(BlockId, Vec<ValueId>)> = predecessors[index]
                .iter()
                .filter(|(from, _)| previous_outs[from.0 as usize].is_some())
                .collect();

            // The entry block is entered from outside, where nothing about a
            // slot is known; every other block is the join of its predecessors.
            let mut state: State = State::new();
            if index != 0 {
                if incoming.is_empty() {
                    // Nothing reaches here yet (or ever -- dead code the lowerer
                    // left behind). It contributes nothing this round.
                    outs[index] = None;
                    continue;
                }
                let mut first = true;
                for (from, _) in incoming.iter() {
                    let exit = previous_outs[from.0 as usize].as_ref().expect("filtered");
                    state = if first { exit.clone() } else { meet(&state, exit) };
                    first = false;
                }
            }

            // A parameter holds the join of what each edge hands it, read from
            // the previous round's values -- the back edge's argument is defined
            // in a block that may not have been walked yet this round.
            for (position, param) in block.params.iter().enumerate() {
                if stepped.contains(param) {
                    values.insert(*param, Cell::Def(*param));
                    continue;
                }
                let mut cell = Cell::Bottom;
                for (_, args) in incoming.iter() {
                    cell = cell.join(match args.get(position) {
                        Some(arg) => previous_values.get(arg).copied().unwrap_or(Cell::Bottom),
                        // An arity mismatch is the verifier's business; here it
                        // only means this edge settles nothing.
                        None => Cell::Unknown,
                    });
                }
                values.insert(*param, cell);
            }

            for inst in &block.insts {
                step(inst, &mut state, &mut values, resolvable_globals);
            }
            for value in defined_by_terminator(&block.term) {
                values.insert(value, Cell::Def(value));
            }
            outs[index] = Some(state);
        }

        if outs == previous_outs && values == previous_values {
            progress.settled();
            converged = true;
            break;
        }
    }

    if !converged {
        return Origins::default();
    }

    Origins {
        map: values
            .into_iter()
            .filter_map(|(value, cell)| match cell {
                Cell::Def(origin) => Some((value, origin)),
                Cell::Bottom | Cell::Unknown => None,
            })
            .collect(),
    }
}

/// Apply one instruction to the slot state and to the value map.
fn step(
    inst: &Inst,
    state: &mut State,
    values: &mut HashMap<ValueId, Cell>,
    resolvable_globals: &HashSet<String>,
) {
    match inst {
        Inst::StoreLocal { local, val } => {
            let cell = values.get(val).copied().unwrap_or(Cell::Bottom);
            state.insert(Slot::Local(*local), cell);
        }
        Inst::StoreGlobal { name, val } => {
            let cell = values.get(val).copied().unwrap_or(Cell::Bottom);
            state.insert(Slot::Global(name.clone()), cell);
        }
        Inst::LoadLocal { dst, local } => {
            let cell = read(state, &Slot::Local(*local));
            values.insert(*dst, cell);
        }
        Inst::LoadGlobal { dst, name } => {
            // A global anything else may write settles nothing here, however
            // this function stores it: the store that would settle it can be
            // overwritten by a call in between, or by a module body that runs
            // after this one.
            let cell = if resolvable_globals.contains(bare_name(name)) {
                read(state, &Slot::Global(name.clone()))
            } else {
                Cell::Unknown
            };
            values.insert(*dst, cell);
        }
        other => {
            if let Some(dst) = other.defined_value() {
                values.insert(dst, Cell::Def(dst));
            }
        }
    }
}

/// The name a global census is keyed on: `m:LIMIT` counts as `LIMIT`.
///
/// Deliberately coarse. Counting a qualified name together with the bare one
/// only ever makes a global look more written than it is, which costs a
/// specialisation and cannot invent one -- and it is what keeps an *aliased*
/// name (`from m import LIMIT` binds to `m`'s global) from looking unwritten.
pub fn bare_name(name: &str) -> &str {
    match name.rsplit_once(':') {
        Some((_, bare)) => bare,
        None => name,
    }
}

/// Values a terminator defines itself, which are also their successor's last
/// parameter.
fn stepped_values(func: &Func) -> HashSet<ValueId> {
    func.blocks
        .iter()
        .flat_map(|block| defined_by_terminator(&block.term))
        .collect()
}

fn defined_by_terminator(term: &Terminator) -> Vec<ValueId> {
    match term {
        Terminator::ForIter { element: stepped, exhausted, .. }
        | Terminator::StepGen { item: stepped, exhausted, .. } => {
            let mut defined = vec![*stepped];
            defined.extend(exhausted.iter().copied());
            defined
        }
        _ => Vec::new(),
    }
}

/// The meet of two predecessors' exit states.
///
/// A slot present in one and absent from the other is `Unknown` in the result,
/// because absent means unknown here -- a path that never wrote the slot leaves
/// whatever was in it, which is not the other path's definition.
fn meet(left: &State, right: &State) -> State {
    let mut merged: State = State::new();
    for (slot, cell) in left.iter() {
        merged.insert(slot.clone(), cell.join(read(right, slot)));
    }
    for (slot, cell) in right.iter() {
        merged.entry(slot.clone()).or_insert_with(|| cell.join(read(left, slot)));
    }
    merged
}

/// Every edge into each block, as `(source, arguments)`.
///
/// The handler edge is included: it is a real edge, taken from inside the
/// block's instructions, and a pass that only walked terminators would let a
/// handler's parameter inherit an origin the raising path does not supply.
fn predecessors(func: &Func) -> Vec<Vec<(BlockId, Vec<ValueId>)>> {
    let mut edges: Vec<Vec<(BlockId, Vec<ValueId>)>> = vec![Vec::new(); func.blocks.len()];
    for (index, block) in func.blocks.iter().enumerate() {
        let from = BlockId(index as u32);
        for (target, args) in block.term.edges() {
            if let Some(slot) = edges.get_mut(target.0 as usize) {
                slot.push((from, args.to_vec()));
            }
        }
        if let Some(handler) = &block.handler {
            if let Some(slot) = edges.get_mut(handler.block.0 as usize) {
                slot.push((from, handler.args.clone()));
            }
        }
    }
    edges
}
