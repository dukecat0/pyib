//! HIR → IR.
//!
//! The counterpart to `ir::lower`, which does the same job from bytecode. Both
//! produce an `ir::Func`, and everything after that point -- the tag fixpoint,
//! escape, degen, the verifier, codegen -- cannot tell which frontend it came
//! from. That is what makes the IR the waist of the pipeline rather than just a
//! stop on the way.
//!
//! This one is markedly shorter than the bytecode lowerer, and the reason is
//! worth stating: control flow arrives *structured*. There is no need to
//! discover block boundaries from jump targets, no need to reconstruct what was
//! live on an operand stack at a merge, and no need to guess whether a `for`
//! came from a comprehension. A `while` is a header block and a back edge
//! because that is what the source said.
//!
//! Three conventions carry the whole thing:
//!
//! * **Ordinary values never cross a block.** Anything a branch has to carry --
//!   a short-circuit's result, a conditional's -- goes through a local slot,
//!   which `mem2reg` promotes in codegen. That is what the bytecode path
//!   already relies on for ordinary locals; see the note on `ir::Inst::LoadLocal`.
//! * **An iterator is the exception, and it has to be.** Codegen's value map is
//!   rebuilt per block, so a value is reachable in a later block only as a block
//!   parameter -- and an iterator carries side state (`IteratorSlots`) that
//!   `wire_edge` propagates along parameters and that a local slot would lose.
//!   So every block opened inside a `for` takes the enclosing iterators as
//!   leading parameters and every edge supplies them. `carry` is how many.
//! * **`offset` is a source byte offset.** The field is named for the bytecode
//!   it came from, and every consumer treats it as an opaque key -- the
//!   specializer's `integer_ops` set, a division's diagnostic. Feeding it source
//!   offsets keeps those keys unique and, for the first time, meaningful to a
//!   person holding the file.

use std::collections::HashMap;

use super::hir::{self, Place, Span};
use crate::ir::types::{
    BinOp, BlockId, Const, Func, Inst, LocalId, Terminator, UnOp, ValueId,
};
use crate::ir::CmpOp;

/// Where `break` and `continue` go, innermost last.
struct Loop {
    header: BlockId,
    exit: BlockId,
    /// How many leading arguments each edge out of the body owes. They differ
    /// by one for a `for`: the header is re-entered with the iterator, and the
    /// exit is past it.
    header_arity: usize,
    exit_arity: usize,
}

pub struct Lowerer {
    func: Func,
    /// The block being appended to. `None` after a terminator, which is how
    /// unreachable statements are dropped rather than emitted into a block that
    /// nothing can reach.
    current: Option<BlockId>,
    /// The enclosing `for` iterators as the *current* block sees them,
    /// outermost first. Every block opened from here takes this many leading
    /// parameters, and every edge from here supplies these values.
    carried: Vec<ValueId>,
    /// Per block, how many of its leading parameters are carried iterators.
    carry: Vec<usize>,
    loops: Vec<Loop>,
    /// Synthetic slots holding a short-circuit or conditional's result, reused
    /// by nesting depth so a function does not grow one slot per operator.
    temporaries: HashMap<usize, LocalId>,
    depth: usize,
    /// Synthetic slots holding an operand across a sibling's branch, keyed by
    /// `(nesting depth, position)` so nested spills do not share one.
    spills: HashMap<(usize, usize), LocalId>,
}

/// Lower one HIR function.
pub fn lower_function(function: &hir::Function) -> Func {
    let mut func = Func::new(function.qualname.clone());
    func.is_module_body = function.is_module_body;
    func.param_count = function.params.len();
    for name in &function.locals {
        func.local(name);
    }

    let entry = func.new_block(function.span.start);
    let mut lowerer = Lowerer {
        func,
        current: Some(entry),
        carried: Vec::new(),
        carry: vec![0],
        loops: Vec::new(),
        temporaries: HashMap::new(),
        depth: 0,
        spills: HashMap::new(),
    };
    lowerer.block(&function.body);
    lowerer.finish()
}

impl Lowerer {
    fn push(&mut self, inst: Inst) {
        if let Some(block) = self.current {
            self.func.block_mut(block).insts.push(inst);
        }
    }

