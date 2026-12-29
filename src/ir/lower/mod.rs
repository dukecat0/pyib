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


mod cfg;
mod inst;
mod opcodes;

use cfg::*;
use inst::*;
use opcodes::*;
pub use inst::OBJECT_SETATTR;
pub use opcodes::covering_entry;
pub(crate) use opcodes::leaders;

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
    AsyncContextExit,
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
            Callee::ContextExit | Callee::AsyncContextExit | Callee::AssertionError => 0,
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
    /// Function-local plain imports (`import math`, `import os.path`, `import m as a`)
    /// whose binding name is only ever assigned directly from `IMPORT_NAME`.
    local_module_refs: HashMap<String, String>,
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

/// Local variables in a function/method that are exclusively bound directly
/// from a plain `import m` / `import pkg.sub` / `import m as a` statement
/// (`level == 0`, `fromlist is None`).
fn collect_local_module_refs(unit: &CodeUnit, symbols: &Symbols) -> HashMap<String, String> {
    if unit.is_module_body || is_class_body(unit) {
        return HashMap::new();
    }
    let params: HashSet<&str> = unit
        .varnames
        .iter()
        .take(unit.arg_count)
        .map(String::as_str)
        .collect();
    let significant: Vec<&PyInstruction> = unit
        .instructions
        .iter()
        .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
        .collect();
    let mut found: HashMap<String, Option<String>> = HashMap::new();
    for (index, instruction) in significant.iter().enumerate() {
        match instruction.opname.as_str() {
            "STORE_FAST" => {
                let Some(local) = extract_name(instruction) else {
                    continue;
                };
                if params.contains(local.as_str()) {
                    found.insert(local, None);
                    continue;
                }
                let from_import = index
                    .checked_sub(1)
                    .and_then(|prev| significant.get(prev))
                    .filter(|prev| prev.opname == "IMPORT_NAME")
                    .and_then(|imp| {
                        let level = index
                            .checked_sub(3)
                            .and_then(|pos| significant.get(pos))
                            .filter(|i| i.opname == "LOAD_CONST")
                            .and_then(|i| i.argval.as_u64())
                            .unwrap_or(0);
                        let no_fromlist = index
                            .checked_sub(2)
                            .and_then(|pos| significant.get(pos))
                            .is_some_and(|i| i.opname == "LOAD_CONST" && i.argval.is_null());
                        if level != 0 || !no_fromlist {
                            return None;
                        }
                        let source = extract_name(imp)?;
                        if !symbols.is_module(&source) {
                            return None;
                        }
                        let root = source.split('.').next().unwrap_or(&source);
                        let bound = if local == root { root } else { source.as_str() };
                        Some(bound.to_owned())
                    });
                match from_import {
                    Some(module) => match found.get(&local) {
                        None => {
                            found.insert(local, Some(module));
                        }
                        Some(Some(existing)) if existing == &module => {}
                        _ => {
                            found.insert(local, None);
                        }
                    },
                    None => {
                        found.insert(local, None);
                    }
                }
            }
            "DELETE_FAST" | "LOAD_FAST_AND_CLEAR" | "MAKE_CELL" => {
                if let Some(local) = extract_name(instruction) {
                    found.insert(local, None);
                }
            }
            _ => {}
        }
    }
    found
        .into_iter()
        .filter_map(|(k, v)| v.map(|m| (k, m)))
        .collect()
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
        local_module_refs: collect_local_module_refs(unit, symbols),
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

