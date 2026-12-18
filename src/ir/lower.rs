//! Bytecode → IR.
//!
//! This lowers the *subset* it can prove it understands and refuses everything
//! else by name. Refusing is the point: a unit that does not lower keeps taking
//! the existing emitter path, so the pipeline can move over one construct at a
//! time with the suite green throughout.
//!
//! What is live across an edge becomes the target block's parameters, which is
//! how the bytecode's operand stack disappears: `edge` fixes a block's parameter
//! list the first time something reaches it, and every later edge has to agree
//! with it. Generators, `*args` and `try` are what remains outside the subset.

use crate::compiler::CodeUnit;
use crate::python_bridge::{ExceptionEntry, PyInstruction};
use serde_json::Value as JsonValue;
use std::collections::{BTreeSet, HashMap, HashSet};

use super::names::extract_name;
use super::symbols::{MemberShape, Symbols};
use super::types::{
    BinOp, BlockId, Builtin, CmpOp, Const, Func, Handler, Inst, StarCallee, Terminator, UnOp,
    ValueId,
};

/// Why a unit did not lower. Always names the construct, so the message is
/// usable as a diagnostic rather than only as a fallback signal.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct LowerError {
    pub unit: String,
    pub offset: Option<usize>,
    pub message: String,
}

impl std::fmt::Display for LowerError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self.offset {
            Some(offset) => write!(f, "{} at offset {offset}: {}", self.unit, self.message),
            None => write!(f, "{}: {}", self.unit, self.message),
        }
    }
}

/// Instructions with no effect on the model. `RESUME` and `PRECALL` are
/// bookkeeping, the rest are padding.
fn is_ignorable(opname: &str) -> bool {
    matches!(
        opname,
        "CACHE" | "EXTENDED_ARG" | "NOP" | "RESUME" | "PRECALL"
    )
}

fn is_conditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
            // `x is None` folded into the branch. CPython emits these instead
            // of `IS_OP` + `POP_JUMP_IF_*` whenever the operand is the literal
            // `None`, so a program that never writes `is` still reaches them --
            // `if x is None` is the ordinary spelling.
            | "POP_JUMP_IF_NONE"
            | "POP_JUMP_IF_NOT_NONE"
    )
}

/// Whether this conditional jump tests against `None` rather than truthiness.
fn tests_none(opname: &str) -> bool {
    matches!(opname, "POP_JUMP_IF_NONE" | "POP_JUMP_IF_NOT_NONE")
}

fn is_unconditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" | "JUMP_BACKWARD_NO_INTERRUPT"
    )
}

/// `FOR_ITER` ends its block: it steps the iterator and picks between the body
/// and the exit, so it is a terminator with two successors like a branch.
///
/// `SEND` is the same terminator with a deeper stack -- see `is_delegation` --
/// so it belongs here too: everything that reads this is asking "does this
/// opcode end a block with two successors", and the answer is the same.
fn is_iteration_step(opname: &str) -> bool {
    matches!(
        opname,
        "FOR_ITER" | "FOR_ITER_LIST" | "FOR_ITER_RANGE" | "SEND"
    )
}

/// `yield from`, which 3.12 lowers to a two-instruction loop: `SEND` steps the
/// sub-iterator and either falls through to a `YIELD_VALUE` that re-yields the
/// item, or jumps to `END_SEND` carrying the sub-iterator's *result*.
///
/// So both of its edges are one deeper than a `for` loop's: the exhausted side
/// leaves a value behind where a `for` leaves nothing.
fn is_delegation(opname: &str) -> bool {
    opname == "SEND"
}

fn is_return(opname: &str) -> bool {
    matches!(opname, "RETURN_VALUE" | "RETURN_CONST")
}

/// The opcodes that always transfer to a handler. Terminators like the returns:
/// control never falls out of them, so whatever follows starts a block.
fn is_raise(opname: &str) -> bool {
    matches!(opname, "RAISE_VARARGS" | "RERAISE")
}

/// Suspending a generator. A terminator because the function *returns* here:
/// what follows is where the next step resumes, which is a block of its own --
/// exactly the resume points the emitter's entry switch dispatches on.
fn is_suspend(opname: &str) -> bool {
    opname == "YIELD_VALUE"
}

/// Forwarding throw() into a delegated generator still requires injection.
fn trap_reason(instruction: &PyInstruction) -> Option<&'static str> {
    match instruction.opname.as_str() {
        "CLEANUP_THROW" => Some("pyib: generator.throw() is not supported"),
        _ => None,
    }
}

fn jump_target(instruction: &PyInstruction) -> Option<usize> {
    if let Some(target) = instruction.argval.as_u64() {
        return usize::try_from(target).ok();
    }
    instruction
        .argrepr
        .split_whitespace()
        .last()
        .and_then(|value| value.parse::<usize>().ok())
}

fn name_of(instruction: &PyInstruction) -> Option<String> {
    instruction.argval.as_str().map(str::to_owned)
}

/// Whether this unit is a class body.
///
/// Worth detecting because the compile loop never emits one -- `collect_classes`
/// has already read what matters, and its `LOAD_NAME __name__` has no native
/// meaning -- so lowering one would be effort spent on a unit that is thrown
/// away. Leaving them in the count made class bodies look like the largest
/// remaining group of unlowered units, all of them `LOAD_NAME`, when supporting
/// that would have unlocked nothing at all.
///
/// The marker is `__qualname__`: CPython opens every class body by storing it,
/// and nothing else does.
/// A class body: the unit that assigns `__qualname__` and the methods.
///
/// `collect_classes` reads what matters at compile time and the compile loop
/// then skips the unit, so nothing is generated for it on either path.
/// `Program::lower` asks this *before* lowering, so a class body is recorded as
/// skipped rather than counted among the refusals to work down. The guard below
/// stays for anything reaching the lowerer directly.
pub fn is_class_body(unit: &CodeUnit) -> bool {
    unit.instructions.iter().any(|instruction| {
        instruction.opname == "STORE_NAME"
            && instruction.argval.as_str() == Some("__qualname__")
    })
}

/// Whether this opcode reaches a module-level binding rather than a local.
///
/// The same rule `collect_unit_global_names` applies, and deliberately the same
/// shape: CPython has already decided, so the opcode is exact. `*_GLOBAL` always
/// is one; `*_NAME` is one only in a module body, where there are no locals to
/// confuse it with. A `LOAD_NAME` anywhere else is a scope this does not model.
fn binds_a_global(unit: &CodeUnit, opname: &str) -> bool {
    match opname {
        "LOAD_GLOBAL" | "STORE_GLOBAL" => true,
        "LOAD_NAME" | "STORE_NAME" => unit.is_module_body,
        _ => false,
    }
}

/// Whether any instruction of the unit binds `name` -- the check that keeps a
/// compile-time spelling like `__name__` from shadowing a global the program
/// really wrote.
fn binds_name(unit: &CodeUnit, name: &str) -> bool {
    unit.instructions.iter().any(|instruction| {
        matches!(
            instruction.opname.as_str(),
            "STORE_NAME" | "STORE_GLOBAL" | "STORE_FAST"
        ) && name_of(instruction).is_some_and(|bound| bound == name)
    })
}

/// A pending callee, mirroring the emitter's `call_targets`.
///
/// `PUSH_NULL` marks that a call is coming before the callable is known, and in
/// 3.12 a `LOAD_GLOBAL` with the NULL bit does both at once -- so a resolving
/// load *replaces* an unresolved marker rather than pushing a second one.
#[derive(Clone, PartialEq, Eq, Debug)]
enum Callee {
    Unresolved,
    Static(String),
    /// `super().name(...)`. The receiver stays on the value stack beneath the
    /// arguments, exactly as `Method` leaves it -- the difference is where the
    /// member is looked up, which codegen decides.
    Super(String),
    Builtin(Builtin),
    Class(String),
    /// `LOAD_BUILD_CLASS`. Its static layout is already known; the call yields
    /// the real native class value for decorators and the following binding.
    BuildClass,
    /// `range(...)`, which becomes `MakeRange` rather than a call.
    Range,
    /// `obj.name(...)`. The receiver stays on the value stack beneath the
    /// arguments, exactly as the emitter leaves it.
    Method(String),
    /// A module named by `import m`, waiting for the `LOAD_ATTR` that picks a
    /// member out of it.
    ///
    /// It rides the callee stack rather than the value stack for the reason the
    /// emitter puts it there: a module is not a value pyib can carry, and the
    /// attribute load that follows resolves to whatever the member *is* -- a
    /// function, a class, a global, or a constant.
    ModuleRef(String),
    /// `os.path.join(...)`: a builtin module's function, named qualified.
    Stdlib(String),
    /// The `__exit__` call a `with` block ends with. The manager sits on the
    /// value stack under the three `None`s CPython passes it.
    ContextExit,
    /// An exception class already pushed as a value: the callee sits on the
    /// value stack beneath the arguments, which is where the emitter leaves it
    /// too. `ValueError("x")` reaches its `CALL` this way.
    ExcClassValue,
    /// The builtin `object`, loaded only as the receiver of the
    /// `__setattr__` named next; a placeholder value sits on the stack for
    /// it. Any other use of `object` is still refused at its load.
    ObjectType,
    /// `object.__setattr__(obj, name, value)`: the raw store, which runs no
    /// class's `__setattr__`. The three arguments are ordinary values.
    ObjectSetattr,
    /// `assert x, "why"`. `LOAD_ASSERTION_ERROR` pushes the class with no
    /// `PUSH_NULL`, and CPython passes the message in the self slot, so the
    /// `CALL` that follows has an argument count of 0 with the message still on
    /// the stack above the class -- a shape `ExcClassValue`'s `CALL 0` would
    /// read as a message-less `raise Cls()` and pop wrongly.
    AssertionError,
}

impl Callee {
    /// How many of CPython's stack slots this pending callee stands for.
    ///
    /// The IR keeps these on `lowering.callees`; CPython keeps them on the value
    /// stack, and an exception entry's `depth` counts them. `PUSH_NULL` alone is
    /// the NULL marker, one slot. Every resolved callee *replaced* that marker --
    /// the NULL and the callable are the two slots one callee-stack entry
    /// stands for. `BuildClass` is the same two: `PUSH_NULL` then
    /// `LOAD_BUILD_CLASS`, with the marker consumed. `ModuleRef` is the odd one
    /// out only in that the callable is still unknown -- it occupies the NULL
    /// and the not-yet-loaded module, which is two slots either way.
    ///
    /// The two shapes that push their callable as a *value* are the exceptions
    /// to the two-slot rule. `ExcClassValue` replaces only the NULL -- the class
    /// itself travels as a value -- so it is one slot. `ContextExit` and
    /// `AssertionError` push no NULL at all, so their whole CPython presence is
    /// already a value and they stand for zero slots.
    fn cpython_slots(&self) -> usize {
        match self {
            Callee::Unresolved => 1,
            Callee::ExcClassValue => 1,
            Callee::ContextExit | Callee::AssertionError => 0,
            _ => 2,
        }
    }
}

/// A callee waiting for its `CALL`, and where it sits relative to the value
/// stack.
///
/// The height is what makes CPython's stack index recoverable: CPython keeps
/// the `NULL` and the callable on one stack with the values, and this lowerer
/// keeps them on two. A handler's `depth` counts CPython's slots, so mapping it
/// back to `stack[..k]` needs to know how many pending callees lie *below* each
/// value-stack position -- which is the record `value_height` keeps.
#[derive(Clone, PartialEq, Eq, Debug)]
struct PendingCallee {
    callee: Callee,
    /// `stack.len()` when it was pushed.
    value_height: usize,
}

/// The IR value-stack index that CPython would call depth `depth`, or `None`
/// when `depth` lands inside a pending callee's own slots.
///
/// CPython's slot at value-stack index `k` is `k` plus the slots of every
/// pending callee that lies below it -- callees pushed before that value are
/// below it on the single stack. The handler inherits the bottom `depth`
/// CPython slots, so `k` is the number of real values those comprise. When
/// `depth` falls in the middle of one callee's `cpython_slots()` -- the NULL
/// alone, without the callable that must follow it -- no `k` matches and the
/// mapping has no answer.
///
/// A pending callee whose height is `h` sits *between* the values at height
/// `h-1` and `h` (it was pushed when the stack had `h` entries), so it lies
/// below IR index `k` exactly when `h < k`.
fn ir_index_for_depth(
    stack_len: usize,
    callees: &[PendingCallee],
    depth: usize,
) -> Option<usize> {
    (0..=stack_len).find(|&k| {
        let below: usize = callees
            .iter()
            .filter(|pending| pending.value_height < k)
            .map(|pending| pending.callee.cpython_slots())
            .sum();
        k + below == depth
    })
}

/// A genexp a `MAKE_FUNCTION` built, waiting for the `CALL 0` that builds its
/// generator.
#[derive(Clone, PartialEq, Eq, Debug)]
struct PendingGenexp {
    /// The value the `MakeFunction` pushed.
    value: ValueId,
    /// The unit the generator's body lives in.
    func: String,
    /// The cell tuple of a genexp that closes over its scope: passed as the
    /// body's `.closure` parameter, after the iterable.
    cells: Option<ValueId>,
}

/// `xs[a:b:c]`'s three operands, as values rather than as a slice object.
#[derive(Clone, Copy)]
struct PendingSlice {
    start: ValueId,
    end: ValueId,
    step: ValueId,
    start_none: bool,
    end_none: bool,
    step_none: bool,
}

struct Lowering<'a> {
    unit: &'a CodeUnit,
    functions: &'a HashSet<String>,
    classes: &'a HashSet<String>,
    /// Whole-program name resolution, for the questions a bare-name set cannot
    /// answer: which names are modules, and what a member of one is.
    symbols: &'a Symbols,
    func: Func,
    /// Values live on the operand stack within the current block.
    stack: Vec<ValueId>,
    callees: Vec<PendingCallee>,
    /// Each block's parameter list, fixed by whichever edge reached it first.
    /// `None` until then; the entry starts as an empty list because a function
    /// begins with nothing on the stack.
    entry_params: Vec<Option<Vec<ValueId>>>,
    /// The pending callees at each block's entry.
    ///
    /// A callee is compile-time information, not a value, so it cannot ride an
    /// edge as an argument -- but it still has to survive one. `abs(x if c else
    /// y)` loads `abs` before the branch and calls it after the merge, so
    /// clearing this per block lost the callee and the call came out
    /// unresolved. Propagated exactly like `entry_params`.
    entry_callees: Vec<Option<Vec<PendingCallee>>>,
    /// Names set by a `KW_NAMES`, waiting for the `CALL` they belong to.
    ///
    /// Not propagated along edges the way callees are, because CPython emits
    /// `KW_NAMES` immediately before its call -- nothing can come between them,
    /// let alone a branch. Anything still pending when the block ends means
    /// that assumption was wrong, and the block refuses rather than letting the
    /// names drift onto a later call.
    pending_kwnames: Option<Vec<String>>,
    /// The parts of a `BUILD_SLICE`, waiting for the subscript that consumes
    /// them. Keyed by the placeholder pushed in the slice's place, so a slice
    /// that goes anywhere *other* than straight into a subscript is refused
    /// rather than silently read as a number.
    pending_slice: Option<(ValueId, PendingSlice)>,
    /// The instruction just lowered left a class *callee* (`C` in `C(...)`
    /// or `C.m(...)`). Only then does an attribute load that follows read the
    /// class as its receiver; a class callee further back belongs to an
    /// enclosing call (`Ex(D.norm(t))`).
    fresh_class_callee: bool,
    /// Every `BUILD_SLICE` placeholder in this block, so a `BUILD_TUPLE` of
    /// them -- the `w[:, a:b]` shape, where the slices are built one after
    /// another and only then joined -- can recover each one's parts.
    slice_parts: HashMap<ValueId, PendingSlice>,
    /// A tuple index that holds at least one slice, by the placeholder pushed
    /// in its place: the `items`/`slices` of the `IndexTuple` the subscript
    /// after it becomes. Any other consumer of the placeholder is refused.
    index_tuples: HashMap<ValueId, (Vec<ValueId>, Vec<bool>)>,
    /// Values that are the `...` constant (the bridge tags it; it loads as the
    /// string `"Ellipsis"`, which is what printing it shows). In an index
    /// tuple each becomes an Ellipsis axis -- see `Inst::IndexTuple`.
    ellipsis_values: std::collections::HashSet<ValueId>,
    /// A folded tuple constant holding `...` (`x[..., None]` is one
    /// `LOAD_CONST`), by its value: the elements, for the subscript to expand.
    ellipsis_tuples: HashMap<ValueId, Vec<Const>>,
    /// Names this unit made a *cell* for, with `MAKE_CELL`.
    ///
    /// A cell is a one-element list living in the ordinary local slot of that
    /// name, so a `LOAD_DEREF` of one of these reads through the local; a
    /// `LOAD_DEREF` of anything else names a variable of an *enclosing* scope
    /// and reads through the closure this unit was called with. The two index
    /// spaces CPython uses for them (`co_cellvars` then `co_freevars`) never
    /// have to be reconstructed, because the instruction carries the name.
    cells: HashSet<String>,
    /// The genexps this unit has `MAKE_FUNCTION`d and not yet called.
    ///
    /// CPython builds a generator expression as a nested unit and calls it
    /// immediately: `MAKE_FUNCTION`, the outermost iterable, `GET_ITER`,
    /// `CALL 0`. That call belongs to the genexp rather than to whatever callee
    /// is pending -- which is the *enclosing* consumer's (`sum`), or the NULL
    /// marker a module-level genexp pushes -- so the construction is recorded
    /// here and closed at its call. A stack, because one genexp's iterable can
    /// be another genexp, whose construction nests inside this one's.
    pending_genexp: Vec<PendingGenexp>,
    /// The iterators a `GET_ITER` produced in this unit.
    ///
    /// Every `FOR_ITER` follows a `GET_ITER` except the one inside a genexp
    /// body, which drives the `.0` parameter the caller iterated already. This
    /// set tells the two apart.
    iter_values: BTreeSet<ValueId>,
    /// How many `MAKE_FUNCTION`s each resolved unit name has seen.
    ///
    /// Sibling genexps share one qualname and the bridge suffixes the repeats;
    /// this is how a `MAKE_FUNCTION` asks for its own instance. See
    /// `resolve_unit_instance`.
    unit_instances: HashMap<String, usize>,
}

/// The local a closure body keeps its cells in. Not a Python identifier, so it
/// cannot collide with one.
const CLOSURE_LOCAL: &str = ".closure";

impl<'a> Lowering<'a> {
    /// Whether this unit receives its closure as the `.closure` parameter
    /// (a genexp closing over its scope; see `convert_code` in the bridge).
    fn closure_is_parameter(&self) -> bool {
        self.unit.is_generator && self.unit.varnames.iter().any(|name| name == CLOSURE_LOCAL)
    }

    /// The cell a `LOAD_DEREF`/`STORE_DEREF` of `name` reads through.
    ///
    /// Two cases and one rule: a name this unit made a cell for lives in its
    /// own local, and any other name belongs to an enclosing scope and arrives
    /// in the closure. `co_freevars` gives the slot, and it is the *only* thing
    /// about a closure that cannot be read off this unit's own bytecode --
    /// which is why the bridge carries it.
    ///
    /// The `+ 1` is the function index the closure list carries in front of its
    /// cells; see `TAG_CLOSURE`.
    fn emit_cell_lookup(
        &mut self,
        block: BlockId,
        instruction: &PyInstruction,
        name: &str,
    ) -> Result<ValueId, LowerError> {
        if self.cells.contains(name) {
            let local = self.func.local(name);
            let dst = self.func.new_value();
            self.func.block_mut(block).insts.push(Inst::LoadLocal { dst, local });
            return Ok(dst);
        }
        let Some(slot) = self.unit.freevars.iter().position(|free| free == name) else {
            return Err(self.refuse(
                Some(instruction),
                format!("'{name}' is neither a cell of this function nor one it closes over"),
            ));
        };
        let local = self.func.local(CLOSURE_LOCAL);
        let closure = self.func.new_value();
        self.func.block_mut(block).insts.push(Inst::LoadLocal { dst: closure, local });
        // A genexp's closure is its parameter: the bare cell tuple, with no
        // function index in front.
        let offset = if self.closure_is_parameter() { 0 } else { 1 };
        let index = self.func.new_value();
        self.func.block_mut(block).insts.push(Inst::Const {
            dst: index,
            value: Const::Int(slot as i64 + offset),
        });
        let cell = self.func.new_value();
        self.func.block_mut(block).insts.push(Inst::Subscript {
            dst: cell,
            container: closure,
            index,
        });
        Ok(cell)
    }

    fn refuse(&self, instruction: Option<&PyInstruction>, message: impl Into<String>) -> LowerError {
        LowerError {
            unit: self.unit.name.clone(),
            offset: instruction.map(|i| i.offset),
            message: message.into(),
        }
    }

    fn push(&mut self, value: ValueId) {
        self.stack.push(value);
    }

    /// Record a pending callee, at its height above the current value stack.
    fn push_callee(&mut self, callee: Callee) {
        self.fresh_class_callee = matches!(callee, Callee::Class(_));
        self.callees.push(PendingCallee {
            callee,
            value_height: self.stack.len(),
        });
    }

    /// Whether `name` is bound as a variable in this unit.
    ///
    /// A local slot (`varnames`) or a module global with storage is a value a
    /// load reads, not a callable or constructor that happens to share the
    /// name -- the same shadowing the `functions` and `classes` sets above
    /// already implement, for the names a plain assignment binds. The module
    /// global half is whole-program: a `LOAD_GLOBAL` in a function reads a
    /// global the module body or a `global` declaration assigned.
    fn is_bound_name(&self, name: &str) -> bool {
        self.unit.varnames.iter().any(|local| local == name)
            || self
                .symbols
                .is_module_global(&self.symbols.resolve(&self.unit.module, name))
    }

    /// Take the top pending callee, returning just the `Callee`.
    fn pop_callee(&mut self) -> Option<Callee> {
        self.callees.pop().map(|pending| pending.callee)
    }

    /// The top pending callee, without consuming it.
    fn last_callee(&self) -> Option<&Callee> {
        self.callees.last().map(|pending| &pending.callee)
    }

    fn pending_call_here(&self) -> bool {
        self.callees.last().is_some_and(|pending| {
            pending.callee == Callee::Unresolved && pending.value_height == self.stack.len()
        })
    }

    fn pop(&mut self, instruction: &PyInstruction) -> Result<ValueId, LowerError> {
        if let Some(value) = self.stack.pop() {
            return Ok(value);
        }
        // An empty value stack with a callee still pending is not a stack bug:
        // it is a name pyib resolves to something *callable* being used as an
        // ordinary value. `LOAD_GLOBAL Cat` pushes a pending callee rather than
        // a value, which is right for `Cat(...)` and leaves `return Cat` with
        // nothing to pop.
        //
        // Saying so matters for the worklist as much as for the reader:
        // "operand stack underflowed" reads like the lowerer miscounting and
        // sent `class_values:pick` to the top of the list as a suspected bug,
        // when it is one more unit wanting the same feature the other five in
        // that program want.
        let pending = match self.callees.last().map(|pending| &pending.callee) {
            Some(Callee::Class(name)) => Some(format!("class '{name}'")),
            Some(Callee::Builtin(builtin)) => Some(format!("builtin '{}'", builtin.name())),
            Some(Callee::Range) => Some("'range'".to_owned()),
            _ => None,
        };
        Err(match pending {
            Some(what) => self.refuse(
                Some(instruction),
                format!("{what} is used as a value, which needs an indirect call"),
            ),
            None => self.refuse(Some(instruction), "operand stack underflowed"),
        })
    }

