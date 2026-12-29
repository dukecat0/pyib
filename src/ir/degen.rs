//! `degen`: turn a generator body into something codegen can emit like any
//! other function.
//!
//! A generator suspends, and the code after the suspension runs on a *later*
//! call. So the two halves of a `Yield` do not share a stack frame: the values
//! the lowerer put on the resume edge would be phi incomings from a block that
//! returned long ago. Nothing crosses a suspension by travelling.
//!
//! What crosses instead is the frame, because a generator's locals live on the
//! heap for exactly this reason. So the pass is small: **a spill is an ordinary
//! local**. Each value on a resume edge is stored to a fresh local before the
//! suspension and loaded back at the top of the resume block, the edge is
//! emptied, and `Yield` becomes `Suspend` -- which names a value and a resume
//! point and nothing else.
//!
//! Measured over `tests/` before any of this was written: of 72 suspensions, 67
//! carry nothing at all, 3 carry one value and 5 carry two. A generator's locals
//! are already frame slots, so only the operand stack can cross a yield, and it
//! is nearly always empty there.
//!
//! Two things beyond the spills:
//!
//! * **The resume list.** Codegen's entry switch dispatches on a resume index
//!   the frame records. This pass numbers the resume points -- 0 is the entry
//!   block, where a generator that has never run starts -- and hands over the
//!   block ids. Turning the switch itself into IR would buy nothing: it is keyed
//!   on resume points rather than on values, and codegen already has the list.
//! * **Iterator slots.** A loop that spans a suspension has to find its place
//!   again, and codegen keeps an iterator's current/end/step in allocas, which
//!   are fresh on every resume -- the loop would restart from zero. So each
//!   `GetIter` in a generator gets three locals here, and codegen puts its
//!   iterator state there instead. Frame-backed, like everything else that has
//!   to survive.
//!
//! Like the rest of `src/ir/`, this depends on nothing but `std`, so the tests
//! below build generators by hand and check the rewrite with no LLVM context.

use std::collections::{BTreeMap, BTreeSet};

use super::types::{BlockId, Func, Inst, LocalId, Terminator, ValueId};

/// What codegen needs once the suspensions are gone.
#[derive(Clone, PartialEq, Debug)]
pub struct Degen {
    /// The block to land on for each resume index the frame can hold, in the
    /// order the entry switch numbers them. Index 0 is the entry block: that is
    /// the state `emit_make_generator` writes, so a generator nothing has
    /// stepped yet starts at the top of its body.
    pub resume_blocks: Vec<BlockId>,
    /// The three locals holding each iterator's current/end/step, keyed by the
    /// `GetIter` that produced it.
    pub iter_locals: BTreeMap<ValueId, [LocalId; 3]>,
    /// For each resume block covered by an exception handler whose arguments
    /// are all frame-backed locals, `(handler_block, arg_locals)` so `.throw()`
    /// and `.close()` can enter the enclosing `try`/`with`/`finally` directly.
    pub throw_handlers: BTreeMap<BlockId, (BlockId, Vec<LocalId>)>,
}

/// Why a generator body was left alone. Like a lowering refusal, this is
/// ordinary: the unit takes the emitter's path, which lowers generators its own
/// way and always has.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct DegenError {
    pub func: String,
    pub message: String,
}

impl std::fmt::Display for DegenError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}: {}", self.func, self.message)
    }
}

fn refuse(func: &Func, message: impl Into<String>) -> DegenError {
    DegenError {
        func: func.name.clone(),
        message: message.into(),
    }
}

/// Every value a block reads: its instructions, its terminator, and the
/// arguments its exceptional edge hands over.
///
/// The handler counts. A block parameter passed to a landing pad is as much a
/// use as one passed to a jump, and a rename that skipped it would leave the
/// handler reading a value the pass had just deleted.
fn uses_in(func: &Func, block: BlockId) -> BTreeSet<ValueId> {
    let block = func.block(block);
    let mut used: BTreeSet<ValueId> = BTreeSet::new();
    for inst in &block.insts {
        used.extend(inst.used_values());
    }
    used.extend(block.term.used_values());
    if let Some(handler) = &block.handler {
        used.extend(handler.args.iter().copied());
    }
    used
}

fn replace_uses_in(func: &mut Func, block: BlockId, map: &BTreeMap<ValueId, ValueId>) {
    let block = func.block_mut(block);
    for inst in &mut block.insts {
        inst.replace_uses(map);
    }
    block.term.replace_uses(map);
    if let Some(handler) = &mut block.handler {
        for arg in &mut handler.args {
            if let Some(replacement) = map.get(arg) {
                *arg = *replacement;
            }
        }
    }
}