    fn value(&mut self) -> ValueId {
        self.func.new_value()
    }

    /// Open a block at the current carry depth: it receives the enclosing
    /// iterators as its leading parameters, so any edge from here can reach it.
    fn new_block(&mut self, span: Span) -> BlockId {
        let block = self.func.new_block(span.start);
        for _ in 0..self.carried.len() {
            let param = self.func.new_value();
            self.func.block_mut(block).params.push(param);
        }
        debug_assert_eq!(self.carry.len(), block.0 as usize);
        self.carry.push(self.carried.len());
        block
    }

    /// Continue in `block`, picking its carried iterators back up from its
    /// parameters -- the same values under new names, which is what an edge
    /// means.
    fn enter(&mut self, block: BlockId) {
        let carry = self.carry[block.0 as usize];
        self.carried = self.func.block(block).params[..carry].to_vec();
        self.current = Some(block);
    }

    /// What every edge from the current block owes its target.
    fn edge_args(&self) -> Vec<ValueId> {
        self.carried.clone()
    }

    /// Terminate the current block, if there is one, and leave nothing current.
    fn terminate(&mut self, term: Terminator) {
        if let Some(block) = self.current.take() {
            self.func.block_mut(block).term = term;
        }
    }

    /// Terminate and continue in `next`, which is the shape every structured
    /// statement ends with.
    fn goto(&mut self, next: BlockId) {
        let args = self.edge_args();
        self.terminate(Terminator::Jump { target: next, args });
        self.enter(next);
    }

    fn constant(&mut self, value: Const) -> ValueId {
        let dst = self.value();
        self.push(Inst::Const { dst, value });
        dst
    }

    /// A slot for a value that has to survive a branch. Keyed by nesting depth
    /// so `a or (b and c)` uses two slots rather than one shared one.
    fn temporary(&mut self) -> LocalId {
        let depth = self.depth;
        if let Some(local) = self.temporaries.get(&depth) {
            return *local;
        }
        // The dot keeps these out of the Python namespace: no source name can
        // collide, so a slot named here can never shadow a variable.
        let local = self.func.local(&format!(".t{depth}"));
        self.temporaries.insert(depth, local);
        local
    }

    fn block(&mut self, stmts: &[hir::Stmt]) {
        for stmt in stmts {
            // Once a block has been terminated the rest of the suite is
            // unreachable, and emitting it would mean inventing a block no edge
            // reaches. CPython drops it too.
            if self.current.is_none() {
                return;
            }
            self.stmt(stmt);
        }
    }

    fn stmt(&mut self, stmt: &hir::Stmt) {
        match stmt {
            hir::Stmt::Pass => {}
            hir::Stmt::Expr(expr) => {
                self.expr(expr);
            }
            hir::Stmt::Assign {
                target, value, ..
            } => {
                let value = self.expr(value);
                self.store(target, value);
            }
            hir::Stmt::Return { value, .. } => {
                let value = match value {
                    Some(value) => self.expr(value),
                    None => self.constant(Const::None),
                };
                self.terminate(Terminator::Return(value));
            }
            hir::Stmt::If {
                test,
                then,
                orelse,
                span,
            } => self.if_stmt(test, then, orelse, *span),
            hir::Stmt::While { test, body, span } => self.while_stmt(test, body, *span),
            hir::Stmt::For {
                target,
                iterable,
                body,
                span,
            } => self.for_stmt(target, iterable, body, *span),
            // A `break` leaves the innermost loop, so it owes the exit only the
            // iterators that *outlive* the loop -- one fewer than the header
            // wants. `continue` owes the header all of them.
            hir::Stmt::Break(_) => {
                let Some(loop_) = self.loops.last() else {
                    // The parser rejects a `break` outside a loop, so this is
                    // unreachable rather than tolerated.
                    return;
                };
                let (target, arity) = (loop_.exit, loop_.exit_arity);
                let args = self.carried[..arity].to_vec();
                self.terminate(Terminator::Jump { target, args });
            }
            hir::Stmt::Continue(_) => {
                let Some(loop_) = self.loops.last() else {
                    return;
                };
                let (target, arity) = (loop_.header, loop_.header_arity);
                let args = self.carried[..arity].to_vec();
                self.terminate(Terminator::Jump { target, args });
            }
        }
    }