    /// Record an edge into `target` carrying `args`, fixing the target's
    /// parameter list if this is the first edge to reach it.
    ///
    /// Blocks are lowered in reverse postorder, so a target is only reached
    /// here before it is lowered, or through a back edge after it already has
    /// its parameters. Either way the arity has to agree: CPython leaves the
    /// same stack depth on every path to a given offset, so a disagreement
    /// means this lowerer has miscounted rather than that the program is odd.
    fn edge(
        &mut self,
        target: BlockId,
        args: &[ValueId],
        instruction: Option<&PyInstruction>,
    ) -> Result<(), LowerError> {
        match &self.entry_params[target.0 as usize] {
            Some(existing) if existing.len() != args.len() => Err(self.refuse(
                instruction,
                format!(
                    "bb{} is entered with {} value(s) on one path and {} on another",
                    target.0,
                    existing.len(),
                    args.len()
                ),
            )),
            Some(_) => Ok(()),
            None => {
                let params: Vec<ValueId> = (0..args.len()).map(|_| self.func.new_value()).collect();
                self.entry_params[target.0 as usize] = Some(params);
                Ok(())
            }
        }?;

        // The pending callees travel with the edge. CPython leaves the same
        // call state at a given offset on every path, so a disagreement means
        // this lowerer has miscounted rather than that the program is odd.
        match &self.entry_callees[target.0 as usize] {
            Some(existing) if existing != &self.callees => Err(self.refuse(
                instruction,
                format!("bb{} is entered with two different pending calls", target.0),
            )),
            Some(_) => Ok(()),
            None => {
                self.entry_callees[target.0 as usize] = Some(self.callees.clone());
                Ok(())
            }
        }
    }
}

/// Blocks in reverse postorder from the entry.
///
/// The order is what makes single-pass lowering work: every block except a loop
/// header is reached after a predecessor has fixed its parameter list, and a
/// loop header is reached by its forward edge before its back edge. Iterative
/// rather than recursive, because a long `elif` chain is a deep CFG and this
/// runs on untrusted input.
fn reverse_postorder(successors: &[Vec<BlockId>]) -> Vec<BlockId> {
    let mut visited = vec![false; successors.len()];
    let mut postorder = Vec::new();
    if successors.is_empty() {
        return postorder;
    }
    visited[0] = true;
    let mut stack = vec![(BlockId(0), 0usize)];
    while let Some((block, next_index)) = stack.pop() {
        let index = block.0 as usize;
        if next_index < successors[index].len() {
            stack.push((block, next_index + 1));
            let successor = successors[index][next_index];
            if !visited[successor.0 as usize] {
                visited[successor.0 as usize] = true;
                stack.push((successor, 0));
            }
        } else {
            postorder.push(block);
        }
    }
    postorder.reverse();
    postorder
}

/// Resolve `source.name`, where `source` is a module a `LOAD_ATTR` reached
/// through a module reference.
///
/// The same order `emit_load_attr` resolves in, and it has to be the same: a
/// submodule first (`os.path`, `pkg.sub`), then a member of a *local* module
/// through the alias map, then a member of a builtin one from the registry. A
/// member the two paths would answer differently is a program that compiles two
/// ways.
fn lower_module_member(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    source: &str,
    name: &str,
) -> Result<(), LowerError> {
    // `pkg.sub.thing`: `import pkg.sub` binds only `pkg`, so the submodule is
    // reached by attribute access. Leave a fresh marker and let the next load
    // resolve the member, which is how `os.path.join` chains too.
    let nested = format!("{source}.{name}");
    if lowering.last_callee() == Some(&Callee::BuildClass)
        && matches!(nested.as_str(), "threading.local" | "_thread._local")
    {
        let dst = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::Const { dst, value: Const::Int(0) });
        lowering.push(dst);
        return Ok(());
    }
    if lowering.symbols.is_module(&nested) {
        lowering.push_callee(Callee::ModuleRef(nested));
        return Ok(());
    }

    // Through `resolve`, not a bare qualification: the member may be one the
    // module imported rather than defined, and reading `pkg.f` where `pkg` did
    // `from .impl import f` has to follow that alias.
    // A member that *is* the callable consumes the `PUSH_NULL` marker under the
    // module reference, the way any resolving load does. Leaving it stranded
    // made the enclosing call pop it instead of its own callee, so
    // `print(os.getenv("HOME"))` refused for an indirect call it does not have.
    // A member that is only a *value* leaves the marker alone -- the call it
    // heads is genuinely indirect, and that is what the refusal is for.
    //
    // Only for a plain attribute load. A method-form load (`LOAD_METHOD`, or
    // `LOAD_ATTR` with bit 0 set) supplies its own NULL slot, so a marker
    // under it belongs to an enclosing call: `nn.ReLU()(x)` is
    // `PUSH_NULL; LOAD nn; LOAD_METHOD ReLU; CALL 0; LOAD x; CALL 1`, and
    // taking the marker there left the outer call without its callee.
    let method_form = instruction.opname == "LOAD_METHOD"
        || instruction.arg.is_some_and(|arg| arg & 1 == 1);
    let take_marker = |lowering: &mut Lowering<'_>| {
        if !method_form && lowering.last_callee() == Some(&Callee::Unresolved) {
            lowering.callees.pop();
        }
    };

    let qualified = lowering.symbols.resolve(source, name);
    let bare = qualified.rsplit(':').next().unwrap_or(name).to_owned();
    if lowering.functions.contains(&bare) && lowering.symbols.is_static_callee(&qualified) {
        take_marker(lowering);
        lowering.push_callee(Callee::Static(qualified));
        return Ok(());
    }
    if lowering.symbols.is_class(&qualified) && !lowering.symbols.is_module_global(&qualified) {
        if lowering.last_callee() == Some(&Callee::BuildClass) {
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ClassRef {
                dst,
                name: qualified,
            });
            lowering.push(dst);
            return Ok(());
        }
        take_marker(lowering);
        lowering.push_callee(Callee::Class(qualified));
        return Ok(());
    }
    if lowering.symbols.is_module_global(&qualified) {
        let dst = lowering.func.new_value();
        lowering
            .func
            .block_mut(block)
            .insts
            .push(Inst::LoadGlobal { dst, name: qualified.clone() });
        if lowering.symbols.is_class(&qualified) {
            lowering.func.block_mut(block).insts.push(Inst::CheckBound { val: dst, name: qualified });
        }
        lowering.push(dst);
        return Ok(());
    }
    match lowering.symbols.builtin_member(&nested) {
        // A callable resolves at its load site, exactly as `print` does.
        Some(MemberShape::Callable(_)) => {
            take_marker(lowering);
            lowering.push_callee(Callee::Stdlib(nested));
            Ok(())
        }
        Some(MemberShape::Value(tag)) => {
            // 3.13+ normalizes LOAD_ATTR/PUSH_NULL into the method bit.
            // A callable value still needs its own indirect-call marker.
            if instruction.opname == "LOAD_METHOD" || instruction.arg.is_some_and(|arg| arg & 1 == 1) {
                lowering.push_callee(Callee::Unresolved);
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ModuleMember {
                dst,
                qualified: nested,
                tag,
            });
            lowering.push(dst);
            Ok(())
        }
        // Everything the registry does not carry, including a member of a
        // module pyib could not build. The emitter reports the same thing, and
        // reports it better -- it knows whether the module exists.
        None => Err(lowering.refuse(
            Some(instruction),
            format!("module '{source}' has no member '{name}' this can resolve"),
        )),
    }
}

/// Move every jump target forward onto an instruction that survived the filter
/// above.
///
/// The filter drops `NOP`, and `pruning.rs` rewrites a provably-dead branch to
/// `NOP` *in place* precisely so that offsets keep meaning what they meant --
/// the emitter walks the padded stream and falls through them. This lowerer does
/// not keep them, so a jump landing on one resolved to no block at all and the
/// whole unit was refused with "jump target is not a block leader". Falling
/// through a run of `NOP`s is what the emitter does, so the settled target is
/// the first surviving instruction at or after the original.
///
/// A target past the last surviving instruction is left alone, and lowering
/// refuses it: there is no fallthrough to name.
fn settle_jump_targets(instructions: &mut [PyInstruction]) {
    let surviving: BTreeSet<usize> = instructions
        .iter()
        .map(|instruction| instruction.offset)
        .collect();
    for instruction in instructions.iter_mut() {
        let opname = instruction.opname.as_str();
        if !is_conditional_jump(opname) && !is_unconditional_jump(opname) && !is_iteration_step(opname)
        {
            continue;
        }
        let Some(target) = jump_target(instruction) else {
            continue;
        };
        if let Some(&settled) = surviving.range(target..).next() {
            instruction.argval = JsonValue::from(settled as u64);
        }
    }
}

/// Block leaders: the entry, every jump target, whatever follows a terminator,
/// every handler target, and every offset where the covering exception entry
/// changes.
pub(crate) fn leaders(
    instructions: &[PyInstruction],
    exception_table: &[ExceptionEntry],
) -> BTreeSet<usize> {
    let mut out = BTreeSet::new();
    if let Some(first) = instructions.first() {
        out.insert(first.offset);
    }
    for (index, instruction) in instructions.iter().enumerate() {
        let opname = instruction.opname.as_str();
        let terminates = is_conditional_jump(opname)
            || is_unconditional_jump(opname)
            || is_iteration_step(opname)
            || is_return(opname)
            || is_raise(opname)
            || is_suspend(opname);
        if is_conditional_jump(opname) || is_unconditional_jump(opname) || is_iteration_step(opname)
        {
            if let Some(target) = jump_target(instruction) {
                out.insert(target);
            }
        }
        if terminates {
            if let Some(next) = instructions.get(index + 1) {
                out.insert(next.offset);
            }
        }
        // Where the covering entry changes, a block ends -- because the handler
        // a raise transfers to hangs off the *block*, so a block whose halves
        // are covered by different entries would have two of them.
        //
        // This is the whole of what "the ranges have to align with block
        // boundaries" turns out to require: not that a range *be* a block, only
        // that no block straddle a change. Measured over the tables in `tests/`
        // it splits 404 runs into 635 (DESIGN.md, *Exceptions in the IR*).
        if index > 0 {
            let previous = covering_entry(exception_table, instructions[index - 1].offset);
            if covering_entry(exception_table, instruction.offset) != previous {
                out.insert(instruction.offset);
            }
        }
    }
    // A handler is entered from the table rather than from a jump, so nothing
    // above would make it a leader -- and measured over `tests/`, no handler
    // target is *also* a jump target, so this is the only thing that does.
    for entry in exception_table {
        out.insert(entry.target);
    }
    out
}

/// The innermost exception-table entry covering `offset`: the handler a raise
/// there transfers to, and the one whose `depth` says what that handler
/// inherits.
///
/// Innermost by range width, which is how CPython orders nested `try`s: an
/// inner handler's range is contained in the outer one's, so the shorter range
/// is the nearer handler.
///
/// The emitter's `covering_entry` delegates here. Which entry covers an offset
/// is a fact about the bytecode rather than about either back end, and the two
/// paths answering it differently would put a raise in the wrong handler --
/// a difference no differential test could see, because both paths would run
/// *some* handler.
pub fn covering_entry(table: &[ExceptionEntry], offset: usize) -> Option<&ExceptionEntry> {
    table
        .iter()
        .filter(|entry| offset >= entry.start && offset < entry.end)
        .min_by_key(|entry| entry.end - entry.start)
}

/// Opcodes `lower_inst` and the terminator handling between them accept.
///
/// Kept beside them rather than derived from them, which is a real duplication:
/// `blockers` below is only a planning aid, and the check that it has not
/// drifted is empirical -- a unit with no blockers must lower, which the
/// `PYIB_EMIT_IR` report flags when it does not.
fn is_supported_opcode(opname: &str) -> bool {
    if is_ignorable(opname)
        || is_conditional_jump(opname)
        || is_unconditional_jump(opname)
        || is_return(opname)
    {
        return true;
    }
    matches!(
        opname,
        "LOAD_CONST"
            | "LOAD_SMALL_INT"
            | "PUSH_NULL"
            | "LOAD_FAST"
            | "LOAD_NAME"
            | "LOAD_GLOBAL"
            | "STORE_FAST"
            | "STORE_NAME"
            | "STORE_GLOBAL"
            | "BINARY_OP"
            | "BINARY_ADD"
            | "BINARY_SUBTRACT"
            | "BINARY_MULTIPLY"
            | "BINARY_FLOOR_DIVIDE"
            | "BINARY_MODULO"
            | "COMPARE_OP"
            | "UNARY_NEGATIVE"
            | "UNARY_NOT"
            | "POP_TOP"
            | "DELETE_NAME"
            | "DELETE_GLOBAL"
            | "DELETE_FAST"
            | "YIELD_VALUE"
            | "CLEANUP_THROW"
            | "CALL_INTRINSIC_1"
            | "RETURN_GENERATOR"
            | "BEFORE_WITH"
            | "WITH_EXCEPT_START"
            | "WITH_EXCEPT_EXIT"
            | "PUSH_EXC_INFO"
            | "POP_EXCEPT"
            | "CHECK_EXC_MATCH"
            | "LOAD_ASSERTION_ERROR"
            | "LOAD_FAST_AND_CLEAR"
            | "LIST_APPEND"
            | "RAISE_VARARGS"
            | "RERAISE"
            | "KW_NAMES"
            | "COPY"
            | "SWAP"
            | "UNPACK_SEQUENCE"
            | "UNPACK_EX"
            | "CALL"
            | "CALL_FUNCTION"
            | "CALL_METHOD"
            | "MAKE_FUNCTION"
            | "SOURCE_MAKE_GENERATOR"
            | "LOAD_ATTR"
            | "LOAD_METHOD"
            | "STORE_ATTR"
            | "DELETE_ATTR"
            | "GET_ITER"
            | "GET_YIELD_FROM_ITER"
            | "END_FOR"
            | "FOR_ITER"
            | "SEND"
            | "END_SEND"
            | "BUILD_LIST"
            | "BUILD_TUPLE"
            | "BUILD_MAP"
            | "BUILD_SET"
            | "MAP_ADD"
            | "SET_ADD"
            | "SET_UPDATE"
            | "LIST_EXTEND"
            | "BINARY_SUBSCR"
            | "BUILD_SLICE"
            | "CALL_FUNCTION_EX"
            | "DICT_MERGE"
            | "DICT_UPDATE"
            | "STORE_SUBSCR"
            | "DELETE_SUBSCR"
            | "BUILD_CONST_KEY_MAP"
            | "LOAD_BUILD_CLASS"
            | "IS_OP"
            | "CONTAINS_OP"
            | "FORMAT_VALUE"
            | "BUILD_STRING"
            | "IMPORT_NAME"
            | "IMPORT_FROM"
            | "BINARY_SLICE"
            | "STORE_SLICE"
            | "MAKE_CELL"
            | "COPY_FREE_VARS"
            | "LOAD_DEREF"
            | "STORE_DEREF"
            | "LOAD_CLOSURE"
            | "LOAD_SUPER_ATTR"
    )
}

/// *Every* reason this unit would not lower, rather than the first.
///
/// `lower_unit` stops at the first problem, which is right for compiling and
/// misleading for planning. A `for` loop refuses at `GET_ITER` and never
/// reaches the question of what is live across its back edge, so a histogram of
/// first refusals makes blockers look independent when they are stacked behind
/// each other -- and adding block parameters moved the coverage number by zero
/// for exactly that reason.
///
/// This scans rather than lowers, so it sees all of them at once and "how many
/// units would lower if I supported set X" becomes answerable.
pub fn blockers(
    unit: &CodeUnit,
    functions: &HashSet<String>,
    classes: &HashSet<String>,
) -> BTreeSet<String> {
    let mut found = BTreeSet::new();
    if is_class_body(unit) {
        // Returned alone: nothing else about the unit matters, because it is
        // never emitted either way.
        found.insert("class-body".to_owned());
        return found;
    }

    for instruction in &unit.instructions {
        let opname = instruction.opname.as_str();
        if !is_supported_opcode(opname) {
            found.insert(format!("opcode:{opname}"));
            continue;
        }
        match opname {
            // A name that is not a call target and not a local reaches a
            // module binding, which lowers only where the opcode says it is one
            // -- `LOAD_NAME` outside a module body is a scope this cannot model.
            "LOAD_NAME" | "LOAD_GLOBAL" => {
                if let Some(name) = name_of(instruction) {
                    let callable = functions.contains(&name)
                        || classes.contains(&name)
                        || Builtin::from_name(&name).is_some();
                    if !callable && !binds_a_global(unit, opname) {
                        found.insert("scope".to_owned());
                    }
                }
            }
            "STORE_NAME" | "STORE_GLOBAL" => {
                if !binds_a_global(unit, opname) {
                    found.insert("scope".to_owned());
                }
            }
            // Only the one a generator's epilogue carries, which becomes a
            // trap. `INTRINSIC_LIST_TO_TUPLE` belongs to `*args`, and claiming
            // it here would make the scan promise a unit the lowerer refuses.
            "CALL_INTRINSIC_1" => {
                let known = trap_reason(instruction).is_some()
                    || instruction.argrepr.trim() == "INTRINSIC_LIST_TO_TUPLE";
                if !known {
                    found.insert(format!("intrinsic:{}", instruction.argrepr.trim()));
                }
            }
            "BINARY_OP" => {
                if BinOp::from_symbol(&instruction.argrepr).is_none() {
                    found.insert(format!("binop:{}", instruction.argrepr.trim()));
                }
            }
        "COMPARE_OP" => {
                if CmpOp::from_symbol(&instruction.argrepr).is_none() {
                    found.insert(format!("cmpop:{}", instruction.argrepr.trim()));
                }
            }
            _ => {}
        }
    }
    found
}

/// Unit names of the functions whose *name* is assigned something other than
/// the `def` itself -- `@decorator` above all, and a plain `helper = other`.
///
/// CPython compiles `def f` to `MAKE_FUNCTION` followed by the store, and a
/// decorated `def f` to `MAKE_FUNCTION`, the decorator's `CALL`, and then the
/// store. So the instruction before the store is what tells them apart, and a
/// store that is not a `def`'s own means the name is an ordinary variable
/// holding a function value from there on: it gets module-global storage
/// (`collect_module_globals` reads this), and every load of it reads that
/// storage rather than resolving to the unit (`function_names` reads it too).
///
/// The unit is still compiled and still has an index -- `MAKE_FUNCTION` needs
/// one to build the value the decorator is handed. What changes is only how the
/// *name* resolves.
pub fn rebound_functions(units: &[CodeUnit]) -> HashSet<String> {
    let defined: HashSet<String> = units
        .iter()
        .filter(|unit| !is_class_body(unit))
        .map(qualified_unit_name)
        .collect();
    let mut rebound = HashSet::new();
    for unit in units {
        for (position, instruction) in unit.instructions.iter().enumerate() {
            let binds = match instruction.opname.as_str() {
                "STORE_NAME" => unit.is_module_body,
                "STORE_GLOBAL" => true,
                _ => false,
            };
            if !binds {
                continue;
            }
            let Some(name) = extract_name(instruction) else {
                continue;
            };
            let qualified = format!("{}:{}", unit.module, name);
            if !defined.contains(&qualified) {
                continue;
            }
            let defines_it = position
                .checked_sub(1)
                .is_some_and(|previous| unit.instructions[previous].opname == "MAKE_FUNCTION");
            if !defines_it {
                rebound.insert(qualified);
            }
        }
    }
    rebound
}

/// Bare names of the *functions* among `units`.
///
/// Class bodies are excluded, and that exclusion is load-bearing: a class body
/// is the unit named after its class, so leaving them in put `Point` in the
/// function set and made `Point(1, 2)` lower as a call to a unit that is never
/// emitted rather than as a construction.
pub fn function_names(units: &[CodeUnit]) -> HashSet<String> {
    let rebound = rebound_functions(units);
    units
        .iter()
        .filter(|unit| !is_class_body(unit))
        // A `def` whose name is assigned again -- which is what `@decorator`
        // does -- is not reachable by that name any more: the name holds
        // whatever the decorator returned. Leaving it here would resolve
        // `triple(4)` to the undecorated unit, which is the one wrong answer
        // this feature can produce, and it produces it silently.
        .filter(|unit| !rebound.contains(&qualified_unit_name(unit)))
        // A *method* is not reachable by bare name: it is only ever called
        // through a receiver, and that lowers from `LOAD_ATTR` rather than from
        // a name load. Including one meant any module-level variable sharing a
        // method's name resolved to a pending callee instead of a value, so it
        // pushed nothing and the next instruction popped whatever was beneath.
        //
        // `tests/cases/class_attr_slots.py` has a `Wide.total` method and a
        // module-level `total` accumulator, and that collision cost the whole
        // module body: the loop's back edge arrived one value short of its
        // entry, reported as "bb4 is entered with 1 value(s) on one path and 0
        // on another" -- a message about block parameters, three steps removed
        // from a name resolving to the wrong kind of thing.
        .filter(|unit| !is_nested(unit))
        .filter_map(bare_name)
        .collect()
}

/// A unit's name with its module in front, which is the key a global is stored
/// under. Unit names already carry it in the compile; the analysis-pass tests
/// build bare ones, and both have to answer the same question.
fn qualified_unit_name(unit: &CodeUnit) -> String {
    match unit.name.contains(':') {
        true => unit.name.clone(),
        false => format!("{}:{}", unit.module, unit.name),
    }
}

/// Whether a unit is defined inside something else -- a method, or a nested
/// `def`. Its qualname carries the enclosing scope, so a dot is the test.
fn is_nested(unit: &CodeUnit) -> bool {
    unit.name
        .rsplit(':')
        .next()
        .is_some_and(|qualname| qualname.contains('.'))
}

/// The last segment of a unit's qualified name, which is what the bytecode
/// carries at a call site.
fn bare_name(unit: &CodeUnit) -> Option<String> {
    unit.name
        .rsplit(|c| c == '.' || c == ':')
        .next()
        .map(str::to_owned)
}

pub fn class_names(units: &[CodeUnit]) -> HashSet<String> {
    units.iter().filter(|unit| is_class_body(unit)).filter_map(bare_name).collect()
}

/// Decorated class bindings are runtime values even though the original class
/// still has a statically described layout and compiled methods.
/// Module globals some `del` unbinds, qualified: each `DELETE_NAME` in a module
/// body and each `DELETE_GLOBAL`. Their storage starts unset and every read is
/// checked, so a read before the first store or after the `del` raises
/// NameError as CPython's does; other globals keep unchecked reads.
pub fn deleted_globals(units: &[CodeUnit]) -> HashSet<String> {
    units.iter().flat_map(|unit| unit.instructions.iter()
        .filter(|instruction| match instruction.opname.as_str() {
            "DELETE_NAME" => unit.is_module_body,
            "DELETE_GLOBAL" => true,
            _ => false,
        })
        .filter_map(|instruction| extract_name(instruction))
        .map(|name| format!("{}:{name}", unit.module))).collect()
}

pub fn runtime_class_bindings(units: &[CodeUnit]) -> HashSet<String> {
    units.iter().flat_map(|unit| unit.runtime_class_bindings.iter()
        .map(|name| format!("{}:{name}", unit.module))).collect()
}