/// Rewrite `func` in place, and report what codegen needs.
///
/// Only for a generator: nothing else can hold a `Yield`, and a unit whose frame
/// dies with the call has no reason to spill.
pub fn degen(func: &mut Func) -> Result<Degen, DegenError> {
    if !func.is_generator {
        return Err(refuse(func, "not a generator"));
    }

    // Suspensions in block order, so the resume indices are stable across runs
    // and a printed body reads in the order it executes.
    let mut suspensions: Vec<(BlockId, BlockId)> = Vec::new();
    for (index, block) in func.blocks.iter().enumerate() {
        if let Terminator::Yield { resume, .. } = &block.term {
            suspensions.push((BlockId(index as u32), *resume));
        }
    }

    // A resume block is entered by the entry switch and by nothing else, which
    // is what licenses loading the spills at the top of it: any other way in
    // would arrive without having stored them. The lowerer produces exactly this
    // shape -- a suspension ends its block and the next instruction starts one --
    // but the rule is cheap to check and expensive to assume.
    let mut resumes: BTreeSet<BlockId> = BTreeSet::new();
    for (_, resume) in &suspensions {
        if !resumes.insert(*resume) {
            return Err(refuse(func, format!("two yields resume at bb{}", resume.0)));
        }
        if *resume == BlockId(0) {
            return Err(refuse(func, "a yield resumes at the entry block"));
        }
    }
    for (index, block) in func.blocks.iter().enumerate() {
        let from = BlockId(index as u32);
        for successor in block.term.successors() {
            let suspends = matches!(block.term, Terminator::Yield { .. });
            if resumes.contains(&successor) && !suspends {
                return Err(refuse(
                    func,
                    format!("bb{} reaches resume block bb{}", from.0, successor.0),
                ));
            }
        }
        if let Some(handler) = &block.handler {
            if resumes.contains(&handler.block) {
                return Err(refuse(
                    func,
                    format!("bb{} raises into resume block bb{}", from.0, handler.block.0),
                ));
            }
        }
    }
    // The reloads go in at the top, and `Catch` has to *be* the top -- it takes
    // the exception in flight, which is state rather than a value, so it cannot
    // be moved down past them.
    for resume in &resumes {
        if matches!(func.block(*resume).insts.first(), Some(Inst::Catch { .. })) {
            return Err(refuse(func, format!("bb{} both catches and resumes", resume.0)));
        }
    }

    let mut spills = 0usize;
    let mut throw_handlers: BTreeMap<BlockId, (BlockId, Vec<LocalId>)> = BTreeMap::new();
    for (yielded_in, resume) in &suspensions {
        // Read the live edge arguments from the terminator rather than a
        // pre-loop snapshot: an earlier suspension that resumed into
        // `*yielded_in` may have replaced its block parameters with reloaded
        // locals via `replace_uses_in` (e.g. multiple `yield`s inside `with`).
        let Terminator::Yield { resume_args, .. } = &func.block(*yielded_in).term else {
            unreachable!("a suspension was collected from a Yield");
        };
        let resume_args = resume_args.clone();
        let params = func.block(*resume).params.clone();
        if params.len() != resume_args.len() {
            return Err(refuse(
                func,
                format!(
                    "bb{} hands {} value(s) to bb{}, which takes {}",
                    yielded_in.0,
                    resume_args.len(),
                    resume.0,
                    params.len()
                ),
            ));
        }

        // Only what the resume half actually reads. A value is dead the moment
        // no instruction names it -- an SSA value cannot escape its block -- and
        // spilling a dead one would cost a frame slot per suspension for
        // nothing. What `send()` delivers is usually exactly this: the lowerer
        // pushes it because CPython's `POP_TOP` expects it, and the pop is gone
        // by the time the IR exists.
        let used = uses_in(func, *resume);
        // The one resume argument that must *not* be spilled. Everything else
        // on the edge was computed before the suspension, so the frame is the
        // only way it can survive; this one is written by the step that resumes
        // the generator, which has not happened yet at the point the spill
        // would run. Storing it would deliver the previous step's value, or
        // `None` forever. So it is re-materialised at the top of the resume
        // block, which is where the step's write is still the current one.
        let sent: BTreeSet<ValueId> = func
            .block(*yielded_in)
            .insts
            .iter()
            .filter_map(|inst| match inst {
                Inst::SentValue { dst } => Some(*dst),
                _ => None,
            })
            .collect();
        let mut renames: BTreeMap<ValueId, ValueId> = BTreeMap::new();
        let mut reloads: Vec<Inst> = Vec::new();
        let mut reload_locals: BTreeMap<ValueId, LocalId> = BTreeMap::new();
        for (param, arg) in params.iter().zip(&resume_args) {
            if !used.contains(param) {
                continue;
            }
            let restored = func.new_value();
            if sent.contains(arg) {
                reloads.push(Inst::SentValue { dst: restored });
            } else {
                let local = func.local(&format!("$spill{spills}"));
                spills += 1;
                func.block_mut(*yielded_in)
                    .insts
                    .push(Inst::StoreLocal { local, val: *arg });
                reloads.push(Inst::LoadLocal { dst: restored, local });
                reload_locals.insert(restored, local);
            }
            renames.insert(*param, restored);
        }

        // Renamed before the reloads go in, so a reload cannot rename itself:
        // the new values are fresh, but `replace_uses` walks every instruction
        // in the block and the map is keyed on the parameters it replaces.
        replace_uses_in(func, *resume, &renames);
        let block = func.block_mut(*resume);
        block.params.clear();
        block.insts.splice(0..0, reloads);

        if let Some(handler) = &block.handler {
            let mut hlocals = Vec::with_capacity(handler.args.len());
            let mut all_backed = true;
            for arg in &handler.args {
                if let Some(&local) = reload_locals.get(arg) {
                    hlocals.push(local);
                } else {
                    all_backed = false;
                    break;
                }
            }
            if all_backed {
                throw_handlers.insert(*resume, (handler.block, hlocals));
            }
        }

        let Terminator::Yield { value, .. } = func.block(*yielded_in).term else {
            unreachable!("a suspension was collected from a Yield");
        };
        func.block_mut(*yielded_in).term = Terminator::Suspend {
            value,
            resume: *resume,
        };
    }

    // Three locals per iterator, whether or not this one's loop spans a
    // suspension: which loops do is a liveness question, and the answer costs
    // more than the slots. A generator body is small and its frame is sized
    // from this count.
    let mut iter_locals: BTreeMap<ValueId, [LocalId; 3]> = BTreeMap::new();
    let iterators: Vec<ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| &block.insts)
        .filter_map(|inst| match inst {
            Inst::GetIter { dst, .. } => Some(*dst),
            _ => None,
        })
        .collect();
    for (index, iterator) in iterators.into_iter().enumerate() {
        iter_locals.insert(
            iterator,
            [
                func.local(&format!("$iter{index}.current")),
                func.local(&format!("$iter{index}.end")),
                func.local(&format!("$iter{index}.step")),
            ],
        );
    }

    let mut resume_blocks = vec![BlockId(0)];
    resume_blocks.extend(suspensions.iter().map(|(_, resume)| *resume));
    Ok(Degen {
        resume_blocks,
        iter_locals,
        throw_handlers,
    })
}