    fn if_stmt(&mut self, test: &hir::Expr, then: &[hir::Stmt], orelse: &[hir::Stmt], span: Span) {
        let cond = self.expr(test);
        let then_block = self.new_block(span);
        let else_block = self.new_block(span);
        let join = self.new_block(span);
        let args = self.edge_args();
        self.terminate(Terminator::Branch {
            cond,
            then_block,
            then_args: args.clone(),
            else_block,
            else_args: args,
        });

        self.enter(then_block);
        self.block(then);
        self.goto_if_live(join);

        self.enter(else_block);
        self.block(orelse);
        self.goto_if_live(join);

        self.enter(join);
    }

    /// Jump to `next` unless the arm already returned or jumped away. `finish`
    /// picks up a join left with no predecessors at all.
    fn goto_if_live(&mut self, next: BlockId) {
        if self.current.is_some() {
            self.goto(next);
        }
    }

    fn while_stmt(&mut self, test: &hir::Expr, body: &[hir::Stmt], span: Span) {
        let arity = self.carried.len();
        let header = self.new_block(span);
        let body_block = self.new_block(span);
        let exit = self.new_block(span);
        self.goto(header);

        // The test is re-evaluated on every iteration, so it lives in the
        // header rather than the preheader -- the back edge lands above it.
        let cond = self.expr(test);
        let args = self.edge_args();
        self.terminate(Terminator::Branch {
            cond,
            then_block: body_block,
            then_args: args.clone(),
            else_block: exit,
            else_args: args,
        });

        // A `while` introduces no iterator, so both its edges owe exactly what
        // the enclosing `for` loops already carry.
        self.loops.push(Loop {
            header,
            exit,
            header_arity: arity,
            exit_arity: arity,
        });
        self.enter(body_block);
        self.block(body);
        self.goto_if_live(header);
        self.loops.pop();

        self.enter(exit);
    }

    /// `for target in iterable:`.
    ///
    /// The iterator is the one value this lowerer threads through parameters
    /// rather than a slot, so the shape is worth spelling out. Three blocks are
    /// opened at the enclosing carry depth `n`; then the header takes one extra
    /// parameter for this loop's own iterator and the body takes two -- the
    /// iterator and, last, the element the step itself produces, which is the
    /// arity rule `ir::verify` enforces. Inside the body the carry is `n + 1`,
    /// so a nested block, a `continue` and the back edge all supply the
    /// iterator without anything else having to know it is there. The exit
    /// stays at `n`: past the loop, the iterator is dead.
    fn for_stmt(&mut self, target: &Place, iterable: &hir::Expr, body: &[hir::Stmt], span: Span) {
        let iterable = self.expr(iterable);
        let iter = self.value();
        self.push(Inst::GetIter { dst: iter, iterable });

        let outer = self.carried.len();
        let header = self.new_block(span);
        let body_block = self.new_block(span);
        let exit = self.new_block(span);

        let header_iter = self.func.new_value();
        self.func.block_mut(header).params.push(header_iter);
        let body_iter = self.func.new_value();
        let element = self.func.new_value();
        {
            let block = self.func.block_mut(body_block);
            block.params.push(body_iter);
            block.params.push(element);
        }
        self.carry[body_block.0 as usize] = outer + 1;

        let mut preheader_args = self.edge_args();
        preheader_args.push(iter);
        self.terminate(Terminator::Jump {
            target: header,
            args: preheader_args,
        });

        self.enter(header);
        let mut body_args = self.edge_args();
        body_args.push(header_iter);
        let exit_args = self.edge_args();
        self.terminate(Terminator::ForIter {
            iter: header_iter,
            element,
            body: body_block,
            body_args,
            exit,
            exit_args,
            exhausted: None,
        });

        self.loops.push(Loop {
            header,
            exit,
            header_arity: outer + 1,
            exit_arity: outer,
        });
        self.enter(body_block);
        self.store(target, element);
        self.block(body);
        if self.current.is_some() {
            let args = self.carried.clone();
            self.terminate(Terminator::Jump {
                target: header,
                args,
            });
        }
        self.loops.pop();

        self.enter(exit);
    }