pub fn lower_unit(
    unit: &CodeUnit,
    functions: &HashSet<String>,
    classes: &HashSet<String>,
    symbols: &Symbols,
) -> Result<Func, LowerError> {
    let refuse_unit = |message: &str| LowerError {
        unit: unit.name.clone(),
        offset: None,
        message: message.to_owned(),
    };

    if is_class_body(unit) {
        return Err(refuse_unit("a class body, which the compile loop never emits"));
    }

    let mut instructions: Vec<PyInstruction> = unit
        .instructions
        .iter()
        .filter(|instruction| !is_ignorable(&instruction.opname))
        .cloned()
        .collect();
    if instructions.is_empty() {
        return Err(refuse_unit("no instructions"));
    }
    settle_jump_targets(&mut instructions);
    // `RETURN_GENERATOR` and the `POP_TOP` after it never run inside the
    // function: building the generator happens at the call site, and the entry
    // switch resumes past them. Dropping them here is what makes the first block
    // the body proper -- `collect_generators` computes the same `body_start`.
    if unit.is_generator {
        if let Some(index) = instructions
            .iter()
            .position(|instruction| instruction.opname == "RETURN_GENERATOR")
        {
            let after = (index + 2).min(instructions.len());
            instructions.drain(index..after);
        }
    }

    let mut func = Func::new(unit.name.clone());
    func.is_module_body = unit.is_module_body;
    func.is_generator = unit.is_generator;
    // Parameters first, so `LocalId` 0..param_count are exactly the parameters
    // and codegen can bind them positionally.
    for name in unit.varnames.iter().take(unit.arg_count) {
        func.local(name);
    }
    func.param_count = unit.arg_count;
    // `*args` follows the named parameters in `co_varnames`, but not at
    // `arg_count` -- keyword-only parameters sit between them -- so the name is
    // what finds it, exactly as `emit_unit_function` finds it.
    if let Some(name) = &unit.vararg_name {
        func.vararg = Some(func.local(name));
    }
    if let Some(name) = &unit.kwarg_name {
        func.kwarg = Some(func.local(name));
    }

    // Split into runs, each starting at a leader.
    let heads = leaders(&instructions, &unit.exception_table);
    let mut runs: Vec<Vec<PyInstruction>> = Vec::new();
    for instruction in &instructions {
        if runs.is_empty() || (heads.contains(&instruction.offset) && !runs.is_empty()) {
            runs.push(Vec::new());
        }
        runs.last_mut().expect("a run exists").push(instruction.clone());
    }

    // One IR block per run, created in run order so a block's index *is* its
    // run's index. Everything below relies on that correspondence.
    let mut offset_to_block = HashMap::new();
    for run in &runs {
        let id = func.new_block(run[0].offset);
        offset_to_block.insert(run[0].offset, id);
    }

    // Successors per run, read off the terminator alone. Known before any
    // lowering, which is what lets the blocks be ordered so that a block is
    // reached only after some predecessor has fixed its parameter list.
    let successors: Vec<Vec<BlockId>> = runs
        .iter()
        .enumerate()
        .map(|(index, run)| {
            let last = run.last().expect("a run is never empty");
            let opname = last.opname.as_str();
            let fallthrough = runs
                .get(index + 1)
                .and_then(|next| offset_to_block.get(&next[0].offset).copied());
            let jump = jump_target(last).and_then(|offset| offset_to_block.get(&offset).copied());
            // A raise inside this run leaves through the covering entry's
            // handler, which is an edge no terminator names -- and for a handler
            // it is the *only* way in, so leaving it out here would order the
            // handler among the unreachable blocks.
            let handler = covering_entry(&unit.exception_table, run[0].offset)
                .and_then(|entry| offset_to_block.get(&entry.target).copied());
            let mut out = if run.iter().any(|i| trap_reason(i).is_some()) {
                // Nothing after a trap runs, so it ends the block wherever in
                // the run it sits -- and what follows it in the same run is
                // unreachable rather than a block of its own.
                Vec::new()
            } else if is_suspend(opname) {
                // The resume point, which is an ordinary successor here even
                // though control reaches it only on a later step.
                fallthrough.into_iter().collect()
            } else if is_return(opname) || is_raise(opname) {
                Vec::new()
            } else if is_unconditional_jump(opname) {
                jump.into_iter().collect()
            } else if is_conditional_jump(opname) || is_iteration_step(opname) {
                jump.into_iter().chain(fallthrough).collect()
            } else {
                fallthrough.into_iter().collect()
            };
            out.extend(handler);
            out
        })
        .collect();

    let mut entry_params = vec![None; runs.len()];
    entry_params[0] = Some(Vec::new());
    let mut entry_callees = vec![None; runs.len()];
    entry_callees[0] = Some(Vec::new());
    // A handler's parameters are not pre-seeded from `entry.depth`: that count
    // is CPython's, and the IR reaches the handler with `k` real values after
    // the pending callees below them are accounted for (`ir_index_for_depth`).
    // Every block covered by this entry computes the same `k` -- the same
    // callees are pending at every raise point in the range -- so the first one
    // to attach its handler (`set_handler` or `lower_raise`) seeds the handler's
    // parameter list, and the rest agree with it. Seeding here from `depth`
    // would fix the wrong arity (4 where the handler takes 2).
    //
    // The depth itself still has to be consistent: two entries naming one target
    // must agree about it, or the handler's arity would depend on which covered
    // block lowered first.
    //
    // Its callees are empty for the same reason CPython's handler starts clean:
    // an unfinished call is not resumed after an exception.
    let mut seen_depths: Vec<Option<usize>> = vec![None; runs.len()];
    for entry in &unit.exception_table {
        let Some(target) = offset_to_block.get(&entry.target).copied() else {
            return Err(refuse_unit("an exception handler target is not a block leader"));
        };
        let index = target.0 as usize;
        match &mut seen_depths[index] {
            Some(existing) if *existing != entry.depth => {
                return Err(refuse_unit("one handler is entered at two different depths"));
            }
            Some(_) => {}
            slot @ None => *slot = Some(entry.depth),
        }
        // Left for the first edge in: a raise inside `with` hands its
        // handler the pending `ContextExit` beneath the manager
        // (`lower_raise`). A handler only ever entered by unwinding starts
        // with none, which `lower_block`'s fallback supplies.
        let _ = index;
    }
    let mut lowering = Lowering {
        unit,
        functions,
        classes,
        symbols,
        func,
        stack: Vec::new(),
        callees: Vec::new(),
        entry_params,
        entry_callees,
        pending_kwnames: None,
        pending_slice: None,
        fresh_class_callee: false,
        slice_parts: HashMap::new(),
        index_tuples: HashMap::new(),
        ellipsis_values: std::collections::HashSet::new(),
        ellipsis_tuples: HashMap::new(),
        cells: HashSet::new(),
        pending_genexp: Vec::new(),
        iter_values: BTreeSet::new(),
        unit_instances: HashMap::new(),
    };

    // Reachable blocks in reverse postorder. Anything else is dead code, and
    // still has to come out with a terminator, or the verifier rejects the
    // function for a block nothing can run -- but it is not *lowered*, because
    // nothing it does can happen and the arithmetic it does with the operand
    // stack is fiction. A trap is the honest terminator: it goes nowhere, which
    // is the other rule dead code has to satisfy.
    //
    // What forced this was `yield from`. Its `CLEANUP_THROW` becomes a trap and
    // the `JUMP_BACKWARD` after it is a block of its own -- the exception table
    // stops covering it, and a block cannot straddle that change -- so the
    // lowerer met a jump into the middle of a live loop from a block nothing
    // reaches, carrying an operand stack that was empty rather than two deep.
    // Lowering it produced an edge the verifier was right to reject.
    let order = reverse_postorder(&successors);
    for index in 0..runs.len() {
        let block = BlockId(index as u32);
        if order.contains(&block) {
            continue;
        }
        lowering.func.block_mut(block).term =
            Terminator::Trap("pyib: reached unreachable code".to_owned());
    }

    for block in order {
        let index = block.0 as usize;
        // Seed the operand stack with the block's parameters. This is where the
        // bytecode's stack-across-an-edge becomes SSA: whatever a predecessor
        // left live arrives as a value the block already owns.
        let params = match &lowering.entry_params[index] {
            Some(existing) => existing.clone(),
            None => {
                lowering.entry_params[index] = Some(Vec::new());
                Vec::new()
            }
        };
        lowering.func.block_mut(block).params = params.clone();
        lowering.stack = params;
        // Cleared, unlike the callees below: a `KW_NAMES` never survives its
        // block, and one that tried to would be refused before reaching here.
        lowering.pending_kwnames = None;
        lowering.pending_slice = None;
        lowering.slice_parts.clear();
        lowering.index_tuples.clear();
        // Seeded rather than cleared: a call whose arguments contain a branch
        // has its callee pushed in one block and consumed in another.
        lowering.callees = match &lowering.entry_callees[index] {
            Some(existing) => existing.clone(),
            None => {
                lowering.entry_callees[index] = Some(Vec::new());
                Vec::new()
            }
        };
        lower_block(
            &mut lowering,
            &runs[index],
            block,
            &offset_to_block,
            runs.get(index + 1),
        )?;
    }

    // A closing genexp's value is a placeholder until its call builds it; one
    // that is stored or passed instead of called would hand out `None`.
    if lowering.pending_genexp.iter().any(|pending| pending.cells.is_some()) {
        return Err(lowering.refuse(
            None,
            "a generator expression that closes over its scope must be iterated where it is made",
        ));
    }

    Ok(lowering.func)
}

/// The table entry a handler block at `offset` is the target of.
///
/// Two entries can name one target -- a `try` and its own cleanup often do --
/// and the pad they share is the same either way, because no target in any table
/// measured is named at two depths.
fn handler_entry(unit: &CodeUnit, offset: usize) -> Option<&ExceptionEntry> {
    unit.exception_table.iter().find(|entry| entry.target == offset)
}

/// Record where a raise in `block` lands, with the operand-stack values the
/// entry's `depth` says the handler inherits.
///
/// Called at every raising instruction rather than only the first, so that the
/// second one can be *checked*: `PUSH_EXC_INFO` replaces the bottom slot a
/// `depth 1` cleanup entry inherits, and a block whose two halves handed over
/// different values would need splitting there. Measured over `tests/` it never
/// happens -- every `PUSH_EXC_INFO` sits at the top of a handler block, before
/// anything that can raise -- so this refuses rather than splits, and the
/// refusal is the signal that a program finally needs it.
fn set_handler(
    lowering: &mut Lowering<'_>,
    block: BlockId,
    entry: &ExceptionEntry,
    stack: &[ValueId],
    offset_to_block: &HashMap<usize, BlockId>,
    at: Option<&PyInstruction>,
) -> Result<(), LowerError> {
    // `entry.depth` counts *CPython's* stack slots, and this stack is shallower
    // wherever a call is pending: the `NULL` marker and the callable ride the
    // callee stack here rather than the value stack. An inlined comprehension
    // inside a call is the shape that reaches it -- `print([f(n) for n in ns])`
    // has a `depth 4` entry over an IR stack two deep, with the `print` pending
    // on the callee stack for the other two. `cpython_slots` recovers the count
    // CPython would have had.
    let pending: usize = lowering
        .callees
        .iter()
        .map(|pending| pending.callee.cpython_slots())
        .sum();
    // The model is genuinely too short: even counting the pending callees there
    // is nothing to hand the handler. Keep refusing -- this is what the refusal
    // is for, and nothing here can change it.
    if stack.len() + pending < entry.depth {
        return Err(lowering.refuse(
            at,
            "a handler's depth counts stack slots the IR does not have \
             (a comprehension inside a call)",
        ));
    }
    let Some(target) = offset_to_block.get(&entry.target).copied() else {
        return Err(lowering.refuse(at, "an exception handler target is not a block leader"));
    };
    // Map CPython's depth onto this stack. Each pending callee recorded its
    // height at push, so the number of CPython slots below IR index `k` is
    // exact -- including the case where a callee sits *above* some values
    // (`[x, f(y)]` pushes a value, then NULL and `f`). `None` means `depth`
    // landed inside a pending callee's own slots, which no `k` can own.
    let Some(k) = ir_index_for_depth(stack.len(), &lowering.callees, entry.depth) else {
        return Err(lowering.refuse(
            at,
            "a handler's depth falls inside a pending call's own stack slots",
        ));
    };
    let args = stack[..k].to_vec();
    // The calls pending beneath the handler's depth go to the handler with
    // the values (`lower_raise` does the same for an explicit raise).
    let inherited: Vec<PendingCallee> =
        lowering.callees.iter().filter(|callee| callee.value_height < k).cloned().collect();
    match &lowering.entry_callees[target.0 as usize] {
        Some(existing) if existing != &inherited => {
            return Err(lowering.refuse(at, "a handler is entered with two different pending calls"));
        }
        Some(_) => {}
        None => lowering.entry_callees[target.0 as usize] = Some(inherited),
    }
    match &lowering.func.block(block).handler {
        Some(existing) if existing.args != args => {
            Err(lowering.refuse(at, "the values this block hands its handler change mid-block"))
        }
        Some(_) => Ok(()),
        None => {
            // The handler's parameter list is fixed by whichever covered block
            // reaches it first; every one computes the same `k`, so the rest
            // agree. `entry_params` is what `lower_block` reads when it lowers
            // the handler block, so it has to be seeded here rather than at the
            // table (whose `depth` is CPython's count, not `k`).
            let target_index = target.0 as usize;
            if lowering.entry_params[target_index].is_none() {
                let params: Vec<ValueId> = (0..args.len()).map(|_| lowering.func.new_value()).collect();
                lowering.entry_params[target_index] = Some(params);
            }
            lowering.func.block_mut(block).handler = Some(Handler { block: target, args });
            Ok(())
        }
    }
}

fn lower_block(
    lowering: &mut Lowering<'_>,
    run: &[PyInstruction],
    block: super::types::BlockId,
    offset_to_block: &HashMap<usize, super::types::BlockId>,
    next_run: Option<&Vec<PyInstruction>>,
) -> Result<(), LowerError> {
    // A handler block starts where the landing pad left off: the values the
    // table says it inherits are already its parameters, and on top of them go
    // the slot a `lasti` entry reserves and the exception itself.
    //
    // The `lasti` slot holds the offset CPython would resume at, which pyib has
    // no use for -- but the handler's bytecode counts stack positions, so the
    // slot has to be there. A constant costs nothing and keeps `lasti` out of
    // the IR types entirely.
    if let Some(entry) = handler_entry(lowering.unit, run[0].offset) {
        let lasti = entry.lasti;
        // `Catch` is emitted first because it is the pad's body and the verifier
        // wants it at the top; the slot below it is pushed first, because that
        // is where the *stack* wants it. Instruction order and stack order are
        // independent here, which is one of the things SSA buys.
        let caught = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::Catch { dst: caught });
        if lasti {
            let slot = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: slot,
                value: Const::None,
            });
            lowering.push(slot);
        }
        lowering.push(caught);
    }

    // Where a raise in this block lands, and what it hands over. The arguments
    // are read at the first instruction that can raise, because the edge can be
    // taken there -- anything defined later is not available at the transfer.
    let covering = covering_entry(&lowering.unit.exception_table, run[0].offset).cloned();
    let initial = lowering.stack.clone();

    for (index, instruction) in run.iter().enumerate() {
        let opname = instruction.opname.as_str();
        let is_last = index + 1 == run.len();

        if instruction.opname == "CALL_INTRINSIC_1"
            && instruction.argrepr.trim() == "INTRINSIC_STOPITERATION_ERROR"
        {
            // The generator's outer handler reraises ordinary errors. Only
            // StopIteration (including subclasses) becomes RuntimeError.
            let exc = lowering.pop(instruction)?;
            let cls = lowering.func.new_value();
            let matched = lowering.func.new_value();
            lowering.func.block_mut(block).insts.extend([
                Inst::ExcClass { dst: cls, name: "$builtins:StopIteration".into() },
                Inst::ExcMatches { dst: matched, exc, cls },
            ]);
            let convert = lowering.func.new_block(instruction.offset);
            let propagate = lowering.func.new_block(instruction.offset);
            let original = lowering.func.new_value();
            let ordinary = lowering.func.new_value();
            lowering.func.block_mut(convert).params.push(original);
            lowering.func.block_mut(propagate).params.push(ordinary);
            let runtime = lowering.func.new_value();
            let message = lowering.func.new_value();
            let replacement = lowering.func.new_value();
            lowering.func.block_mut(convert).insts.extend([
                Inst::ExcClass { dst: runtime, name: "$builtins:RuntimeError".into() },
                Inst::Const { dst: message, value: Const::Str("generator raised StopIteration".into()) },
                Inst::MakeExc { dst: replacement, cls: runtime, args: vec![message] },
                Inst::SetCause { exc: replacement, cause: original },
                Inst::Raise { exc: replacement },
            ]);
            lowering.func.block_mut(convert).term = Terminator::Propagate;
            lowering.func.block_mut(propagate).insts.push(Inst::Raise { exc: ordinary });
            lowering.func.block_mut(propagate).term = Terminator::Propagate;
            lowering.func.block_mut(block).term = Terminator::Branch {
                cond: matched, then_block: convert, then_args: vec![exc],
                else_block: propagate, else_args: vec![exc],
            };
            return Ok(());
        }

        // A trap does not fall through, so the remaining run is unreachable.
        if let Some(reason) = trap_reason(instruction) {
            lowering.func.block_mut(block).term = Terminator::Trap(reason.to_owned());
            return Ok(());
        }

        if is_conditional_jump(opname)
            || is_unconditional_jump(opname)
            || is_iteration_step(opname)
            || is_return(opname)
            || is_raise(opname)
            || is_suspend(opname)
        {
            if !is_last {
                return Err(lowering.refuse(Some(instruction), "a terminator mid-block"));
            }
            if lowering.pending_kwnames.is_some() {
                return Err(lowering.refuse(Some(instruction), "KW_NAMES with no call after it"));
            }
            if let Some(entry) = &covering {
                if lowering.func.block(block).handler.is_none() {
                    set_handler(lowering, block, entry, &initial, offset_to_block, Some(instruction))?;
                }
            }
            lower_terminator(lowering, instruction, block, offset_to_block, next_run)?;
            return Ok(());
        }

        let before = lowering.stack.clone();
        let emitted = lowering.func.block(block).insts.len();
        lower_inst(lowering, instruction, block)?;
        if let Some(entry) = &covering {
            let raises = lowering.func.block(block).insts[emitted..]
                .iter()
                .any(Inst::can_raise);
            if raises {
                set_handler(lowering, block, entry, &before, offset_to_block, Some(instruction))?;
            }
        }
    }

    if lowering.pending_kwnames.is_some() {
        return Err(lowering.refuse(run.last(), "KW_NAMES with no call after it"));
    }
    if let Some(entry) = &covering {
        if lowering.func.block(block).handler.is_none() {
            set_handler(lowering, block, entry, &initial, offset_to_block, run.last())?;
        }
    }
    // Fell off the end of the run: control continues into the next block, and
    // whatever is still on the stack goes with it as edge arguments.
    let Some(next) = next_run else {
        return Err(lowering.refuse(run.last(), "the last block does not end in a terminator"));
    };
    let target = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");
    let args = lowering.stack.clone();
    lowering.edge(target, &args, run.last())?;
    lowering.func.block_mut(block).term = Terminator::Jump { target, args };
    Ok(())
}

/// `RAISE_VARARGS` and `RERAISE`: put an exception in flight, then transfer.
///
/// The transfer is an ordinary `Jump` into the enclosing handler, with the same
/// arguments an implicit raise there would carry -- so the explicit and the
/// implicit path enter the handler identically, and `Catch` at the top does not
/// have to know which one arrived. With no enclosing handler it is `Propagate`.
fn lower_raise(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    offset_to_block: &HashMap<usize, BlockId>,
) -> Result<(), LowerError> {
    // A message-less `assert` raises the class `LOAD_ASSERTION_ERROR` pushed
    // without ever calling it, leaving its marker for this raise to drop.
    if lowering.last_callee() == Some(&Callee::AssertionError) {
        lowering.callees.pop();
    }
    let argc = match instruction.opname.as_str() {
        // RERAISE consumes the exception on top of the stack. Its operand
        // selects the saved instruction offset, which pyib does not use.
        "RERAISE" => 1,
        _ => instruction.arg.unwrap_or(0),
    };
    match argc {
        0 => lowering.func.block_mut(block).insts.push(Inst::Reraise),
        1 | 2 => {
            // `raise X from Y` leaves the cause on top.
            let cause = if argc == 2 { Some(lowering.pop(instruction)?) } else { None };
            let exc = lowering.pop(instruction)?;
            if let Some(cause) = cause {
                lowering.func.block_mut(block).insts.push(Inst::SetCause { exc, cause });
            }
            lowering.func.block_mut(block).insts.push(Inst::Raise { exc });
        }
        other => {
            return Err(lowering.refuse(
                Some(instruction),
                format!("RAISE_VARARGS with {other} operands"),
            ));
        }
    }

    let covering = covering_entry(&lowering.unit.exception_table, instruction.offset).cloned();
    let Some(entry) = covering else {
        lowering.func.block_mut(block).term = Terminator::Propagate;
        return Ok(());
    };
    let pending: usize = lowering
        .callees
        .iter()
        .map(|pending| pending.callee.cpython_slots())
        .sum();
    if lowering.stack.len() + pending < entry.depth {
        return Err(lowering.refuse(Some(instruction), "a raise leaves fewer values than the handler inherits"));
    }
    let Some(target) = offset_to_block.get(&entry.target).copied() else {
        return Err(lowering.refuse(Some(instruction), "an exception handler target is not a block leader"));
    };
    let Some(k) = ir_index_for_depth(lowering.stack.len(), &lowering.callees, entry.depth) else {
        return Err(lowering.refuse(
            Some(instruction),
            "a raise transfers to a handler whose depth falls inside a pending call",
        ));
    };
    let args = lowering.stack[..k].to_vec();
    // The handler inherits the calls pending beneath its depth -- a `with`
    // block's `ContextExit` -- and none of those above it, which unwinding
    // abandons along with their values.
    let pending = lowering.callees.clone();
    lowering.callees.retain(|callee| callee.value_height < k);
    let result = lowering.edge(target, &args, Some(instruction));
    lowering.callees = pending;
    result?;
    lowering.func.block_mut(block).term = Terminator::Jump { target, args };
    Ok(())
}

fn lower_terminator(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: super::types::BlockId,
    offset_to_block: &HashMap<usize, super::types::BlockId>,
    next_run: Option<&Vec<PyInstruction>>,
) -> Result<(), LowerError> {
    let opname = instruction.opname.as_str();

    if opname == "RETURN_VALUE" {
        let value = lowering.pop(instruction)?;
        lowering.func.block_mut(block).term = Terminator::Return(value);
        return Ok(());
    }
    if opname == "RETURN_CONST" {
        let value = lower_const(lowering, instruction, block)?;
        lowering.func.block_mut(block).term = Terminator::Return(value);
        return Ok(());
    }

    if let Some(reason) = trap_reason(instruction) {
        lowering.func.block_mut(block).term = Terminator::Trap(reason.to_owned());
        return Ok(());
    }

    // Suspend. What is left on the stack after the yielded value is what has to
    // survive the suspension, and it goes on the resume edge for `degen` to turn
    // into spills -- nothing travels through a return.
    //
    // The value a `send()` delivers does not travel across the suspension --
    // it is written by the step that resumes it -- so it is pushed here as a
    // `SentValue` and `degen` re-materialises it at the top of the resume
    // block instead of spilling it. It stays a resume argument because the
    // *stack* has to have it: CPython's `yield` leaves it where the expression
    // was, and the `POP_TOP` after a bare `yield` is what removes it.
    if is_suspend(opname) {
        let value = lowering.pop(instruction)?;
        let Some(next) = next_run else {
            return Err(lowering.refuse(Some(instruction), "a yield ends the unit"));
        };
        let resume = *offset_to_block
            .get(&next[0].offset)
            .expect("every run starts at a leader");
        let sent = lowering.func.new_value();
        lowering
            .func
            .block_mut(block)
            .insts
            .push(Inst::SentValue { dst: sent });
        let mut resume_args = lowering.stack.clone();
        resume_args.push(sent);
        lowering.edge(resume, &resume_args, Some(instruction))?;
        lowering.func.block_mut(block).term = Terminator::Yield {
            value,
            resume,
            resume_args,
        };
        return Ok(());
    }

    if is_raise(opname) {
        return lower_raise(lowering, instruction, block, offset_to_block);
    }

    if is_iteration_step(opname) {
        return lower_for_iter(lowering, instruction, block, offset_to_block, next_run);
    }

    let Some(target_offset) = jump_target(instruction) else {
        return Err(lowering.refuse(Some(instruction), "unresolvable jump target"));
    };
    let Some(&target) = offset_to_block.get(&target_offset) else {
        return Err(lowering.refuse(Some(instruction), "jump target is not a block leader"));
    };

    if is_unconditional_jump(opname) {
        let args = lowering.stack.clone();
        lowering.edge(target, &args, Some(instruction))?;
        lowering.func.block_mut(block).term = Terminator::Jump { target, args };
        return Ok(());
    }

    // Conditional: the condition is consumed here, and what remains goes down
    // *both* edges -- `POP_JUMP_IF_*` pops only the condition, so the two paths
    // continue with the same stack.
    //
    // The `_NONE` forms carry their comparison in the opcode, so the branch
    // needs a condition built for it: an identity test against a `None`
    // constant, which is exactly what `IS_OP` would have produced had CPython
    // not folded the two together.
    let cond = if tests_none(opname) {
        let value = lowering.pop(instruction)?;
        let none = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::Const {
            dst: none,
            value: Const::None,
        });
        let dst = lowering.func.new_value();
        let op = if opname == "POP_JUMP_IF_NONE" {
            CmpOp::Is
        } else {
            CmpOp::IsNot
        };
        lowering.func.block_mut(block).insts.push(Inst::Cmp {
            dst,
            op,
            lhs: value,
            rhs: none,
        });
        dst
    } else {
        lowering.pop(instruction)?
    };
    let args = lowering.stack.clone();
    let Some(next) = next_run else {
        return Err(lowering.refuse(Some(instruction), "a conditional jump ends the unit"));
    };
    let fallthrough = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");

    lowering.edge(target, &args, Some(instruction))?;
    lowering.edge(fallthrough, &args, Some(instruction))?;

    // `IF_TRUE` jumps when true, `IF_FALSE` when false; the IR has one shape, so
    // the two arms swap rather than the condition being negated. The `_NONE`
    // forms always jump when their condition holds, because the negation went
    // into the comparison above rather than into the branch.
    let jumps_when_true = opname.contains("IF_TRUE") || tests_none(opname);
    let (then_block, else_block) = if jumps_when_true {
        (target, fallthrough)
    } else {
        (fallthrough, target)
    };
    lowering.func.block_mut(block).term = Terminator::Branch {
        cond,
        then_block,
        then_args: args.clone(),
        else_block,
        else_args: args,
    };
    Ok(())
}