/// The other half of a generator: give every loop that drives one the shape
/// that can.
///
/// Which loop a `for` is cannot be read off the bytecode, because `FOR_ITER` is
/// the same opcode either way -- it is a fact about the *iterable*, and the
/// lattice is where that fact lives. So the lowerer emits `ForIter` for both and
/// this rewrites the ones the tags settle, which is also why it runs after tag
/// inference rather than beside `degen`.
///
/// Only a tag the lattice *proved*. A generator that arrives without one -- read
/// back from a module global, where the tag is dropped at the block boundary --
/// stays a counted loop and is caught by codegen's runtime guard, exactly as on
/// the emitter's path.
///
/// Returns how many loops changed, which is what a test asserts on.
pub fn drive(func: &mut Func, tags: &super::tags::TagInfo) -> usize {
    let mut driven = 0;
    // The blocks to convert, decided before any of them is touched: giving one
    // a `None` to send needs a fresh value, and minting values borrows `func`.
    let mut converting: Vec<(BlockId, bool)> = Vec::new();
    for (index, block) in func.blocks.iter().enumerate() {
        let Terminator::ForIter { iter, .. } = &block.term else {
            continue;
        };
        if tags.tag(*iter) != super::tags::Tag::Generator {
            continue;
        }
        // A `yield from` recorded what it is passing down when it was lowered.
        // A plain `for` over a generator did not, and CPython sends `None`
        // there -- so it has to say so, or the step would deliver whatever the
        // last one left behind.
        let sends = block
            .insts
            .iter()
            .any(|inst| matches!(inst, Inst::SetSent { .. }));
        converting.push((BlockId(index as u32), sends));
    }
    for (block, sends) in converting {
        if sends {
            continue;
        }
        let value = func.new_value();
        let insts = &mut func.block_mut(block).insts;
        insts.push(Inst::Const {
            dst: value,
            value: super::types::Const::None,
        });
        insts.push(Inst::SetSent { val: value });
    }
    for block in &mut func.blocks {
        let Terminator::ForIter {
            iter,
            element,
            body,
            body_args,
            exit,
            exit_args,
            exhausted,
        } = &block.term
        else {
            continue;
        };
        if tags.tag(*iter) != super::tags::Tag::Generator {
            continue;
        }
        block.term = Terminator::StepGen {
            gen: *iter,
            item: *element,
            body: *body,
            body_args: body_args.clone(),
            exit: *exit,
            exit_args: exit_args.clone(),
            exhausted: *exhausted,
        };
        driven += 1;
    }
    driven
}