    fn store(&mut self, target: &Place, val: ValueId) {
        match target {
            Place::Local(name) => {
                let local = self.func.local(name);
                self.push(Inst::StoreLocal { local, val });
            }
            Place::Global(name) => self.push(Inst::StoreGlobal {
                name: name.clone(),
                val,
            }),
        }
    }

    fn expr(&mut self, expr: &hir::Expr) -> ValueId {
        match expr {
            hir::Expr::Const(value, _) => {
                let value = match value {
                    hir::Const::None => Const::None,
                    hir::Const::Bool(value) => Const::Bool(*value),
                    hir::Const::Int(value) => Const::Int(*value),
                    hir::Const::BigInt(value) => Const::BigInt(value.clone()),
                    hir::Const::Float(value) => Const::Float(*value),
                    hir::Const::Str(value) => Const::Str(value.clone()),
                };
                self.constant(value)
            }
            hir::Expr::Load(place, _) => {
                let dst = self.value();
                match place {
                    Place::Local(name) => {
                        let local = self.func.local(name);
                        self.push(Inst::LoadLocal { dst, local });
                    }
                    Place::Global(name) => self.push(Inst::LoadGlobal {
                        dst,
                        name: name.clone(),
                    }),
                }
                dst
            }
            hir::Expr::Bin { op, lhs, rhs, span } => {
                let [lhs, rhs] = self.pair(lhs, rhs);
                let dst = self.value();
                let op = match op {
                    hir::BinOp::Add => BinOp::Add,
                    hir::BinOp::InPlace(s) => BinOp::from_symbol(s).unwrap(),
                    hir::BinOp::Sub => BinOp::Sub,
                    hir::BinOp::Mul => BinOp::Mul,
                    hir::BinOp::MatMul => BinOp::MatMul,
                    hir::BinOp::TrueDiv => BinOp::TrueDiv,
                    hir::BinOp::FloorDiv => BinOp::FloorDiv,
                    hir::BinOp::Mod => BinOp::Mod,
                    hir::BinOp::Pow => BinOp::Pow,
                    hir::BinOp::Shl => BinOp::Shl,
                    hir::BinOp::Shr => BinOp::Shr,
                };
                self.push(Inst::Bin {
                    dst,
                    op,
                    lhs,
                    rhs,
                    offset: span.start,
                });
                dst
            }
            hir::Expr::Un { op, val, .. } => {
                let val = self.expr(val);
                let dst = self.value();
                let op = match op {
                    hir::UnOp::Neg => UnOp::Neg,
                    hir::UnOp::Not => UnOp::Not,
                };
                self.push(Inst::Un { dst, op, val });
                dst
            }
            hir::Expr::Cmp { op, lhs, rhs, .. } => {
                let [lhs, rhs] = self.pair(lhs, rhs);
                let dst = self.value();
                let op = match op {
                    hir::CmpOp::Eq => CmpOp::Eq,
                    hir::CmpOp::Ne => CmpOp::Ne,
                    hir::CmpOp::Lt => CmpOp::Lt,
                    hir::CmpOp::Le => CmpOp::Le,
                    hir::CmpOp::Gt => CmpOp::Gt,
                    hir::CmpOp::Ge => CmpOp::Ge,
                    hir::CmpOp::Is => CmpOp::Is,
                    hir::CmpOp::IsNot => CmpOp::IsNot,
                    hir::CmpOp::In => CmpOp::In,
                    hir::CmpOp::NotIn => CmpOp::NotIn,
                };
                self.push(Inst::Cmp { dst, op, lhs, rhs });
                dst
            }
            hir::Expr::BoolOp { and, lhs, rhs, span } => self.bool_op(*and, lhs, rhs, *span),
            hir::Expr::IfExp {
                test,
                body,
                orelse,
                span,
            } => self.conditional(test, body, orelse, *span),
            hir::Expr::CallStatic { func, args, .. } => {
                let args = self.operands(args);
                let dst = self.value();
                self.push(Inst::CallStatic {
                    dst,
                    func: func.clone(),
                    args,
                    kwnames: Vec::new(),
                });
                dst
            }
            hir::Expr::CallBuiltin { builtin, args, .. } => {
                let args = self.operands(args);
                let dst = self.value();
                self.push(Inst::CallBuiltin {
                    dst,
                    builtin: *builtin,
                    args,
                    key: None,
                    reverse: None,
                    sep: None,
                    end: None,
                });
                dst
            }
            hir::Expr::Range {
                start, end, step, ..
            } => {
                let bounds =
                    self.operands(&[(**start).clone(), (**end).clone(), (**step).clone()]);
                let (start, end, step) = (bounds[0], bounds[1], bounds[2]);
                let dst = self.value();
                self.push(Inst::MakeRange {
                    dst,
                    start,
                    end,
                    step,
                });
                dst
            }
            hir::Expr::Set { items, .. } => {
                let items = self.operands(items);
                let dst = self.value();
                self.push(Inst::BuildSet { dst, items });
                dst
            }
            hir::Expr::Dict { pairs, .. } => {
                // Evaluate every key and value in source order, spilling operands
                // that must survive a short-circuit expression to local slots.
                let expressions: Vec<_> = pairs.iter().flat_map(|(k, v)| [k.clone(), v.clone()]).collect();
                let values = self.operands(&expressions);
                let pairs = values.chunks_exact(2).map(|p| (p[0], p[1])).collect();
                let dst = self.value();
                self.push(Inst::BuildMap { dst, pairs });
                dst
            }
            hir::Expr::Seq { items, tuple, .. } => {
                let items = self.operands(items);
                let dst = self.value();
                self.push(Inst::BuildSeq {
                    dst,
                    items,
                    tuple: *tuple,
                });
                dst
            }
            hir::Expr::Subscript {
                container, index, ..
            } => {
                let [container, index] = self.pair(container, index);
                let dst = self.value();
                self.push(Inst::Subscript {
                    dst,
                    container,
                    index,
                });
                dst
            }
        }
    }