/// Whether the block before `header` ends by handing it a fresh iterator.
///
/// The ordinary loop shape: the run before the header ends with a `GET_ITER`
/// whose result is exactly what its jump carries in. When that is what the
/// header is reading -- under whatever parameter name the edge minted -- the
/// `FOR_ITER` needs nothing synthesized.
fn predecessor_ends_with_get_iter(lowering: &Lowering<'_>, header: BlockId) -> bool {
    let index = header.0 as usize;
    if index == 0 {
        return false;
    }
    let pred = lowering.func.block(BlockId(index as u32 - 1));
    let Terminator::Jump { target, args } = &pred.term else {
        return false;
    };
    *target == header
        && matches!(
            (&pred.insts.last(), args.last()),
            (Some(Inst::GetIter { dst, .. }), Some(arg)) if dst == arg
        )
}

/// A `GetIter` for a loop whose iterable arrived ready-iterated, placed where a
/// `GET_ITER` would have been: in the block *before* the loop header.
///
/// The genexp shape is fixed bytecode -- `.0` loaded, then `FOR_ITER` -- so the
/// predecessor is the run immediately before this one, ending in an
/// unconditional jump here. The stand-in goes at that block's end, and the
/// edge into the header computes its result instead of passing the raw
/// parameter through; the header reads it under the parameter name it always
/// had. Anything else -- a conditional edge in, several forward edges -- is
/// refused rather than approximated, because each of them would need real edge
/// threading to keep the setup off the back edges.
fn synthesize_loop_iterator(
    lowering: &mut Lowering<'_>,
    header: BlockId,
    instruction: &PyInstruction,
) -> Result<(), LowerError> {
    let index = header.0 as usize;
    if index == 0 {
        return Err(lowering.refuse(
            Some(instruction),
            "FOR_ITER with no GET_ITER has no block before it",
        ));
    }
    let pred = BlockId(index as u32 - 1);
    let (target, args) = match &lowering.func.block(pred).term {
        Terminator::Jump { target, args } => (*target, Some(args.clone())),
        _ => (pred, None),
    };
    if target != header || args.is_none() {
        return Err(lowering.refuse(
            Some(instruction),
            "FOR_ITER with no GET_ITER does not follow an unconditional jump to it",
        ));
    }
    let args = args.expect("matched Jump above");
    if args.is_empty() {
        return Err(lowering.refuse(
            Some(instruction),
            "the jump into FOR_ITER carries nothing to iterate",
        ));
    }

    let dst = lowering.func.new_value();
    let iterable = *args.last().expect("checked non-empty above");
    let pred_block = lowering.func.block_mut(pred);
    pred_block.insts.push(Inst::GetIter { dst, iterable });
    match &mut pred_block.term {
        Terminator::Jump { args, .. } => {
            let top = args.last_mut().expect("checked non-empty above");
            *top = dst;
        }
        _ => unreachable!("matched Jump above"),
    }
    Ok(())
}

/// `FOR_ITER`: step the iterator, and pick between the body and the exit.
///
/// The iterator stays on the stack on *both* edges -- CPython leaves it there
/// and has `END_FOR` pop it on the exhausted path -- while the body additionally
/// receives the element. That asymmetry is the reason edge arguments are per
/// edge, and this is the first thing to use it.
/// The receiver and name of the `GetAttr` that produced `callee`, when folding
/// it into a method call is safe.
///
/// Safe means: the value is defined by a `GetAttr` in this block, and nothing
/// else reads it. A value read twice would need its definition to stay where it
/// is -- and cannot arise from one attribute load anyway, since the bytecode
/// would have had to duplicate it. The instruction is removed on a match: the
/// method call subsumes it.
fn method_call_callee(
    lowering: &mut Lowering<'_>,
    block: BlockId,
    callee: ValueId,
    args: &[ValueId],
) -> Option<(ValueId, String)> {
    if args.contains(&callee) || lowering.stack.contains(&callee) {
        return None;
    }
    let at = lowering
        .func
        .block(block)
        .insts
        .iter()
        .position(|inst| matches!(inst, Inst::GetAttr { dst, name, .. } if *dst == callee
            && !(name == "__class__" && !lowering.symbols.is_class_member(name))))?;
    let read_elsewhere = lowering
        .func
        .block(block)
        .insts
        .iter()
        .enumerate()
        .any(|(index, inst)| {
            index != at && inst.used_values().contains(&callee)
        });
    if read_elsewhere {
        return None;
    }
    match lowering.func.block_mut(block).insts.remove(at) {
        Inst::GetAttr { obj, name, .. } => Some((obj, name)),
        _ => None,
    }
}

fn lower_for_iter(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    offset_to_block: &HashMap<usize, BlockId>,
    next_run: Option<&Vec<PyInstruction>>,
) -> Result<(), LowerError> {
    let Some(exit_offset) = jump_target(instruction) else {
        return Err(lowering.refuse(Some(instruction), "unresolvable FOR_ITER target"));
    };
    let Some(&exit) = offset_to_block.get(&exit_offset) else {
        return Err(lowering.refuse(Some(instruction), "FOR_ITER target is not a block leader"));
    };
    let Some(next) = next_run else {
        return Err(lowering.refuse(Some(instruction), "FOR_ITER has no body"));
    };
    let body = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");

    // `SEND` arrives holding the value to send, on top of the sub-iterator:
    // `None` on the first step of a delegation, and on every later one whatever
    // was delivered to the enclosing generator's suspension. It does not travel
    // on an edge -- the step reads it out of the place a step writes -- so it
    // is recorded here and the terminator never sees it.
    //
    // This block is the loop header, which a generator re-enters on every
    // resume (see the note below), so the record is refreshed once per step,
    // which is exactly what forwarding requires.
    let delegating = is_delegation(instruction.opname.as_str());
    if delegating {
        let sent = lowering.pop(instruction)?;
        lowering
            .func
            .block_mut(block)
            .insts
            .push(Inst::SetSent { val: sent });
    }

    // The iterator is on top; it stays there on both paths. Every `FOR_ITER`
    // follows a `GET_ITER` except the one inside a genexp body: CPython hands
    // the nested unit its outermost iterable *already iterated*, as the `.0`
    // parameter, so there is no `GET_ITER` to have run.
    //
    // Telling the two apart: a `GET_ITER` immediately before a `FOR_ITER`
    // leaves its result either on this very stack (`iter_values`) or riding
    // the edge from the block before, where it is the last instruction that
    // block lowered. A `.0` parameter has neither -- and it is the one shape
    // that needs the stand-in.
    //
    // The stand-in cannot go into *this* block. A generator's loop header is
    // re-entered across every suspension -- the resume block jumps back to the
    // `FOR_ITER` -- so an instruction here runs once per step, and a counted
    // loop's setup among them resets the position to zero each time: the
    // generator yielded its first element forever. Every working generator has
    // its `GET_ITER` in the block *before* the header for exactly this reason,
    // so the synthesized one goes there too, replacing the value on the edge
    // into the header. The back edges stay legal without any threading: they
    // carry their own copy of the stack, and by then the iterator rides block
    // parameters rather than anyone's definition.
    let iter = match lowering.stack.last() {
        // A delegation's sub-iterator always comes from the
        // `GET_YIELD_FROM_ITER` before it; the edge's last value is the sent
        // one, so the predecessor check would wrongly iterate *that*.
        Some(&found)
            if delegating
                || lowering.iter_values.contains(&found)
                || predecessor_ends_with_get_iter(lowering, block) =>
        {
            found
        }
        Some(_) => {
            // `found` is the header's parameter for the iterator; rewriting the
            // predecessor's edge to produce a fresh `GetIter` result re-points
            // that parameter at real loop state without touching anything
            // here. The terminator keeps reading the parameter -- a value
            // defined in another block would be the verifier's first refusal.
            synthesize_loop_iterator(lowering, block, instruction)?;
            *lowering.stack.last().expect("checked above")
        }
        None => return Err(lowering.refuse(Some(instruction), "FOR_ITER with no iterator")),
    };
    let carried = lowering.stack.clone();

    // The exhausted edge takes one more than it supplies for a `yield from`:
    // the sub-iterator's return value, which the step produces. Read back out
    // of the exit's parameters for the reason the element is -- `edge` fixes a
    // target's parameter list from the arity alone, so a value minted here
    // would be orphaned and `yield from` would evaluate to a parameter nothing
    // writes.
    let mut done_shape = carried.clone();
    if delegating {
        done_shape.push(iter); // a placeholder: only the count is read
    }
    lowering.edge(exit, &done_shape, Some(instruction))?;
    let exhausted = delegating.then(|| {
        *lowering.entry_params[exit.0 as usize]
            .as_ref()
            .and_then(|params| params.last())
            .expect("the exit edge just fixed its parameters")
    });

    // The body takes one more than the edge supplies: the element, which the
    // step produces and so no edge can carry.
    //
    // The element has to be read back *out* of the body's parameters rather
    // than minted here. `edge` fixes a target's parameter list itself, from the
    // arity alone -- so a value created here would be orphaned, and the loop
    // variable would bind a parameter nothing ever writes. The verifier's rule
    // that `element` is the body's last parameter is what caught that.
    let mut shape = carried.clone();
    shape.push(iter); // a placeholder: only the count is read
    lowering.edge(body, &shape, Some(instruction))?;
    let element = *lowering.entry_params[body.0 as usize]
        .as_ref()
        .and_then(|params| params.last())
        .expect("the body edge just fixed its parameters");

    lowering.func.block_mut(block).term = Terminator::ForIter {
        iter,
        element,
        body,
        body_args: carried.clone(),
        exit,
        exit_args: carried,
        exhausted,
    };
    Ok(())
}

/// The unit a `MAKE_FUNCTION` inside this one names, when the enclosing scope
/// qualifies it.
///
/// CPython keys a nested unit by qualname: a `def` inside a function is
/// `outer.<locals>.inner`, and one inside a class body is `Class.method`. Both
/// shapes are tried, and the answer is taken only when it names a unit that was
/// actually emitted — so a `def` at module scope falls through to the ordinary
/// module-level resolution.
fn nested_unit_name(lowering: &Lowering<'_>, simple: &str) -> Option<String> {
    let module = &lowering.unit.module;
    let (_, scope) = lowering.unit.name.split_once(':')?;
    if scope == "<module>" {
        return None;
    }
    [
        format!("{module}:{scope}.<locals>.{simple}"),
        format!("{module}:{scope}.{simple}"),
    ]
    .into_iter()
    // A generator is not a *static* callee -- it is built rather than called,
    // which is why `is_static_callee` excludes it -- but its unit exists all
    // the same, and resolution here wants any unit the compile emits.
    .find(|candidate| lowering.symbols.names_unit(candidate))
}

/// The instance of `base` this `MAKE_FUNCTION` builds, when siblings share the
/// name.
///
/// Two genexps in one scope are both `<genexpr>` in CPython's bytecode; the
/// bridge suffixes those repeats (`<genexpr>.1`, ...) in code-object order,
/// which is the order their `MAKE_FUNCTION`s run. This counts occurrences per
/// base and asks for the same suffix -- for the same names only, decided by
/// the last segment being one of the `<...>` spellings no program can write.
/// A written name repeated is Python's shadowing, not a collision, and keeps
/// every instance naming the same unit (`tests/cases/redefinition.py`). A count with
/// no suffixed unit behind it means the two sides disagree about how many
/// there are, so the plain name is kept rather than guessed around.
fn resolve_unit_instance(lowering: &mut Lowering<'_>, base: &str) -> String {
    let count = lowering.unit_instances.entry(base.to_owned()).or_insert(0);
    let nth = *count;
    *count += 1;
    // The unit's own name is what follows the last `:` (module separator) or
    // `.` (scope separator) -- whichever comes last. `<genexpr>` has no dot in
    // its qualified form at all, so the colon must count.
    let anonymous = base
        .rsplit(|c| c == '.' || c == ':')
        .next()
        .is_some_and(|simple| simple.starts_with('<'));
    let result = match (nth, anonymous) {
        (0, _) | (_, false) => base.to_owned(),
        (nth, true) => {
            let candidate = format!("{base}.{nth}");
            if lowering.symbols.names_unit(&candidate) {
                candidate
            } else {
                base.to_owned()
            }
        }
    };
    result
}

fn const_from(instruction: &PyInstruction) -> Option<Const> {
    match &instruction.argval {
        JsonValue::Null => Some(Const::None),
        JsonValue::Bool(flag) => Some(Const::Bool(*flag)),
        JsonValue::Number(number) => {
            if number.is_f64() {
                number.as_f64().map(Const::Float)
            } else {
                let decimal = number.to_string();
                Some(match crate::numeric::small_integer(&decimal) {
                    Some(value) => Const::Int(value),
                    None => Const::BigInt(decimal),
                })
            }
        }
        // Just the function's name, not the whole repr. `dis` renders a code
        // object as `<code object f at 0x7f..., file "...", line 1>`, and the
        // address changes between runs -- keeping it would make the printed IR
        // differ every time, which is exactly what a golden file cannot have.
        JsonValue::String(text) if text.starts_with("<code object ") => {
            let rest = &text["<code object ".len()..];
            let name = rest.split(" at ").next().unwrap_or(rest);
            Some(Const::CodeObject(name.to_owned()))
        }
        JsonValue::String(text) => Some(Const::Str(text.clone())),
        // A complex constant, tagged by the bridge -- see `normalize` there.
        // Its `repr` would otherwise arrive as an ordinary string and `0j`
        // would load as the text `"0j"`.
        JsonValue::Object(_) if crate::numeric::bigint_decimal(&instruction.argval).is_some() => {
            crate::numeric::bigint_decimal(&instruction.argval).map(|decimal| Const::BigInt(decimal.to_owned()))
        }
        // `...`, tagged by the bridge. It loads as the text CPython prints for
        // it; the lowering also remembers which values it is, for indexing.
        JsonValue::Object(map) if map.len() == 1 && map.contains_key("__pyib_ellipsis__") => {
            Some(Const::Str("Ellipsis".to_owned()))
        }
        JsonValue::Object(map) if map.len() == 1 => match map.get("__pyib_complex__") {
            Some(JsonValue::Array(parts)) if parts.len() == 2 => {
                let (re, im) = match (parts[0].as_f64(), parts[1].as_f64()) {
                    (Some(re), Some(im)) => (re, im),
                    _ => return None,
                };
                Some(Const::Complex(re, im))
            }
            _ => None,
        },
        JsonValue::Object(_) => None,
        // Nests: a tuple constant may hold tuples.
        JsonValue::Array(items) => items
            .iter()
            .map(|item| {
                const_from(&PyInstruction {
                    opname: "LOAD_CONST".to_owned(),
                    arg: None,
                    argval: item.clone(),
                    argrepr: String::new(),
                    offset: 0,
                })
            })
            .collect::<Option<Vec<_>>>()
            .map(Const::Tuple),
    }
}

fn lower_const(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: super::types::BlockId,
) -> Result<ValueId, LowerError> {
    // `b"..."`: its byte values, built into a bytes object the way
    // `bytes([...])` builds one (the bridge tags it; see `normalize`).
    if let Some(JsonValue::Array(octets)) = instruction.argval.get("__pyib_bytes__") {
        let mut items = Vec::with_capacity(octets.len());
        for octet in octets {
            let Some(octet) = octet.as_i64() else {
                return Err(lowering.refuse(Some(instruction), "malformed bytes constant"));
            };
            let item = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const { dst: item, value: Const::Int(octet) });
            items.push(item);
        }
        let list = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::BuildSeq { dst: list, items, tuple: false });
        let dst = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
            dst,
            builtin: Builtin::Bytes,
            args: vec![list],
            key: None,
            reverse: None,
            sep: None,
            end: None,
        });
        return Ok(dst);
    }
    crate::numeric::validate_json_constants(&instruction.argval)
        .map_err(|message| lowering.refuse(Some(instruction), message))?;
    let Some(value) = const_from(instruction) else {
        // Named rather than lumped together: a code object is a nested `def`,
        // which is the single most common thing standing between a module body
        // and the IR, and it wants a different fix from a tuple constant.
        let what = match &instruction.argval {
            JsonValue::String(text) if text.starts_with("<code object ") => {
                "a code object constant (a nested def) is not lowered to IR yet"
            }
            _ => "unsupported constant",
        };
        return Err(lowering.refuse(Some(instruction), what));
    };
    let dst = lowering.func.new_value();
    let is_ellipsis = |value: &JsonValue| {
        value.as_object().is_some_and(|map| map.len() == 1 && map.contains_key("__pyib_ellipsis__"))
    };
    if is_ellipsis(&instruction.argval) {
        lowering.ellipsis_values.insert(dst);
    } else if let (JsonValue::Array(items), Const::Tuple(elements)) = (&instruction.argval, &value) {
        if items.iter().any(is_ellipsis) {
            let marked = items
                .iter()
                .zip(elements)
                .map(|(item, element)| match is_ellipsis(item) {
                    true => Const::Str(ELLIPSIS_MARK.to_owned()),
                    false => element.clone(),
                })
                .collect();
            lowering.ellipsis_tuples.insert(dst, marked);
        }
    }
    lowering
        .func
        .block_mut(block)
        .insts
        .push(Inst::Const { dst, value });
    Ok(dst)
}

/// Stands for `...` among `ellipsis_tuples`' elements; not spellable as a
/// Python string constant the bridge would send.
const ELLIPSIS_MARK: &str = "\u{0}pyib-ellipsis";

/// The argrepr the bytecode bridge gives a LOAD_FAST that was LOAD_FAST_CHECK
/// (`UNBOUND_CHECK` in `python_bytecode.py`).
pub const UNBOUND_CHECK: &str = "$unbound-check";
/// `CheckBound` on a local rather than a class binding: the name after this
/// prefix is the local's, and the check raises UnboundLocalError.
pub const UNBOUND_LOCAL_PREFIX: &str = "$local:";

/// The constant `del x` stores into a local: codegen gives it TAG_UNSET, which
/// is what a checked read (`CheckBound` on `$local:x`) raises on. A string
/// marker for the same reason as `ELLIPSIS_MARK`: no program text can spell it,
/// and it needs no new constant kind in the IR or its snapshot schema.
pub const UNSET_MARK: &str = "\u{0}pyib-unset";

/// The message of the UnboundLocalError a read of local `name` raises.
pub fn unbound_local_message(name: &str) -> String {
    format!("cannot access local variable '{name}' where it is not associated with a value")
}

/// Mark each `LOAD_FAST` that some path reaches without assigning the local,
/// as CPython's compiler does when it emits `LOAD_FAST_CHECK`.
///
/// For the source frontend, whose units have no CPython to decide this. The
/// same forward "definitely assigned" analysis over the instruction stream:
/// the parameters are assigned on entry, `STORE_FAST` assigns, `DELETE_FAST`
/// and `LOAD_FAST_AND_CLEAR` unassign, paths meet by intersection, and a
/// handler is entered with the state before any instruction its range covers.
/// Erring towards a check is safe -- a check on a local that is in fact
/// assigned never fires -- so the only requirement is that no read that can
/// miss goes unmarked.
pub fn mark_unbound_checks(unit: &mut CodeUnit) {
    if unit.is_module_body || is_class_body(unit) || unit.instructions.is_empty() {
        return;
    }
    let fast = |opname: &str| matches!(opname, "LOAD_FAST" | "STORE_FAST" | "DELETE_FAST" | "LOAD_FAST_AND_CLEAR");
    let mut slots: HashMap<String, usize> = HashMap::new();
    for name in unit.varnames.iter().map(String::as_str).chain(
        unit.instructions.iter().filter(|i| fast(&i.opname)).filter_map(|i| i.argval.as_str()),
    ) {
        let next = slots.len();
        slots.entry(name.to_owned()).or_insert(next);
    }
    let words = slots.len().div_ceil(64).max(1);
    let set = |bits: &mut [u64], slot: usize, on: bool| {
        if on { bits[slot / 64] |= 1 << (slot % 64) } else { bits[slot / 64] &= !(1 << (slot % 64)) }
    };
    let mut entry = vec![0u64; words];
    let params = unit.varnames.iter().take(unit.arg_count).map(String::as_str)
        .chain(unit.vararg_name.as_deref())
        .chain(unit.kwarg_name.as_deref());
    for name in params {
        if let Some(&slot) = slots.get(name) {
            set(&mut entry, slot, true);
        }
    }
    let index_of: HashMap<usize, usize> =
        unit.instructions.iter().enumerate().map(|(index, i)| (i.offset, index)).collect();
    let count = unit.instructions.len();
    let mut states: Vec<Option<Vec<u64>>> = vec![None; count];
    let mut work = vec![0usize];
    states[0] = Some(entry);
    let meet = |states: &mut Vec<Option<Vec<u64>>>, work: &mut Vec<usize>, at: usize, bits: &[u64]| {
        match &mut states[at] {
            None => {
                states[at] = Some(bits.to_vec());
                work.push(at);
            }
            Some(old) => {
                let mut changed = false;
                for (word, incoming) in old.iter_mut().zip(bits) {
                    let next = *word & incoming;
                    changed |= next != *word;
                    *word = next;
                }
                if changed {
                    work.push(at);
                }
            }
        }
    };
    while let Some(index) = work.pop() {
        let instruction = &unit.instructions[index];
        let mut bits = states[index].clone().unwrap_or_default();
        if let Some(handler) = covering_entry(&unit.exception_table, instruction.offset)
            .and_then(|entry| index_of.get(&entry.target).copied())
        {
            meet(&mut states, &mut work, handler, &bits);
        }
        let opname = instruction.opname.as_str();
        if let Some(&slot) = instruction.argval.as_str().and_then(|name| slots.get(name)) {
            match opname {
                "STORE_FAST" => set(&mut bits, slot, true),
                "DELETE_FAST" | "LOAD_FAST_AND_CLEAR" => set(&mut bits, slot, false),
                _ => {}
            }
        }
        let target = jump_target(instruction).and_then(|target| index_of.get(&target).copied());
        let branches = is_conditional_jump(opname) || is_iteration_step(opname);
        if branches || is_unconditional_jump(opname) {
            if let Some(target) = target {
                meet(&mut states, &mut work, target, &bits);
            }
        }
        let falls_through = !(is_unconditional_jump(opname) || is_return(opname) || is_raise(opname));
        if falls_through && index + 1 < count {
            meet(&mut states, &mut work, index + 1, &bits);
        }
    }
    for (instruction, state) in unit.instructions.iter_mut().zip(&states) {
        let (Some(state), "LOAD_FAST") = (state, instruction.opname.as_str()) else { continue };
        let Some(&slot) = instruction.argval.as_str().and_then(|name| slots.get(name)) else { continue };
        if state[slot / 64] & (1 << (slot % 64)) == 0 {
            instruction.argrepr = UNBOUND_CHECK.to_owned();
        }
    }
}

fn lower_inst(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: super::types::BlockId,
) -> Result<(), LowerError> {
    let class_callee_fresh = std::mem::replace(&mut lowering.fresh_class_callee, false);
    match instruction.opname.as_str() {
        "LOAD_CONST" => {
            let value = lower_const(lowering, instruction, block)?;
            lowering.push(value);
        }
        "LOAD_SMALL_INT" => {
            let Some(number) = instruction.arg else {
                return Err(lowering.refuse(Some(instruction), "LOAD_SMALL_INT has no operand"));
            };
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst,
                value: Const::Int(number),
            });
            lowering.push(dst);
        }
        "PUSH_NULL" => lowering.push_callee(Callee::Unresolved),
        // Through the callee stack, so the `PUSH_NULL` before every class
        // definition does not leave its marker stranded below this one -- the
        // matching CALL removes only one entry.
        "LOAD_BUILD_CLASS" => {
            if lowering.last_callee() == Some(&Callee::Unresolved) {
                lowering.callees.pop();
            }
            lowering.push_callee(Callee::BuildClass);
        }
        "LOAD_FAST" | "LOAD_NAME" | "LOAD_GLOBAL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "load without a name"));
            };
            // Source lowering emits this unspellable name only for a method
            // passed to a native definition-time decorator. It denotes the raw
            // compiled function, before its class has been bound at runtime.
            if let Some(method) = name.strip_prefix("$pyib$raw_method$") {
                let target = lowering.symbols.resolve(&lowering.unit.module, method);
                if !lowering.unit.is_module_body || !lowering.symbols.is_raw_method(&target) {
                    return Err(lowering.refuse(Some(instruction), "invalid native raw method reference"));
                }
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::FunctionRef { dst, func: target });
                lowering.push(dst);
                return Ok(());
            }
            // `super`, which is a name and not a value here: pyib resolves the
            // base at compile time, so there is no super *object* to build and
            // nothing for this load to push but the placeholder
            // `LOAD_SUPER_ATTR` drops. The trade is that `super` used any other
            // way -- `s = super()`, `print(super)` -- reads as `None`; the first
            // is then a call on a `None` value, which refuses, and the second
            // prints the wrong thing for code nobody writes. Gated on the name
            // being unbound, so a variable called `super` still shadows it.
            // `object.__setattr__(...)`, the raw store a `__setattr__` override
            // ends in. Only that spelling: `object` as a value, `object()`
            // and its other attributes stay refused at the load below.
            if name == "object" && instruction.opname != "LOAD_FAST"
                && !lowering.is_bound_name(&name)
                && !lowering.symbols.is_module_global(&lowering.symbols.resolve(&lowering.unit.module, &name))
                && next_attribute_is(lowering, instruction, "__setattr__")
            {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const { dst, value: Const::None });
                lowering.push(dst);
                lowering.push_callee(Callee::ObjectType);
                return Ok(());
            }
            if name == "super" && !lowering.is_bound_name(&name) {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::None,
                });
                lowering.push(dst);
                return Ok(());
            }
            // A name that resolves to something callable becomes a pending
            // callee rather than a value: pyib has no first-class functions in
            // this subset, so it can never be anything else.
            // Between `LOAD_BUILD_CLASS` and its `CALL`, a name is a *base
            // class* being passed as an argument rather than something to call.
            // Resolving it to a callee left the argument off the value stack and
            // the class definition refused for "too few arguments" -- which is
            // every program that subclasses anything. The emitter pushes a
            // placeholder here for the same reason, and nothing reads it: the
            // bases were resolved by `collect_classes` before this ran.
            if lowering.last_callee() == Some(&Callee::BuildClass)
                && lowering.symbols.module_ref(&lowering.unit.module, &name).is_none()
            {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::Int(0),
                });
                lowering.push(dst);
                return Ok(());
            }
            // An exception class is a *value*, not a pending callee, and the
            // emitter agrees: it pushes a `TAG_EXC_CLASS` payload and lets the
            // `CALL` read the callee off the stack. Both shapes need that --
            // `except ValueError` never calls anything, and `raise ValueError(x)`
            // does -- so the marker a `PUSH_NULL` left is converted rather than
            // dropped, and the `CALL` finds `ExcClassValue` where it looks.
            if instruction.opname != "LOAD_FAST"
                && lowering.symbols.is_exception_class(&lowering.unit.module, &name)
                && !lowering.symbols.is_module_global(&lowering.symbols.resolve(&lowering.unit.module, &name))
            {
                // The marker is spelled two ways: a separate `PUSH_NULL`, or bit
                // 0 of this very `LOAD_GLOBAL`. `raise ValueError("x")` from
                // inside a function takes the second, so handling only the first
                // left its `CALL` with no callee at all.
                let pushed = lowering.pending_call_here();
                let folded = instruction.opname == "LOAD_GLOBAL"
                    && instruction.arg.is_some_and(|arg| arg & 1 == 1);
                if pushed {
                    lowering.callees.pop();
                }
                if pushed || folded {
                    lowering.push_callee(Callee::ExcClassValue);
                }
                let dst = lowering.func.new_value();
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::ExcClass { dst, name });
                lowering.push(dst);
                return Ok(());
            }
            // A module reference is checked first and only for the loads that
            // can carry one -- `LOAD_FAST` never names a module -- which is the
            // order `emit_load` uses.
            let module_ref = (instruction.opname != "LOAD_FAST")
                .then(|| lowering.symbols.module_ref(&lowering.unit.module, &name))
                .flatten()
                .map(|source| Callee::ModuleRef(source.to_owned()));
            // `LOAD_FAST` names a local slot, and a local of the same name as a
            // module function is not that function: a nested `def helper()`, or
            // a parameter called `helper`, shadows the module's `helper` for the
            // whole body. Resolving the name against the module regardless of
            // the opcode called the *outer* one, silently and with no refusal --
            // the only way to get a wrong answer out of a name that shadows.
            let names_a_local = instruction.opname == "LOAD_FAST";
            let resolved = lowering.symbols.resolve(&lowering.unit.module, &name);
            // Imported aliases may have a different bare name, including a
            // package re-export. Resolve the binding before deciding its shape.
            let imported_function = lowering.symbols.is_static_callee(&resolved)
                && !lowering.symbols.is_class(&resolved)
                && !lowering.symbols.is_module_global(&resolved);
            let callee = if let Some(module_ref) = module_ref {
                Some(module_ref)
            } else if !names_a_local && !lowering.symbols.is_module_global(&resolved)
                && (lowering.functions.contains(&name) || imported_function) {
                // A function in call position stays a direct call by name. Anywhere
                // else it is a value -- `f = work`, `return work`, `build(work, x)`
                // -- carried under `TAG_FUNCTION` and dispatched by `CallValue`. The
                // same `in_call` split the class arm makes below. Ordinary generator
                // values still refuse; the internal decorator reference above is
                // the bounded path that can carry a raw generator method.
                let in_call = lowering.pending_call_here()
                    || (instruction.opname == "LOAD_GLOBAL"
                        && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                let qualified = lowering.symbols.resolve(&lowering.unit.module, &name);
                if !in_call {
                    if lowering.symbols.is_generator(&qualified) {
                        return Err(lowering.refuse(Some(instruction),
                            format!("generator function '{name}' is used as a value, which is not supported")));
                    }
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::FunctionRef {
                        dst,
                        func: qualified,
                    });
                    lowering.push(dst);
                    return Ok(());
                }
                Some(Callee::Static(name.clone()))
            } else if !names_a_local && !lowering.symbols.is_module_global(&resolved)
                && (lowering.classes.contains(&name) || lowering.symbols.is_class(&resolved)) {
                // A class in *call* position -- a `PUSH_NULL` marker is pending
                // on the callee stack -- stays a compile-time callee, resolved
                // to `Construct` by the `CALL`. Anywhere else the class is an
                // ordinary value: `Held = Dog`, `return Cat`, or an argument
                // like `build(Cat, x)`. The emitter makes the same split on
                // `in_call_position`, and this is the same test -- a class pyib
                // cannot call by name has to travel, and travelling it under
                // `TAG_CLASS` is exactly what the emitter does. A `LOAD_GLOBAL`
                // carrying its own NULL bit is call position too: in a function
                // body 3.12 folds the marker into the load, so the pending-marker
                // test alone would read `Cat("x")` there as a class value.
                let in_call = lowering.pending_call_here()
                    || (instruction.opname == "LOAD_GLOBAL"
                        && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                if !in_call {
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::ClassRef {
                        dst,
                        name: name.clone(),
                    });
                    lowering.push(dst);
                    return Ok(());
                }
                Some(Callee::Class(name.clone()))
            } else if lowering.is_bound_name(&name) {
                // A name bound in this unit -- a local slot, or a module
                // global with storage -- is a *value*, never the builtin or
                // `range` constructor it happens to share a name with. CPython
                // already chose the opcode by that binding: `LOAD_FAST` names
                // a varname, and `LOAD_NAME`/`LOAD_GLOBAL` reach a module
                // global, so the builtins are only the fallback for a name
                // nothing binds. Without this, `sum = 0` then `sum + k`
                // resolved the `LOAD_NAME sum` to a `Builtin::Sum` pending
                // callee -- a slot on the callee stack where the `BINARY_OP`
                // owed a value -- and the loop's two entry paths came out at
                // different heights. This also subsumes the `exit` guard, which
                // was the one builtin a `LOAD_FAST` did not resolve to for
                // exactly this reason.
                None
            } else if name == "range" {
                Some(Callee::Range)
            } else {
                let in_call = lowering.pending_call_here()
                    || (instruction.opname == "LOAD_GLOBAL"
                        && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                if !in_call {
                    if let Some(ty) = super::builtin_types::BuiltinType::identity_from_name(&name) {
                        let dst = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::ClassRef {
                            dst,
                            name: ty.reference(),
                        });
                        lowering.push(dst);
                        return Ok(());
                    }
                }
                Builtin::from_name(&name).map(Callee::Builtin)
            };
            if let Some(callee) = callee {
                // Replace the marker `PUSH_NULL` (or the NULL bit on this very
                // instruction) left behind, rather than stacking a second one.
                //
                // A module reference is the exception, and the emitter makes it
                // for the same reason: the module is not the callable, the
                // member the next `LOAD_ATTR` resolves is, and that member may
                // itself be a value -- `platformdirs.PlatformDirs(...)` reads a
                // class out of a global, so the marker still has to be there for
                // the CALL when the attribute load pushes a value.
                let is_module = matches!(callee, Callee::ModuleRef(_));
                // A `LOAD_GLOBAL` carrying its own NULL bit is its own marker:
                // a `PUSH_NULL` before it belongs to an enclosing call --
                // `type(x)(y)` in a function is `PUSH_NULL; LOAD_GLOBAL (NULL +
                // type)` -- and has to stay for that call.
                let own_marker = instruction.opname == "LOAD_GLOBAL"
                    && instruction.arg.is_some_and(|arg| arg & 1 == 1);
                if !is_module && !own_marker && lowering.pending_call_here() {
                    lowering.callees.pop();
                }
                // 3.12 folds the call's NULL into `LOAD_GLOBAL (NULL + np)`.
                // The module is not the callee, so the marker goes under it:
                // a callable member's load removes it again (`take_marker`),
                // and a value member -- `np.float64(1.5)` -- is the indirect
                // call the marker is for.
                if is_module
                    && instruction.opname == "LOAD_GLOBAL"
                    && instruction.arg.is_some_and(|arg| arg & 1 == 1)
                {
                    lowering.push_callee(Callee::Unresolved);
                }
                lowering.push_callee(callee);
                return Ok(());
            }
            // The name resolved to nothing callable, so it is a value -- but a
            // `LOAD_GLOBAL` with bit 0 set folded a `PUSH_NULL` into itself, and
            // that marker still has to exist. Without it `sep.join(parts)` --
            // where 3.12 spells the marker this way and the attribute load
            // carries no method bit -- reached its `CALL` with nothing pending
            // and refused for a callee it had simply dropped.
            if instruction.opname == "LOAD_GLOBAL" && instruction.arg.is_some_and(|arg| arg & 1 == 1)
            {
                lowering.push_callee(Callee::Unresolved);
            }
            // `LOAD_FAST` is the only load that certainly names a local; the
            // others reach a module-level binding, and treating one as a local
            // would read a fresh empty slot instead -- silently, and with a
            // plausible zero.
            if instruction.opname != "LOAD_FAST" {
                // `from os import sep` binds a *builtin* member, which has no
                // storage to load: the alias map reaches `os:sep` and the
                // registry answers for it, the way the emitter resolves such an
                // alias eagerly at its load site.
                let qualified = lowering.symbols.resolve(&lowering.unit.module, &name);
                let dotted = qualified.replace(':', ".");
                match lowering.symbols.builtin_member(&dotted) {
                    Some(MemberShape::Value(tag)) => {
                        let dst = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::ModuleMember {
                            dst,
                            qualified: dotted,
                            tag,
                        });
                        lowering.push(dst);
                        return Ok(());
                    }
                    Some(MemberShape::Callable(_)) => {
                        // `isinstance(x, OrderedDict)`, `f = defaultdict`: a
                        // collections class outside call position is its class
                        // identity, the value `type(x)` gives for one.
                        let in_call = lowering.pending_call_here()
                            || (instruction.opname == "LOAD_GLOBAL"
                                && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                        let identity = match dotted.as_str() {
                            "collections.OrderedDict" => Some(super::builtin_types::BuiltinType::OrderedDict),
                            "collections.defaultdict" => Some(super::builtin_types::BuiltinType::DefaultDict),
                            "collections.Counter" => Some(super::builtin_types::BuiltinType::Counter),
                            _ => None,
                        };
                        if let (false, Some(ty)) = (in_call, identity) {
                            let dst = lowering.func.new_value();
                            lowering.func.block_mut(block).insts.push(Inst::ClassRef { dst, name: ty.reference() });
                            lowering.push(dst);
                            return Ok(());
                        }
                        if lowering.last_callee() == Some(&Callee::Unresolved) {
                            lowering.callees.pop();
                        }
                        lowering.push_callee(Callee::Stdlib(dotted));
                        return Ok(());
                    }
                    None => {}
                }
                // `__name__` is a compile-time fact: the unit's own module.
                // CPython stores it like any global, but no program that never
                // binds the name can tell the difference, and the constant
                // folds the `if __name__ == "__main__":` guard away entirely.
                if name == "__name__" && !binds_name(lowering.unit, "__name__") {
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::Const {
                        dst,
                        value: Const::Str(lowering.unit.module.clone()),
                    });
                    lowering.push(dst);
                    return Ok(());
                }
                if !binds_a_global(lowering.unit, &instruction.opname) {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("'{name}' is neither a local nor a module global"),
                    ));
                }
                let dst = lowering.func.new_value();
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::LoadGlobal { dst, name });
                if lowering.symbols.is_class(&resolved) || lowering.symbols.is_deleted_global(&resolved) {
                    lowering.func.block_mut(block).insts.push(Inst::CheckBound { val: dst, name: resolved });
                }
                lowering.push(dst);
                return Ok(());
            }
            let local = lowering.func.local(&name);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::LoadLocal { dst, local });
            // CPython emitted LOAD_FAST_CHECK: some path reaches this read
            // without assigning the local, so the read raises
            // UnboundLocalError on that path (`UNBOUND_CHECK` in the bridge).
            if instruction.argrepr == UNBOUND_CHECK {
                lowering.func.block_mut(block).insts.push(Inst::CheckBound {
                    val: dst,
                    name: format!("{UNBOUND_LOCAL_PREFIX}{name}"),
                });
            }
            lowering.push(dst);
        }
        // A cell: a one-element list in the local slot of the name it belongs
        // to. Everything about a captured variable follows from that -- the
        // enclosing scope and every closure over it hold the *same* list row,
        // so a write through any of them is seen by all, which is what makes a
        // closure a closure rather than a copy.
        //
        // A parameter that is captured is made a cell at offset 0, *after* the
        // argument has arrived, so the cell has to start with the value the
        // local already holds. Starting it empty is the shape of a bug that
        // reads `None` where the caller passed 3.
        "MAKE_CELL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "MAKE_CELL without a name"));
            };
            let is_parameter = lowering
                .unit
                .varnames
                .iter()
                .take(lowering.unit.arg_count)
                .any(|param| *param == name)
                || lowering.unit.vararg_name.as_deref() == Some(&name)
                || lowering.unit.kwarg_name.as_deref() == Some(&name);
            let local = lowering.func.local(&name);
            let initial = lowering.func.new_value();
            if is_parameter {
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::LoadLocal { dst: initial, local });
            } else {
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst: initial,
                    value: Const::None,
                });
            }
            let cell = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::BuildSeq {
                dst: cell,
                items: vec![initial],
                tuple: false,
            });
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::StoreLocal { local, val: cell });
            lowering.cells.insert(name);
        }
        // The closure this unit was called through, into a local of its own so
        // that a call the body makes later cannot disturb it -- the global it
        // is read from belongs to whichever call is being dispatched *now*.
        "COPY_FREE_VARS" => {
            if lowering.closure_is_parameter() {
                // Already in its local: the parameter of the same name.
                return Ok(());
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::BindClosure { dst });
            let local = lowering.func.local(CLOSURE_LOCAL);
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::StoreLocal { local, val: dst });
        }
        // The cell itself, for the `BUILD_TUPLE` that hands it to a nested
        // `def`. A cell is an ordinary value in an ordinary local, so this is a
        // load and nothing more.
        "LOAD_CLOSURE" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "LOAD_CLOSURE without a name"));
            };
            // An enclosing scope's free cell may be forwarded into another
            // nested closure. It lives in the bound closure, not a local slot.
            let dst = lowering.emit_cell_lookup(block, instruction, &name)?;
            lowering.push(dst);
        }
        "LOAD_DEREF" | "STORE_DEREF" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "a deref without a name"));
            };
            // `__class__` is a cell CPython adds to every method of a class
            // that mentions `super()` or `__class__`, and it is the *only* cell
            // no enclosing unit creates -- the class body machinery does. The
            // one use pyib models is the one `LOAD_SUPER_ATTR` consumes, so it
            // pushes a placeholder for that instruction to drop, and anything
            // else that reads it is refused rather than handed a cell that was
            // never built.
            if name == "__class__" {
                if instruction.opname == "STORE_DEREF" {
                    return Err(lowering.refuse(Some(instruction), "'__class__' cannot be assigned"));
                }
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::None,
                });
                lowering.push(dst);
                return Ok(());
            }
            let cell = lowering.emit_cell_lookup(block, instruction, &name)?;
            let zero = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: zero,
                value: Const::Int(0),
            });
            if instruction.opname == "LOAD_DEREF" {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: cell,
                    index: zero,
                });
                lowering.push(dst);
            } else {
                let val = lowering.pop(instruction)?;
                lowering.func.block_mut(block).insts.push(Inst::SetSubscript {
                    container: cell,
                    index: zero,
                    value: val,
                });
            }
        }
        "STORE_FAST" | "STORE_NAME" | "STORE_GLOBAL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "store without a name"));
            };
            // Same asymmetry as the loads: a `STORE_NAME` at module level binds
            // a global that other units read, and writing it to a local slot
            // would lose the binding rather than fail.
            if instruction.opname != "STORE_FAST" {
                if !binds_a_global(lowering.unit, &instruction.opname) {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("'{name}' is neither a local nor a module global"),
                    ));
                }
                let val = lowering.pop(instruction)?;
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::StoreGlobal { name, val });
                return Ok(());
            }
            let val = lowering.pop(instruction)?;
            let local = lowering.func.local(&name);
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::StoreLocal { local, val });
        }
        "BINARY_OP" | "BINARY_ADD" | "BINARY_SUBTRACT" | "BINARY_MULTIPLY"
        | "BINARY_FLOOR_DIVIDE" | "BINARY_MODULO" => {
            let symbol = match instruction.opname.as_str() {
                "BINARY_OP" => instruction.argrepr.clone(),
                "BINARY_ADD" => "+".to_owned(),
                "BINARY_SUBTRACT" => "-".to_owned(),
                "BINARY_MULTIPLY" => "*".to_owned(),
                "BINARY_FLOOR_DIVIDE" => "//".to_owned(),
                _ => "%".to_owned(),
            };
            let Some(op) = BinOp::from_symbol(&symbol) else {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("binary operator '{}' is not lowered yet", symbol.trim()),
                ));
            };
            let rhs = lowering.pop(instruction)?;
            let lhs = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Bin {
                dst,
                op,
                lhs,
                rhs,
                offset: instruction.offset,
            });
            lowering.push(dst);
        }
        "IS_OP" | "CONTAINS_OP" => {
            let negated = instruction.arg.unwrap_or(0) == 1;
            let op = match (instruction.opname.as_str(), negated) {
                ("IS_OP", false) => CmpOp::Is,
                ("IS_OP", true) => CmpOp::IsNot,
                (_, false) => CmpOp::In,
                (_, true) => CmpOp::NotIn,
            };
            let rhs = lowering.pop(instruction)?;
            let lhs = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::Cmp { dst, op, lhs, rhs });
            lowering.push(dst);
        }
        "COMPARE_OP" => {
            let Some(op) = CmpOp::from_symbol(&instruction.argrepr) else {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!(
                        "comparison '{}' is not lowered yet",
                        instruction.argrepr.trim()
                    ),
                ));
            };
            let rhs = lowering.pop(instruction)?;
            let lhs = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::Cmp { dst, op, lhs, rhs });
            lowering.push(dst);
        }
        "UNARY_NEGATIVE" | "UNARY_NOT" | "UNARY_INVERT" => {
            let op = match instruction.opname.as_str() {
                "UNARY_NEGATIVE" => UnOp::Neg,
                "UNARY_NOT" => UnOp::Not,
                _ => UnOp::Invert,
            };
            let val = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::Un { dst, op, val });
            lowering.push(dst);
        }
        "POP_TOP" => {
            lowering.pop(instruction)?;
            // A `with` whose `__exit__` swallowed the exception pops the
            // bound `__exit__` -- the manager, in this model -- instead of
            // calling it, so the `ContextExit` waiting for that call goes too.
            // Otherwise the path rejoins the normal exit with one pending call
            // more than it has.
            if lowering.callees.last().is_some_and(|pending| {
                pending.callee == Callee::ContextExit && pending.value_height == lowering.stack.len()
            }) {
                lowering.callees.pop();
            }
        }
        // `[.., exc]` becomes `[.., prev, exc]`, preserving outer handlers.
        "PUSH_EXC_INFO" => {
            let exc = lowering.pop(instruction)?;
            let previous = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ExcPush {
                dst: previous,
                exc,
            });
            lowering.push(previous);
            lowering.push(exc);
        }
        // Restore the saved handler state before continuing or reraising.
        "POP_EXCEPT" => {
            let previous = lowering.pop(instruction)?;
            lowering.func.block_mut(block).insts.push(Inst::ExcHandled { previous });
        }
        // `[.., exc, cls]` becomes `[.., exc, matched]`: the exception stays,
        // because the clause that matches binds it and the one that does not
        // leaves it for the next `CHECK_EXC_MATCH`.
        "CHECK_EXC_MATCH" => {
            let cls = lowering.pop(instruction)?;
            let exc = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering.push(exc);
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::ExcMatches { dst, exc, cls });
            lowering.push(dst);
        }
        // 3.12 inlines a comprehension into the enclosing frame, so it borrows
        // the loop variable's slot: this saves what was there and the
        // `STORE_FAST` after `END_FOR` puts it back. pyib has no unbound locals
        // -- every slot always holds something -- so there is nothing to clear,
        // and the saved value is only ever stored back, never read. That leaves
        // an ordinary load, which is what the emitter's arm reduces to as well.
        "LOAD_FAST_AND_CLEAR" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "load without a name"));
            };
            let local = lowering.func.local(&name);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::LoadLocal { dst, local });
            lowering.push(dst);
        }
        // `LIST_APPEND(n)`: the element is on top and the list sits `n` slots
        // down, because it stays put while the loop fills it. Reaching past the
        // values between them is free here -- the stack is a list of names
        // rather than memory -- so only the append survives into the IR, and
        // the element is the only thing popped.
        "LIST_APPEND" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "LIST_APPEND has an invalid depth")
                })?;
            let value = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(
                    lowering.refuse(Some(instruction), "LIST_APPEND reaches below the stack")
                );
            }
            let list = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::ListAppend { list, value });
        }
        // `assert x, "why"` calls the class this pushes; a message-less
        // `assert x` raises it without ever calling it. CPython leaves no
        // `PUSH_NULL` for either, so the marker is pushed here and dropped by
        // the raise when no call turned up -- which is exactly what the emitter
        // does with its own `CallTarget::AssertionError`.
        // `with cm as name:`. CPython pops the manager and pushes its bound
        // `__exit__` followed by `__enter__()`'s result; pyib has no objects
        // with those methods -- only a file, which is its own `__enter__` -- so
        // both slots get the manager itself.
        //
        // In a program where some class defines `__enter__` or `__exit__`, the
        // manager may be one of its instances, so the bound value is the call
        // `manager.__enter__()`; codegen answers it for a file with the file
        // itself (`emit_context_protocol`), so both kinds share one lowering.
        // The source frontend keeps the manager in a temporary and asks for
        // the two halves separately (`frontend::stack::WITH_EXIT_ONLY` and
        // `WITH_ENTER_ONLY`): an exit-only one is the file-era shape, the
        // manager standing in for its own `__exit__`; an enter-only one is
        // just the bound value.
        "BEFORE_WITH" if instruction.arg == Some(WITH_EXIT_ONLY) => {
            let manager = lowering.pop(instruction)?;
            lowering.push_callee(Callee::ContextExit);
            lowering.push(manager);
            lowering.push(manager);
        }
        "BEFORE_WITH" if instruction.arg == Some(WITH_ENTER_ONLY) => {
            let manager = lowering.pop(instruction)?;
            let entered = enter_context(lowering, block, manager);
            lowering.push(entered);
        }
        // The source frontend's exception path (`with_items`): the manager on
        // top of the caught exception, replaced by `__exit__`'s answer, as
        // `WITH_EXCEPT_START` below leaves it.
        "WITH_EXCEPT_EXIT" => {
            let manager = lowering.pop(instruction)?;
            let exc = *lowering.stack.last().ok_or_else(|| lowering.refuse(Some(instruction),
                "a `with` exception path with no exception on the stack"))?;
            let dst = exit_context(lowering, block, manager, exc);
            lowering.push(dst);
        }
        "BEFORE_WITH" => {
            let manager = lowering.pop(instruction)?;
            lowering.push_callee(Callee::ContextExit);
            lowering.push(manager);
            let entered = enter_context(lowering, block, manager);
            lowering.push(entered);
        }
        // The exception path's `__exit__`: it pushes without consuming the
        // exception triple below it. For a file it suppresses nothing. For a
        // class's instance it is `manager.__exit__(type(e), e, None)`, whose
        // truth the following `POP_JUMP_IF_TRUE` reads to swallow the
        // exception; the manager is the value `BEFORE_WITH` left, four slots
        // down beneath the lasti slot, the previous exception and `e`. From
        // 3.14 the bridge passes 5: the prologue keeps one more slot.
        "WITH_EXCEPT_START" => {
            let depth = lowering.stack.len();
            let below = instruction.arg.filter(|&arg| arg > 0).map_or(4, |arg| arg as usize);
            let dst = if lowering.symbols.has_context_managers() && depth >= below {
                let (manager, exc) = (lowering.stack[depth - below], lowering.stack[depth - 1]);
                exit_context(lowering, block, manager, exc)
            } else {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::Bool(false),
                });
                dst
            };
            lowering.push(dst);
        }
        "LOAD_ASSERTION_ERROR" => {
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ExcClass {
                dst,
                name: "AssertionError".to_owned(),
            });
            lowering.push(dst);
            lowering.push_callee(Callee::AssertionError);
        }
        // `del x` of a local: CPython raises UnboundLocalError if `x` is
        // already unbound, then unbinds it, so a later read (which CPython
        // marks LOAD_FAST_CHECK) raises too. A read, a check, and a store of
        // the unset marker. `except E as e` ends in exactly this for `e`,
        // right after storing None, so there the check is a constant.
        "DELETE_FAST" => {
            let name = extract_name(instruction)
                .ok_or_else(|| lowering.refuse(Some(instruction), "DELETE_FAST without a name"))?;
            let local = lowering.func.local(&name);
            let current = lowering.func.new_value();
            let unset = lowering.func.new_value();
            let insts = &mut lowering.func.block_mut(block).insts;
            insts.push(Inst::LoadLocal { dst: current, local });
            insts.push(Inst::CheckBound { val: current, name: format!("{UNBOUND_LOCAL_PREFIX}{name}") });
            insts.push(Inst::Const { dst: unset, value: Const::Str(UNSET_MARK.to_owned()) });
            insts.push(Inst::StoreLocal { local, val: unset });
        }
        // `del x` of a module global: NameError if it is already unbound,
        // then the unset marker, which every read of a deleted global checks
        // for (`deleted_globals`). `except E as e` at module level ends in
        // exactly this for `e`. A name that is not a global variable -- a
        // `def` or a class -- keeps its binding, as it always did.
        "DELETE_NAME" | "DELETE_GLOBAL" => {
            let name = extract_name(instruction)
                .ok_or_else(|| lowering.refuse(Some(instruction), "delete without a name"))?;
            let resolved = lowering.symbols.resolve(&lowering.unit.module, &name);
            let global = instruction.opname == "DELETE_GLOBAL" || lowering.unit.is_module_body;
            if global && lowering.symbols.is_deleted_global(&resolved) && lowering.symbols.is_module_global(&resolved) {
                let current = lowering.func.new_value();
                let unset = lowering.func.new_value();
                let insts = &mut lowering.func.block_mut(block).insts;
                insts.push(Inst::LoadGlobal { dst: current, name: resolved.clone() });
                insts.push(Inst::CheckBound { val: current, name: resolved.clone() });
                insts.push(Inst::Const { dst: unset, value: Const::Str(UNSET_MARK.to_owned()) });
                insts.push(Inst::StoreGlobal { name: resolved, val: unset });
            }
        }
        // Both are pure stack shape, and in SSA that is all they are: a value
        // is immutable, so duplicating its id is a duplicate of the value.
        // The emitter has to move the runtime slots around (`emit_copy`,
        // `emit_swap`) because its stack is memory.
        "COPY" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| lowering.refuse(Some(instruction), "COPY has an invalid depth"))?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "COPY reaches below the stack"));
            }
            let value = lowering.stack[lowering.stack.len() - depth];
            lowering.push(value);
        }
        "SWAP" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 2)
                .ok_or_else(|| lowering.refuse(Some(instruction), "SWAP has an invalid depth"))?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "SWAP reaches below the stack"));
            }
            let top = lowering.stack.len() - 1;
            lowering.stack.swap(top, top + 1 - depth);
        }
        // `a, b = seq`. Every index is a constant here -- that is the whole
        // difference from `UNPACK_EX` -- so this is n subscripts and no new
        // instruction. Elements are pushed right to left, so the first lands on
        // top, which is what the `STORE_FAST`s that follow expect.
        "UNPACK_SEQUENCE" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "UNPACK_SEQUENCE missing element count")
                })?;
            let sequence = lowering.pop(instruction)?;
            for index in (0..count).rev() {
                let position = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst: position,
                    value: Const::Int(index as i64),
                });
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: sequence,
                    index: position,
                });
                lowering.push(dst);
            }
        }
        // `a, *rest = xs`, and the two other shapes it comes in. CPython
        // builds the starred list with a loop; here it is a *slice*, and the
        // fixed targets are subscripts -- which is the same trick
        // `UNPACK_SEQUENCE` uses and needs no instruction of its own.
        //
        // The counts are the two halves of the oparg: how many targets before
        // the star, and how many after. Everything between them is the star's,
        // and where that starts and ends depends on the length, so `len` becomes
        // an ordinary value and the arithmetic ordinary instructions.
        //
        // Pushed in reverse, because the `STORE`s that follow take them off the
        // stack in source order.
        "UNPACK_EX" => {
            let Some(arg) = instruction.arg.and_then(|value| usize::try_from(value).ok()) else {
                return Err(lowering.refuse(Some(instruction), "UNPACK_EX missing its counts"));
            };
            let before = arg & 0xFF;
            let after = (arg >> 8) & 0xFF;
            let sequence = lowering.pop(instruction)?;

            let constant = |lowering: &mut Lowering<'_>, value: i64| {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::Int(value),
                });
                dst
            };
            // `len(xs) - after`, where the star stops and the trailing targets
            // begin. Only built when something needs it.
            let tail_start = if after > 0 {
                let length = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                    dst: length,
                    builtin: Builtin::Len,
                    args: vec![sequence],
                    key: None,
                    reverse: None,
                    sep: None,
                    end: None,
                });
                let count = constant(lowering, after as i64);
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Bin {
                    dst,
                    op: BinOp::Sub,
                    lhs: length,
                    rhs: count,
                    offset: instruction.offset,
                });
                Some(dst)
            } else {
                None
            };

            // Trailing targets first: `xs[len - after + k]`.
            for index in (0..after).rev() {
                let base = tail_start.expect("a trailing target implies a tail start");
                let position = match index {
                    0 => base,
                    _ => {
                        let step = constant(lowering, index as i64);
                        let dst = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::Bin {
                            dst,
                            op: BinOp::Add,
                            lhs: base,
                            rhs: step,
                            offset: instruction.offset,
                        });
                        dst
                    }
                };
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: sequence,
                    index: position,
                });
                lowering.push(dst);
            }

            // Then the star: everything from `before` up to where the tail
            // begins, which is the end when there is no tail.
            let start = constant(lowering, before as i64);
            let end = match tail_start {
                Some(end) => end,
                None => constant(lowering, 0),
            };
            let sliced = lowering.func.new_value();
            let step = constant(lowering, 1);
            lowering.func.block_mut(block).insts.push(Inst::Slice {
                dst: sliced,
                container: sequence,
                start,
                end,
                step,
                start_none: false,
                end_none: tail_start.is_none(),
                step_none: true,
            });
            // A star target is always a *list*, whatever it unpacked: slicing a
            // tuple gives a tuple, and `a, *rest = (1, 2, 3)` binds `rest` to a
            // list in CPython. The emitter allocates a fresh list here too, so
            // the copy is what both paths do rather than an extra one.
            let star = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                dst: star,
                builtin: Builtin::List,
                args: vec![sliced],
                key: None,
                reverse: None,
                sep: None,
                end: None,
            });
            lowering.push(star);

            // And the leading targets, `xs[0..before]`.
            for index in (0..before).rev() {
                let position = constant(lowering, index as i64);
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: sequence,
                    index: position,
                });
                lowering.push(dst);
            }
        }
        // `import m` / `from m import x`. Both are compile-time only here, so
        // the lowering is stack discipline plus enough to find the resolution
        // codegen needs: `IMPORT_NAME` consumes the level and fromlist
        // constants CPython pushed for it, and `IMPORT_FROM` reads a member off
        // the module *without* consuming it, because the `POP_TOP` at the end of
        // the statement is what removes it.
        "IMPORT_NAME" => {
            let module = name_of(instruction).unwrap_or_default();
            lowering.pop(instruction)?; // fromlist
            lowering.pop(instruction)?; // level
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Import {
                dst,
                module,
                offset: instruction.offset,
            });
            lowering.push(dst);
        }
        "IMPORT_FROM" => {
            let name = name_of(instruction).unwrap_or_default();
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ImportFrom {
                dst,
                name,
                offset: instruction.offset,
            });
            lowering.push(dst);
        }
        // `f"a{x}b"`: one `FORMAT_VALUE` per substitution, then a `BUILD_STRING`
        // over the whole thing -- literal chunks included, as ordinary string
        // constants already on the stack.
        //
        // Bit 2 of the oparg says a format spec was pushed above the value.
        // Keep it in the IR so emission can distinguish constant from computed
        // specs. Bits 0-1 are `!s`/`!r`/`!a`.
        "FORMAT_VALUE" => {
            let flags = instruction.arg.unwrap_or(0);
            let conversion = (flags & 0x03) as u8;
            if conversion == 3 {
                return Err(lowering.refuse(Some(instruction), "f-string !a conversion is not supported"));
            }
            let spec = if flags & 0x04 != 0 {
                Some(lowering.pop(instruction)?)
            } else {
                None
            };
            let val = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::FormatValue {
                    dst,
                    val,
                    spec,
                    conversion,
                });
            lowering.push(dst);
        }
        "BUILD_STRING" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "BUILD_STRING has too few parts"));
            }
            let parts = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildString { dst, parts });
            lowering.push(dst);
        }
        "BUILD_LIST" | "BUILD_TUPLE" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "sequence has too few elements"));
            }
            let items = lowering.stack.split_off(lowering.stack.len() - count);
            // `w[:, a:b]`: a tuple holding slice placeholders is an index,
            // not a value. Nothing is built; the subscript after it takes the
            // parts, three per axis.
            if instruction.opname == "BUILD_TUPLE"
                && items.iter().any(|item| {
                    lowering.slice_parts.contains_key(item) || lowering.ellipsis_values.contains(item)
                })
            {
                let mut parts = Vec::with_capacity(items.len() * 3);
                let mut slices = Vec::with_capacity(items.len());
                for item in &items {
                    match lowering.slice_parts.get(item) {
                        Some(slice) => {
                            // An omitted step is None here, as in CPython's
                            // slice object -- what an instance's
                            // `__getitem__` sees; the array indexer reads
                            // None as "omitted" for any bound.
                            let step = if slice.step_none {
                                let none = lowering.func.new_value();
                                lowering.func.block_mut(block).insts.push(Inst::Const {
                                    dst: none,
                                    value: Const::None,
                                });
                                none
                            } else {
                                slice.step
                            };
                            parts.extend([slice.start, slice.end, step]);
                            slices.push(true);
                        }
                        // An Ellipsis axis: a slice whose three parts are one
                        // value, which no `BUILD_SLICE` produces.
                        None if lowering.ellipsis_values.contains(item) => {
                            parts.extend([*item, *item, *item]);
                            slices.push(true);
                        }
                        None => {
                            parts.extend([*item, *item, *item]);
                            slices.push(false);
                        }
                    }
                }
                // The last slice of the tuple is still `pending_slice`; it is
                // consumed here, not by the subscript that follows.
                if lowering.pending_slice.as_ref().is_some_and(|(marker, _)| items.contains(marker)) {
                    lowering.pending_slice = None;
                }
                let marker = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst: marker,
                    value: Const::None,
                });
                lowering.index_tuples.insert(marker, (parts, slices));
                lowering.push(marker);
                return Ok(());
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::BuildSeq {
                dst,
                items,
                tuple: instruction.opname == "BUILD_TUPLE",
            });
            lowering.push(dst);
        }
        // `{a, b}`. Unlike `BUILD_LIST` this is not a sequence being built --
        // duplicates fold and the order is the table's -- so it gets its own
        // instruction rather than a third flavour of `BuildSeq`.
        "BUILD_SET" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "set has too few elements"));
            }
            let items = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildSet { dst, items });
            lowering.push(dst);
        }
        // `MAP_ADD(n)` is what a dict comprehension writes with, and it is
        // `d[k] = v` -- so it lowers to the instruction that already means
        // that. No new instruction and no new codegen: the lattice knows the
        // container is a dict because `BUILD_MAP` built it, and `SetSubscript`
        // routes on exactly that.
        //
        // The key and the value are popped; the dict stays `n` slots down,
        // the same convention `LIST_APPEND` and `SET_ADD` use.
        "MAP_ADD" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| lowering.refuse(Some(instruction), "MAP_ADD has an invalid depth"))?;
            let value = lowering.pop(instruction)?;
            let key = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "MAP_ADD reaches below the stack"));
            }
            let container = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::SetSubscript { container, index: key, value });
        }
        // `SET_ADD(n)` is `LIST_APPEND(n)` for a set comprehension: the set sits
        // `n` slots down and stays there, and only the element is consumed.
        "SET_ADD" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| lowering.refuse(Some(instruction), "SET_ADD has an invalid depth"))?;
            let value = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "SET_ADD reaches below the stack"));
            }
            let set = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::SetAdd { set, value });
        }
        // `SET_UPDATE(n)`: the same shape as `LIST_EXTEND`, and what a set
        // display with a constant part in it compiles to -- CPython folds
        // `{1, 2, 3}` to a frozenset constant plus this.
        "SET_UPDATE" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(1);
            let source = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "SET_UPDATE reaches below the stack"));
            }
            let set = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::SetUpdate { set, source });
        }
        "BUILD_MAP" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count * 2 {
                return Err(lowering.refuse(Some(instruction), "map has too few operands"));
            }
            let flat = lowering.stack.split_off(lowering.stack.len() - count * 2);
            let pairs = flat.chunks(2).map(|pair| (pair[0], pair[1])).collect();
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildMap { dst, pairs });
            lowering.push(dst);
        }
        // The list being extended stays where it is, `arg` slots down; only the
        // iterable is consumed.
        "LIST_EXTEND" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(1);
            let source = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "LIST_EXTEND has no list"));
            }
            let list = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::ListExtend { list, source });
        }
        // `xs[a:b]`, with an omitted bound spelled as a `None` on the stack.
        // Which bound was omitted is read off the operand's *definition* rather
        // than from the lattice: the emitter's `none_stack` is set only by a
        // direct `LOAD_CONST None`, and a `None` reaching here through a
        // variable is not an omitted bound to it. Reading it any other way would
        // make the two paths disagree about what `xs[x:]` means.
        "BINARY_SLICE" => {
            let end = lowering.pop(instruction)?;
            let start = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let is_none = |lowering: &Lowering<'_>, value: ValueId| {
                lowering.func.block(block).insts.iter().any(|inst| {
                    matches!(inst, Inst::Const { dst, value: Const::None } if *dst == value)
                })
            };
            let start_none = is_none(lowering, start);
            let end_none = is_none(lowering, end);
            let dst = lowering.func.new_value();
            // `BINARY_SLICE` is the two-operand form: whatever step the source
            // wrote came through `BUILD_SLICE` instead.
            let step = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: step,
                value: Const::Int(1),
            });
            lowering.func.block_mut(block).insts.push(Inst::Slice {
                dst,
                container,
                start,
                end,
                step,
                start_none,
                end_none,
                step_none: true,
            });
            lowering.push(dst);
        }
        // `xs[a:b] = v`, the step-less form 3.12 emits for a slice assignment
        // with no third bound. The stack is `[value, container, start, end]`,
        // top last, with an omitted bound spelled as a `None` -- read off the
        // operand's definition exactly as `BINARY_SLICE` reads its own. The
        // value must be a list or a tuple, which the codegen checks by tag;
        // here it is only gathered.
        "STORE_SLICE" => {
            let end = lowering.pop(instruction)?;
            let start = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let value = lowering.pop(instruction)?;
            let is_none = |lowering: &Lowering<'_>, value: ValueId| {
                lowering.func.block(block).insts.iter().any(|inst| {
                    matches!(inst, Inst::Const { dst, value: Const::None } if *dst == value)
                })
            };
            let start_none = is_none(lowering, start);
            let end_none = is_none(lowering, end);
            lowering.func.block_mut(block).insts.push(Inst::SetSlice {
                container,
                start,
                end,
                value,
                start_none,
                end_none,
            });
        }
        // `xs[a:b:c]`. CPython builds a slice *object* and the emitter gives
        // it a compile-time id with allocas behind it -- all to carry three
        // values to the subscript that consumes them. Here they are values
        // already, so the parts wait as they are and the subscript below picks
        // them up: `Inst::Slice` names all three, exactly as `MakeRange` names
        // its bounds instead of leaving them in a side channel.
        // The list a star-unpacked call was built in becomes the tuple it is
        // passed as. CPython builds the list, extends it with each starred
        // iterable, then converts -- and lists and tuples share storage here, so
        // `tuple(xs)` is the whole conversion.
        "CALL_INTRINSIC_1" => {
            if instruction.argrepr.trim() != "INTRINSIC_LIST_TO_TUPLE" {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("intrinsic '{}'", instruction.argrepr.trim()),
                ));
            }
            let list = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                dst,
                builtin: Builtin::Tuple,
                args: vec![list],
                key: None,
                reverse: None,
                sep: None,
                end: None,
            });
            lowering.push(dst);
        }
        // `{**a, **b}` and the mapping a `f(**kw)` call builds: an update of
        // the dict `arg` slots down. (CPython's DICT_MERGE also refuses a key
        // twice; that TypeError is not modelled.)
        "DICT_MERGE" | "DICT_UPDATE" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(1);
            let source = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "DICT_MERGE has no dict"));
            }
            let dict = lowering.stack[lowering.stack.len() - depth];
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                dst,
                obj: dict,
                name: "$merge".to_owned(),
                args: vec![source],
                kwnames: Vec::new(),
                generator: false,
            });
        }
        // `f(*xs, **kw)` with a keyword mapping: the positional part must be
        // a sequence whose elements are known here, and the call is lowered as
        // the ordinary `CALL` it is equivalent to, with the mapping passed
        // last under the keyword name "**" -- bound against the callee's
        // signature at run time (`bind_call_arguments`).
        // A positional sequence only the run time knows goes in as "*" the
        // same way, unless it is the plain `f(*xs)` the `CallStar` below
        // already serves.
        "CALL_FUNCTION_EX"
            if instruction.arg.is_some_and(|flags| flags & 1 != 0)
                || !matches!(
                    lowering.callees.last().map(|pending| &pending.callee),
                    Some(Callee::Stdlib(_) | Callee::Static(_))
                ) =>
        {
            let mapping = match instruction.arg.is_some_and(|flags| flags & 1 != 0) {
                true => Some(lowering.pop(instruction)?),
                false => None,
            };
            let positional = lowering.pop(instruction)?;
            let mut names = Vec::new();
            let mut count = 0;
            match known_sequence_items(lowering, block, positional) {
                Some(items) => {
                    count += items.len();
                    lowering.stack.extend(items);
                }
                None => {
                    count += 1;
                    lowering.stack.push(positional);
                    names.push("*".to_owned());
                }
            }
            if let Some(mapping) = mapping {
                count += 1;
                lowering.stack.push(mapping);
                names.push("**".to_owned());
            }
            if !names.is_empty() {
                lowering.pending_kwnames = Some(names);
            }
            let call = PyInstruction {
                opname: "CALL".to_owned(),
                arg: Some(count as i64),
                argval: serde_json::json!(count),
                argrepr: String::new(),
                offset: instruction.offset,
            };
            return lower_inst(lowering, &call, block);
        }
        // `f(*xs)`.
        "CALL_FUNCTION_EX" => {
            let sequence = lowering.pop(instruction)?;
            let Some(callee) = lowering.pop_callee() else {
                return Err(lowering.refuse(Some(instruction), "a star call with no callee"));
            };
            let callee = match callee {
                Callee::Stdlib(member) => StarCallee::Stdlib(member),
                Callee::Static(name) => StarCallee::Static(name),
                other => {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("a star call to {other:?}"),
                    ));
                }
            };
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallStar {
                dst,
                callee,
                sequence,
            });
            lowering.push(dst);
        }
        "BUILD_SLICE" => {
            let Some(argc) = instruction.arg.and_then(|value| usize::try_from(value).ok()) else {
                return Err(lowering.refuse(Some(instruction), "BUILD_SLICE missing its count"));
            };
            if argc != 2 && argc != 3 {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("BUILD_SLICE with {argc} operands"),
                ));
            }
            let is_none = |lowering: &Lowering<'_>, value: ValueId| {
                lowering.func.block(block).insts.iter().any(|inst| {
                    matches!(inst, Inst::Const { dst, value: Const::None } if *dst == value)
                })
            };
            let (step, step_none) = match argc {
                3 => {
                    let step = lowering.pop(instruction)?;
                    let omitted = is_none(lowering, step);
                    (step, omitted)
                }
                _ => {
                    let step = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::Const {
                        dst: step,
                        value: Const::Int(1),
                    });
                    (step, true)
                }
            };
            let end = lowering.pop(instruction)?;
            let end_none = is_none(lowering, end);
            let start = lowering.pop(instruction)?;
            let start_none = is_none(lowering, start);

            // A placeholder stands where CPython's slice object would. Nothing
            // reads it: the subscript recognises it and takes the parts.
            let marker = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: marker,
                value: Const::None,
            });
            let slice = PendingSlice { start, end, step, start_none, end_none, step_none };
            lowering.pending_slice = Some((marker, slice));
            lowering.slice_parts.insert(marker, slice);
            lowering.push(marker);
        }
        "BINARY_SUBSCR" => {
            let index = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            if let Some((items, slices)) = lowering.index_tuples.get(&index).cloned() {
                lowering.func.block_mut(block).insts.push(Inst::IndexTuple {
                    dst,
                    container,
                    items,
                    slices,
                });
                lowering.push(dst);
                return Ok(());
            }
            // `x[..., None]`, `x[None, ...]`: a folded tuple constant. Each
            // element becomes its own constant, as a `BUILD_TUPLE` would have
            // pushed it.
            if let Some(elements) = lowering.ellipsis_tuples.get(&index).cloned() {
                let mut items = Vec::with_capacity(elements.len() * 3);
                let mut slices = Vec::with_capacity(elements.len());
                for element in elements {
                    let value = lowering.func.new_value();
                    let ellipsis = matches!(&element, Const::Str(text) if text == ELLIPSIS_MARK);
                    let constant = if ellipsis { Const::Str("Ellipsis".to_owned()) } else { element };
                    lowering.func.block_mut(block).insts.push(Inst::Const { dst: value, value: constant });
                    items.extend([value, value, value]);
                    slices.push(ellipsis);
                }
                lowering.func.block_mut(block).insts.push(Inst::IndexTuple {
                    dst,
                    container,
                    items,
                    slices,
                });
                lowering.push(dst);
                return Ok(());
            }
            // A `BUILD_SLICE` immediately before this one leaves its parts
            // rather than a value, and this is where they land.
            match lowering.pending_slice.take() {
                Some((marker, slice)) if marker == index => {
                    lowering.func.block_mut(block).insts.push(Inst::Slice {
                        dst,
                        container,
                        start: slice.start,
                        end: slice.end,
                        step: slice.step,
                        start_none: slice.start_none,
                        end_none: slice.end_none,
                        step_none: slice.step_none,
                    });
                }
                Some(_) => {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "a slice that is not consumed by the subscript after it",
                    ));
                }
                None => {
                    lowering.func.block_mut(block).insts.push(Inst::Subscript {
                        dst,
                        container,
                        index,
                    });
                }
            }
            lowering.push(dst);
        }
        // `[value, container, index]` on the stack, top last.
        // `del c[k]`. A slice without a step is `c[a:b] = []`; anything else
        // is a `__delitem__` call, which a class's own method answers through
        // ordinary dispatch and a list or dict answers in its method emitter.
        "DELETE_SUBSCR" => {
            let index = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            if lowering.pending_slice.as_ref().is_some_and(|(marker, _)| *marker == index) {
                let (_, slice) = lowering.pending_slice.take().expect("checked above");
                {
                    if !slice.step_none {
                        return Err(lowering.refuse(Some(instruction), "deleting a stepped slice is not supported"));
                    }
                    let (start, end, start_none, end_none) = (slice.start, slice.end, slice.start_none, slice.end_none);
                    let value = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::BuildSeq { dst: value, items: Vec::new(), tuple: false });
                    lowering.func.block_mut(block).insts.push(Inst::SetSlice {
                        container, start, end, value, start_none, end_none,
                    });
                    return Ok(());
                }
            }
            if lowering.index_tuples.contains_key(&index) {
                return Err(lowering.refuse(Some(instruction), "deleting through a multi-axis index is not supported"));
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                dst,
                obj: container,
                name: "__delitem__".to_owned(),
                args: vec![index],
                kwnames: Vec::new(),
                generator: false,
            });
        }
        "STORE_SUBSCR" => {
            let index = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let value = lowering.pop(instruction)?;
            // A slice object on the index is `xs[a:b:c] = v`, whose third
            // bound `SetSubscript` cannot carry. Refusing it beats storing
            // through the marker -- a `Const None` at the subscript, which
            // would silently write element zero. The step-less form does not
            // come through here: 3.12 emits `STORE_SLICE` for it, above.
            if let Some((marker, _)) = &lowering.pending_slice {
                if *marker == index {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "a stepped slice assignment is not supported",
                    ));
                }
            }
            // `w[:, 0] = v`, and the store half of `w[:, 0] += v`. The index is
            // a placeholder, so storing through it would write element zero.
            if lowering.index_tuples.contains_key(&index) {
                return Err(lowering.refuse(
                    Some(instruction),
                    "assignment through a multi-axis slice is not supported",
                ));
            }
            lowering.func.block_mut(block).insts.push(Inst::SetSubscript {
                container,
                index,
                value,
            });
        }
        // `{"a": 1, "b": 2}`: the keys arrive as one tuple constant on top of
        // the values, rather than interleaved as `BUILD_MAP` has them.
        "BUILD_CONST_KEY_MAP" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            let keys = lowering.pop(instruction)?;
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "map has too few values"));
            }
            let values = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildConstKeyMap { dst, keys, values });
            lowering.push(dst);
        }
        // `GET_YIELD_FROM_ITER` is the same instruction: a generator is already
        // its own iterator and passes through, which is what the lattice says
        // about `GetIter` too, so `yield from` sets its sub-iterator up exactly
        // the way a `for` loop does.
        "GET_ITER" | "GET_YIELD_FROM_ITER" => {
            let iterable = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::GetIter { dst, iterable });
            lowering.iter_values.insert(dst);
            lowering.push(dst);
        }
        // Pops the iterator the exhausted edge carried through. Purely a stack
        // effect -- there is nothing to emit.
        "END_FOR" => {
            lowering.pop(instruction)?;
        }
        // The end of a `yield from`: the exhausted edge arrived carrying the
        // sub-iterator with the result on top of it, and this drops the
        // sub-iterator, leaving the result as the expression's value. Also
        // purely a stack effect -- reaching *under* the top, which in SSA is
        // a removal rather than any code.
        "END_SEND" => {
            let result = lowering.pop(instruction)?;
            lowering.pop(instruction)?;
            lowering.push(result);
        }
        // `obj.name`. In 3.12 a *method* call carries the same opcode with bit 0
        // set on the oparg, and that case is refused rather than lowered: the
        // emitter picks between an instance attribute, a string method, a path
        // method and a module member by reading the receiver's tag, and sending
        // `s.upper()` into instance-attribute lookup would trap at runtime.
        // Every mis-routable receiver reaches attributes as a method call, so
        // refusing the bit is what makes the rest safe.
        "LOAD_ATTR" | "LOAD_METHOD" => {
            let is_method = instruction.opname == "LOAD_METHOD"
                || instruction.arg.is_some_and(|arg| arg & 1 == 1);
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "attribute without a name"));
            };
            // `m.thing`: the load that named the module left a marker instead of
            // a value, so this resolves the member and binds it as if it had
            // been named directly. Before the method-bit check, because
            // `os.path.join(...)` sets that bit and is not a method call.
            if let Some(Callee::ModuleRef(source)) = lowering.last_callee().cloned() {
                lowering.callees.pop();
                return lower_module_member(lowering, instruction, block, &source, &name);
            }
            if lowering.last_callee() == Some(&Callee::ObjectType) {
                lowering.callees.pop();
                let _placeholder = lowering.pop(instruction)?;
                if !is_method || name != "__setattr__" {
                    return Err(lowering.refuse(Some(instruction),
                        "object.__setattr__ is supported only as a direct call"));
                }
                lowering.push_callee(Callee::ObjectSetattr);
                return Ok(());
            }
            // __class__ is a value even in CPython's method-call spelling.
            // Calling it invokes the class constructor, not an instance method.
            if name == "__class__" && !lowering.symbols.is_class_member(&name) {
                let obj = lowering.pop(instruction)?;
                if is_method { lowering.push_callee(Callee::Unresolved); }
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::GetAttr { dst, obj, name });
                lowering.push(dst);
                return Ok(());
            }
            // A `PUSH_NULL` directly below means this load *is* the callee of
            // the call that follows: CPython emits the marker only where a
            // callable is about to be loaded, and any load that resolved one
            // would have replaced it. That is the other spelling of a method
            // call -- 3.12 sets the method bit for `xs.count(1)` but not for
            // `sep.join(parts)` or a method on a global -- and without it those
            // reached `CALL` with the marker still pending and the unit was
            // refused for an indirect call it does not have.
            // `C.member(...)`: the load that named the class left a *callee*
            // rather than a value, and a member reached through the class is
            // still a method call -- what changes is only what it binds, which
            // codegen decides from the declaration. So the class becomes an
            // ordinary class value under the arguments, exactly where an
            // instance receiver would be, and the two call forms `C.s()` and
            // `C().s()` meet in one place instead of two.
            if is_method && class_callee_fresh {
                if let Some(Callee::Class(qualname)) = lowering.last_callee().cloned() {
                    lowering.callees.pop();
                    let dst = lowering.func.new_value();
                    lowering
                        .func
                        .block_mut(block)
                        .insts
                        .push(Inst::ClassRef { dst, name: qualname });
                    lowering.push(dst);
                    lowering.push_callee(Callee::Method(name));
                    return Ok(());
                }
            }
            // Only the *bit* decides, and a pending `PUSH_NULL` marker does
            // not. CPython sets bit 0 on exactly the attribute load that is a
            // call's callee (`NULL|self + join`), and it emits the standalone
            // `PUSH_NULL` before evaluating a callee expression that is
            // something else -- so `self.splines[i](t)` is `PUSH_NULL`,
            // `LOAD_ATTR splines` with the bit *clear*, a subscript, and then
            // the call. Reading the marker as "this load heads the call" turned
            // that into `self.splines(...)` and refused the unit for a method
            // no class has. The marker still resolves at `CALL`, where
            // `Callee::Unresolved` lowers to a call through a value -- which is
            // what a callee that is not an attribute load actually is.
            // `C.attr` with no method bit while `C` is a pending callee:
            // `PUSH_NULL; LOAD_NAME C` read as a constructor call, but the
            // callee is an expression built from the class --
            // `C.registry["x"](...)`. The class is a value after all, and the
            // marker it consumed goes back for the call that follows.
            if !is_method && class_callee_fresh {
                if let Some(Callee::Class(qualname)) = lowering.last_callee().cloned() {
                    lowering.callees.pop();
                    lowering.push_callee(Callee::Unresolved);
                    let class = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::ClassRef { dst: class, name: qualname });
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::GetAttr { dst, obj: class, name });
                    lowering.push(dst);
                    return Ok(());
                }
            }
            if is_method {
                // The receiver goes back on the stack under the arguments the
                // following `CALL` will push, and the name becomes the pending
                // callee -- the shape the emitter uses, so `CALL` can pop the
                // arguments and then the receiver.
                lowering.push_callee(Callee::Method(name));
                return Ok(());
            }
            let obj = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::GetAttr { dst, obj, name });
            lowering.push(dst);
        }
        "STORE_ATTR" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "attribute without a name"));
            };
            let obj = lowering.pop(instruction)?;
            let val = lowering.pop(instruction)?;
            lower_attribute_store(lowering, instruction, block, obj, name, val)?;
        }
        "DELETE_ATTR" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "attribute without a name"));
            };
            let obj = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                dst, obj, name: format!("$pyib$del${name}"), args: Vec::new(), kwnames: Vec::new(), generator: false,
            });
        }
        // `super().name(...)`, which arrives as three loads and this.
        //
        // The three operands are the `super` builtin, the `__class__` cell and
        // `self`; the first two are markers here -- pyib resolves the base at
        // compile time, so there is no super *object* to build -- and the third
        // is the receiver the call needs. It stays on the value stack under the
        // arguments, which is where `Callee::Method` leaves one too.
        "LOAD_SUPER_ATTR" => {
            let flags = instruction.arg.unwrap_or(0);
            // Bit 1 says `super(C, self)`, which can name any class -- including
            // one that is not an ancestor at all -- and so is a different
            // question from "the next class along". Refused rather than
            // guessed.
            if flags & 2 != 0 {
                return Err(lowering.refuse(
                    Some(instruction),
                    "super(C, self) is not supported; use the zero-argument super()",
                ));
            }
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "LOAD_SUPER_ATTR without a name"));
            };
            let obj = lowering.pop(instruction)?;
            let _class_marker = lowering.pop(instruction)?;
            let _super_marker = lowering.pop(instruction)?;
            lowering.push(obj);
            lowering.push_callee(Callee::Super(name));
        }
        // Source genexps pass their enclosing cells as hidden frame parameters.
        "SOURCE_MAKE_GENERATOR" => {
            let count = instruction.arg.unwrap_or(0).max(0) as usize;
            let name = name_of(instruction).ok_or_else(|| {
                lowering.refuse(Some(instruction), "source generator construction requires a unit name")
            })?;
            if !lowering.symbols.is_generator(&name) || lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "invalid source generator construction"));
            }
            let args = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::MakeGenerator {
                dst, func: name, args, kwnames: Vec::new(),
            });
            lowering.push(dst);
        }
        // A `def`. The oparg is a flag set, each bit meaning one more operand
        // was pushed *below* the code object; the two refused here are the two
        // the emitter refuses, so a program that compiles one way compiles the
        // other.
        "MAKE_FUNCTION" => {
            let flags = instruction.arg.unwrap_or(0);
            let code = lowering.pop(instruction)?;
            // The closure tuple sits directly under the code object: CPython
            // pushes defaults, kwdefaults, annotations, closure, code, in that
            // order, so this pop has to come before the two below.
            let cells = match flags & 0x08 != 0 {
                true => Some(lowering.pop(instruction)?),
                false => None,
            };
            // 0x04 annotations are erased. 0x01 defaults are the tuple the
            // program built at the `def` -- captured rather than dropped, so
            // codegen can store it where a call that omits the parameter reads
            // it back. This is the runtime counterpart of what
            // `collect_function_defaults` records for a *constant* tuple: a
            // global default (`def f(bodies=SYSTEM)`) never reaches
            // `MAKE_FUNCTION` as a constant, but the tuple on the stack here is
            // exactly the value CPython would keep in the function object.
            if flags & 0x04 != 0 {
                lowering.pop(instruction)?;
            }
            let kwdefaults = if flags & 0x02 != 0 { Some(lowering.pop(instruction)?) } else { None };
            if kwdefaults.is_some() && !lowering.unit.is_module_body {
                return Err(lowering.refuse(Some(instruction), "keyword defaults on nested functions require per-function storage, which is not supported"));
            }
            if kwdefaults.is_some() && lowering.unit.instructions.iter().any(|jump| {
                jump.opname.contains("JUMP_BACKWARD") && jump.offset > instruction.offset
                    && jump.argval.as_u64().is_some_and(|target| target as usize <= instruction.offset)
            }) {
                return Err(lowering.refuse(Some(instruction), "keyword defaults on repeatedly defined functions are not supported"));
            }
            let defaults = match flags & 0x01 != 0 {
                true => Some(lowering.pop(instruction)?),
                false => None,
            };
            // The code object's name is the bare function name; resolve it
            // against this module so the `MakeFunction` carries the qualname the
            // compile-time function index is keyed on.
            let name = lowering
                .func
                .blocks
                .iter()
                .flat_map(|block| &block.insts)
                .find_map(|inst| match inst {
                    Inst::Const { dst, value: Const::CodeObject(name) } if *dst == code => {
                        Some(name.clone())
                    }
                    _ => None,
                })
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "MAKE_FUNCTION without a code object")
                })?;
            // A nested `def` is a unit of its own, keyed by CPython's
            // *qualname* -- `outer.<locals>.inner` inside a function. The code
            // object's repr carries only the bare `inner`, so the enclosing
            // unit supplies the rest. Resolving the bare name against the
            // module instead produced `__main__:inner`, which names nothing, so
            // the function value carried an index the `CallValue` switch had no
            // case for and calling a nested function trapped with "value is not
            // a callable function".
            //
            // The same composition `analysis.rs` does when it reads defaults
            // off a `MAKE_FUNCTION`, and for the same reason.
            let qualified = nested_unit_name(lowering, &name)
                .unwrap_or_else(|| lowering.symbols.resolve(&lowering.unit.module, &name));
            let qualified = resolve_unit_instance(lowering, &qualified);
            let dst = lowering.func.new_value();
            let genexp_cells = cells.filter(|_| lowering.symbols.is_generator(&qualified));
            let inst = match cells {
                // A closing genexp: the generator is built at its call, with
                // the cells as a parameter, so its value is a placeholder.
                Some(_) if genexp_cells.is_some() => Inst::Const { dst, value: Const::None },
                Some(cells) => {
                    // Constant defaults (`def inc(step=1)`) are the ones the
                    // compile-time collector records for the unit, so the
                    // closure needs no stored tuple of its own.
                    let constant_defaults = defaults.is_none_or(|value| {
                        lowering.func.blocks.iter().flat_map(|block| &block.insts)
                            .any(|inst| matches!(inst, Inst::Const { dst, .. } if *dst == value))
                    });
                    if !constant_defaults || kwdefaults.is_some() {
                        return Err(lowering.refuse(
                            Some(instruction),
                            "a closure with default arguments is not supported",
                        ));
                    }
                    Inst::MakeClosure { dst, func: qualified.clone(), cells }
                }
                None => Inst::MakeFunction { dst, func: qualified.clone(), defaults, kwdefaults },
            };
            lowering.func.block_mut(block).insts.push(inst);
            lowering.push(dst);
            // A generator function's value is *built*, never run -- and a genexp
            // is exactly that shape, called immediately by the convention the
            // `CALL` arm below closes. Recording it here rather than reading the
            // shape at the `CALL` is what keeps a pending callee of an
            // *enclosing* call (`sum` in `sum(x * x for x in xs)`) out of the
            // way: by the time that call arrives there is no guessing about
            // which callee stack slot it belongs to.
            if lowering.symbols.is_generator(&qualified) {
                lowering.pending_genexp.push(PendingGenexp {
                    value: dst,
                    func: qualified,
                    cells: genexp_cells,
                });

            }
        }
        // Names the trailing arguments of the next `CALL`, with no stack
        // effect of its own.
        "KW_NAMES" => {
            let names = instruction
                .argval
                .as_array()
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "KW_NAMES operand is not a tuple")
                })?
                .iter()
                .map(|value| {
                    value.as_str().map(str::to_owned).ok_or_else(|| {
                        lowering.refuse(Some(instruction), "KW_NAMES entry is not a string")
                    })
                })
                .collect::<Result<Vec<_>, _>>()?;
            lowering.pending_kwnames = Some(names);
        }
        "CALL" | "CALL_FUNCTION" | "CALL_METHOD" => {
            let argc = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < argc {
                // A builtin or class passed as an argument -- `sorted(xs,
                // key=len)` -- was pushed as a pending callee, not a value, so
                // the stack is short. Name that rather than the count.
                let value_callee = lowering.callees.iter().rev().find_map(|pending| match &pending.callee {
                    Callee::Builtin(builtin) => Some(format!("builtin '{}'", builtin.name())),
                    Callee::Class(name) => Some(format!("class '{name}'")),
                    _ => None,
                });
                return Err(lowering.refuse(
                    Some(instruction),
                    match value_callee {
                        Some(what) => format!("{what} is used as a value, which needs an indirect call"),
                        None => "call has too few arguments".to_owned(),
                    },
                ));
            }
            let mut args = lowering.stack.split_off(lowering.stack.len() - argc);
            let mut kwnames = lowering.pending_kwnames.take().unwrap_or_default();
            if kwnames.len() > args.len() {
                return Err(lowering.refuse(Some(instruction), "more keyword names than arguments"));
            }
            // A genexp's `CALL 0`, closing the construction its
            // `MAKE_FUNCTION` opened. The callable is the thing two below and
            // the iterator is the thing one below -- the same no-NULL
            // convention a decorator uses -- but what makes the shape safe to
            // read here is the *record*, not the convention: the value two
            // below has to be exactly the one the `MAKE_FUNCTION` pushed,
            // which cannot be true of any other call. Nothing else may be
            // consumed: the callee still pending belongs to an enclosing call
            // (`sum` in `sum(x * x for x in xs)`) or to the NULL marker a
            // module-level genexp pushes, and both stay put.
            //
            // A zero-argument call whose shape does not match leaves the
            // record alone rather than clearing it: the iterable's own
            // computation can hold a zero-argument call (`tick()`), and the
            // record's value id cannot match anything but its own genexp.
            // A method call with no arguments on the genexp's iterable --
            // `c for c in "a b".split()` -- leaves the same stack shape: the
            // genexp's function, then the receiver. Its callee was pushed with
            // the receiver already on the stack, so a pending callee at the
            // current height is this call's own and the genexp stays open.
            let closes_genexp = argc == 0
                && kwnames.is_empty()
                && !lowering
                    .callees
                    .last()
                    .is_some_and(|pending| pending.value_height == lowering.stack.len())
                && lowering.stack.len() >= 2
                && lowering
                    .pending_genexp
                    .last()
                    .is_some_and(|pending| {
                        pending.value == lowering.stack[lowering.stack.len() - 2]
                    });
            if closes_genexp {
                let pending =
                    lowering.pending_genexp.pop().expect("matched the top record above");
                let iterable = lowering.pop(instruction)?;
                // The function value itself: consumed by the call, as CPython's
                // stack effect says, and never read again.
                lowering.pop(instruction)?;
                let dst = lowering.func.new_value();
                let mut args = vec![iterable];
                args.extend(pending.cells);
                lowering.func.block_mut(block).insts.push(Inst::MakeGenerator {
                    dst,
                    func: pending.func,
                    args,
                    kwnames,
                });
                lowering.push(dst);
                return Ok(());
            }
            // `min(xs, key=f)` / `max(a, b, key=f)`: the key rides the same
            // field a keyed `sorted` uses. Several positional values are one
            // list, built here, so codegen sees the iterable form only.
            if !kwnames.is_empty()
                && matches!(
                    lowering.callees.last().map(|pending| &pending.callee),
                    Some(Callee::Builtin(Builtin::Min | Builtin::Max))
                )
            {
                let builtin = match lowering.pop_callee() {
                    Some(Callee::Builtin(builtin)) => builtin,
                    _ => unreachable!("checked above"),
                };
                let named: Vec<ValueId> = args.split_off(args.len() - kwnames.len());
                let mut key: Option<ValueId> = None;
                for (name, value) in kwnames.iter().zip(named.iter()) {
                    match name.as_str() {
                        "key" if key.is_none() => key = Some(*value),
                        other => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("'{}' keyword argument '{other}' is not supported", builtin.name()),
                            ));
                        }
                    }
                }
                let iterable = match args.len() {
                    0 => {
                        return Err(lowering.refuse(
                            Some(instruction),
                            format!("{}() expected at least 1 argument, got 0", builtin.name()),
                        ))
                    }
                    1 => args[0],
                    _ => {
                        let list = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::BuildSeq {
                            dst: list,
                            items: args.clone(),
                            tuple: false,
                        });
                        list
                    }
                };
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                    dst,
                    builtin,
                    args: vec![iterable],
                    key,
                    reverse: None,
                    sep: None,
                    end: None,
                });
                lowering.push(dst);
                return Ok(());
            }
            // `sorted(xs, key=f, reverse=flag)` is the one builtin call that
            // takes keywords, so its named arguments are read off here rather
            // than refused with every other builtin's. The keyword *values*
            // ride the tail of the ordinary argument list, named by
            // `KW_NAMES`; both are kept as values -- the callable because that
            // is what a function argument is, the flag because truthiness is
            // decided at runtime like any `if`.
            if matches!(
                lowering.callees.last().map(|pending| &pending.callee),
                Some(Callee::Builtin(Builtin::Sorted))
            ) {
                let _sorted = lowering.pop_callee();
                let named: Vec<ValueId> = args.split_off(args.len() - kwnames.len());
                let mut key: Option<ValueId> = None;
                let mut reverse: Option<ValueId> = None;
                for (name, value) in kwnames.iter().zip(named.iter()) {
                    match name.as_str() {
                        "key" if key.is_none() => key = Some(*value),
                        "reverse" if reverse.is_none() => reverse = Some(*value),
                        "key" | "reverse" => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("sorted() got multiple values for '{name}'"),
                            ));
                        }
                        other => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("'sorted' has no keyword argument '{other}'"),
                            ));
                        }
                    }
                }
                if args.len() != 1 {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!(
                            "sorted() takes exactly one positional argument, got {}",
                            args.len()
                        ),
                    ));
                }
                let sequence = args[0];
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                    dst,
                    builtin: Builtin::Sorted,
                    args: vec![sequence],
                    key,
                    reverse,
                    sep: None,
                    end: None,
                });
                lowering.push(dst);
                return Ok(());
            }
            // A `CALL` with nothing pending is CPython's other calling
            // convention, and `@decorator` is what emits it: the callable is
            // pushed with *no* `PUSH_NULL`, so the slot that would hold the
            // NULL holds the decorated function instead, and `CALL 0` means
            // "call the thing two below with the thing one below as its only
            // argument". Every shape that pushes a NULL leaves a pending callee
            // here, so an empty callee stack is exactly this convention and not
            // a stack the lowerer lost track of -- and the refusal is kept for
            // when the two values it needs are not there, which is what losing
            // track would actually look like.
            //
            // Restricted to an *empty* callee stack rather than to "nothing
            // that fits this call": a pending callee belonging to an enclosing
            // call sits at an offset each shape measures differently -- a
            // method leaves its receiver on the value stack, an exception class
            // leaves the class -- and reading through one to find this call's
            // callable would be guessing at that offset. A decorator applied
            // inside another call's arguments keeps refusing.
            if lowering.callees.is_empty() {
                if lowering.stack.len() < 2 {
                    return Err(lowering.refuse(Some(instruction), "call with no resolved callee"));
                }
                if !kwnames.is_empty() {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "keyword arguments on a call with no NULL marker",
                    ));
                }
                let first = lowering.pop(instruction)?;
                let callee = lowering.pop(instruction)?;
                args.insert(0, first);
                let dst = lowering.func.new_value();
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::CallValue { dst, callee, args, kwnames });
                lowering.push(dst);
                return Ok(());
            }
            let Some(callee) = lowering.pop_callee() else {
                return Err(lowering.refuse(Some(instruction), "call with no resolved callee"));
            };
            // Only the call shapes that reach `bind_call_arguments`, and the
            // stdlib call whose registry validates keywords, can take names. A
            // builtin with keywords (`print(x, sep="")`) is what the emitter
            // refuses too, and `range` has no named parameters. A value callee
            // is allowed because it may be a class, and the emitter's
            // `emit_value_call` passes keywords to the constructor it dispatches
            // to.
            // `print(x, sep=..., end=...)`: the two keywords `print` takes,
            // and ordinary Python. They are pulled off the argument list here
            // rather than refused, and travel on the instruction beside the
            // values to print.
            let mut print_sep = None;
            let mut print_end = None;
            if matches!(callee, Callee::Builtin(Builtin::Print))
                && !kwnames.is_empty()
                && kwnames.iter().all(|name| name == "sep" || name == "end")
            {
                for (name, value) in kwnames.iter().zip(args.iter().rev().take(kwnames.len()).collect::<Vec<_>>().into_iter().rev()) {
                    match name.as_str() {
                        "sep" => print_sep = Some(*value),
                        _ => print_end = Some(*value),
                    }
                }
                args.truncate(args.len() - kwnames.len());
                kwnames.clear();
            }
            if !kwnames.is_empty()
                && !matches!(
                    callee,
                    Callee::Static(_)
                        | Callee::Class(_)
                        | Callee::Method(_)
                        | Callee::Super(_)
                        | Callee::Unresolved
                        | Callee::Stdlib(_)
                )
            {
                // `open` is the one builtin worth a specific message: its
                // fmtparams are the most common way a keyword reaches a builtin
                // call, and the generic refusal says nothing about which.
                if matches!(callee, Callee::Builtin(Builtin::Open)) {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "open() takes a path and a mode; newline=, encoding= and buffering= \
                         are not modelled",
                    ));
                }
                return Err(lowering.refuse(
                    Some(instruction),
                    "keyword arguments are only supported on user functions, classes and methods",
                ));
            }
            let dst = lowering.func.new_value();
            let inst = match callee {
                // Calling a generator function runs none of it: it reserves a
                // frame and leaves it suspended, so it is its own instruction
                // rather than a call whose callee happens to be one.
                Callee::Static(name)
                    if lowering
                        .symbols
                        .is_generator(&lowering.symbols.resolve(&lowering.unit.module, &name)) =>
                {
                    Inst::MakeGenerator { dst, func: name, args, kwnames }
                }
                Callee::Static(name) => Inst::CallStatic { dst, func: name, args, kwnames },
                // `__exit__(None, None, None)` comes out as `CALL 2`, not
                // `CALL 3`: 3.12 counts arguments *after* the callable and its
                // self slot, and here the first `None` sits in the self slot.
                // So two more values come off beyond the counted arguments --
                // that `None`, and the manager standing in for `__exit__`.
                Callee::ContextExit => {
                    let _self_slot = lowering.pop(instruction)?;
                    let manager = lowering.pop(instruction)?;
                    Inst::ContextExit { dst, manager }
                }
                // The class was pushed as a value, so it comes back off the
                // stack beneath the arguments that were just taken.
                Callee::ExcClassValue => {
                    let cls = lowering.pop(instruction)?;
                    Inst::MakeExc { dst, cls, args }
                }
                // `assert cond, msg`: the message rides in the self slot -- on
                // the stack above the class -- and is never counted as an
                // argument. `LOAD_ASSERTION_ERROR` pushes no `PUSH_NULL`, so a
                // message-less `assert` never reaches a `CALL` at all; the one
                // that does always has the message there to take.
                Callee::AssertionError => {
                    let msg = lowering.pop(instruction)?;
                    let cls = lowering.pop(instruction)?;
                    Inst::MakeExc {
                        dst,
                        cls,
                        args: vec![msg],
                    }
                }
                Callee::Class(class) => Inst::Construct { dst, class, args, kwnames },
                Callee::BuildClass => {
                    let class = args.get(1).and_then(|name| lowering.func.blocks.iter()
                        .flat_map(|block| &block.insts).find_map(|inst| match inst {
                            Inst::Const { dst, value: Const::Str(text) } if dst == name => Some(text.clone()),
                            _ => None,
                        })).ok_or_else(|| lowering.refuse(Some(instruction), "class creation requires a static class name"))?;
                    let qualified = lowering.symbols.resolve(&lowering.unit.module, &class);
                    if !lowering.unit.is_module_body || !lowering.symbols.is_class(&qualified) {
                        return Err(lowering.refuse(Some(instruction), "class creation requires a module-level native layout"));
                    }
                    Inst::ClassRef { dst, name: qualified }
                }
                // `range(stop)`, `range(start, stop)`, `range(start, stop, step)`
                // -- normalised here so the defaults are ordinary IR values and
                // nothing downstream has to know they were implicit.
                Callee::Range => {
                    let one_of = |lowering: &mut Lowering<'_>, value: i64| {
                        let id = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::Const {
                            dst: id,
                            value: Const::Int(value),
                        });
                        id
                    };
                    let (start, end, step) = match args.len() {
                        1 => {
                            let start = one_of(lowering, 0);
                            let step = one_of(lowering, 1);
                            (start, args[0], step)
                        }
                        2 => {
                            let step = one_of(lowering, 1);
                            (args[0], args[1], step)
                        }
                        3 => (args[0], args[1], args[2]),
                        other => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("range expects 1 to 3 arguments, got {other}"),
                            ));
                        }
                    };
                    Inst::MakeRange { dst, start, end, step }
                }
                Callee::Super(name) => {
                    let obj = lowering.pop(instruction)?;
                    Inst::CallSuper { dst, obj, name, args, kwnames, class: None }
                }
                Callee::ObjectType => {
                    return Err(lowering.refuse(Some(instruction), "calling 'object' is not supported"));
                }
                // A literal name is the raw `SetAttr` -- slot, `$dict` or
                // function attribute, with the name's tag facts -- and a name
                // known only at run time goes to the runtime's by-name store.
                Callee::ObjectSetattr => {
                    if args.len() != 3 || !kwnames.is_empty() {
                        return Err(lowering.refuse(Some(instruction),
                            "object.__setattr__ takes exactly three positional arguments"));
                    }
                    match const_str_value(lowering, args[1]) {
                        Some(name) => {
                            lowering.func.block_mut(block).insts.push(Inst::SetAttr { obj: args[0], name, val: args[2] });
                            Inst::Const { dst, value: Const::None }
                        }
                        None => Inst::CallMethod {
                            dst, obj: args[0], name: OBJECT_SETATTR.to_owned(), args: vec![args[1], args[2]],
                            kwnames: Vec::new(), generator: false,
                        },
                    }
                }
                // `xs.sort(key=f, reverse=r)` with no class's `sort` in sight:
                // `xs[:] = sorted(xs, key=f, reverse=r)`, which is what the list
                // method does -- a stable sort, in place, returning None.
                Callee::Method(name)
                    if name == "sort" && !kwnames.is_empty() && args.len() == kwnames.len()
                        && !lowering.symbols.is_class_member("sort")
                        && kwnames.iter().all(|k| k == "key" || k == "reverse") =>
                {
                    let obj = lowering.pop(instruction)?;
                    let mut key = None;
                    let mut reverse = None;
                    for (keyword, value) in kwnames.iter().zip(args.iter()) {
                        let slot = if keyword == "key" { &mut key } else { &mut reverse };
                        if slot.replace(*value).is_some() {
                            return Err(lowering.refuse(Some(instruction),
                                format!("sort() got multiple values for '{keyword}'")));
                        }
                    }
                    let sorted = lowering.func.new_value();
                    let none = lowering.func.new_value();
                    let insts = &mut lowering.func.block_mut(block).insts;
                    insts.push(Inst::CallBuiltin {
                        dst: sorted, builtin: Builtin::Sorted, args: vec![obj], key, reverse, sep: None, end: None,
                    });
                    insts.push(Inst::Const { dst: none, value: Const::None });
                    insts.push(Inst::SetSlice {
                        container: obj, start: none, end: none, value: sorted, start_none: true, end_none: true,
                    });
                    Inst::Const { dst, value: Const::None }
                }
                Callee::Method(name) => {
                    let obj = lowering.pop(instruction)?;
                    // `C.name(obj, ...)`: an instance method called through
                    // its class, which is how a subclass calls a base's
                    // implementation by name (`Base.__init__(self, x)`). It is
                    // `super()`'s call with the lookup starting at `C` and the
                    // first argument as the receiver.
                    if let Some(class) = unbound_method_class(lowering, obj, &name, args.len() - kwnames.len()) {
                        let mut args = args;
                        let receiver = args.remove(0);
                        lowering.func.block_mut(block).insts.push(Inst::CallSuper {
                            dst, obj: receiver, name, args, kwnames, class: Some(class),
                        });
                        lowering.push(dst);
                        return Ok(());
                    }
                    // A method every class implements with a generator builds
                    // one rather than running anything, and the lattice has to
                    // be told: dispatch merges its branches, so the tag has no
                    // other way through.
                    let generator = lowering.symbols.is_generator_method(&name);
                    Inst::CallMethod { dst, obj, name, args, kwnames, generator }
                }
                Callee::Builtin(builtin @ (Builtin::GetAttr | Builtin::SetAttr | Builtin::HasAttr))
                    if args.len() >= 2 && const_str_value(lowering, args[1]).is_some() =>
                {
                    // A literal attribute name is an ordinary attribute access:
                    // properties, methods and class attributes resolve the way
                    // `obj.name` does. `getattr` with a default keeps the
                    // run-time path unless a class defines the name; `hasattr`
                    // always does, and codegen answers a class-defined name by
                    // the receiver's class id -- `True` for every receiver was
                    // wrong for `hasattr(3, "size")` beside a class with `size`.
                    let name = const_str_value(lowering, args[1]).expect("checked above");
                    let member = lowering.symbols.is_class_member(&name);
                    match (builtin, args.len()) {
                        (Builtin::GetAttr, 2) => Inst::GetAttr { dst, obj: args[0], name },
                        (Builtin::GetAttr, 3) if member => Inst::GetAttr { dst, obj: args[0], name },
                        (Builtin::SetAttr, 3) => {
                            lower_attribute_store(lowering, instruction, block, args[0], name, args[2])?;
                            Inst::Const { dst, value: Const::None }
                        }
                        _ => Inst::CallBuiltin { dst, builtin, args, key: None, reverse: None, sep: None, end: None },
                    }
                }
                Callee::Builtin(builtin) => {
                    let mut args = args;
                    if args.is_empty() {
                        let default = match builtin {
                            Builtin::Str => Some(Const::Str(String::new())),
                            Builtin::Int => Some(Const::Int(0)),
                            Builtin::Float => Some(Const::Float(0.0)),
                            Builtin::Bool => Some(Const::Bool(false)),
                            _ => None,
                        };
                        if let Some(value) = default {
                            let id = lowering.func.new_value();
                            lowering.func.block_mut(block).insts.push(Inst::Const { dst: id, value });
                            args.push(id);
                        }
                    }
                    Inst::CallBuiltin { dst, builtin, args, key: None, reverse: None,
                        sep: print_sep, end: print_end }
                },
                Callee::Stdlib(member) => {
                    // The registry declared the tag; arity, keywords and
                    // availability are checked by codegen, which owns the registry.
                    let tag = match lowering.symbols.builtin_member(&member) {
                        Some(MemberShape::Callable(tag)) => tag,
                        _ => super::tags::Tag::Top,
                    };
                    Inst::CallStdlib { dst, member, args, tag, kwnames }
                }
                // A module used as a value -- passed to a function, or stored --
                // which pyib has nothing to carry. The emitter refuses it too.
                Callee::ModuleRef(source) => {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("module '{source}' is not callable"),
                    ));
                }
                Callee::Unresolved => {
                    // The marker a `PUSH_NULL` (or a folded NULL-bit
                    // `LOAD_GLOBAL`) left when nothing resolved the load: the
                    // callee is a *value* sitting on the stack beneath the
                    // arguments -- `Held("Spot")`, a class returned from
                    // `pick("loud")` and called in the same expression, or a
                    // function parameter named `factory`. Codegen dispatches on
                    // its runtime tag the way `emit_value_call` does: a
                    // `TAG_CLASS` payload constructs an instance of whichever
                    // class it names, and anything else traps.
                    let callee = lowering.pop(instruction)?;
                    // Unless the value *is* an attribute load, in which case
                    // this is a method call CPython could not mark as one:
                    // `sep.join(parts)` at module level gets a standalone
                    // `PUSH_NULL` and an attribute load with no method bit,
                    // because a `LOAD_NAME` has no bit to fold it into.
                    //
                    // The decision has to be made here rather than at the load.
                    // The two shapes are identical up to the attribute --
                    // `self.splines[i](t)` is the same marker and the same
                    // clear bit -- and what tells them apart is which value the
                    // call ends up calling, which only the call knows. Reading
                    // the marker at the load instead turned `self.splines[i](t)`
                    // into `self.splines(...)` and refused the unit for a
                    // method no class defines.
                    match method_call_callee(lowering, block, callee, &args) {
                        Some((obj, name)) => {
                            let generator = lowering.symbols.is_generator_method(&name);
                            Inst::CallMethod { dst, obj, name, args, kwnames, generator }
                        }
                        None => Inst::CallValue { dst, callee, args, kwnames },
                    }
                }
            };
            lowering.func.block_mut(block).insts.push(inst);
            lowering.push(dst);
        }
        other => {
            return Err(lowering.refuse(
                Some(instruction),
                format!("'{other}' is not lowered to IR yet"),
            ));
        }
    }
    Ok(())
}