    /// Evaluate a list of operands left to right, in one block if they will
    /// fit in one.
    ///
    /// They will not whenever one of them short-circuits: `print(a, b or c)`
    /// evaluates `a`, then opens blocks for the `or`, and the call that
    /// consumes both lands in the join -- where `a` is a value from a block
    /// codegen has already left behind. Every operand goes through a slot in
    /// that case, so all of them are read back in whichever block the call ends
    /// up in. The cost is a store and a load per operand that `mem2reg`
    /// removes, and it is paid only by the expressions that branch.
    /// `operands` for the two-operand case, which is most of them.
    fn pair(&mut self, lhs: &hir::Expr, rhs: &hir::Expr) -> [ValueId; 2] {
        if !branches(rhs) {
            let lhs = self.expr(lhs);
            let rhs = self.expr(rhs);
            return [lhs, rhs];
        }
        let values = self.operands(&[lhs.clone(), rhs.clone()]);
        [values[0], values[1]]
    }

    fn operands(&mut self, args: &[hir::Expr]) -> Vec<ValueId> {
        if !args.iter().any(branches) {
            return args.iter().map(|arg| self.expr(arg)).collect();
        }
        let depth = self.depth;
        self.depth += 1;
        let mut slots = Vec::with_capacity(args.len());
        for (index, arg) in args.iter().enumerate() {
            let value = self.expr(arg);
            let slot = match self.spills.get(&(depth, index)) {
                Some(slot) => *slot,
                None => {
                    let slot = self.func.local(&format!(".s{depth}_{index}"));
                    self.spills.insert((depth, index), slot);
                    slot
                }
            };
            self.push(Inst::StoreLocal { local: slot, val: value });
            slots.push(slot);
        }
        self.depth -= 1;
        slots
            .into_iter()
            .map(|local| {
                let dst = self.func.new_value();
                self.push(Inst::LoadLocal { dst, local });
                dst
            })
            .collect()
    }