/// The elements of a positional tuple a `CALL_FUNCTION_EX` hands over, when
/// they are known at this point: a constant tuple (each element re-emitted as
/// its own constant), a built tuple, or a built list converted to one with no
/// `*` extension in between. `None` for a sequence only the run time knows.
fn known_sequence_items(
    lowering: &mut Lowering<'_>,
    block: BlockId,
    value: ValueId,
) -> Option<Vec<ValueId>> {
    let definition = lowering
        .func
        .blocks
        .iter()
        .flat_map(|block| &block.insts)
        .find(|inst| inst.defined_value() == Some(value))
        .cloned()?;
    match definition {
        Inst::Const { value: Const::Tuple(items), .. } => Some(
            items
                .into_iter()
                .map(|item| {
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::Const { dst, value: item });
                    dst
                })
                .collect(),
        ),
        Inst::BuildSeq { items, tuple: true, .. } => Some(items),
        Inst::CallBuiltin { builtin: Builtin::Tuple, args, .. } if args.len() == 1 => {
            let list = args[0];
            let extended = lowering.func.blocks.iter().flat_map(|block| &block.insts).any(|inst| {
                matches!(inst, Inst::ListExtend { list: target, .. } | Inst::ListAppend { list: target, .. }
                    if *target == list)
            });
            if extended {
                return None;
            }
            match lowering.func.blocks.iter().flat_map(|block| &block.insts).find(|inst| inst.defined_value() == Some(list))? {
                Inst::BuildSeq { items, tuple: false, .. } => Some(items.clone()),
                _ => None,
            }
        }
        _ => None,
    }
}