    /// `a and b` / `a or b`, short-circuiting through a slot.
    ///
    /// The result differs per path, which is the one thing a parameterless
    /// block cannot carry -- so it goes in a temporary and is read back at the
    /// join. That is a store and a load LLVM removes; what it buys is that
    /// every block in this lowerer has the same, empty, parameter list.
    fn bool_op(&mut self, and: bool, lhs: &hir::Expr, rhs: &hir::Expr, span: Span) -> ValueId {
        let slot = self.temporary();
        let lhs = self.expr(lhs);
        self.push(Inst::StoreLocal { local: slot, val: lhs });

        let rhs_block = self.new_block(span);
        let join = self.new_block(span);
        // `and` continues to the right operand when the left is true; `or`
        // continues when it is false. One terminator, two orderings.
        let (then_block, else_block) = match and {
            true => (rhs_block, join),
            false => (join, rhs_block),
        };
        let args = self.edge_args();
        self.terminate(Terminator::Branch {
            cond: lhs,
            then_block,
            then_args: args.clone(),
            else_block,
            else_args: args,
        });

        self.enter(rhs_block);
        self.depth += 1;
        let rhs = self.expr(rhs);
        self.depth -= 1;
        self.push(Inst::StoreLocal { local: slot, val: rhs });
        self.goto(join);

        let dst = self.value();
        self.push(Inst::LoadLocal { dst, local: slot });
        dst
    }

    fn conditional(
        &mut self,
        test: &hir::Expr,
        body: &hir::Expr,
        orelse: &hir::Expr,
        span: Span,
    ) -> ValueId {
        let slot = self.temporary();
        let cond = self.expr(test);
        let then_block = self.new_block(span);
        let else_block = self.new_block(span);
        let join = self.new_block(span);
        let args = self.edge_args();
        self.terminate(Terminator::Branch {
            cond,
            then_block,
            then_args: args.clone(),
            else_block,
            else_args: args,
        });

        self.depth += 1;
        self.enter(then_block);
        let value = self.expr(body);
        self.push(Inst::StoreLocal { local: slot, val: value });
        self.goto(join);

        self.enter(else_block);
        let value = self.expr(orelse);
        self.push(Inst::StoreLocal { local: slot, val: value });
        self.goto(join);
        self.depth -= 1;

        let dst = self.value();
        self.push(Inst::LoadLocal { dst, local: slot });
        dst
    }

    /// Close the function: an implicit `return None` where control ran off the
    /// end, and the same for any block left unterminated.
    ///
    /// The second case is a join whose arms both returned -- `if c: return 1`
    /// / `else: return 2` leaves one behind. It is unreachable, so what it
    /// returns cannot matter; what does matter is that every block has a
    /// terminator, because that is a rule the verifier and codegen both assume.
    fn finish(mut self) -> Func {
        if let Some(block) = self.current.take() {
            let dst = self.func.new_value();
            let block = self.func.block_mut(block);
            block.insts.push(Inst::Const {
                dst,
                value: Const::None,
            });
            block.term = Terminator::Return(dst);
        }
        for index in 0..self.func.blocks.len() {
            if !matches!(self.func.blocks[index].term, Terminator::Unset) {
                continue;
            }
            let dst = self.func.new_value();
            let block = &mut self.func.blocks[index];
            block.insts.push(Inst::Const {
                dst,
                value: Const::None,
            });
            block.term = Terminator::Return(dst);
        }
        self.func
    }
}

/// Whether evaluating this expression opens a block -- which is to say, whether
/// a value computed before it survives to the block after it.
///
/// Only the short-circuiting forms do. Everything else is straight-line code,
/// however deeply nested, so the common expression pays nothing for this.
fn branches(expr: &hir::Expr) -> bool {
    match expr {
        hir::Expr::BoolOp { .. } | hir::Expr::IfExp { .. } => true,
        hir::Expr::Const(..) | hir::Expr::Load(..) => false,
        hir::Expr::Bin { lhs, rhs, .. } | hir::Expr::Cmp { lhs, rhs, .. } => {
            branches(lhs) || branches(rhs)
        }
        hir::Expr::Un { val, .. } => branches(val),
        hir::Expr::CallStatic { args, .. } | hir::Expr::CallBuiltin { args, .. } => {
            args.iter().any(branches)
        }
        hir::Expr::Range {
            start, end, step, ..
        } => branches(start) || branches(end) || branches(step),
        hir::Expr::Set { items, .. } | hir::Expr::Seq { items, .. } => items.iter().any(branches),
        hir::Expr::Dict { pairs, .. } => pairs.iter().any(|(k, v)| branches(k) || branches(v)),
        hir::Expr::Subscript {
            container, index, ..
        } => branches(container) || branches(index),
    }
}