/// `BEFORE_WITH`'s arguments in the source frontend's `with` lowering
/// (`frontend::stack::WITH_EXIT_ONLY` / `WITH_ENTER_ONLY`).
const WITH_EXIT_ONLY: i64 = 1;
const WITH_ENTER_ONLY: i64 = 2;

/// What `with manager as x:` binds: `manager.__enter__()` in a program with
/// a context-manager class (codegen answers it for a file with the file), the
/// manager itself otherwise -- a file being its own `__enter__`.
fn enter_context(lowering: &mut Lowering<'_>, block: BlockId, manager: ValueId) -> ValueId {
    if !lowering.symbols.has_context_managers() {
        return manager;
    }
    let entered = lowering.func.new_value();
    lowering.func.block_mut(block).insts.push(Inst::CallMethod {
        dst: entered,
        obj: manager,
        name: "__enter__".to_owned(),
        args: Vec::new(),
        kwnames: Vec::new(),
        generator: false,
    });
    entered
}

/// `manager.__exit__(type(exc), exc, None)` on a `with` block's exception
/// path, whose truth decides whether `exc` is swallowed. Without a
/// context-manager class the manager is a file: its exit is `ContextExit`'s
/// (closing a write handle), which suppresses nothing.
fn exit_context(lowering: &mut Lowering<'_>, block: BlockId, manager: ValueId, exc: ValueId) -> ValueId {
    let dst = lowering.func.new_value();
    if !lowering.symbols.has_context_managers() {
        lowering.func.block_mut(block).insts.push(Inst::ContextExit { dst, manager });
        return dst;
    }
    let cls = lowering.func.new_value();
    let none = lowering.func.new_value();
    let insts = &mut lowering.func.block_mut(block).insts;
    insts.push(Inst::CallBuiltin {
        dst: cls,
        builtin: Builtin::Type,
        args: vec![exc],
        key: None,
        reverse: None,
        sep: None,
        end: None,
    });
    insts.push(Inst::Const { dst: none, value: Const::None });
    insts.push(Inst::CallMethod {
        dst,
        obj: manager,
        name: "__exit__".to_owned(),
        args: vec![cls, exc, none],
        kwnames: Vec::new(),
        generator: false,
    });
    dst
}

/// The text of a value that is a str constant, if it is one.
/// The internal method name of `object.__setattr__` with a name known only
/// at run time: `obj.$pyib$object_setattr(name, value)`. Like `$pyib$set$`,
/// unspellable in Python, so no class can define it.
pub const OBJECT_SETATTR: &str = "$pyib$object_setattr";

/// `obj.name = val`, as Python defines it.
///
/// With no `__setattr__` override anywhere, every store is
/// `object.__setattr__`'s raw write and stays the `SetAttr` it always was. With
/// one, a store is the call `obj.__setattr__("name", val)`, and lowering it as
/// that call is the point: escape, effect and tag analysis then see the user
/// code it may run, as they see any method call, instead of each having to be
/// taught that a `SetAttr` might. Codegen dispatches the call over the
/// receiver's class and writes the slot directly for a class that does not
/// override it.
fn lower_attribute_store(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: super::types::BlockId,
    obj: ValueId,
    name: String,
    val: ValueId,
) -> Result<(), LowerError> {
    if lowering.symbols.has_setattr_hook() {
        if lowering.symbols.is_property_name(&name) {
            return Err(lowering.refuse(Some(instruction),
                format!("assigning the property '{name}' in a program that overrides __setattr__ is not supported")));
        }
        let key = lowering.func.new_value();
        let dst = lowering.func.new_value();
        let insts = &mut lowering.func.block_mut(block).insts;
        insts.push(Inst::Const { dst: key, value: Const::Str(name) });
        insts.push(Inst::CallMethod {
            dst, obj, name: "__setattr__".to_owned(), args: vec![key, val], kwnames: Vec::new(), generator: false,
        });
        return Ok(());
    }
    if lowering.symbols.is_property_name(&name) {
        let dst = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::CallMethod {
            dst, obj, name: format!("$pyib$set${name}"), args: vec![val], kwnames: Vec::new(), generator: false,
        });
        return Ok(());
    }
    lowering.func.block_mut(block).insts.push(Inst::SetAttr { obj, name, val });
    Ok(())
}

/// Whether the instruction after `instruction` loads the attribute `name`.
fn next_attribute_is(lowering: &Lowering<'_>, instruction: &PyInstruction, name: &str) -> bool {
    let instructions = &lowering.unit.instructions;
    instructions.iter().position(|candidate| candidate.offset == instruction.offset)
        .and_then(|index| instructions.get(index + 1))
        .is_some_and(|next| matches!(next.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD")
            && name_of(next).as_deref() == Some(name))
}

/// The class `C` of a `C.name(obj, ...)` call that is an instance method
/// called through its class, when that is what it is: the receiver is a
/// class this program defines, at least one positional argument is there to
/// bind `self`, and `name` is nothing a class reaches differently -- a static
/// or class method, a property, a decorated or runtime-implemented method,
/// a generator method, or `__setattr__`, whose base call is a raw store.
fn unbound_method_class(lowering: &Lowering<'_>, obj: ValueId, name: &str, positional: usize) -> Option<String> {
    let symbols = lowering.symbols;
    if positional == 0
        || name.starts_with('$')
        || name == "__setattr__"
        || symbols.is_unbound_method(name)
        || symbols.is_opaque_method(name)
        || symbols.is_generator_method(name)
        || symbols.is_property_name(name)
    {
        return None;
    }
    let class = lowering.func.blocks.iter().flat_map(|block| &block.insts).find_map(|inst| match inst {
        Inst::ClassRef { dst, name } if *dst == obj => Some(name.clone()),
        _ => None,
    })?;
    let qualname = if class.contains(':') {
        symbols.resolve_key(&class)
    } else {
        symbols.resolve(&lowering.unit.module, &class)
    };
    symbols.is_class(&qualname).then_some(class)
}

fn const_str_value(lowering: &Lowering<'_>, value: ValueId) -> Option<String> {
    lowering.func.blocks.iter().flat_map(|block| &block.insts).find_map(|inst| match inst {
        Inst::Const { dst, value: Const::Str(text) } if *dst == value => Some(text.clone()),
        _ => None,
    })
}
